class_name Machine
extends Node3D
## Machine 3D articulée : roues, tourelle, rotors, ailes, pattes posées au sol une à une.

const SCALE := {"drone": 0.85}
const RADIUS := {"berline": 0.42, "fourgon": 0.52}
static var _mats := {}
var kind := ""
var root: Node3D
var hull: Node3D
var part := {}
var meshes: Array[MeshInstance3D] = []
var muzzle: Node3D
var last := Vector3.INF
var yaw0 := 0.0
var vel := Vector3.ZERO
var push := 0.0
var kick := 0.0
var t := randf() * 10.0
var dead := 0.0
var spin := 0.0
var feet := []

static func make(k: String) -> Machine:
	var p := Machine.new()
	p.kind = k
	p.root = load("res://assets/mach/%s.glb" % k).instantiate()
	p.add_child(p.root)
	p.root.rotation.y = PI
	p.root.scale = Vector3.ONE * SCALE.get(k, 1.0)
	if not _mats.has(k):
		var q := ShaderMaterial.new()
		q.shader = load("res://shaders/puppet.gdshader")
		q.set_shader_parameter("paint", load("res://assets/mach/%s.png" % k))
		q.set_shader_parameter("gloss", {"berline": 1.4, "glisseur": 1.4}.get(k, 0.8))
		q.next_pass = Puppet.ink()
		_mats[k] = q
	for n in p.root.find_children("*", "MeshInstance3D", true, false):
		p.part[String(n.name)] = n
		p.meshes.append(n)
		n.material_override = _mats[k]
	p.hull = p.part.corps
	p.muzzle = Node3D.new()
	var at: Array = {"boss": ["tourelle", Vector3(0, 0, 1.7)], "fourgon": ["tourelle", Vector3(0, 0.3, 1.5)], "rhino": ["canon", Vector3(0, 0, 3.3)]}.get(k, ["corps", Vector3(0, 0, 0.7)])
	p.part[at[0]].add_child(p.muzzle)
	p.muzzle.position = at[1]
	if k == "boss":
		for i in 4:
			var h: Node3D = p.part["cuisse_%d" % i]
			var s := Vector3(signf(h.position.x), 0, signf(h.position.z))
			var b := Vector3(s.x * 0.2, -3.9, s.z * 0.2)
			p.feet.append({"hip": h, "knee": p.part["tibia_%d" % i], "a": p.part["tibia_%d" % i].position, "b": b, "home": s * 2.35, "pos": Vector3.INF, "from": Vector3.ZERO, "u": 1.0, "pair": 0 if i in [0, 3] else 1})
	return p

func set_instance_shader_parameter(n: StringName, v: Variant) -> void:
	for q in meshes: q.set_instance_shader_parameter(n, v)

func shot() -> void:
	kick = 1.0

static func _frame(d: Vector3, n: Vector3) -> Basis:
	d = d.normalized()
	n = (n - d * n.dot(d)).normalized()
	return Basis(d, n, d.cross(n))

## aim : point visé par la tourelle (INF = droit devant). alt : altitude de vol.
func drive(d: float, seen: bool, alive := true, stunned := false, alt := 0.0, busy := false, aim := Vector3.INF) -> void:
	if d <= 0.0: return
	var g := global_position
	var f := global_rotation.y
	var v := (g - last) / d if last != Vector3.INF else Vector3.ZERO
	last = g
	v.y = 0.0
	if v.length() > 40.0: v = Vector3.ZERO
	var old := vel
	vel = vel.lerp(v, 1.0 - exp(-10.0 * d))
	var ahead := Vector3(-sin(f), 0, -cos(f))
	var s := vel.dot(ahead)
	push = lerpf(push, clampf((s - old.dot(ahead)) / d, -20.0, 20.0), 1.0 - exp(-6.0 * d))
	var turn := clampf(wrapf(f - yaw0, -PI, PI) / d, -4.0, 4.0)
	yaw0 = f
	t += d
	kick = move_toward(kick, 0.0, d * 3.2)
	if alive and dead > 0.0:
		dead = 0.0
	elif not alive:
		if dead == 0.0: set_instance_shader_parameter("power", 0.0)
		dead += d
		if kind in ["berline", "fourgon", "rhino", "glisseur"]: set_instance_shader_parameter("wreck", minf(1.0, dead * 5.0))
	if not seen and kind != "boss": return
	var ease_ := 1.0 - exp(-8.0 * d)
	match kind:
		"drone":
			var y := 3.0 + sin(t * 1.9) * 0.18 - (1.2 if stunned else 0.0)
			if not alive:
				y = maxf(0.25, 3.0 - dead * dead * 9.0)
				if y > 0.3: hull.rotation += Vector3(3.0, 1.0, 5.0) * d
			position.y = y if not alive else lerpf(position.y, y, ease_)
			var w := t * (21.0 if vel.length() > 0.5 else 15.0)
			var a := sin(w) * 0.55 if alive and not stunned else (0.7 + sin(t * 31.0) * 0.08 if alive else -0.45)
			var b := sin(w - 1.0) * 0.5 - 0.15 if alive else 0.2
			part.aile_g.rotation.z = a
			part.aile_d.rotation.z = -a
			part.bout_g.rotation.z = b
			part.bout_d.rotation.z = -b
			if alive: hull.rotation = Vector3(clampf(s * 0.07, -0.2, 0.4), 0.0, lerpf(hull.rotation.z, turn * 0.16, ease_))
			hull.position.y = -cos(w) * 0.05
		"boss":
			_walk(d, alive)
		"glisseur":
			spin = move_toward(spin, 1.0 if alive and (busy or alt > 0.2) else 0.0, d * 0.7)
			for n in ["ag", "bd"]: part["rotor_" + n].rotation.y += spin * 34.0 * d
			for n in ["ad", "bg"]: part["rotor_" + n].rotation.y -= spin * 34.0 * d
			hull.rotation.x = lerpf(hull.rotation.x, clampf(s * 0.016, -0.1, 0.24), ease_)
			hull.rotation.z = lerpf(hull.rotation.z, clampf(turn * 0.16, -0.4, 0.4), ease_)
		_:
			if RADIUS.has(kind):
				for n in part:
					if n.begins_with("roue"): part[n].rotation.x += s * d / RADIUS[kind]
			# Caisse sur ressorts : elle plonge au freinage, s'incline en virage, encaisse le recul.
			var soft: float = {"rhino": 0.35, "fourgon": 1.2}.get(kind, 1.0)
			hull.rotation.x = lerpf(hull.rotation.x, clampf(-push * 0.004 * soft, -0.06, 0.06) - kick * (0.05 if kind == "rhino" else 0.0), ease_)
			hull.rotation.z = lerpf(hull.rotation.z, clampf(-turn * s * 0.004 * soft, -0.07, 0.07), ease_)
			hull.position.y = (sin(t * 37.0) * 0.008 if s > 0.4 and kind == "rhino" else 0.0) + (sin(t * 11.0) * 0.012 * minf(1.0, absf(s) / 5.0))
			if part.has("canon"): part.canon.position.z = lerpf(part.canon.position.z, 0.9 - kick * kick * 0.55, 1.0 - exp(-30.0 * d))
	if part.has("tourelle") and alive:
		var want := 0.0
		if aim != Vector3.INF:
			var o: Vector3 = part.tourelle.get_parent().to_local(aim) - part.tourelle.position
			want = atan2(o.x, o.z)
		part.tourelle.rotation.y = lerp_angle(part.tourelle.rotation.y, want, 1.0 - exp(-9.0 * d))

func _walk(d: float, alive: bool) -> void:
	var sink := clampf(dead * dead * 1.6, 0.0, 1.0)
	hull.position.y = lerpf(hull.position.y, -2.75 * sink + sin(t * 1.4) * 0.05 * (1.0 - sink), 1.0 - exp(-12.0 * d))
	hull.rotation.x = lerpf(hull.rotation.x, 0.30 * sink + clampf(push * 0.01, -0.05, 0.05), 1.0 - exp(-6.0 * d))
	hull.rotation.z = lerpf(hull.rotation.z, 0.16 * sink, 1.0 - exp(-6.0 * d))
	var base := global_transform
	var swing := [false, false]
	for q in feet: if q.u < 1.0: swing[q.pair] = true
	var worst := 0
	var far := [0.0, 0.0]
	for q in feet:
		q.goal = base * (Basis(Vector3.UP, PI) * q.home) + vel * 0.38
		q.goal.y = 0.10
		if q.pos == Vector3.INF or q.pos.distance_to(q.goal) > 9.0:
			q.pos = q.goal
			q.u = 1.0
		far[q.pair] = maxf(far[q.pair], q.pos.distance_to(q.goal))
	worst = 0 if far[0] >= far[1] else 1
	for q in feet:
		if alive and q.pair == worst and not swing[1 - worst] and q.u >= 1.0 and q.pos.distance_to(q.goal) > (0.75 if vel.length() > 0.3 else 0.35):
			q.u = 0.0
			q.from = q.pos
		var at: Vector3 = q.pos
		if q.u < 1.0:
			q.u = minf(1.0, q.u + d / 0.46)
			var e: float = q.u * q.u * (3.0 - 2.0 * q.u)
			at = q.from.lerp(q.goal, e) + Vector3(0, sin(q.u * PI) * 0.85, 0)
			q.pos = at
			if q.u >= 1.0: q.pos.y = 0.10
		# Deux segments : la hanche vise, le genou reste au-dessus et vers l'extérieur.
		var h: Vector3 = q.hip.position
		var l: Vector3 = hull.global_transform.affine_inverse() * at - h
		var a: float = q.a.length()
		var b: float = q.b.length()
		var r := clampf(l.length(), absf(a - b) + 0.02, a + b - 0.02)
		var u := l.normalized()
		var pole: Vector3 = Vector3(q.home.x, 0, q.home.z).normalized() + Vector3(0, 1.2, 0)
		pole = (pole - u * pole.dot(u)).normalized()
		var c := clampf((a * a + r * r - b * b) / (2.0 * a * r), -1.0, 1.0)
		var knee := u * a * c + pole * a * sqrt(1.0 - c * c)
		var n0: Vector3 = q.a.cross(q.b)
		var n1 := knee.cross(u * r - knee)
		var hb := _frame(knee, n1) * _frame(q.a, n0).inverse()
		q.hip.basis = hb
		q.knee.basis = hb.inverse() * (_frame(u * r - knee, n1) * _frame(q.b, n0).inverse())
