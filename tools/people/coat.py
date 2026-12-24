"""Peinture par programme, sans générateur d'images : python coat.py DOSSIER nom SORTIE.png [taille]. Couleurs par zone, arêtes usées, crasse. Alpha = lueur."""
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from numba import njit
D, name, out = sys.argv[1:4]; S = int(sys.argv[4]) if len(sys.argv) > 4 else 1024
Z = np.load(f"{D}/{name}.npz"); V, T, U = Z["V"], Z["T"], Z["U"]
@njit
def raster(P, w, h):
    I = np.full((h, w), -1, np.int32); B = np.zeros((h, w, 3))
    for t in range(len(P) // 3):
        a, b, c = P[3 * t], P[3 * t + 1], P[3 * t + 2]; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-12: continue
        for y in range(max(0, int(min(a[1], b[1], c[1]) - 1)), min(h, int(max(a[1], b[1], c[1]) + 2))):
            for x in range(max(0, int(min(a[0], b[0], c[0]) - 1)), min(w, int(max(a[0], b[0], c[0]) + 2))):
                u = ((x + .5 - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y + .5 - a[1])) / d; v = ((b[0] - a[0]) * (y + .5 - a[1]) - (x + .5 - a[0]) * (b[1] - a[1])) / d
                if u >= -.002 and v >= -.002 and u + v <= 1.002: I[y, x] = t; B[y, x, 0] = 1 - u - v; B[y, x, 1] = u; B[y, x, 2] = v
    return I, B
I, B = raster(U.reshape(-1, 2) * [S, -S] + [0, S], S, S); m = I >= 0; p = (V[T[I[m]]] * B[m][..., None]).sum(1)
fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-12); n = fn[I[m]]
x, f, z = p[:, 0], -p[:, 1], p[:, 2]; ax = abs(x); C = np.zeros((len(p), 3)); C[:] = (.13, .135, .15); g = np.zeros(len(p))
def noise(s, k):
    r = np.random.default_rng(k); G = nd.gaussian_filter(r.random((40, 40, 40)), 1., mode="wrap"); G = (G - G.min()) / np.ptp(G); return nd.map_coordinates(G, (p * s % 40).T, order=1, mode="wrap")
def put(q, c, glow=0.): C[q] = c; g[q] = glow
wood = np.array((.40, .19, .08)); steel = (.24, .26, .30); gr = z < .012
if name == "a_mascaret":
    k = noise(28, 1)[:, None]; bar = (f > .20) & (z > .015); put(bar, 0); C[bar] = (np.array((.11, .56, .50)) * (1 - k) + np.array((.22, .72, .62)) * k)[bar]; put(bar & (noise(45, 2) > .66), (.72, .36, .17))
    put((f > .705) & bar, (.86, .47, .22)); put(bar & ((abs(f - .3175) < .02) | (abs(f - .4575) < .02)) & ((ax > .092) | (z > .115) | (z < .025)), (.80, .44, .20))
    w = (f < -.05) | ((z < -.01) & (f < .2)) | ((z < .015) & (f > .2)); C[w] = (wood * (.75 + .55 * noise(1, 3)[:, None] + .25 * np.sin(z * 420 + 9 * noise(12, 4))[:, None]))[w]; put(f < -.325, (.80, .44, .20)); put((ax > .060) & (abs(z - .058) < .011) & (f > .0) & (f < .17), (.25, 1., .88), 1.)
elif name == "a_aiguille":
    put(slice(None), (.84, .86, .88)); put((f > .205), (.36, .39, .45)); put((abs(f - .30) < .012) | (abs(f - .50) < .012), (.30, .80, .90)); put(gr & (f < .0), (.13, .20, .38)); put((z < -.112), (.70, .74, .78)); put((f < -.035) & (z > .072), (.13, .20, .38)); put((z > .1005) & (f > .005) & (f < .155), (.35, 1., 1.), 1.); put((ax > .029) & (abs(z - .055) < .006) & (f > .02) & (f < .18), (.13, .20, .38))
elif name == "a_veilleuse":
    put((z > .0) & (f > .07) & (f < .20), (.86, .10, .09)); put((f < -.275) & (z > -.04), (.86, .10, .09)); put((ax > .025) & (f > .22) & (f < .33) & (abs((f * 60) % 1 - .5) < .22) & (abs(z - .06) < .016), (.88, .89, .90)); put((f > .365) & (z > .03), steel); put((f > .595) & (z > .03), (.52, .54, .58)); put((z < .035) & (f > .285), (.42, .44, .48)); put((z < .035) & (f > .455), (1., .16, .10), 1.); put((z > .112), steel)
elif name == "a_crecelle":
    put(slice(None), (.30, .33, .38)); put(f > .27, (.17, .18, .21)); q = f > .74; t = np.clip((f - .74) / .1, 0, 1)[:, None]; C[q] = (np.array((.45, .32, .20)) * (1 - t) + np.array((.22, .32, .66)) * t)[q]; r = np.hypot(x, z - .04); put((f > .41) & (r > .0765), (.62, .65, .70)); put((z > .125), (.98, .74, .08)); s = ((f + z) * 13) % 1 < .5; dr = (x > .091); put(dr & s, (.98, .74, .08)); put(dr & ~s, (.07, .07, .08)); put(dr & (x > .241), (.62, .65, .70)); put((ax > .078) & (x < 0) & (abs(z - .05) < .022) & (f > -.2) & (f < .15), (.98, .74, .08)); put(gr & (z < -.063), (.09, .09, .10))
# Arêtes vives : usure claire ; creux et dessous : encre.
_, inv = np.unique(np.round(V, 4), axis=0, return_inverse=True); inv = inv.ravel(); E = {}
for i, t in enumerate(T):
    for a, b in ((0, 1), (1, 2), (2, 0)): E.setdefault(tuple(sorted((inv[t[a]], inv[t[b]]))), []).append((i, t[a], t[b]))
P = [V[e[0][1]] + (V[e[0][2]] - V[e[0][1]]) * s for e in E.values() if len(e) == 2 and fn[e[0][0]] @ fn[e[1][0]] < .80 for s in np.linspace(0, 1, 14)]
d = cKDTree(np.array(P)).query(p, workers=-1)[0]; wear = np.clip(1 - d / .0045, 0, 1) * (noise(70, 7) > .36); C = C + (np.maximum(C * 1.7, .46) - C) * (wear * .75 * (1 - g))[:, None]
flat = np.floor((n @ np.array((.25, -.15, .95)) * .5 + .5) * 5) / 5; dirt = np.clip(noise(16, 8) * 1.7 - .55, 0, 1); C *= (1 - (1 - g)[:, None] * (.34 * (1 - flat) + .22 * dirt)[:, None])
im = np.zeros((S, S, 4)); im[m] = np.c_[C, g]; ii = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); im = im[ii[0], ii[1]]; Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(out); print(name, "peint")
