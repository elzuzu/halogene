class_name Swarm
extends Node3D
## Essaim de Phalènes : centaines d'insectes légers, sans nœud par individu.
## Données en tableaux parallèles, un MultiMesh par espèce, un champ de marche partagé vers l'équipe.

enum { PHALENE, RAMPANTE, SPHINX, SATURNIE }
const K := [
	{"id": "phalene", "name": "Phalène", "hp": 13.0, "speed": 4.0, "dmg": 4.0, "xp": 1, "r": 0.55, "alt": 1.25, "coat": Color("c9b4e6"), "glow": Color("ff2f8c"), "beat": 21.0, "swing": 0.95},
	{"id": "rampante", "name": "Rampante", "hp": 52.0, "speed": 2.5, "dmg": 8.0, "xp": 3, "r": 0.75, "alt": 0.0, "coat": Color("8fe0d2"), "glow": Color("ff7a1f"), "beat": 14.0, "swing": 0.15},
	{"id": "sphinx", "name": "Sphinx", "hp": 520.0, "speed": 3.0, "dmg": 15.0, "xp": 25, "r": 1.5, "alt": 1.7, "coat": Color("ff9a86"), "glow": Color("ff3a1f"), "beat": 11.0, "swing": 0.75},
	{"id": "saturnie", "name": "SATURNIE", "hp": 4200.0, "speed": 2.5, "dmg": 26.0, "xp": 120, "r": 2.6, "alt": 3.0, "coat": Color("ffe3b0"), "glow": Color("bfe9ff"), "beat": 5.5, "swing": 0.6},
]
const MAX := 460
const FIELD := 6500          # cases explorées par le champ de marche
const SLICE := 700           # par image

var m: Mission
var n := 0                   # vivants et mourants
var pos := PackedVector3Array()
var push := PackedVector3Array()
var hp := PackedFloat32Array()
var full := PackedFloat32Array()
var kind := PackedByteArray()
var yaw := PackedFloat32Array()
var bite := PackedFloat32Array()
var flash := PackedFloat32Array()
var dead := PackedFloat32Array()    # -1 en vie, sinon âge de la mort
var stun := PackedFloat32Array()
var seeds := PackedFloat32Array()
var clock := PackedFloat32Array()   # charge du Sphinx, pluie de la Saturnie
var scale_hp := 1.0
var scale_dmg := 1.0
var killed := 0
var mm: Array[MultiMesh] = []
var buf: Array[PackedFloat32Array] = []
var nums := []                      # chiffres de dégâts : {p, s, t, c}
var fx_left := 0
var _aim := {}
# Champ de marche : chaque case connaît la suivante vers le passeur le plus proche.
var _next := PackedInt32Array()
var _mark := PackedInt32Array()
var _back := PackedInt32Array()
var _bmark := PackedInt32Array()
var _queue := PackedInt32Array()
var _head := 0
var _gen := 0
var _ready_gen := -1
var _slot := {}

func setup(mission: Mission) -> void:
	m = mission
	var size := m.city.w * m.city.h
	for a in [_next, _mark, _back, _bmark]: a.resize(size)
	_mark.fill(-1)
	_bmark.fill(-1)
	for q in K:
		var me: Mesh = _mesh(q.id)
		var x := MultiMesh.new()
		x.transform_format = MultiMesh.TRANSFORM_3D
		x.use_custom_data = true
		x.mesh = me
		x.instance_count = MAX if q.id in ["phalene", "rampante"] else 24
		x.visible_instance_count = 0
		var i := MultiMeshInstance3D.new()
		i.multimesh = x
		i.material_override = _skin(q)
		i.custom_aabb = AABB(Vector3(0, -5, 0), Vector3(m.city.w, 30, m.city.h))
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if q.id == "phalene" and G.quality < 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(i)
		mm.append(x)
		var b := PackedFloat32Array()
		b.resize(x.instance_count * 16)
		buf.append(b)

static func _mesh(id: String) -> Mesh:
	var s: Node = load("res://assets/moth/%s.glb" % id).instantiate()
	var me: Mesh = s.find_children("*", "MeshInstance3D", true, false)[0].mesh
	s.free()
	return me

static func _skin(q: Dictionary) -> ShaderMaterial:
	var a := ShaderMaterial.new()
	a.shader = load("res://shaders/moth.gdshader")
	a.set_shader_parameter("paint", load("res://assets/moth/phalene.png"))
	a.set_shader_parameter("coat", q.coat)
	a.set_shader_parameter("glow", q.glow)
	var o := ShaderMaterial.new()
	o.shader = load("res://shaders/moth_ink.gdshader")
	for x in [a, o]:
		x.set_shader_parameter("beat", q.beat)
		x.set_shader_parameter("swing", q.swing)
	a.next_pass = o
	return a

# --- Naissance -----------------------------------------------------------------
func spawn(k: int, p: Vector3) -> int:
	if n >= MAX: return -1
	var i := n
	n += 1
	for a in [hp, full, yaw, bite, flash, dead, stun, seeds, clock]:
		if a.size() < n: a.resize(n)
	if pos.size() < n:
		pos.resize(n)
		push.resize(n)
		kind.resize(n)
	pos[i] = Vector3(p.x, K[k].alt, p.z)
	push[i] = Vector3.ZERO
	kind[i] = k
	hp[i] = K[k].hp * scale_hp * (1.0 if k < SPHINX else (1.25 if G.hard else 1.0))
	full[i] = hp[i]
	yaw[i] = randf() * TAU
	bite[i] = randf() * 0.4
	flash[i] = 0.0
	dead[i] = -1.0
	stun[i] = 0.0
	seeds[i] = randf()
	clock[i] = randf_range(2.5, 5.0)
	return i

func alive() -> int:
	var c := 0
	for i in n: if dead[i] < 0.0: c += 1
	return c

func has(k: int) -> int:
	for i in n: if kind[i] == k and dead[i] < 0.0: return i
	return -1

## Point d'apparition hors champ, joignable à pied ou en vol, à d mètres du passeur de tête.
func gate(c: Vector3, d := 24.0, a := INF) -> Vector3:
	for t in 14:
		var r := (randf() * TAU if a == INF else a) + randf_range(-0.12, 0.12) * t
		var p := c + Vector3(cos(r), 0, sin(r)) * (d + randf_range(-1.5, 3.0) - t * 0.6)
		var q := Vector2i(int(floor(p.x)), int(floor(p.z)))
		if q.x < 1 or q.y < 1 or q.x >= m.city.w - 1 or q.y >= m.city.h - 1: continue
		var i := q.y * m.city.w + q.x
		if m.city.grid[i] != City.HIGH and (_ready_gen < 0 or _mark[i] == _ready_gen): return p
	return Vector3.INF

func flight(c: Vector3, count: int, k := PHALENE, a := INF) -> int:
	var done := 0
	for i in count:
		var p := gate(c, 24.0, a if a == INF else a + randf_range(-0.35, 0.35))
		if p != Vector3.INF and spawn(k, p) >= 0: done += 1
	return done

## Encerclement : l'anneau se referme de tous les côtés à la fois.
func ring(c: Vector3, count: int, k := PHALENE) -> void:
	for i in count:
		var p := gate(c, 19.0, TAU * i / count)
		if p != Vector3.INF: spawn(k, p)

# --- Dégâts --------------------------------------------------------------------
func hurt(i: int, dmg: float, shove := Vector3.ZERO, num := false, crit := false) -> void:
	if i < 0 or i >= n or dead[i] >= 0.0: return
	hp[i] -= dmg
	flash[i] = 1.0
	var k := kind[i]
	push[i] += shove * [1.0, 0.55, 0.12, 0.0][k]
	if (num or crit) and nums.size() < 34:
		nums.append({"p": pos[i] + Vector3(randf_range(-0.4, 0.4), 0.7, 0), "s": str(maxi(1, int(dmg))), "t": 0.6, "c": Color("ffd23a") if crit else Color("f3ead2")})
	if hp[i] > 0.0: return
	dead[i] = 0.0
	killed += 1
	m.surge.on_moth(k, pos[i])
	if fx_left > 0:
		fx_left -= 1
		var g: Color = K[k].glow
		if k >= SPHINX:
			m.fx.explosion(Vector3(pos[i].x, 0, pos[i].z), 3.0 if k == SPHINX else 7.0, g)
			m.shake = minf(1.0, m.shake + (0.35 if k == SPHINX else 0.9))
			Sfx.at("boom", pos[i], 0.0)
		else:
			m.fx.sparks(pos[i], g.lerp(Color(1, 0.6, 0.3), 0.4), 7, 3.6)
			Sfx.at("moth", pos[i], -9.0)

## Zone au sol. Renvoie le nombre de touchés.
func area(p: Vector3, r: float, dmg: float, shove := 0.0, crit := 0.0, stop := 0.0) -> int:
	var c := 0
	for i in n:
		if dead[i] >= 0.0: continue
		var dx := pos[i].x - p.x
		var dz := pos[i].z - p.z
		var q: float = r + K[kind[i]].r * 0.6
		var dd := dx * dx + dz * dz
		if dd > q * q: continue
		c += 1
		if stop > 0.0 and kind[i] != SATURNIE: stun[i] = maxf(stun[i], stop)
		var k := randf() < crit
		hurt(i, dmg * (2.0 if k else 1.0), Vector3(dx, 0, dz) / maxf(0.3, sqrt(dd)) * shove, c < 4, k)
	return c

## Trait : touche tout ce qui se trouve à moins de w de la ligne. most limite la traversée.
func ray(a: Vector3, b: Vector3, w: float, dmg: float, most := 999, crit := 0.0, stop := 0.0) -> int:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var len_ := maxf(0.01, d.length())
	d /= len_
	var hit := []
	for i in n:
		if dead[i] >= 0.0: continue
		var ex := pos[i].x - a.x
		var ez := pos[i].z - a.z
		var along := ex * d.x + ez * d.y
		var q: float = w + K[kind[i]].r * 0.7
		if along < -q or along > len_ + q or absf(ex * d.y - ez * d.x) > q: continue
		hit.append([along, i])
	if hit.size() > most: hit.sort_custom(func(x, y): return x[0] < y[0])
	var c := 0
	for h in hit:
		if c >= most: break
		c += 1
		if stop > 0.0 and kind[h[1]] != SATURNIE: stun[h[1]] = maxf(stun[h[1]], stop)
		var k := randf() < crit
		hurt(h[1], dmg * (2.0 if k else 1.0), Vector3(d.x, 0, d.y) * 1.6, c < 4, k)
	return c

func nearest(p: Vector3, r: float, sight := false) -> int:
	var best := -1
	var bd := r * r
	for i in n:
		if dead[i] >= 0.0: continue
		var dx := pos[i].x - p.x
		var dz := pos[i].z - p.z
		var dd := dx * dx + dz * dz
		if dd < bd and (not sight or dd < 9.0 or m.city.los(p, pos[i])):
			bd = dd
			best = i
	return best

## Un insecte au hasard à moins de r, en vue de préférence.
func any(p: Vector3, r: float) -> int:
	if n == 0: return -1
	var o := randi() % n
	for j in n:
		var i := (o + j) % n
		if dead[i] < 0.0 and Vector2(pos[i].x - p.x, pos[i].z - p.z).length_squared() < r * r: return i
	return -1

# --- Tir des passeurs ------------------------------------------------------------
## Un passeur tire sur l'essaim quand rien de plus proche ne le menace. Vrai s'il s'en charge.
func engage(o: Unit, d: float) -> bool:
	if n == 0 or o.weapon().has("manual"): return false
	var a: Dictionary = _aim.get(o, {"t": 0.0, "p": Vector3.INF})
	a.t -= d
	if a.t <= 0.0:
		a.t = 0.12
		var i := nearest(o.position, o.st.range, true)
		a.p = pos[i] if i >= 0 else Vector3.INF
		_aim[o] = a
	if a.p == Vector3.INF: return false
	if o.target and is_instance_valid(o.target) and o.target.alive and (o.forced or o.position.distance_to(o.target.position) < o.position.distance_to(a.p) * 1.4): return false
	o.face(a.p, d, 16.0)
	if o.cool > 0.0: return true
	var i := nearest(a.p, 3.0)
	if i < 0: return true
	var to := pos[i] - o.position
	to.y = 0.0
	if o.fwd().dot(to.normalized()) < 0.75: return true
	o.cool = 1.0 / o.st.rate
	_fire(o, i, to)
	return true

func _fire(o: Unit, i: int, to: Vector3) -> void:
	var w: Dictionary = o.st.get("fx", {})
	o.body.shot()
	var from := o.muzzle.global_position
	var look: Dictionary = Guns.M.get(Guns.name_of(o._gun()), {})
	var col: Color = look.get("col", Color(1.0, 0.62, 0.25))
	Sfx.at(o.st.snd, o.position, -7.0)
	var at := pos[i] + Vector3(0, 0.15, 0)
	fx_left = maxi(fx_left, 1)
	m.fx.muzzle(from, (at - from).normalized(), look, col)
	if w.has("blast"):
		m.launch(o.barrel(), Vector3(at.x, 0, at.z), {"blast": w.blast, "bore": 0.0, "dmg": o.st.dmg}, o)
		o.spend()
		return
	var crit: float = o.st.get("x_crit", 0.0) / 100.0
	var dm: float = o.st.dmg * randf_range(0.9, 1.1)
	if w.has("burn"):
		m.fx.shot(look, from, at, col)
		area(at, 1.7, dm + float(w.burn) * 3.0, 0.0, crit)
	elif w.has("pierce"):
		var end: Vector3 = o.position + to.normalized() * o.st.range
		m.tracer(from, Vector3(end.x, 1.2, end.z), col, 0.075, 0.3)
		ray(o.position, end, 0.8, dm, 999, crit)
	else:
		# Chaque plomb de la gerbe cherche son insecte ; un coup simple traverse le premier.
		var used := {}
		for q in int(o.st.pellets):
			var j := i
			if q > 0:
				j = nearest(at + Vector3(randf_range(-2.4, 2.4), 0, randf_range(-2.4, 2.4)), 1.6)
				if j < 0 or used.get(j, 0) > 1: j = i
			used[j] = used.get(j, 0) + 1
			if j >= n: continue
			var e := pos[j]
			m.fx.shot(look, from, e, col)
			var k := randf() < crit
			hurt(j, dm * (1.8 if k else 1.0), to.normalized() * 1.4, q == 0, k)
			if q == 0 and w.has("chain"): _arc(e, int(w.chain), dm * 0.6, col)
	o.hp = minf(o.hp_max, o.hp + dm * o.st.get("x_leech", 0.0) / 100.0 * 0.5)
	o.spend()

func _arc(p: Vector3, c: int, dm: float, col: Color) -> void:
	var used := {}
	for q in c:
		var best := -1
		var bd := 30.0
		for i in n:
			if dead[i] < 0.0 and not used.has(i):
				var dd := pos[i].distance_squared_to(p)
				if dd < bd and dd > 0.05:
					bd = dd
					best = i
		if best < 0: return
		used[best] = true
		if q < 3: m.fx.bolt(p, pos[best], col, 0.05)
		p = pos[best]
		hurt(best, dm, Vector3.ZERO, true)

# --- Vie -------------------------------------------------------------------------
func tick(d: float) -> void:
	fx_left = 5
	for q in nums.duplicate():
		q.t -= d
		if q.t <= 0.0: nums.erase(q)
	if n == 0:
		if _shown > 0: _draw_all()
		return
	var ops: Array[Unit] = []
	for o in m.ops: if o.alive: ops.append(o)
	if ops.is_empty(): return
	_flow(ops)
	var w := m.city.w
	var h := m.city.h
	var grid := m.city.grid
	var harm := {}
	_slot.clear()
	var i := 0
	while i < n:
		if dead[i] >= 0.0:
			dead[i] += d * 2.6
			pos[i].y = maxf(0.15, pos[i].y - d * 3.0)
			if dead[i] >= 1.0:
				_drop(i)
				continue
			i += 1
			continue
		flash[i] = maxf(0.0, flash[i] - d * 7.0)
		var k := kind[i]
		var q: Dictionary = K[k]
		var p := pos[i]
		# Proie : le passeur le plus proche, ou une fusée éclairante si elle luit à portée.
		var t := ops[0]
		var bd := INF
		for o in ops:
			var dd := (o.position.x - p.x) * (o.position.x - p.x) + (o.position.z - p.z) * (o.position.z - p.z)
			if dd < bd:
				bd = dd
				t = o
		var goal := t.position
		if k != SATURNIE:
			for f in m.flares:
				if (f.pos.x - p.x) * (f.pos.x - p.x) + (f.pos.z - p.z) * (f.pos.z - p.z) < 200.0:
					goal = f.pos
					break
		if bd > 3000.0 and k < SATURNIE:      # semé : il revient par une autre rue
			var g := gate(t.position)
			if g != Vector3.INF:
				pos[i] = Vector3(g.x, q.alt, g.z)
				i += 1
				continue
		if stun[i] > 0.0: stun[i] -= d
		else:
			var c := int(p.z) * w + int(p.x)
			if goal == t.position and bd > 20.0 and c >= 0 and c < _mark.size() and _mark[c] == _ready_gen:
				var e := c
				for s in 4: if _next[e] >= 0: e = _next[e]
				goal = Vector3(e % w + 0.5, 0, e / w + 0.5)
			var dir := Vector3(goal.x - p.x, 0, goal.z - p.z)
			var dl := dir.length()
			var reach: float = q.r + 0.55
			var sp: float = q.speed * (0.9 + 0.2 * seeds[i])
			if k == PHALENE: dir += Vector3(-dir.z, 0, dir.x) * sin(m.elapsed * 2.3 + seeds[i] * 40.0) * 0.45      # vol papillonnant
			if k == SPHINX:
				clock[i] -= d
				if clock[i] < 0.0: sp *= 4.2
				elif clock[i] < 0.55: sp *= 0.1
				if clock[i] < -0.6: clock[i] = randf_range(3.5, 6.0)
			elif k == SATURNIE: _rain(i, t, d)
			var v := dir.normalized() * (sp if bd > reach * reach * 0.55 or goal != t.position and dl > 0.5 else 0.0)
			if bd < reach * reach:
				bite[i] -= d
				if bite[i] <= 0.0:
					bite[i] = 0.8
					harm[t] = harm.get(t, 0.0) + q.dmg * scale_dmg
			# Chacun s'écarte du dernier passé dans sa case : assez pour une foule qui ne fond pas en un point.
			var s := (int(p.z * 0.8) << 12) + int(p.x * 0.8)
			var j: int = _slot.get(s, -1)
			_slot[s] = i
			if j >= 0:
				var o := Vector3(p.x - pos[j].x, 0, p.z - pos[j].z)
				var ol := o.length()
				if ol < q.r * 1.7:
					o = (o / ol if ol > 0.02 else Vector3(randf() - 0.5, 0, randf() - 0.5)) * 2.6
					v += o
					if kind[j] <= k: push[j] -= o * 0.35
			if dl > 0.3: yaw[i] = lerp_angle(yaw[i], atan2(-dir.x, -dir.z), minf(1.0, d * 9.0))
			p += v * d
		p += push[i] * d * 5.0
		push[i] *= maxf(0.0, 1.0 - d * 6.0)
		p.x = clampf(p.x, 0.5, w - 0.5)
		p.z = clampf(p.z, 0.5, h - 0.5)
		if grid[int(p.z) * w + int(p.x)] == City.HIGH and grid[int(pos[i].z) * w + int(pos[i].x)] != City.HIGH:
			if grid[int(pos[i].z) * w + int(p.x)] != City.HIGH: p.z = pos[i].z
			elif grid[int(p.z) * w + int(pos[i].x)] != City.HIGH: p.x = pos[i].x
			else:
				p.x = pos[i].x
				p.z = pos[i].z
		p.y = q.alt + (sin(m.elapsed * 3.1 + seeds[i] * 50.0) * 0.28 if k != RAMPANTE else 0.0)
		pos[i] = p
		i += 1
	var cap := 30.0 * scale_dmg
	for o in harm:
		var dm: float = minf(harm[o], cap)
		for f in m.domes: if f.pos.distance_to(o.position) < 4.6: dm *= 0.25
		o.hurt(dm, null)
		m.surge.bitten()
		if o.team == "op" and randf() < 0.5: Sfx.at("hit", o.position, -10.0)
	_draw_all()

func _drop(i: int) -> void:
	n -= 1
	if i == n: return
	for a in [pos, push, hp, full, kind, yaw, bite, flash, dead, stun, seeds, clock]: a[i] = a[n]

## La Saturnie secoue ses ailes : des écailles brûlantes tombent sur des cercles annoncés.
func _rain(i: int, t: Unit, d: float) -> void:
	clock[i] -= d
	if clock[i] > 0.0: return
	clock[i] = 4.6
	Sfx.at("alert", pos[i], -4.0)
	for q in 6:
		var p := t.position + (Vector3.ZERO if q == 0 else Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))
		var wait := 1.15 + q * 0.09
		m.hud.blasts.append({"p": p, "r": 2.4, "t": wait})
		m.get_tree().create_timer(wait, false).timeout.connect(func():
			if m.over: return
			m.fx.explosion(p, 2.4, K[SATURNIE].glow)
			Sfx.at("boom", p, -5.0)
			for o in m.ops: if o.alive and o.position.distance_to(p) < 2.4: o.hurt(16.0 * scale_dmg, null))

# --- Champ de marche ---------------------------------------------------------------
## Champ recalculé d'un coup, avant de faire venir un vol en campagne.
func fresh() -> void:
	var ops: Array[Unit] = []
	for o in m.ops: if o.alive: ops.append(o)
	if ops.is_empty(): return
	_queue.clear()
	var g := _ready_gen
	while _ready_gen == g: _flow(ops)

func _flow(ops: Array[Unit]) -> void:
	var w := m.city.w
	var grid := m.city.grid
	if _queue.is_empty():
		_gen += 1
		_head = 0
		for o in ops:
			var c := int(o.position.z) * w + int(o.position.x)
			_queue.append(c)
			_bmark[c] = _gen
			_back[c] = -1
	var stop := mini(_head + SLICE, FIELD)
	while _head < stop and _head < _queue.size():
		var c := _queue[_head]
		_head += 1
		for e in [c + 1, c - 1, c + w, c - w]:
			if e < 0 or e >= grid.size() or _bmark[e] == _gen or grid[e] == City.HIGH: continue
			_bmark[e] = _gen
			_back[e] = c
			_queue.append(e)
	if _head >= _queue.size() or _head >= FIELD:
		# Les cases vues mais pas encore ouvertes restent valables : elles pointent vers une case ouverte.
		var a := _next
		_next = _back
		_back = a
		a = _mark
		_mark = _bmark
		_bmark = a
		_ready_gen = _gen
		_queue.clear()

# --- Affichage -----------------------------------------------------------------------
var _shown := 0
func _draw_all() -> void:
	var c := [0, 0, 0, 0]
	for i in n:
		var k := kind[i]
		if c[k] >= mm[k].instance_count: continue
		var b := buf[k]
		var o: int = c[k] * 16
		c[k] += 1
		var y := yaw[i]
		var s := (0.92 + seeds[i] * 0.22) * (1.0 + flash[i] * 0.10)
		var co := cos(y) * s
		var si := sin(y) * s
		var p := pos[i]
		b[o] = co
		b[o + 1] = 0.0
		b[o + 2] = si
		b[o + 3] = p.x
		b[o + 4] = 0.0
		b[o + 5] = s
		b[o + 6] = 0.0
		b[o + 7] = p.y
		b[o + 8] = -si
		b[o + 9] = 0.0
		b[o + 10] = co
		b[o + 11] = p.z
		b[o + 12] = seeds[i]
		b[o + 13] = flash[i]
		b[o + 14] = maxf(0.0, dead[i])
		b[o + 15] = 2.0 if stun[i] > 0.0 else (1.0 if k == SPHINX and clock[i] < 0.55 else 0.0)
		buf[k] = b
	_shown = 0
	for k in 4:
		mm[k].visible_instance_count = c[k]
		if c[k] > 0: mm[k].buffer = buf[k]
		_shown += c[k]
