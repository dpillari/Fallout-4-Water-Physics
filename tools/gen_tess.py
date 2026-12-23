"""Generate tessellation shader sets (VSMain / HSMain / DSMain) from water vertex shaders.

The domain shader runs the ORIGINAL vertex shader code (decompiled, with the
WaterPhysics displacement injected) on every tessellated vertex, so its outputs
match the original VS exactly and the (replacement) pixel shader is unchanged.

Usage:
  python gen_tess.py OUT_DIR shader1.cso [shader2.cso ...]     # captured shaders
  python gen_tess.py OUT_DIR --fxp Shaders011.fxp              # vanilla water VS
Writes OUT_DIR/tess_<HASH>.hlsl for every vertex shader with a usable hook.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import decompile as dc  # noqa: E402

VS_CODE = [
    'float3 wpRel = float3(dot(cb2[0], r{r}), dot(cb2[1], r{r}), dot(cb2[2], r{r}));  // camera-relative world',
    'float wpH = WP_Height(wpRel.xy + cb12[35].xy);  // cb12[35] = PosAdjust (camera world position)',
    'r{r}.z += wpH / (abs(cb2[2].z) > 1e-4 ? cb2[2].z : 1.0);  // world-space lift -> object space',
]

TEMPLATE = '''
// ---------------------------------------------------------------- tessellation
#ifndef WP_TESS_TOPOLOGY
#define WP_TESS_TOPOLOGY "triangle_cw"
#endif

struct WP_CP
{{
{cp_fields}
}};

struct WP_DSOut
{{
{ds_fields}
}};

struct WP_HSConst
{{
	float edges[3] : SV_TessFactor;
	float inside   : SV_InsideTessFactor;
}};

WP_CP VSMain({vs_params})
{{
	WP_CP c;
{vs_copy}
	return c;
}}

float3 WP_RelWorld(float3 objPos)
{{
	float4 p = float4(objPos, 1.0);
	return float3(dot(cb2[0], p), dot(cb2[1], p), dot(cb2[2], p));
}}

WP_HSConst WP_HSConstFn(InputPatch<WP_CP, 3> p)
{{
	float3 w0 = WP_RelWorld(p[0].{pos}.xyz);
	float3 w1 = WP_RelWorld(p[1].{pos}.xyz);
	float3 w2 = WP_RelWorld(p[2].{pos}.xyz);
	WP_HSConst o;
	o.edges[0] = WP_EdgeFactor(w1, w2);   // edge opposite control point 0
	o.edges[1] = WP_EdgeFactor(w2, w0);
	o.edges[2] = WP_EdgeFactor(w0, w1);
	o.inside   = max(o.edges[0], max(o.edges[1], o.edges[2]));
	return o;
}}

[domain("tri")]
[partitioning("fractional_odd")]
[outputtopology(WP_TESS_TOPOLOGY)]
[outputcontrolpoints(3)]
[patchconstantfunc("WP_HSConstFn")]
[maxtessfactor(64.0)]
WP_CP HSMain(InputPatch<WP_CP, 3> p, uint i : SV_OutputControlPointID)
{{
	return p[i];
}}

[domain("tri")]
WP_DSOut DSMain(WP_HSConst pc, float3 bary : SV_DomainLocation, const OutputPatch<WP_CP, 3> p)
{{
	WP_DSOut o;
{ds_interp}
	WP_OrigVS({ds_args});
	return o;
}}

// ---- geometry-shader refinement (finer than the 64-per-edge tessellation limit)
// DSMainGS only interpolates the inputs; GSMain splits each tessellated triangle into
// an n x n grid (n = wpTess2.x, 1..4) and runs the original VS code on every vertex.
[domain("tri")]
WP_CP DSMainGS(WP_HSConst pc, float3 bary : SV_DomainLocation, const OutputPatch<WP_CP, 3> p)
{{
	WP_CP c;
{gs_interp}
	return c;
}}

WP_CP WP_LerpCP(WP_CP a, WP_CP b, WP_CP c, float u, float v)
{{
	WP_CP o;
{gs_lerp}
	return o;
}}

void WP_EmitCP(WP_CP p, inout TriangleStream<WP_DSOut> os)
{{
	WP_DSOut o;
	WP_OrigVS({gs_args});
	os.Append(o);
}}

// Rows step toward t[1], columns toward t[2]; strips B0,T0,B1,T1,...,Bk keep the
// winding of the input triangle. 4x4 = 4 strips, 9+7+5+3 = 24 vertices.
[maxvertexcount(24)]
void GSMain(triangle WP_CP t[3], inout TriangleStream<WP_DSOut> os)
{{
	const int   n   = WP_GSSplit(WP_RelWorld(t[0].v0.xyz), WP_RelWorld(t[1].v0.xyz), WP_RelWorld(t[2].v0.xyz));
	const float inv = 1.0 / n;
	[loop] for (int j = 0; j < n; ++j) {{
		const int k = n - j;
		[loop] for (int i = 0; i < k; ++i) {{
			WP_EmitCP(WP_LerpCP(t[0], t[1], t[2], j * inv, i * inv), os);        // bottom row
			WP_EmitCP(WP_LerpCP(t[0], t[1], t[2], (j + 1) * inv, i * inv), os);  // top row
		}}
		WP_EmitCP(WP_LerpCP(t[0], t[1], t[2], j * inv, k * inv), os);            // last bottom
		os.RestartStrip();
	}}
}}
'''


def build_tess(blob):
    D = dc.Decompiler(blob)
    D.collect()
    if D.kind != 'vs':
        return None, 'not a vertex shader'
    f = dc.find_vs_position(D.ins)
    if not f or D.cbs.get(2, 0) < 3:
        return None, 'no position hook'
    pos = [e for e in D.isig if e['name'] == 'POSITION']
    if not pos:
        return None, 'no POSITION input'
    idx, reg = f
    hlsl = D.build(inject_after=idx, inject_code=[c.format(r=reg) for c in VS_CODE])

    # Turn `void main(<params with semantics>)` into a plain function WP_OrigVS(...)
    start = hlsl.index('void main(')
    end = hlsl.index('\n{', start)
    params = hlsl[start + len('void main('):end].rstrip(')')
    plain = ', '.join(re.sub(r'\s*:\s*[A-Za-z_][A-Za-z_0-9]*\s*$', '', p.strip())
                      for p in params.split(','))
    plain = re.sub(r'\b(nointerpolation|noperspective|centroid)\s+', '', plain)
    hlsl = hlsl[:start] + 'void WP_OrigVS(' + plain + ')' + hlsl[end:]
    hlsl = hlsl.replace('Instruction-for-instruction translation;',
                        'Tessellation set: VSMain/HSMain/DSMain. Instruction-for-instruction translation;')

    def ty(e):
        n = D.ncomp(e['mask'])
        base = {'int': 'int', 'uint': 'uint'}.get(e['type'], 'float')
        return base if n == 1 else '%s%d' % (base, n)

    ins = D.isig
    outs = D.osig
    cp_fields = '\n'.join('\t%s v%d : WPCP%d;' % (ty(e), e['reg'], e['reg']) for e in ins)
    ds_fields = '\n'.join('\t%s o%d : %s;' % (ty(e) if e['type'] == 'float' else 'float%s' % ('' if D.ncomp(e['mask']) == 1 else D.ncomp(e['mask'])),
                                              e['reg'], D.sem(e)) for e in outs)
    vs_params = ', '.join('%s in_v%d : %s' % (ty(e), e['reg'], D.sem(e)) for e in ins)
    vs_copy = '\n'.join('\tc.v%d = in_v%d;' % (e['reg'], e['reg']) for e in ins)
    ds_interp = '\n'.join('\t%s iv%d = p[0].v%d * bary.x + p[1].v%d * bary.y + p[2].v%d * bary.z;'
                          % (ty(e), e['reg'], e['reg'], e['reg'], e['reg']) for e in ins)
    ds_args = ', '.join(['iv%d' % e['reg'] for e in ins] + ['o.o%d' % e['reg'] for e in outs])
    gs_interp = '\n'.join('\tc.v%d = p[0].v%d * bary.x + p[1].v%d * bary.y + p[2].v%d * bary.z;'
                          % (e['reg'], e['reg'], e['reg'], e['reg']) for e in ins)
    gs_lerp = '\n'.join('\to.v%d = a.v%d + (b.v%d - a.v%d) * u + (c.v%d - a.v%d) * v;'
                        % ((e['reg'],) * 6) for e in ins)
    gs_args = ', '.join(['p.v%d' % e['reg'] for e in ins] + ['o.o%d' % e['reg'] for e in outs])
    return hlsl + TEMPLATE.format(cp_fields=cp_fields, ds_fields=ds_fields, vs_params=vs_params, vs_copy=vs_copy,
                                  pos='v%d' % pos[0]['reg'], ds_interp=ds_interp, ds_args=ds_args,
                                  gs_interp=gs_interp, gs_lerp=gs_lerp, gs_args=gs_args), None


def fnv1a64(b):
    h = 0xcbf29ce484222325
    for x in b:
        h ^= x
        h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF
    return h


if __name__ == '__main__':
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    blobs = []
    args = sys.argv[2:]
    if args[0] == '--fxp':
        src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gen_water.py')).read()
        ns = {'__file__': os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gen_water.py')}
        exec(src.split('fxp, out = sys.argv[1]')[0], ns)
        data = open(args[1], 'rb').read()
        recs = ns['records'](data)
        gid = ns['find_water_group'](recs)
        for r in recs:
            if r['group'] == gid and r['type'] == 'vs':
                blobs.append(data[r['offset']:r['offset'] + r['size']])
    else:
        blobs = [open(p, 'rb').read() for p in args]
    seen = set()
    for blob in blobs:
        h = '%016X' % fnv1a64(blob)
        if h in seen:
            continue
        seen.add(h)
        text, why = build_tess(blob)
        if text is None:
            print('%s  skipped: %s' % (h, why))
            continue
        open(os.path.join(out, 'tess_%s.hlsl' % h), 'w').write(text)
        print('%s  tess set written' % h)
