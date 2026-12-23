"""Generate WaterPhysics replacement shaders for every Fallout 4 water shader.

Usage:
  python ba2.py "Fallout4 - Shaders.ba2" extracted
  python gen_water.py extracted/ShadersFX/Shaders011.fxp out
  (copy out/Shaders/replace/* and the two lines of out/ini_lines.txt into the mod)
  python patch_sun.py out/Shaders/replace   (physical Fresnel + sun highlight hooks)
  (the foam call is part of END_CODE below; tools/patch_foam.py adds it to older output)

Outputs (to argv[2]):
  Shaders/replace/vs_<HASH>.hlsl, ps_<HASH>.hlsl  - decompiled + physics injected
  vanilla_asm/<vs|ps>_<HASH>.asm                   - original disassembly for reference
  water_shaders.csv                                - index, type, hash, hook info
  ini_lines.txt                                    - WaterVertexShaders= / WaterPixelShaders=
"""
import csv, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import decompile as dc, dxbc, sm5  # noqa: E401


def fnv1a64(b):
    h = 0xcbf29ce484222325
    for x in b:
        h ^= x
        h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF
    return h


def records(data):
    """Split an .fxp into shaders. Each shader is preceded by a 0x11223344 record header;
    a 20-byte group header (5 counts: VS, HS, DS, PS, CS) starts each engine shader type."""
    out, i, prev_end, group = [], 0, 0, -1
    while True:
        j = data.find(b'DXBC', i)
        if j < 0:
            return out
        m = data.rfind(b'\x44\x33\x22\x11', max(0, j - 128), j)
        if m - prev_end > 0:
            group += 1
        size = struct.unpack_from('<I', data, j + 24)[0]
        info = dxbc.shader_info(data[j:j + size])
        info.update(group=group, offset=j, size=size)
        out.append(info)
        prev_end = i = j + size


def find_water_group(recs):
    """Water group: vertex shaders whose only inputs are POSITION (+TEXCOORD0/COLOR0) and that
    output a camera-relative POSITION0; pixel shaders sampling t4/t5/t6 normal maps."""
    from collections import Counter
    score = Counter()
    for r in recs:
        if r['type'] == 'vs' and any(o['name'] == 'POSITION' for o in r.get('outputs', [])) and \
                all(e['name'] in ('POSITION', 'TEXCOORD', 'COLOR') for e in r.get('inputs', [])):
            score[r['group']] += 1
    return score.most_common(1)[0][0]


REFR_CODE = [
    'float2 wpRefXY = v{v}.xy + cb12[35].xy;',
    '{d} += WP_RefractionOffset(wpRefXY, length(v{v}.xyz));  // waves bend what is seen through the water',
]
END_CODE = [
    'o0.xyz = WP_Caustics(o0.xyz, v{p}.xyz, cb0[3].rgb * max(cb0[2].w, 0.0));  // light patterns on the bottom',
    'o0.xyz = WP_DepthColor(o0.xyz, length(v{p}.xyz));  // shallow/deep tint by water thickness',
    'o0.xyz += WP_SunEffects(normalize(-v{k}.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // glitter + light through waves',
    'o0.xyz = WP_Foam(o0.xyz, normalize(-v{k}.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // white water',
]
DEPTH_CODE = ['wpSceneDist = {d}; wpHaveDepth = true;  // camera -> scene behind the water']

fxp, out = sys.argv[1], sys.argv[2]
data = open(fxp, 'rb').read()
recs = records(data)
gid = int(sys.argv[3]) if len(sys.argv) > 3 else find_water_group(recs)
print('water shader group:', gid)
water = [r for r in recs if r['group'] == gid]

os.makedirs(os.path.join(out, 'Shaders', 'replace'), exist_ok=True)
os.makedirs(os.path.join(out, 'vanilla_asm'), exist_ok=True)
rows, vs_hashes, ps_hashes = [], [], []

for k, r in enumerate(water):
    blob = data[r['offset']:r['offset'] + r['size']]
    h = '%016X' % fnv1a64(blob)
    D = dc.Decompiler(blob)
    D.collect()
    asm = sm5.disassemble(D.code)
    open(os.path.join(out, 'vanilla_asm', '%s_%s.asm' % (D.kind, h)), 'w').write(asm)

    hook, code = None, None
    if D.kind == 'vs':
        f = dc.find_vs_position(D.ins)
        if f and 2 in D.cbs and D.cbs[2] >= 3:
            idx, reg = f
            code = [
                'float3 wpRel = float3(dot(cb2[0], r%d), dot(cb2[1], r%d), dot(cb2[2], r%d));  // camera-relative world' % (reg, reg, reg),
                'float wpH = WP_Height(wpRel.xy + cb12[35].xy);  // cb12[35] = camera world position',
                'r%d.z += wpH / (abs(cb2[2].z) > 1e-4 ? cb2[2].z : 1.0);  // world-space lift -> object space' % reg,
            ]
            hook = 'displace r%d after #%d' % (reg, idx)
    else:
        pos = [e for e in D.isig if e['name'] == 'TEXCOORD' and e['idx'] == 0]
        f = dc.find_ps_normal(D.ins, view_input=pos[0]['reg']) if pos else None
        if f:
            idx, nreg = f
            v = pos[0]['reg']
            code = [
                'float2 wpWorldXY = v%d.xy + cb12[35].xy;  // camera-relative position + camera position' % v,
                '%s = WP_PerturbNormal(%s, wpWorldXY);' % (nreg, nreg),
                'wpN = %s; wpXY = wpWorldXY; wpHaveN = true;' % nreg,
            ]
            hook = 'perturb %s after #%d' % (nreg, idx)
            rf = dc.find_ps_refraction(D.ins, idx, nreg)
            hooks = {idx: code}
            if rf:
                hooks[rf[0]] = [c.format(v=v, d=rf[1]) for c in REFR_CODE]
                hook += ', refraction %s after #%d' % (rf[1], rf[0])
            oi, vk = dc.find_ps_output(D.ins), dc.find_ps_view_input(D.ins)
            if oi is not None and vk is not None and D.cbs.get(0, 0) >= 4 and D.cbs.get(12, 0) >= 3:
                hooks[oi] = [c.format(k=vk, p=v) for c in END_CODE]
                hook += ', sun effects after #%d' % oi
            sd = dc.find_ps_scene_distance(D.ins)
            if sd and sd[0] not in hooks:
                hooks[sd[0]] = [c.format(d=sd[1]) for c in DEPTH_CODE]
                hook += ', depth after #%d' % sd[0]
            code = hooks

    if code:
        hlsl = D.build(inject_after=code) if isinstance(code, dict) else D.build(inject_after=idx, inject_code=code)
        open(os.path.join(out, 'Shaders', 'replace', '%s_%s.hlsl' % (D.kind, h)), 'w').write(hlsl)
        lst = vs_hashes if D.kind == 'vs' else ps_hashes
        if h not in lst:
            lst.append(h)
    rows.append(dict(index=k, type=D.kind, hash=h, instructions=r['ninstr'], hook=hook or 'none (no normal map / position path)'))

with open(os.path.join(out, 'water_shaders.csv'), 'w', newline='') as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
    w.writeheader()
    w.writerows(rows)
open(os.path.join(out, 'ini_lines.txt'), 'w').write(
    'WaterVertexShaders=%s\nWaterPixelShaders=%s\n' % (','.join(vs_hashes), ','.join(ps_hashes)))
print('VS replaced', len(vs_hashes), 'PS replaced', len(ps_hashes), 'of', len(water))
