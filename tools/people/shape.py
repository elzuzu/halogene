"""Silhouettes 3D des personnages (Blender + MPFB). Chaque pièce : sommets, faces, poids d'os, étiquette."""
import bpy, math, random, numpy as np
from mathutils import Vector, noise
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService

BASE = dict(gender=.5, age=.5, muscle=.5, weight=.5, proportions=.6, height=.5, race=(.33, .33, .33), head=1.14, hand=1.12, coat=None, sleeve="long", hair=None, extras=())
CAST = {
 "fanal": dict(gender=.05, age=.62, muscle=.6, weight=.48, race=(.2, .2, .6), coat=dict(hem=.36, flare=.10, collar=.11), cape=.17, hair=dict(n=230, l=.105, curl=.9, up=-.15, part=.03), extras=("belt",)),
 "mascaret": dict(gender=1., age=.72, muscle=.95, weight=.68, height=.62, race=(.0, .5, .5), coat=dict(hem=.36, flare=.11, collar=.07), sleeve="none", extras=("belt", "wrap", "beard", "steel_arms")),
 "vingtdeux": dict(gender=.05, age=.42, muscle=.5, weight=.42, height=.45, race=(.8, .2, .0), coat=dict(hem=.30, flare=.15, collar=.13), hair=dict(n=210, l=.17, curl=.3, up=.05, part=-.05), extras=("belt", "goggles", "cables")),
 "cormoran": dict(gender=1., age=.88, muscle=.6, weight=.45, height=.68, race=(.0, 1., .0), coat=dict(hem=.26, flare=.13, collar=.12), hair=dict(n=170, l=.10, curl=.1, up=-.5, part=0), extras=("feathers", "braid", "beard")),
 "ilse": dict(gender=.0, age=.85, muscle=.4, weight=.42, height=.5, race=(.1, .8, .1), coat=dict(hem=.32, flare=.11, collar=.10), hair=dict(n=200, l=.08, curl=.5, up=-.1, part=.03), extras=("belt", "glasses", "tanks")),
 "guard": dict(gender=1., age=.5, muscle=.8, weight=.55, height=.55, coat=dict(hem=.55, flare=.10, collar=.0, open=.10), extras=("belt", "armor", "conehat", "mask", "pack")),
 "heavy": dict(gender=1., age=.5, muscle=1., weight=.85, height=.85, extras=("belt", "armor", "bulk", "cap", "mask", "core")),
 "civ_a": dict(gender=1., age=.55, muscle=.45, weight=.55, height=.5, race=(.4, .3, .3), coat=dict(hem=.52, flare=.09, collar=.05, open=.05), hair=dict(n=90, l=.062, curl=.4, up=.0, part=0), extras=("hooddown", "respirator")),
 "civ_b": dict(gender=.1, age=.5, muscle=.4, weight=.58, height=.45, race=(.4, .4, .2), coat=dict(hem=.55, flare=.10, collar=.05, open=.02), hair=dict(n=30, l=.06, curl=.2, up=.0, part=0), extras=("hood",)),
}
CH = 8          # chaînes d'os du manteau, de l'avant gauche à l'avant droit en passant par le dos
FING = ("index", "middle", "ring", "pinky", "thumb")

class Kit:
    def __init__(s): s.v = []; s.f = []; s.w = []; s.tag = []; s.n = 0
    def add(s, v, f, w, tag):
        """w : dict d'os (rigide) ou liste de dicts par sommet."""
        v = np.asarray(v, float); s.v.append(v)
        s.w += [w] * len(v) if isinstance(w, dict) else list(w)
        s.f += [tuple(int(i) + s.n for i in q) for q in f]; s.tag += [tag] * len(f); s.n += len(v)

def frame(d, up=(0, 0, 1)):
    d = np.array(d, float); d /= np.linalg.norm(d); x = np.cross(up, d)
    if np.linalg.norm(x) < 1e-4: x = np.array([1., 0, 0])
    x /= np.linalg.norm(x); return x, np.cross(d, x), d
def tube(path, rad, seg=8, flat=1., up=(0, 0, 1), cap=True):
    """Tube le long d'un chemin ; rad par point ; flat aplatit selon la seconde direction."""
    path = np.asarray(path, float); V = []; F = []; n = len(path)
    for i, p in enumerate(path):
        x, y, _ = frame(path[min(i + 1, n - 1)] - path[max(i - 1, 0)], up)
        for k in range(seg):
            a = 2 * math.pi * k / seg; V.append(p + (x * math.cos(a) + y * math.sin(a) * flat) * rad[i])
    for i in range(n - 1):
        for k in range(seg): a, b = i * seg + k, i * seg + (k + 1) % seg; F.append((a, b, b + seg, a + seg))
    if cap: F += [tuple(range(seg))[::-1], tuple(range((n - 1) * seg, n * seg))]
    return np.array(V), F
def box(c, s, R=None, bevel=.18):
    """Boîte chanfreinée."""
    s = np.array(s, float) / 2; b = min(s) * bevel * 2; V = []
    for sz in (-1, 1):
        for q in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            V.append([q[0] * (s[0] - b), q[1] * (s[1] - b), sz * s[2]])
    for sz in (-1, 1):
        for q in ((-1, -1), (1, -1), (1, 1), (-1, 1)): V.append([q[0] * s[0], q[1] * s[1], sz * (s[2] - b)])
    F = [(3, 2, 1, 0), (4, 5, 6, 7)]
    for k in range(4): j = (k + 1) % 4; F += [(k, j, 8 + j, 8 + k), (8 + k, 8 + j, 12 + j, 12 + k), (12 + k, 12 + j, 4 + j, 4 + k)]
    V = np.array(V); V = V @ np.array(R).T if R is not None else V
    return V + np.array(c), F
def ball(c, r, seg=14, rings=9, lo=0., hi=1., R=None, e=1.):
    """Ellipsoïde, éventuellement tronqué (lo..hi du pôle haut au pôle bas)."""
    V = []; F = []; r = np.ones(3) * np.array(r)
    for i in range(rings + 1):
        t = math.pi * (lo + (hi - lo) * i / rings)
        for k in range(seg): a = 2 * math.pi * k / seg; V.append([pw(math.sin(t), e) * pw(math.cos(a), e) * r[0], pw(math.sin(t), e) * pw(math.sin(a), e) * r[1], pw(math.cos(t), e) * r[2]])
    for i in range(rings):
        for k in range(seg): a, b = i * seg + k, i * seg + (k + 1) % seg; F.append((a, a + seg, b + seg, b))
    V = np.array(V); V = V @ np.array(R).T if R is not None else V
    return V + np.array(c), F

def pw(x, e): return math.copysign(abs(x) ** e, x)
def human(sp):
    d = TargetService.get_default_macro_info_dict()
    for k in ("gender", "age", "muscle", "weight", "proportions", "height"): d[k] = sp[k]
    d["race"] = dict(zip(("asian", "caucasian", "african"), sp["race"]))
    b = HumanService.create_human(macro_detail_dict=d); r = HumanService.add_builtin_rig(b, "game_engine")
    for m in list(b.modifiers): b.modifiers.remove(m)
    dg = bpy.context.evaluated_depsgraph_get(); me = b.evaluated_get(dg).to_mesh()
    V = np.array([v.co[:] for v in me.vertices]); F = [tuple(p.vertices) for p in me.polygons]
    names = [g.name for g in b.vertex_groups]; bones = {x.name for x in r.data.bones}
    W = [{} for _ in V]; G = [set() for _ in V]
    for v in b.data.vertices:
        for g in v.groups:
            n = names[g.group]
            if n in bones:
                if g.weight > .01: W[v.index][n] = g.weight
            elif g.weight > .5: G[v.index].add(n)
    J = {x.name: (np.array(x.head_local[:]), np.array(x.tail_local[:]), x.parent.name if x.parent else None, x.matrix_local.to_3x3()) for x in r.data.bones}
    return b, r, V, F, W, G, J

def smooth(V, F, it=4, keep=None):
    n = len(V); A = [set() for _ in range(n)]
    for f in F:
        for i in range(len(f)): a, b = f[i], f[(i + 1) % len(f)]; A[a].add(b); A[b].add(a)
    for _ in range(it):
        U = V.copy()
        for i in range(n):
            if A[i] and (keep is None or not keep[i]): U[i] = V[i] * .5 + V[list(A[i])].mean(0) * .5
        V = U
    return V
def normals(V, F):
    N = np.zeros_like(V)
    for f in F:
        n = np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]])
        for i in f: N[i] += n
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
def sub(V, F, W, pick):
    """Extrait les faces dont tous les sommets vérifient pick."""
    fs = [f for f in F if all(pick[i] for i in f)]; ids = sorted({i for f in fs for i in f}); m = {a: k for k, a in enumerate(ids)}
    return V[ids], [tuple(m[i] for i in f) for f in fs], [W[i] for i in ids], ids

def build(name):
    sp = {**BASE, **CAST[name]}; ex = sp["extras"]; rnd = random.Random(name)
    obj, rig, V, F, W, G, J = human(sp)
    k = J["pelvis"][0][2] / .87
    # Proportions de jeu : tête et mains un peu fortes, lisibles de haut.
    def grow(bones, c, s):
        for i, w in enumerate(W):
            t = sum(w.get(b, 0) for b in bones)
            if t > 0: V[i] = V[i] + (V[i] - c) * (s - 1) * min(t, 1)
    grow(["head"], J["head"][0], sp["head"])
    for s in "lr":
        hb = [f"hand_{s}"] + [f"{f}_0{i}_{s}" for f in FING for i in (1, 2, 3)]; c = J[f"hand_{s}"][0]; grow(hb, c, sp["hand"])
        for q in hb[1:]: h, t, p, R = J[q]; J[q] = (c + (h - c) * sp["hand"], c + (t - c) * sp["hand"], p, R)
    dom = [max(w, key=w.get) if w else "" for w in W]
    K = Kit(); isb = np.array(["body" in g for g in G]); tig = np.array(["helper-tights" in g for g in G])
    hd = J["head"][0]; nk = J["neck_01"][0]
    headv = np.array([d == "head" for d in dom]); top = V[isb & headv][:, 2].max(); hh = top - hd[2]
    fc = V[isb & headv]; fy = fc[:, 1].min(); by = fc[:, 1].max(); hx = np.abs(fc[:, 0]).max(); hc = np.array([0, (fy + by) / 2, hd[2] + hh * .58])
    # --- Peau visible
    hands = tuple([f"hand_{s}" for s in "lr"]) + tuple(f"{f}_0{i}_{s}" for f in FING for i in (1, 2, 3) for s in "lr")
    bare = sp["sleeve"] == "none"
    skin = np.array([isb[i] and (dom[i] in ("head", "neck_01") or dom[i] in hands or (dom[i].startswith("lowerarm")) or (dom[i].startswith("spine_03") and V[i][2] > nk[2] - .10 * k)) for i in range(len(V))])
    if "mask" not in ex: K.add(*sub(V, F, W, skin)[:3], "peau")
    else:
        K.add(*sub(V, F, W, skin & ~headv)[:3], "gant")
        v, f, w, _ = sub(V, F, W, isb & headv); K.add(*ball([0, hc[1], hd[2] + hh * .47], [hx + .022, (by - fy) / 2 + .018, hh * .57], 20, 14, e=.8), {"head": 1.}, "casque"); K.add(*tube([nk + [0, .01, -.05], nk + [0, .0, .02], hd + [0, .0, .03]], [.10 * k, .078 * k, .072 * k], 16), {"neck_01": 1.}, "casque")
    for s in "lr":
        e = np.array([f"helper-{s}-eye" in g for g in G])
        if "mask" not in ex: v, f, w, _ = sub(V, F, W, e); K.add(v, f, {"head": 1.}, "oeil")
    # --- Vêtements taillés sur l'enveloppe du corps
    N = normals(V, F); hipz = J["pelvis"][0][2]; waist = J["spine_01"][0][2] + .035 * k
    def layer(cond, off, tag, it=5, wr=0.):
        p = tig & np.array([bool(cond(i)) for i in range(len(V))]); v, f, w, ids = sub(V, F, W, p)
        v = smooth(v, f, it); n = normals(v, f); o = off if np.isscalar(off) else np.array([off(i) for i in ids])[:, None]
        v = v + n * o
        if wr: v += n * np.array([[noise.noise(Vector((q[0] * 9, q[1] * 9, q[2] * 22 + 5))) * wr] for q in v])
        K.add(v, f, w, tag); return v, f, w
    leg = lambda i: dom[i].startswith(("thigh", "calf", "pelvis", "spine_01"))
    boot = .30 * k
    layer(lambda i: leg(i) and V[i][2] > boot - .13 * k, .016, "pantalon", 5, .012)
    layer(lambda i: dom[i].startswith(("calf", "foot", "ball")) and V[i][2] < boot + .06 * k, lambda i: .034 if V[i][2] > boot - .01 else .026, "bottes", 3)
    for s, sx in (("l", 1), ("r", -1)):   # semelles
        a = J[f"foot_{s}"][0]; t = J[f"ball_{s}"][0]; m = V[tig & np.array([d in (f"foot_{s}", f"ball_{s}") for d in dom])]
        x0, y0 = m.min(0)[:2]; x1, y1 = m.max(0)[:2]
        K.add(*box([(x0 + x1) / 2, (y0 + y1) / 2 - .005, .018], [(x1 - x0) * .86, y1 - y0 + .02, .036]), [{f"foot_{s}": 1.}] * 16, "semelle")
    armor = "armor" in ex; coat = sp["coat"]; to = .034 if coat else .02
    arm = lambda i: dom[i].startswith("upperarm") or (dom[i].startswith("lowerarm") and True)
    wristz = {s: J[f"hand_{s}"][0] for s in "lr"}
    nohand = lambda i: min(np.linalg.norm(V[i] - wristz["l"]), np.linalg.norm(V[i] - wristz["r"])) > .006
    layer(lambda i: dom[i].startswith(("spine", "clavicle", "pelvis")) and V[i][2] > waist - .10 * k and V[i][2] < nk[2] + .03 * k or (not bare and arm(i) and nohand(i)) or (bare and dom[i].startswith("upperarm") and np.linalg.norm(V[i] - J["upperarm_" + dom[i][-1]][0]) < .10),
          lambda i: to + (.012 if dom[i].startswith("lowerarm") else 0), "manteau", 6, .010)
    if coat: skirt(K, V, W, dom, tig, J, coat, k, waist, ex)
    # --- Accessoires
    chest = J["spine_03"][0]; tors = V[tig & np.array([d.startswith("spine") for d in dom])]
    band = lambda z, o: ring_at(V[tig & np.array([d.startswith(("spine", "pelvis", "thigh")) for d in dom])], z, o)
    bx = band(chest[2] + .12 * k, 0.); back = bx[2] + bx[1] + (.03 if coat else .02)      # plan du dos
    if coat and coat["collar"] > 0:
        rx, ry, cy = band(nk[2] - .02 * k, 0.); rx, ry = .092 * k + .01, .085 * k; h = coat["collar"] * k; cv = []; cf = []; n = 20
        for j in range(3):
            for i in range(n): a = math.radians(-90 + 28 + (360 - 56) * i / (n - 1)); q = 1 + .22 * j; cv.append([math.cos(a) * rx * q, nk[1] + .012 + math.sin(a) * ry * q, nk[2] - .035 * k + h * j / 2 * (1.12 if math.sin(a) > 0 else .9)])
        for j in range(2):
            for i in range(n - 1): a = j * n + i; cf.append((a, a + 1, a + 1 + n, a + n))
        K.add(*thick(cv, cf, .010), {"spine_03": .7, "neck_01": .3}, "col")
    if "belt" in ex:
        rx, ry, cy = band(waist, .040 if coat else .03); belt(K, rx, ry, cy, waist, k, "spine_01", "ceinture", .05)
        for a in (-150, -30, 35, 145):
            c = [math.cos(math.radians(a)) * (rx + .02), cy + math.sin(math.radians(a)) * (ry + .02), waist - .03]
            z = math.radians(a + 90); K.add(*box(c, [.075, .045, .095], [[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]]), {"spine_01": 1.}, "sacoche")
    if sp.get("cape"):   # pèlerine
        cv = []; cf = []; n = 26; m = 6; cw = []
        for j in range(m):
            t = j / (m - 1)
            for i in range(n):
                a = math.radians(-90 + 24 + (360 - 48) * i / (n - 1)); rx = (.09 + .165 * math.sin(t * 1.5)) * k; ry = (.085 + .085 * math.sin(t * 1.5)) * k
                p = np.array([math.cos(a) * rx, nk[1] + .02 + math.sin(a) * ry, nk[2] + .005 * k - (t ** 1.7) * (sp["cape"] + .05 + .03 * max(0, math.sin(a))) * k + .008 * math.sin(i * 1.7) * t])
                cv.append(p); s = "l" if p[0] > 0 else "r"; q = min(.55, max(0, (abs(p[0]) / k - .12) * 4)) * t; cw.append({"spine_03": 1 - q, f"upperarm_{s}": q})
        for j in range(m - 1):
            for i in range(n - 1): a = j * n + i; cf.append((a, a + n, a + 1 + n, a + 1))
        v, f = thick(cv, cf, -.010); K.add(v, f, cw * 2, "pelerine")
    H = lambda v, f, tag, b="head": K.add(v, f, {b: 1.}, tag)
    if sp["hair"]: hair(K, V, N, G, isb, sp["hair"], hd, hc, hx, rnd, "hood" in ex)
    if "beard" in ex:
        fr = [i for i in range(len(V)) if isb[i] and dom[i] == "head" and V[i][2] < hd[2] + hh * .24 and V[i][1] < hc[1] - .1 * (hc[1] - fy) and N[i][2] < .5 and V[i][2] > hd[2] - .02]
        for i in rnd.sample(fr, min(70, len(fr))):
            d = N[i] * .5 + np.array([0, -.15, -.9]); H(*lock(V[i] - N[i] * .006, d, .055 * k, .012, rnd, .2), "barbe")
    if "wrap" in ex:
        for q in range(5):
            tl = (q - 2) * .10; z = hd[2] + hh * (.55 + q * .08); s = math.sqrt(max(.1, 1 - ((z - hc[2]) / (hh * .52)) ** 2)) if q > 1 else 1.02
            pts = [[math.cos(a) * (hx + .016) * s, hc[1] + math.sin(a) * ((by - fy) / 2 + .014) * s, z + math.sin(a + q) * .012 + math.sin(a) * .02] for a in np.linspace(0, 2 * math.pi, 23)]
            H(*tube(pts, [.030] * 23, 8, .75), "foulard")
        H(*ball([0, hc[1], hd[2] + hh * .74], [hx * .98, (by - fy) * .50, hh * .36], 16, 7, 0, .55), "foulard")
        for sx in (-.03, .035): 
            pts = [[sx + .01 * j, by + .02 + .022 * math.sin(j), hd[2] + hh * .55 - .065 * j * k] for j in range(7)]
            K.add(*tube(pts, [.03, .055, .065, .068, .06, .045, .015], 6, .30), [{"head": max(0, 1 - j * .3), "spine_03": min(1, j * .3)} for j in range(7) for _ in range(6)], "foulard")
    if "hood" in ex or "hooddown" in ex:
        up = "hood" in ex; cv = []; cf = []; n = 17; m = 9
        for j in range(m):
            t = j / (m - 1)
            for i in range(n):
                a = math.radians(-62 + (360 - 56) * 0 + 304 * i / (n - 1)) if not up else (lambda g: math.radians(-90 + g + (360 - 2 * g) * i / (n - 1)))(64 - 34 * max(0, (t - .45) / .55))
                if up:
                    e = math.sin(math.pi * (.10 + .47 * (1 - t))); z = nk[2] - .03 + (top + .045 - nk[2]) * (1 - (1 - t) ** 1.0) if t < .55 else None
                    u = t * math.pi * .60; rx = hx * 1.0 + .045
                    zz = nk[2] - .02 + (top + .05 - nk[2] + .02) * math.sin(min(1, t * 1.02) * math.pi / 2) ** .9; q = math.sqrt(max(0, 1 - max(0, (zz - hc[2]) / (top + .055 - hc[2])) ** 2.4)) * (1 - t ** 14)
                    cv.append([math.cos(a) * rx * q * (1.0 + .34 * max(0, .45 - t)), hc[1] + .018 + math.sin(a) * ((by - fy) / 2 + .055) * q, zz])
                else:
                    b = t * math.pi; rr = (.060 + .030 * max(0, math.sin(a))) * k; R0 = (.115 + .03 * max(0, math.sin(a))) * k
                    cv.append([math.cos(a) * (R0 - math.cos(b * 1.6) * rr * .8), nk[1] + .03 + math.sin(a) * (R0 - math.cos(b * 1.6) * rr), nk[2] - .02 + math.sin(b * 1.6) * rr * .9])
        for j in range(m - 1):
            for i in range(n - 1): a = j * n + i; cf.append((a, a + 1, a + 1 + n, a + n))
        K.add(*thick(cv, cf, .010), {"head": .75, "spine_03": .25} if up else {"spine_03": 1.}, "capuche")
    if "goggles" in ex:
        z = hd[2] + hh * .74; pts = [[math.cos(a) * (hx + .012), hc[1] + math.sin(a) * ((by - fy) / 2 + .010), z] for a in np.linspace(0, 2 * math.pi, 21)]; H(*tube(pts, [.012] * 21, 6), "sangle")
        for s in (-1, 1): H(*tube([[s * .036, fy + .035, z + .004], [s * .038, fy - .012, z + .012], [s * .038, fy - .018, z + .013]], [.034, .032, .024], 12), "lunettes")
    if "glasses" in ex:
        z = hd[2] + hh * .47
        for s in (-1, 1): pts = [[s * .034 + math.cos(a) * .026, fy + .012 - .0, z + math.sin(a) * .021] for a in np.linspace(0, 2 * math.pi, 13)]; H(*tube(pts, [.0035] * 13, 5, 1, (0, 1, 0)), "lunettes")
    if "respirator" in ex:
        c = nk + np.array([0, -.10 * k, -.04 * k])
        for s in (-1, 1): K.add(*tube([c + [s * .035, 0, 0], c + [s * .05, -.03, -.008], c + [s * .053, -.045, -.01]], [.030, .032, .024], 10), {"spine_03": 1.}, "masque")
        K.add(*box(c + [0, -.01, .0], [.07, .05, .05]), {"spine_03": 1.}, "masque")
    if "cables" in ex:
        for q in range(4):
            pts = [[math.sin(t * math.pi - math.pi / 2) * (.11 + q * .01) * k, back - .015 + .006 * q + .03 * math.sin(t * math.pi), nk[2] - .07 * k - math.sin(t * math.pi) * (.10 + .045 * q) * k] for t in np.linspace(0, 1, 13)]
            K.add(*tube(pts, [.008] * 13, 6), {"spine_03": 1.}, "cables")
    if "braid" in ex:
        for j in range(11):
            p = [math.sin(j * 1.6) * .008, by + .012 + .035 * min(1, j * .3), hd[2] + hh * .42 - j * .042 * k]; q = min(1, j * .25)
            K.add(*ball(p, [.028 - .0012 * j, .024 - .001 * j, .030], 8, 5), {"head": 1 - q, "spine_03": q}, "tresse")
    if "tanks" in ex:
        K.add(*box([0, back + .025, chest[2] + .13 * k], [.22 * k, .07, .28 * k]), {"spine_03": 1.}, "dos")
        for s in (-1, 1):
            c = np.array([s * .07 * k, back + .075, chest[2]]); K.add(*tube([c, c + [0, 0, .03], c + [0, 0, .24 * k], c + [0, 0, .27 * k]], [.03, .042, .042, .03], 12), {"spine_03": 1.}, "fioles")
            pts = [[s * (.07 + .09 * math.sin(t * 2.6)) * k, back + .06 - .25 * t * k, chest[2] + (.27 + .16 * math.sin(t * 2.8)) * k] for t in np.linspace(0, 1, 11)]; K.add(*tube(pts, [.009] * 11, 6), {"spine_03": 1.}, "fioles")
    if "steel_arms" in ex or armor:
        big = 1.32 if "bulk" in ex else 1.
        for s, sx in (("l", 1), ("r", -1)):
            u, e, h = J[f"upperarm_{s}"][0], J[f"lowerarm_{s}"][0], J[f"hand_{s}"][0]; d = e - u; d2 = h - e
            K.add(*ball(u + d * .10 + [sx * .012, 0, .02], np.array([.098, .100, .088]) * k * big, 16, 8, 0, .60, np.stack(frame((sx * .75, 0, .8)), 1), .78), {f"upperarm_{s}": .65, f"clavicle_{s}": .35}, "acier")
            if not armor or "bulk" in ex:
                K.add(*tube([u + d * .22, u + d * .3, u + d * .75, u + d * .88], np.array([.060, .068, .056, .048]) * k * big, 12), {f"upperarm_{s}": 1.}, "acier")
                K.add(*ball(e, .053 * k * big, 12, 7), {f"lowerarm_{s}": .5, f"upperarm_{s}": .5}, "acier")
            K.add(*tube([e + d2 * .14, e + d2 * .24, e + d2 * .72, e + d2 * .90], np.array([.056, .064, .050, .040]) * k * big, 12), {f"lowerarm_{s}": 1.}, "acier")
    if armor:
        big = 1.18 if "bulk" in ex else 1.
        rx, ry, cy = band(chest[2] + .10 * k, .03)
        for sg in (-1, 1): K.add(*ball([0, cy + sg * ry * .40, chest[2] + .11 * k], [rx * .80 * big, ry * .74 * big, .17 * k * big], 20, 12, e=.62), {"spine_03": .8, "spine_02": .2}, "plastron")
        for j in range(3): rx, ry, cy = band(waist + .035 * k + j * .042 * k, .045); belt(K, rx * big, ry * big, cy, waist + .04 * k + j * .042 * k, k, "spine_02", "lames", .042)
        for s in "lr":
            t, c, a = J[f"thigh_{s}"][0], J[f"calf_{s}"][0], J[f"foot_{s}"][0]; dt = c - t; dc = a - c
            K.add(*tube([t + dt * .28 + [0, -.02, 0], t + dt * .36 + [0, -.02, 0], t + dt * .78, t + dt * .85], np.array([.078, .092, .074, .06]) * k * big, 12), {f"thigh_{s}": 1.}, "acier")
            K.add(*ball(c + [0, -.045 * k, .0], np.array([.058, .048, .070]) * k * big, 12, 7), {f"calf_{s}": .5, f"thigh_{s}": .5}, "acier")
            K.add(*tube([c + dc * .14, c + dc * .22, c + dc * .75, c + dc * .85], np.array([.066, .076, .062, .054]) * k * big, 12), {f"calf_{s}": 1.}, "acier")
    if "conehat" in ex:
        p = [(.0, .115), (.05, .108), (.12, .078), (.20, .040), (.265, .012), (.27, .002), (.255, .0), (.12, .035), (.0, .05)]; n = 28; cv = []; cf = []
        for r, z in p:
            for i in range(n): a = 2 * math.pi * i / n; cv.append([math.cos(a) * r * k, hc[1] + math.sin(a) * r * k, hd[2] + hh * .76 + z * k])
        for j in range(len(p) - 1):
            for i in range(n): a, b = j * n + i, j * n + (i + 1) % n; cf.append((a, a + n, b + n, b))
        H(cv, cf, "chapeau")
    if "cap" in ex:
        for r0, z0, r1, z1 in ((.150, .70, .165, .86), (.215, .86, .20, 1.0)): H(*tube([[0, hc[1], hd[2] + hh * z0], [0, hc[1], hd[2] + hh * z1]], [r0 * k, r1 * k], 24), "chapeau")
    if "mask" in ex:
        H(*box([0, fy + .012, hd[2] + hh * .50], [hx * 1.55, .05, .034 * k]), "visiere"); H(*box([0, fy + .020, hd[2] + hh * .17], [hx * 1.0, .07, .085 * k]), "casque")
    if "pack" in ex:
        K.add(*box([0, back + .04, chest[2] + .10 * k], [.25 * k, .10, .30 * k]), {"spine_03": 1.}, "dos")
    if "core" in ex:
        K.add(*box([0, back + .07 * k, chest[2] + .06 * k], [.34 * k, .14 * k, .40 * k]), {"spine_03": 1.}, "dos")
        c = np.array([0, back + .15 * k, chest[2] - .10 * k]); K.add(*tube([c, c + [0, 0, .03], c + [0, 0, .29 * k], c + [0, 0, .32 * k]], np.array([.05, .065, .065, .05]) * k, 14), {"spine_03": 1.}, "fioles")
    return finish(name, K, J, obj, rig, k, waist, coat)

def ring_at(P, z, o):
    q = P[np.abs(P[:, 2] - z) < .03]; q = q if len(q) > 4 else P
    return (q[:, 0].max() - q[:, 0].min()) / 2 + o, (q[:, 1].max() - q[:, 1].min()) / 2 + o, (q[:, 1].max() + q[:, 1].min()) / 2
def belt(K, rx, ry, cy, z, k, bone, tag, h):
    n = 26; V = []; F = []
    for r, dz in ((-.012, -h / 2), (.006, -h / 2 + .006), (.006, h / 2 - .006), (-.012, h / 2)):
        for i in range(n): a = 2 * math.pi * i / n; V.append([math.cos(a) * (rx + r), cy + math.sin(a) * (ry + r), z + dz * k])
    for j in range(3):
        for i in range(n): a, b = j * n + i, j * n + (i + 1) % n; F.append((a, b, b + n, a + n))
    K.add(V, F, {bone: 1.}, tag)
def thick(V, F, t):
    V = np.asarray(V, float); N = normals(V, F); n = len(V); E = {}
    for f in F:
        for i in range(len(f)): a, b = f[i], f[(i + 1) % len(f)]; E[(a, b)] = E.get((a, b), 0) + 1
    rim = [(b, a, a + n, b + n) for (a, b) in E if (b, a) not in E]
    return np.vstack([V, V - N * t]), [tuple(f) for f in F] + [tuple(i + n for i in f)[::-1] for f in F] + rim
def lock(p, d, l, r, rnd, curl=.3, up=-.6):
    """Mèche pleine effilée."""
    d = np.array(d, float); d /= np.linalg.norm(d); P = [np.array(p, float)]; ph = rnd.random() * 6; sd = np.cross(d, (0, 0, 1)); sd /= max(1e-4, np.linalg.norm(sd))
    for j in range(5): d = d + np.array([0, 0, up * .28]) + sd * math.sin(ph + j * 1.7) * curl; d /= np.linalg.norm(d); P.append(P[-1] + d * l / 5)
    return tube(P, [r * q for q in (.9, 1.15, 1.05, .8, .45, .05)], 6, .7)
def hair(K, V, N, G, isb, h, hd, hc, hx, rnd, hood):
    sc = np.array(["scalp" in g and isb[i] for i, g in enumerate(G)]); v, f, w, ids = sub(V, F_ALL[0], [{}] * len(V), sc)
    n = normals(v, f); K.add(smooth(v, f, 2) + n * .014, f, {"head": 1.}, "cheveux")
    for i in np.linspace(0, len(ids) - 1, h["n"]).astype(int):
        i = ids[(i * 7 + 3) % len(ids)]; p = V[i]; q = N[i]; side = np.array([1. if p[0] > h["part"] else -1., 0, 0]); front = p[1] < hc[1] - .04
        d = q * .42 + side * (.75 if front else .2) + np.array([0, .30 if not front else .12, h["up"] - (.0 if q[2] > .7 else .45)]); K.add(*lock(p + q * .004, d, h["l"] * rnd.uniform(.7, 1.2) * (.75 if front and h["curl"] < .9 else 1), .021 * rnd.uniform(.8, 1.25), rnd, h["curl"] * .8), {"head": 1.}, "cheveux")
F_ALL = [None]

def skirt(K, V, W, dom, tig, J, c, k, waist, ex):
    """Pans du manteau, fendus devant, portés par leurs propres os."""
    P = V[tig & np.array([d.startswith(("spine", "pelvis", "thigh")) for d in dom])]; hem = c["hem"] * k; n = 44; m = 12; op = c.get("open", .30); cv = []; cw = []; cf = []
    for j in range(m):
        t = j / (m - 1); z = waist + .03 * k + (hem - waist - .03 * k) * t; rx, ry, cy = ring_at(P, max(z, J["pelvis"][0][2] - .06 * k), .030)
        if t < .3: e = t / .3; wx, wy, wc = ring_at(P, waist, .030); rx, ry, cy = wx + (rx - wx) * e, wy + (ry - wy) * e, wc + (cy - wc) * e
        fl = c["flare"] * k * t ** 1.15
        for i in range(n):
            u = i / (n - 1); a = -math.pi / 2 + op * .5 * (.25 + t) + (2 * math.pi - op * (.25 + t)) * u; fold = math.sin(u * 2 * math.pi * 8 + .6 * math.sin(u * 19)) * .020 * k * t ** 1.3
            bk = .06 * k * t * max(0, math.sin(a)); cv.append([math.cos(a) * (rx + fl + fold), cy + math.sin(a) * (ry + fl * .95 + fold + bk), z + .012 * math.sin(u * 40) * t])
            g = u * (CH - 1); i0 = min(int(g), CH - 2); fr = g - i0; s = max(0, (t - .08) / .92); wt = {}
            pel = max(0, 1 - s * 3.2); lo = min(1, max(0, (s - .30) / .40))
            for q, ww in ((i0, 1 - fr), (i0 + 1, fr)):
                for b, x in ((f"pan{q}_a", (1 - pel) * (1 - lo)), (f"pan{q}_b", (1 - pel) * lo)):
                    if ww * x > .01: wt[b] = wt.get(b, 0) + ww * x
            if pel > .01: wt["pelvis"] = pel
            cw.append(wt)
    for j in range(m - 1):
        for i in range(n - 1): a = j * n + i; cf.append((a, a + n, a + 1 + n, a + 1))
    v, f = thick(cv, cf, .012); K.add(v, f, cw * 2, "pans")
    if "feathers" in ex:   # manteau de plumes : du col à l'ourlet
        nk = J["neck_01"][0]; rnd = random.Random(5); cv = np.array(cv)
        for j in range(0, m, 1):
            for i in range(0, n, 2):
                q = min(n - 1, i + (j % 2)); a = cv[j * n + q]; b = cv[min(m - 1, j + 1) * n + q]; o = np.array([a[0], a[1] - .02, 0]); o /= np.linalg.norm(o)
                feather(K, a + o * .012, (b - a if j < m - 1 else a - cv[(j - 1) * n + q]) / .06 + o * .30, o, .15 * k * rnd.uniform(.85, 1.15), .032 * k, cw[j * n + q])
        S = [i for i in range(len(V)) if tig[i] and (dom[i].startswith(("spine", "clavicle", "upperarm"))) and V[i][2] > waist and V[i][2] < nk[2]]
        N = normals(V, F_ALL[0]); rnd.shuffle(S); done = []
        for i in S:
            if any(np.linalg.norm(V[i] - q) < .042 for q in done): continue
            if V[i][1] < J["spine_03"][0][1] - .05 and abs(V[i][0]) < .075 * k: continue
            done.append(V[i]); o = N[i]; feather(K, V[i] + o * .042, np.array([0, 0, -1.]) + o * .42, o, .125 * k * rnd.uniform(.8, 1.15), .028 * k, W[i])
def feather(K, p, d, o, l, r, w):
    d = np.array(d, float); d /= np.linalg.norm(d); s = np.cross(d, o); s /= max(1e-5, np.linalg.norm(s)); u = np.cross(s, d); V = []
    for t, q in ((0, .35), (.3, 1.), (.65, .85), (1., .04)): c = p + d * l * t; V += [c - s * r * q, c + u * .008 * (1 - t), c + s * r * q]
    F = [];
    for j in range(3):
        for i in (0, 1): a = j * 3 + i; F += [(a, a + 1, a + 4, a + 3)]
    v, f = thick(V, F, -.003) if np.dot(np.cross(np.subtract(V[1], V[0]), np.subtract(V[4], V[0])), o) > 0 else thick(V, [q[::-1] for q in F], -.003); K.add(v, f, w, "plumes")

def finish(name, K, J, obj, rig, k, waist, coat):
    """Assemble le maillage, ajoute les os du manteau et de l'arme."""
    bpy.data.objects.remove(obj)
    V = np.vstack(K.v); bpy.context.view_layer.objects.active = rig; rig.name = "Squelette"; bpy.ops.object.mode_set(mode="EDIT"); eb = rig.data.edit_bones
    for b in eb: 
        if b.name in J: b.head = J[b.name][0]; b.tail = J[b.name][1]
    if coat:
        op = coat.get("open", .3)
        for q in range(CH):
            a = -math.pi / 2 + op * .5 + (2 * math.pi - op) * q / (CH - 1); r0, r1 = .13 * k, .13 * k + coat["flare"] * k; h = np.array([math.cos(a) * r0, .01 + math.sin(a) * r0 * .8, waist - .02 * k]); e = np.array([math.cos(a) * r1, .01 + math.sin(a) * r1, coat["hem"] * k]); m = (h + e) / 2
            for s, x, y in (("a", h, m), ("b", m, e)): b = eb.new(f"pan{q}_{s}"); b.head = x; b.tail = y; b.parent = eb["pelvis"] if s == "a" else eb[f"pan{q}_a"]
    g = eb.new("arme"); g.head = (0, -.3 * k, 1.1 * k); g.tail = (0, -.5 * k, 1.1 * k); g.parent = eb["Root"]
    bpy.ops.object.mode_set(mode="OBJECT")
    me = bpy.data.meshes.new(name); me.from_pydata(V.tolist(), [], K.f); me.validate(); ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    at = me.attributes.new("piece", "INT", "FACE"); tags = sorted(set(K.tag))
    if len(me.polygons) == len(K.tag): at.data.foreach_set("value", [tags.index(t) for t in K.tag])
    for i, w in enumerate(K.w):
        s = sum(w.values()) or 1
        for b, x in w.items(): (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([i], x / s, "REPLACE")
    ob.parent = rig; md = ob.modifiers.new("Armature", "ARMATURE"); md.object = rig
    for p in me.polygons: p.use_smooth = True
    return ob, rig, k, waist
_h = human
def human(sp):
    r = _h(sp); F_ALL[0] = r[3]; return r
