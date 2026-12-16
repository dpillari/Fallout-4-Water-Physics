"""SM5 bytecode -> HLSL, instruction-for-instruction (3DMigoto-style).

Registers become float4 locals; integer/bitwise ops go through asint/asuint/asfloat
so bit patterns are preserved exactly. Signatures are reproduced from ISGN/OSGN so
the replacement links with the game's other shader stages.

Hooks:
  inject_vs(prog, ins) -> index after which VS displacement code is inserted
  inject_ps(prog, ins) -> (index, normal register) after the final normal normalize
"""
import struct
import sys

sys.path.insert(0, __import__('os').path.dirname(__import__('os').path.abspath(__file__)))
import dxbc  # noqa: E402
import sm5   # noqa: E402

XYZW = 'xyzw'


# ---------------------------------------------------------------- literals
def f32(u):
    return struct.unpack('<f', struct.pack('<I', u))[0]


def lit_float(u):
    exp = u & 0x7F800000
    if u == 0:
        return '0.0'
    if u == 0x80000000:
        return '-0.0'
    if exp == 0 or exp == 0x7F800000:
        return 'asfloat(0x%08xu)' % u
    s = '%.9g' % f32(u)
    if 'e' not in s and '.' not in s and 'n' not in s:
        s += '.0'
    return s


def lit_int(u):
    v = struct.unpack('<i', struct.pack('<I', u))[0]
    return str(v) if -(1 << 30) < v < (1 << 30) else 'asint(0x%08xu)' % u


def lit_uint(u):
    return '0x%08xu' % u


def lit_raw(u):
    """Value moved without interpretation: keep the exact bit pattern."""
    exp = u & 0x7F800000
    if u in (0, 0x80000000) or (exp not in (0, 0x7F800000)):
        return lit_float(u)
    return 'asfloat(0x%08xu)' % u


def vec(n, kind):
    base = {'f': 'float', 'i': 'int', 'u': 'uint'}[kind]
    return base if n == 1 else '%s%d' % (base, n)


# ---------------------------------------------------------------- operands
class Ctx:
    def __init__(self):
        self.temps = 0


def index_expr(imm, rel):
    if rel is None:
        return str(imm)
    r = src(rel, [0], 'i')  # relative register: scalar select
    return '%s + %d' % (r, imm) if imm else r


def reg_base(o):
    t = o.tname
    if t in ('r', 'v', 'o', 's', 't'):
        imm, rel = o.indices[0]
        if rel is not None:
            raise NotImplementedError('relative %s index' % t)
        return '%s%d' % (t, imm)
    if t == 'cb':
        (b, _), (imm, rel) = o.indices[0], o.indices[1]
        return 'cb%d[%s]' % (b, index_expr(imm, rel))
    if t == 'icb':
        imm, rel = o.indices[0]
        return 'icb[%s]' % index_expr(imm, rel)
    raise NotImplementedError('operand type ' + t)


def src(o, pos, kind):
    """Source operand read at component positions `pos` (0..3), interpreted as kind:
    f=float, i=int, u=uint, raw=bit-exact move."""
    n = len(pos)
    if o.type == 4:  # immediate
        vals = o.imm if len(o.imm) == 4 else o.imm * 4
        fmt = {'f': lit_float, 'i': lit_int, 'u': lit_uint, 'raw': lit_raw}[kind]
        items = [fmt(vals[p]) for p in pos]
        if n == 1:
            e = items[0]
        else:
            e = '%s(%s)' % (vec(n, 'f' if kind == 'raw' else kind), ', '.join(items))
        if o.neg:
            e = '-' + e
        return e
    comps = o.comps()
    if o.ncomp == 1:
        sw = ''
    else:
        sw = '.' + ''.join(XYZW[comps[p] if o.mode == 1 else (comps[0] if o.mode == 2 else p)] for p in pos)
    e = reg_base(o) + sw
    if kind == 'i':
        e = 'asint(%s)' % e
    elif kind == 'u':
        e = 'asuint(%s)' % e
    if o.abs:
        e = 'abs(%s)' % e
    if o.neg:
        e = '-' + e
    return e


def dst_comps(o):
    if o.ncomp == 1:
        return [0]
    return [i for i in range(4) if o.mask & (1 << i)]


def dst(o, comps=None):
    comps = comps if comps is not None else dst_comps(o)
    base = reg_base(o)
    if o.ncomp == 1:
        return base
    return base + '.' + ''.join(XYZW[c] for c in comps)


# ---------------------------------------------------------------- per-op
FLOAT2 = {'add': '{a} + {b}', 'mul': '{a} * {b}', 'div': '{a} / {b}', 'min': 'min({a}, {b})', 'max': 'max({a}, {b})'}
FLOAT1 = {'mov': '{a}', 'sqrt': 'sqrt({a})', 'rsq': 'rsqrt({a})', 'exp': 'exp2({a})', 'log': 'log2({a})',
          'frc': 'frac({a})', 'round_ni': 'floor({a})', 'round_pi': 'ceil({a})', 'round_z': 'trunc({a})',
          'round_ne': 'round({a})', 'rcp': 'rcp({a})', 'deriv_rtx': 'ddx({a})', 'deriv_rty': 'ddy({a})',
          'deriv_rtx_coarse': 'ddx_coarse({a})', 'deriv_rty_coarse': 'ddy_coarse({a})',
          'deriv_rtx_fine': 'ddx_fine({a})', 'deriv_rty_fine': 'ddy_fine({a})'}
FCMP = {'eq': '==', 'ne': '!=', 'lt': '<', 'ge': '>='}
ICMP = {'ieq': ('i', '=='), 'ine': ('i', '!='), 'ilt': ('i', '<'), 'ige': ('i', '>='), 'ult': ('u', '<'), 'uge': ('u', '>=')}
INT2 = {'iadd': ('i', '{a} + {b}'), 'imul': ('i', '{a} * {b}'), 'imax': ('i', 'max({a}, {b})'), 'imin': ('i', 'min({a}, {b})'),
        'umax': ('u', 'max({a}, {b})'), 'umin': ('u', 'min({a}, {b})'), 'ishl': ('i', '{a} << ({b} & 31)'),
        'ishr': ('i', '{a} >> ({b} & 31)'), 'ushr': ('u', '{a} >> ({b} & 31)'),
        'and': ('u', '{a} & {b}'), 'or': ('u', '{a} | {b}'), 'xor': ('u', '{a} ^ {b}')}


class Decompiler:
    def __init__(self, blob):
        c = dxbc.chunks(blob)
        self.code = c.get('SHEX') or c.get('SHDR')
        self.isig = dxbc.signature(c.get('ISGN'), 'ISGN') if 'ISGN' in c else []
        self.osig = (dxbc.signature(c['OSGN'], 'OSGN') if 'OSGN' in c else
                     dxbc.signature(c['OSG5'], 'OSG5') if 'OSG5' in c else [])
        self.prog, self.ins = sm5.parse(self.code)
        self.kind = 'ps' if self.prog == 0 else 'vs'
        self.lines = []
        self.depth = 1
        self.cbs, self.textures, self.samplers = {}, {}, {}
        self.interp = {}
        self.ntemps = 0
        self.icb = None
        self.cmp_samplers = set()

    # ---- emit helpers
    def emit(self, s):
        self.lines.append('  ' * self.depth + s)

    def assign(self, o, expr_for_comps, sat=False, result_kind='f'):
        comps = dst_comps(o)
        expr = expr_for_comps(comps)
        if result_kind == 'i' or result_kind == 'u':
            expr = 'asfloat(%s)' % expr
        if sat:
            expr = 'saturate(%s)' % expr
        if o.tname == 'null':
            return
        self.emit('%s = %s;' % (dst(o, comps), expr))

    # ---- declarations
    def collect(self):
        if getattr(self, '_collected', False):
            return
        self._collected = True
        for i in self.ins:
            if i.name == 'dcl_constantbuffer':
                o = i.operands[0]
                self.cbs[o.indices[0][0]] = o.indices[1][0]
            elif i.name == 'dcl_resource':
                self.textures[i.operands[0].indices[0][0]] = i.extra['dim']
            elif i.name == 'dcl_sampler':
                self.samplers[i.operands[0].indices[0][0]] = i.extra.get('mode', 0)
            elif i.name == 'dcl_temps':
                self.ntemps = i.extra['n']
            elif i.name in ('dcl_input_ps', 'dcl_input_ps_siv'):
                self.interp[i.operands[0].indices[0][0]] = i.extra.get('interp', 2)
            elif i.name == 'customdata' and 'icb' in i.extra:
                self.icb = i.extra['icb']
            elif i.name in ('sample_c', 'sample_c_lz'):
                self.cmp_samplers.add(i.operands[3].indices[0][0])

    # ---- instruction translation
    def translate(self, i):
        n = i.name
        ops = i.operands
        if n.startswith('dcl') or n in ('customdata', 'nop'):
            return
        if n in FLOAT2:
            a, b = ops[1], ops[2]
            self.assign(ops[0], lambda c: FLOAT2[n].format(a=src(a, c, 'f'), b=src(b, c, 'f')), i.sat)
        elif n in FLOAT1:
            a = ops[1]
            kind = 'raw' if n == 'mov' and not i.sat and not a.neg and not a.abs else 'f'
            self.assign(ops[0], lambda c: FLOAT1[n].format(a=src(a, c, kind)), i.sat)
        elif n == 'mad':
            a, b, c3 = ops[1], ops[2], ops[3]
            self.assign(ops[0], lambda c: '%s * %s + %s' % (src(a, c, 'f'), src(b, c, 'f'), src(c3, c, 'f')), i.sat)
        elif n in ('dp2', 'dp3', 'dp4'):
            k = int(n[2])
            a, b = ops[1], ops[2]
            p = list(range(k))
            self.assign(ops[0], lambda c: 'dot(%s, %s)' % (src(a, p, 'f'), src(b, p, 'f')), i.sat)
        elif n in FCMP:
            a, b = ops[1], ops[2]
            self.assign(ops[0], lambda c: '-(%s)(%s %s %s)' % (vec(len(c), 'i'), src(a, c, 'f'), FCMP[n], src(b, c, 'f')), result_kind='i')
        elif n in ICMP:
            k, opx = ICMP[n]
            a, b = ops[1], ops[2]
            self.assign(ops[0], lambda c: '-(%s)(%s %s %s)' % (vec(len(c), 'i'), src(a, c, k), opx, src(b, c, k)), result_kind='i')
        elif n in INT2:
            k, fmt = INT2[n]
            a, b = ops[1], ops[2]
            self.assign(ops[0], lambda c: fmt.format(a=src(a, c, k), b=src(b, c, k)), result_kind=k)
        elif n == 'not':
            self.assign(ops[0], lambda c: '~%s' % src(ops[1], c, 'u'), result_kind='u')
        elif n == 'ineg':
            self.assign(ops[0], lambda c: '-%s' % src(ops[1], c, 'i'), result_kind='i')
        elif n == 'imad':
            self.assign(ops[0], lambda c: '%s * %s + %s' % (src(ops[1], c, 'i'), src(ops[2], c, 'i'), src(ops[3], c, 'i')), result_kind='i')
        elif n == 'ftoi':
            self.assign(ops[0], lambda c: '(%s)%s' % (vec(len(c), 'i'), src(ops[1], c, 'f')), result_kind='i')
        elif n == 'ftou':
            self.assign(ops[0], lambda c: '(%s)%s' % (vec(len(c), 'u'), src(ops[1], c, 'f')), result_kind='u')
        elif n == 'itof':
            self.assign(ops[0], lambda c: '(%s)%s' % (vec(len(c), 'f'), src(ops[1], c, 'i')))
        elif n == 'utof':
            self.assign(ops[0], lambda c: '(%s)%s' % (vec(len(c), 'f'), src(ops[1], c, 'u')))
        elif n == 'movc':
            cnd, a, b = ops[1], ops[2], ops[3]
            self.assign(ops[0], lambda c: '(%s != 0) ? %s : %s' % (src(cnd, c, 'u'), src(a, c, 'raw'), src(b, c, 'raw')), i.sat)
        elif n in ('sample', 'sample_l', 'sample_b', 'sample_d'):
            self.sample(i)
        elif n == 'ld':
            self.load(i)
        elif n == 'resinfo':
            self.resinfo(i)
        elif n == 'if':
            self.emit('if (%s %s 0) {' % (src(ops[0], [0], 'u'), '!=' if i.test_nz else '=='))
            self.depth += 1
        elif n == 'else':
            self.depth -= 1
            self.emit('} else {')
            self.depth += 1
        elif n in ('endif', 'endloop'):
            self.depth -= 1
            self.emit('}')
        elif n == 'loop':
            self.emit('[loop] while (true) {')
            self.depth += 1
        elif n == 'break':
            self.emit('break;')
        elif n == 'breakc':
            self.emit('if (%s %s 0) break;' % (src(ops[0], [0], 'u'), '!=' if i.test_nz else '=='))
        elif n == 'continue':
            self.emit('continue;')
        elif n == 'discard':
            self.emit('if (%s %s 0) discard;' % (src(ops[0], [0], 'u'), '!=' if i.test_nz else '=='))
        elif n == 'ret':
            self.emit_outputs()
            self.emit('return;')
        else:
            raise NotImplementedError(n)

    def tex_ncoord(self, t):
        return {'texture1d': 1, 'texture2d': 2, 'texture3d': 3, 'texturecube': 3, 'texture1darray': 2,
                'texture2darray': 3, 'texturecubearray': 4, 'buffer': 1}[self.textures[t]]

    def res_swz(self, res_op, comps):
        sw = res_op.comps() if res_op.mode == 1 else [0, 1, 2, 3]
        return '.' + ''.join(XYZW[sw[c]] for c in comps)

    def offset_arg(self, i, k):
        if 'offset' in i.extra and any(i.extra['offset']):
            off = i.extra['offset'][:k]
            return ', %s(%s)' % (vec(k, 'i'), ', '.join(map(str, off)))
        return ''

    def sample(self, i):
        d, addr, res, smp = i.operands[:4]
        t = res.indices[0][0]
        s = smp.indices[0][0]
        k = self.tex_ncoord(t)
        uv = src(addr, list(range(k)), 'f')
        off = self.offset_arg(i, min(k, 3))
        if i.name == 'sample':
            call = 't%d.Sample(s%d, %s%s)' % (t, s, uv, off)
        elif i.name == 'sample_l':
            call = 't%d.SampleLevel(s%d, %s, %s%s)' % (t, s, uv, src(i.operands[4], [0], 'f'), off)
        elif i.name == 'sample_b':
            call = 't%d.SampleBias(s%d, %s, %s%s)' % (t, s, uv, src(i.operands[4], [0], 'f'), off)
        else:
            gk = list(range(min(k, 3)))
            call = 't%d.SampleGrad(s%d, %s, %s, %s%s)' % (t, s, uv, src(i.operands[4], gk, 'f'), src(i.operands[5], gk, 'f'), off)
        self.assign(d, lambda c: call + self.res_swz(res, c), i.sat)

    def load(self, i):
        d, addr, res = i.operands[:3]
        t = res.indices[0][0]
        k = self.tex_ncoord(t)
        if self.textures[t] == 'buffer':
            a = src(addr, [0], 'i')
        else:
            a = 'int%d(%s, %s)' % (k + 1, src(addr, list(range(k)), 'i'), src(addr, [3], 'i'))
        off = self.offset_arg(i, min(k, 3))
        self.assign(d, lambda c: 't%d.Load(%s%s)%s' % (t, a, off, self.res_swz(res, c)), i.sat)

    def resinfo(self, i):
        d, mip, res = i.operands[:3]
        t = res.indices[0][0]
        rtype = (i.token >> 11) & 3  # 0 float, 1 rcpFloat, 2 uint
        dim = self.textures[t]
        tmp = 'ri%d' % len(self.lines)
        ty = 'uint' if rtype == 2 else 'float'
        self.emit('%s4 %s = 0;' % (ty, tmp))
        m = src(mip, [0], 'u')
        if dim in ('texture2d', 'texturecube'):
            self.emit('t%d.GetDimensions(%s, %s.x, %s.y, %s.w);' % (t, m, tmp, tmp, tmp))
        elif dim in ('texture2darray', 'texture3d'):
            self.emit('t%d.GetDimensions(%s, %s.x, %s.y, %s.z, %s.w);' % (t, m, tmp, tmp, tmp, tmp))
        else:
            raise NotImplementedError('resinfo ' + dim)
        if rtype == 1:
            self.emit('%s.xyz = 1.0 / %s.xyz;' % (tmp, tmp))
        expr = (lambda c: tmp + self.res_swz(res, c))
        self.assign(d, expr, result_kind='u' if rtype == 2 else 'f')

    # ---- signatures
    @staticmethod
    def ncomp(mask):
        return max(i + 1 for i in range(4) if mask & (1 << i))

    def sem(self, e):
        name = e['name']
        if name.upper() in ('SV_POSITION', 'SV_ISFRONTFACE', 'SV_VERTEXID', 'SV_INSTANCEID', 'SV_DEPTH', 'SV_PRIMITIVEID'):
            return name
        return '%s%d' % (name, e['idx'])

    def emit_outputs(self):
        for e in self.osig:
            n = self.ncomp(e['mask'])
            self.emit('out_o%d = o%d%s;' % (e['reg'], e['reg'], '' if n == 4 else '.' + XYZW[:n]))

    # ---- whole shader
    def build(self, inject_after=None, inject_code=None, extra_header=''):
        # inject_after: instruction index (with inject_code), or {index: [lines]} for several hooks
        if isinstance(inject_after, dict):
            injections = inject_after
        else:
            injections = {inject_after: inject_code} if inject_after is not None else {}
        inject_code = [l for v in injections.values() for l in v]
        self.collect()
        h = ['// Auto-generated from Fallout 4 vanilla water %s (Shaders011.fxp) by WaterPhysics tools.' % self.kind.upper(),
             '// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.',
             '#include "../WaterInject.hlsli"', '']
        for b, size in sorted(self.cbs.items()):
            h.append('cbuffer CB%d : register(b%d) { float4 cb%d[%d]; }' % (b, b, b, max(size, 36 if b == 12 else size)))
        if 12 not in self.cbs and inject_code:
            h.append('cbuffer CB12 : register(b12) { float4 cb12[36]; }  // per-frame globals (camera position at [35])')
        for t, dim in sorted(self.textures.items()):
            ty = {'texture2d': 'Texture2D', 'texture3d': 'Texture3D', 'texturecube': 'TextureCube',
                  'texture2darray': 'Texture2DArray', 'buffer': 'Buffer', 'texture1d': 'Texture1D'}[dim]
            h.append('%s<float4> t%d : register(t%d);' % (ty, t, t))
        for s in sorted(self.samplers):
            h.append('%s s%d : register(s%d);' % ('SamplerComparisonState' if s in self.cmp_samplers else 'SamplerState', s, s))
        if self.icb:
            vals = ', '.join(lit_raw(u) for u in self.icb)
            h.append('static const float4 icb[%d] = { %s };' % (len(self.icb) // 4, vals))
        h.append(extra_header)
        # signature
        params = []
        for e in self.isig:
            n = self.ncomp(e['mask'])
            interp = ''
            if self.kind == 'ps' and not e['name'].upper().startswith('SV_'):
                mode = self.interp.get(e['reg'], 2)
                interp = {1: 'nointerpolation ', 3: 'centroid ', 4: 'noperspective ', 5: 'noperspective centroid '}.get(mode, '')
            ty = vec(n, {'float': 'f', 'int': 'i', 'uint': 'u'}.get(e['type'], 'f'))
            params.append('%s%s in_v%d : %s' % (interp, ty, e['reg'], self.sem(e)))
        for e in self.osig:
            n = self.ncomp(e['mask'])
            params.append('out %s out_o%d : %s' % (vec(n, 'f'), e['reg'], self.sem(e)))
        body = []
        self.lines = body
        self.depth = 1
        for e in self.isig:
            n = self.ncomp(e['mask'])
            conv = 'asfloat' if e['type'] in ('int', 'uint') else ''
            self.emit('float4 v%d = 0; v%d%s = %s(in_v%d);' % (e['reg'], e['reg'], '' if n == 4 else '.' + XYZW[:n], conv, e['reg']))
        for e in self.osig:
            self.emit('float4 o%d = 0;' % e['reg'])
        if self.ntemps:
            self.emit('float4 %s;' % ', '.join('r%d = 0' % k for k in range(self.ntemps)))
        idx = 0
        for k, ins in enumerate(self.ins):
            self.translate(ins)
            if k in injections:
                self.emit('// >>> WaterPhysics')
                for line in injections[k]:
                    self.emit(line)
                self.emit('// <<< WaterPhysics')
            idx += 1
        if not body or body[-1].strip() != 'return;':
            self.emit_outputs()
        out = h + ['', 'void main(%s)' % (',\n          '.join(params)), '{'] + body + ['}', '']
        return '\n'.join(out)


# ---------------------------------------------------------------- injection finders
def _normalize_at(ins, k):
    """If ins[k:k+3] is `dp3 a, n, n; rsq a, a; mul m.xyz, n, a` return (src operand n, dest operand m)."""
    if k + 2 >= len(ins):
        return None
    a, b, c = ins[k], ins[k + 1], ins[k + 2]
    if a.name != 'dp3' or b.name != 'rsq' or c.name != 'mul':
        return None
    n1, n2 = a.operands[1], a.operands[2]
    if n1.tname != n2.tname or not n1.indices or n1.indices[0][0] != n2.indices[0][0]:
        return None
    if a.operands[0].tname != 'r' or b.operands[0].tname != 'r':
        return None
    areg = a.operands[0].indices[0][0]
    cd = c.operands[0]
    srcs = c.operands[1:]
    if cd.tname != 'r' or len(dst_comps(cd)) != 3:
        return None
    if not any(o.tname == n1.tname and o.indices[0][0] == n1.indices[0][0] for o in srcs):
        return None
    if not any(o.tname == 'r' and o.indices[0][0] == areg for o in srcs):
        return None
    return n1, cd


def _reads(i, reg):
    return any(o.tname == 'r' and o.indices and o.indices[0][0] == reg for o in i.operands[1:])


def _writes(i, reg, comps):
    if not i.operands or i.name.startswith('dcl') or i.name in ('if', 'breakc', 'discard', 'retc'):
        return False
    d = i.operands[0]
    return d.tname == 'r' and d.indices[0][0] == reg and bool(set(dst_comps(d)) & set(comps))


def find_ps_normal(ins, view_input=1, normal_textures=(2, 4, 5, 6)):
    """Final water normal: a normalize (after the last normal-map sample) whose result is
    next dotted with the normalized view vector normalize(v<view_input>).
    Returns (index of the normalize mul, 'rN.abc') or None."""
    last_sample = -1
    for k, i in enumerate(ins):
        if i.name.startswith('sample') and i.operands[2].indices[0][0] in normal_textures:
            last_sample = k
    if last_sample < 0:
        return None
    for k in range(last_sample + 1, len(ins)):
        nm = _normalize_at(ins, k)
        if not nm:
            continue
        _, cd = nm
        nreg, ncomps = cd.indices[0][0], dst_comps(cd)
        view_regs = set()
        # registers already holding normalize(v1) before this point
        for j in range(0, len(ins)):
            vn = _normalize_at(ins, j)
            if vn and vn[0].tname == 'v' and vn[0].indices[0][0] == view_input and j < k:
                view_regs.add(vn[1].indices[0][0])
        for j in range(k + 3, len(ins)):
            i = ins[j]
            vn = _normalize_at(ins, j)
            if vn and vn[0].tname == 'v' and vn[0].indices[0][0] == view_input:
                view_regs.add(vn[1].indices[0][0])
            if i.name == 'dp3' and _reads(i, nreg) and any(_reads(i, vr) for vr in view_regs if vr != nreg):
                return k + 2, 'r%d.%s' % (nreg, ''.join(XYZW[c] for c in ncomps))
            if _writes(i, nreg, ncomps) and not (vn and j < k + 3):
                break
    return None


def find_ps_refraction(ins, after, normal):
    """Refraction offset: `mul a, n.z, l(0.0625)` then `mul d.xy, n.xy, a` (n = final normal
    register). Returns (index of the second mul, 'rD.ab') or None."""
    nreg = int(normal[1:normal.index('.')])
    reads = lambda i, r: any(o.tname == 'r' and o.indices and o.indices[0][0] == r for o in i.operands[1:])
    for k in range(after + 1, len(ins) - 1):
        i = ins[k]
        if i.name != 'mul' or not reads(i, nreg):
            continue
        if not any(o.type == 4 and abs(f32(o.imm[0]) - 0.0625) < 1e-6 for o in i.operands[1:]):
            continue
        for j in range(k + 1, min(k + 4, len(ins))):
            m = ins[j]
            d = m.operands[0] if m.operands else None
            if m.name == 'mul' and d is not None and d.tname == 'r' and len(dst_comps(d)) == 2 and reads(m, nreg):
                return j, 'r%d.%s' % (d.indices[0][0], ''.join(XYZW[c] for c in dst_comps(d)))
    return None


def find_ps_output(ins):
    """Index of the last instruction writing o0.xyz (the final colour)."""
    last = None
    for k, i in enumerate(ins):
        if i.operands and not i.name.startswith('dcl') and i.operands[0].tname == 'o' and \
                i.operands[0].indices and i.operands[0].indices[0][0] == 0 and \
                set(dst_comps(i.operands[0])) >= {0, 1, 2}:
            last = k
    return last


def find_ps_view_input(ins):
    """The input register normalized as `dp3 a, -vK.xyz, -vK.xyz` for the sun highlight."""
    found = None
    for i in ins:
        if i.name == 'dp3' and len(i.operands) == 3:
            a, b = i.operands[1], i.operands[2]
            if a.tname == 'v' and b.tname == 'v' and a.neg and b.neg and a.indices[0][0] == b.indices[0][0]:
                found = a.indices[0][0]
    return found


def find_ps_scene_distance(ins, depth_texture=7):
    """Camera->scene distance behind the water: the first `sqrt` after the depth texture
    (t7) is sampled and the view-space position rebuilt. Returns (index, 'rX.c') or None."""
    start = None
    for k, i in enumerate(ins):
        if i.name.startswith('sample') and len(i.operands) > 2 and i.operands[2].indices and \
                i.operands[2].indices[0][0] == depth_texture:
            start = k
            break
    if start is None:
        return None
    for k in range(start + 1, min(start + 45, len(ins))):
        i = ins[k]
        if i.name == 'sqrt' and i.operands[0].tname == 'r' and len(dst_comps(i.operands[0])) == 1:
            d = i.operands[0]
            return k, 'r%d.%s' % (d.indices[0][0], XYZW[dst_comps(d)[0]])
    return None


def find_vs_position(ins):
    """Find `mov rA.xyz, v0.xyz` ... `mov rA.w, l(1.0)`; returns (index of the w mov, reg A)."""
    reg = None
    body = [(k, i) for k, i in enumerate(ins) if not i.name.startswith('dcl') and i.name != 'customdata']
    for k, i in body[:12]:
        if i.name == 'mov' and i.operands[0].tname == 'r' and i.operands[1].tname == 'v' and i.operands[1].indices[0][0] == 0:
            if dst_comps(i.operands[0]) == [0, 1, 2]:
                reg = i.operands[0].indices[0][0]
        elif reg is not None and i.name == 'mov' and i.operands[0].tname == 'r' and i.operands[0].indices[0][0] == reg \
                and dst_comps(i.operands[0]) == [3] and i.operands[1].type == 4:
            return k, reg
    return None
