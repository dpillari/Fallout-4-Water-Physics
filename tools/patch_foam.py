#!/usr/bin/env python3
"""patch_foam.py - adds the foam call (WP_Foam, WaterInject.hlsli) after the sun effects in
every generated water pixel shader. Run after gen_water.py; safe to run again.

  python tools/patch_foam.py [folder]
"""
import glob, os, re, sys

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
folder = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, 'dist', 'Data', 'F4SE', 'Plugins', 'WaterPhysics', 'Shaders', 'replace')
LINE = re.compile(r'^(\s*)o0\.xyz \+= WP_SunEffects\(normalize\(-v(\d+)\.xyz\), cb12\[0\], cb12\[1\], cb12\[2\], cb0\[2\], cb0\[3\]\);[^\n]*$', re.M)
n = 0
for path in sorted(glob.glob(os.path.join(folder, 'ps_*.hlsl'))):
    s = open(path).read()
    if 'WP_Foam(' in s:
        continue
    s2, k = LINE.subn(lambda m: m.group(0) + '\n%so0.xyz = WP_Foam(o0.xyz, normalize(-v%s.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // white water'
                      % (m.group(1), m.group(2)), s)
    if k:
        open(path, 'w').write(s2)
        n += 1
print('foam added to %d shaders' % n)
