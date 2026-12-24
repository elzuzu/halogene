"""tools/facades_src/*.png -> assets/img/arch/ : couleur + masque de vitre (alpha), relief + rugosité, toits, pièces.
usage : python tools/bake_facades.py"""
import pathlib, numpy as np
from PIL import Image
from scipy import ndimage as nd
R = pathlib.Path(__file__).resolve().parent; S = R / "facades_src"; O = R.parent / "assets/img/arch"; O.mkdir(exist_ok=True)
def load(n, size): return np.asarray(Image.open(S / f"{n}.png").convert("RGB").resize(size, Image.LANCZOS), np.float32) / 255
def save(n, a): Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(O / f"{n}.png")
def green(a):
    return np.clip((a[..., 1] - np.maximum(a[..., 0], a[..., 2]) - .12) / .3, 0, 1)
def cuts(p, k):
    """Coupures entre travées : milieu de la plus large zone sans vitre autour de chaque k-ième attendu."""
    n = len(p); out = [0.]
    for i in range(1, k):
        c, r = n * i / k, n / k * .3
        s = p[int(c - r):int(c + r)]; low = s <= s.min() + .04
        lab, m = nd.label(low); sz = nd.sum(low, lab, range(1, m + 1))
        out.append(int(c - r) + nd.center_of_mass(lab == 1 + int(np.argmax(sz)))[0])
    return np.array(out + [n - 1.])
def straighten(a, kx, ky):
    g = green(a); h, w = g.shape
    cx, cy = cuts(g.mean(0), kx), cuts(g.mean(1), ky)
    x = np.interp(np.arange(w), np.linspace(0, w - 1, kx + 1), cx); y = np.interp(np.arange(h), np.linspace(0, h - 1, ky + 1), cy)
    yy, xx = np.meshgrid(y, x, indexing="ij")
    print("   écart max %.1f %%" % (100 * max(abs(cx / w - np.linspace(0, 1, kx + 1)).max(), abs(cy / h - np.linspace(0, 1, ky + 1)).max())))
    return np.stack([nd.map_coordinates(a[..., c], [yy, xx], order=1, mode="nearest") for c in range(3)], -1)
def maps(rgb, glass, wrap, strength=2.6):
    l = rgb.mean(-1); m = ("wrap" if wrap else "nearest")
    f = lambda s: nd.gaussian_filter(l, s, mode=m)
    ht = (l - f(3)) * .7 + (f(1.5) - f(12)) * 1.1 + (f(4) - f(40)) * .8
    ht = ht * (1 - glass) - nd.gaussian_filter(glass, 1.5, mode=m) * .22
    gx, gy = nd.sobel(ht, 1, mode=m) * strength, nd.sobel(ht, 0, mode=m) * strength
    n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    n[glass > .5] = (0, 0, 1)
    rough = np.clip(.78 - (l - f(20)) * .9 - l * .25, .3, .95)
    ao = np.clip(1 + (f(2) - f(16)) * 2.2, .45, 1)
    return np.dstack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, rough, ao])
def keyed(a):
    g = nd.binary_opening(green(a) > .35, iterations=2)
    glass = np.clip(nd.gaussian_filter(nd.binary_dilation(g, iterations=2).astype(np.float32), .8), 0, 1)
    b = a.copy(); b[..., 1] = np.minimum(b[..., 1], np.maximum(b[..., 0], b[..., 2]) * 1.04)   # reflets verts retirés
    keep = 1 - glass[..., None]
    return b * keep + np.array([.02, .03, .038]) * (1 - keep), glass
def seamless(a, m=.09):
    """Raccorde les bords : la marge gauche/haute est fondue avec ce qui suit le bord opposé."""
    for ax in (0, 1):
        a = np.moveaxis(a, ax, 0); n = len(a); k = int(n * m); keep = a[:n - k].copy()
        w = np.linspace(0, 1, k)[:, None, None]; w = w * w * (3 - 2 * w)
        keep[:k] = a[n - k:] * (1 - w) + a[:k] * w
        a = np.moveaxis(nd.zoom(keep, (n / (n - k), 1, 1), order=1, mode="nearest", grid_mode=True), 0, ax)
    return a.astype(np.float32)
if __name__ == "__main__":
    for i in range(18):
        a = load(f"fac{i}", (1536, 1536))
        if i != 7: a = straighten(a, 4, 3)
        c, g = keyed(a) if i != 7 else (a, np.zeros(a.shape[:2], np.float32))
        print("fac", i, "vitre %.0f %%" % (g.mean() * 100)); save(f"fac{i}", np.dstack([c, g])); save(f"fac{i}_n", maps(c, g, True))
    for i in range(9):
        c, g = keyed(load(f"shop{i}", (1536, 768))); print("shop", i, "vitre %.0f %%" % (g.mean() * 100))
        save(f"shop{i}", np.dstack([c, g])); save(f"shop{i}_n", maps(c, g, False))
        r = load(f"roof{i}", (1024, 1024)); save(f"roof{i}", r); save(f"roof{i}_n", maps(r, np.zeros(r.shape[:2], np.float32), True))
    for n in [f"zsol{i}" for i in range(5)] + [f"zvoie{i}" for i in range(5)] + ["zporc", "zbriq", "zplaq", "ztole", "zhaie"]:
        a = seamless(load(n, (1024, 1024))); 
        if n == "zsol4":      # mosaïque adoucie : les silhouettes doivent s'en détacher
            a = np.clip(.2 + (a - a.mean()) * .3, 0, 1) * np.array([1, .97, .92], np.float32)
        if n == "zsol3":      # damier acier/béton : trop contrasté vu d'en haut
            low = nd.gaussian_filter(a.mean(-1), 24, mode="wrap"); a = np.clip(a * (1 + .75 * (low.mean() / np.maximum(low, .02) - 1))[..., None], 0, 1)
        save(n, a); save(n + "_n", maps(a, np.zeros(a.shape[:2], np.float32), True))
    for i in range(5): save(f"zsgn{i}", np.clip((load(f"zsgn{i}", (2048, 1024)) - .03) / .97, 0, 1))
    c = load("hvac", (1024, 512)); save("hvac", c); save("hvac_n", maps(c, np.zeros(c.shape[:2], np.float32), False))
    save("rooms", load("rooms", (2048, 1024))); save("envcity", load("envcity", (2048, 1024)))
    for t in ("wall", "road", "ground", "metal"):
        a = np.asarray(Image.open(R.parent / f"assets/img/tex_{t}.png").convert("RGB"), np.float32) / 255
        save(f"{t}_n", maps(a, np.zeros(a.shape[:2], np.float32), True))
