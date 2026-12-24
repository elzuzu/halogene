"""Animations : solveur de pose (hanches, jambes et bras résolus, manteau à retard) puis export glTF.
blender -b DOSSIER/nom.blend -P move.py -- DOSSIER nom SORTIE.glb [bande.png clip]"""
import bpy, sys, math, numpy as np
from mathutils import Matrix, Quaternion
A = sys.argv[sys.argv.index("--") + 1:]; D, name, dst = A[:3]
rig = bpy.data.objects["Squelette"]; ob = bpy.data.objects[name]; k = rig["k"]; FREE = name in ("civ_a", "civ_b", "ilse"); FPS = 30
B = {b.name: b for b in rig.data.bones}; H = {n: np.array(b.head_local[:]) for n, b in B.items()}; T = {n: np.array(b.tail_local[:]) for n, b in B.items()}; R = {n: np.array(b.matrix_local.to_3x3()) for n, b in B.items()}; PA = {n: (b.parent.name if b.parent else None) for n, b in B.items()}
ORD = [b.name for b in rig.data.bones]
nz = lambda v: v / max(1e-9, np.linalg.norm(v)); ar = lambda *v: np.array(v, float)
def rot(ax, a):
    x, y, z = nz(np.asarray(ax, float)); c, s = math.cos(a), math.sin(a); C = 1 - c
    return np.array([[c + x*x*C, x*y*C - z*s, x*z*C + y*s], [y*x*C + z*s, c + y*y*C, y*z*C - x*s], [z*x*C - y*s, z*y*C + x*s, c + z*z*C]])
def eul(yaw=0, pitch=0, roll=0): return rot((0, 0, 1), yaw) @ rot((1, 0, 0), pitch) @ rot((0, 1, 0), roll)   # pitch > 0 : penché en avant
def fr(d, n): d = nz(d); n = nz(n - d * (n @ d)); return np.stack([d, n, np.cross(d, n)], 1)
def slerp(a, b, t): return np.array(Matrix(a.tolist()).to_quaternion().slerp(Matrix(b.tolist()).to_quaternion(), t).to_matrix())
def limb(S, W, up, lo, end, pole, rp):
    """Deux os : renvoie les rotations monde de up et lo pour amener end en W."""
    a, b = H[lo] - H[up], H[end] - H[lo]; la, lb = np.linalg.norm(a), np.linalg.norm(b); L = W - S; d = min(np.linalg.norm(L), (la + lb) * .997); d = max(d, abs(la - lb) + .02); L = nz(L)
    p = nz(pole - L * (pole @ L)); c = (la*la + d*d - lb*lb) / (2 * la * d); c = max(-1, min(1, c)); E = S + L * la * c + p * la * math.sqrt(1 - c*c); W2 = S + L * d
    r0 = H[end] - H[up]; n0 = np.cross(rp - nz(r0) * (rp @ nz(r0)), r0); n1 = np.cross(p, L)
    return fr(E - S, n1) @ fr(a, n0).T, fr(W2 - E, n1) @ fr(b, n0).T, E
FW = ar(0, -1, 0); UP = ar(0, 0, 1); SX = {"l": 1., "r": -1.}; FN = ("index", "middle", "ring", "pinky")
HF = {s: nz(H[f"middle_01_{s}"] - H[f"hand_{s}"]) for s in "lr"}; HT = {s: nz(H[f"index_01_{s}"] - H[f"pinky_01_{s}"]) for s in "lr"}; PN = {}
for s in "lr":
    q = nz(np.cross(HF[s], HT[s])); PN[s] = q if q @ ar(-SX[s], 0, -.5) > 0 else -q
PANS = [q for q in range(8) if f"pan{q}_a" in B]; PO = {q: nz((T[f"pan{q}_b"] - H[f"pan{q}_a"]) * ar(1, 1, 0)) for q in PANS}
def foot(s, x, y, lift, pitch, yaw=0.):
    """Pied posé : pivote sur la pointe si le talon se lève, sur le talon sinon. Renvoie cheville et rotation."""
    Q = rot(UP, yaw) @ rot((1, 0, 0), pitch); a = H[f"foot_{s}"]; piv = (H[f"ball_{s}"] * ar(1, 1, 0)) if pitch > 0 else (a * ar(1, 1, 0) + ar(0, .05 * k, 0))
    return ar(x, y, lift) + (piv - a * ar(1, 1, 0)) + Q @ (a - piv), Q
def solve(p):
    """p : hip (décalage), pel, spine, head (yaw, pitch, roll), feet {s: (x, y, lift, pitch, yaw)}, bras."""
    M = {}; X = {}; M["Root"] = np.eye(3); X["Root"] = H["Root"]; I = np.eye(3)
    M["pelvis"] = eul(*p.get("pel", (0, 0, 0))); X["pelvis"] = H["pelvis"] + np.asarray(p.get("hip", (0, 0, 0)), float) * k
    def put(b): X[b] = X[PA[b]] + M[PA[b]] @ (H[b] - H[PA[b]])
    sp = p.get("spine", (0, 0, 0))
    for i in (1, 2, 3): b = f"spine_0{i}"; put(b); M[b] = M["pelvis"] @ eul(*[x * i / 3 for x in sp])
    c = M["spine_03"]; put("neck_01"); hd = eul(*p.get("head", (0, 0, 0))); hd = hd if p.get("headabs", True) else c @ hd
    M["neck_01"] = slerp(c, hd, .5); put("head"); M["head"] = hd
    for s in "lr": b = f"clavicle_{s}"; put(b); M[b] = c @ rot((0, 1, 0), -SX[s] * p.get("shrug", 0.)); put(f"upperarm_{s}")
    cs = lambda v: X["spine_03"] + c @ (np.asarray(v, float) * k - H["spine_03"]); g = p.get("gun")
    # Arme : dans le repère du torse, ou du monde quand elle tombe.
    if g:
        gp, gd, gu = g; gp, gd, gu = cs(gp), c @ nz(ar(*gd)), c @ nz(ar(*gu))
    else: gp, gd, gu = (np.asarray(p["gunw"][0], float) * k, nz(ar(*p["gunw"][1])), nz(ar(*p["gunw"][2]))) if "gunw" in p else (cs((.05, .22, 1.2)), c @ nz(ar(.75, 0, -.6)), c @ FW)
    M["arme"] = fr(gd, gu) @ fr(FW, UP).T; X["arme"] = gp; gr = np.cross(gd, M["arme"] @ UP)     # vers la droite du tireur
    for s in "lr":
        ho = p.get("hands", {}).get(s); S = X[f"upperarm_{s}"]
        if ho is None:   # main sur l'arme
            if s == "r": f, t = gd * .9 - UP * .25 - gr * .25, M["arme"] @ UP; w = gp - nz(f) * .085 * k - M["arme"] @ UP * .035 * k; pole = c @ ar(-.75, .35, -.75)
            else: f, t = gd * .55 - gr * .2 + M["arme"] @ UP * .55, gd * .6 - gr * .9; w = gp + gd * p.get("reach", .30) * k - nz(f) * .08 * k - M["arme"] @ UP * .045 * k; pole = c @ ar(.6, .1, -.9)
            curl = .95
        else:
            w, f, t, pole, curl = ho; w = cs(w) if len(w) == 3 else np.asarray(w[:3], float) * k; f, t, pole = c @ nz(ar(*f)), c @ nz(ar(*t)), c @ ar(*pole)
        e0 = H[f"lowerarm_{s}"]; r0 = nz(H[f"hand_{s}"] - H[f"upperarm_{s}"]); rp = e0 - H[f"upperarm_{s}"]; rp = nz(rp - r0 * (rp @ r0))
        M[f"upperarm_{s}"], M[f"lowerarm_{s}"], _ = limb(S, w, f"upperarm_{s}", f"lowerarm_{s}", f"hand_{s}", pole, rp); put(f"lowerarm_{s}"); put(f"hand_{s}")
        M[f"hand_{s}"] = fr(f, t) @ fr(HF[s], HT[s]).T; ax = np.cross(HF[s], PN[s])
        for q in FN:
            for i in (1, 2, 3): b = f"{q}_0{i}_{s}"; put(b); M[b] = M[f"hand_{s}"] @ rot(ax, curl * (.75 + .75 * (i - 1)))
        for i in (1, 2, 3): b = f"thumb_0{i}_{s}"; put(b); M[b] = M[f"hand_{s}"] @ rot(ax, curl * .25 * i)
        put(f"thigh_{s}"); an, Q = foot(s, *p["feet"][s]) if "feet" in p else (H[f"foot_{s}"], I); an = an if "feet" in p else an
        kp = p.get("knee", {}).get(s, ar(SX[s] * .16, -1, 0)); kp = M["pelvis"] @ ar(*kp) if p.get("kneerel") else rot(UP, p.get("pel", (0,))[0]) @ ar(*kp)
        M[f"thigh_{s}"], M[f"calf_{s}"], _ = limb(X[f"thigh_{s}"], an, f"thigh_{s}", f"calf_{s}", f"foot_{s}", kp, FW); put(f"calf_{s}"); put(f"foot_{s}")
        M[f"foot_{s}"] = Q; put(f"ball_{s}"); pt = p["feet"][s][3] if "feet" in p else 0; M[f"ball_{s}"] = Q @ rot((1, 0, 0), -max(0, pt) * .9)
    # Poussée des cuisses sur chaque pan du manteau, dans le repère du bassin.
    push = {}
    for q in PANS:
        v = 0.
        for s in "lr":
            d = M["pelvis"].T @ (M[f"thigh_{s}"] @ nz(H[f"calf_{s}"] - H[f"thigh_{s}"])); near = max(0., min(1., .55 + SX[s] * PO[q][0] * 1.4)); v = max(v, (d[0] * PO[q][0] + d[1] * PO[q][1] - .10) * near)
        push[q] = max(0., v)
    return M, X, push
# --- Clips : fonctions du temps u dans [0, 1]
tau = 2 * math.pi; sn = lambda x: math.sin(tau * x); cn = lambda x: math.cos(tau * x)
def ease(x): x = max(0., min(1., x)); return x * x * (3 - 2 * x)
def rest(s): a = H[f"foot_{s}"]; return a[0], a[1]
def stand(w=.02, fwd=.10): return {"l": (rest("l")[0] + w * k, rest("l")[1] - fwd * k, 0, 0, .15), "r": (rest("r")[0] - w * k, rest("r")[1] + fwd * k, 0, 0, -.45)}
LOW = ((-.10, -.24, 1.09), (.62, -.75, -.42), (0, 0, 1)); AIM = ((-.055, -.30, 1.375), (.04, -1, .0), (0, 0, 1)); RUN = ((-.12, -.22, 1.10), (.80, -.52, .10), (0, 0, 1))
def mix(a, b, t): return tuple(tuple(x + (y - x) * t for x, y in zip(p, q)) for p, q in zip(a, b))
def arms(sw, spread=.0, bend=.35):
    """Bras libres : balancement sw (gauche avance quand sw > 0)."""
    o = {}
    for s in "lr":
        q = sw * SX[s]; sh = H[f"upperarm_{s}"] / k; a = q; l = .235 * 1.05; e = ar(SX[s] * (.10 + spread), -math.sin(a) * .25, -math.cos(a) * .25); f = a + bend + max(0, q) * .6
        w = sh + e + ar(SX[s] * -.02, -math.sin(f) * .24, -math.cos(f) * .24); o[s] = (tuple(w), (0, -math.sin(f), -math.cos(f)), (0, -1, .25), (SX[s] * .35, 1, 0), .45)
    return o
def gait(u, L, st, lift, pmax, strike, w):
    f = {}
    for s, o in (("l", 0.), ("r", .5)):
        q = (u + o) % 1.; Am = L * st / 2; x0, y0 = rest(s)
        if q < st:
            v = q / st; y = -Am + 2 * Am * v; pi = -strike * (1 - ease(v / .18)) + pmax * ease((v - .55) / .45) ** 1.3; z = 0.
        else:
            v = (q - st) / (1 - st); y = Am - 2 * Am * ease(v * .97 + .03 * v * v); z = lift * math.sin(math.pi * min(1, v ** .85)) ** 1.15; pi = pmax * (1 - ease(v / .75)) - strike * ease((v - .6) / .4)
        f[s] = (x0 * w, y0 + (y - .015) * k, z * k, pi, SX[s] * .10)
    return f
def c_idle(u):
    b = sn(u); p = dict(hip=(.012 * sn(u), 0, -.030 + .006 * b), pel=(-.10, .02, .015 * sn(u)), spine=(-.05, .06 + .022 * b, 0), head=(.10 * sn(u) * (.5 + .5 * cn(u)), .05, 0), feet=stand(), shrug=.03 * b)
    if FREE: p["hands"] = arms(.03 * b, .02 + .004 * b, .30)
    else: p["gun"] = mix(LOW, ((-.10, -.24, 1.10), (.62, -.75, -.40), (0, 0, 1)), .5 + .5 * b)
    return p
def c_walk(u, L=1.42):
    p = dict(hip=(.022 * sn(u + .02), 0, -.040 - .018 * cn(2 * u + .08)), pel=(.10 * cn(u), .03, .035 * sn(u)), spine=(-.17 * cn(u), .05, -.03 * sn(u)), head=(0, .06, 0), feet=gait(u, L, .60, .075, .75, .32, .62))
    if FREE: p["hands"] = arms(-.46 * cn(u), .02, .28)
    else: g = mix(LOW, LOW, 0); p["gun"] = ((g[0][0], g[0][1], g[0][2] + .010 * cn(2 * u)), (g[1][0] + .05 * cn(u), g[1][1], g[1][2]), g[2])
    return p
def c_run(u, L=2.55):
    p = dict(hip=(.016 * sn(u), -.05, -.075 - .042 * cn(2 * u + .30)), pel=(.16 * cn(u), .16, .05 * sn(u)), spine=(-.30 * cn(u), .15, -.04 * sn(u)), head=(0, .12, 0), feet=gait(u, L, .37, .27, 1.05, .22, .42), shrug=.05)
    if FREE: p["hands"] = arms(-.70 * cn(u), .03, 1.0)
    else: p["gun"] = ((RUN[0][0], RUN[0][1], RUN[0][2] + .018 * cn(2 * u + .2)), (RUN[1][0], RUN[1][1] + .10 * cn(u), RUN[1][2] + .04 * sn(2 * u)), RUN[2])
    return p
def aimed(u, kick=0.):
    b = sn(u); p = dict(hip=(0, -.03 + .012 * kick, -.085 + .004 * b), pel=(-.42, .06 - .02 * kick, 0), spine=(.32, .09 - .06 * kick, 0), head=(-.02, .06 - .03 * kick, .07), feet=stand(.06, .20), shrug=.10)
    g = AIM; p["gun"] = ((g[0][0], g[0][1] + .050 * kick, g[0][2] + .003 * b + .008 * kick), (g[1][0], g[1][1], .09 * kick), g[2]); return p
def c_aim(u): return aimed(u)
def c_shoot(u): return aimed(0., math.exp(-u * 5.5) * min(1, u * 22) * 1.3)
def c_aimwalk(u):
    p = c_walk(u, 1.05); p.pop("hands", None); q = aimed(0.); p["spine"] = (-.12 * cn(u) + .02, .11, 0); p["head"] = q["head"]; p["shrug"] = .1; p["hip"] = (p["hip"][0], -.02, p["hip"][2] - .045); g = q["gun"]; p["gun"] = ((g[0][0], g[0][1], g[0][2] + .006 * cn(2 * u)), g[1], g[2]); return p
# Postures propres à certaines armes : à la hanche, au poing, à l'épaule. (arme, main gauche, hausse d'épaules)
POSE = dict(hanche=(((-.20, -.19, 1.00), (.10, -1, -.02), (0, 0, 1)), .34, .02), poing=(((-.02, -.45, 1.40), (.02, -1, 0), (0, 0, 1)), .03, .06), epaule=(((-.165, -.24, 1.42), (.03, -1, .02), (0, 0, 1)), .20, .12))
def held(fn, nm):
    g0, reach, sh = POSE[nm]; heavy = nm == "hanche"
    def f(u):
        p = fn(u); a = p["gun"]; d = tuple(x - y for x, y in zip(a[0], AIM[0])); kz = a[1][2] - AIM[1][2]
        p["gun"] = (tuple(x + y for x, y in zip(g0[0], d)), (g0[1][0], g0[1][1], g0[1][2] + kz * (.4 if heavy else 1.2)), g0[2]); p["reach"] = reach; p["shrug"] = sh
        if heavy: h = p["hip"]; p["hip"] = (h[0], h[1] + .03, h[2] - .03); s = p["spine"]; p["spine"] = (s[0], s[1] - .10, s[2]); p["head"] = (-.02, .08, 0)
        return p
    return f
def c_hit(u):
    a = math.exp(-u * 4) * math.sin(min(1, u * 5) * math.pi / 2) * 1.2; p = c_idle(0.); p["spine"] = (.25 * a, -.25 * a, .12 * a); p["head"] = (.25 * a, -.20 * a, .1 * a); p["hip"] = (0, .05 * a, -.03 - .05 * a); return p
def c_stun(u):
    p = c_idle(u); s = sn(u); p["pel"] = (0, .10, .05 * s); p["spine"] = (.10 * s, .42 + .05 * sn(2 * u), .10 * s); p["head"] = (.15 * s, .75, .12 * s); p["hip"] = (.03 * s, -.02, -.10); H2 = arms(.05 * s, .02, .4)
    p["hands"] = {"l": ((.10, -.13, 1.52), (-.45, .1, .9), (.2, -.4, .5), (1, -.5, -.2), .5), "r": H2["r"]}
    if not FREE: p["hands"].pop("r"); p["gun"] = LOW
    return p
def c_work(u):
    f = {"l": (rest("l")[0] * .8, rest("l")[1] - .30 * k, 0, 0, .1), "r": (rest("r")[0] * .8, rest("r")[1] + .30 * k, 0, 1.25, 0)}; a, b = .035 * sn(2 * u), .035 * sn(2 * u + .37)
    p = dict(hip=(0, .03, -.44 + .004 * sn(u)), pel=(0, .10, 0), spine=(.05 * sn(u), .42, 0), head=(.08 * sn(u), .55, 0), feet=f, knee={"l": ar(.25, -1, .2), "r": ar(-.12, -1, -.5)})
    p["hands"] = {"l": ((.10 + a, -.42 + b * .6, 1.10 + b), (-.25, -.9, -.2), (-.3, -.1, .9), (.7, .4, -.6), .5), "r": ((-.10 + b, -.42 + a * .6, 1.10 + a), (.25, -.9, -.2), (.3, -.1, .9), (-.7, .4, -.6), .5)}; return p
def c_call(u):
    a = ease(u * 5) * ease((1 - u) * 5); p = c_idle(0.); p["spine"] = (-.10 * a, .06 - .10 * a, 0); p["head"] = (0, -.10 * a, 0); h = arms(0, .02, .3); w = .03 * sn(3 * u) * a
    up = ((.30, -.14 + w, 1.74), (.25, -.15, 1), (-1, -.2, .1), (1, .3, -.4), .1); lo = h["l"]; m = lambda x, y: tuple(p + (q - p) * a for p, q in zip(x, y)); p["hands"] = {"l": (m(lo[0], up[0]), m(lo[1], up[1]), m(lo[2], up[2]), m(lo[3], up[3]), .3)}
    if FREE: p["hands"]["r"] = h["r"]
    else: p["gun"] = LOW
    return p
def c_cower(u):
    t = .012 * sn(5 * u); p = dict(hip=(t, .02, -.38), pel=(0, .18, 0), spine=(.04 * sn(u), .55, 0), head=(.10 * sn(u), .60, 0), feet=stand(.02, .12), shrug=.22)
    p["hands"] = {s: ((SX[s] * (.10 + t), -.10, 1.60 + t), (-SX[s] * .5, .55, .7), (SX[s] * -.6, -.4, .3), (SX[s] * .9, -.8, .0), .5) for s in "lr"}; return p
def fall(u, back):
    t = u * 1.15; a = min(1, t / .62); g = a * a; bo = .030 * math.sin(math.pi * min(1, max(0, (t - .62) / .22))) if t > .62 else 0; e = ease(a); sg = -1 if back else 1; idl = c_idle(0.); z = -.03 - (H["pelvis"][2] / k - .145 - .03) * g + bo; y = (.42 if back else -.30) * e
    p = dict(hip=(.03 * e, y, z), pel=(.25 * e, sg * (1.52 if back else 1.50) * g ** .9, .10 * math.sin(math.pi * a)), spine=(.15 * e, sg * -.05 * e + .35 * math.sin(math.pi * a) * -sg, .08 * e), head=(.55 * e, sg * 1.35 * g, .1 * e), kneerel=True)
    f0 = idl["feet"]; tg = {}; ph = H["pelvis"][1] + y * k
    for s in "lr":
        q = f0[s]; yy = ph - sg * -1 * 0 + (-(.70 if s == "l" else .80) if back else (.72 if s == "l" else .80)) * k; tg[s] = (q[0] + SX[s] * .10 * k * e, q[1] + (yy - q[1]) * e, (.035 + (0 if back else .02)) * k * g + (.12 * k * math.sin(math.pi * a) if s == "l" else 0), q[3] + ((-.95 if back else 1.35) - q[3]) * g, q[4] + SX[s] * .5 * e)
    p["feet"] = tg; p["knee"] = {s: ar(SX[s] * .35, -1, .0) for s in "lr"}; r = arms(0, .02, .3); o = {}
    for s in "lr":
        w1 = (SX[s] * (.52 if s == "l" else .46), -.03 if back else -.06, 1.36 if s == "l" else 1.02); m = lambda x, y: tuple(i + (j - i) * e for i, j in zip(x, y)); o[s] = (m(r[s][0], w1), m(r[s][1], (SX[s], -.1, .25 if s == "l" else -.4)), m(r[s][2], (0, -.3, 1)), m(r[s][3], (0, 1 if back else -1, -.4)), .35)
    p["hands"] = o
    if not FREE: w = min(1, t / .5); p["gunw"] = ((-.12 - .42 * w, -.26 - .10 * w + (.2 if back else -.35) * w, max(.045, 1.09 - 1.05 * w * w)), (.62 - .3 * w, -.75, -.42 * (1 - w)), (-w, 0, 1.02 - w)) 
    return p
CL = dict(idle=(c_idle, 3.0, 1), walk=(c_walk, 1.02, 1), run=(c_run, .66, 1), hit=(c_hit, .45, 0), stun=(c_stun, 2.4, 1), work=(c_work, 1.6, 1), call=(c_call, 1.8, 0), death_a=(lambda u: fall(u, True), 1.15, 0), death_b=(lambda u: fall(u, False), 1.15, 0))
if FREE: CL["cower"] = (c_cower, 1.6, 1)
CL.update(aim=(c_aim, 2.4, 1), shoot=(c_shoot, .30, 0), aimwalk=(c_aimwalk, .92, 1))
TR = dict(run=.42, walk=.12, aimwalk=.08)
if not FREE:
    for q in POSE:
        for c in ("aim", "shoot", "aimwalk"): CL[f"{c}_{q}"] = (held(CL[c][0], q), CL[c][1], CL[c][2])
        TR[f"aimwalk_{q}"] = .08
rig.animation_data_create(); 
for b in rig.pose.bones: b.rotation_mode = "QUATERNION"
def bake(nm):
    fn, dur, loop = CL[nm]; n = max(6, round(dur * FPS)); act = bpy.data.actions.new(nm); rig.animation_data.action = act; S = [solve(fn(i / n)) for i in range(n + 1)]; last = {}
    lagf = max(1, round(.07 * FPS)); tr = TR.get(nm, 0.); amp = 1. if tr else .35
    ang = {q: [S[i][2][q] * .85 + tr * max(0, PO[q][1]) - tr * .25 * max(0, -PO[q][1]) for i in range(n + 1)] for q in PANS}; get = lambda q, i: ang[q][i % n] if loop else ang[q][max(0, min(n, i))]
    for i in range(n + 1):
        M, X, _ = S[i]
        for q in PANS:
            ax = np.cross(ar(0, 0, -1), PO[q]); fl = .045 * amp * math.sin(tau * (i / n * (2 if tr else 1) - q * .19)); a = (get(q, i) + get(q, i - 1) + get(q, i + 1)) / 3; b = (get(q, i - lagf) + get(q, i - lagf - 1)) / 2
            M[f"pan{q}_a"] = M["pelvis"] @ rot(ax, a + fl * .5); M[f"pan{q}_b"] = M["pelvis"] @ rot(ax, b * .72 + fl * 1.6 * (1 if loop else 0) + tr * .15 * max(0, PO[q][1]))
        for b in ORD:
            if b == "Root": continue
            pb = rig.pose.bones[b]; q = Matrix((R[b].T @ M[PA[b]].T @ M[b] @ R[b]).tolist()).to_quaternion()
            if b in last and last[b].dot(q) < 0: q.negate()
            last[b] = q.copy(); finger = b.split("_")[0] in FN + ("thumb",)
            if finger and i not in (0, n) and nm != "call": continue
            pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=i, group=b)
            if b in ("pelvis", "arme"): pb.location = (R[b].T @ (X[b] - H[b])).tolist(); pb.keyframe_insert("location", frame=i, group=b)
    tk = rig.animation_data.nla_tracks.new(); tk.name = nm; tk.strips.new(nm, 0, act).name = nm; rig.animation_data.action = None; tk.mute = True; return n
N = {c: bake(c) for c in CL}; print(name, "clips", N)
if len(A) > 3:   # bande de contrôle : une ligne par clip demandé
    S = bpy.context.scene; cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); S.collection.objects.link(cam); S.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.5 * k; e = math.radians(18); y = math.radians(float(A[5]) if len(A) > 5 else 60)
    cam.location = (math.sin(y) * 9 * math.cos(e), -math.cos(y) * 9 * math.cos(e), .85 * k + 9 * math.sin(e)); cam.rotation_euler = (math.pi / 2 - e, 0, y); S.render.engine = "BLENDER_WORKBENCH"; s = S.display.shading; s.light = "STUDIO"; s.show_cavity = True; S.render.resolution_x = S.render.resolution_y = 300
    s.color_type = "TEXTURE" if A[-1] == "tex" else "MATERIAL"; bpy.ops.mesh.primitive_plane_add(size=30); g = bpy.ops.mesh.primitive_cube_add(size=1); g = bpy.context.object; g.scale = (.05 * k, .72 * k, .09 * k)
    for r, c in enumerate(A[4].split(",")):
        rig.animation_data.action = bpy.data.actions[c]; bpy.context.view_layer.update()
        if hasattr(rig.animation_data, "action_slot") and rig.animation_data.action_slot is None: rig.animation_data.action_slot = bpy.data.actions[c].slots[0]
        for i in range(8):
            S.frame_set(round(N[c] * i / (8 if CL[c][2] else 7))); m = rig.pose.bones["arme"]; g.hide_render = FREE; q = m.matrix; d = (q.to_3x3() @ rig.data.bones["arme"].matrix_local.to_3x3().inverted()); g.rotation_euler = d.to_euler(); from mathutils import Vector; g.location = q.translation + d @ Vector((0, -.18 * k, .03 * k)); S.render.filepath = f"{A[3]}_{r}_{i}.png"; bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(g); bpy.data.objects.remove(cam); rig.animation_data.action = None; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type == "MESH" and o != ob]
if dst != "-":
    for t in rig.animation_data.nla_tracks: t.mute = False
    bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_yup=True, export_image_format="NONE" if not ob.data.materials else "AUTO", export_optimize_animation_size=True)
