class_name Bati
## Architecture des quartiers : silhouettes d'immeubles, ouvrages propres à chaque carte, cours et ce qui pend au-dessus des rues.
## Rien ici ne change la grille : chaque ouvrage tient dans sa case de 8 m.

const M := 8.0
const BRIGHT := [0.8, 1.5, 1.35, 0.55, 1.4, 1.0, 1.1, 2.2, 1.5, 1.35, 0.85, 0.95, 0.62, 1.7, 0.85, 0.72, 0.6, 0.68]
const PLATS := ["tour", "hangar", "caserne", "ivoire"]        # toit plat à parapet
const NUS := ["halle", "clocher", "garage", "grue", "gazometre", "rotonde", "mirador", "pylone", "turbine", "four", "vanne", "couronne"]
## matière : image, relief, échelle, teinte, métal, brillance
const MAT := {
	"ardoise": ["arch/roof4", "arch/roof4_n", 4.0, Color(1.5, 1.5, 1.6), 0.0, 0.1],
	"bois": ["arch/zsol1", "arch/zsol1_n", 5.0, Color(0.95, 0.9, 0.85), 0.0, 0.0],
	"pierre": ["arch/zsol2", "arch/zsol2_n", 7.0, Color(0.95, 0.93, 0.9), 0.0, 0.0],
	"cuivre": ["arch/roof6", "arch/roof6_n", 6.0, Color(0.5, 0.52, 0.52), 0.3, 0.25],
	"plaque": ["arch/zplaq", "arch/zplaq_n", 4.0, Color(0.9, 0.9, 0.9), 0.4, 0.15],
	"ocre": ["arch/zplaq", "arch/zplaq_n", 4.0, Color(1.7, 1.05, 0.3), 0.2, 0.1],
	"noir": ["arch/zplaq", "arch/zplaq_n", 4.0, Color(0.22, 0.24, 0.3), 0.6, 0.35],
	"atelier": ["arch/roof7", "arch/roof7_n", 6.0, Color(1.0, 1.0, 1.0), 0.3, 0.1],
	"beton": ["arch/roof1", "arch/roof1_n", 8.0, Color(0.95, 0.95, 0.92), 0.0, 0.0],
	"brique": ["arch/zbriq", "arch/zbriq_n", 3.5, Color(1.25, 1.0, 0.9), 0.0, 0.0],
	"laiton": ["tex_metal", "arch/metal_n", 3.0, Color(2.6, 1.7, 0.65), 0.75, 0.4],
	"fer": ["tex_metal", "arch/metal_n", 3.0, Color(0.6, 0.68, 0.75), 0.6, 0.2],
	"porc": ["arch/zporc", "arch/zporc_n", 4.0, Color(0.72, 0.72, 0.74), 0.0, 0.5],
	"haie": ["arch/zhaie", "arch/zhaie_n", 2.5, Color(0.55, 0.62, 0.55), 0.0, 0.0],
	"toile_b": ["arch/zsol1", "arch/roof0_n", 9.0, Color(0.25, 0.7, 1.1), 0.0, 0.0],
	"toile_o": ["arch/zsol1", "arch/roof0_n", 9.0, Color(1.7, 0.95, 0.35), 0.0, 0.0],
	"c0": ["arch/ztole", "arch/ztole_n", 2.6, Color(1.0, 0.3, 0.1), 0.2, 0.0],
	"c1": ["arch/ztole", "arch/ztole_n", 2.6, Color(0.12, 0.55, 0.52), 0.2, 0.0],
	"c2": ["arch/ztole", "arch/ztole_n", 2.6, Color(1.0, 0.62, 0.12), 0.2, 0.0],
	"c3": ["arch/ztole", "arch/ztole_n", 2.6, Color(0.75, 0.1, 0.09), 0.2, 0.0],
}
## lueurs : couleur, part permanente, battement
const LUEUR := {
	"ambre": [Color(1.0, 0.45, 0.12), 0.5, 0.0], "jour": [Color(1.5, 0.95, 0.38), 0.95, 0.25], "blanc": [Color(0.55, 0.75, 1.15), 0.5, 0.0],
	"violet": [Color(0.8, 0.3, 1.2), 0.9, 0.2], "rouge": [Color(1.5, 0.07, 0.03), 0.75, 0.3], "feu": [Color(2.6, 0.75, 0.14), 1.5, 0.35],
	"bleu": [Color(0.25, 0.5, 1.6), 1.1, 0.3], "sodium": [Color(1.4, 0.55, 0.12), 0.7, 0.0], "bassin": [Color(0.1, 0.6, 0.65), 0.7, 0.2], "verriere": [Color(0.8, 0.4, 0.13), 0.4, 0.0],
}

static func mat(c: City, k: String) -> ShaderMaterial:
	var q := "b_" + k
	if c.mats.has(q): return c.mats[q]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/matiere.gdshader")
	var d: Array = MAT[k] if MAT.has(k) else ["arch/zporc", "arch/zporc_n", 4.0, Color(0.25, 0.25, 0.25), 0.0, 0.4]
	m.set_shader_parameter("tex", G.img(d[0]))
	m.set_shader_parameter("nrm", G.img(d[1]))
	m.set_shader_parameter("scale", d[2])
	m.set_shader_parameter("tint", Vector3(d[3].r, d[3].g, d[3].b))
	m.set_shader_parameter("metal", d[4])
	m.set_shader_parameter("gloss", d[5])
	if LUEUR.has(k):
		var g: Array = LUEUR[k]
		m.set_shader_parameter("glow", Vector3(g[0].r, g[0].g, g[0].b))
		m.set_shader_parameter("base", g[1])
		m.set_shader_parameter("pulse", g[2])
	c.mats[q] = m
	return m

## Tas de volumes réunis par matière, pour ne coûter qu'un dessin chacune.
class Tas:
	static var _forms := {}
	var st := {}

	func add(mesh: Mesh, k: String, p: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> void:
		if not st.has(k):
			st[k] = SurfaceTool.new()
			st[k].begin(Mesh.PRIMITIVE_TRIANGLES)
		st[k].append_from(mesh, 0, Transform3D(Basis.from_euler(rot).scaled_local(sc), p))

	func b(k: String, s: Vector3, p: Vector3, rot := Vector3.ZERO) -> void:
		if not _forms.has("b"): _forms.b = BoxMesh.new()
		add(_forms.b, k, p, rot, s)

	func c(k: String, r0: float, r1: float, ht: float, p: Vector3, rot := Vector3.ZERO, seg := 20) -> void:
		var q := "c%.2f_%d" % [r0 / maxf(r1, 0.001), seg]
		if not _forms.has(q):
			var m := CylinderMesh.new()
			m.top_radius = r0 / maxf(r1, 0.001)
			m.bottom_radius = 1.0
			m.height = 1.0
			m.radial_segments = seg
			m.rings = 1
			_forms[q] = m
		add(_forms[q], k, p, rot, Vector3(r1, ht, r1))

	func t(k: String, r: float, e: float, p: Vector3, rot := Vector3.ZERO) -> void:
		var q := "t%.3f" % (e / r)
		if not _forms.has(q):
			var m := TorusMesh.new()
			m.inner_radius = 1.0 - e / r
			m.outer_radius = 1.0 + e / r
			m.rings = 32
			m.ring_segments = 8
			_forms[q] = m
		add(_forms[q], k, p, rot, Vector3.ONE * r)

	func s(k: String, r: float, p: Vector3, half := false, sc := Vector3.ONE) -> void:
		var q := "s%s" % half
		if not _forms.has(q):
			var m := SphereMesh.new()
			m.radius = 1.0
			m.height = 1.0 if half else 2.0
			m.is_hemisphere = half
			m.radial_segments = 28
			m.rings = 12
			_forms[q] = m
		add(_forms[q], k, p, Vector3.ZERO, sc * r)

	## Tronc de pyramide : demi-côtés en bas et en haut.
	func f(k: String, a: Vector2, z: Vector2, ht: float, p: Vector3) -> void:
		var q := "f%s%s%.2f" % [a, z, ht]
		if not _forms.has(q):
			var lo := [Vector3(-a.x, 0, -a.y), Vector3(a.x, 0, -a.y), Vector3(a.x, 0, a.y), Vector3(-a.x, 0, a.y)]
			var hi := [Vector3(-z.x, ht, -z.y), Vector3(z.x, ht, -z.y), Vector3(z.x, ht, z.y), Vector3(-z.x, ht, z.y)]
			var l := [[hi[0], hi[1], hi[2], hi[3]]]
			for i in 4: l.append([lo[i], lo[(i + 1) % 4], hi[(i + 1) % 4], hi[i]])
			_forms[q] = Bati.faces(l, Vector3(0, ht * 0.4, 0))
		add(_forms[q], k, p)

	func out(city: City, p: Vector3, parent: Node3D = null) -> Array:
		return st.keys().map(func(k): return city._mesh(st[k].commit(), Bati.mat(city, k), p, parent if parent else city))

## Maillage à facettes ; chaque face est tournée à l'opposé du point « dedans ».
static func faces(l: Array, dedans: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in l:
		var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
		var o: Array = [0, 1, 2, 0, 2, 3] if q.size() == 4 else [0, 1, 2]
		if n.dot(q[0] - dedans) < 0.0:
			n = -n
			o.reverse()
		for i in o:
			st.set_normal(n)
			st.set_uv(Vector2.ZERO)
			st.set_tangent(Plane(1, 0, 0, 1))
			st.add_vertex(q[i])
	st.index()
	return st.commit()

# --- Où se dressent les ouvrages propres à la carte ---------------------------------
static func places(c: City) -> Dictionary:
	var out := {}
	var goals := []
	for want in ["S", "RTVKP", "IYWBXN", "GH"]:
		for z in c.rows.size():
			for x in c.rows[z].length():
				if c.rows[z][x] in want: goals.append(Vector2i(x, z))
	for g in goals:
		if out.size() >= 9: break
		var best := Vector2i(-1, -1)
		var bd := 4.6
		for z in range(maxi(1, g.y - 4), mini(c.rows.size() - 1, g.y + 5)):
			for x in range(maxi(1, g.x - 4), mini(c.rows[0].length() - 1, g.x + 5)):
				if c.rows[z][x] != "#" or out.keys().any(func(q): return Vector2(q - Vector2i(x, z)).length() < 5.0): continue
				var free := City.DIRS.filter(func(d): return not c.ch(x + d.x, z + d.y) in ["#", "~", "A", "L"]).size()
				var d := Vector2(g - Vector2i(x, z)).length() - free * 0.35
				if free > 0 and d < bd:
					bd = d
					best = Vector2i(x, z)
		if best.x >= 0: out[best] = c.id.repere
	return out

# --- Immeubles ----------------------------------------------------------------------
## Coiffe l'immeuble selon son quartier, ou le remplace par l'ouvrage de la carte. Rend la hauteur atteinte.
static func raise(c: City, forme: String, q: Vector2i, p: Vector3, ht: float, wall: Material, parts: Array, props: Array) -> float:
	var t := Tas.new()
	var r := c.deco
	var top := ht
	if forme in NUS:
		for o in parts: o.queue_free()
		parts.clear()
		top = _repere(c, t, forme, q, p, parts, props)
		parts.append_array(t.out(c, p))
		return top
	var up := Vector3(0, ht, 0)
	var along := c.ch(q.x - 1, q.y) == "#" or c.ch(q.x + 1, q.y) == "#"      # faîtage dans le sens de la rangée
	var yaw := 0.0 if along else PI / 2
	match forme:
		"pignon":
			top = ht + 2.9
			var b := Basis(Vector3.UP, yaw)
			t.add(faces([[Vector3(-3.98, 0, -4), Vector3(-3.98, 0, 4), Vector3(-3.98, 2.6, 0)], [Vector3(3.98, 0, -4), Vector3(3.98, 0, 4), Vector3(3.98, 2.6, 0)]], Vector3(0, 1, 0)), "bois", up, Vector3(0, yaw, 0))
			for s in [-1.0, 1.0]:
				t.add(faces([[Vector3(-4.02, 2.75, 0), Vector3(4.02, 2.75, 0), Vector3(4.02, -0.2, s * 4.45), Vector3(-4.02, -0.2, s * 4.45)], [Vector3(-4.02, -0.2, s * 4.45), Vector3(4.02, -0.2, s * 4.45), Vector3(4.02, -0.42, s * 4.4), Vector3(-4.02, -0.42, s * 4.4)]], Vector3(0, 0, 0)), "ardoise", up, Vector3(0, yaw, 0))
			t.b("fer", Vector3(8.0, 0.14, 0.3), up + Vector3(0, 2.78, 0), Vector3(0, yaw, 0))
			var x := r.randf_range(-2.6, 2.6)
			if r.randf() < 0.6:
				var o := b * Vector3(x, 0, 1.5)
				t.b("brique", Vector3(0.95, 3.0, 0.75), up + o + Vector3(0, 2.0, 0))
				t.b("pierre", Vector3(1.15, 0.16, 0.95), up + o + Vector3(0, 3.5, 0))
				t.c("fer", 0.16, 0.2, 0.6, up + o + Vector3(0, 3.8, 0))
			if r.randf() < 0.75:
				# Lucarne éclairée
				var s := 1.0 if r.randf() < 0.5 else -1.0
				var o := b * Vector3(-x * 0.8, 0, s * 2.7)
				t.b("bois", Vector3(1.5, 1.4, 1.7), up + o + Vector3(0, 1.05, 0), Vector3(0, yaw, 0))
				t.b("ambre", Vector3(0.9, 0.8, 0.06), up + o + b * Vector3(0, 0, s * 0.86) + Vector3(0, 1.15, 0), Vector3(0, yaw, 0))
				t.b("ardoise", Vector3(1.9, 0.14, 2.1), up + o + b * Vector3(0, 0, s * 0.1) + Vector3(0, 1.82, 0), Vector3(s * 0.12, yaw, 0))
		"conteneurs":
			top = ht + 2.9
			t.b("bois", Vector3(8.7, 0.18, 8.7), up + Vector3(0, 0.09, 0))
			var n := r.randi_range(0, 3)
			for i in r.randi_range(1, 2):
				var a := yaw + r.randf_range(-0.12, 0.12)
				_container(t, "c%d" % ((n + i) % 4), up + Vector3(r.randf_range(-0.9, 0.9), 1.45, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, -2.2 + i * 4.1), a, r.randf() < 0.7)
			if r.randf() < 0.65: t.b("toile_b" if r.randf() < 0.5 else "toile_o", Vector3(4.4, 0.05, 3.4), up + Vector3(r.randf_range(-1.5, 1.5), 3.0, r.randf_range(-1.5, 1.5)), Vector3(r.randf_range(-0.16, 0.16), yaw + 0.2, r.randf_range(-0.16, 0.16)))
			if r.randf() < 0.5:
				t.c("c1", 0.75, 0.75, 1.7, up + Vector3(3.1, 1.0, 3.1))
				t.t("fer", 0.78, 0.05, up + Vector3(3.1, 1.5, 3.1))
			for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: t.c("bois", 0.09, 0.12, 1.3, up + Vector3(s.x * 4.2, 0.75, s.y * 4.2), Vector3.ZERO, 8)
			for s in [-1.0, 1.0]:
				t.b("bois", Vector3(8.4, 0.07, 0.07), up + Vector3(0, 1.2, s * 4.2))
				t.b("bois", Vector3(0.07, 0.07, 8.4), up + Vector3(s * 4.2, 1.2, 0))
		"monument":
			top = ht + 4.2
			for a in [-1.0, 1.0]:
				for b in [-1.0, 1.0]: t.b("pierre", Vector3(1.0, ht + 0.4, 1.0), Vector3(a * 3.72, ht / 2, b * 3.72))
				for i in [-1.0, 1.0]:
					t.b("pierre", Vector3(0.5, ht - 3.6, 0.32), Vector3(i * 1.0, 3.6 + (ht - 3.6) / 2, a * 4.1))
					t.b("pierre", Vector3(0.32, ht - 3.6, 0.5), Vector3(a * 4.1, 3.6 + (ht - 3.6) / 2, i * 1.0))
			t.b("pierre", Vector3(9.0, 0.6, 9.0), up + Vector3(0, 0.3, 0))
			t.b("laiton", Vector3(8.7, 0.12, 8.7), up + Vector3(0, 0.66, 0))
			t.b("pierre", Vector3(6.8, 1.5, 6.8), up + Vector3(0, 1.4, 0))
			t.f("cuivre", Vector2(3.7, 3.7), Vector2(1.1, 1.1), 1.9, up + Vector3(0, 2.15, 0))
			if r.randf() < 0.5:
				t.b("blanc", Vector3(1.3, 0.3, 1.3), up + Vector3(0, 4.05, 0))
				for i in 2: t.b("laiton", Vector3(1.6, 0.16, 0.12), up + Vector3(0, 4.24, 0), Vector3(0, i * PI / 2, 0))
			t.t("laiton", 0.85, 0.08, up + Vector3(0, 4.2, 0))
		"usine", "digue":
			top = ht + 1.9
			var b := Basis(Vector3.UP, yaw)
			for i in 3:
				var z := -4.0 + i * 2.667
				t.add(faces([[Vector3(-4, 1.8, z), Vector3(4, 1.8, z), Vector3(4, 0, z + 2.667), Vector3(-4, 0, z + 2.667)], [Vector3(-4, 0, z), Vector3(-4, 1.8, z), Vector3(-4, 0, z + 2.667)], [Vector3(4, 0, z), Vector3(4, 1.8, z), Vector3(4, 0, z + 2.667)]], Vector3(0, 0.3, z + 0.7)), "beton" if forme == "digue" else "atelier", up, Vector3(0, yaw, 0))
				t.b("verriere", Vector3(7.6, 1.45, 0.06), up + b * Vector3(0, 0, z - 0.02) + Vector3(0, 0.88, 0), Vector3(0, yaw, 0))
				for j in 5: t.b("fer", Vector3(0.1, 1.7, 0.12), up + b * Vector3(-3.6 + j * 1.8, 0, z - 0.05) + Vector3(0, 0.88, 0), Vector3(0, yaw, 0))
			if forme == "digue":
				# Chemin de ronde balisé
				for a in [-1.0, 1.0]:
					t.b("ocre", Vector3(8.6, 0.16, 0.5), up + Vector3(0, 0.3, a * 4.05))
					t.b("ocre", Vector3(0.5, 0.16, 8.6), up + Vector3(a * 4.05, 0.3, 0))
					for i in [-1.0, 1.0]: t.b("sodium", Vector3(0.34, 0.3, 0.34), up + Vector3(a * 4.05, 0.5, i * 4.05))
				for a in [-1.0, 1.0]:
					for i in [-1.0, 0.0, 1.0]:
						t.b("beton", Vector3(0.8, ht + 0.6, 0.9), Vector3(i * 3.6, ht / 2, a * 4.0))
						t.b("beton", Vector3(0.9, ht + 0.6, 0.8), Vector3(a * 4.0, ht / 2, i * 3.6))
			else:
				# Descente de tuyau, coudes et brides
				for a in [-1.0, 1.0]:
					var o := Vector3(a * 4.15, 0, r.randf_range(-3.4, 3.4))
					t.c("ocre" if a > 0 else "plaque", 0.24, 0.24, ht, o + Vector3(0, ht / 2, 0), Vector3.ZERO, 12)
					for j in 3: t.c("fer", 0.33, 0.33, 0.14, o + Vector3(0, ht * (0.25 + j * 0.3), 0), Vector3.ZERO, 12)
			if r.randf() < 0.42:
				var o := b * Vector3(r.randf_range(-2.6, 2.6), 0, -2.6)
				var k: String = "brique" if c.id.repere == "four" else "plaque"
				t.c(k, 0.5, 0.75, 6.4, up + o + Vector3(0, 3.2, 0))
				for j in 3: t.t("ocre", 0.62 - j * 0.05, 0.07, up + o + Vector3(0, 2.0 + j * 1.8, 0))
				t.c("rouge" if k == "plaque" else "feu", 0.36, 0.36, 0.1, up + o + Vector3(0, 6.42, 0))
				top = ht + 6.5
		"hangar":
			for i in 2:
				t.b("fer", Vector3(6.4, 0.5, 1.3), up + Vector3(0, 0.3, -1.9 + i * 3.8))
				if r.randf() < 0.45:
					t.b("verriere", Vector3(6.0, 0.12, 0.9), up + Vector3(0, 0.56, -1.9 + i * 3.8))
					for j in 7: t.b("fer", Vector3(0.1, 0.16, 1.0), up + Vector3(-3.0 + j, 0.58, -1.9 + i * 3.8))
		"caserne":
			for a in [-1.0, 1.0]:
				for b in [-1.0, 1.0]: t.f("beton", Vector2(0.95, 0.95), Vector2(0.75, 0.75), 1.6, up + Vector3(a * 3.6, 0, b * 3.6))
				for i in 2:
					t.b("fer", Vector3(6.0, 0.04, 0.04), up + Vector3(0, 0.95 + i * 0.3, a * 3.9))
					t.b("fer", Vector3(0.04, 0.04, 6.0), up + Vector3(a * 3.9, 0.95 + i * 0.3, 0))
			t.t("rouge", 1.5, 0.07, up + Vector3(0, 0.12, 0))
			top = ht + 1.6
		"ivoire":
			for a in [-1.0, 1.0]:
				t.b("haie", Vector3(6.0, 0.9, 0.7), up + Vector3(0, 0.5, a * 3.45))
				t.b("haie", Vector3(0.7, 0.9, 5.4), up + Vector3(a * 3.45, 0.5, 0))
				for b in [-1.0, 1.0]:
					t.b("laiton", Vector3(0.16, ht, 0.16), Vector3(a * 4.03, ht / 2, b * 4.03))
					t.s("ambre", 0.24, up + Vector3(a * 3.45, 0.95, b * 3.45))
			t.b("laiton", Vector3(8.5, 0.12, 8.5), up + Vector3(0, -0.12, 0))
			if r.randf() < 0.5: t.b("bassin", Vector3(2.0, 0.1, 2.0), up + Vector3(r.randf_range(-1.5, 1.5), 0.1, 1.9))
			top = ht + 1.2
	# La coiffe a sa propre teinte de nuit : elle répond au même relais que l'immeuble.
	parts.append_array(t.out(c, p))
	return top

static func _container(t: Tas, k: String, p: Vector3, yaw: float, lit := false, l := 5.8) -> void:
	var b := Basis(Vector3.UP, yaw)
	t.b(k, Vector3(l, 2.4, 2.3), p, Vector3(0, yaw, 0))
	for a in [-1.0, 1.0]:
		for s in [-1.0, 1.0]: t.b("fer", Vector3(0.14, 2.5, 0.14), p + b * Vector3(a * (l / 2 - 0.03), 0, s * 1.13), Vector3(0, yaw, 0))
		t.b("fer", Vector3(l + 0.05, 0.12, 0.14), p + b * Vector3(0, 1.2, a * 1.12), Vector3(0, yaw, 0))
		if lit: t.b("ambre", Vector3(1.3, 0.8, 0.05), p + b * Vector3(-1.1, 0.2, a * 1.17), Vector3(0, yaw, 0))

static func _glow(c: City, props: Array, p: Vector3, col: Color, e := 3.0, r := 14.0) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = col
	l.light_energy = e
	l.omni_range = r
	c.add_child(l)
	props.append(l)

## Pièce tournante, à part pour garder son axe.
static func _spin(c: City, t: Tas, p: Vector3, parts: Array, axis: String, secs: float, rot := Vector3.ZERO) -> void:
	for n in t.out(c, p):
		n.rotation = rot
		parts.append(n)
		var tw: Tween = n.create_tween().set_loops()
		tw.tween_property(n, "rotation:" + axis, TAU * signf(secs), absf(secs)).as_relative()

static func _repere(c: City, t: Tas, k: String, q: Vector2i, p: Vector3, parts: Array, props: Array) -> float:
	var four := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	match k:
		"halle":      # halle aux poissons : verrière à deux étages, piliers de fonte
			t.b("pierre", Vector3(8, 0.5, 8), Vector3(0, 0.25, 0))
			t.b("ambre", Vector3(6.4, 3.4, 6.4), Vector3(0, 2.2, 0))
			for i in 5:
				for a in [-1.0, 1.0]:
					t.c("fer", 0.14, 0.2, 4.2, Vector3(-3.6 + i * 1.8, 2.5, a * 3.6), Vector3.ZERO, 10)
					t.c("fer", 0.14, 0.2, 4.2, Vector3(a * 3.6, 2.5, -3.6 + i * 1.8), Vector3.ZERO, 10)
					t.b("bois", Vector3(1.5, 1.0, 0.1), Vector3(-2.7 + (i % 4) * 1.8, 1.0, a * 3.5))
			t.f("ardoise", Vector2(4.5, 4.5), Vector2(2.5, 2.5), 1.7, Vector3(0, 4.6, 0))
			t.b("ambre", Vector3(4.6, 1.1, 4.6), Vector3(0, 6.8, 0))
			for i in 4:
				for a in [-1.0, 1.0]:
					t.b("fer", Vector3(0.12, 1.2, 0.12), Vector3(-2.3 + i * 1.53, 6.8, a * 2.33))
					t.b("fer", Vector3(0.12, 1.2, 0.12), Vector3(a * 2.33, 6.8, -2.3 + i * 1.53))
			t.f("ardoise", Vector2(3.1, 3.1), Vector2(0.5, 0.5), 1.9, Vector3(0, 7.4, 0))
			t.c("laiton", 0.05, 0.1, 1.8, Vector3(0, 10.1, 0), Vector3.ZERO, 8)
			t.s("laiton", 0.32, Vector3(0, 10.6, 0), false, Vector3(2.0, 0.8, 0.4))
			_glow(c, props, p + Vector3(0, 6.0, 0), Color(1.0, 0.58, 0.22), 3.6, 15.0)
			return 11.0
		"clocher":    # chapelle des voix : cloche de bronze et pavillons de haut-parleurs
			t.b("brique", Vector3(8, 4.4, 8), Vector3(0, 2.2, 0))
			t.f("ardoise", Vector2(4.4, 4.4), Vector2(2.4, 2.4), 2.2, Vector3(0, 4.4, 0))
			t.b("brique", Vector3(4.4, 9.6, 4.4), Vector3(0, 4.8, 0))
			t.b("pierre", Vector3(4.9, 0.35, 4.9), Vector3(0, 9.7, 0))
			for f in four: t.b("pierre", Vector3(0.7, 3.4, 0.7), f * 1.95 + Vector3(0, 11.5, 0))
			t.c("laiton", 0.45, 1.25, 1.9, Vector3(0, 11.7, 0))
			t.t("laiton", 1.25, 0.12, Vector3(0, 10.8, 0))
			t.c("violet", 1.5, 1.5, 0.1, Vector3(0, 9.95, 0))
			t.b("pierre", Vector3(4.9, 0.35, 4.9), Vector3(0, 13.3, 0))
			t.f("ardoise", Vector2(2.7, 2.7), Vector2(0.06, 0.06), 6.0, Vector3(0, 13.4, 0))
			t.s("violet", 0.26, Vector3(0, 19.4, 0))
			for i in 4:
				var a := i * PI / 2
				t.c("laiton", 0.75, 0.18, 1.3, Vector3(sin(a), 0, cos(a)) * 2.9 + Vector3(0, 8.4, 0), Vector3(PI / 2, a, 0))
				for s in [-1.4, 1.4]: t.b("violet", Vector3(0.7, 1.9, 0.06), Basis(Vector3.UP, a) * Vector3(s, 2.3, 4.01), Vector3(0, a, 0))
			_glow(c, props, p + Vector3(0, 11.0, 0), Color(0.75, 0.4, 1.0), 4.0, 16.0)
			_glow(c, props, p + Vector3(0, 3.0, 5.0), Color(0.75, 0.4, 1.0), 2.0, 9.0)
			return 19.4
		"garage":     # silo à voitures de la rocade
			for i in 5:
				t.b("beton", Vector3(7.8, 0.35, 7.8), Vector3(0, 0.2 + i * 2.5, 0))
				t.b("ocre", Vector3(7.95, 0.16, 7.95), Vector3(0, 0.12 + i * 2.5, 0))
				if i < 4:
					for f in four: t.b("beton", Vector3(0.5, 2.3, 0.5), f * 3.4 + Vector3(0, 1.5 + i * 2.5, 0))
					t.c("beton", 1.5, 1.5, 2.3, Vector3(0, 1.5 + i * 2.5, 0))
					t.t("sodium", 1.56, 0.06, Vector3(0, 2.3 + i * 2.5, 0))
			for a in [-1.0, 1.0]:
				t.b("fer", Vector3(7.7, 0.08, 0.08), Vector3(0, 11.2, a * 3.8))
				t.b("fer", Vector3(0.08, 0.08, 7.7), Vector3(a * 3.8, 11.2, 0))
			t.t("sodium", 1.7, 0.08, Vector3(0, 10.42, 0))
			for f in four: t.b("rouge", Vector3(0.22, 0.3, 0.22), f * 3.8 + Vector3(0, 11.4, 0))
			for i in 2:
				var v := Machine.make("berline")
				v.position = p + Vector3(-2.3 + i * 4.6, 10.38, 0.4 - i * 0.8)
				v.rotation.y = i * PI
				v.set_process(false)
				c.add_child(v)
				props.append(v)
			_glow(c, props, p + Vector3(0, 12.6, 0), Color(1.0, 0.6, 0.2), 3.0, 13.0)
			return 11.5
		"grue":       # portique du bassin
			_container(t, "c1", Vector3(0, 1.25, -1.6), 0.0, true)
			_container(t, "c0", Vector3(0.3, 1.25, 1.6), 0.0)
			_container(t, "c2", Vector3(-0.3, 3.75, -1.3), 0.06)
			for f in four:
				t.b("ocre", Vector3(0.5, 12.0, 0.5), f * 3.7 + Vector3(0, 6.0, 0))
				t.b("fer", Vector3(0.9, 0.5, 0.9), f * 3.6 + Vector3(0, 0.25, 0))
			for a in [-1.0, 1.0]:
				t.b("ocre", Vector3(7.8, 0.45, 0.45), Vector3(0, 7.6, a * 3.7))
				t.b("ocre", Vector3(0.6, 0.9, 13.0), Vector3(a * 1.5, 12.2, 1.4))
				t.b("ocre", Vector3(0.28, 0.28, 8.6), Vector3(a * 3.7, 9.8, 0), Vector3(0.52, 0, 0))
				t.b("ocre", Vector3(7.8, 0.5, 0.5), Vector3(0, 12.0, a * 3.7))
			for i in 6: t.b("fer", Vector3(3.0, 0.2, 0.2), Vector3(0, 12.6, -4.6 + i * 2.4))
			t.b("plaque", Vector3(2.4, 0.9, 1.8), Vector3(0, 13.1, 2.2))
			t.b("ambre", Vector3(1.5, 0.7, 1.4), Vector3(2.9, 11.3, -1.6))
			t.b("fer", Vector3(1.7, 0.15, 1.6), Vector3(2.9, 11.75, -1.6))
			for a in [-1.0, 1.0]: t.b("fer", Vector3(0.05, 4.2, 0.05), Vector3(a * 0.9, 10.2, 2.2))
			_container(t, "c3", Vector3(0, 7.0, 2.2), PI / 2 + 0.1, false, 5.0)
			for a in [-1.0, 1.0]: t.s("rouge", 0.2, Vector3(0, 12.95, 1.4 + a * 6.3))
			_glow(c, props, p + Vector3(0, 10.5, 0), Color(1.0, 0.72, 0.35), 3.4, 16.0)
			return 13.6
		"gazometre":  # réservoir de jour : une bille de lumière dans sa cage
			t.c("plaque", 3.8, 3.95, 1.6, Vector3(0, 0.8, 0), Vector3.ZERO, 32)
			t.t("laiton", 3.85, 0.12, Vector3(0, 1.6, 0))
			t.s("jour", 2.75, Vector3(0, 5.0, 0))
			for i in 12:
				var a := i * TAU / 12
				t.c("fer", 0.12, 0.16, 9.6, Vector3(sin(a) * 3.7, 5.6, cos(a) * 3.7), Vector3.ZERO, 8)
			for i in 3: t.t("ocre", 3.7, 0.13, Vector3(0, 3.6 + i * 3.2, 0))
			for i in 4: t.b("fer", Vector3(7.3, 0.14, 0.14), Vector3(0, 10.2, 0), Vector3(0, i * PI / 4, 0))
			t.c("laiton", 0.3, 0.7, 0.8, Vector3(0, 10.5, 0))
			_glow(c, props, p + Vector3(0, 9.0, 0), Color(1.0, 0.78, 0.42), 6.5, 21.0)
			return 11.0
		"rotonde":    # salle de lecture : colonnes, coupole de cuivre, oculus
			t.c("pierre", 4.0, 4.0, 0.7, Vector3(0, 0.35, 0), Vector3.ZERO, 36)
			t.c("pierre", 3.05, 3.05, 6.4, Vector3(0, 3.8, 0), Vector3.ZERO, 36)
			for i in 14:
				var a := i * TAU / 14
				var o := Vector3(sin(a), 0, cos(a))
				t.c("pierre", 0.24, 0.29, 5.6, o * 3.6 + Vector3(0, 3.5, 0), Vector3.ZERO, 12)
				t.b("blanc", Vector3(0.45, 3.4, 0.05), Basis(Vector3.UP, a + TAU / 28) * Vector3(0, 3.7, 3.05), Vector3(0, a + TAU / 28, 0))
			t.c("pierre", 4.1, 4.0, 0.8, Vector3(0, 6.7, 0), Vector3.ZERO, 36)
			t.t("laiton", 4.05, 0.09, Vector3(0, 7.15, 0))
			t.c("pierre", 3.5, 3.5, 1.0, Vector3(0, 7.6, 0), Vector3.ZERO, 36)
			t.s("cuivre", 3.45, Vector3(0, 8.0, 0), true)
			for i in 14: t.t("laiton", 3.47, 0.05, Vector3(0, 8.0, 0), Vector3(PI / 2, i * PI / 14, 0))
			t.c("laiton", 1.05, 1.15, 0.35, Vector3(0, 11.3, 0))
			t.s("blanc", 0.9, Vector3(0, 11.4, 0), true)
			_glow(c, props, p + Vector3(0, 13.0, 0), Color(0.75, 0.87, 1.0), 4.0, 15.0)
			return 12.4
		"mirador":    # tour de garde : projecteur et étendards
			t.f("beton", Vector2(4.0, 4.0), Vector2(3.6, 3.6), 2.6, Vector3.ZERO)
			t.f("beton", Vector2(2.7, 2.7), Vector2(1.8, 1.8), 8.4, Vector3(0, 2.6, 0))
			t.b("noir", Vector3(5.6, 0.4, 5.6), Vector3(0, 11.1, 0))
			t.b("rouge", Vector3(4.5, 0.7, 4.5), Vector3(0, 12.4, 0))
			t.b("noir", Vector3(4.8, 0.9, 4.8), Vector3(0, 11.7, 0))
			t.f("noir", Vector2(3.1, 3.1), Vector2(1.3, 1.3), 1.1, Vector3(0, 12.9, 0))
			t.c("noir", 0.75, 0.55, 1.1, Vector3(0, 14.6, 0))
			t.c("blanc", 0.62, 0.62, 0.1, Vector3(0, 15.2, 0))
			for f in four: t.b("fer", Vector3(0.12, 1.4, 0.12), f * 2.7 + Vector3(0, 12.0, 0))
			for d in City.DIRS:
				if c.ch(q.x + d.x, q.y + d.y) in ["#", "A", "L"]: continue
				var n := _banner(c, Color(0.5, 0.03, 0.04), Color(1.0, 0.75, 0.6), 1.9, 6.0)
				n.position = p + Vector3(d.x, 0, d.y) * 2.95 + Vector3(0, 7.6, 0)
				n.rotation.y = atan2(d.x, d.y)
				props.append(n)
			var l := SpotLight3D.new()
			l.position = p + Vector3(0, 14.8, 0)
			l.rotation = Vector3(-0.72, c.deco.randf() * TAU, 0)
			l.light_color = Color(1.0, 0.86, 0.8)
			l.light_energy = 14.0
			l.light_volumetric_fog_energy = 3.0
			l.spot_range = 34.0
			l.spot_angle = 11.0
			c.add_child(l)
			l.add_to_group("beam")
			props.append(l)
			_glow(c, props, p + Vector3(0, 9.0, 5.0), Color(1.0, 0.25, 0.18), 2.6, 11.0)
			return 15.3
		"four":       # four-bouteille : briques cerclées, gueule incandescente
			var pr := [[3.9, 0.0], [3.95, 3.0], [3.4, 5.6], [2.3, 8.2], [1.55, 10.6], [1.4, 12.6]]
			for i in pr.size() - 1:
				t.c("brique", pr[i + 1][0], pr[i][0], pr[i + 1][1] - pr[i][1], Vector3(0, (pr[i + 1][1] + pr[i][1]) / 2, 0), Vector3.ZERO, 32)
				t.t("fer", pr[i + 1][0] + 0.02, 0.09, Vector3(0, pr[i + 1][1], 0))
			t.t("brique", 1.35, 0.3, Vector3(0, 12.6, 0))
			t.c("feu", 1.15, 1.15, 0.1, Vector3(0, 12.66, 0))
			for i in 6:
				var a := i * TAU / 6
				t.b("feu", Vector3(1.1, 1.5, 0.12), Basis(Vector3.UP, a) * Vector3(0, 1.1, 3.93), Vector3(0, a, 0))
				t.b("fer", Vector3(1.4, 0.2, 0.3), Basis(Vector3.UP, a) * Vector3(0, 1.95, 3.93), Vector3(0, a, 0))
			_glow(c, props, p + Vector3(0, 14.0, 0), Color(1.0, 0.42, 0.12), 6.0, 16.0)
			_glow(c, props, p + Vector3(0, 1.8, 5.2), Color(1.0, 0.4, 0.12), 4.0, 10.0)
			return 13.0
		"pylone":     # tour de silence : monolithe noir et paraboles
			t.f("pierre", Vector2(4.0, 4.0), Vector2(3.5, 3.5), 1.4, Vector3.ZERO)
			t.f("noir", Vector2(2.0, 2.0), Vector2(0.9, 0.9), 16.0, Vector3(0, 1.4, 0))
			for i in 4:
				var a := i * PI / 2
				t.b("bleu", Vector3(0.14, 14.5, 0.1), Basis(Vector3.UP, a) * Vector3(0, 9.0, 1.52), Vector3(-0.069, a, 0))
				for j in 2:
					var e := a + j * PI / 4
					var o := Vector3(sin(e), 0, cos(e))
					var y := 7.0 + j * 5.0
					t.c("fer", 0.1, 0.1, 2.2, o * 1.9 + Vector3(0, y, 0), Vector3(PI / 2, e, 0), 8)
					t.c("porc", 1.5 - j * 0.35, 0.25, 0.7, o * 3.0 + Vector3(0, y, 0), Vector3(PI / 2 - 0.5, e, 0))
					t.s("bleu", 0.16, o * 3.7 + Vector3(0, y + 0.35, 0))
			for i in 3: t.t("bleu", 2.6 - i * 0.6, 0.07, Vector3(0, 14.4 + i * 1.5, 0))
			t.c("noir", 0.05, 0.3, 3.0, Vector3(0, 18.8, 0))
			t.s("bleu", 0.22, Vector3(0, 20.2, 0))
			_glow(c, props, p + Vector3(0, 15.0, 0), Color(0.4, 0.58, 1.0), 4.5, 18.0)
			_glow(c, props, p + Vector3(0, 3.4, 4.6), Color(0.4, 0.55, 1.0), 2.4, 10.0)
			return 19.0
		"turbine":    # rotor marémoteur à ciel ouvert
			t.c("beton", 3.9, 4.0, 4.4, Vector3(0, 2.2, 0), Vector3.ZERO, 36)
			t.t("ocre", 3.75, 0.3, Vector3(0, 4.5, 0))
			t.c("sodium", 3.4, 3.4, 0.08, Vector3(0, 4.44, 0), Vector3.ZERO, 36)
			for i in 8:
				var a := i * TAU / 8
				t.b("fer", Vector3(0.5, 4.3, 0.5), Vector3(sin(a) * 3.85, 2.15, cos(a) * 3.85), Vector3(0, a, 0))
			for i in 2: t.b("fer", Vector3(8.0, 0.3, 0.4), Vector3(0, 6.5, 0), Vector3(0, i * PI / 2 + PI / 4, 0))
			t.c("ocre", 0.7, 0.9, 0.9, Vector3(0, 6.9, 0))
			t.s("rouge", 0.24, Vector3(0, 7.5, 0))
			var ro := Tas.new()
			ro.c("laiton", 0.75, 0.95, 1.2, Vector3.ZERO)
			for i in 9:
				var a := i * TAU / 9
				ro.b("cuivre", Vector3(1.15, 0.1, 2.7), Vector3(sin(a), 0, cos(a)) * 2.0, Vector3(0, a, 0.5))
			_spin(c, ro, p + Vector3(0, 5.4, 0), parts, "y", 7.0)
			_glow(c, props, p + Vector3(0, 7.6, 0), Color(1.0, 0.58, 0.2), 4.2, 15.0)
			return 7.6
		"vanne":      # écluse : deux piles, une vanne levée, ses roues dentées
			for a in [-1.0, 1.0]:
				t.f("beton", Vector2(1.35, 3.9), Vector2(1.0, 2.6), 9.5, Vector3(a * 2.65, 0, 0))
				t.b("ocre", Vector3(2.1, 0.25, 5.3), Vector3(a * 2.65, 9.6, 0))
				t.s("sodium", 0.28, Vector3(a * 2.65, 10.0, 2.2))
				var ge := Tas.new()
				ge.c("plaque", 1.75, 1.75, 0.35, Vector3.ZERO, Vector3(0, 0, PI / 2), 28)
				ge.c("laiton", 0.45, 0.45, 0.7, Vector3.ZERO, Vector3(0, 0, PI / 2))
				for i in 12:
					var g := i * TAU / 12
					ge.b("plaque", Vector3(0.32, 0.45, 0.4), Vector3(0, cos(g) * 1.9, sin(g) * 1.9), Vector3(g, 0, 0))
				_spin(c, ge, p + Vector3(a * 1.25, 11.0, 0), parts, "x", 16.0 * a)
			t.b("plaque", Vector3(4.0, 6.0, 0.7), Vector3(0, 5.0, 0))
			for i in 4: t.b("ocre", Vector3(4.0, 0.3, 0.9), Vector3(0, 2.6 + i * 1.6, 0))
			t.b("beton", Vector3(8.0, 1.8, 3.0), Vector3(0, 0.9, 0))
			t.c("fer", 0.2, 0.2, 4.6, Vector3(0, 11.0, 0), Vector3(0, 0, PI / 2), 12)
			_glow(c, props, p + Vector3(0, 11.5, 3.0), Color(1.0, 0.62, 0.2), 4.0, 15.0)
			_glow(c, props, p + Vector3(0, 3.0, -4.6), Color(0.25, 0.85, 0.8), 2.0, 9.0)
			return 13.2
		"couronne":   # pavillon d'agrément : porcelaine, jardins, anneau d'or
			for i in 3:
				var ra: float = [3.9, 2.9, 1.9][i]
				t.c("porc", ra - 0.15, ra, 3.6, Vector3(0, 1.8 + i * 3.6, 0), Vector3.ZERO, 36)
				t.t("laiton", ra, 0.13, Vector3(0, 3.6 + i * 3.6, 0))
				if i < 2: t.t("haie", ra - 0.48, 0.42, Vector3(0, 3.75 + i * 3.6, 0))
				for j in 10:
					var a := j * TAU / 10
					t.b("ambre", Vector3(0.55 - i * 0.1, 2.0, 0.08), Basis(Vector3.UP, a) * Vector3(0, 1.8 + i * 3.6, ra - 0.06), Vector3(0, a, 0))
			t.s("blanc", 0.95, Vector3(0, 12.1, 0))
			var h := Tas.new()
			h.t("laiton", 3.1, 0.13, Vector3.ZERO)
			h.t("jour", 2.8, 0.06, Vector3.ZERO)
			_spin(c, h, p + Vector3(0, 12.1, 0), parts, "y", 14.0, Vector3(0.32, 0, 0))
			_glow(c, props, p + Vector3(0, 13.5, 0), Color(1.0, 0.88, 0.68), 4.5, 17.0)
			return 13.4
	return 8.0

# --- Cours : ce qui remplace partout le même conteneur ----------------------------------
static func yard(c: City, p: Vector3, i: int) -> void:
	if not c.has_meta("cours"): c.set_meta("cours", Tas.new())
	var t: Tas = c.get_meta("cours")
	var r := c.deco
	match c.id.cour:
		"cabanes":
			t.b("bois", Vector3(4.8, 1.9, 2.1), p + Vector3(0, 0.95, 0))
			for s in [-1.0, 1.0]: t.b("ardoise" if i == 0 else "c%d" % r.randi_range(0, 3), Vector3(5.2, 0.12, 1.5), p + Vector3(0, 2.25, s * 0.62), Vector3(s * 0.55, 0, 0))
			t.b("ambre", Vector3(0.6, 0.6, 0.05), p + Vector3(1.2, 1.2, 1.07))
			for k in 3: t.t("fer", 0.42, 0.13, p + Vector3(-2.0 + k * 0.5, 0.45, 1.15), Vector3(PI / 2 - 0.2, 0, 0))
		"caisses":
			_container(t, "c%d" % r.randi_range(0, 3), p + Vector3(0, 1.22, 0), 0.0, r.randf() < 0.4, 5.0)
			if r.randf() < 0.5: t.b("toile_b" if i == 0 else "toile_o", Vector3(3.2, 0.08, 2.5), p + Vector3(r.randf_range(-0.8, 0.8), 2.52, 0), Vector3(0.05, 0.06, 0.05))
		"steles":
			for s in [-1.0, 1.0]:
				t.b("pierre", Vector3(2.3, 0.35, 2.2), p + Vector3(s * 1.25, 0.17, 0))
				t.b("pierre", Vector3(1.8, 2.0, 1.6), p + Vector3(s * 1.25, 1.3, 0))
				t.f("laiton" if i == 0 else "cuivre", Vector2(1.05, 0.95), Vector2(0.5, 0.4), 0.4, p + Vector3(s * 1.25, 2.3, 0))
				t.b("blanc", Vector3(0.9, 0.08, 0.05), p + Vector3(s * 1.25, 1.7, 0.81))
		"tuyaux":
			for k in 5:
				var o := Vector3(0, 0.55 if k < 3 else 1.5, (-1 + k) * 0.98 * 0.72 if k < 3 else (-0.5 + (k - 3)) * 0.72)
				t.c("plaque" if (k + i) % 3 else "ocre", 0.38, 0.38, 4.9, p + o * Vector3(1, 0.75, 1), Vector3(0, 0, PI / 2), 16)
				t.c("noir", 0.29, 0.29, 4.95, p + o * Vector3(1, 0.75, 1), Vector3(0, 0, PI / 2), 12)
			for s in [-1.7, 1.7]: t.b("fer", Vector3(0.18, 1.7, 2.3), p + Vector3(s, 0.85, 0))
		"jardins":
			t.b("porc", Vector3(5.0, 0.7, 2.2), p + Vector3(0, 0.35, 0))
			t.b("laiton", Vector3(5.1, 0.1, 2.3), p + Vector3(0, 0.72, 0))
			t.b("haie", Vector3(4.6, 1.6, 1.8), p + Vector3(0, 1.45, 0))
			for s in [-1.6, 0.0, 1.6]: t.s("haie", 0.72, p + Vector3(s, 2.3, 0))
			for s in [-2.3, 2.3]: t.s("ambre", 0.17, p + Vector3(s, 0.95, 1.0))

# --- Au-dessus des rues ------------------------------------------------------------------
static func dress(c: City) -> void:
	if c.has_meta("cours"):
		c.get_meta("cours").out(c, Vector3.ZERO)
		c.remove_meta("cours")
	var at := {}
	for b in c.buildings: if b.has("at"): at[b.at] = b
	var r := c.deco
	if c.id.lien == "bannieres":
		for q in at:
			if c.marks.has(q) or at[q].tower: continue
			for d in City.DIRS:
				if c.ch(q.x + d.x, q.y + d.y) in ["#", "~", "A", "L"] or r.randf() > c.id.part * 0.6: continue
				var n := _banner(c, c.id.tissu, c.id.neon[1], 1.5, 5.4)
				n.position = c.mc(q.x, q.y) + Vector3(d.x, 0, d.y) * 4.42 + Vector3(0, 7.4, 0)
				n.rotation.y = atan2(d.x, d.y)
				at[q].props.append(n)
				c.signs.append({"node": n, "zone": at[q].zone})
		return
	for z in c.rows.size():
		for x in c.rows[z].length():
			if c.rows[z][x] in ["#", "A", "L", "~", "=", "o"]: continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a := Vector2i(x, z) - d
				var b := Vector2i(x, z) + d
				if not (at.has(a) and at.has(b)) or c.marks.has(a) or c.marks.has(b): continue
				if r.randf() > c.id.part: continue
				var y := minf(5.6, minf(at[a].h, at[b].h) - 1.0)
				var n := _link(c, c.id.lien, r)
				n.position = c.mc(x, z) + Vector3(0, y, 0) + Vector3(absi(d.y), 0, absi(d.x)) * r.randf_range(-2.4, 2.4)
				n.rotation.y = 0.0 if d.x else PI / 2
				for o in [at[a], at[b]]: o.props.append(n)
				c.links.append({"node": n, "cells": [a, b]})
				if n is MeshInstance3D: c.signs.append({"node": n, "zone": at[a].zone})

static func _cloth(c: City, st: SurfaceTool) -> MeshInstance3D:
	if not c.mats.has("lien"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/lien.gdshader")
		c.mats.lien = m
	st.generate_normals()
	var n := c._mesh(st.commit(), c.mats.lien, Vector3.ZERO)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func _tri(st: SurfaceTool, l: Array, col: Color, w := 1.0) -> void:
	for v in l:
		st.set_color(col)
		st.set_uv(Vector2(0, w))
		st.add_vertex(v)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, e: Vector3, col: Color, w := 1.0) -> void:
	_tri(st, [a - e, b - e, b + e, a - e, b + e, a + e], col, w)

static func _bulb(st: SurfaceTool, p: Vector3, rx: float, ry: float, col: Color, w := 1.0) -> void:
	for i in 6:
		var a := Vector3(cos(i * TAU / 6), 0, sin(i * TAU / 6)) * rx
		var b := Vector3(cos((i + 1) * TAU / 6), 0, sin((i + 1) * TAU / 6)) * rx
		var u := Vector3(0, ry * 0.45, 0)
		_tri(st, [p + a + u, p + b + u, p + b - u, p + a + u, p + b - u, p + a - u], col, w)
		_tri(st, [p + Vector3(0, ry, 0) , p + b + u, p + a + u], col, w)
		_tri(st, [p - Vector3(0, ry, 0), p + a - u, p + b - u], col, w)

static func _banner(c: City, cloth: Color, gold: Color, w: float, l: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := w / 2
	var y := l / 2
	var k := Color(cloth, 0.22)
	var g := Color(gold, 0.5)
	_tri(st, [Vector3(-x, y, 0), Vector3(x, y, 0), Vector3(x, -y, 0), Vector3(-x, y, 0), Vector3(x, -y, 0), Vector3(0, -y + 0.7, 0), Vector3(-x, y, 0), Vector3(0, -y + 0.7, 0), Vector3(-x, -y, 0)], k, 0.4)
	for s in [-1.0, 1.0]: _quad(st, Vector3(s * (x - 0.12), y, 0.02), Vector3(s * (x - 0.12), -y + 0.15, 0.02), Vector3(0.035, 0, 0), g, 0.4)
	# Emblème : l'œil du Ténor, un losange dans un cercle
	for i in 20:
		var a := i * TAU / 20
		var b := (i + 1) * TAU / 20
		_tri(st, [Vector3(cos(a), sin(a), 0) * x * 0.62 + Vector3(0, 0.9, 0.03), Vector3(cos(b), sin(b), 0) * x * 0.62 + Vector3(0, 0.9, 0.03), Vector3(cos(b), sin(b), 0) * x * 0.5 + Vector3(0, 0.9, 0.03)], g, 0.4)
		_tri(st, [Vector3(cos(a), sin(a), 0) * x * 0.62 + Vector3(0, 0.9, 0.03), Vector3(cos(b), sin(b), 0) * x * 0.5 + Vector3(0, 0.9, 0.03), Vector3(cos(a), sin(a), 0) * x * 0.5 + Vector3(0, 0.9, 0.03)], g, 0.4)
	_tri(st, [Vector3(-x * 0.36, 0.9, 0.03), Vector3(0, 0.9 + x * 0.2, 0.03), Vector3(x * 0.36, 0.9, 0.03), Vector3(-x * 0.36, 0.9, 0.03), Vector3(x * 0.36, 0.9, 0.03), Vector3(0, 0.9 - x * 0.2, 0.03)], g, 0.4)
	_quad(st, Vector3(-x - 0.12, y, 0), Vector3(x + 0.12, y, 0), Vector3(0, 0.06, 0), Color(gold * 0.5, 0.0), 0.0)
	return _cloth(c, st)

static func _link(c: City, k: String, r: RandomNumberGenerator) -> Node3D:
	if k == "tuyaux":
		var g := Node3D.new()
		c.add_child(g)
		var t := Tas.new()
		var o: String = "brique" if c.id.repere == "four" else "ocre"
		t.c("plaque", 0.3, 0.3, 8.2, Vector3(0, 0, -0.4), Vector3(0, 0, PI / 2), 14)
		t.c(o if o == "ocre" else "laiton", 0.17, 0.17, 8.2, Vector3(0, 0.12, 0.25), Vector3(0, 0, PI / 2), 12)
		for i in 4: t.c("fer", 0.4, 0.4, 0.14, Vector3(-3.0 + i * 2.0, 0, -0.4), Vector3(0, 0, PI / 2), 14)
		t.t("rouge" if r.randf() < 0.5 else "sodium", 0.32, 0.05, Vector3(r.randf_range(-2, 2), 0.05, -0.4), Vector3(0, 0, PI / 2))
		t.out(c, Vector3.ZERO, g)
		return g
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sag := r.randf_range(0.5, 1.1)
	var at := func(u: float) -> Vector3: return Vector3((u - 0.5) * 8.1, -sag * 4.0 * u * (1.0 - u), 0)
	var dark := Color(0.03, 0.03, 0.035, 0.0)
	for j in (3 if k == "cables" else 1):
		var o := Vector3(0, -0.22 * j, 0.25 * j)
		for i in 10:
			var w := sin((i + 0.5) / 10.0 * PI)
			for e in [Vector3(0, 0.022, 0), Vector3(0, 0, 0.022)]: _quad(st, at.call(i / 10.0) + o, at.call((i + 1) / 10.0) + o, e, dark, w)
	var ne: Array = c.id.neon
	match k:
		"lampions":
			for i in 5:
				var u := (i + 1) / 6.0
				var q: Vector3 = at.call(u) - Vector3(0, 0.42, 0)
				_bulb(st, q, 0.27, 0.36, Color([Color(1.0, 0.5, 0.14), Color(1.0, 0.22, 0.1), Color(1.0, 0.66, 0.3)][(i + r.randi()) % 3], 0.8), sin(u * PI))
		"votifs":
			for i in 11:
				var u := (i + 1) / 12.0
				var l := r.randf_range(0.25, 1.1)
				var q: Vector3 = at.call(u)
				_quad(st, q, q - Vector3(0, l, 0), Vector3(0.012, 0, 0), dark, sin(u * PI))
				_bulb(st, q - Vector3(0, l, 0), 0.12, 0.17, Color(ne[r.randi() % 3], 1.0), sin(u * PI))
		"fanions":
			var cl := [Color(0.95, 0.35, 0.1), Color(0.1, 0.65, 0.62), Color(0.95, 0.72, 0.15), Color(0.85, 0.82, 0.75)]
			for i in 14:
				var a: Vector3 = at.call((i + 0.15) / 14.0)
				var b: Vector3 = at.call((i + 0.85) / 14.0)
				_tri(st, [a, b, (a + b) / 2 - Vector3(0, 0.62, 0.12)], Color(cl[i % 4], 0.14), 1.0)
			for i in 3: _bulb(st, at.call((i + 1) / 4.0) - Vector3(0, 0.12, 0), 0.13, 0.16, Color(1.0, 0.72, 0.35, 1.0), 1.0)
		"cables":
			for i in 2: _bulb(st, at.call(0.3 + i * 0.4) - Vector3(0, 0.5, -0.3), 0.15, 0.2, Color(ne[r.randi() % 3], 1.0), 0.8)
		"filaments":
			for i in 17:
				var u := (i + 1) / 18.0
				var q: Vector3 = at.call(u)
				var l := 0.25 + 0.85 * absf(sin(i * 1.9))
				_quad(st, q, q - Vector3(0, l, 0), Vector3(0.008, 0, 0), Color(1.0, 0.85, 0.6, 0.25), sin(u * PI))
				_bulb(st, q - Vector3(0, l, 0), 0.06, 0.14, Color(Color(1.0, 0.86, 0.6) if i % 3 else Color(0.85, 0.95, 1.0), 1.0), sin(u * PI))
	return _cloth(c, st)
