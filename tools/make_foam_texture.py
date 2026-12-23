"""Generate WaterPhysics' tileable foam texture (procedural, no outside assets).

Output: dist/Data/F4SE/Plugins/WaterPhysics/Foam.bin
  header: b'WPFM', uint32 size, uint32 mipCount, then every mip level as R8G8 rows.
  R = "survival": how long foam lasts at this spot. Equalized so that foam drawn where
      R > 1 - coverage covers exactly that fraction of the surface. As coverage falls the
      foam tears apart the way real foam does: solid sheets -> lace -> veins -> specks.
  G = brightness detail: bright bubble walls, slightly grey bubble interiors.
The tile is 512 px; the shader maps it to FoamTileSize world units (default 300, ~4.3 m),
so bubbles are a few cm and the holes in the lace 10-50 cm.
"""
import struct, sys
import numpy as np

N = 512
rng = np.random.default_rng(7)

def vnoise(cells, seed):
    """Tileable smooth value noise, cells per tile."""
    r = np.random.default_rng(seed).random((cells, cells))
    u = (np.arange(N) + 0.5) * cells / N
    i = np.floor(u).astype(int); f = u - i
    f = f * f * (3 - 2 * f)
    i0, i1 = i % cells, (i + 1) % cells
    fy, fx = f[:, None], f[None, :]
    a = r[np.ix_(i0, i0)]; b = r[np.ix_(i0, i1)]; c = r[np.ix_(i1, i0)]; d = r[np.ix_(i1, i1)]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy

def fbm(base, octs, seed):
    s, w, tot = 0, 1.0, 0
    for o in range(octs):
        s = s + w * vnoise(base * 2 ** o, seed + o); tot += w; w *= 0.5
    return s / tot

def worley(cells, seed, wx=None, wy=None):
    """Tileable cellular noise: returns F1, F2 (in cell units)."""
    r = np.random.default_rng(seed)
    pts = r.random((cells, cells, 2))
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    x = (xx + 0.5) * cells / N; y = (yy + 0.5) * cells / N
    if wx is not None: x = x + wx; y = y + wy
    cx, cy = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - cx, y - cy
    F1 = np.full((N, N), 9.0); F2 = np.full((N, N), 9.0)
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            p = pts[(cy + j) % cells, (cx + i) % cells]
            dx = i + p[..., 0] - fx; dy = j + p[..., 1] - fy
            d = np.sqrt(dx * dx + dy * dy)
            F2 = np.where(d < F1, F1, np.minimum(F2, d)); F1 = np.minimum(F1, d)
    return F1, F2

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

# Warp field (tileable) so nothing looks like a grid.
wx = (fbm(4, 3, 11) - 0.5) * 2.2
wy = (fbm(4, 3, 23) - 0.5) * 2.2

patches = fbm(3, 4, 101)                                       # big sheets and gaps
F1a, F2a = worley(9, 201, wx, wy);   lace1 = 1 - ss(0.0, 0.22, F2a - F1a)   # big lace (holes ~40 cm)
F1b, F2b = worley(20, 202, wx * 1.6, wy * 1.6); lace2 = 1 - ss(0.0, 0.18, F2b - F1b)  # small lace
F1c, F2c = worley(70, 301);  walls1 = 1 - ss(0.0, 0.25, F2c - F1c)       # bubbles ~5 cm
F1d, F2d = worley(150, 302); walls2 = 1 - ss(0.0, 0.3, F2d - F1d)        # bubbles ~2 cm
grain = vnoise(256, 401)

lace = np.maximum(lace1 * (0.55 + 0.45 * fbm(6, 2, 501)), lace2 * 0.8)
surv = 0.60 * patches + 0.28 * lace * (0.2 + 1.5 * patches) + 0.08 * walls1 + 0.04 * walls2 + 0.03 * grain
# Equalize: rank -> 0..1, so coverage c gives exactly fraction c of foam.
flat = surv.ravel(); order = np.argsort(flat, kind='stable')
eq = np.empty_like(flat); eq[order] = np.linspace(0, 1, flat.size)
R = eq.reshape(N, N)
G = np.clip(0.62 + 0.22 * walls1 + 0.12 * walls2 + 0.08 * (grain - 0.5) + 0.1 * (fbm(16, 2, 601) - 0.5), 0, 1)

def mips(a):
    out = [a]
    while out[-1].shape[0] > 1:
        m = out[-1]; out.append(0.25 * (m[0::2, 0::2] + m[1::2, 0::2] + m[0::2, 1::2] + m[1::2, 1::2]))
    return out

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'dist/Data/F4SE/Plugins/WaterPhysics/Foam.bin'
    mr, mg = mips(R), mips(G)
    with open(out, 'wb') as f:
        f.write(b'WPFM' + struct.pack('<II', N, len(mr)))
        for r_, g_ in zip(mr, mg):
            rg = np.stack([r_, g_], -1)
            f.write(np.round(np.clip(rg, 0, 1) * 255).astype(np.uint8).tobytes())
    np.save('/tmp/foamtex/R.npy', R); np.save('/tmp/foamtex/G.npy', G)
    print('wrote', out, len(mr), 'mips')
