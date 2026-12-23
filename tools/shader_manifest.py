"""Write Shaders/compiled/manifest.txt: '<file stem> <fnv1a64 hex>' per shader source.

The hash covers the shader file followed by WaterInject.hlsli (which every shader includes),
byte for byte. The plugin computes the same hash and only uses a precompiled .cso when it
matches, so an edited shader (or edited include) is compiled in the game instead.
"""
import os, sys

def fnv(data, h=0xcbf29ce484222325):
    for b in data:
        h ^= b
        h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF
    return h

root = sys.argv[1] if len(sys.argv) > 1 else 'dist/Data/F4SE/Plugins/WaterPhysics/Shaders'
inc = open(os.path.join(root, 'WaterInject.hlsli'), 'rb').read()
files = [os.path.join(root, 'Underwater.hlsl'), os.path.join(root, 'Splash.hlsl')] + sorted(
    os.path.join(root, 'replace', f) for f in os.listdir(os.path.join(root, 'replace')) if f.endswith('.hlsl'))
out = os.path.join(root, 'compiled')
os.makedirs(out, exist_ok=True)
with open(os.path.join(out, 'manifest.txt'), 'w', newline='\n') as m:
    for f in files:
        h = fnv(inc, fnv(open(f, 'rb').read()))
        m.write(f"{os.path.splitext(os.path.basename(f))[0]} {h:016x}\n")
print(len(files), 'shader sources hashed')
