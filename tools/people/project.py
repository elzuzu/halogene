"""Reprojette les quatre peintures sur les UV : python project.py DOSSIER nom SORTIE.png [taille]. Alpha = masque lumineux."""
import sys, numpy as np, colorsys
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
try: from numba import njit
except ImportError: njit = lambda f: f
D, name, out = sys.argv[1:4]; S = int(sys.argv[4]) if len(sys.argv) > 4 else 2048
Z = np.load(f"{D}/{name}.npz"); V, T, U = Z["V"], Z["T"], Z["U"]
GLOW = dict(fanal=[(.07, .15, .62, .72)], mascaret=[(.44, .54, .55, .5)], cormoran=[(.47, .56, .55, .7)], ilse=[(.72, .84, .5, .62)], guard=[(-.03, .04, .75, .6)], heavy=[(-.03, .05, .75, .6)], civ_b=[(.76, .86, .42, .55)], vingtdeux=[], civ_a=[], berline=[(.05, .16, .65, .75)], fourgon=[(-.04, .05, .70, .62)], rhino=[(-.03, .04, .78, .7)], glisseur=[(.45, .55, .5, .62)], drone=[(-.03, .05, .75, .6)], boss=[(-.04, .09, .62, .6)], caisse=[(.45, .56, .5, .6)], pile=[(.45, .56, .5, .6)], baril=[(.04, .15, .7, .75)], relais=[(.03, .15, .62, .62)], console=[(.42, .54, .45, .5)], barque=[(.05, .14, .75, .78)], a_fanal=[(.04, .15, .62, .72)], a_mascaret=[(.44, .54, .6, .62)], a_vingtdeux=[(-.03, .02, .98, .98)], a_cormoran=[(.50, .60, .5, .72)], a_aiguille=[(.46, .56, .45, .65)], a_veilleuse=[(-.03, .04, .80, .75)], a_crecelle=[(.02, .09, .95, .97)], a_chalumeau=[(.05, .13, .88, .90)], a_foudre=[(.70, .84, .5, .70)], a_verrier=[(.36, .47, .55, .55)], a_meridien=[(.12, .18, .35, .92)], a_petard=[(.05, .13, .88, .90)], lampadaire=[(.04, .18, .32, .55)])
@njit
def raster(P, T, w, h, uv):
    """Tampon de triangles ; profondeur si uv est faux."""
    I = np.full((h, w), -1, np.int32); Q = np.full((h, w), -1e9)
    B = np.zeros((h, w, 3), np.float32)
    for t in range(len(T)):
        a, b, c = P[T[t, 0]], P[T[t, 1]], P[T[t, 2]]; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-12: continue
        x0, x1 = int(max(0, np.floor(min(a[0], b[0], c[0]) - .5))), int(min(w - 1, np.ceil(max(a[0], b[0], c[0]) + .5))); y0, y1 = int(max(0, np.floor(min(a[1], b[1], c[1]) - .5))), int(min(h - 1, np.ceil(max(a[1], b[1], c[1]) + .5)))
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                u = ((x + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y + .5 - a[1])) / d; v = ((b[0] - a[0]) * (y + .5 - a[1]) - (x + .5 - a[0]) * (b[1] - a[1])) / d
                if u < -.001 or v < -.001 or u + v > 1.001: continue
                z = 0. if uv else a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2])
                if z > Q[y, x]: Q[y, x] = z; I[y, x] = t; B[y, x, 0] = 1 - u - v; B[y, x, 1] = u; B[y, x, 2] = v
    return I, Q, B
P2 = np.c_[U.reshape(-1, 2) * [S, -S] + [0, S], np.zeros(len(U) * 3)]; I, _, B = raster(P2, np.arange(len(U) * 3).reshape(-1, 3), S, S, True)
m = I >= 0; tri = T[I[m]]; pos = (V[tri] * B[m][..., None]).sum(1); fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12); nor = fn[I[m]]
acc = np.zeros((len(pos), 3)); ws = np.zeros(len(pos)); W, H = 768, 1024; rep = []
for v in "fblr":
    c = Z["cam_" + v]; rt, up, f, o, span = c[:3], c[3:6], c[6:9], c[9:12], c[12]; s = H / span
    pr = lambda X: np.c_[(X - o) @ rt * s + W / 2, H / 2 - (X - o) @ up * s, (X - o) @ f]
    gi, gz, _ = raster(pr(V), T, W, H, False); gm = gi >= 0
    im = Image.open(f"{D}/{name}_{'fb' if v in 'fb' else 'lr'}_p.png").convert("RGB"); w2 = im.width // 2; im = im.crop((0, 0, w2, im.height) if v in "fl" else (w2, 0, 2 * w2, im.height)); K = 2; im = np.asarray(im.resize((W * K, H * K), Image.LANCZOS), float) / 255
    pm = im.min(-1) < .90; lab, n = nd.label(nd.binary_opening(pm, iterations=2)); big = 1 + np.argmax(nd.sum(pm, lab, range(1, n + 1))); pm = nd.binary_fill_holes(lab == big)
    bb = lambda q: (np.where(q.any(0))[0][[0, -1]], np.where(q.any(1))[0][[0, -1]]); (gx, gy), (px, py) = bb(gm), bb(pm)
    # Calage : cadre englobant, puis petit ajustement par recherche.
    best = None; gs = np.argwhere(gm)[::37]; go = np.argwhere(~gm & nd.binary_dilation(gm, iterations=12))[::7]
    sx0, sy0 = (px[1] - px[0]) / (gx[1] - gx[0]), (py[1] - py[0]) / (gy[1] - gy[0])
    for ds in (-.012, -.006, 0, .006, .012):
        for dx in range(-10, 11, 2):
            for dy in range(-10, 11, 2):
                sx, sy = sx0 * (1 + ds), sy0 * (1 + ds); mx = lambda q: (np.clip(((q[:, 0] - (gy[0] + gy[1]) / 2) * sy + (py[0] + py[1]) / 2 + dy).astype(int), 0, H * K - 1), np.clip(((q[:, 1] - (gx[0] + gx[1]) / 2) * sx + (px[0] + px[1]) / 2 + dx).astype(int), 0, W * K - 1))
                sc = pm[mx(gs)].mean() - pm[mx(go)].mean()
                if best is None or sc > best[0]: best = (sc, sx, sy, dx, dy)
    sc, sx, sy, dx, dy = best; rep.append("%s %.2f" % (v, sc))
    ins = nd.binary_erosion(pm, iterations=4); ii = nd.distance_transform_edt(~ins, return_distances=False, return_indices=True); im = im[ii[0], ii[1]]
    q = pr(pos); xi, yi = np.clip(q[:, 0].astype(int), 0, W - 1), np.clip(q[:, 1].astype(int), 0, H - 1); near = nd.maximum_filter(gz, 11); vis = q[:, 2] > gz[yi, xi] - .012; edge = q[:, 2] > near[yi, xi] - .05
    a = np.clip(nor @ f, 0, 1); w = np.where(vis, a ** 4 * (.10 + .90 * edge), 0) * (1. if v in "fb" else .8)
    X = (q[:, 0] - (gx[0] + gx[1]) / 2) * sx + (px[0] + px[1]) / 2 + dx; Y = (q[:, 1] - (gy[0] + gy[1]) / 2) * sy + (py[0] + py[1]) / 2 + dy
    col = np.stack([nd.map_coordinates(im[..., c], [Y, X], order=1, mode="nearest") for c in range(3)], 1); w = w ** 1.5; acc += col * w[:, None]; ws += w
ok = ws > .0015; col = np.zeros_like(acc); col[ok] = acc[ok] / ws[ok, None]; idx = np.where(ok)[0]; idx = idx[::max(1, len(idx) // 400000)]; tree = cKDTree(np.c_[pos[idx], nor[idx] * .03]); bad = np.where(~ok)[0]
d, j = tree.query(np.c_[pos[bad], nor[bad] * .03], k=4, workers=-1); hid = col[idx[j]].mean(1); deep = np.clip(d.mean(1) / .05, 0, 1)[:, None]; col[bad] = hid * (1 - .5 * deep)
hsv = np.array(Image.fromarray((np.clip(col, 0, 1)[None] * 255).astype(np.uint8)).convert("HSV"), float)[0] / 255; g = np.zeros(len(col))
for h0, h1, s0, v0 in GLOW[name]: hh = np.where(hsv[:, 0] > .93, hsv[:, 0] - 1, hsv[:, 0]) if h0 < 0 else hsv[:, 0]; g = np.maximum(g, ((hh > h0) & (hh < h1)) * np.clip((hsv[:, 1] - s0) / .12, 0, 1) * np.clip((hsv[:, 2] - v0) / .12, 0, 1))
im = np.zeros((S, S, 4)); im[m] = np.c_[col, g]; ii = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); im = im[ii[0], ii[1]]
Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(out); print(name, "calage", rep, "couvert %.0f %%" % (ok.mean() * 100), "lumineux %.1f %%" % (g.mean() * 100))
