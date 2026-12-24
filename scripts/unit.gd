class_name Unit
extends Node3D
## Toute entité mobile : passeur, Veilleur, drone, Sentinelle, habitant, captive.

enum { PATROL, SUSPECT, COMBAT, SEARCH }

var m: Mission
var team := "guard"
var kind := "guard"
var st := {}
var hp := 1.0
var hp_max := 1.0
var energy := 100.0
var alive := true
var down_t := 0.0        # secondes restantes avant perte d'un passeur à terre
var kits := 2
var near := true         # proche de l'action : simulé à chaque image
var lag := 0.0
var boost := 0.0
var stun := 0.0
var path := PackedVector3Array()
var target: Unit
var forced := false      # cible imposée par le joueur
var job := {}            # interaction en cours
var cool := 0.0
var facing := 0.0
var state := PATROL
var detect := 0.0
var think := 0.0
var home := Vector3.ZERO
var last_seen := Vector3.ZERO
var search_t := 0.0
var shown := true
var panic := 0.0
var idx := 0
var since_hit := 99.0
var moving := false
var burst := 0
var conv := 0.0          # adhésion ou doute, 0..1
var bond := ""           # appel, emprise, poste
var bond_t := INF
var errand := 0.0
var aboard := false
var ride: Ride
var bag := []            # [{id, ammo}] ; la case 0 est l'arme attitrée, sans munitions
var held := 0            # arme choisie
var armed := -1          # arme dont les valeurs sont dans st
var mul := {}            # améliorations et greffes, appliquées à toute arme
var walk := 4.0
var siege := {}          # {b} immeuble ou {p} point à viser
var burn := 0.0
var elite := {}          # modificateur d'élite (Arms.ELITE)
var by: Unit             # dernier à l'avoir blessé
var tempo := 1           # 0 sang-froid, 1 mesure, 2 fureur
var sat := 0.0           # saturation 0..100
var engineer := false
var listen := 0.0        # s'arrête pour écouter l'Appel

var body: Node3D        # Puppet (personnages) ou Machine
var was_hit := false
var muzzle: Node3D
var torch: SpotLight3D
var ring: MeshInstance3D

static var _mc := {}

func setup(mission: Mission, k: String, t: String, stats: Dictionary, pos: Vector3) -> void:
	m = mission
	kind = k
	team = t
	st = stats
	hp = st.hp
	hp_max = st.hp
	position = pos
	home = pos
	facing = randf() * TAU
	think = randf() * 0.3
	match k:
		"drone": _model_drone()
		"boss": _model_boss()
		"rhino", "fourgon": _model_wheels()
		_: _model_person()
	rotation.y = facing

# --- Modèles ----------------------------------------------------------------
static func mat(c: Color, rough := 0.75, metal := 0.0, em := 0.0) -> StandardMaterial3D:
	var key := "%s%.2f%.2f%.2f" % [c.to_html(), rough, metal, em]
	if not _mc.has(key):
		var q := StandardMaterial3D.new()
		q.albedo_color = c
		q.roughness = rough
		q.metallic = metal
		q.rim_enabled = true
		q.rim = 0.35
		if em > 0.0:
			q.emission_enabled = true
			q.emission = c
			q.emission_energy_multiplier = em
		_mc[key] = q
	return _mc[key]

func _model_person() -> void:
	var sheet := kind
	if kind == "civ":
		sheet = ["civ_a", "civ_b"].pick_random()
	body = Puppet.make(sheet)
	add_child(body)
	body.set_instance_shader_parameter("base", {"op": 0.38, "guard": 0.16, "npc": 0.35}.get(team, 0.1))
	if team == "op":
		body.set_instance_shader_parameter("rim_col", Color(st.col, 0.45 if kind == "cormoran" else 0.9))
	elif team == "npc":
		body.set_instance_shader_parameter("rim_col", Color(0.94, 0.54, 0.82, 0.8))
	elif team == "guard":
		body.set_instance_shader_parameter("rim_col", Color(1.0, 0.3, 0.2, 0.45))
	if team == "civ":
		body.set_instance_shader_parameter("tint", Color.from_hsv(randf(), 0.4, 0.4, randf_range(0.0, 0.22)))
	muzzle = body.muzzle
	if team == "op":
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.omni_range = 5.5
		l.light_energy = 1.3
		l.light_cull_mask = 1      # éclaire la rue et les autres, pas son porteur
		body.layer(2)
		l.position = Vector3(0, 1.9, -0.5)
		add_child(l)
		ring = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.62
		tm.outer_radius = 0.7
		tm.rings = 40
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = mat(st.col, 1.0, 0.0, 2.2)
		ring.position.y = 0.16
		ring.scale.y = 0.2
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	elif team == "guard":
		_add_torch(Vector3(-0.2, 1.5, -0.3), 13.0, 27.0, 5.0)

func _add_torch(p: Vector3, r: float, ang: float, e: float) -> void:
	torch = SpotLight3D.new()
	torch.position = p
	torch.rotation.x = -0.17
	torch.spot_range = r
	torch.spot_angle = ang
	torch.light_color = Color(1.0, 0.45, 0.38)
	torch.light_energy = e
	torch.light_volumetric_fog_energy = 1.6
	add_child(torch)

func _model_drone() -> void:
	body = Machine.make("drone")
	body.position.y = 3.0
	body.set_instance_shader_parameter("base", 0.2)
	body.set_instance_shader_parameter("rim_col", Color(1.0, 0.3, 0.2, 0.45))
	add_child(body)
	muzzle = body.muzzle
	_add_torch(Vector3(0, 2.9, -0.4), 13.0, 25.0, 5.0)
	torch.rotation.x = -0.45

func _model_boss() -> void:
	body = Machine.make("boss")
	body.set_instance_shader_parameter("base", 0.2)
	body.set_instance_shader_parameter("rim_col", Color(1.0, 0.3, 0.2, 0.35))
	add_child(body)
	muzzle = body.muzzle
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.4, 0.35)
	l.omni_range = 13.0
	l.light_energy = 5.0
	l.light_cull_mask = 1
	for q in body.meshes: q.layers = 2
	l.position = Vector3(0, 6.5, -1.0)
	add_child(l)
	_add_torch(Vector3(0, 6.0, -0.7), 26.0, 20.0, 16.0)
	torch.rotation.x = -0.35

func wheels() -> bool:
	return kind in ["rhino", "fourgon"]

func _model_wheels() -> void:
	body = Machine.make(kind)
	body.set_instance_shader_parameter("base", 0.22)
	body.set_instance_shader_parameter("rim_col", Color(1.0, 0.3, 0.2, 0.4))
	add_child(body)
	muzzle = body.muzzle
	_add_torch(Vector3(0, 1.4, -1.5), 20.0, 26.0, 9.0)

# --- Armes -------------------------------------------------------------------
const PERK := ["crit", "leech", "fire", "stun", "nova", "soul"]      # en pour cent, sauf nova (dégâts) et soul (charge)

func weapon(i := -1) -> Dictionary:
	return Arms.of(bag[held if i < 0 else i].id, kind)

func arm(i: int) -> void:
	armed = i
	var w := weapon(i)
	st.fx = w
	for k in ["dmg", "rate", "range"]: st[k] = w[k] * mul[k]
	st.acc = minf(1.0, w.acc + mul.acc)
	st.pellets = w.pellets
	st.snd = w.snd
	st.speed = walk * w.get("slow", 1.0)
	for k in PERK: st["x_" + k] = float(w.get(k, 0.0)) + mul.get(k, 0.0)

func hold(i: int) -> void:
	if i < bag.size():
		held = i
		arm(i)

func next_arm() -> void:
	for k in range(1, bag.size() + 1):
		var i := (held + k) % bag.size()
		if bag[i].ammo != 0:
			hold(i)
			return

func spend() -> void:
	if armed <= 0 or armed >= bag.size(): return
	bag[armed].ammo -= 1
	if bag[armed].ammo <= 0:
		m.hud.toast("%s : %s à sec" % [st.name, weapon(armed).name])
		if held == armed: held = 0
		arm(0)

## Ramasse une arme : complète les munitions, ou prend une case libre.
func take(id: String, ammo: int) -> bool:
	for s in bag:
		if s.id == id or (Arms.tier(id) == 0 and Arms.base(s.id) == id):
			var cap: int = Arms.of(s.id).ammo
			if s.ammo >= cap: return false
			s.ammo = mini(cap, s.ammo + ammo)
			return true
	if bag.size() > Arms.SLOTS: return false
	bag.append({"id": id, "ammo": ammo})
	return true

func clear_orders() -> void:
	job = {}
	siege = {}
	forced = false
	target = null

# --- Vie --------------------------------------------------------------------
func radius() -> float:
	return 2.0 if kind == "boss" else (1.8 if wheels() else 0.45)

func chest() -> Vector3:
	return position + Vector3(0, {"drone": 3.0, "boss": 3.4, "rhino": 1.6, "fourgon": 1.8}.get(kind, 1.2) + (ride.alt if ride else 0.0), 0)

## Origine des tirs pour les règles, fixe quelle que soit la pose affichée.
func barrel() -> Vector3:
	var o: Vector3 = {"drone": Vector3(0, 2.9, -0.5), "boss": Vector3(0, 3.2, -2.2), "rhino": Vector3(0, 2.0, -1.8), "fourgon": Vector3(0, 2.0, -1.8)}.get(kind, Vector3(0.1, 1.45, -0.75))
	return position + Basis(Vector3.UP, facing) * o + Vector3(0, ride.alt if ride else 0.0, 0)

func tick(d: float) -> void:
	if not is_instance_valid(target):      # corps déjà retiré du terrain
		target = null
		forced = false
	if not alive:
		if down_t > 0.0:
			down_t -= d
			if down_t <= 0.0:
				m.op_lost(self)
		return
	since_hit += d
	if st.has("heal_s"): hp = minf(hp_max, hp + st.heal_s * d)
	if burn > 0.0:
		burn -= d
		if randf() < d * 14.0: m.fx.burning(chest())
		hurt(9.0 * d, null)
		if not alive: return
	boost = maxf(0.0, boost - d)
	cool -= d * (1.8 if boost > 0.0 else 1.0) * ([0.8, 1.0, 1.45][tempo] if team == "op" else 1.0)
	if stun > 0.0:
		stun -= d
		moving = false
		if torch:
			torch.visible = randf() < 0.3
		if stun <= 0.0 and torch:
			torch.visible = true
		return
	match team:
		"op": _tick_op(d)
		"guard": _tick_guard(d)
		"ally": _tick_ally(d)
		_: _tick_civ(d)
	if aboard:
		path = PackedVector3Array()
		moving = false
	elif wheels():
		_roll(d)
	else:
		_move(d)

func go(to: Vector3) -> void:
	path = m.city.road_path(position, to) if wheels() else m.city.path(position, to)

func stop() -> void:
	path = PackedVector3Array()

func _speed() -> float:
	var s: float = st.speed
	if boost > 0.0:
		s *= 1.6
	if team == "op":
		s *= [0.85, 1.0, 1.3][tempo]
		if m.stealth:
			s *= 0.72
	if team == "guard" and state == PATROL and not wheels():
		s *= 0.45
	return s

func _move(d: float) -> void:
	moving = false
	var v := Vector3.ZERO
	if m.vigil and team == "op" and m.steer != Vector3.ZERO:
		# Pilotage direct : l'équipe avance en losange autour du passeur de tête.
		job = {}
		var l := m.leader()
		var want := m.steer * _speed()
		if self == l: path = PackedVector3Array()
		else:
			var off := l.position + Vector3([0.0, -1.5, 1.5, 0.0][idx], 0, [-1.6, 0.4, 0.4, 1.7][idx]) - position
			off.y = 0
			if off.length() > 5.5:
				think -= d
				if path.is_empty() or think <= 0.0:
					think = 0.35
					go(l.position)
			else:
				path = PackedVector3Array()
				want = (want + off * 2.2).limit_length(_speed() * 1.35)
		if path.is_empty():
			v = want
			moving = v.length() > 0.4
			if moving and (target == null or not _can_hit(target)) and not (m.swarm and m.swarm.n > 0): face(position + v, d)
	if not path.is_empty():
		var to := path[0] - position
		to.y = 0
		if to.length() < 0.3:
			path.remove_at(0)
		else:
			v = to.normalized() * minf(_speed(), to.length() / d)
			moving = true
			if target == null or not _can_hit(target):
				face(path[0] if not path.is_empty() else position, d)
	for u in (m.close if near and kind != "drone" else []):
		if is_instance_valid(u) and u != self and u.alive and u.kind != "drone":
			var o: Vector3 = position - u.position
			o.y = 0
			var r: float = radius() + u.radius()
			if o.length_squared() < r * r:
				v += (o.normalized() if o.length() > 0.01 else Vector3(randf() - 0.5, 0, randf() - 0.5)) * 2.2
	if v == Vector3.ZERO:
		return
	var n := position + v * d
	if m.city.walkable(n):
		position = n
	elif m.city.walkable(Vector3(n.x, 0, position.z)):
		position.x = n.x
	elif m.city.walkable(Vector3(position.x, 0, n.z)):
		position.z = n.z

func _roll(d: float) -> void:
	moving = false
	if path.is_empty(): return
	var to := path[0] - position
	to.y = 0
	if to.length() < 0.7:
		path.remove_at(0)
		return
	moving = true
	face(path[0], d, 5.0)
	position += to.normalized() * minf(to.length(), _speed() * maxf(0.0, fwd().dot(to.normalized())) * d)
	m.city.crush(position, m)

func face(p: Vector3, d: float, k := 11.0) -> void:
	var o := p - position
	if Vector2(o.x, o.z).length() > 0.05:
		facing = lerp_angle(facing, atan2(-o.x, -o.z), 1.0 - exp(-k * d))
		rotation.y = facing

func fwd() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))

## Anime le corps à chaque image affichée. d = 0 pendant la pause.
func animate(d: float, seen: bool) -> void:
	if not visible:
		return
	if since_hit < 0.07 != was_hit and team != "civ":
		was_hit = not was_hit
		body.set_instance_shader_parameter("tint", Color(1, 0.85, 0.7, 0.55 if was_hit else 0.0))
	if body is Puppet:
		body.arm(_gun())
		body.drive(self, d, seen)
	else:
		body.drive(d, seen, alive, stun > 0.0, 0.0, true, target.position if is_instance_valid(target) else Vector3.INF)

## Modèle d'arme à montrer.
func _gun() -> String:
	if team == "op": return kind if armed <= 0 or armed >= bag.size() else Arms.base(bag[armed].id)
	if st.has("gun"): return st.gun
	if st.get("fx", {}).has("blast"): return "verrier"
	if kind in ["heavy", "guard"]: return kind
	return "veilleuse" if st.get("dmg", 0.0) > 0.0 else ""

# --- Combat -----------------------------------------------------------------
func _can_hit(t: Unit) -> bool:
	return t != null and is_instance_valid(t) and t.alive and position.distance_to(t.position) <= st.range and m.sight(self, t)

func _fight(d: float) -> void:
	face(target.position, d, 14.0)
	if cool > 0.0:
		return
	var aim := target.position - position
	aim.y = 0
	if fwd().dot(aim.normalized()) < 0.85:
		return
	cool = 1.0 / st.rate
	if team != "op" and kind != "boss":
		burst += 1
		if burst >= st.get("salvo", 14 if kind == "heavy" else 4):
			burst = 0
			cool += randf_range(0.7, 1.4)
	m.shoot(self, target)

func hurt(dmg: float, from: Unit) -> void:
	if not alive:
		return
	if kind == "boss":
		dmg *= m.boss_exposure()
	if ride:
		ride.hurt(dmg)
		return
	dmg *= st.get("tough", 1.0)
	if from: by = from
	if aboard:
		dmg *= 0.3 if C.tech.has("coque") else 0.55
	hp -= dmg
	since_hit = 0.0
	if team == "guard" and from != null and not (hp <= 0.0 and from.st.get("fx", {}).has("quiet")):
		_spot(from, true)
	if team == "op" and from != null and from.team == "guard" and target == null and not m.stealth:
		target = from
	if hp <= 0.0:
		hp = 0.0
		alive = false
		stop()
		target = null
		job = {}
		siege = {}
		burn = 0.0
		if torch:
			torch.visible = false
		if team == "guard":
			body.set_instance_shader_parameter("rim_col", Color(0, 0, 0, 0))
			body.set_instance_shader_parameter("base", 0.05)
		m.pw.eject(self)
		if team == "op":
			down_t = 45.0 * st.get("bleed", 1.0)
		m.on_down(self)

# --- Passeurs ---------------------------------------------------------------
func _tick_op(d: float) -> void:
	var lit := m.city.light_at(position)
	energy = minf(100.0, energy + d * lerpf(1.2, 6.0, lit) * st.regen)
	# Tempo : la fureur sature, le sang-froid purge. À saturation, contrecoup.
	sat = clampf(sat + d * ([-9.0, -3.0, 7.5][tempo] * (st.sat if tempo == 2 else 1.0)), 0.0, 100.0)
	if tempo == 0 and since_hit > 2.0:
		hp = minf(hp_max, hp + 1.6 * d)
	if sat >= 100.0:
		tempo = 0
		sat = 70.0
		stun = 2.2
		m.hud.toast("%s : contrecoup" % st.name)
		return
	if lit > 0.5 and since_hit > 4.0:
		hp = minf(hp_max, hp + 2.5 * d)
	if not job.is_empty():
		_work(d)
		return
	# Une arme « sur ordre » n'est sortie que pour une cible désignée ; sinon l'arme attitrée répond.
	var want := held
	if weapon(held).has("manual") and siege.is_empty() and not forced: want = 0
	if armed != want: arm(want)
	if not siege.is_empty():
		_siege(d)
		return
	if target and (not is_instance_valid(target) or not target.alive):
		target = null
		forced = false
	if forced and target:
		if _can_hit(target):
			stop()
			_fight(d)
		else:
			think -= d
			if think <= 0.0:
				think = 0.4
				go(target.position)
			# En chemin, on riposte sans lâcher la cible désignée.
			if not m.stealth and cool <= 0.0 and not weapon().has("manual"):
				var near := m.nearest_foe(self)
				if near:
					var goal := target
					target = near
					face(near.position, 1.0)
					_fight(d)
					if alive and forced: target = goal
		return
	if m.stealth:
		target = null
		return
	think -= d
	if think <= 0.0 or not _can_hit(target):
		think = 0.25
		target = m.nearest_foe(self)
	if m.swarm and m.swarm.engage(self, d): return
	if target:
		_fight(d)

func _siege(d: float) -> void:
	var w := weapon()
	if not w.has("blast") or (siege.has("b") and not m.city.buildings.has(siege.b)):
		siege = {}
		return
	var p: Vector3 = m.city.wall_point(siege.b, position) if siege.has("b") else siege.p
	if position.distance_to(p) <= st.range and (m.city.los(position, p) or (ride and ride.alt > 3.0)):
		stop()
		face(p, d, 14.0)
		if cool > 0.0: return
		cool = 1.0 / st.rate
		spend_at(p, w)
		return
	think -= d
	if think <= 0.0:
		think = 0.5
		go(p)
		if path.is_empty() and position.distance_to(p) > st.range: siege = {}

func spend_at(p: Vector3, w: Dictionary) -> void:
	m.fire_point(self, p, w)
	spend()
	if w.has("fuse"):
		# Charge posée : on recule tout seul.
		siege = {}
		var back := (position - p).normalized()
		var best := position
		for i in 8:
			var q := position + back.rotated(Vector3.UP, (i - 3.5) * 0.4) * 9.5
			if m.city.walkable(q) and q.distance_to(p) > best.distance_to(p): best = q
		go(best)
	elif siege.has("p"): siege = {}

func _work(d: float) -> void:
	var o: Dictionary = job.obj
	if o.has("ride") and (not is_instance_valid(o.ride) or not o.ride.alive): job = {}; return
	if job.t == "hijack" and (not is_instance_valid(o.unit) or not o.unit.alive or o.unit.stun <= 0.0): job = {}; return
	var p: Vector3 = o.unit.position if o.has("unit") else (o.ride.position if o.has("ride") else o.pos)
	var reach: float = o.get("reach", 1.6 if o.has("unit") else 2.6)
	if job.t == "hijack" and position.distance_to(p) <= reach: o.unit.stun = maxf(o.unit.stun, 0.6)
	if job.t == "vault" and position.distance_to(p) <= reach:
		m.noise(p, 22.0, d)
	if o.get("on", false) or (job.t == "revive" and (o.unit.alive or o.unit.down_t <= 0.0)):
		job = {}
		return
	if position.distance_to(p) > reach:
		if path.is_empty():
			go(p)
			if path.is_empty():
				job = {}
		return
	stop()
	face(p, d)
	o.prog = o.get("prog", 0.0) + d / {"relay": 3.2, "terminal": 5.0, "free": 2.5, "revive": 3.0, "vault": 7.0, "charge": 3.0, "board": 0.4, "ride": 0.3, "hijack": 2.2}[job.t] * (2.0 if kind == "vingtdeux" else 1.0) * st.job
	if o.prog >= 1.0:
		var t: String = job.t
		job = {}
		m.finish_job(t, o, self)

# --- Veilleurs ----------------------------------------------------------------
func _spot(u: Unit, loud := false) -> void:
	detect = 1.0
	target = u if u.team in ["op", "ally"] else target
	last_seen = u.position
	if state != COMBAT:
		state = COMBAT
		if loud:
			m.guard_alarm(self, u)

func hear(p: Vector3) -> void:
	if state == PATROL and alive and stun <= 0.0:
		state = SUSPECT
		detect = maxf(detect, 0.4)
		last_seen = p
		search_t = 6.0
		go(p)

func _see(u: Unit) -> float:
	if u.team == "ally" and u.st.get("dmg", 0.0) == 0.0 and state != COMBAT:
		return 0.0
	var o := u.position - position
	o.y = 0
	var dist := o.length()
	var lit := maxf(m.city.light_at(u.position), m.flare_at(u.position))
	var rng_ := lerpf(9.5, 17.0, lit) * (0.72 if m.stealth and state != COMBAT else 1.0)
	if state == COMBAT:
		rng_ = 21.0
	if kind == "boss":
		rng_ = 24.0
	if dist > rng_:
		return 0.0
	var c := fwd().dot(o.normalized()) if dist > 0.1 else 1.0
	if c < 0.45 and dist > 2.2 and state != COMBAT:
		return 0.0
	if not m.sight(self, u) or m.pw.fogged(position, u.position):
		return 0.0
	# Une berline qui roule en discrétion passe pour n'importe quelle berline.
	return (0.3 if u.ride and u.ride.kind == "berline" and m.stealth else 1.0) * (u.st.hide * [0.75, 1.0, 1.25][u.tempo] if u.team == "op" else 1.0) * clampf(1.25 - dist / rng_, 0.15, 1.0)

func _tick_guard(d: float) -> void:
	think -= d
	if think <= 0.0:
		var step := 0.15
		think = step
		var best: Unit = null
		var bv := 0.0
		for o in m.ops + m.pw.followers:
			if is_instance_valid(o) and o.alive:
				var v := _see(o)
				if v > bv:
					bv = v
					best = o
		if best:
			last_seen = best.position
			if state == COMBAT:
				if target == null or not _can_hit(target) or randf() < 0.05:
					target = best
			else:
				detect += bv * step * (1.7 if G.hard else 1.15)
				if detect >= 0.45 and state == PATROL:
					state = SUSPECT
					search_t = 5.0
					stop()
				if detect >= 1.0:
					_spot(best, true)
		elif state != COMBAT:
			detect = maxf(0.0, detect - step * 0.14)
	if wheels():
		_tick_wheels(d)
		return
	match state:
		PATROL:
			if path.is_empty():
				search_t -= d
				if search_t <= 0.0:
					search_t = randf_range(1.5, 5.0)
					var r := 9.0 if kind != "drone" else 20.0
					go(home + Vector3(randf_range(-r, r), 0, randf_range(-r, r)))
					if path.size() > 9:
						stop()
		SUSPECT:
			face(last_seen, d, 5.0)
			search_t -= d
			if path.is_empty() and search_t < 3.0 and search_t > 2.0:
				go(last_seen)
			if search_t <= 0.0:
				state = PATROL if detect < 0.4 else SEARCH
				search_t = 6.0
		COMBAT:
			if target and not target.alive:
				target = null
			if target and _can_hit(target):
				search_t = 7.0
				if position.distance_to(target.position) < st.range * 0.75:
					stop()
				_fight(d)
			else:
				search_t -= d
				if path.is_empty() or randf() < d * 0.7:
					go(last_seen + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
				if search_t <= 0.0 and not m.holding and kind != "boss":
					state = SEARCH
					search_t = 9.0
					target = null
		SEARCH:
			search_t -= d
			if path.is_empty():
				go(last_seen + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)))
			if search_t <= 0.0:
				state = PATROL
				detect = 0.0
				go(home)

func _tick_wheels(d: float) -> void:
	if target and not target.alive: target = null
	if state == COMBAT and target and _can_hit(target):
		search_t = 9.0
		if kind == "rhino":
			if position.distance_to(target.position) < st.range * 0.8: stop()
			if not moving: _fight(d)
		elif cool <= 0.0:
			cool = 1.0 / st.rate + (0.9 if randf() < 0.2 else 0.0)
			m.shoot(self, target)
	elif state != PATROL:
		search_t -= d
		if search_t <= 0.0:
			state = PATROL
			detect = 0.0
	if path.is_empty() and not (kind == "rhino" and state == COMBAT and target and _can_hit(target)):
		home.y -= d
		if home.y <= 0.0:
			home.y = randf_range(0.5, 2.5)
			var s: Vector3 = last_seen if kind == "rhino" and state == COMBAT else m.city.streets.pick_random()
			if s.distance_to(position) > 6.0: go(s)

# --- Ralliés ------------------------------------------------------------------
func _tick_ally(d: float) -> void:
	bond_t -= d
	errand = maxf(0.0, errand - d)
	if bond_t <= 0.0:
		if bond == "poste":
			hurt(9999.0, null)
		else:
			m.pw.snap(self)
		return
	if target and (not is_instance_valid(target) or not target.alive or target.team != "guard"):
		target = null
	think -= d
	if think <= 0.0:
		think = randf_range(0.3, 0.6)
		var fight := not m.stealth or bond == "poste"
		if fight:
			target = m.nearest_foe(self)
		if target and st.get("dmg", 0.0) == 0.0:
			if position.distance_to(target.position) < 8.0:
				m.throw_stone(self, target)
			target = null
		var l: Unit = m.pw.caller if m.pw.caller else m.leader()
		if bond != "poste" and errand <= 0.0 and l and not l.aboard:
			var dist := position.distance_to(l.position)
			if dist > 5.5:
				go(l.position + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)))
			elif dist < 3.5 or target:
				stop()
	if target and st.get("dmg", 0.0) > 0.0 and _can_hit(target):
		_fight(d)

# --- Habitants ------------------------------------------------------------------
func _tick_civ(d: float) -> void:
	if engineer:
		panic = maxf(0.0, panic - d)
		return
	if kind == "ilse":
		if job.get("free", false):
			think -= d
			if think <= 0.0:
				think = 0.5
				var l := m.leader()
				if l and position.distance_to(l.position) > 3.0:
					go(l.position)
				elif l:
					stop()
		return
	panic = maxf(0.0, panic - d)
	if listen > 0.0:
		listen -= d
		stop()
		if m.pw.caller:
			face(m.pw.caller.position, d)
		return
	conv = maxf(0.0, conv - d * 0.04)
	think -= d
	if think > 0.0:
		return
	think = randf_range(0.8, 1.6)
	var lit := m.city.light_at(position)
	if lit > 0.5:
		# Quartier rallumé : la foule se soulève et harcèle les Veilleurs.
		for u in m.units:
			if u.team == "guard" and u.alive and u.kind != "boss" and position.distance_to(u.position) < 16.0 and m.city.los(position, u.position):
				panic = 0.0
				face(u.position, 1.0)
				if position.distance_to(u.position) > 8.0:
					go(u.position)
				else:
					stop()
					m.throw_stone(self, u)
				return
	if path.is_empty() and randf() < (0.7 if panic > 0.0 else 0.35):
		var s := m.city.street_near(position, 34.0)
		if s != position:
			go(s + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
