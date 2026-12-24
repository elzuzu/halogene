"""Textures d'effets, calculées : assets/fx/noise.png (R volutes, G nuage, B cellules, A grain fin ; raccord parfait) et scorch.png (brûlure au sol)."""
import numpy as np, pathlib
from PIL import Image
O = pathlib.Path(__file__).resolve().parent.parent / "assets/fx"; O.mkdir(exist_ok=True); S = 512; R = np.random.default_rng(11); Y, X = np.mgrid[0:S, 0:S] / S
def perlin(f):
    a = R.random((f, f)) * 2 * np.pi; x, y = X * f, Y * f; i, j = x.astype(int), y.astype(int); u, v = x - i, y - j; F = lambda t: t**3 * (t * (t * 6 - 15) + 10)
    g = lambda p, q: np.cos(a[(j + q) % f, (i + p) % f]) * (u - p) + np.sin(a[(j + q) % f, (i + p) % f]) * (v - q)
    return (g(0, 0) * (1 - F(u)) + g(1, 0) * F(u)) * (1 - F(v)) + (g(0, 1) * (1 - F(u)) + g(1, 1) * F(u)) * F(v)
def norm(a): lo, hi = np.percentile(a, (1, 99)); return np.clip((a - lo) / (hi - lo), 0, 1)
bil = norm(-sum(abs(perlin(4 * 2**i)) * .55**i for i in range(6))); fbm = norm(sum(perlin(4 * 2**i) * .5**i for i in range(6))); fin = norm(sum(perlin(16 * 2**i) * .6**i for i in range(4)))
P = R.random((40, 2)); d = np.min([np.hypot((X - p[0] + .5) % 1 - .5, (Y - p[1] + .5) % 1 - .5) for p in P], 0)
Image.fromarray((np.dstack([bil, fbm, 1 - norm(d), fin]) * 255).astype(np.uint8), "RGBA").save(O / "noise.png")
x, y = X * 2 - 1, Y * 2 - 1; r = np.hypot(x, y); a = np.arctan2(y, x); ray = sum(np.cos(a * k + R.random() * 6.3) * w for k, w in ((5, .06), (9, .06), (17, .05), (31, .04)))
m = np.clip(1.25 - (r + ray + (fbm - .5) * .5) * 1.55, 0, 1) ** 1.2 * np.clip((1 - r) * 5, 0, 1) * (.65 + .35 * bil)
Image.fromarray((np.dstack([np.full_like(m, .012), np.full_like(m, .010), np.full_like(m, .010), m * .92]) * 255).astype(np.uint8), "RGBA").save(O / "scorch.png")
