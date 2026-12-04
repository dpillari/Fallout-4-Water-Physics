"""SM4/SM5 shader bytecode parser + disassembler (fxc-style text).

Parses the SHDR/SHEX token stream into Instruction objects with Operand lists.
Used both for human-readable .asm and by the HLSL decompiler.
"""
import struct

OPCODES = {
    0: 'add', 1: 'and', 2: 'break', 3: 'breakc', 4: 'call', 5: 'callc', 6: 'case', 7: 'continue',
    8: 'continuec', 9: 'cut', 10: 'default', 11: 'deriv_rtx', 12: 'deriv_rty', 13: 'discard', 14: 'div',
    15: 'dp2', 16: 'dp3', 17: 'dp4', 18: 'else', 19: 'emit', 20: 'emitthencut', 21: 'endif', 22: 'endloop',
    23: 'endswitch', 24: 'eq', 25: 'exp', 26: 'frc', 27: 'ftoi', 28: 'ftou', 29: 'ge', 30: 'iadd', 31: 'if',
    32: 'ieq', 33: 'ige', 34: 'ilt', 35: 'imad', 36: 'imax', 37: 'imin', 38: 'imul', 39: 'ine', 40: 'ineg',
    41: 'ishl', 42: 'ishr', 43: 'itof', 44: 'label', 45: 'ld', 46: 'ld_ms', 47: 'log', 48: 'loop', 49: 'lt',
    50: 'mad', 51: 'min', 52: 'max', 53: 'customdata', 54: 'mov', 55: 'movc', 56: 'mul', 57: 'ne', 58: 'nop',
    59: 'not', 60: 'or', 61: 'resinfo', 62: 'ret', 63: 'retc', 64: 'round_ne', 65: 'round_ni', 66: 'round_pi',
    67: 'round_z', 68: 'rsq', 69: 'sample', 70: 'sample_c', 71: 'sample_c_lz', 72: 'sample_l', 73: 'sample_d',
    74: 'sample_b', 75: 'sqrt', 76: 'switch', 77: 'sincos', 78: 'udiv', 79: 'ult', 80: 'uge', 81: 'umul',
    82: 'umad', 83: 'umax', 84: 'umin', 85: 'ushr', 86: 'utof', 87: 'xor',
    88: 'dcl_resource', 89: 'dcl_constantbuffer', 90: 'dcl_sampler', 91: 'dcl_index_range',
    95: 'dcl_input', 96: 'dcl_input_sgv', 97: 'dcl_input_siv', 98: 'dcl_input_ps', 99: 'dcl_input_ps_sgv',
    100: 'dcl_input_ps_siv', 101: 'dcl_output', 102: 'dcl_output_sgv', 103: 'dcl_output_siv', 104: 'dcl_temps',
    105: 'dcl_indexable_temp', 106: 'dcl_global_flags', 107: 'lod', 108: 'gather4', 109: 'sample_pos',
    110: 'sample_info', 121: 'deriv_rtx_coarse', 122: 'deriv_rtx_fine', 123: 'deriv_rty_coarse',
    124: 'deriv_rty_fine', 125: 'gather4_c', 126: 'gather4_po', 127: 'gather4_po_c', 128: 'rcp',
    129: 'f32tof16', 130: 'f16tof32', 133: 'countbits', 134: 'firstbit_hi', 135: 'firstbit_lo',
    136: 'firstbit_shi', 137: 'ubfe', 138: 'ibfe', 139: 'bfi', 140: 'bfrev', 141: 'swapc',
}

OPERAND_TYPES = {0: 'r', 1: 'v', 2: 'o', 3: 'x', 4: 'l', 6: 's', 7: 't', 8: 'cb', 9: 'icb', 12: 'oDepth', 13: 'null',
                 11: 'vPrim', 28: 'vCoverage', 35: 'vThreadID'}
RES_DIMS = {1: 'buffer', 2: 'texture1d', 3: 'texture2d', 4: 'texture2dms', 5: 'texture3d', 6: 'texturecube',
            7: 'texture1darray', 8: 'texture2darray', 9: 'texture2dmsarray', 10: 'texturecubearray'}
RET_TYPES = {1: 'unorm', 2: 'snorm', 3: 'sint', 4: 'uint', 5: 'float'}
INTERP = {0: '', 1: 'constant', 2: 'linear', 3: 'linear centroid', 4: 'linear noperspective',
          5: 'linear noperspective centroid', 6: 'linear sample', 7: 'linear noperspective sample'}
SYSNAMES = {1: 'position', 2: 'clip_distance', 3: 'cull_distance', 6: 'vertex_id', 8: 'instance_id',
            9: 'is_front_face', 10: 'sampleIndex'}
XYZW = 'xyzw'


class Operand:
    __slots__ = ('type', 'ncomp', 'mode', 'mask', 'swizzle', 'select', 'indices', 'imm', 'neg', 'abs')

    def __init__(self):
        self.type = 0
        self.ncomp = 0
        self.mode = 0
        self.mask = 0xF
        self.swizzle = (0, 1, 2, 3)
        self.select = 0
        self.indices = []   # list of (imm or None, Operand or None)
        self.imm = None     # list of raw uint32 for immediates
        self.neg = False
        self.abs = False

    @property
    def tname(self):
        return OPERAND_TYPES.get(self.type, 'op%d' % self.type)

    def comps(self):
        """Component indices this operand reads (swizzle/select) or writes (mask)."""
        if self.ncomp == 1:
            return [0]
        if self.mode == 0:
            return [i for i in range(4) if self.mask & (1 << i)]
        if self.mode == 1:
            return list(self.swizzle)
        return [self.select]

    def comp_str(self):
        if self.ncomp != 2:
            return ''
        if self.mode == 0:
            return '.' + ''.join(XYZW[i] for i in range(4) if self.mask & (1 << i)) if self.mask != 0xF else ''
        if self.mode == 1:
            return '.' + ''.join(XYZW[i] for i in self.swizzle)
        return '.' + XYZW[self.select]

    def text(self):
        if self.type == 4:
            vals = []
            for u in self.imm:
                f = struct.unpack('<f', struct.pack('<I', u))[0]
                vals.append(('%.6f' % f) if (u & 0x7F800000) not in (0, 0x7F800000) or u == 0 else '%d' % struct.unpack('<i', struct.pack('<I', u))[0])
            s = 'l(%s)' % ', '.join(vals)
        else:
            s = self.tname
            if self.indices:
                parts = []
                for i, (imm, rel) in enumerate(self.indices):
                    if rel is not None:
                        parts.append(rel.text() + (' + %d' % imm if imm else ''))
                    else:
                        parts.append(str(imm))
                if self.type in (8, 9, 3) or len(parts) > 1:
                    s += parts[0] if self.type != 9 else ''
                    s += ''.join('[%s]' % p for p in parts[1:]) if self.type != 9 else '[%s]' % parts[0]
                else:
                    s += parts[0]
            s += self.comp_str()
        if self.abs:
            s = '|%s|' % s
        if self.neg:
            s = '-' + s
        return s


class Instruction:
    def __init__(self, opcode, token):
        self.opcode = opcode
        self.name = OPCODES.get(opcode, 'op_%d' % opcode)
        self.token = token
        self.operands = []
        self.sat = bool(token & (1 << 13))
        self.test_nz = bool(token & (1 << 18))
        self.extra = {}

    def text(self):
        n = self.name
        if self.name in ('if', 'breakc', 'discard', 'continuec', 'retc', 'callc'):
            n += '_nz' if self.test_nz else '_z'
        if self.sat:
            n += '_sat'
        if 'offset' in self.extra:
            n += '_aoffimmi(%d,%d,%d)' % self.extra['offset']
        if self.name == 'dcl_resource':
            return 'dcl_resource_%s (%s) %s' % (self.extra['dim'], self.extra['ret'], self.operands[0].text())
        if self.name == 'dcl_constantbuffer':
            o = self.operands[0]
            return 'dcl_constantbuffer CB%d[%d], %s' % (o.indices[0][0], o.indices[1][0], 'dynamicIndexed' if self.extra.get('dyn') else 'immediateIndexed')
        if self.name == 'dcl_temps':
            return 'dcl_temps %d' % self.extra['n']
        if self.name in ('dcl_input_ps', 'dcl_input_ps_siv', 'dcl_input_ps_sgv'):
            s = '%s %s %s' % (self.name, INTERP.get(self.extra.get('interp', 0), ''), self.operands[0].text())
            if 'sys' in self.extra:
                s += ', ' + SYSNAMES.get(self.extra['sys'], str(self.extra['sys']))
            return s
        if 'sys' in self.extra:
            return '%s %s, %s' % (self.name, self.operands[0].text(), SYSNAMES.get(self.extra['sys'], str(self.extra['sys'])))
        if self.name == 'dcl_global_flags':
            return 'dcl_globalFlags 0x%x' % self.extra['flags']
        if self.name == 'customdata':
            return 'dcl_immediateConstantBuffer { %d values }' % len(self.extra.get('icb', []))
        if self.name == 'dcl_indexable_temp':
            return 'dcl_indexableTemp x%d[%d], %d' % self.extra['x']
        return n + (' ' + ', '.join(o.text() for o in self.operands) if self.operands else '')


def parse_operand(toks, p):
    t = toks[p]
    p += 1
    o = Operand()
    o.ncomp = t & 3
    o.type = (t >> 12) & 0xFF
    if o.ncomp == 2:
        o.mode = (t >> 2) & 3
        if o.mode == 0:
            o.mask = (t >> 4) & 0xF
        elif o.mode == 1:
            o.swizzle = tuple((t >> (4 + 2 * i)) & 3 for i in range(4))
        else:
            o.select = (t >> 4) & 3
    dim = (t >> 20) & 3
    reps = [(t >> 22) & 7, (t >> 25) & 7, (t >> 28) & 7]
    ext = t & 0x80000000
    while ext:
        e = toks[p]
        p += 1
        if e & 0x3F == 1:
            mod = (e >> 6) & 0xFF
            o.neg = mod in (1, 3)
            o.abs = mod in (2, 3)
        ext = e & 0x80000000
    if o.type == 4:
        n = 1 if o.ncomp == 1 else 4
        o.imm = list(toks[p:p + n])
        p += n
        return o, p
    for d in range(dim):
        rep = reps[d]
        imm, rel = 0, None
        if rep in (0, 3):
            imm = toks[p]
            p += 1
        elif rep == 1:
            imm = toks[p] | (toks[p + 1] << 32)
            p += 2
        if rep in (2, 3):
            rel, p = parse_operand(toks, p)
        o.indices.append((imm, rel))
    return o, p


def parse(code):
    ver, length = struct.unpack_from('<II', code, 0)
    toks = struct.unpack_from('<%dI' % length, code, 0)
    prog = (ver >> 16)
    out = []
    p = 2
    while p < length:
        t = toks[p]
        op = t & 0x7FF
        if op == 53:  # customdata
            ln = toks[p + 1]
            ins = Instruction(op, t)
            cls = t >> 11
            if cls == 3:
                ins.extra['icb'] = list(toks[p + 2:p + ln])
            out.append(ins)
            p += ln
            continue
        ln = (t >> 24) & 0x7F
        end = p + ln
        ins = Instruction(op, t)
        q = p + 1
        ext = t & 0x80000000
        while ext:
            e = toks[q]
            q += 1
            et = e & 0x3F
            if et == 1:
                def s4(v):
                    return v - 16 if v & 8 else v
                ins.extra['offset'] = (s4((e >> 9) & 0xF), s4((e >> 13) & 0xF), s4((e >> 17) & 0xF))
            elif et == 2:
                ins.extra['resdim'] = (e >> 6) & 0x1F
            ext = e & 0x80000000
        if ins.name == 'dcl_temps':
            ins.extra['n'] = toks[q]
        elif ins.name == 'dcl_global_flags':
            ins.extra['flags'] = (t >> 11) & 0x1FFF
        elif ins.name == 'dcl_indexable_temp':
            ins.extra['x'] = (toks[q], toks[q + 1], toks[q + 2])
        elif ins.name in ('dcl_resource',):
            ins.extra['dim'] = RES_DIMS.get((t >> 11) & 0x1F, '?')
            o, q = parse_operand(toks, q)
            ins.operands.append(o)
            rt = toks[q]
            ins.extra['ret'] = ','.join(RET_TYPES.get((rt >> (4 * i)) & 0xF, '?') for i in range(4))
        elif ins.name == 'dcl_constantbuffer':
            ins.extra['dyn'] = bool((t >> 11) & 1)
            o, q = parse_operand(toks, q)
            ins.operands.append(o)
        elif ins.name in ('dcl_input_ps', 'dcl_input_ps_siv', 'dcl_input_ps_sgv'):
            ins.extra['interp'] = (t >> 11) & 0xF
            o, q = parse_operand(toks, q)
            ins.operands.append(o)
            if q < end:
                ins.extra['sys'] = toks[q]
        elif ins.name in ('dcl_input_siv', 'dcl_input_sgv', 'dcl_output_siv', 'dcl_output_sgv'):
            o, q = parse_operand(toks, q)
            ins.operands.append(o)
            ins.extra['sys'] = toks[q]
        elif ins.name == 'dcl_sampler':
            ins.extra['mode'] = (t >> 11) & 0xF
            o, q = parse_operand(toks, q)
            ins.operands.append(o)
        else:
            while q < end:
                o, q = parse_operand(toks, q)
                ins.operands.append(o)
        out.append(ins)
        p = end
    return prog, out


def disassemble(code):
    prog, ins = parse(code)
    lines = ['%s_5_0' % {0: 'ps', 1: 'vs'}.get(prog, '?s')]
    depth = 0
    n = 0
    for i in ins:
        if i.name in ('endif', 'endloop', 'else', 'endswitch', 'case', 'default'):
            depth -= 1
        prefix = '' if i.name.startswith('dcl') or i.name == 'customdata' else '%3d: ' % n
        if prefix:
            n += 1
        lines.append(prefix + '  ' * max(depth, 0) + i.text())
        if i.name in ('if', 'loop', 'else', 'switch', 'case', 'default'):
            depth += 1
    return '\n'.join(lines)
