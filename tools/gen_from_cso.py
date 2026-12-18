"""Generate WaterPhysics replacement shaders from captured .cso files.

Use this for water shaders that aren't vanilla, e.g. Community Shaders' recompiled
water. Get the .cso files from an in-game F10 capture (Data/F4SE/Plugins/
WaterPhysics/shaders, or MO2's overwrite folder), then:

  python gen_from_cso.py OUT_DIR path/to/vs_XXXX.cso path/to/ps_YYYY.cso ...

Writes OUT_DIR/vs_XXXX.hlsl / ps_YYYY.hlsl and prints the hashes to add to
WaterVertexShaders= / WaterPixelShaders= in WaterPhysics.ini.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import decompile as dc  # noqa: E402

VS_CODE = [
    'float3 wpRel = float3(dot(cb2[0], r{r}), dot(cb2[1], r{r}), dot(cb2[2], r{r}));  // camera-relative world',
    'float wpH = WP_Height(wpRel.xy + cb12[35].xy);  // cb12[35] = PosAdjust (camera world position)',
    'r{r}.z += wpH / (abs(cb2[2].z) > 1e-4 ? cb2[2].z : 1.0);  // world-space lift -> object space',
]
REFR_CODE = [
    'float2 wpRefXY = v{v}.xy + cb12[35].xy;',
    '{d} += WP_RefractionOffset(wpRefXY, length(v{v}.xyz));  // waves bend what is seen through the water',
]
END_CODE = [
    'o0.xyz = WP_Caustics(o0.xyz, v{p}.xyz, cb0[3].rgb * max(cb0[2].w, 0.0));  // light patterns on the bottom',
    'o0.xyz = WP_DepthColor(o0.xyz, length(v{p}.xyz));  // shallow/deep tint by water thickness',
    'o0.xyz += WP_SunEffects(normalize(-v{k}.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // glitter + light through waves',
]
DEPTH_CODE = ['wpSceneDist = {d}; wpHaveDepth = true;  // camera -> scene behind the water']
PS_CODE = [
    'float2 wpWorldXY = v{v}.xy + cb12[35].xy;  // camera-relative position + PosAdjust',
    '{n} = WP_PerturbNormal({n}, wpWorldXY);',
    'wpN = {n}; wpXY = wpWorldXY; wpHaveN = true;',
]


def generate(path, out_dir):
    name = os.path.splitext(os.path.basename(path))[0]
    D = dc.Decompiler(open(path, 'rb').read())
    D.collect()
    if D.kind == 'vs':
        f = dc.find_vs_position(D.ins)
        if not f or D.cbs.get(2, 0) < 3 or 12 not in D.cbs:
            return name, None
        idx, reg = f
        code = [c.format(r=reg) for c in VS_CODE]
    else:
        pos = [e for e in D.isig if e['name'] == 'TEXCOORD' and e['idx'] == 0]
        f = dc.find_ps_normal(D.ins, view_input=pos[0]['reg']) if pos else None
        if not f:
            return name, None
        idx, nreg = f
        v = pos[0]['reg']
        hooks = {idx: [c.format(v=v, n=nreg) for c in PS_CODE]}
        rf = dc.find_ps_refraction(D.ins, idx, nreg)
        if rf:
            hooks[rf[0]] = [c.format(v=v, d=rf[1]) for c in REFR_CODE]
        oi, vk = dc.find_ps_output(D.ins), dc.find_ps_view_input(D.ins)
        if oi is not None and vk is not None and D.cbs.get(0, 0) >= 4 and D.cbs.get(12, 0) >= 3:
            hooks[oi] = [c.format(k=vk, p=v) for c in END_CODE]
        sd = dc.find_ps_scene_distance(D.ins)
        if sd and sd[0] not in hooks:
            hooks[sd[0]] = [c.format(d=sd[1]) for c in DEPTH_CODE]
        hlsl = D.build(inject_after=hooks)
        hlsl = hlsl.replace('from Fallout 4 vanilla water', 'from captured water')
        open(os.path.join(out_dir, name + '.hlsl'), 'w').write(hlsl)
        return name, idx
    hlsl = D.build(inject_after=idx, inject_code=code)
    hlsl = hlsl.replace('from Fallout 4 vanilla water', 'from captured water')
    open(os.path.join(out_dir, name + '.hlsl'), 'w').write(hlsl)
    return name, idx


if __name__ == '__main__':
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    vs, ps = [], []
    for p in sys.argv[2:]:
        name, hook = generate(p, out)
        kind, h = name.split('_', 1)
        print('%-24s %s' % (name, 'hooked at #%d' % hook if hook is not None else 'NO HOOK FOUND (skipped)'))
        if hook is not None:
            (vs if kind == 'vs' else ps).append(h.upper())
    print('WaterVertexShaders += ' + ','.join(vs))
    print('WaterPixelShaders  += ' + ','.join(ps))
