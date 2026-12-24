"""Machines en pièces articulées : blender -b -P mach.py -- DOSSIER nom SORTIE.glb. Même sorties que guide.py. Avant = -Y, gauche = +X, mètres du jeu."""
import bpy, bmesh, sys, math, numpy as np
from mathutils import Matrix, Vector
out, name, dst = sys.argv[sys.argv.index("--") + 1:][:3]; bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
PARTS = {}; PIV = {"corps": ((0, 0, 0), None)}; pi = math.pi
def add(part, V, F, sub=0, bev=0., seg=1):
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in V]; [bm.faces.new([vs[i] for i in f]) for f in F]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bev: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .5], offset=bev, segments=seg, affect="EDGES", profile=.6, clamp_overlap=True)
    me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free()
    if sub:
        o = bpy.data.objects.new("t", me); S.collection.objects.link(o); m = o.modifiers.new("s", "SUBSURF"); m.levels = m.render_levels = sub; me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    PARTS.setdefault(part, []).append(me)
def bx(part, c, s, bev=.04, rx=0., ry=0., rz=0., top=(1, 1), sh=(0, 0), seg=1):
    """Boîte de centre c, taille s ; top = échelle du dessus, sh = décalage du dessus."""
    M = Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rx, 3, "X"); V = []
    for z in (-1, 1):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)): k = top if z > 0 else (1, 1); V.append(Vector(c) + M @ Vector((x * s[0] / 2 * k[0] + (sh[0] if z > 0 else 0), y * s[1] / 2 * k[1] + (sh[1] if z > 0 else 0), z * s[2] / 2)))
    add(part, V, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 0, bev, seg)
def lathe(part, a, b, pr, n=16, cap=True):
    """Révolution de a vers b ; pr = [(t, rayon)]."""
    a, b = Vector(a), Vector(b); z = (b - a); q = z.to_track_quat("Z", "Y"); V = [a + z * t + q @ Vector((math.cos(i / n * 2 * pi) * r, math.sin(i / n * 2 * pi) * r, 0)) for t, r in pr for i in range(n)]
    F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(pr) - 1) for i in range(n)]
    if cap: F += [tuple(range(n)), tuple(range((len(pr) - 1) * n, len(pr) * n))]
    add(part, V, F)
cyl = lambda part, a, b, r, r2=None, n=16, e=.0: lathe(part, a, b, [(0, r - e), (e / max(1e-6, (Vector(b) - Vector(a)).length), r), (1 - e / max(1e-6, (Vector(b) - Vector(a)).length), r if r2 is None else r2), (1, (r if r2 is None else r2) - e)] if e else [(0, r), (1, r if r2 is None else r2)], n)
def torus(part, c, ax, R, r, n=24, m=8, sy=1., a0=0., a1=2 * pi):
    q = Vector(ax).to_track_quat("Z", "Y"); full = abs(a1 - a0 - 2 * pi) < .01; N = n if full else n + 1; V = [Vector(c) + q @ Vector((math.cos(u) * (R + r * math.cos(v)), math.sin(u) * (R + r * math.cos(v)), r * sy * math.sin(v))) for u in (a0 + (a1 - a0) * i / n for i in range(N)) for v in (j / m * 2 * pi for j in range(m))]
    F = [(i * m + j, i * m + (j + 1) % m, ((i + 1) % N) * m + (j + 1) % m, ((i + 1) % N) * m + j) for i in range(n) for j in range(m)]
    if not full: F += [tuple(range(m)), tuple(range(n * m, n * m + m))]
    add(part, V, F)
def loft(part, R, sub=0, bev=0.):
    n = len(R[0]); V = [p for r in R for p in r]; add(part, V, [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(R) - 1) for i in range(n)] + [tuple(range(n)), tuple(range(len(V) - n, len(V)))], sub, bev)
def ring(y, half): return [(x, y, z) for x, z in half] + [(-x, y, z) for x, z in half[::-1]]
def wheel(p, x, y, r, w, par="corps"):
    PIV[p] = ((x, y, r), par); s = 1 if x > 0 else -1; lathe(p, (x - s * w / 2, y, r), (x + s * w / 2, y, r), [(0, r * .86), (.12, r), (.88, r), (1, r * .88), (1.0, r * .66), (.90, r * .60), (.92, r * .30), (1.04, r * .24), (1.04, .001)], 22)
    for i in range(5): a = i / 5 * 2 * pi; bx(p, (x + s * w * .44, y + math.cos(a) * r * .44, r + math.sin(a) * r * .44), (w * .12, r * .16, r * .36), .01, rx=a - pi / 2 + pi)
def plate(part, P, th):
    P = [Vector(p) for p in P]; n = (P[1] - P[0]).cross(P[-1] - P[0]).normalized() * th / 2; N = len(P); add(part, [p + n for p in P] + [p - n for p in P], [tuple(range(N)), tuple(range(2 * N - 1, N - 1, -1))] + [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)])
def berline():
    def sec(y, w, z0, belt, rw, roof): return ring(y, [(w * .45, z0), (w * .88, z0), (w, z0 + .16), (w * 1.0, (z0 + belt) / 2), (w * .98, belt), (rw, roof - (roof - belt) * .16), (rw * .72, roof), (rw * .25, roof + .02)])
    loft("corps", [sec(-2.34, .72, .42, .66, .60, .76), sec(-2.22, .92, .32, .74, .80, .86), sec(-1.75, 1.02, .28, .86, .92, 1.0), sec(-1.2, 1.05, .28, .98, .92, 1.16), sec(-.75, 1.06, .28, 1.04, .84, 1.60), sec(-.1, 1.06, .28, 1.06, .80, 1.90), sec(.7, 1.06, .28, 1.08, .80, 1.94), sec(1.45, 1.05, .28, 1.10, .80, 1.82), sec(2.0, 1.02, .30, 1.10, .80, 1.55), sec(2.24, .95, .36, 1.04, .78, 1.20), sec(2.32, .78, .46, .92, .64, 1.0)], 2)
    for x in (-1, 1):
        for y, n in ((-1.45, "a"), (1.42, "b")): wheel(f"roue_{n}{'g' if x > 0 else 'd'}", x * .92, y, .42, .30); torus("corps", (x * 1.0, y, .42), (1, 0, 0), .50, .055, 18, 8, 2.0, 0, 2 * pi)
        bx("corps", (x * 1.14, -.85, 1.14), (.20, .12, .13), .03); bx("corps", (x * 1.05, .0, .34), (.10, 1.9, .10), .03)
    bx("corps", (0, -2.33, .52), (1.1, .08, .12), .02); bx("corps", (0, 2.32, .52), (1.2, .08, .14), .02)
def fourgon():
    bx("corps", (0, .05, .72), (1.7, 6.0, .36), .05); bx("corps", (0, .95, 1.78), (2.30, 4.1, 1.70), .10, top=(.93, .98)); bx("corps", (0, -2.0, 1.52), (2.20, 1.7, 1.35), .10, top=(.86, .62), sh=(0, .24)); bx("corps", (0, -2.88, 1.02), (2.24, .40, .62), .07); bx("corps", (0, -3.12, .78), (2.0, .16, .30), .04)
    bx("corps", (0, -2.78, 1.62), (1.76, .08, .14), .02, rx=-.38); bx("corps", (0, 3.02, 1.7), (1.8, .10, 1.4), .03)
    for y in (-.95, -.1, .75, 1.6, 2.45): bx("corps", (0, y + .1, 1.78), (2.36, .10, 1.62), .03, top=(.93, 1)); bx("corps", (0, y + .1, 2.65), (2.1, .10, .08), .02)
    for x in (-1, 1):
        bx("corps", (x * 1.12, .7, .98), (.22, 4.5, .16), .04); bx("corps", (x * 1.17, -2.0, 1.45), (.06, .7, .5), .02); bx("corps", (x * .72, -3.13, 1.02), (.34, .06, .16), .02); bx("corps", (x * 1.24, -1.35, 1.95), (.16, .10, .34), .03)
        for i, y in enumerate((-2.15, -.55, .85, 2.15)): wheel(f"roue_{i}{'g' if x > 0 else 'd'}", x * .98, y, .52, .40)
    PIV["tourelle"] = ((0, -.35, 2.70), "corps"); cyl("tourelle", (0, -.35, 2.62), (0, -.35, 2.82), .52, .46, 16, .03); bx("tourelle", (0, -.40, 2.98), (.72, .84, .36), .07, top=(.72, .7))
    for x in (-.17, .17): cyl("tourelle", (x, -.75, 2.98), (x, -1.75, 3.0), .055, .045, 10); cyl("tourelle", (x, -1.62, 3.0), (x, -1.80, 3.0), .075, .075, 10, .01)
def rhino():
    for x in (-1, 1):
        P = []
        for a in np.linspace(pi / 2, 3 * pi / 2, 9): P.append((-2.05 + math.cos(a) * .62, .66 + math.sin(a) * .62))
        for a in np.linspace(-pi / 2, pi / 2, 9): P.append((2.0 + math.cos(a) * .56, .60 + math.sin(a) * .56))
        n = len(P); X0, X1 = x * .92, x * 1.62; add("corps", [(X0, y, z) for y, z in P] + [(X1, y, z) for y, z in P], [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], 0, .05)
        for i in range(30):   # patins de chenille
            Q = np.array(P + [P[0]]); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; t = (i + .5) / 30 * d[-1]; y, z = np.interp(t, d, Q[:, 0]), np.interp(t, d, Q[:, 1]); y2, z2 = np.interp((t + .02) % d[-1], d, Q[:, 0]), np.interp((t + .02) % d[-1], d, Q[:, 1]); bx("corps", (x * 1.27, y, z), (.78, .20, .12), .02, rx=math.atan2(z2 - z, y2 - y))
        for i, y in enumerate((-1.9, -1.0, -.1, .8, 1.75)): cyl("corps", (x * 1.58, y, .55), (x * 1.70, y, .55), .36, .33, 16, .03)
        bx("corps", (x * 1.32, .1, 1.36), (.94, 4.7, .16), .05); bx("corps", (x * 1.72, .0, 1.12), (.10, 3.9, .50), .04, ry=x * -.12); bx("corps", (x * 1.10, .55, 1.72), (.62, 2.5, .62), .10, top=(.6, .8))
    bx("corps", (0, .1, 1.05), (1.9, 4.6, .95), .10); bx("corps", (0, .35, 1.88), (1.9, 3.4, .80), .14, top=(.62, .66), sh=(0, .15)); bx("corps", (0, -1.9, 1.40), (1.7, 1.0, .55), .10, rx=.30); bx("corps", (0, .9, 2.38), (.62, .85, .34), .06, top=(.8, .8)); bx("corps", (0, 2.35, 1.35), (1.5, .16, .9), .04)
    for i in range(5): bx("corps", (0, 2.46, 1.05 + i * .16), (1.3, .10, .06), .015)
    lathe("corps", (0, -2.30, .92), (0, -2.52, .92), [(0, .30), (.4, .30), (1, .22), (1, .001)], 16)
    PIV["canon"] = ((0, -.9, 1.95), "corps"); bx("canon", (0, -1.15, 1.95), (.86, .9, .62), .10, top=(.75, .8)); lathe("canon", (0, -1.4, 1.95), (0, -4.1, 1.95), [(0, .27), (.22, .27), (.22, .20), (.50, .19), (.50, .23), (.60, .23), (.60, .18), (.86, .17), (.86, .25), (1, .25), (1, .13), (.94, .13), (.94, .001)], 18)
def glisseur():
    def sec(y, w, h, z, e=2.4): return [(math.copysign(abs(math.cos(a)) ** (2 / e), math.cos(a)) * w, y, z + math.copysign(abs(math.sin(a)) ** (2 / e), math.sin(a)) * h) for a in (i / 14 * 2 * pi for i in range(14))]
    loft("corps", [sec(-2.75, .10, .08, .72), sec(-2.5, .34, .26, .74), sec(-1.9, .60, .46, .82), sec(-1.1, .72, .58, .90), sec(-.2, .66, .56, .92), sec(.6, .46, .42, .92), sec(1.5, .30, .28, .95), sec(2.6, .17, .16, 1.0), sec(3.4, .06, .06, 1.05)], 1)
    for i in range(6): y = .1 + i * .48; w = .66 - i * .09; plate("corps", [(0, y - .30, 1.42 - i * .05), (w * .6, y, 1.34 - i * .06), (0, y + .52, 1.44 - i * .07), (-w * .6, y, 1.34 - i * .06)], .05)
    plate("corps", [(0, 2.4, 1.05), (0, 3.45, 1.55), (0, 3.6, 1.45), (0, 3.2, 1.0)], .05)
    for x in (-1, 1):
        bx("corps", (x * .55, -.6, .28), (.10, 1.9, .09), .03)
        for y in (-1.1, .0): cyl("corps", (x * .5, y, .30), (x * .42, y, .60), .035, n=8)
        for y, n in ((-1.35, "a"), (.95, "b")):
            c = (x * 1.62, y, 1.02); cyl("corps", (x * .4, y * .72, .95), (x * 1.1, y, 1.02), .10, .07, 10); torus("corps", c, (0, 0, 1), .62, .085, 26, 8, 1.5); bx("corps", (c[0], c[1], .98), (1.2, .07, .05), .01); p = f"rotor_{n}{'g' if x > 0 else 'd'}"; PIV[p] = (c, "corps"); cyl(p, (c[0], y, .96), (c[0], y, 1.12), .11, .07, 12)
            for i in range(4): bx(p, (c[0] + math.cos(i * pi / 2 + .5) * .31, y + math.sin(i * pi / 2 + .5) * .31, 1.05), (.46, .11, .025), 0, rx=.35, rz=i * pi / 2 + .5)
def drone():
    def sec(y, w, h, z=0): return [(math.cos(a) * w, y, z + math.sin(a) * h) for a in (i / 12 * 2 * pi for i in range(12))]
    loft("corps", [sec(-.52, .15, .15), sec(-.48, .20, .20), sec(-.2, .27, .25), sec(.15, .25, .22), sec(.45, .16, .14), sec(.72, .05, .05, .03)], 1); lathe("corps", (0, -.44, 0), (0, -.62, 0), [(0, .18), (.6, .18), (.75, .15), (.75, .12), (.9, .09), (1, .001)], 18)
    plate("corps", [(0, -.05, .20), (0, .35, .44), (0, .45, .40), (0, .42, .10)], .03)
    for x in (-1, 1): bx("corps", (x * .20, -.1, .10), (.12, .5, .10), .03, ry=x * .5); plate("corps", [(x * .05, .5, .03), (x * .32, .88, .05), (x * .06, .74, .04)], .02)
    U = Matrix.Rotation(-.42, 3, "Y")
    for x, s in ((1, "g"), (-1, "d")):
        w = lambda a, b, h=0.: tuple((lambda v: (v.x * x, v.y, v.z))(Vector((.22, 0, .06)) + U @ Vector((a, b, h)))); A, E, T = (0, -.08), (.72, -.24), (1.62, .02)
        i, o = f"aile_{s}", f"bout_{s}"; PIV[i] = (w(*A), "corps"); PIV[o] = (w(*E), i)
        plate(i, [w(*A), w(*E), w(.76, .30), w(.62, .46), w(.44, .32), w(.26, .50), w(.10, .34), w(0, .30)], .018); cyl(i, w(*A), w(*E), .045, .035, 10); lathe(i, w(-.06, -.08), w(.06, -.08), [(0, .06), (.5, .085), (1, .06)], 10); cyl(i, w(.70, -.22, .012), w(.62, .44, .012), .016, .008, 6)
        plate(o, [w(*E), w(1.18, -.24), w(*T), w(1.36, .12), w(1.26, .36), w(1.08, .24), w(.96, .46), w(.76, .30)], .016); cyl(o, w(*E), w(1.18, -.24), .034, .026, 8); cyl(o, w(1.18, -.24), w(*T), .026, .008, 8); cyl(o, w(*E), w(1.26, .35, .01), .015, .007, 6); cyl(o, w(*E), w(.96, .45, .01), .015, .007, 6); lathe(o, w(.67, -.24), w(.79, -.24), [(0, .04), (.5, .06), (1, .04)], 10)
def boss():
    Z = 3.9; o8 = lambda r, z, n=8, a0=pi / 8: [(math.cos(a0 + i / n * 2 * pi) * r, math.sin(a0 + i / n * 2 * pi) * r, z) for i in range(n)]
    loft("corps", [o8(.7, Z - .55), o8(1.15, Z - .25), o8(1.35, Z), o8(1.35, Z + .22), o8(1.05, Z + .34)], 0, .04); loft("corps", [o8(.92, Z + .30, 16), o8(.92, Z + .55, 16), o8(1.02, Z + .58, 16), o8(1.02, Z + .68, 16)], 0, 0)
    loft("corps", [o8(.80, Z + .62, 16), o8(.84, Z + 1.05, 16), o8(.80, Z + 1.62, 16)])
    for i in range(8): a = i / 8 * 2 * pi + pi / 8; cyl("corps", (math.cos(a) * .90, math.sin(a) * .90, Z + .6), (math.cos(a) * .90, math.sin(a) * .90, Z + 1.68), .045, n=8)
    loft("corps", [o8(1.02, Z + 1.60, 16), o8(1.05, Z + 1.70, 16), o8(1.42, Z + 1.68, 16), o8(.80, Z + 2.02, 16), o8(.42, Z + 2.28, 16), o8(.34, Z + 2.46, 16)]); loft("corps", [o8(.62, Z + 2.42, 16), o8(.22, Z + 2.62, 16), o8(.10, Z + 2.9, 16)]); lathe("corps", (0, 0, Z + 2.86), (0, 0, Z + 3.35), [(0, .06), (.25, .12), (.45, .05), (1, .01)], 10)
    for i in range(8): a = i / 8 * 2 * pi + pi / 8; r = lambda q, z: (math.cos(a) * q, math.sin(a) * q, z); cyl("corps", r(1.50, Z + 1.72), r(.36, Z + 2.34), .045, .035, 6); bx("corps", r(1.32, Z + .12), (.16, .5, .34), .03, rz=a)
    PIV["tourelle"] = ((0, -.95, Z - .42), "corps"); bx("tourelle", (0, -1.1, Z - .42), (.62, .72, .44), .08)
    for x in (-.17, .17): cyl("tourelle", (x, -1.4, Z - .42), (x, -2.5, Z - .42), .07, .06, 10); cyl("tourelle", (x, -2.35, Z - .42), (x, -2.6, Z - .42), .095, .095, 10, .02)
    for i, (sx, sy) in enumerate(((1, -1), (-1, -1), (1, 1), (-1, 1))):
        H, K, F = Vector((sx * .95, sy * .95, Z - .1)), Vector((sx * 1.95, sy * 1.95, Z + .10)), Vector((sx * 2.15, sy * 2.15, .10)); t, j = f"cuisse_{i}", f"tibia_{i}"; PIV[t] = (tuple(H), "corps"); PIV[j] = (tuple(K), t); e = Vector((sx, sy, 0)).normalized(); az = math.atan2(e.y, e.x)
        lathe(t, H - e * .12, H + e * .30, [(0, .20), (.3, .30), (.8, .30), (1, .20)], 14); lathe(t, H, K, [(0, .17), (.35, .20), (.4, .15), (.85, .13), (1, .12)], 12); bx(t, H.lerp(K, .5) + Vector((0, 0, .16)), (1.0, .34, .12), .04, rz=az, ry=-.13); s = Vector((-e.y, e.x, 0)); lathe(t, K - s * .22, K + s * .22, [(0, .20), (.15, .25), (.85, .25), (1, .20)], 14)
        lathe(j, K, F, [(0, .11), (.12, .17), (.45, .15), (.47, .10), (.90, .075), (.90, .13), (.96, .13), (1, .10)], 12); bx(j, K.lerp(F, .28) + e * .14, (.10, .30, 1.2), .03, rz=az, ry=-.05); cyl(j, K.lerp(F, .1) - e * .16, K.lerp(F, .55) - e * .10, .035, n=8)
        for q in (-.6, 0, .6): d = Vector((math.cos(az + q * 1.6), math.sin(az + q * 1.6), 0)); lathe(j, F + d * .02, F + d * .42 - Vector((0, 0, .06)), [(0, .09), (.6, .07), (1, .02)], 8)
def _box(z, s, h):
    """Caisse blindée posée à z : panneaux en retrait, montants, croix, loquets, voyant."""
    a = s / 2; bx("corps", (0, 0, z + h / 2), (s * .92, s * .92, h * .94), .02)
    for x in (-1, 1):
        for y in (-1, 1):
            bx("corps", (x * (a - .10), y * (a - .10), z + h / 2), (.20, .20, h * .98), .035); bx("corps", (x * (a - .13), y * (a - .13), z + h - .09), (.30, .30, .20), .05); bx("corps", (x * (a - .13), y * (a - .13), z + .09), (.30, .30, .18), .05)
        for q in (.07, h - .08): bx("corps", (x * (a - .06), 0, z + q), (.13, s * .8, .13), .025); bx("corps", (0, x * (a - .06), z + q), (s * .8, .13, .13), .025)
        bx("corps", (0, 0, z + h - .01), (.17, s * 1.12, .07), .015, rz=x * pi / 4)
        bx("corps", (x * a * .97, .0, z + h * .62), (.09, .44, .16), .02); bx("corps", (0, x * a * .97, z + h * .56), (.30, .09, .36), .03); bx("corps", (0, x * (a + .02), z + h * .42), (.24, .07, .06), .015)
def caisse(): _box(0, 1.84, 1.22)
def pile():
    _box(0, 1.80, 1.12); _box(1.12, 1.66, 1.06)
    for x in (-.42, .42):
        bx("corps", (x, 0, 2.21), (.15, 1.72, .04), .01)
        for y in (-1, 1): bx("corps", (x, y * .87, 1.65), (.15, .04, 1.10), .01); bx("corps", (x, y * .93, .72), (.15, .04, .82), .01); bx("corps", (x, y * .94, 1.16), (.21, .07, .17), .02)
def baril():
    lathe("corps", (0, 0, 0), (0, 0, 1), [(0, .43), (.03, .47), (.15, .47), (.18, .42), (.60, .42), (.615, .435), (.675, .435), (.69, .42), (.95, .42), (.98, .47), (1.10, .47), (1.13, .43), (1.15, .34), (1.22, .33), (1.25, .29), (1.25, .001)], 28)
    for i in range(6): a = i / 6 * 2 * pi; c, s = math.cos(a), math.sin(a); [bx("corps", (c * .465, s * .465, z), (.09, .17, .20), .02, rz=a) for z in (.10, 1.03)]; bx("corps", (c * .38, s * .38, 1.14), (.09, .09, .06), .02, rz=a)
    for a in (.52, .52 + 2 * pi / 3, .52 + 4 * pi / 3): bx("corps", (math.cos(a) * .425, math.sin(a) * .425, .38), (.07, .13, .42), .02, rz=a)
def lampadaire():
    bx("corps", (0, 0, .05), (.62, .62, .10), .03)
    for x in (-1, 1):
        for y in (-1, 1): cyl("corps", (x * .24, y * .24, .09), (x * .24, y * .24, .15), .045, n=6)
    lathe("corps", (0, 0, .08), (0, 0, 3.72), [(0, .23), (.02, .23), (.045, .17), (.17, .15), (.18, .18), (.205, .18), (.215, .105), (.50, .095), (.505, .13), (.54, .13), (.545, .088), (.93, .08), (.94, .13), (.965, .13), (1, .20)], 12)
    lathe("corps", (0, 0, 3.72), (0, 0, 4.30), [(0, .17), (.05, .19), (.95, .25), (1, .22)], 8)
    for i in range(8): a = i / 8 * 2 * pi; r = lambda q, z: (math.cos(a) * q, math.sin(a) * q, z); cyl("corps", r(.20, 3.70), r(.265, 4.32), .022, n=6)
    lathe("corps", (0, 0, 3.68), (0, 0, 4.78), [(0, .19), (.02, .235), (.05, .235), (.06, .18)], 16, False); lathe("corps", (0, 0, 4.28), (0, 0, 4.78), [(0, .29), (.06, .33), (.14, .33), (.42, .20), (.44, .22), (.56, .22), (.60, .10), (.80, .06), (1, .01)], 16)
# --- Relais, console, barque
def relais():
    bx("corps", (0, 0, .09), (1.7, 1.7, .18), .06)
    for x in (-1, 1):
        for y in (-1, 1):
            bx("corps", (x * .72, y * .72, .16), (.42, .42, .20), .06); cyl("corps", (x * .72, y * .72, .24), (x * .72, y * .72, .34), .09, n=6); cyl("corps", (x * .48, y * .48, .2), (x * .17, y * .17, 1.75), .065, .05, 8)
            for a, b in ((0, 1), (1, 0)):
                for z0, z1 in ((.3, .85), (.85, 1.35)): q = lambda z: .48 - (z - .2) / 1.55 * .31; cyl("corps", (x * q(z0), y * q(z0), z0), (x * q(z1) * (-1 if a else 1), y * q(z1) * (-1 if b else 1), z1), .025, n=6)
    bx("corps", (0, -.42, .80), (.42, .30, .72), .04); bx("corps", (0, -.585, .92), (.28, .04, .26), .01)
    lathe("corps", (0, 0, 1.6), (0, 0, 4.4), [(0, .26), (.04, .28), (.07, .17), (.32, .15), (.62, .13), (.88, .12), (.90, .2), (.94, .22), (.97, .12), (1, .03)], 12)
    for z, R in ((2.15, .74), (2.85, .68), (3.55, .60)):
        torus("corps", (0, 0, z), (0, 0, 1), R, .055, 28, 8, 1.3); lathe("corps", (0, 0, z - .1), (0, 0, z + .1), [(0, .17), (.2, .23), (.8, .23), (1, .17)], 12)
        for i in range(4):
            a = i / 4 * 2 * pi + pi / 4; c, s = math.cos(a), math.sin(a); cyl("corps", (c * .1, s * .1, z), (c * R, s * R, z), .035, n=6)
            lathe("corps", (c * R, s * R, z + .20), (c * R, s * R, z - .30), [(0, .03), (.12, .06), (.2, .13), (.30, .07), (.38, .14), (.5, .08), (.58, .14), (.70, .08), (.78, .13), (.92, .05), (1, .02)], 10)
def console():
    o8 = lambda r, z, n=8: [(math.cos(pi / 8 + i / n * 2 * pi) * r, math.sin(pi / 8 + i / n * 2 * pi) * r, z) for i in range(n)]
    loft("corps", [o8(.98, 0), o8(.98, .14), o8(.90, .18), o8(.66, .78), o8(.60, .84), o8(.60, .92)], 0, .02)
    for i in range(8): a = i / 8 * 2 * pi; r = lambda q, z: (math.cos(a) * q, math.sin(a) * q, z); bx("corps", r(.80, .48), (.07, .40, .34), .02, rz=a, ry=-.36); b = a + pi / 8; bx("corps", (math.cos(b) * .86, math.sin(b) * .86, .45), (.10, .10, .72), .02, rz=b, ry=-.40)
    lathe("corps", (0, 0, .88), (0, 0, 2.72), [(0, .50), (.03, .56), (.09, .56), (.10, .46), (.86, .46), (.87, .56), (.92, .60), (.96, .56), (1, .42)], 24); lathe("corps", (0, 0, 2.70), (0, 0, 2.92), [(0, .36), (.5, .36), (.7, .28), (1, .26), (1, .001)], 16)
    for i in range(6): a = i / 6 * 2 * pi; c, s = math.cos(a), math.sin(a); bx("corps", (c * .56, s * .56, 2.54), (.12, .18, .24), .03, rz=a); bx("corps", (c * .54, s * .54, .98), (.10, .16, .16), .03, rz=a); cyl("corps", (c * .50, s * .50, 1.0), (c * .50, s * .50, 2.5), .022, n=6)
def barque():
    def sec(y, w, z0, z1): return [(w * .35, y, z0), (w * .80, y, z0 + (z1 - z0) * .30), (w, y, z1), (w - .10, y, z1 + .02), (w - .14, y, z1 - .22), (-(w - .14), y, z1 - .22), (-(w - .10), y, z1 + .02), (-w, y, z1), (-w * .80, y, z0 + (z1 - z0) * .30), (-w * .35, y, z0)]
    loft("corps", [sec(-3.05, .20, .55, 1.16), sec(-2.7, .52, .22, 1.02), sec(-2.0, .88, .06, .88), sec(-1.0, 1.06, 0, .80), sec(.4, 1.10, 0, .78), sec(1.8, 1.06, .04, .80), sec(2.7, .96, .12, .84)])
    for x in (-1, 1):
        P = [(-3.0, .24, 1.17), (-2.7, .54, 1.04), (-2.0, .90, .90), (-1.0, 1.08, .82), (.4, 1.12, .80), (1.8, 1.08, .82), (2.7, .98, .86)]
        for a, b in zip(P, P[1:]): cyl("corps", (x * a[1], a[0], a[2]), (x * b[1], b[0], b[2]), .05, n=8)
        for y in (-1.3, .2, 1.6): cyl("corps", (x * 1.17, y, .30), (x * 1.17, y, .72), .10, n=10)
    bx("corps", (0, -.55, .92), (1.35, 1.9, .62), .14, top=(.80, .86)); bx("corps", (0, -1.1, .94), (1.42, .07, .66), .02, top=(.80, 1)); bx("corps", (0, -.05, .94), (1.42, .07, .66), .02, top=(.80, 1))
    bx("corps", (0, 1.55, 1.10), (1.25, 1.15, .95), .07, top=(.88, .82)); bx("corps", (0, 1.55, 1.62), (1.36, 1.25, .08), .03); bx("corps", (0, .95, 1.22), (.86, .08, .36), .02); bx("corps", (0, 2.45, .95), (.5, .42, .5), .06)
    cyl("corps", (.42, 1.95, 1.6), (.42, 1.95, 2.75), .045, .035, 8); cyl("corps", (.42, 1.95, 2.72), (.42, 1.55, 2.78), .03, n=6); lathe("corps", (.42, 1.55, 2.78), (.42, 1.55, 2.40), [(0, .03), (.15, .13), (.2, .10), (.85, .12), (.9, .14), (1, .05)], 8)
    lathe("corps", (0, -2.45, .84), (0, -2.45, 1.16), [(0, .10), (.6, .08), (.7, .15), (1, .13)], 10); torus("corps", (0, -2.0, .86), (0, 0, 1), .22, .05, 16, 6)
# --- Armes : origine à la poignée, canon vers -Y, mètres du personnage (voir scripts/guns.gd)
def B(a, b, w, h, z, bev=.008, **k): bx("corps", (k.pop("x", 0), -(a + b) / 2, z), (w * 2, b - a, h * 2), bev, **k)
def C(a, b, z, r, r2=None, n=14, x=0, e=0.): cyl("corps", (x, -a, z), (x, -b, z), r, r2, n, e)
def Lz(a, b, z, pr, n=16, x=0): lathe("corps", (x, -a, z), (x, -b, z), pr, n)
def T(f, z, R, r, x=0, n=18): torus("corps", (x, -f, z), (0, 1, 0), R, r, n, 6)
def grip(l=.13, f=0.): bx("corps", (0, -f + .022, -l / 2 + .015), (.042, .058, l), .010, rx=-.28); torus("corps", (0, -f - .055, -.012), (1, 0, 0), .036, .007, 14, 6)
def stock(a, h=.07, z=.01): bx("corps", (0, (a + .02) / 2 + .02, z + .02), (.044, a - .02, h), .012, rx=.10); bx("corps", (0, a + .012, z), (.054, .030, h * 2.1), .010)
def a_fanal():      # carabine à arc : bobine d'ambre sous cage de laiton
    grip(); stock(.33); B(-.06, .24, .040, .058, .05, .014); B(-.02, .16, .020, .018, .125, .006); T(.02, .150, .018, .006); C(.24, .60, .055, .032, n=12)
    for i in range(6): T(.27 + i * .058, .055, .056, .013)
    for a in (.8, 2.35, 3.9, 5.5): cyl("corps", (math.cos(a) * .072, -.24, .055 + math.sin(a) * .072), (math.cos(a) * .072, -.60, .055 + math.sin(a) * .072), .008, n=6)
    Lz(.58, .74, .055, [(0, .078), (.18, .078), (.25, .036), (.75, .030), (.80, .044), (1, .044), (1, .02), (.9, .001)]); bx("corps", (0, -.13, -.08), (.036, .066, .19), .010, rx=.16)
def a_mascaret():   # tromblon : deux canons évasés
    grip(.14); stock(.33, .10); B(-.07, .22, .066, .070, .05, .018); B(.20, .40, .060, .030, -.015, .014)
    for x in (-.043, .043): Lz(.20, .74, .070, [(0, .044), (.10, .050), (.14, .040), (.60, .042), (.72, .050), (.92, .098), (1, .108), (1, .088), (.86, .035), (.86, .001)], 16, x)
    for f in (.30, .44): B(f, f + .035, .100, .054, .070, .008)
    for x in (-1, 1): bx("corps", (x * .045, .055, .135), (.022, .05, .05), .006, rx=-.4)
def a_vingtdeux():  # riveteuse : corps de chantier, gros tambour, bouteille d'air
    grip(.14); B(-.12, .22, .056, .072, .06, .022); B(-.10, .14, .030, .012, .142, .008); C(.22, .34, .06, .046, .038, 12); Lz(.33, .47, .06, [(0, .026), (.4, .026), (.45, .044), (.9, .044), (1, .030), (1, .012), (.9, .001)], 12)
    cyl("corps", (-.058, -.16, -.085), (.058, -.16, -.085), .115, n=22, e=.012); cyl("corps", (-.072, -.16, -.085), (.072, -.16, -.085), .045, n=14, e=.006)
    for i in range(8): a = i / 8 * 2 * pi; cyl("corps", (-.066, -.16 + math.cos(a) * .080, -.085 + math.sin(a) * .080), (.066, -.16 + math.cos(a) * .080, -.085 + math.sin(a) * .080), .013, n=8)
    Lz(-.36, -.10, .055, [(0, .02), (.06, .05), (.14, .060), (.86, .060), (.95, .045), (1, .025)]); T(-.17, .055, .062, .008); T(-.29, .055, .062, .008)
def a_cormoran():   # harpon long : fer à barbes, lunette, bobine de câble
    grip(); stock(.36); B(-.08, .36, .036, .046, .05, .012); C(.34, .98, .060, .024, .019, 12); C(.36, .94, .020, .010, n=8)
    for f in (.46, .66, .86): B(f, f + .030, .030, .040, .045, .006)
    Lz(.98, 1.30, .060, [(0, .012), (.5, .012), (.52, .034), (1, .001)], 6)
    for a in (0, 2.1, 4.2): c, s = math.cos(a + 1.57), math.sin(a + 1.57); cyl("corps", (c * .012, -1.17, .06 + s * .012), (c * .070, -1.06, .06 + s * .070), .011, .003, 6)
    Lz(-.02, .30, .150, [(0, .034), (.12, .034), (.18, .024), (.68, .024), (.76, .040), (1, .042), (1, .030), (.95, .001)]); B(.05, .08, .012, .026, .110, .004); B(.20, .23, .012, .026, .110, .004)
    cyl("corps", (-.052, -.26, -.045), (.052, -.26, -.045), .068, n=18, e=.006); cyl("corps", (-.038, -.26, -.045), (.038, -.26, -.045), .078, n=18)
def a_aiguille():   # pistolet à aiguilles : céramique claire, long silencieux, fiole
    grip(.15); B(-.09, .22, .032, .044, .062, .014); B(-.09, -.04, .030, .030, .100, .008); Lz(.21, .58, .068, [(0, .028), (.04, .042), (.95, .042), (1, .034), (1, .014), (.95, .001)]); T(.30, .068, .043, .005); T(.50, .068, .043, .005)
    Lz(.00, .16, .122, [(0, .012), (.08, .024), (.92, .024), (1, .012)], 12); bx("corps", (0, .028, -.135), (.052, .072, .030), .008, rx=-.28)
def a_veilleuse():  # fusil du Ténor : boîtier anguleux, lanterne rouge sous le canon
    grip(); B(-.34, .05, .036, .060, .035, .012, top=(.8, 1)); B(.0, .36, .042, .048, .055, .012, top=(.7, 1)); C(.36, .66, .066, .019, n=10); B(.60, .70, .032, .032, .066, .008); B(-.06, .28, .013, .014, .128, .004); B(-.06, -.02, .013, .030, .115, .004); B(.24, .28, .013, .030, .115, .004)
    Lz(.30, .50, -.012, [(0, .028), (.15, .040), (.8, .040), (.85, .052), (1, .052), (1, .040), (.96, .001)], 12); bx("corps", (0, .16, -.095), (.040, .085, .17), .010, rx=-.12)
def a_crecelle():   # canons rotatifs : six tubes, tambour à bande jaune, poignée haute
    grip(.13); B(-.26, .20, .082, .092, .03, .024); Lz(.18, .28, .04, [(0, .085), (.5, .100), (1, .088)])
    for i in range(6): a = i / 6 * 2 * pi; C(.26, .84, .04 + math.sin(a) * .056, .020, n=8, x=math.cos(a) * .056)
    for f in (.42, .62, .80): Lz(f, f + .045, .04, [(0, .076), (.15, .088), (.85, .088), (1, .076)])
    cyl("corps", (.09, .02, -.05), (.24, .02, -.05), .125, n=20, e=.014); cyl("corps", (.24, .02, -.05), (.255, .02, -.05), .06, n=12)
    for f in (-.14, .10): cyl("corps", (0, -f, .10), (0, -f, .215), .014, n=8)
    cyl("corps", (0, .17, .215), (0, -.13, .215), .022, n=10)
def a_chalumeau():  # lance-flammes : deux bouteilles, longue lance, pavillon
    grip(); B(-.14, .20, .040, .050, .05, .014)
    for x in (-.060, .060): Lz(-.14, .24, -.055, [(0, .02), (.05, .045), (.14, .057), (.84, .057), (.94, .042), (1, .016)], 14, x)
    for f in (-.04, .13): B(f, f + .03, .124, .062, -.055, .008)
    C(.20, .62, .070, .021, n=10); C(.20, .56, .025, .012, n=8); Lz(.58, .80, .070, [(0, .028), (.25, .036), (.35, .050), (.9, .082), (1, .086), (1, .068), (.5, .030), (.5, .001)]); C(.56, .76, -.005, .010, n=6); T(.36, .070, .034, .009); T(.44, .070, .034, .009)
def a_foudre():     # fourche-foudre : diapason de cuivre, isolateurs
    grip(); stock(.32, .08); B(-.08, .20, .046, .060, .05, .016)
    Lz(.18, .40, .055, [(0, .05), (.08, .072), (.16, .046), (.28, .072), (.36, .046), (.48, .072), (.56, .046), (.68, .066), (.8, .04), (1, .05)])
    for x in (-1, 1): bx("corps", (x * .070, -.42, .055), (.13, .045, .040), .010, rz=x * .5); bx("corps", (x * .115, -.62, .055), (.034, .40, .052), .010); Lz(.80, .88, .055, [(0, .020), (.3, .036), (.7, .036), (1, .012)], 10, x * .115); [T(f, .055, .034, .009, x * .115, 12) for f in (.52, .62, .72)]
def a_verrier():    # lance-verre : tube d'épaule, obus de verre
    grip(.14); bx("corps", (0, -.20, -.03), (.040, .050, .13), .010, rx=.1); Lz(-.46, .58, .120, [(0, .118), (.05, .112), (.12, .080), (.55, .080), (.56, .092), (.62, .092), (.63, .080), (.92, .080), (.94, .100), (1, .100), (1, .078), (.95, .070)])
    Lz(.50, .82, .120, [(0, .070), (.35, .074), (.6, .066), (.85, .036), (1, .004)]); B(-.05, .26, .030, .030, .030, .008); bx("corps", (-.105, -.10, .165), (.05, .13, .07), .010); Lz(.10, .20, .165, [(0, .02), (.2, .03), (1, .034), (1, .001)], 10, -.105)
def a_meridien():   # rayon : rail doré à anneaux, grande lentille
    grip(); stock(.34); B(-.08, .28, .040, .050, .05, .016); Lz(.00, .20, .130, [(0, .02), (.1, .032), (.9, .032), (1, .02)], 12)
    for z in (.095, .015): B(.26, .97, .016, .012, z, .004)
    C(.28, .86, .055, .012, n=8)
    for f, r in ((.36, .072), (.50, .066), (.64, .060), (.78, .054)): T(f, .055, r, .011)
    T(.98, .055, .105, .020, n=24); Lz(.955, 1.005, .055, [(0, .001), (0, .05), (.5, .088), (1, .05), (1, .001)], 20)
def a_petard():     # charge creuse : disque à ventouses
    Lz(.10, .26, .02, [(0, .10), (.1, .16), (.35, .175), (.7, .175), (.85, .15), (.85, .11), (1, .10), (1, .001)], 24); grip(.10); B(.02, .12, .05, .05, .02, .01)
    for i in range(4): a = i / 4 * 2 * pi + pi / 4; bx("corps", (math.cos(a) * .17, -.18, .02 + math.sin(a) * .17), (.075, .14, .065), .014, ry=-a)
    T(.245, .02, .13, .012, n=24)
globals()[name](); OB = []
for p, L in PARTS.items():
    bm = bmesh.new(); [bm.from_mesh(m) for m in L]; bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); me = bpy.data.meshes.new(p); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(p, me); S.collection.objects.link(o); OB.append(o); me.shade_smooth() if hasattr(me, "shade_smooth") else None; me.set_sharp_from_angle(angle=math.radians(38))
bpy.ops.object.select_all(action="SELECT"); bpy.context.view_layer.objects.active = OB[0]; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.002, area_weight=.3); bpy.ops.object.mode_set(mode="OBJECT")
Vs, Ts, Us, n0 = [], [], [], 0
for o in OB:
    me = o.data; me.calc_loop_triangles(); Vs.append(np.array([v.co[:] for v in me.vertices])); Ts.append(np.array([t.vertices[:] for t in me.loop_triangles]) + n0); n0 += len(me.vertices); U = np.array([d.uv[:] for d in me.uv_layers.active.data]); Us.append(U[np.array([t.loops[:] for t in me.loop_triangles])])
V, T, U = map(np.concatenate, (Vs, Ts, Us)); EL = math.radians(24 if name == "boss" else 40); P = []; cams = {}
S.render.engine = "BLENDER_WORKBENCH"; s = S.display.shading; s.light = "STUDIO"; s.show_cavity = True; s.cavity_type = "BOTH"; s.show_object_outline = True; S.view_settings.view_transform = "Standard"; s.background_type = "VIEWPORT"; s.background_color = (1, 1, 1); S.render.resolution_x = 768; S.render.resolution_y = 1024
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); S.collection.objects.link(cam); S.camera = cam; cam.data.type = "ORTHO"; cam.data.clip_end = 100
for v, y in {"f": 0., "b": pi, "l": pi / 2, "r": -pi / 2}.items(): f = np.array([math.sin(y) * math.cos(EL), -math.cos(y) * math.cos(EL), math.sin(EL)]); rt = np.array([math.cos(y), math.sin(y), 0]); P.append((v, f, rt, np.cross(f, rt)))
for v, f, rt, up in P:
    # Chaque vue remplit son cadre : plus de détail peint.
    span = max((V @ up).max() - (V @ up).min(), ((V @ rt).max() - (V @ rt).min()) * 1024 / 768) * 1.08; c = rt * ((V @ rt).max() + (V @ rt).min()) / 2 + up * ((V @ up).max() + (V @ up).min()) / 2 + f * 25
    cam.matrix_world = Matrix(((rt[0], up[0], f[0], c[0]), (rt[1], up[1], f[1], c[1]), (rt[2], up[2], f[2], c[2]), (0, 0, 0, 1))); cam.data.ortho_scale = span; S.render.filepath = f"{out}/{name}_{v}.png"; bpy.ops.render.render(write_still=True); cams[v] = np.array([*rt, *up, *f, *c, span])
np.savez(f"{out}/{name}.npz", V=V, T=T, U=U, **{"cam_" + a: b for a, b in cams.items()}); bpy.data.objects.remove(cam)
for o in OB: p = Vector(PIV[o.name][0]); o.data.transform(Matrix.Translation(-p)); o.location = p
bpy.context.view_layer.update()
for o in OB:
    q = PIV[o.name][1]
    if q: par = bpy.data.objects[q]; o.parent = par; o.location = Vector(PIV[o.name][0]) - Vector(PIV[q][0])
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_yup=True, export_animations=False); print(name, len(T), "triangles", len(OB), "pièces")
