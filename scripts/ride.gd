class_name Ride
extends Node3D
## Véhicule utilisable : berline, fourgon, glisseur (vole), Rhino. Les véhicules ennemis sont des Unit tant qu'on ne les a pas détournés.

const KINDS := {
	"berline": {"name": "Berline", "hp": 260.0, "speed": 13.0, "seats": 6, "size": 5.4},
	"fourgon": {"name": "Fourgon blindé", "hp": 700.0, "speed": 9.5, "seats": 14, "size": 6.6, "gun": {"dmg": 9.0, "rate": 5.0, "range": 14.0}},
	"glisseur": {"name": "Glisseur", "hp": 320.0, "speed": 14.0, "seats": 8, "size": 6.0, "fly": true},
	"rhino": {"name": "Rhino", "hp": 1300.0, "speed": 6.0, "seats": 6, "size": 7.4, "gun": {"dmg": 70.0, "rate": 0.4, "range": 18.0, "blast": 3.5, "bore": 170.0}},
}
const ALT := 7.0

var m: Mission
var kind := "berline"
var st := {}
var hp := 1.0
var alive := true
var riders: Array[Unit] = []
var path := PackedVector3Array()
var dest := Vector3.INF      # destination de vol
var after := Vector3.INF     # ordre à exécuter en descendant
var facing := 0.0
var vel := 0.0
var alt := 0.0
var ai := false              # circulation civile
var wait := 0.0
var stuck := 0.0             # temps passé derrière un obstacle
var nudge := 0.0             # avance au pas, les gens s'écartent
var patience := 6.0          # attente avant d'avancer au pas ; plus courte si la gêne se répète
var shut := Vector2i(-1, -1) # case trouvée bouchée, évitée un moment
var shut_t := 0.0
var turning := 0.0           # demi-tour en cours : on ne s'arrête plus
var node := Vector2i.ZERO    # dernière case prévue, et direction de sortie
var way := Vector2i.ZERO
var want := Vector2i(-1, -1) # carrefour attendu
var cool := 0.0
var since_hit := 99.0
var body: Machine
var aim := Vector3.INF
var light: SpotLight3D

func setup(mission: Mission, k: String, p: Vector3) -> void:
	m = mission
	kind = k
	st = KINDS[k]
	hp = st.hp
	position = p
	facing = [0.0, PI / 2, PI, -PI / 2].pick_random()
	rotation.y = facing
	body = Machine.make(k)
	body.set_instance_shader_parameter("base", 0.16)
	add_child(body)
	light = SpotLight3D.new()
	light.position = Vector3(0, 1.0, -1.4)
	light.rotation.x = -0.12
	light.spot_range = 16.0
	light.spot_angle = 30.0
	light.light_color = Color(1.0, 0.85, 0.6) if k != "glisseur" else Color(0.5, 0.9, 1.0)
	light.light_energy = 5.0
	light.visible = false
	add_child(light)

func usable() -> bool:
	return alive and riders.is_empty()

func radius() -> float:
	return 1.5 if kind in ["berline", "glisseur"] else 1.9

func tick(d: float) -> void:
	if not alive: return
	since_hit += d
	cool -= d
	riders = riders.filter(func(u): return is_instance_valid(u) and u.alive and u.ride == self)
	if ai: _traffic(d)
	if st.has("fly"): _fly(d)
	else: _drive(d)
	light.visible = ai or not riders.is_empty()
	body.position.y = alt + (sin(m.elapsed * 2.0) * 0.12 if alt > 0.5 else 0.0)
	light.position.y = 1.0 + alt
	rotation.y = facing
	for u in riders: u.position = Vector3(position.x, 0, position.z)
	if st.has("gun") and not riders.is_empty() and not m.stealth: _gun()
	if after != Vector3.INF and not moving() and alt < 0.3:
		var p := after
		var who := riders.filter(func(u): return u.team == "op")
		after = Vector3.INF
		exit_all()
		var keep := m.sel.duplicate()
		m.sel.assign(who)
		m.order(p, null)
		m.sel.assign(keep)

func moving() -> bool:
	return not path.is_empty() or dest != Vector3.INF

# --- Conduite ------------------------------------------------------------------
func drive(p: Vector3) -> bool:
	for u in m.company():
		if not u.aboard and riders.size() < st.seats and u.position.distance_to(position) < 10.0: enter(u)
	after = Vector3.INF
	if st.has("fly"):
		dest = Vector3(clampf(p.x, 3, m.city.w - 3), 0, clampf(p.z, 3, m.city.h - 3))
		return true
	path = m.city.road_path(position, p)
	return not path.is_empty()

func _turn(to: Vector3, d: float) -> float:
	var want := atan2(-to.x, -to.z)
	facing = lerp_angle(facing, want, 1.0 - exp(-7.0 * d))
	return maxf(0.0, cos(wrapf(want - facing, -PI, PI)))

func _drive(d: float) -> void:
	var goal := 0.0
	if not path.is_empty():
		var to := path[0] - position
		to.y = 0
		if to.length() < 0.7: path.remove_at(0)
		else:
			if wait <= 0.0: goal = st.speed * ((0.45 if nudge <= 0.0 else 0.15) if ai else 1.0) * _turn(to, d)
			if path.size() == 1 and not ai: goal = minf(goal, 1.5 + sqrt(20.0 * to.length()))
			vel = move_toward(vel, goal, d * (10.0 if goal > vel else 18.0))
			if vel < 0.01: return
			position += to.normalized() * minf(vel * d, to.length())
			m.city.crush(position, m)
			_ram()
			return
	vel = move_toward(vel, 0.0, d * 26.0)

func _fly(d: float) -> void:
	var here := m.city.cell(position)
	var ground: bool = m.city.at(here) == City.FREE
	if dest != Vector3.INF:
		var to := dest - position
		to.y = 0
		alt = move_toward(alt, ALT, d * 8.0)
		if to.length() < 0.6:
			dest = Vector3.INF
			vel = 0.0
		elif alt > 2.5 or ground:
			vel = move_toward(vel, minf(st.speed, 3.0 + to.length() * 2.0), d * 14.0)
			_turn(to, d)
			position += to.normalized() * minf(vel * d, to.length()) * clampf(alt / 3.0, 0.0, 1.0)
	else:
		# Il se pose dès que le sol est libre, sinon il reste en vol stationnaire.
		alt = move_toward(alt, 0.0 if ground else ALT, d * 7.0)

func _ram() -> void:
	for u in m.units:
		if not u.alive or u.aboard or u.kind in ["drone", "boss"]: continue
		var o: Vector3 = u.position - position
		o.y = 0
		if o.length() > radius() + 0.35: continue
		if u.team == "guard" and not ai and vel > 4.0 and not u.wheels():
			m.sparks(u.chest(), Color(1.0, 0.5, 0.3), 8)
			u.hurt(vel * 7.0, riders[0] if not riders.is_empty() else null)
		# Les autres s'écartent d'un bond.
		var side := Vector3(o.x, 0, o.z).normalized()
		if side == Vector3.ZERO: side = Vector3.RIGHT
		var n: Vector3 = position + side * (radius() + 0.5)
		if m.city.walkable(n): u.position = Vector3(n.x, 0, n.z)
		if u.team == "civ": u.panic = 5.0

## Circulation civile : elle suit la voie de droite et choisit sa rue à chaque carrefour.
func cruise() -> void:
	ai = true
	node = m.city.near_road(position)
	way = m.city.roads[node].pick_random()
	position = m.city.lane(node, way, way)[0]
	facing = atan2(-float(way.x), -float(way.y))
	rotation.y = facing

func _ahead(p: Vector3) -> Vector2:
	var o := p - position
	var f := Vector3(-sin(facing), 0, -cos(facing))
	return Vector2(o.dot(f), absf(o.dot(f.cross(Vector3.UP))))

func release() -> void:
	want = Vector2i(-1, -1)
	for q in m.city.claims.keys(): if m.city.claims[q] == self: m.city.claims.erase(q)

## Une rue où un véhicule est garé, en épave, ou où un engin ennemi stationne est évitée.
func _jammed(q: Vector2i) -> bool:
	return (q == shut and shut_t > 0.0) or m.units.any(func(u): return u.alive and u.wheels() and not u.moving and m.city.macro(u.position) == q) or m.rides.any(func(r): return not r.ai and r.alt < 1.0 and r.vel < 0.5 and m.city.macro(r.position) == q)

func _traffic(d: float) -> void:
	var city := m.city
	wait = maxf(0.0, wait - d)
	for u in m.ops:
		if u.alive and u.job.get("t", "") == "ride" and u.job.obj.ride == self: wait = 1.0
	var block := false      # obstacle qui ne bougera pas de lui-même
	nudge = maxf(0.0, nudge - d)
	turning = maxf(0.0, turning - d)
	if turning > 0.0: wait = 0.3 if m.rides.any(func(r): return r != self and r.alt < 1.0 and _close(r)) else 0.0
	shut_t = maxf(0.0, shut_t - d)
	if wait <= 0.0 and nudge <= 0.0: patience = minf(6.0, patience + d * 0.4)
	if stuck > patience and not block_ride():
		nudge = 2.5
		patience = 2.0
		stuck = 0.0
	for u in (m.units if turning <= 0.0 else []):
		if nudge > 0.0 and not u.wheels(): continue
		if not u.alive or u.aboard or u.kind == "drone" or u.position.distance_squared_to(position) > 49.0: continue
		var o := _ahead(u.position)
		if o.x > 0.0 and o.x < (6.0 if u.wheels() else 4.6) and o.y < u.radius() + 1.0:
			wait = maxf(wait, 0.3)
			if u.wheels(): block = true      # quatre secondes derrière un engin : on change de rue
			if u.team == "civ" and stuck > 1.2: u.panic = maxf(u.panic, 2.0)
	for r in (m.rides if turning <= 0.0 else []):
		if r == self or r.alt > 1.0 or r.position.distance_squared_to(position) > 64.0: continue
		if r.ai and city.claims.get(r.want) == self: continue     # elle me cède le carrefour
		var o := _ahead(r.position)
		if o.x > 0.0 and o.x < 6.6 and o.y < 1.7:
			wait = maxf(wait, 0.3)
			if not r.ai and r.vel < 0.5: block = true
			# Face à face : une des deux voitures, toujours la même, cherche une autre rue.
			if r.ai and stuck > 8.0 and r.vel < 0.1 and get_instance_id() < r.get_instance_id():
				var z := r._ahead(position)
				if z.x > 0.0 and z.x < 6.6 and z.y < 1.7: block = true
	# Carrefour : une seule voiture à la fois.
	var here := city.macro(position)
	var q := city.macro(position + Vector3(-sin(facing), 0, -cos(facing)) * 4.0)
	want = Vector2i(-1, -1)
	if city.roads.get(q, []).size() > 2:
		var by: Variant = city.claims.get(q)
		if by == null or not is_instance_valid(by): city.claims[q] = self
		elif by != self and q != here:
			want = q
			if stuck < 12.0: wait = maxf(wait, 0.2)
	for k in city.claims.keys():
		if city.claims[k] == self and k != q and k != here and position.distance_to(city.mc(k.x, k.y)) > 6.5: city.claims.erase(k)
	stuck = stuck + d if wait > 0.0 else 0.0
	if block and stuck > 4.0 and city.roads.has(here) and _clear(): _back(here)
	while path.size() < 4:
		node += way
		var from := way
		var out: Array = city.roads[node].filter(func(e): return e != -from and not _jammed(node + e))
		way = out.pick_random() if not out.is_empty() else -from
		path.append_array(city.lane(node, from, way))

## Un autre véhicule est-il juste devant ?
func block_ride() -> bool:
	for u in m.units:
		if u.alive and u.wheels() and u.position.distance_squared_to(position) < 49.0:
			var z := _ahead(u.position)
			if z.x > 0.0 and z.x < 6.0 and z.y < u.radius() + 1.0: return true
	return (want.x >= 0 and stuck < 12.0) or m.rides.any(func(r):
		var o := _ahead(r.position)
		return r != self and r.alt < 1.0 and o.x > 0.0 and o.x < 6.6 and o.y < 1.7)

## Une carrosserie à moins d'un mètre du capot.
func _close(r: Ride) -> bool:
	var o := _ahead(r.position)
	return o.x > 0.0 and o.x < 3.8 and o.y < 1.5

## La voie est-elle libre pour manœuvrer ? Personne n'arrive, personne n'est collé.
func _clear() -> bool:
	return not m.rides.any(func(r):
		var dd: float = r.position.distance_to(position)
		return r != self and r.alt < 1.0 and (dd < 3.6 or dd < 9.0 and r.vel > 0.5))

## Demi-tour devant un obstacle ; à un carrefour, une autre sortie libre si elle existe.
func _back(here: Vector2i) -> void:
	var f := Vector3(-sin(facing), 0, -cos(facing))
	var b: Vector2i = m.city.roads[here][0]
	for e in m.city.roads[here]: if f.dot(Vector3(e.x, 0, e.y)) < f.dot(Vector3(b.x, 0, b.y)): b = e
	if m.city.roads[here].size() > 2:
		var free: Array = m.city.roads[here].filter(func(e): return f.dot(Vector3(e.x, 0, e.y)) < 0.5 and not _jammed(here + e))
		if not free.is_empty(): b = free.pick_random()
	var v := Vector3(b.x, 0, b.y)
	shut = m.city.macro(position + f * 5.5)
	shut_t = 20.0
	var c := m.city.mc(here.x, here.y)
	var on := (position - c) * v.abs()
	path = PackedVector3Array([c + on - v * 0.9, c + on + v.cross(Vector3.UP) * City.LANE + v * 0.6])
	node = here
	way = b
	stuck = 0.0
	wait = 0.0
	turning = 2.5
	release()

# --- Combat ---------------------------------------------------------------------
func _gun() -> void:
	if cool > 0.0: return
	var g: Dictionary = st.gun
	var best: Unit = null
	var bd: float = g.range
	for u in m.units:
		if u.team == "guard" and u.alive and u.shown:
			var dd := position.distance_to(u.position)
			if dd < bd and (dd > 5.0 or not g.has("blast")) and m.city.los(position, u.position):
				bd = dd
				best = u
	if best == null: return
	cool = 1.0 / g.rate
	aim = best.position
	body.shot()
	var from := body.muzzle.global_position
	m.fx.muzzle(from, (best.chest() - from).normalized(), {"flash": 2.6, "fx": "trait"}, Color(1.0, 0.6, 0.25))
	if g.has("blast"):
		Sfx.at("launch", position)
		m.launch(from, best.position, g, riders[0])
		return
	Sfx.at("smg", position, -4)
	m.fx.shot({"fx": "trait", "w": 0.05, "len": 2.2}, from, best.chest(), Color(1.0, 0.62, 0.25))
	if randf() < 0.7: best.hurt(g.dmg, riders[0])

func hurt(dmg: float) -> void:
	if not alive: return
	hp -= dmg * (0.7 if C.tech.has("coque") else 1.0)
	since_hit = 0.0
	if hp > 0.0: return
	hp = 0.0
	alive = false
	release()
	path = PackedVector3Array()
	dest = Vector3.INF
	var who := riders.duplicate()
	exit_all()
	for u in who: u.hurt(40.0, null)
	alt = 0.0
	body.position.y = 0.0
	light.visible = false
	m.explode(position, 4.5, 60.0)
	m.smoke(position + Vector3(0, 1.2, 0), 1.6, 25.0)

# --- Passagers --------------------------------------------------------------------
func enter(u: Unit) -> void:
	if not alive or riders.size() >= st.seats or u.aboard: return
	if ai:
		ai = false
		release()
		path = PackedVector3Array()
		wait = 0.0
		var c := m._spawn("civ", "civ", m.civ_stats(), position + Vector3(2, 0, 0))
		c.panic = 9.0
	u.stop()
	u.job = {}
	u.aboard = true
	u.ride = self
	u.visible = false
	riders.append(u)
	Sfx.at("click", position, 2)

func exit_all() -> void:
	var i := 0
	for u in riders.duplicate():
		var c := m.city.near_free(position + Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * 2.4)
		u.position = Vector3(c.x + 0.5, 0, c.y + 0.5)
		u.aboard = false
		u.ride = null
		u.visible = true
		i += 1
	riders.clear()
	dest = Vector3.INF
	path = PackedVector3Array()

func animate(d: float) -> void:
	body.set_instance_shader_parameter("tint", Color(1, 0.8, 0.6, 0.5 if since_hit < 0.06 and alive else 0.0))
	if riders.is_empty() or cool < -1.5: aim = Vector3.INF
	body.drive(d, position.distance_squared_to(m.focus) < 14400.0, alive, false, alt, not riders.is_empty() or ai, aim)
