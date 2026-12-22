#!/usr/bin/env python3
"""patch_sun.py - hooks the physical Fresnel and sun highlight into the generated water
pixel shaders (dist/.../Shaders/replace/ps_*.hlsl). Run after gen_water.py. Safe to run
again: files already patched are skipped.

In every water pixel shader the game computes
  reflection weight = Schlick Fresnel * cb1[8].y          (cb1[8].y = "reflection amount")
  sun highlight     = sun * pow(R.L, power) * cb1[1].w + sparkle
Those two lines are wrapped in WP_Fresnel(...) / WP_SunSpecular(...) (WaterInject.hlsli),
which return the vanilla value when the feature is off.

  python tools/patch_sun.py [folder]
"""
import glob
import os
import re
import sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
folder = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, 'dist', 'Data', 'F4SE', 'Plugins', 'WaterPhysics', 'Shaders', 'replace')

FRES = re.compile(r'^(\s*)(r\d+\.[xyzw]) = (r\d+\.[xyzw]) \* cb1\[8\]\.y;\s*$', re.M)
SPEC = re.compile(r'^(\s*)(r\d+)\.xyz = (r\d+)\.xyz \* cb1\[1\]\.www \+ (r\d+)\.xyz;\s*$', re.M)

total = {'fresnel': 0, 'sun': 0, 'files': 0}
for path in sorted(glob.glob(os.path.join(folder, 'ps_*.hlsl'))):
    s = open(path).read()
    if 'WP_Fresnel' in s or 'WP_SunSpecular' in s:
        continue
    mpos = re.search(r'float2 wpWorldXY = v(\d+)\.xy', s)
    if not mpos:
        continue  # no normal hook in this shader (depth/mask pass)
    p = mpos.group(1)
    s = s.replace('wpHaveN = true;', 'wpHaveN = true; wpV = normalize(-v%s.xyz);' % p, 1)
    nf = ns = 0
    s, nf = FRES.subn(lambda m: '%s// >>> WaterPhysics physical Fresnel\n%s%s = WP_Fresnel(%s * cb1[8].y);' % (m.group(1), m.group(1), m.group(2), m.group(3)), s)
    mk = re.search(r'WP_SunEffects\(normalize\(-v(\d+)\.xyz\)', s)
    if mk:
        k = mk.group(1)
        s, ns = SPEC.subn(lambda m: '%s// >>> WaterPhysics physical sun highlight\n%s%s.xyz = WP_SunSpecular(%s.xyz * cb1[1].www + %s.xyz, normalize(-v%s.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);'
                          % (m.group(1), m.group(1), m.group(2), m.group(3), m.group(4), k), s)
    if nf or ns:
        open(path, 'w').write(s)
        total['files'] += 1
        total['fresnel'] += nf
        total['sun'] += ns
        print('%s: fresnel %d, sun %d' % (os.path.basename(path), nf, ns))
print('patched %(files)d shaders (%(fresnel)d Fresnel, %(sun)d sun highlight)' % total)
