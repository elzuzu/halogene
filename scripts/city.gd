class_name City
extends Node3D
## Construit un quartier 3D jouable à partir d'une carte de macro-cases de 8 m.

const M := 8
const LANE := 1.3         # écart entre l'axe de la rue et le milieu d'une voie
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const ZONE := 46.0        # portée d'un relais ranimé
enum { FREE, LOW, HIGH, WATER }

var rows: Array
var w := 0
var h := 0
var grid := PackedByteArray()
var astar := AStarGrid2D.new()
var water := AStarGrid2D.new()
var roads := {}                  # chaussées : case de 8 m -> directions reliées
var net := AStar2D.new()         # le même réseau, pour les itinéraires
var claims := {}                 # carrefour -> voiture engagée
var crates := {}                 # case -> {cells, node}
var towers := []                 # antennes du Ténor à abattre
var garage := []                 # {kind, pos}
var razed := 0
var docks: Array[Vector3] = []
var vaults := []
var kilns := []
var engineers: Array[Vector3] = []
var veiled := Callable()      # posé par la mission : zone de nuit artificielle
var rng := RandomNumberGenerator.new()
var buildings := []      # {box, parts, props, cut, zone}
var relays := []         # {pos, node, on, bulb, light, prog}
var terminals := []
var lamps := []          # {light, bulb, zone, e}
var signs := []
var barrels := []        # {pos, node, cell, alive}
var spawns := []         # {kind, pos}
var streets: Array[Vector3] = []
var start := Vector3.ZERO
var exit_pos := Vector3.INF
var captive := Vector3.INF
var zone_lit := []
var mats := {}
var _mm := {}
var deco := RandomNumberGenerator.new()   # habillage : à part, pour ne pas déplacer les caisses
var _noise: NoiseTexture2D
var id := {}             # identité du quartier (Zones)
var marks := {}          # cases portant l'ouvrage propre à la carte
var links := []          # {node, cells} : ce qui pend entre deux immeubles

func build(m: Dictionary) -> void:
	rows = Maps.ALL[m.map].duplicate()
	w = rows[0].length() * M
	h = rows.size() * M
	rng.seed = m.seed
	deco.seed = m.seed + 1
	grid.resize(w * h)
	id = Zones.of(m.map, m.isle)
	marks = Bati.places(self)
	_materials()
	for z in rows.size():
		for x in rows[z].length():
			if rows[z][x] == "R":
				relays.append({"pos": mc(x, z), "on": false, "prog": 0.0})
				zone_lit.append(0.0)
	_network()
	for z in rows.size():
		for x in rows[z].length():
			_macro(x, z, rows[z][x])
	Bati.dress(self)
	_railings()
	_flush_multimeshes()
	_skyline()
	var sea := _mesh(PlaneMesh.new(), mats.water, Vector3(w / 2.0, -1.1, h / 2.0))
	sea.mesh.size = Vector2(1500, 1500)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	astar.region = Rect2i(0, 0, w, h)
	astar.cell_size = Vector2.ONE
	astar.offset = Vector2(0.5, 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for i in grid.size():
		if grid[i] != FREE:
			astar.set_point_solid(Vector2i(i % w, i / w), true)
	refresh(astar.region)
	water.region = astar.region
	water.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	water.update()
	for z in h:
		for x in w:
			# Marge d'une case pour que la coque ne morde pas les quais.
			var ok := grid[z * w + x] == WATER
			for q in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if at(Vector2i(x, z) + q) != WATER: ok = false
			if not ok: water.set_point_solid(Vector2i(x, z), true)

func mc(x: int, z: int) -> Vector3:
	return Vector3((x + 0.5) * M, 0, (z + 0.5) * M)

func ch(x: int, z: int) -> String:
	if z < 0 or z >= rows.size() or x < 0 or x >= rows[0].length():
		return "~"
	return rows[z][x]

func zone_of(p: Vector3) -> int:
	var best := -1
	var bd := ZONE
	for i in relays.size():
		var d: float = p.distance_to(relays[i].pos)
		if d < bd:
			bd = d
			best = i
	return best

## Une rue au hasard dans un rayon donné.
func street_near(p: Vector3, r: float) -> Vector3:
	for i in 12:
		var x := int((p.x + randf_range(-r, r)) / M)
		var z := int((p.z + randf_range(-r, r)) / M)
		if ch(x, z) in [".", "o", "c", "G"]: return mc(x, z)
	return p

func light_at(p: Vector3) -> float:
	if veiled.is_valid() and veiled.call(p):
		return 0.0
	var z := zone_of(p)
	return 0.0 if z < 0 else zone_lit[z]

# --- Grille ---------------------------------------------------------------
func cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x)), 0, w - 1), clampi(int(floor(p.z)), 0, h - 1))

func at(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return WATER
	return grid[c.y * w + c.x]

func setc(c: Vector2i, v: int) -> void:
	if c.x >= 0 and c.y >= 0 and c.x < w and c.y < h:
		grid[c.y * w + c.x] = v

func fill(x0: float, z0: float, x1: float, z1: float, v: int) -> void:
	for z in range(int(floor(z0)), int(ceil(z1))):
		for x in range(int(floor(x0)), int(ceil(x1))):
			setc(Vector2i(x, z), v)

func walkable(p: Vector3) -> bool:
	return at(Vector2i(int(floor(p.x)), int(floor(p.z)))) == FREE

func near_free(p: Vector3) -> Vector2i:
	var c := cell(p)
	if at(c) == FREE:
		return c
	var best := c
	var bd := INF
	for r in range(1, 14):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var q := c + Vector2i(dx, dz)
				if at(q) == FREE:
					var d := Vector2(q.x + 0.5, q.y + 0.5).distance_squared_to(Vector2(p.x, p.z))
					if d < bd:
						bd = d
						best = q
		if bd < INF:
			break
	return best

func near_water(p: Vector3) -> Vector2i:
	var c := cell(p)
	var best := Vector2i(-1, -1)
	var bd := INF
	for dz in range(-13, 14):
		for dx in range(-13, 14):
			var q := c + Vector2i(dx, dz)
			if water.is_in_boundsv(q) and not water.is_point_solid(q) and dx * dx + dz * dz < bd:
				bd = dx * dx + dz * dz
				best = q
	return best

## Met à jour les grilles de marche et de circulation après un changement du décor.
func refresh(r: Rect2i) -> void:
	r = r.grow(1).intersection(astar.region)
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, z)
			astar.set_point_solid(c, at(c) != FREE)

# --- Chaussées ------------------------------------------------------------
## Une case est une chaussée si elle appartient à une ligne droite d'au moins quatre cases de rue ; les impasses sont écartées.
func _network() -> void:
	var ok := func(x: int, z: int) -> bool: return not ch(x, z) in ["o", "c", "#", "A", "L", "~"]
	var all := {}
	for z in rows.size():
		for x in rows[0].length():
			if not ok.call(x, z): continue
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var n := 1
				for s in [1, -1]:
					var q: Vector2i = Vector2i(x, z) + d * s
					while ok.call(q.x, q.y):
						n += 1
						q += d * s
				if n >= 4: all[Vector2i(x, z)] = []
	while true:
		var out := []
		for q in all:
			all[q] = DIRS.filter(func(d): return all.has(q + d) and _joins(q, d) and _joins(q + d, d))
			if all[q].size() < 2: out.append(q)
		if out.is_empty(): break
		for q in out: all.erase(q)
	roads = all
	for q in roads: net.add_point(q.y * rows[0].length() + q.x, Vector2(q))
	for q in roads:
		for d in roads[q]: net.connect_points(q.y * rows[0].length() + q.x, (q.y + d.y) * rows[0].length() + q.x + d.x)

func _joins(q: Vector2i, d: Vector2i) -> bool:
	return ch(q.x, q.y) != "=" or _bridge_ns(q.x, q.y) == (d.x == 0)

func _bridge_ns(x: int, z: int) -> bool:
	return (ch(x, z - 1) != "~" and ch(x, z + 1) != "~") or (ch(x - 1, z) == "~" and ch(x + 1, z) == "~")

func macro(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / M), floori(p.z / M))

func on_road(p: Vector3) -> bool:
	return roads.has(macro(p))

func _gap(q: Vector2i, p: Vector3) -> float:
	var c := mc(q.x, q.y)
	return Vector2(maxf(0.0, absf(p.x - c.x) - M / 2.0), maxf(0.0, absf(p.z - c.z) - M / 2.0)).length()

## Case de chaussée la plus proche.
func near_road(p: Vector3) -> Vector2i:
	if on_road(p): return macro(p)
	var best := Vector2i(-1, -1)
	var bd := INF
	for q in roads:
		var g := _gap(q, p)
		if g < bd:
			bd = g
			best = q
	return best

## Passage d'une voiture dans une case, voie de droite, de la direction a vers la direction b.
func lane(q: Vector2i, a: Vector2i, b: Vector2i) -> PackedVector3Array:
	var c := mc(q.x, q.y)
	var k := 2.1 if ch(q.x, q.y) in ["R", "T", "V", "K"] else LANE   # un relais au milieu : on le contourne
	var u := Vector3(a.x, 0, a.y)
	var v := Vector3(b.x, 0, b.y)
	var ra := u.cross(Vector3.UP)
	var rb := v.cross(Vector3.UP)
	if a == b:
		if k == LANE: return PackedVector3Array([c + ra * k])
		return PackedVector3Array([c + ra * k - u * 1.8, c + ra * k + u * 1.8])
	if a == -b: return PackedVector3Array([c + ra * LANE, c + ra * 0.7 + u * 1.3, c + rb * 0.7 + u * 1.3, c + rb * LANE])
	var p := c + ra * k + rb * k
	var r := 2.0 if k == LANE else 1.2
	var out := PackedVector3Array()
	for i in 5: out.append((p - u * r).bezier_interpolate(p - u * r * 0.33, p + v * r * 0.33, p + v * r, i / 4.0))
	return out

## Trajet par les rues seulement. L'arrivée est le point de la voie le plus proche de la destination.
func road_path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var u := near_road(a)
	var v := near_road(b)
	if u.x < 0 or _gap(v, b) > 14.0: return out
	if not on_road(a):
		var c := mc(u.x, u.y)
		out = path(a, Vector3(clampf(a.x, c.x - 2, c.x + 2), 0, clampf(a.z, c.z - 2, c.z + 2)))
	var way := []
	for i in net.get_id_path(u.y * rows[0].length() + u.x, v.y * rows[0].length() + v.x): way.append(Vector2i(i % rows[0].length(), i / rows[0].length()))
	if way.is_empty(): return PackedVector3Array()
	var end := mc(v.x, v.y)
	var d: Vector2i
	if way.size() == 1:
		d = roads[v][0]
		for e in roads[v]: if (b - a).dot(Vector3(e.x, 0, e.y)) > (b - a).dot(Vector3(d.x, 0, d.y)): d = e
	else:
		d = way[1] - way[0]
		if (a - mc(u.x, u.y)).dot(Vector3(d.x, 0, d.y)) < -0.5: out.append_array(lane(u, d, d))
		for i in range(1, way.size() - 1): out.append_array(lane(way[i], way[i] - way[i - 1], way[i + 1] - way[i]))
		d = way[-1] - way[-2]
	var f := Vector3(d.x, 0, d.y)
	out.append(end + f.cross(Vector3.UP) * (2.1 if ch(v.x, v.y) in ["R", "T", "V", "K"] else LANE) + f * clampf((b - end).dot(f), -3.5, 3.5))
	return out

## Où garer un véhicule : à cheval sur le trottoir dans une rue, au milieu de la case ailleurs. [position, cap]
func park(p: Vector3) -> Array:
	var q := near_road(p)
	if macro(p) != q:
		var o := mc(q.x, q.y) - p
		return [p, atan2(-o.x, -o.z)]
	var d: Vector2i = Vector2i(1, 0) if roads[q].has(Vector2i(1, 0)) else Vector2i(0, -1)
	var f := Vector3(d.x, 0, d.y)
	return [mc(q.x, q.y) + f.cross(Vector3.UP) * 2.8, atan2(-f.x, -f.z)]

## Un véhicule passe : caisses broyées, condensateurs percutés.
func crush(p: Vector3, m: Mission) -> void:
	var c := cell(p)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var q := c + Vector2i(dx, dz)
			if crates.has(q): break_crate(q, m)

func break_crate(q: Vector2i, m: Mission) -> void:
	var k: Dictionary = crates[q]
	if k.has("barrel"):
		if k.barrel.alive: m.blow(k.barrel)
		return
	for c in k.cells:
		crates.erase(c)
		setc(c, FREE)
	refresh(Rect2i(k.cells[0], Vector2i(2, 2)))
	k.node.queue_free()
	m.sparks(Vector3(q.x + 0.5, 0.8, q.y + 0.5), Color(0.6, 0.8, 0.9), 14, 6.0)
	Sfx.at("hit", Vector3(q.x, 0, q.y))

func add_crate(c: Vector2i, node: Node3D) -> void:
	var k := {"cells": [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i(1, 1)], "node": node}
	for q in k.cells: crates[q] = k

# --- Immeubles destructibles ---------------------------------------------------
func box_dist(b: Dictionary, p: Vector3) -> float:
	var a: AABB = b.box
	return Vector2(maxf(maxf(a.position.x - p.x, p.x - a.end.x), 0.0), maxf(maxf(a.position.z - p.z, p.z - a.end.z), 0.0)).length()

## Point du mur le plus proche, un peu en avant de la façade.
func wall_point(b: Dictionary, from: Vector3) -> Vector3:
	var a: AABB = b.box.grow(0.6)
	# Façade accessible la plus proche : un mur mitoyen ou au-dessus de l'eau ne compte pas.
	var best := Vector3.INF
	for i in 10:
		var t := lerpf(0.12, 0.88, i / 9.0)
		for q in [Vector3(lerpf(a.position.x, a.end.x, t), 0, a.position.z), Vector3(lerpf(a.position.x, a.end.x, t), 0, a.end.z), Vector3(a.position.x, 0, lerpf(a.position.z, a.end.z, t)), Vector3(a.end.x, 0, lerpf(a.position.z, a.end.z, t))]:
			if walkable(q) and q.distance_to(from) < best.distance_to(from): best = q
	if best != Vector3.INF: return best
	return Vector3(clampf(from.x, a.position.x, a.end.x), 0, clampf(from.z, a.position.z, a.end.z))

func building_on(o: Vector3, n: Vector3) -> Dictionary:
	var best := {}
	var bd := INF
	for b in buildings:
		var a: AABB = b.box
		a.size.y = maxf(1.0, minf(b.cut, b.h))
		var hit = a.intersects_ray(o, n)
		if hit != null and o.distance_to(hit) < bd:
			bd = o.distance_to(hit)
			best = b
	return best

func batter(p: Vector3, r: float, bore: float, m: Mission, aimed := {}) -> void:
	# Le souffle vise le mur le plus proche ; les voisins n'en prennent qu'une part.
	var near: Dictionary = aimed
	var nd := INF
	for b in buildings:
		if aimed.is_empty() and box_dist(b, p) < nd:
			nd = box_dist(b, p)
			near = b
	for b in buildings.duplicate():
		var dd := box_dist(b, p)
		if dd > r or b.hp == INF: continue
		var before: float = b.hp
		b.hp -= bore * (1.0 - 0.5 * dd / r) * (1.0 if is_same(b, near) else 0.25)
		if b.hp <= 0.0: collapse(b, m)
		elif before > b.max * 0.6 and b.hp <= b.max * 0.6:
			b.props.append(m.smoke(wall_point(b, p) + Vector3(0, minf(b.h * 0.5, 7.0), 0), 1.3, INF))

func collapse(b: Dictionary, m: Mission) -> void:
	buildings.erase(b)
	towers.erase(b)
	for k in links.filter(func(q): return b.get("at") in q.cells):
		links.erase(k)
		signs = signs.filter(func(s): return s.node != k.node)
		for o in buildings: o.props.erase(k.node)
		b.props.erase(k.node)
		k.node.queue_free()
	if not b.get("tower", false): razed += 1
	signs = signs.filter(func(s): return not b.props.has(s.node))
	for q in b.props: q.queue_free()
	var a: AABB = b.box
	var mid := a.get_center() * Vector3(1, 0, 1)
	for q in b.parts:
		q.set_instance_shader_parameter("lit", 0.0)
		q.set_instance_shader_parameter("cut", 200.0)
		var tw: Tween = q.create_tween().set_parallel()
		tw.tween_property(q, "position:y", q.position.y - b.h - 1.0, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(q, "rotation", Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), 1.5)
		tw.chain().tween_callback(q.queue_free)
	# Gravats : abris bas et passages, là où se dressait le mur.
	var c0 := Vector2i(int(a.position.x), int(a.position.z))
	fill(a.position.x, a.position.z, a.end.x, a.end.z, FREE)
	for z in 4:
		for x in 4:
			var o := Vector3(c0.x + x * 2 + 1, 0, c0.y + z * 2 + 1)
			var low := rng.randf() < 0.42
			if low: fill(o.x - 1, o.z - 1, o.x + 1, o.z + 1, LOW)
			for i in (3 if low else 1):
				var s := Vector3(rng.randf_range(0.8, 2.0), rng.randf_range(0.5, 1.3), rng.randf_range(0.7, 1.8)) * (1.0 if low else 0.35)
				var k := box(s, mats.plain if rng.randf() < 0.75 else mats.iron, o + Vector3(rng.randf_range(-0.5, 0.5), s.y * 0.3, rng.randf_range(-0.5, 0.5)))
				k.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
	refresh(Rect2i(c0, Vector2i(8, 8)))
	# Braises et fumée : la ruine reste lisible dans la nuit.
	for i in 2:
		var l := OmniLight3D.new()
		l.position = Vector3(c0.x + 2 + i * 4, 1.6, c0.y + 6 - i * 4)
		l.light_color = Color(1.0, 0.42, 0.14)
		l.omni_range = 7.5
		l.light_energy = 2.6
		add_child(l)
	m.smoke(mid + Vector3(0, 0.8, 0), 2.2, 40.0)
	var row: String = rows[c0.y / M]
	rows[c0.y / M] = row.substr(0, c0.x / M) + "%" + row.substr(c0.x / M + 1)
	m.on_collapse(b, mid)

func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var ids := astar.get_id_path(near_free(a), near_free(b), true)
	var pts: Array[Vector3] = []
	for i in ids:
		pts.append(Vector3(i.x + 0.5, 0, i.y + 0.5))
	# Lissage : on saute les points tant que la ligne droite est praticable.
	var k := 0
	while k < pts.size() - 1:
		var j := mini(pts.size() - 1, k + 14)
		while j > k + 1 and not _clear_walk(pts[k], pts[j]):
			j -= 1
		out.append(pts[j])
		k = j
	return out

func _clear_walk(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var n := int(ceil(d.length() / 0.35))
	var side := Vector3(-d.z, 0, d.x).normalized() * 0.35
	for i in n + 1:
		var p := a + d * (float(i) / maxf(n, 1))
		if not walkable(p + side) or not walkable(p - side):
			return false
	return true

func los(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	d.y = 0
	var n := int(ceil(d.length() / 0.45))
	for i in range(1, n):
		if at(cell(a + d * (float(i) / n))) == HIGH:
			return false
	return true

func cover(target: Vector3, from: Vector3) -> bool:
	var d := (from - target)
	d.y = 0
	if d.length() < 2.5:
		return false
	d = d.normalized()
	return at(cell(target + d)) == LOW or at(cell(target + d * 1.7)) == LOW

# --- Construction -----------------------------------------------------------
func _std(col: Color, rough := 0.7, metal := 0.0, em := Color.BLACK, ee := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if em != Color.BLACK:
		m.emission_enabled = true
		m.emission = em
		m.emission_energy_multiplier = ee
	return m

func _materials() -> void:
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	nt.width = 512
	nt.height = 512
	nt.noise = FastNoiseLite.new()
	nt.noise.frequency = 0.008
	_noise = nt
	var gs: Shader = load("res://shaders/ground.gdshader")
	for k in [["road", "tex_road", 7.0, 0.95], ["mark", "tex_road", 7.0, 4.2], ["kerb", "tex_ground", 5.0, 2.6], ["sett", "tex_ground", 5.0, 0.95], ["crate", "tex_metal", 3.0, 0.42]]:
		var m := ShaderMaterial.new()
		m.shader = gs
		var own: String = {"road": "zvoie%d", "sett": "zsol%d"}.get(k[0], "")
		if own != "": own = "arch/" + own % id.isle
		m.set_shader_parameter("tex", G.img(own) if own != "" else G.img(k[1]))
		m.set_shader_parameter("noise", nt)
		m.set_shader_parameter("nrm", G.img(own + "_n") if own != "" else G.img("arch/%s_n" % {"road": "road", "mark": "road", "kerb": "ground", "sett": "ground", "crate": "metal"}[k[0]]))
		m.set_shader_parameter("scale", k[2] if own == "" else id.echelle[0 if k[0] == "road" else 1])
		m.set_shader_parameter("bright", k[3])
		m.set_shader_parameter("tint", id.sol if own != "" else (id.bord if k[0] == "kerb" else Color.WHITE))
		m.set_shader_parameter("wet", 0.0 if k[0] == "crate" else 1.0)
		mats[k[0]] = m
	for k in [["wall", Color(0.95, 1.0, 1.0), 1.0], ["plain", Color(0.8, 0.86, 0.88), 0.0], ["white", Color(2.4, 2.5, 2.6), 1.0]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/building.gdshader")
		m.set_shader_parameter("wall", G.img("tex_wall"))
		m.set_shader_parameter("tint", k[1])
		m.set_shader_parameter("windows", k[2])
		mats[k[0]] = m
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("deep", id.mer)
	mats.water = wm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sign.gdshader")
	sm.set_shader_parameter("atlas", G.img("arch/zsgn%d" % id.isle))
	mats.sign = sm
	var am := ShaderMaterial.new()
	am.shader = sm.shader
	am.set_shader_parameter("atlas", G.img("ads"))
	mats.ad = am
	for k in [["neon0", id.neon[0]], ["neon1", id.neon[1]], ["neon2", id.neon[2]]]:
		mats[k[0]] = _std(Color.BLACK, 0.4, 0.0, k[1], 3.0)
	mats.beacon = _std(Color.BLACK, 0.4, 0.0, Color(1.0, 0.08, 0.05), 6.0)
	mats.iron = _std(Color(0.05, 0.075, 0.085), 0.45, 0.7)
	mats.brass = _std(Color(0.5, 0.33, 0.13), 0.35, 0.85)
	mats.barrel = _std(Color(0.55, 0.16, 0.09), 0.45, 0.4)
	mats.hot = _std(Color(0.1, 0.05, 0.02), 0.5, 0.0, Color(1.0, 0.35, 0.12), 2.2)

## Matière d'immeuble : numéros des images de assets/img/arch (façade 0 à 17, rez-de-chaussée et toit 0 à 8).
func facade(f: int, s: int, r: int) -> ShaderMaterial:
	var k := "fac%d_%d_%d" % [f, s, r]
	if mats.has(k): return mats[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/facade.gdshader")
	for e in [["fac", "fac%d" % f], ["shop", "shop%d" % s], ["roof", "roof%d" % r], ["hvac", "hvac"]]:
		m.set_shader_parameter(e[0], G.img("arch/" + e[1]))
		m.set_shader_parameter(e[0] + "_n", G.img("arch/" + e[1] + "_n"))
	m.set_shader_parameter("trim", G.img("tex_wall"))
	m.set_shader_parameter("trim_n", G.img("arch/wall_n"))
	m.set_shader_parameter("rooms", G.img("arch/rooms"))
	m.set_shader_parameter("noise", _noise)
	m.set_shader_parameter("has_shop", 0.0 if f == 7 else 1.0)
	m.set_shader_parameter("bright", Bati.BRIGHT[f])
	m.set_shader_parameter("tint", id.mur if f != 7 else Color.WHITE)
	mats[k] = m
	return m

## Corniches, parapets et machinerie d'un immeuble, réunis en un seul maillage. l : [taille, centre, machinerie ?]
func _trim(l: Array, mat: Material, p: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in l:
		var hs: Vector3 = e[0] / 2.0
		for n in [Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN]:
			var up := Vector3.FORWARD if n.y != 0.0 else Vector3.UP
			var rt: Vector3 = up.cross(n)
			var v := []
			for q in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				v.append([(n + rt * q.x + up * q.y) * hs + e[1], Vector2((q.x + 1.0) * 0.25 + (0.0 if n.y > 0.0 else 0.5), (1.0 - q.y) * 0.5)])
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_color(Color(0, 1, 0) if e[2] else Color(0, 0, 0))
				st.set_uv(v[i][1])
				st.add_vertex(v[i][0])
	return _mesh(st.commit(), mat, p)

func _rim(l: Array, c: Vector3, s: float) -> void:
	for d in [-1.0, 1.0]:
		l.append([Vector3(s + 0.3, 0.75, 0.3), c + Vector3(0, 0.3, d * s / 2.0), false])
		l.append([Vector3(0.3, 0.75, s - 0.3), c + Vector3(d * s / 2.0, 0.3, 0), false])

func _mesh(m: Mesh, mat: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.position = pos
	parent.add_child(i)
	return i

func box(s: Vector3, mat: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	return _mesh(b, mat, pos, parent)

func cyl(r0: float, r1: float, ht: float, mat: Material, pos: Vector3, parent: Node3D = self, seg := 14) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = ht
	c.radial_segments = seg
	c.rings = 1
	return _mesh(c, mat, pos, parent)

func _tile(kind: String, size: Vector3, pos: Vector3) -> void:
	var k := kind + str(size)
	if not _mm.has(k):
		_mm[k] = {"mat": mats[kind], "size": size, "pos": []}
	_mm[k].pos.append(pos)

func _flush_multimeshes() -> void:
	for k in _mm:
		var e: Dictionary = _mm[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var b := BoxMesh.new()
		b.size = e.size
		mm.mesh = b
		mm.instance_count = e.pos.size()
		for i in e.pos.size():
			mm.set_instance_transform(i, Transform3D(Basis(), e.pos[i]))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = e.mat
		add_child(n)

func _macro(x: int, z: int, c: String) -> void:
	var p := mc(x, z)
	var x0 := float(x * M)
	var z0 := float(z * M)
	if c == "~":
		fill(x0, z0, x0 + M, z0 + M, WATER)
		if rng.randf() < 0.13 and x > 0 and z > 0 and x < rows[0].length() - 1 and z < rows.size() - 1:
			_boat(p)
		return
	if c == "=":
		_bridge(x, z, p, x0, z0)
		return
	_tile("road" if roads.has(Vector2i(x, z)) else "sett", Vector3(M, 3, M), p + Vector3(0, -1.5, 0))
	if c in ["#", "A"]:
		_building(x, z, p, c == "A")
		return
	if c == "L":
		_lighthouse(p)
		return
	streets.append(p)
	# Trottoirs et marquage des chaussées
	if roads.has(Vector2i(x, z)): _street(Vector2i(x, z), p)
	if ((x + z) % 2 == 0 or c in ["o", "R"]) and not (roads.has(Vector2i(x, z)) and c in ["R", "T", "V", "K"]):
		_lamp(p + Vector3(-3.4, 0, -3.4))
	match c:
		"S": start = p
		"X":
			exit_pos = p
			_boat(p + _water_dir(x, z) * 7.0)
		"P": captive = p
		"C", "U", "F": garage.append({"kind": {"C": "berline", "U": "fourgon", "F": "glisseur"}[c], "pos": p})
		"Y": spawns.append({"kind": "rhino", "pos": p})
		"W": spawns.append({"kind": "convoy", "pos": p})
		"I": engineers.append(p)
		"N": docks.append(p + _water_dir(x, z) * 7.0)
		"V", "K":
			fill(p.x - 1, p.z - 1, p.x + 1, p.z + 1, LOW)
			var sp := prop("pile" if c == "V" else "baril", 1.12 if c == "V" else 1.9, p)
			var vl := OmniLight3D.new()
			vl.position = p + Vector3(0, 3, 0)
			vl.light_color = Color(1.0, 0.8, 0.35) if c == "V" else Color(1.0, 0.35, 0.12)
			vl.omni_range = 8.0
			vl.light_energy = 2.2
			add_child(vl)
			(vaults if c == "V" else kilns).append({"pos": p, "on": false, "prog": 0.0, "spr": sp, "light": vl})
		"T": terminals.append(_terminal(p))
		"R": _relay(p)
		"G":
			for i in 3:
				spawns.append({"kind": "guard", "pos": p + Vector3([-2, 2, 0][i], 0, [0, 0, 2.5][i])})
		"H":
			spawns.append({"kind": "heavy", "pos": p})
			spawns.append({"kind": "guard", "pos": p + Vector3(2, 0, 1)})
		"D":
			spawns.append({"kind": "drone", "pos": p})
			spawns.append({"kind": "drone", "pos": p + Vector3(3, 0, 2)})
		"B": spawns.append({"kind": "boss", "pos": p})
		"c":
			_container(p + Vector3(-1.5, 0, -2), 0)
			if rng.randf() < 0.7:
				_container(p + Vector3(1.5, 0, 2), 1)
	if c in [".", "o", "G"]:
		var n := rng.randi_range(0, 2) if c != "o" else rng.randi_range(1, 3)
		if roads.has(Vector2i(x, z)): _kerb(Vector2i(x, z), n)
		else:
			for i in n:
				_crate(Vector3(x0 + rng.randi_range(2, 5), 0, z0 + rng.randi_range(2, 5)))
			if rng.randf() < 0.28:
				_barrel(Vector3(x0 + 6.5, 0, z0 + 1.5))

## Trottoirs, bordures, axe pointillé et passages piétons d'une case de chaussée.
func _street(q: Vector2i, p: Vector3) -> void:
	var l: Array = roads[q]
	for d in DIRS:
		var v := Vector3(d.x, 0, d.y)
		var r := v.cross(Vector3.UP).abs()
		if not l.has(d):
			_tile("sett", v.abs() * 1.5 + r * M + Vector3(0, 0.24, 0), p + v * 3.25)
			_tile("kerb", v.abs() * 0.2 + r * M + Vector3(0, 0.27, 0), p + v * 2.5)
		elif roads.get(q + d, []).size() > 2 and l.size() == 2 and (q.x * 7 + q.y * 3) % 2 == 0:
			for i in 5: _tile("mark", v.abs() * 1.5 + r * 0.45 + Vector3(0, 0.06, 0), p + v * 2.9 + r * (i - 2) * 0.95)
		elif roads.get(q + d, []).size() > 2 and l.size() == 2:
			_tile("mark", v.abs() * 0.3 + r * 2.2 + Vector3(0, 0.06, 0), p + v * 3.5 + v.cross(Vector3.UP) * LANE)
	# Angles des carrefours
	for a in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		if l.has(Vector2i(a.x, 0)) and l.has(Vector2i(0, a.y)): _tile("sett", Vector3(1.5, 0.24, 1.5), p + Vector3(a.x, 0, a.y) * 3.25)
	_axis(q, p)

func _axis(q: Vector2i, p: Vector3) -> void:
	var l: Array = roads[q]
	if l.size() != 2 or l[0] != -l[1] or ch(q.x, q.y) in ["R", "T", "V", "K"]: return
	var v := Vector3(l[0].x, 0, l[0].y)
	for s in [-2.0, 2.0]:
		if roads.get(q + l[0] * int(signf(s)), []).size() > 2: continue
		_tile("mark", v.abs() * 2.0 + v.cross(Vector3.UP).abs() * 0.13 + Vector3(0, 0.06, 0), p + v * s * 0.95)

## Rue dégagée : caisses et barils rangés contre les murs, sur le trottoir.
func _kerb(q: Vector2i, n: int) -> void:
	var sides := DIRS.filter(func(d): return not roads[q].has(d))
	if sides.is_empty(): return
	var o := Vector2i(q.x * M, q.y * M)
	var spot := func(d: Vector2i, t: int) -> Vector2i: return o + (Vector2i(M - 1 if d.x > 0 else 0, t) if d.x != 0 else Vector2i(t, M - 1 if d.y > 0 else 0))
	for i in n:
		var d: Vector2i = sides[rng.randi() % sides.size()]
		var t := rng.randi_range(1, 5)
		var a: Vector2i = spot.call(d, t)
		var b: Vector2i = spot.call(d, t + 1)
		if at(a) != FREE or at(b) != FREE: continue
		setc(a, LOW)
		setc(b, LOW)
		var g := Node3D.new()
		g.position = Vector3(a.x + b.x + 1, 0.24, a.y + b.y + 1) / 2.0
		add_child(g)
		var h := Vector3(b.x - a.x, 0, b.y - a.y) / 2.0
		for e in [-h, h]: _turned(prop("caisse", 0.53, e, g))
		if rng.randf() < 0.45: _turned(prop("caisse", 0.5, h * rng.randf_range(-0.8, 0.8) + Vector3(0, 0.65, 0), g))
		var k := {"cells": [a, b], "node": g}
		crates[a] = k
		crates[b] = k
	if rng.randf() < 0.28:
		var c: Vector2i = spot.call(sides[rng.randi() % sides.size()], 6)
		_barrel(Vector3(c.x + 0.5, 0, c.y + 0.5), 0.12)

func _water_dir(x: int, z: int) -> Vector3:
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if ch(x + d.x, z + d.y) == "~":
			return Vector3(d.x, 0, d.y)
	return Vector3.RIGHT

func _bridge(x: int, z: int, p: Vector3, x0: float, z0: float) -> void:
	var ns := _bridge_ns(x, z)
	var car := roads.has(Vector2i(x, z))
	var hw := 3 if car else 2       # pont routier à deux voies, ou passerelle
	var kind := "road" if car else "sett"
	if car: _axis(Vector2i(x, z), p)
	fill(x0, z0, x0 + M, z0 + M, WATER)
	if ns:
		fill(x0 + 4 - hw, z0, x0 + 4 + hw, z0 + M, FREE)
		_tile(kind, Vector3(hw * 2, 0.5, M), p + Vector3(0, -0.25, 0))
	else:
		fill(x0, z0 + 4 - hw, x0 + M, z0 + 4 + hw, FREE)
		_tile(kind, Vector3(M, 0.5, hw * 2), p + Vector3(0, -0.25, 0))
	for s in [-1, 1]:
		var a := box(Vector3(0.12, 0.1, M) if ns else Vector3(M, 0.1, 0.12), mats.brass, p + (Vector3(s * hw, 0.95, 0) if ns else Vector3(0, 0.95, s * hw)))
		a.name = "rail"
		for i in 5:
			var t := (i - 2) * 1.9
			box(Vector3(0.08, 0.95, 0.08), mats.iron, p + (Vector3(s * hw, 0.47, t) if ns else Vector3(t, 0.47, s * hw)))

func _building(x: int, z: int, p: Vector3, tower := false) -> void:
	fill(x * M, z * M, (x + 1) * M, (z + 1) * M, HIGH)
	var ht := 17.0 if tower else rng.randf_range(10.0, 26.0)
	var raw := ht
	if not tower: ht = remap(ht, 10.0, 26.0, id.ht[0], id.ht[1])
	var forme: String = "tour" if tower else marks.get(Vector2i(x, z), id.forme)
	ht = 3.6 + 2.9 * roundf((ht - 3.6) / 2.9)      # étages entiers
	var sd := rng.randf()
	var mat := facade(7 if tower else id.fac[deco.randi() % id.fac.size()], id.shop[deco.randi() % id.shop.size()], id.roof[deco.randi() % id.roof.size()])
	var trims := [[Vector3(M + 0.36, 0.22, M + 0.36), Vector3(0, 3.6, 0), false]]
	if forme in Bati.NUS: trims.clear()
	elif forme in Bati.PLATS: _rim(trims, Vector3(0, ht, 0), M)
	var parts := [box(Vector3(M, ht, M), mat, p + Vector3(0, ht / 2, 0))]
	var props := []
	var top := ht
	if tower:
		# Antenne du Ténor : mât, couronnes rouges, faisceau.
		props.append(cyl(0.25, 0.7, 12.0, mats.iron, p + Vector3(0, ht + 6.0, 0)))
		for i in 3: props.append(cyl(1.9 - i * 0.5, 1.9 - i * 0.5, 0.18, mats.beacon, p + Vector3(0, ht + 3.0 + i * 3.0, 0), self, 24))
		for sx in [-1, 1]:
			for sz in [-1, 1]: props.append(box(Vector3(0.14, ht, 0.14), mats.beacon, p + Vector3(sx * 4.05, ht / 2, sz * 4.05)))
		var tl := OmniLight3D.new()
		tl.position = p + Vector3(0, 5.0, 5.5)
		tl.light_color = Color(1.0, 0.12, 0.08)
		tl.omni_range = 14.0
		tl.light_energy = 4.0
		add_child(tl)
		props.append(tl)
	elif rng.randf() < 0.45:
		var s := 6.0 if rng.randf_range(4.5, 6.4) > 5.2 else 4.0
		var h2 := 2.9 * roundf(rng.randf_range(3.0, 7.0) / 2.9)
		var off := Vector3(rng.randf_range(-0.7, 0.7), 0, rng.randf_range(-0.7, 0.7))
		# Retrait calé sur la trame de 2 m des fenêtres.
		off = Vector3(signf(off.x), 0, signf(off.z)) * (1.0 if s > 5.0 else 2.0)
		if forme in ["tour", "ivoire"]:
			_rim(trims, off + Vector3(0, ht + h2, 0), s)
			parts.append(box(Vector3(s, h2, s), mat, p + off + Vector3(0, ht + h2 / 2, 0)))
			top += h2
	else:
		if rng.randf() < 0.6 and forme == "hangar":
			props.append(cyl(0.05, 1.25, 0.9, mats.iron, p + Vector3(1.6, ht + 3.0, 1.2)))
			props.append(cyl(1.1, 1.1, 2.2, mats.brass, p + Vector3(1.6, ht + 1.5, 1.2)))
		for i in rng.randi_range(1, 3):
			var vent := Vector3(rng.randf_range(-3, 0), ht + 0.6, rng.randf_range(-2.8, 2.8))
			if forme in ["hangar", "caserne"]: trims.append([Vector3(1.7, 1.2, 1.7), vent, true])
	if not tower: top = maxf(top, Bati.raise(self, forme, Vector2i(x, z), p, ht, mat, parts, props))
	var plain: bool = forme == id.forme or tower
	if rng.randf() < 0.5 and forme in ["tour", "hangar", "caserne", "monument"]:
		props.append(cyl(0.03, 0.06, 5.0, mats.iron, p + Vector3(-2, top + 2.0, -2), self, 6))
	# Arête verticale au néon, balise de toit et panneau holographique
	if rng.randf() < 0.4:
		var cx := M / 2.0 + 0.04
		var nx := cx if rng.randf() < 0.5 else -cx
		var nz := cx if rng.randf() < 0.5 else -cx
		var nn := rng.randi_range(0, 2)
		if plain: props.append(box(Vector3(0.12, ht * 0.7, 0.12), mats["neon%d" % nn], p + Vector3(nx, ht * 0.6, nz)))
	if raw > 18.0 and ht > 14.0 and plain:
		props.append(box(Vector3(0.25, 0.25, 0.25), mats.beacon, p + Vector3(3.6, top + 0.4, 3.6)))
	if raw > 13.0:
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			if tower or ch(x + d.x, z + d.y) in ["#", "L", "A"] or rng.randf() > 0.45:
				continue
			var ac := float(rng.randi_range(0, 7))
			if not id.ads or not plain: break
			var aq := QuadMesh.new()
			aq.size = Vector2(5.0, 5.0)
			var ad := _mesh(aq, mats.ad, p + Vector3(d.x, 0, d.y) * (M / 2.0 + 0.5) + Vector3(0, ht * 0.68, 0))
			ad.rotation.y = atan2(d.x, d.y)
			ad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ad.set_instance_shader_parameter("cell", ac)
			ad.set_instance_shader_parameter("lit", 0.25)
			props.append(ad)
			break
	if not trims.is_empty(): parts.append(_trim(trims, mat, p))
	for q in parts:
		q.set_instance_shader_parameter("seed", sd)
		q.set_instance_shader_parameter("org", q.position)
	var zone := zone_of(p)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var o := ch(x + d.x, z + d.y)
		if tower or o in ["#", "~", "L", "A"]:
			continue
		var dir := Vector3(d.x, 0, d.y)
		if rng.randf() < 0.62:
			var q := QuadMesh.new()
			q.size = Vector2(2.3, 2.3)
			var s := _mesh(q, mats.sign, p + dir * (M / 2.0 + 0.27) + Vector3(d.y, 0, d.x) * rng.randf_range(-2, 2) + Vector3(0, 3.9, 0))
			s.rotation.y = atan2(d.x, d.y)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.set_instance_shader_parameter("cell", float(rng.randi_range(0, 7)))
			if plain: signs.append({"node": s, "zone": zone})
			else: s.queue_free()
			if rng.randf() < 0.45 and plain:
				var nl := OmniLight3D.new()
				nl.position = s.position + dir * 1.2
				nl.light_color = id.neon.pick_random()
				nl.omni_range = 7.0
				nl.light_energy = 1.8
				add_child(nl)
				props.append(nl)
			if plain: props.append(s)
		if rng.randf() < 0.55 and plain:   # auvent
			props.append(box(Vector3(1.0, 0.1, 4.0) if d.x != 0 else Vector3(4.0, 0.1, 1.0), mats.crate, p + dir * (M / 2.0 + 0.5) + Vector3(0, 2.75, 0)))
	buildings.append({"box": AABB(p + Vector3(-M / 2.0, 0, -M / 2.0), Vector3(M, top, M)), "parts": parts, "props": props, "cut": 60.0, "zone": zone, "h": top, "at": Vector2i(x, z), "hp": 420.0 + ht * 10.0, "max": 420.0 + ht * 10.0, "tower": tower})
	if tower: towers.append(buildings[-1])

func _lighthouse(p: Vector3) -> void:
	fill(p.x - 4, p.z - 4, p.x + 4, p.z + 4, HIGH)
	var parts := [cyl(3.1, 4.0, 14, mats.white, p + Vector3(0, 7, 0), self, 32), cyl(2.0, 3.0, 20, mats.white, p + Vector3(0, 24, 0), self, 32)]
	var props := [cyl(3.4, 2.6, 1.0, mats.brass, p + Vector3(0, 34.4, 0), self, 32),
		cyl(1.6, 1.6, 3.0, _std(Color.WHITE, 0.2, 0.0, Color(0.75, 0.92, 1.0), 6.0), p + Vector3(0, 36.4, 0), self, 24),
		cyl(0.1, 2.4, 2.0, mats.brass, p + Vector3(0, 38.9, 0), self, 32)]
	for s in [0.0, PI]:
		var l := SpotLight3D.new()
		l.position = p + Vector3(0, 36, 0)
		l.rotation = Vector3(-0.42, s, 0)
		l.light_color = Color(0.75, 0.92, 1.0)
		l.light_energy = 30.0
		l.light_volumetric_fog_energy = 5.0
		l.spot_range = 110.0
		l.spot_angle = 7.0
		add_child(l)
		l.add_to_group("beam")
	buildings.append({"box": AABB(p + Vector3(-4, 0, -4), Vector3(8, 34, 8)), "parts": parts, "props": props, "cut": 60.0, "zone": zone_of(p), "h": 40.0, "hp": INF, "max": INF})

func prop(k: String, size: float, p: Vector3, parent: Node3D = self) -> Prop:
	var s := Prop.make(k, size)
	s.position = p
	parent.add_child(s)
	return s

## Quart de tour au hasard et léger désordre.
func _turned(s: Prop) -> Prop:
	s.rotation.y = deco.randi_range(0, 3) * PI / 2 + deco.randf_range(-0.07, 0.07)
	return s

func _lamp(p: Vector3) -> void:
	if at(cell(p)) != FREE:
		return
	setc(cell(p), LOW)
	var s := prop("lampadaire", 1.0, p + Vector3(0, 0.12 if on_road(p) else 0.0, 0))
	s.layers = 4     # sa propre ampoule ne le brûle pas
	s.set_instance_shader_parameter("power", 0.0)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 4.1, 0)
	l.light_cull_mask = ~4
	l.light_color = id.lamp
	l.omni_range = 11.5
	l.omni_attenuation = 1.2
	l.light_energy = 0.0
	l.light_volumetric_fog_energy = 1.3
	add_child(l)
	lamps.append({"light": l, "spr": s, "zone": zone_of(p), "pos": p})

func _crate(p: Vector3) -> void:
	var c := cell(p)
	for dz in 2:
		for dx in 2:
			if at(c + Vector2i(dx, dz)) != FREE:
				return
	fill(c.x, c.y, c.x + 2, c.y + 2, LOW)
	var stack := rng.randf() < 0.35
	add_crate(c, _turned(prop("pile" if stack else "caisse", 1.0, Vector3(c.x + 1, 0, c.y + 1))))

func _container(p: Vector3, i: int) -> void:
	fill(p.x - 2.5, p.z - 1.0, p.x + 2.5, p.z + 1.0, HIGH)
	Bati.yard(self, p, i)

func _barrel(p: Vector3, y := 0.0) -> void:
	var c := cell(p)
	if at(c) != FREE:
		return
	setc(c, LOW)
	var o := Vector3(c.x + 0.5, 0, c.y + 0.5)
	barrels.append({"pos": o, "node": _turned(prop("baril", 0.95, o + Vector3(0, y, 0))), "cell": c, "alive": true})
	crates[c] = {"barrel": barrels[-1]}

func _relay(p: Vector3) -> void:
	var r: Dictionary
	for q in relays:
		if q.pos == p:
			r = q
	fill(p.x - 1, p.z - 1, p.x + 1, p.z + 1, LOW)
	var n := Node3D.new()
	n.position = p
	add_child(n)
	r.spr = prop("relais", 1.0, Vector3.ZERO, n)
	r.light = OmniLight3D.new()
	r.light.position = Vector3(0, 3.6, 0)
	r.light.light_color = Color(1.0, 0.6, 0.25)
	r.light.omni_range = 7.0
	r.light.light_energy = 0.7
	n.add_child(r.light)
	r.node = n

func _terminal(p: Vector3) -> Dictionary:
	fill(p.x - 1, p.z - 1, p.x + 1, p.z + 1, LOW)
	var s := prop("console", 1.0, p)
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 2.6, 0)
	l.light_color = Color(0.25, 0.9, 0.85)
	l.omni_range = 8
	l.light_energy = 1.6
	add_child(l)
	return {"pos": p, "on": false, "prog": 0.0, "spr": s, "light": l}

## Cap où la coque, amarrée en p, reste entièrement sur l'eau. from : cap de départ, gardé s'il convient.
func berth(p: Vector3, from := 0.0) -> float:
	var best := from
	var low := 99
	for i in 8:
		var a := from + i * PI / 4
		var f := Vector3(sin(a), 0, cos(a))
		var n := 0
		for l: float in [-3.4, -1.7, 0.0, 1.7, 3.4]:
			for s: float in [-1.3, 1.3]:
				var q := p + f * l + Vector3(f.z, 0, -f.x) * s
				if ch(floori(q.x / M), floori(q.z / M)) != "~": n += 1
		if n < low:
			low = n
			best = a
	return best

func _boat(p: Vector3) -> void:
	var s := prop("barque", 0.85, p + Vector3(0, -1.0, 0))
	s.rotation.y = berth(p, (0.0 if rng.randf() < 0.5 else PI) + (PI / 2 if deco.randf() < 0.5 else 0.0))
	s.add_to_group("boat")

func _railings() -> void:
	for z in rows.size():
		for x in rows[0].length():
			if ch(x, z) in ["~", "=", "X"]:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if ch(x + d.x, z + d.y) != "~" or ch(x, z) in ["#", "A"]:
					continue
				var p := mc(x, z) + Vector3(d.x, 0, d.y) * (M / 2.0 - 0.15)
				_tile_rail(p, d.x != 0)

func _tile_rail(p: Vector3, along_z: bool) -> void:
	_tile("iron", Vector3(0.07, 0.07, M) if along_z else Vector3(M, 0.07, 0.07), p + Vector3(0, 0.9, 0))
	for i in 4:
		var t := (i - 1.5) * 2.0
		_tile("iron", Vector3(0.16, 0.9, 0.16), p + (Vector3(0, 0.45, t) if along_z else Vector3(t, 0.45, 0)))

func _skyline() -> void:
	for i in 130:
		var a := rng.randf() * TAU
		# Au-delà du bord de la carte, quel que soit l'angle.
		var r := maxf(w, h) / 2.0 / maxf(absf(cos(a)), absf(sin(a))) + rng.randf_range(45, 150)
		var ht := rng.randf_range(25, 95)
		var s := rng.randf_range(9, 20)
		var sz := Vector3(snappedf(s, 4.0), ht, snappedf(s * rng.randf_range(0.7, 1.3), 4.0))
		var b := box(sz, facade(id.fac[i % id.fac.size()], id.shop[i % id.shop.size()], id.roof[0]), Vector3(snappedf(w / 2.0 + cos(a) * r, 2.0), ht / 2 - 2, snappedf(h / 2.0 + sin(a) * r, 2.0)))
		b.set_instance_shader_parameter("org", b.position)
		b.set_instance_shader_parameter("seed", rng.randf())
		b.add_to_group("skyline")
		b.set_instance_shader_parameter("lit", rng.randf_range(0.05, 0.3))
