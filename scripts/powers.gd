class_name Powers
extends Node3D
## Systèmes de terrain : Appel, Emprise, mots d'ordre, gadgets, navettes, butin, charges.

var m: Mission
var followers: Array[Unit] = []
var caller: Unit
var pulse := 0.0
var turned := 0          # Veilleurs retournés
var gripped := 0         # recours à l'Emprise pendant la mission
var veils := []          # {pos, t, r, node} nuit ou brume
var mines := []
var loot := []
var charges := []
var boats := []          # {pos, spr, path, riders, land}
var frag_found := 0
var money := 0
var gadget_left := {}
var supply_t := 0.0

func setup(mission: Mission) -> void:
	m = mission
	for o in m.ops: gadget_left[o] = 2
	for p in m.city.docks:
		var s := m.city.prop("barque", 1.0, p, m.city)
		s.rotation.y = m.city.berth(p)
		boats.append({"pos": p, "spr": s, "path": PackedVector3Array(), "riders": [], "land": Vector3.INF, "yaw": s.rotation.y})
	for i in C.volunteers(m.data.isle):
		var u := m._spawn("civ", "civ", m.civ_stats(), m.city.start + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
		rally(u, "appel")

## Garde l'objectif réalisable : de nouveaux passants ou une relève arrivent s'il en manque.
func _supply(d: float) -> void:
	supply_t -= d
	if supply_t > 0.0 or m.step >= m.data.steps.size(): return
	supply_t = 6.0
	var s: Dictionary = m.data.steps[m.step]
	if s.t == "raze":
		if charges.is_empty() and not m.ops.any(func(o): return o.alive and m.breacher(o) >= 0):
			for o in m.ops:
				if o.alive:
					for q in o.bag: if Arms.base(q.id) == "petard": q.ammo = Arms.of(q.id).ammo
			m.hud.toast("Marraine fait livrer des charges")
		return
	if s.t not in ["rally", "turn"]: return
	var l := m.leader()
	if l == null: return
	var civ := 0
	var gd := 0
	for u in m.units:
		if u.alive and u.team == "civ" and u.position.distance_to(l.position) < 80.0: civ += 1
		if u.alive and u.team == "guard" and u.kind == "guard" and u.position.distance_to(l.position) < 110.0: gd += 1
	var far := m.city.streets.filter(func(q): return q.distance_to(l.position) > 26.0 and q.distance_to(l.position) < 75.0)
	if far.is_empty(): return
	if civ + followers.size() < 14 and m.units.size() < 260:
		for i in 4: m._spawn("civ", "civ", m.civ_stats(), far.pick_random())
	if s.t == "turn" and gd < s.n - turned + 1:
		var p: Vector3 = far.pick_random()
		for i in 3: m.foe("guard", p + Vector3(i * 1.5, 0, 0))

func tick(d: float) -> void:
	_supply(d)
	followers = followers.filter(func(u): return is_instance_valid(u) and u.alive)
	_call(d)
	_veils(d)
	_boats(d)
	for q in mines.duplicate():
		for u in m.units:
			if u.team == "guard" and u.alive and u.kind != "drone" and u.position.distance_to(q.pos) < 2.2:
				q.node.queue_free()
				mines.erase(q)
				m.explode(q.pos, 5.0, 120.0, true)
				break
	for q in charges.duplicate():
		q.t -= d
		q.spr.set_instance_shader_parameter("power", 1.0 + sin(q.t * 25.0))
		if q.t <= 0.0:
			charges.erase(q)
			q.spr.visible = false
			q.light.visible = false
			m.explode(q.pos, q.get("blast", 6.5), q.get("dmg", 150.0), false, q.by if is_instance_valid(q.get("by")) else null, q.get("bore", -1.0), q.get("aimed", {}))
			if q.has("bore"):
				q.spr.queue_free()
				q.light.queue_free()
	for l in loot.duplicate():
		for o in m.ops:
			if o.alive and not o.aboard and o.position.distance_to(l.pos) < 1.6:
				if l.has("arm"):
					if not o.take(l.arm, l.ammo):
						if Arms.tier(l.arm) > 0 and o.bag.size() > Arms.SLOTS and not l.has("told"):
							l.told = true
							m.hud.toast("%s : sac plein pour « %s ». Posez une arme (I)" % [o.st.name, Arms.of(l.arm).name], Arms.tint(l.arm))
						continue
					m.hud.toast("%s ramasse : %s" % [o.st.name, Arms.of(l.arm).name], Arms.tint(l.arm))
					frag_found -= 1
				frag_found += 1
				l.node.queue_free()
				loot.erase(l)
				Sfx.at("click", o.position, 2)
				break

# --- Foule ---------------------------------------------------------------------
func call_radius() -> float:
	return 10.0 if C.tech.has("portevoix") else 7.0

func toggle_call() -> void:
	if caller:
		caller = null
		return
	for o in m.sel:
		if o.alive and o.energy > 10.0:
			caller = o
			o.body.gesture()
			Sfx.at("relay", o.position, -6)
			return
	m.hud.toast("Charge de lanterne insuffisante")

func _call(d: float) -> void:
	if caller == null: return
	if not caller.alive or caller.energy < 1.0:
		caller = null
		return
	caller.energy -= 4.0 * d
	pulse += d
	var beat := pulse > 1.1
	if beat:
		pulse = 0.0
		if not caller.moving: caller.body.gesture()
		m.shock(caller.position, call_radius(), Color(0.16, 0.09, 0.035))
	var lit := maxf(m.city.light_at(caller.position), m.flare_at(caller.position))
	var mood: float = 0.6 + C.hope[m.data.isle] / 125.0
	var tone := C.bonus(caller.kind, "voice") * mood
	for u in m.units:
		if not u.alive or u.position.distance_to(caller.position) > call_radius(): continue
		if u.team == "civ" and u.panic < 3.0:
			u.listen = 0.4
			u.conv += d * (0.2 + 0.34 * lit + 0.02 * followers.size()) * tone
		elif u.team == "guard" and followers.size() >= {"guard": 5, "heavy": 8}.get(u.kind, 999):
			# Le doute : une foule éclairée autour d'un Veilleur isolé.
			u.conv += d * 0.022 * mini(followers.size(), 12) * (0.35 + lit) * tone * (0.6 if u.kind == "heavy" else 1.0)
		if u.conv >= 1.0: rally(u, "appel")
	if beat:
		for u in m.units:
			if u.team == "guard" and u.alive and u.position.distance_to(caller.position) < call_radius() + 5.0:
				u.hear(caller.position)

func rally(u: Unit, how: String) -> void:
	if u.team == "guard":
		turned += 1
		if u.torch: u.torch.light_color = Color(1.0, 0.7, 0.35)
		m.hud.toast("Un Veilleur change de camp" if how == "appel" else "Un Veilleur vous obéit")
	u.team = "ally"
	u.bond = how
	u.bond_t = (75.0 if C.tech.has("ancre") else 40.0) if how == "emprise" else INF
	u.target = null
	u.forced = false
	u.detect = 0.0
	u.stun = 0.0
	u.conv = 0.0
	u.panic = 0.0
	u.visible = true
	u.state = Unit.PATROL
	u.stop()
	u.st.speed = maxf(u.st.speed, 4.3)
	u.body.set_instance_shader_parameter("rim_col", Color(1.0, 0.66, 0.25, 0.75) if how == "appel" else Color(0.7, 0.35, 1.0, 0.95))
	u.body.set_instance_shader_parameter("base", 0.22)
	followers.append(u)
	Sfx.at("heal" if how == "appel" else "emp", u.position, -6)

func grip_cost(o: Unit, u: Unit = null) -> float:
	return (75.0 if u and u.kind == "heavy" else 45.0) * C.bonus(o.kind, "grip")

func grip(o: Unit, u: Unit) -> bool:
	if u == null or not u.alive or u.team not in ["civ", "guard"] or u.kind in ["drone", "boss", "rhino", "fourgon"]: return false
	if o.energy < grip_cost(o, u) or o.position.distance_to(u.position) > 10.0 or not m.city.los(o.position, u.position): return false
	o.energy -= grip_cost(o, u)
	if o.body is Puppet: o.body.gesture()
	m.tracer(o.chest(), u.chest(), Color(0.7, 0.3, 1.0), 0.09)
	m.shock(u.position, 2.0, Color(0.7, 0.3, 1.0))
	gripped += 1
	rally(u, "emprise")
	# Les témoins prennent peur, et certains ralliés vous quittent.
	for w in m.units.duplicate():
		if w == u or not w.alive or w.position.distance_to(u.position) > 10.0: continue
		if w.team == "civ":
			w.panic = 8.0
			w.conv = 0.0
		elif w.team == "ally" and w.bond == "appel" and w.st.get("dmg", 0.0) == 0.0 and randf() < 0.3: leave(w)
	return true

func leave(u: Unit) -> void:
	eject(u)
	followers.erase(u)
	u.team = "civ"
	u.panic = 10.0
	u.bond = ""
	u.body.set_instance_shader_parameter("rim_col", Color(0, 0, 0, 0))

## Fin d'une Emprise : la personne s'effondre, sonnée. Un Veilleur redevient hostile.
func snap(u: Unit) -> void:
	eject(u)
	followers.erase(u)
	u.bond = ""
	u.stop()
	u.target = null
	if u.st.get("dmg", 0.0) > 0.0:
		u.team = "guard"
		u.stun = 4.0
		u.body.set_instance_shader_parameter("rim_col", Color(1.0, 0.3, 0.2, 0.45))
		if u.torch: u.torch.light_color = Color(1.0, 0.45, 0.38)
	else:
		leave(u)
		u.stun = 3.0
	m.hud.toast("L'Emprise se rompt")

func free_hands() -> Array:
	return followers.filter(func(u): return u.st.get("dmg", 0.0) == 0.0)

func barricade(p: Vector3) -> void:
	var need := 2 if C.tech.has("rempart") else 4
	var h := free_hands()
	if h.size() < need:
		m.hud.toast("Il faut %d habitants ralliés pour une barricade" % need)
		return
	var l := m.leader()
	var side := (p - l.position).cross(Vector3.UP).normalized()
	if side == Vector3.ZERO: side = Vector3.RIGHT
	var made := 0
	for k in [-1, 0, 1]:
		var c: Vector2i = m.city.cell(p + side * k * 2.2)
		var ok := true
		for dz in 2:
			for dx in 2:
				if m.city.at(c + Vector2i(dx, dz)) != City.FREE: ok = false
		for u in m.units:
			if u.alive and u.position.distance_to(Vector3(c.x + 1, 0, c.y + 1)) < 1.5: ok = false
		if not ok: continue
		for dz in 2:
			for dx in 2:
				m.city.setc(c + Vector2i(dx, dz), City.LOW)
				pass
		m.city.add_crate(c, m.city.prop("caisse", 1.0, Vector3(c.x + 1, 0, c.y + 1)))
		m.city.refresh(Rect2i(c, Vector2i(2, 2)))
		made += 1
	if made == 0:
		m.hud.toast("Pas la place ici")
		return
	for i in need: h[i].go(p - (p - l.position).normalized() * 2.0)
	Sfx.at("boom", p, -14)

func diversion(p: Vector3) -> void:
	var h := free_hands()
	if h.is_empty():
		m.hud.toast("Personne à envoyer")
		return
	for i in mini(3, h.size()):
		h[i].go(p)
		h[i].errand = 9.0
	m.shock(p, 8.0, Color(1.0, 0.8, 0.4))
	for u in m.units:
		if u.team == "guard" and u.alive and u.position.distance_to(p) < 20.0: u.hear(p)

# --- Gadgets ---------------------------------------------------------------------
func gadget(o: Unit, p: Vector3) -> void:
	if gadget_left[o] <= 0: return
	var v := p - o.position
	v.y = 0
	p = o.position + v.limit_length(12.0)
	gadget_left[o] -= 1
	match C.gear[o.kind]:
		"prisme":
			mines.append({"pos": p, "node": m.city.prop("baril", 0.45, p)})
		"luciole":
			var u := m._spawn("drone", "ally", {"hp": 70.0, "speed": 4.0, "dmg": 6.0, "rate": 3.0, "range": 12.0, "acc": 0.7, "pellets": 1, "snd": "smg"}, p)
			u.bond = "poste"
			u.bond_t = 35.0
			u.body.set_instance_shader_parameter("rim_col", Color(1.0, 0.66, 0.25, 0.9))
			if u.torch: u.torch.light_color = Color(1.0, 0.7, 0.35)
		"nuit", "fumee":
			var night: bool = C.gear[o.kind] == "nuit"
			var i := MeshInstance3D.new()
			var s := SphereMesh.new()
			var r := 9.0 if night else 4.5
			s.radius = r
			s.height = r * (0.5 if night else 1.0)
			i.mesh = s
			var mt := StandardMaterial3D.new()
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mt.albedo_color = Color(0.01, 0.01, 0.05, 0.45) if night else Color(0.5, 0.6, 0.68, 0.5)
			mt.roughness = 1.0
			i.material_override = mt
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.position = p
			add_child(i)
			veils.append({"pos": p, "t": 14.0 if night else 8.0, "r": r, "node": i, "night": night})
	Sfx.at("flare", p, -4)

func _veils(d: float) -> void:
	for v in veils.duplicate():
		v.t -= d
		v.node.scale = Vector3.ONE * clampf(v.t, 0.01, 1.0)
		if v.t <= 0.0:
			v.node.queue_free()
			veils.erase(v)

func dark_at(p: Vector3) -> bool:
	return veils.any(func(v): return v.night and v.pos.distance_to(p) < v.r)

## La brume coupe la ligne de vue.
func fogged(a: Vector3, b: Vector3) -> bool:
	for v in veils:
		if not v.night and Geometry3D.get_closest_point_to_segment(v.pos, a, b).distance_to(v.pos) < v.r * 0.8: return true
	return false

# --- Navettes ----------------------------------------------------------------------
func boat_at(p: Vector3) -> Dictionary:
	for b in boats:
		if b.pos.distance_to(p) < 3.4: return b
	return {}

func riding(who: Array) -> Dictionary:
	for b in boats:
		for o in who:
			if b.riders.has(o): return b
	return {}

func eject(u: Unit) -> void:
	if not u.aboard: return
	for b in boats: b.riders.erase(u)
	if u.ride:
		u.ride.riders.erase(u)
		u.ride = null
	u.aboard = false
	u.visible = true
	var c := m.city.near_free(u.position)
	u.position = Vector3(c.x + 0.5, 0, c.y + 0.5)

func board(b: Dictionary, o: Unit) -> void:
	o.job = {}
	if o.position.distance_to(b.pos) > 13.0: return
	o.stop()
	o.aboard = true
	o.visible = false
	b.riders.append(o)
	Sfx.at("click", o.position, 2)

func steer(b: Dictionary, p: Vector3) -> void:
	b.land = Vector3.INF
	var goal := p
	if m.city.walkable(p):
		b.land = p
	var w := m.city.near_water(goal)
	if w.x < 0 or (b.land != Vector3.INF and Vector3(w.x + 0.5, 0, w.y + 0.5).distance_to(p) > 9.0):
		m.hud.toast("La navette ne peut pas accoster ici")
		return
	for f in m.company():
		if not f.aboard and b.riders.size() < 12 and f.position.distance_to(b.pos) < 13.0: board(b, f)
	b.path = PackedVector3Array()
	for c in m.city.water.get_id_path(m.city.near_water(b.pos), w, true): b.path.append(Vector3(c.x + 0.5, 0, c.y + 0.5))

func _boats(d: float) -> void:
	var sp := 11.0 if C.tech.has("coque") else 7.5
	for b in boats:
		if not b.path.is_empty():
			var to: Vector3 = b.path[0] - b.pos
			to.y = 0
			if to.length() < 0.5:
				b.path.remove_at(0)
				if b.path.is_empty(): b.yaw = m.city.berth(b.pos, roundf(b.spr.rotation.y / (PI / 4)) * PI / 4)
			else:
				b.pos += to.normalized() * minf(sp * d, to.length())
				b.yaw = atan2(to.x, to.z)
		elif b.land != Vector3.INF and not b.riders.is_empty():
			var i := 0
			for o in b.riders:
				var c := m.city.near_free(b.pos.lerp(b.land, 0.7) + Vector3(i % 2, 0, i / 2))
				o.position = Vector3(c.x + 0.5, 0, c.y + 0.5)
				o.aboard = false
				o.visible = true
				i += 1
			b.riders = []
			b.land = Vector3.INF
		b.spr.rotation.y = lerp_angle(b.spr.rotation.y, b.yaw, 1.0 - exp(-2.5 * d))
		b.spr.position = b.pos + Vector3(0, -1.0 + sin(m.elapsed * 1.6 + b.pos.x) * 0.08, 0)
		for o in b.riders: o.position = Vector3(b.pos.x, 0, b.pos.z)

# --- Butin et charges ----------------------------------------------------------------
func drop(p: Vector3) -> void:
	var n := MeshInstance3D.new()
	var s := PrismMesh.new()
	s.size = Vector3(0.35, 0.6, 0.35)
	n.mesh = s
	n.material_override = m._glow(Color(0.3, 0.9, 1.0), 2.0)
	n.position = p + Vector3(0, 0.6, 0)
	add_child(n)
	loot.append({"pos": p, "node": n})

func drop_arm(p: Vector3, id: String) -> void:
	var r := Arms.tier(id)
	var n := Prop.make(Guns.name_of(Arms.base(id)), 1.7, "arm")
	n.position = p + Vector3(0.6, 0.35, 0.4)
	n.rotation = Vector3(-0.25, randf() * TAU, 0.0)
	n.set_instance_shader_parameter("base", 0.5)
	n.set_instance_shader_parameter("rim_col", Color(Arms.TINT[r] if r > 0 else Color(1.0, 0.7, 0.3), 0.9))
	add_child(n)
	if r > 0: _beam(n, p, r)
	loot.append({"pos": p, "node": n, "arm": id, "ammo": Arms.of(id).ammo / 2 + 1})

## Colonne de lumière à la couleur de la rareté, pour repérer une bonne pièce de loin.
func _beam(n: Node3D, p: Vector3, r: int) -> void:
	var b := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7 + 0.15 * r, 2.2 + 1.3 * r)
	b.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/loot_beam.gdshader")
	s.set_shader_parameter("col", Arms.TINT[r])
	b.material_override = s
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(b)
	b.top_level = true
	b.global_position = p + Vector3(0.6, q.size.y / 2.0, 0.4)
	if r > 1:
		var l := OmniLight3D.new()
		l.light_color = Arms.TINT[r]
		l.omni_range = 2.5 + r
		l.light_energy = 1.5
		n.add_child(l)
		l.top_level = true
		l.global_position = p + Vector3(0.6, 1.0, 0.4)
