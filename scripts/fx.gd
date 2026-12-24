class_name Fx
extends Node3D
## Effets de tir, d'impact et d'explosion. Chaque effet superpose des couches courtes : éclat, flamme, étincelles, fumée, lumière.
## Techniques étudiées dans des sources libres (voir LISEZMOI) ; code et réglages propres au jeu.

const MAX_SCORCH := 26
static var _m := {}
static var _strip: ArrayMesh
static var _quad: QuadMesh
var burns: Array[Decal] = []

# --- Matières partagées --------------------------------------------------------
static func mat(k: String) -> ShaderMaterial:
	if not _m.has(k):
		var q := ShaderMaterial.new()
		var p: Array = {
			"feu": ["puff", {"heat_life": 0.46, "opacity": 0.8, "smoke": Color(0.26, 0.25, 0.26)}],
			"jet": ["puff", {"heat_life": 1.0, "opacity": 0.35, "gain": 0.85, "smoke": Color(0.10, 0.09, 0.09)}],
			"fumee": ["puff", {"opacity": 0.55}],
			"noire": ["puff", {"opacity": 0.6, "smoke": Color(0.27, 0.27, 0.30)}],
			"poussiere": ["puff", {"opacity": 0.42, "smoke": Color(0.30, 0.29, 0.28)}],
			"etincelle": ["spark", {}],
			"braise": ["spark", {"len": 0.09, "wid": 0.06}],
			"trait": ["ribbon", {"mode": 0}], "rayon": ["ribbon", {"mode": 1}], "arc": ["ribbon", {"mode": 2}],
			"vapeur": ["ribbon", {"mode": 3}], "langue": ["ribbon", {"mode": 4}],
			"eclat": ["star", {}], "onde": ["ring", {}]}[k]
		q.shader = load("res://shaders/fx_%s.gdshader" % p[0])
		for n in p[1]: q.set_shader_parameter(n, p[1][n])
		if p[0] in ["puff", "ribbon", "ring"]: q.set_shader_parameter("noise", load("res://assets/fx/noise.png"))
		q.render_priority = {"feu": 2, "jet": 2, "noire": -1, "poussiere": -1}.get(k, 1)
		_m[k] = q
	return _m[k]

static func quad() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE * 2.0
	return _quad

static func ribbon(pts: PackedVector3Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector2Array()
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		for s in 2:
			v.append(pts[i])
			n.append(d)
			t.append(Vector2(float(i) / (pts.size() - 1), s))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = t
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	return m

# --- Briques -------------------------------------------------------------------
## Pose un maillage dont l'âge va de 0 à 1 en t secondes, puis disparaît.
func _live(me: Mesh, k: String, t: float, col: Color, par := {}, wait := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = me
	i.material_override = mat(k)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.extra_cull_margin = 3.0
	add_child(i)
	i.set_instance_shader_parameter("tint", col)
	i.set_instance_shader_parameter("age", 0.0)
	i.set_instance_shader_parameter("seed", randf())
	for n in par: i.set_instance_shader_parameter(n, par[n])
	var tw := i.create_tween()
	if wait > 0.0:
		i.visible = false
		tw.tween_interval(wait)
		tw.tween_callback(func(): i.visible = true)
	tw.tween_method(func(a: float): i.set_instance_shader_parameter("age", a), 0.0, 1.0, t)
	tw.tween_callback(i.queue_free)
	return i

func line(k: String, a: Vector3, b: Vector3, col: Color, w: float, t: float, span := -1.0) -> void:
	var dd := a.distance_to(b)
	if dd < 0.3: return
	if _strip == null:
		var p := PackedVector3Array()
		for i in 9: p.append(Vector3(0, 0, i / 8.0))
		_strip = ribbon(p)
	var i := _live(_strip, k, t, col, {"wid": w, "span": dd if span < 0.0 else clampf(span / dd, 0.05, 0.9)})
	var z := (b - a) / dd
	var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
	i.transform = Transform3D(Basis(x, z.cross(x), z * dd), a)

func light(p: Vector3, col: Color, e: float, t := 0.07, r := 6.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = r
	add_child(l)
	l.position = p
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, t).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(l.queue_free)

func star(p: Vector3, col: Color, sz: float, t := 0.07, points := 5.0) -> void:
	var i := _live(quad(), "eclat", t, col, {"points": points})
	i.position = p
	i.scale = Vector3.ONE * sz

func ring(p: Vector3, r: float, col: Color, t := 0.5) -> void:
	var i := _live(quad(), "onde", t, col)
	i.position = p + Vector3(0, 0.12, 0)
	i.rotation.x = -PI / 2
	i.scale = Vector3.ONE * r

## Particules à usage unique. v : vitesse, dirigée selon dir avec l'ouverture spread.
func burst(k: String, p: Vector3, n: int, life: float, dir: Vector3, spread: float, v: float, g: float, sz := Vector2.ONE, damp := 0.0) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.emitting = false
	c.amount = maxi(n, 1)
	c.one_shot = true
	c.explosiveness = 0.96
	c.lifetime = life
	c.lifetime_randomness = 0.35
	c.direction = dir if dir.length() > 0.01 else Vector3.UP
	c.spread = spread
	c.initial_velocity_min = v * 0.2
	c.initial_velocity_max = v
	c.gravity = Vector3(0, g, 0)
	c.damping_min = damp * 0.7
	c.damping_max = damp
	c.anim_offset_max = 1.0
	c.scale_amount_min = sz.x
	c.scale_amount_max = sz.y
	c.mesh = quad()
	c.material_override = mat(k)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if k in ["etincelle", "braise"]: c.particle_flag_align_y = true
	add_child(c)
	c.position = p
	c.finished.connect(c.queue_free)
	c.emitting = true
	return c

static var _curves := {}
static func grow(from: float) -> Curve:
	if not _curves.has(from):
		var c := Curve.new()
		c.add_point(Vector2(0, from), 0, 3.0 * (1.0 - from))
		c.add_point(Vector2(1, 1))
		_curves[from] = c
	return _curves[from]

func sparks(p: Vector3, col: Color, n: int, v := 4.0, dir := Vector3.UP, spread := 80.0) -> void:
	var c := burst("etincelle", p, n, 0.42, dir, spread, v * 1.7, -14.0, Vector2.ONE, v * 0.8)
	c.set_instance_shader_parameter("tint", col)

func smoke(k: String, p: Vector3, n: int, life: float, dir: Vector3, spread: float, v: float, sz: Vector2) -> CPUParticles3D:
	var c := burst(k, p, n, life, dir, spread, v, 0.7, sz, v * 0.9)
	c.scale_amount_curve = grow(0.35)
	return c

func scorch(p: Vector3, r: float) -> void:
	if burns.size() >= MAX_SCORCH:
		var old: Decal = burns.pop_front()
		if is_instance_valid(old): old.queue_free()
	var d := Decal.new()
	d.texture_albedo = load("res://assets/fx/scorch.png")
	d.size = Vector3(r * 2.0, 0.5, r * 2.0)
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	add_child(d)
	d.position = Vector3(p.x, 0.0, p.z)
	d.rotation.y = randf() * TAU
	burns.append(d)

# --- Départ de coup ------------------------------------------------------------
func muzzle(p: Vector3, dir: Vector3, look: Dictionary, col: Color) -> void:
	var s: float = look.get("flash", 1.4)
	if s <= 0.0: return
	light(p + dir * 0.3, col, s * 1.6, 0.09, 4.0 + s)
	star(p + dir * 0.12, col, 0.32 + s * 0.13, 0.06, float(randi_range(4, 6)))
	if look.get("fx", "") in ["trait", ""]:
		line("langue", p, p + dir.rotated(Vector3.UP, randf_range(-0.05, 0.05)) * (0.5 + s * 0.24), col, 0.30 + s * 0.07, 0.08)
		sparks(p, col, 2 + int(s), 5.0, dir, 14.0)
	if look.has("puff"): smoke("fumee", p + dir * 0.4, 6, 0.9, dir, 22.0, 3.4, Vector2(0.35, 0.8) * float(look.puff))
	elif randf() < 0.4: smoke("fumee", p + dir * 0.2, 1, 0.6, dir, 20.0, 1.0, Vector2(0.18, 0.34))

# --- Trajectoires --------------------------------------------------------------
func shot(look: Dictionary, a: Vector3, b: Vector3, col: Color) -> void:
	var dd := a.distance_to(b)
	match look.get("fx", "trait"):
		"arc": bolt(a, b, col, look.w)
		"rayon":
			line("rayon", a, b, col, float(look.w) * 7.0, look.time)
			line("vapeur", a, b, col.lerp(Color(0.5, 0.55, 0.6), 0.6) * Color(0.5, 0.5, 0.5, 0.35), 0.35, float(look.time) * 3.0)
		"flamme": flame(a, b)
		_: line("trait", a, b, col, float(look.get("w", 0.035)) * 6.0, maxf(0.06, dd / 85.0), look.get("len", 1.4))

## Éclair : ligne brisée par déplacement du point milieu, branches, puis second coup plus faible.
func bolt(a: Vector3, b: Vector3, col: Color, w: float) -> void:
	if a.distance_to(b) < 0.3: return
	for k in 2:
		var pts := _jag(a, b, 4, 0.13)
		var c := col
		c.a = 1.0 - k * 0.35
		_live(ribbon(pts), "arc", 0.17, c, {"wid": w * (7.5 - k * 2.0)}, k * 0.07)
		for j in 3 - k:
			var i := randi_range(3, pts.size() - 4)
			var d := (pts[i + 1] - pts[i - 1]).normalized()
			var e := pts[i] + (d + Vector3(randf_range(-1, 1), randf_range(-0.9, 0.5), randf_range(-1, 1)) * 0.8).normalized() * randf_range(0.7, 1.7)
			var q := col
			q.a = 0.55
			_live(ribbon(_jag(pts[i], e, 3, 0.2)), "arc", 0.12, q, {"wid": w * 3.8}, k * 0.07)
	light(a.lerp(b, 0.6), col, 3.5, 0.16, 6.0)

func _jag(a: Vector3, b: Vector3, gen: int, amp: float) -> PackedVector3Array:
	var p := PackedVector3Array([a, b])
	var off := a.distance_to(b) * amp
	for g in gen:
		var q := PackedVector3Array()
		for i in p.size() - 1:
			q.append(p[i])
			q.append((p[i] + p[i + 1]) * 0.5 + Vector3(randf_range(-1, 1), randf_range(-0.7, 0.7), randf_range(-1, 1)) * off * 0.5)
		q.append(p[-1])
		p = q
		off *= 0.55
	return p

func flame(a: Vector3, b: Vector3) -> void:
	var v := b - a
	var life := 0.55
	var c := burst("jet", a, 18, life, v.normalized(), 5.5, v.length() / life * 1.55, 2.2, Vector2(0.55, 1.05), v.length() / life / life * 1.1)
	c.initial_velocity_min = c.initial_velocity_max * 0.82
	c.explosiveness = 0.15
	c.lifetime_randomness = 0.15
	c.scale_amount_curve = grow(0.12)
	line("langue", a, a + v.normalized() * minf(1.9, v.length()), Color(1.0, 0.42, 0.08), 0.5, 0.16)
	if randf() < 0.6: _embers(a.lerp(b, 0.7), 3, 0.8)
	if randf() < 0.35: smoke("noire", b + Vector3(0, 0.7, 0), 2, 1.3, Vector3.UP, 25.0, 1.6, Vector2(0.5, 0.9))
	light(a.lerp(b, 0.55) + Vector3(0, 0.3, 0), Color(1.0, 0.42, 0.12), 4.0, 0.28, 7.0)

func burning(p: Vector3) -> void:
	var c := burst("jet", p + Vector3(randf_range(-0.25, 0.25), randf_range(-0.6, 0.2), randf_range(-0.25, 0.25)), 2, 0.55, Vector3.UP, 20.0, 1.8, 2.0, Vector2(0.35, 0.65))
	c.scale_amount_curve = grow(0.5)
	if randf() < 0.3: _embers(p, 2, 0.4)

func _embers(p: Vector3, n: int, r: float) -> void:
	var c := burst("braise", p, n, 1.5, Vector3.UP, 60.0, 2.4, 0.9, Vector2.ONE, 1.2)
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = r
	c.set_instance_shader_parameter("tint", Color(1.0, 0.42, 0.10))

# --- Arrivées ------------------------------------------------------------------
## metal : gerbe dirigée ; sinon petit nuage. back : vers le tireur.
func impact(p: Vector3, back: Vector3, col: Color, s: float, metal: bool, fx := "") -> void:
	var d := (back + Vector3(0, 0.35, 0)).normalized()
	star(p + back * 0.25, col, 0.22 + s * 0.22, 0.07, 4.0 if metal else 0.0)
	sparks(p, col.lerp(Color(1.0, 0.7, 0.35), 0.5) if metal else col, int((9 if metal else 4) * s) + 1, 5.5 if metal else 3.2, d, 42.0)
	if not metal or s > 1.0: smoke("fumee", p, 2, 0.55, d, 35.0, 1.2, Vector2(0.18, 0.36) * s)
	if fx in ["arc", "rayon"]: light(p, col, 2.4 * s, 0.14, 4.0)

func ground(p: Vector3, col: Color) -> void:
	sparks(p, col.lerp(Color(1.0, 0.7, 0.4), 0.5), 5, 4.0, Vector3.UP, 38.0)
	smoke("poussiere", p, 2, 0.6, Vector3.UP, 18.0, 1.7, Vector2(0.18, 0.36))

func explosion(p: Vector3, r: float, col := Color(1.0, 0.55, 0.2)) -> void:
	var c := p + Vector3(0, 0.9, 0)
	light(c + Vector3(0, 0.6, 0), Color(1.0, 0.62, 0.3), 16.0, 0.16, r * 2.6)
	light(c + Vector3(0, 0.8, 0), Color(1.0, 0.36, 0.1), 7.0, 0.85, r * 2.0)
	star(c, col.lerp(Color(1.0, 0.7, 0.35), 0.35), r * 0.8, 0.11, 7.0)
	ring(p, r, col, 0.42)
	# Boule de feu : cœur rapide, puis volutes qui noircissent en montant.
	var f := burst("feu", c, 18, 1.35, Vector3.UP, 95.0, r * 1.5, 2.4, Vector2(0.20, 0.36) * r, r * 2.0)
	f.scale_amount_curve = grow(0.4)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = r * 0.10
	var s := burst("noire", c + Vector3(0, 0.6, 0), 9, 2.6, Vector3.UP, 28.0, r * 0.75, 0.9, Vector2(0.24, 0.42) * r, r * 0.3)
	s.scale_amount_curve = grow(0.35)
	s.explosiveness = 0.85
	# Souffle au ras du sol.
	var d := burst("poussiere", p + Vector3(0, 0.25, 0), 18, 0.95, Vector3(1, 0, 0), 180.0, r * 2.6, 0.2, Vector2(0.10, 0.20) * r, r * 3.0)
	d.flatness = 1.0
	d.initial_velocity_min = r * 2.0
	d.scale_amount_curve = grow(0.4)
	sparks(c, col.lerp(Color(1.0, 0.6, 0.2), 0.5), 34, r * 2.1, Vector3.UP, 82.0)
	_embers(c, 14, r * 0.35)
	_debris(c, r)
	scorch(p, r * 0.62)

static var _chip: BoxMesh
func _debris(p: Vector3, r: float) -> void:
	var c := burst("feu", p, 12, 1.1, Vector3.UP, 62.0, r * 2.2, -17.0, Vector2(0.5, 1.5))
	if _chip == null:
		_chip = BoxMesh.new()
		_chip.size = Vector3(0.10, 0.17, 0.08)
		var k := StandardMaterial3D.new()
		k.albedo_color = Color(0.05, 0.05, 0.055)
		k.roughness = 0.8
		_chip.material = k
	c.mesh = _chip
	c.material_override = null
	c.particle_flag_align_y = true

## Obus : pointe brillante et panache qui reste dans l'air. done est appelé à l'arrivée.
func shell(a: Vector3, b: Vector3, col: Color, v: float, done: Callable) -> void:
	var t := maxf(0.05, a.distance_to(b) / v)
	var i := _live(quad(), "eclat", t * 4.0, col, {"points": 4.0})
	i.scale = Vector3.ONE * 0.75
	i.position = a
	var c := CPUParticles3D.new()
	c.amount = 36
	c.lifetime = 0.9
	c.spread = 180.0
	c.initial_velocity_max = 0.5
	c.gravity = Vector3(0, 0.5, 0)
	c.anim_offset_max = 1.0
	c.scale_amount_min = 0.22
	c.scale_amount_max = 0.42
	c.scale_amount_curve = grow(0.35)
	c.mesh = quad()
	c.material_override = mat("fumee")
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.position = a
	line("trait", a, b, col, 0.5, t, 2.2)
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "position", b, t)
	tw.tween_property(i, "position", b, t)
	tw.chain().tween_callback(func():
		c.emitting = false
		i.queue_free()
		done.call())
	tw.chain().tween_interval(1.0)
	tw.chain().tween_callback(c.queue_free)
