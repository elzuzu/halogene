"""Dessine les douze grandes cartes (32 x 32 cases de 8 m = 256 m de côté) et écrit scripts/maps.gd.
Chaque carte reste du texte : on peut ensuite retoucher maps.gd à la main (ne plus relancer cet outil dans ce cas)."""
import random, pathlib
N = 32
OUT = pathlib.Path(__file__).resolve().parent.parent / "scripts" / "maps.gd"
D4 = [(0, -1), (1, 0), (0, 1), (-1, 0)]

# canaux : ("h"|"v", position 0..1, largeur, nombre de ponts) ; bassins : (x, z, largeur, hauteur) en cases
# objets : lettre -> (nombre, distance mini au départ, distance mini entre eux)
SPEC = {
 "allumage": dict(seed=11, s=(1, 1), x=(30, 30), canals=[("h", .5, 1, 5)], items={"R": (3, 9, 12), "C": (1, 2, 0)}, g=11, yards=.25),
 "passagere": dict(seed=23, s=(1, 1), x=(30, 30), canals=[("h", .36, 2, 4), ("v", .62, 1, 4)], basins=[(5, 19, 7, 4)], items={"P": (1, 24, 0), "R": (3, 8, 11), "H": (1, 23, 0), "C": (1, 2, 0), "N": (2, 3, 14)}, g=11, yards=.4),
 "voix": dict(seed=71, s=(1, 1), x=(30, 30), canals=[("h", .55, 1, 5)], items={"R": (4, 6, 11), "I": (3, 9, 9), "N": (1, 5, 0), "V": (2, 14, 10), "C": (1, 2, 0)}, g=9, yards=.2, plaza=.3),
 "livre": dict(seed=37, s=(1, 1), x=(30, 30), canals=[], items={"T": (3, 13, 13), "R": (3, 9, 12), "D": (3, 10, 9), "H": (2, 14, 8), "C": (2, 2, 9)}, g=10, yards=.05, plaza=.3),
 "coffre": dict(seed=83, s=(1, 1), x=(30, 30), canals=[("v", .33, 2, 3), ("h", .6, 2, 4)], basins=[(20, 6, 6, 5)], items={"V": (2, 17, 13), "R": (3, 9, 11), "N": (3, 3, 13), "D": (1, 14, 0), "H": (2, 14, 10), "U": (1, 10, 0)}, g=10, yards=.4),
 "courant": dict(seed=41, s=(16, 16), x=None, canals=[("h", .3, 1, 5), ("h", .72, 1, 5)], items={"R": (4, 9, 13), "C": (1, 4, 0), "U": (1, 3, 0)}, center="R", g=9, yards=.35),
 "convoi": dict(seed=131, s=(1, 1), x=(30, 30), canals=[("v", .5, 1, 5)], items={"W": (3, 14, 12), "R": (3, 9, 12), "C": (3, 2, 8)}, g=9, yards=.15, cut=.12),
 "deserteurs": dict(seed=97, s=(1, 1), x=(30, 30), canals=[("h", .45, 1, 5)], items={"R": (4, 6, 11), "I": (2, 8, 10), "H": (1, 18, 0), "D": (1, 14, 0), "V": (2, 14, 10), "C": (1, 2, 0)}, g=12, yards=.15, plaza=.3),
 "verre": dict(seed=101, s=(1, 1), x=(30, 30), canals=[("v", .36, 2, 4), ("h", .55, 2, 4)], basins=[(22, 5, 5, 5)], items={"K": (4, 11, 11), "R": (3, 9, 12), "N": (2, 3, 14), "F": (1, 3, 0), "H": (2, 14, 10), "D": (1, 14, 0)}, g=11, yards=.45),
 "tours": dict(seed=149, s=(1, 1), x=(30, 30), canals=[("v", .55, 1, 5)], basins=[(12, 13, 4, 4)], items={"A": (3, 13, 13), "R": (3, 9, 12), "Y": (1, 17, 0), "F": (1, 2, 0), "C": (1, 3, 0)}, g=10, yards=.05, plaza=.2),
 "maree": dict(seed=113, s=(16, 16), x=None, canals=[("h", .36, 1, 5), ("h", .68, 1, 5)], items={"R": (4, 9, 13), "H": (4, 9, 11), "U": (1, 3, 0), "C": (1, 3, 0)}, g=10, yards=.3, plaza=.2),
 "zenith": dict(seed=59, s=(1, 1), x=None, canals=[("v", .28, 1, 5), ("v", .76, 1, 5)], light=True, items={"R": (5, 8, 11), "F": (1, 2, 0), "C": (1, 3, 0), "H": (2, 14, 10)}, g=11, yards=.1, plaza=.3),
}

def lines(rng):
    """Avenues : quai de chaque côté, et une rue toutes les trois à cinq cases."""
    a = [1]
    while a[-1] < N - 2:
        a.append(a[-1] + rng.choice([3, 4, 4, 5]))
    a = [v for v in a if v < N - 4]
    return a + [N - 2]

def flood(g, start, ok):
    seen, st = {start}, [start]
    while st:
        x, z = st.pop()
        for dx, dz in D4:
            q = (x + dx, z + dz)
            if q not in seen and 0 <= q[0] < N and 0 <= q[1] < N and ok(g[q[1]][q[0]]):
                seen.add(q); st.append(q)
    return seen

WALK = lambda c: c not in "~#AL"

def draw(name, sp, seed):
    rng = random.Random(seed)
    g = [["~"] * N for _ in range(N)]
    for z in range(1, N - 1):
        for x in range(1, N - 1): g[z][x] = "#"
    xs, zs = lines(rng), lines(rng)
    for z in range(1, N - 1):
        for x in range(1, N - 1):
            if x in xs or z in zs: g[z][x] = "."
    # Pâtés : bloc plein, cour intérieure avec porche, place, entrepôts.
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            x0, x1, z0, z1 = xs[i] + 1, xs[i + 1], zs[j] + 1, zs[j + 1]
            w, h = x1 - x0, z1 - z0
            r = rng.random()
            if r < sp.get("yards", .2):
                for z in range(z0, z1):
                    for x in range(x0, x1):
                        if rng.random() < .75: g[z][x] = "c" if (x + z) % 2 else "."
            elif r < sp.get("yards", .2) + sp.get("plaza", .14):
                for z in range(z0, z1):
                    for x in range(x0, x1): g[z][x] = "o"
                for x, z in ((x0, z0), (x1 - 1, z1 - 1)):
                    if rng.random() < .6: g[z][x] = "#"
            elif w >= 3 and h >= 3:
                for z in range(z0 + 1, z1 - 1):
                    for x in range(x0 + 1, x1 - 1): g[z][x] = "o"
                for _ in range(2):
                    if rng.random() < .5: g[rng.randrange(z0 + 1, z1 - 1)][rng.choice([x0, x1 - 1])] = "."
                    else: g[rng.choice([z0, z1 - 1])][rng.randrange(x0 + 1, x1 - 1)] = "."
            elif w >= 3 and rng.random() < .5:
                for z in range(z0, z1): g[z][x0 + 1] = "."
    # Eau : canaux entre deux avenues, bassins creusés ; les rues qui les croisent deviennent des ponts.
    def wet(cells, nb):
        cr = {}
        for x, z in cells:
            if x in xs and z in zs: g[z][x] = "o"
            elif x in xs: cr.setdefault(("v", x), []).append((x, z)); g[z][x] = "~"
            elif z in zs: cr.setdefault(("h", z), []).append((x, z)); g[z][x] = "~"
            else: g[z][x] = "~"
        ks = list(cr)
        rng.shuffle(ks)
        for k in ks[:nb]:
            for x, z in cr[k]: g[z][x] = "="
    for k, at, wd, nb in sp["canals"]:
        ln = zs if k == "h" else xs
        gaps = [(a, b) for a, b in zip(ln, ln[1:]) if b - a - 1 >= wd]
        a, b = min(gaps, key=lambda q: abs(q[0] - at * N))
        cells = [(t, a + 1 + i) if k == "h" else (a + 1 + i, t) for t in range(N) for i in range(wd)]
        # Des deux côtés du canal, un canal perpendiculaire déjà creusé reste de l'eau.
        cells = [c for c in cells if g[c[1]][c[0]] != "~" or 0 < c[0] < N - 1 and 0 < c[1] < N - 1]
        wet(cells, nb)
    for bx, bz, bw, bh in sp.get("basins", []):
        wet([(x, z) for x in range(bx, bx + bw) for z in range(bz, bz + bh) if g[z][x] not in "~="], 3)
    if sp.get("light"):
        c = N // 2
        for z in range(c - 3, c + 4):
            for x in range(c - 3, c + 4): g[z][x] = "o"
        g[c][c] = "L"
    sx, sz = sp["s"]
    if sp["x"] is None and not sp.get("light"):
        for z in range(sz - 1, sz + 2):
            for x in range(sx - 1, sx + 2): g[z][x] = "o"
    if g[sz][sx] not in ".o": return None
    # Ponts : chaque bout doit mener à une rue.
    for z in range(1, N - 1):
        for x in range(1, N - 1):
            if g[z][x] == "=":
                if not any(WALK(g[z + dz][x + dx]) and WALK(g[z - dz][x - dx]) for dx, dz in D4[:2]): return None
                ns = g[z - 1][x] != "~" and g[z + 1][x] != "~"
                if ns and (g[z - 1][x] in "#" or g[z + 1][x] in "#"): return None
    land = flood(g, (sx, sz), WALK)
    for z in range(N):
        for x in range(N):
            if WALK(g[z][x]) and (x, z) not in land: g[z][x] = "#" if g[z][x] != "=" else "~"
    if len(land) < 380: return None
    # Quelques rues murées cassent le damier, sans jamais isoler un quartier.
    for _ in range(int(60 * sp.get("cut", .3))):
        x, z = rng.randrange(2, N - 2), rng.randrange(2, N - 2)
        if g[z][x] != "." or (x in xs) == (z in zs): continue
        if any(g[z + dz][x + dx] in "=~" for dx, dz in D4) or abs(x - sx) + abs(z - sz) < 5: continue
        g[z][x] = "#"
        if len(flood(g, (sx, sz), WALK)) != len(land) - 1: g[z][x] = "."
        else: land.discard((x, z))
    # Objets
    used = [(sx, sz)]
    g[sz][sx] = "S"
    dist = lambda a, b: ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** .5
    if sp["x"]:
        ex = sp["x"]
        if g[ex[1]][ex[0]] != ".": return None
        g[ex[1]][ex[0]] = "X"; used.append(ex)
    if sp.get("center"): g[sz][sx + 1] = sp["center"]; used.append((sx + 1, sz))
    marks = []
    if sp.get("light"):
        g[N // 2 + 2][N // 2 + 2] = "B"; used.append((N // 2 + 2, N // 2 + 2)); marks.append((N // 2, N // 2))
    for c, (n, far, gap) in sp["items"].items():
        mine = []
        for _ in range(n):
            pool = []
            for z in range(1, N - 1):
                for x in range(1, N - 1):
                    p = (x, z)
                    near = [g[z + dz][x + dx] for dx, dz in D4]
                    if c == "A":
                        if g[z][x] != "#" or sum(q == "." for q in near) < 1: continue
                    elif g[z][x] not in ".o" or "=" in near: continue
                    elif c in "RTVK" and sum(WALK(q) for q in near) < 2: continue
                    elif c in "WCUFY" and (g[z][x] != "." or sum(q in ".o" for q in near) < 2): continue
                    if c == "N" and not (x in (1, N - 2)) ^ (z in (1, N - 2)): continue
                    if dist(p, (sx, sz)) < far or any(dist(p, q) < gap for q in mine) or any(dist(p, q) < 1.5 for q in used): continue
                    if c in "CUF" and not mine and dist(p, (sx, sz)) > far + 3: continue
                    pool.append(p)
            if not pool: return None
            p = rng.choice(pool)
            mine.append(p); used.append(p); g[p[1]][p[0]] = c
            if c in "RTVKPA": marks.append(p)
    # Postes de garde : les deux tiers près des objectifs, le reste au hasard.
    gs = []
    for i in range(sp["g"]):
        pool = [(x, z) for z in range(1, N - 1) for x in range(1, N - 1) if g[z][x] in ".o" and dist((x, z), (sx, sz)) >= 5 and all(dist((x, z), q) >= 3.2 for q in gs)]
        if i < sp["g"] * 2 // 3:
            m = marks[i % len(marks)]
            pool = [p for p in pool if 1 < dist(p, m) < 4.3] or pool
        if not pool: return None
        p = rng.choice(pool); gs.append(p); g[p[1]][p[0]] = "G"
    return ["".join(r) for r in g]

out = ["class_name Maps", "## Cartes des missions : 32 x 32 cases de 8 m (256 m de côté). Légende dans LISEZMOI.md. Premier jet par tools/gen_maps.py.", "", "const ALL := {"]
for name, sp in SPEC.items():
    for k in range(4000):
        m = draw(name, sp, sp["seed"] * 1000 + k)
        if m: break
    else: raise SystemExit("aucune carte valide pour " + name)
    print(f"{name}: essai {k}, rues {sum(c not in '~#AL' for r in m for c in r)}, immeubles {sum(c in '#A' for r in m for c in r)}")
    print("\n".join(m))
    out.append('\t"%s": [' % name)
    out += ['\t\t"%s",' % r for r in m]
    out.append("\t],")
OUT.write_text("\n".join(out + ["}", ""]), encoding="utf-8")
