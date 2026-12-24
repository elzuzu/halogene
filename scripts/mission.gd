class_name Mission
extends Node3D
## Déroulé d'une mission : ordres, caméra, combats, objectifs, éclairage.

var data: Dictionary
var city: City
var hud: Hud
var units: Array[Unit] = []
var close: Array[Unit] = []   # personnes proches de l'équipe ou de la caméra
var map_drag := false
var ops: Array[Unit] = []
var sel: Array[Unit] = []
var stealth := true
var paused := false
var aiming: Unit
var step := 0
var step_t := 0.0
var holding := false
var over := false
var wave_t := 0.0
var alarm := 0.0            # 0..3
var elapsed := 0.0
var intro := 0.0           # survol d'ouverture, en secondes restantes
var intro_a := Vector3.ZERO
var intro_b := Vector3.ZERO
const INTRO := 5.0
var auto := false          # campagne jouée de bout en bout par le pilote
var fell := 0              # passeurs tombés au moins une fois
var beats := []
var beat_t := 0.0
var lesson := -1           # étape de la première mission guidée
var cast_n := 0
var mood := {}
var bolt_t := 5.0          # prochain éclair
var bolt := 0.0
var sunrise := 0.0         # l'aube, après la chute de la Sentinelle
var kills := 0
var seen := false
var flares := []            # {pos, t, light}
var domes := []             # {pos, t, node}
var ilse: Unit
var boss: Unit
var pw: Powers
var rides: Array[Ride] = []
var hijacked := 0
var aim_mode := "abil"      # abil, grip, gadget, wall, lure
var noise_t := 0.0
var heavies := 0

var cam: Camera3D
var focus := Vector3.ZERO
var yaw := 0.6
var yaw_goal := 0.6
var dist := 40.0
var dist_goal := 40.0
var shake := 0.0
var env: Environment
var moon: DirectionalLight3D
var rain: GPUParticles3D
var drag_from := Vector2.INF
var dragging := false
var hover: Unit
var mouse_w := Vector3.ZERO
var last_us := 0
var fps_low := 0.0
var fx: Fx
var bot := false
var bot_t := 0.0
var bot_shot := 0
var night_min := 0
var vigil := false           # Nuit blanche : vagues, équipe pilotée au clavier
var steer := Vector3.ZERO
var swarm: Swarm
var surge: Surge

func _ready() -> void:
	randomize()
	auto = G.args.has("saga")
	bot = G.args.has("bot") or auto
	if G.args.has("bot"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1600, 900))
		G.current = int(G.args.bot) - 1
		var lv := int(G.args.get("ups", "0"))
		for k in G.ups: G.ups[k] = [lv, lv, lv]
		if G.args.has("lv"):
			for k in C.crew: C.crew[k].merge(C.sheet(k, int(G.args.lv)), true)
	vigil = G.night >= 0
	if vigil: G.current = G.NIGHTS[G.night].map
	data = G.night_data() if vigil else G.MISSIONS[G.current]
	Engine.time_scale = 1.0
	mood = {} if vigil else Saga.MOODS[G.current]
	_environment()
	_weather()
	city = City.new()
	add_child(city)
	city.build(data)
	if vigil: city.start = _heart()
	fx = Fx.new()
	add_child(fx)
	for q in G.OPS:
		if C.vacant(q.id): continue
		var i := ops.size()
		var s: Dictionary = q.duplicate()
		s.name = C.who(s.id).to_upper()
		var u: Array = G.ups[s.id]
		var mul := {"dmg": (1.0 + 0.18 * u[0]) * C.bonus(s.id, "dmg")}
		for k in ["rate", "range", "acc", "crit", "leech", "fire", "soul", "rage"]: mul[k] = C.bonus(s.id, k)
		s.hp *= 1.0 + 0.2 * u[1]
		s.regen = (1.0 + 0.25 * u[2]) * C.bonus(s.id, "regen")
		for k in ["hp", "speed", "cost"]: s[k] *= C.bonus(s.id, k)
		for k in ["hide", "sat", "job", "tough", "heal", "bleed"]: s[k] = C.bonus(s.id, k)
		if C.wounded.has(s.id): s.hp *= 0.65
		var o := _spawn(s.id, "op", s, city.start + Vector3([-1, 1, -1, 1][i], 0, [-1, -1, 1, 1][i]))
		o.idx = i
		o.mul = mul
		o.walk = s.speed
		o.bag = [{"id": "sig", "ammo": -1}]
		for id in C.loadout[s.id]:
			if id != "" and not G.args.has("bot"): o.bag.append({"id": id, "ammo": Arms.of(id).ammo})
		if data.has("issue") and not vigil:
			# Matériel confié pour la mission, repris au retour.
			o.bag.append({"id": data.issue, "ammo": Arms.W[data.issue].ammo})
			o.bag.back().issued = true
		o.arm(0)
		o.kits = 3 if C.tech.has("trousse") else 2
		ops.append(o)
		sel.append(o)
	for s in ([] if vigil else city.spawns):
		var u := foe("fourgon" if s.kind == "convoy" else s.kind, s.pos)
		if s.kind == "convoy": u.set_meta("convoy", true)
		if s.kind == "boss":
			boss = u
		if s.kind == "heavy":
			heavies += 1
			u.set_meta("mark", true)
	# Rondes isolées, plus nombreuses à mesure que la campagne avance.
	var beat := city.streets.filter(func(s): return s.distance_to(city.start) > 28.0)
	beat.shuffle()
	for s in beat.slice(0, 0 if vigil else (26 if C.hope[data.isle] >= 20 else 46)):
			var g := foe("guard", s)
			if G.current >= 7 and randf() < 0.1: _grenadier(g)
	for q in city.garage:
		var place := city.park(q.pos)
		var r := add_ride(q.kind, place[0])
		r.facing = place[1]
		r.rotation.y = r.facing
	# Circulation civile, là où les rues le permettent.
	for i in (0 if vigil else 30):
		var q: Vector2i = city.roads.keys().pick_random()
		var p := city.mc(q.x, q.y)
		if rides.size() - city.garage.size() < 12 and p.distance_to(city.start) > 14.0 and city.roads[q].size() == 2 and rides.all(func(r): return r.position.distance_to(p) > 12.0): add_ride("berline", p).cruise()
	for i in (24 if vigil else 90):
		var p: Vector3 = (city.street_near(city.start, 60.0) if i % 3 == 0 else city.streets.pick_random()) + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		_spawn("civ", "civ", civ_stats(), p)
	if city.captive != Vector3.INF and not vigil:
		ilse = _spawn("ilse", "npc", {"hp": 120.0, "speed": 4.4, "range": 0.0}, city.captive)
	for p in ([] if vigil else city.engineers):
		var e := _spawn("ilse", "civ", {"hp": 60.0, "speed": 2.2, "range": 8.0}, p)
		e.engineer = true
		e.body.set_instance_shader_parameter("tint", Color(0.2, 0.9, 0.8, 0.18))
		e.body.set_instance_shader_parameter("rim_col", Color(0.3, 0.95, 0.85, 0.7))
	hud = Hud.new()
	hud.m = self
	var cl := CanvasLayer.new()
	add_child(cl)
	cl.add_child(hud)
	focus = city.start
	pw = Powers.new()
	add_child(pw)
	pw.setup(self)
	if G.embers or vigil:
		swarm = Swarm.new()
		add_child(swarm)
		swarm.setup(self)
		surge = Surge.new()
		add_child(surge)
		surge.setup(self)
	if vigil:
		stealth = false
		dist_goal = 46.0
		env.ambient_light_energy = 0.85
		moon.light_energy = 1.15
		for o in ops: o.facing = randf() * TAU
	city.veiled = pw.dark_at
	Sfx.music({"calm": 0.55, "rain": _wet()})
	last_us = Time.get_ticks_usec()
	if not bot and not vigil:
		# On regarde vers la ville, pas vers la mer, et l'on survole le chemin à faire.
		var to := Vector3(city.w * 0.5, 0, city.h * 0.5) - city.start
		if to.length() > 12.0:
			yaw_goal = atan2(-to.x, -to.z)
			yaw = yaw_goal
			moon.rotation.y += yaw - 0.6      # la lune garde sa place par rapport à la vue
		intro_b = city.start + to.limit_length(5.0)
		var g := goals()
		intro_a = g[0] if not g.is_empty() else intro_b + to.limit_length(40.0)
		intro = INTRO
		focus = intro_a
	for i in data.radio.size(): hud.say(C.say(data.radio[i]), 1.5 + 9.5 * i + intro)
	if not vigil:
		beats = Saga.BEATS[G.current].duplicate()
		if G.current == 0 and not bot and not G.done.has(0) and G.cycle == 0: lesson = 0
		if C.tier(2): for o in ops: o.mul.dmg *= 1.1
		if surge and C.tier(0): surge.rerolls += 1
		if surge and C.tier(1): surge.due += 1
	if bot:
		stealth = false
		dist_goal = float(G.args.get("zoom", "40"))
		Engine.time_scale = float(G.args.get("speed", "3"))

## La Nuit blanche se joue au cœur de la carte : la rue ouverte la plus proche du centre.
func _heart() -> Vector3:
	var mid := Vector3(city.w * 0.5, 0, city.h * 0.5)
	var best := city.start
	var bs := INF
	for s in city.streets:
		if not city.walkable(s): continue
		var free := 0
		for z in range(-10, 11, 2): for x in range(-10, 11, 2): if city.walkable(s + Vector3(x, 0, z)): free += 1
		var v := s.distance_to(mid) - free * 0.6
		if v < bs:
			bs = v
			best = s
	return best

func add_ride(k: String, p: Vector3) -> Ride:
	var q := Ride.new()
	add_child(q)
	q.setup(self, k, p)
	rides.append(q)
	return q

func _grenadier(g: Unit) -> void:
	g.st.erase("salvo")
	g.st.merge({"name": "Veilleur au lance-verre", "gun": "verrier", "speed": 3.8, "acc": 0.62, "dmg": 34.0, "rate": 0.28, "range": 15.0, "snd": "launch", "fx": {"blast": 3.0, "bore": 130.0}}, true)
	g.set_meta("arm", "verrier")

## Élite : un modificateur au hasard, plus de vitalité, plus d'expérience et un butin assuré.
func promote(g: Unit, id := "") -> void:
	var e: Dictionary = Arms.ELITE.pick_random()
	for q in Arms.ELITE: if q.id == id: e = q
	g.elite = e
	g.hp_max *= 1.7
	g.hp = g.hp_max
	g.st.name += " " + e.name
	for k in ["rate", "speed", "range"]: g.st[k] *= e.get(k, 1.0)
	g.st.acc = minf(0.95, g.st.acc + e.get("acc", 0.0))
	if e.has("tough"): g.st.tough = e.tough
	if e.has("regen"): g.st.heal_s = e.regen
	g.body.scale *= 1.12
	g.body.set_instance_shader_parameter("rim_col", Color(e.col, 1.0))
	g.body.set_instance_shader_parameter("base", 0.24)
	if g.torch: g.torch.light_color = e.col.lerp(Color(1.0, 0.45, 0.38), 0.4)

## Ceux qui montent avec vous : ralliés et Ilse une fois libre.
func company() -> Array:
	var a: Array = pw.followers.filter(func(u): return u.kind != "drone")
	if ilse and ilse.alive and ilse.job.has("free"): a.append(ilse)
	return a

## Ligne de vue ; un glisseur en vol voit et se voit par-dessus les toits.
func sight(a: Unit, b: Unit) -> bool:
	if (a.ride and a.ride.alt > 3.0) or (b.ride and b.ride.alt > 3.0): return true
	return city.los(a.position, b.position)

func civ_stats() -> Dictionary:
	return {"hp": 25.0, "speed": randf_range(1.7, 2.5), "range": 8.0}

func noise(p: Vector3, r: float, d: float) -> void:
	noise_t -= d
	if noise_t > 0.0: return
	noise_t = 1.5
	Sfx.at("alert", p, -12)
	for u in units:
		if u.team == "guard" and u.alive and u.position.distance_to(p) < r: u.hear(p)

func _spawn(k: String, t: String, s: Dictionary, p: Vector3) -> Unit:
	var u := Unit.new()
	add_child(u)
	var c := city.near_free(p)
	u.setup(self, k, t, s, Vector3(c.x + 0.5, 0, c.y + 0.5))
	units.append(u)
	return u

func foe(k: String, p: Vector3) -> Unit:
	var s: Dictionary = G.FOES[k].duplicate()
	if G.hard:
		s.hp *= 1.25
		s.dmg *= 1.35
	s.hp *= 1.0 + 0.3 * G.cycle
	s.dmg *= 1.0 + 0.15 * G.cycle
	if Arms.FOE.has(k):
		var id := Arms.foe_arm(k, G.current)
		var w: Dictionary = Arms.FOE[k][id].duplicate()
		w.erase("w")
		w.erase("from")
		var up := (1.35 if G.hard else 1.0) * (1.0 + 0.15 * G.cycle)
		if w.has("dmg"): w.dmg *= up
		if w.has("hp"): w.hp *= (1.25 if G.hard else 1.0) * (1.0 + 0.3 * G.cycle)
		s.merge(w, true)
		s.gun = id
	var u := _spawn(k, "guard", s, p)
	if Arms.FOE.has(k) and G.current > 0 and randf() < 0.035 + 0.007 * G.current: promote(u)
	return u

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.025, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.44, 0.66)
	env.ambient_light_energy = 0.55
	# La ville alentour ne se voit que dans les vitres et les flaques.
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = G.img("arch/envcity")
	pano.energy_multiplier = 0.8
	env.sky = Sky.new()
	env.sky.sky_material = pano
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.07, 0.14)
	env.fog_density = 0.0035
	env.ssao_enabled = G.quality >= 1
	env.ssao_intensity = 2.5
	env.ssil_enabled = G.quality >= 2      # vitrines et néons éclairent la rue
	env.ssil_radius = 7.0
	env.ssil_intensity = 1.6
	env.ssr_enabled = G.quality >= 1
	env.ssr_max_steps = 48
	env.volumetric_fog_enabled = G.quality >= 2
	env.volumetric_fog_density = 0.011
	env.volumetric_fog_albedo = Color(0.6, 0.8, 0.88)
	env.volumetric_fog_length = 90.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.18
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.rotation = Vector3(-0.95, 0.9, 0)
	moon.light_color = Color(0.5, 0.74, 0.95)
	moon.light_energy = 0.75
	moon.light_specular = 0.35
	moon.light_volumetric_fog_energy = 0.35
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 110.0
	add_child(moon)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.far = 420.0
	add_child(cam)
	cam.make_current()
	rain = GPUParticles3D.new()
	rain.amount = 2600 if G.quality >= 1 else 900
	rain.lifetime = 0.9
	rain.preprocess = 1.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(32, 1, 32)
	pm.direction = Vector3(0.12, -1, 0.05)
	pm.spread = 1.5
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3.ZERO
	rain.process_material = pm
	var q := BoxMesh.new()
	q.size = Vector3(0.012, 0.75, 0.012)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.6, 0.8, 0.9, 0.17)
	q.material = rm
	rain.draw_pass_1 = q
	rain.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

## Ambiance de la mission : couleurs, brume, pluie, neige ou cendres, orage.
func _weather() -> void:
	if mood.is_empty(): return
	env.ambient_light_color = mood.amb
	env.fog_light_color = mood.fog
	env.fog_density = mood.dens
	env.background_color = Color(mood.fog) * 0.5
	env.volumetric_fog_density = mood.get("vol", 0.011)
	env.volumetric_fog_albedo = Color(mood.moon).lerp(Color.WHITE, 0.4)
	moon.light_color = mood.moon
	moon.light_energy = mood.get("e", 0.75)
	moon.rotation.y = mood.get("yaw", 0.9)
	var pm: ParticleProcessMaterial = rain.process_material
	if mood.has("flake"):
		rain.amount = 1500 if G.quality >= 1 else 500
		rain.lifetime = 7.0
		rain.preprocess = 7.0
		pm.direction = Vector3(0.35, -1, 0.15)
		pm.spread = 22.0
		pm.initial_velocity_min = 2.2
		pm.initial_velocity_max = 4.0
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 1.2
		pm.turbulence_influence_min = 0.05
		pm.turbulence_influence_max = 0.18
		pm.scale_min = 0.5
		pm.scale_max = 1.6
		var q := QuadMesh.new()
		q.size = Vector2(0.075, 0.075)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		fm.albedo_texture = _soft()
		fm.albedo_color = Color(mood.flake) * Color(mood.get("glow", 1.0), mood.get("glow", 1.0), mood.get("glow", 1.0), 1.0)
		q.material = fm
		rain.draw_pass_1 = q
	else:
		rain.amount_ratio = mood.get("rain", 1.0)
		rain.visible = mood.get("rain", 1.0) > 0.0
		pm.direction = Vector3(0.12 + mood.get("slant", 0.0), -1, 0.05)

static func _soft() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func _wet() -> float:
	return 0.08 if mood.has("flake") else 0.35 * float(mood.get("rain", 1.0))

## Éclairs, puis lever du jour quand le Phare tombe.
func _sky(d: float) -> void:
	if mood.has("storm") and sunrise <= 0.0:
		bolt_t -= d
		if bolt_t <= 0.0:
			bolt_t = randf_range(0.6, 1.5) * float(mood.storm)
			bolt = 1.0
			get_tree().create_timer(randf_range(0.4, 1.4)).timeout.connect(func(): Sfx.at("thunder", focus, randf_range(-10.0, -3.0)))
	if bolt > 0.0:
		bolt = maxf(0.0, bolt - d * 2.6)
		var k := bolt * (0.55 + 0.45 * signf(sin(bolt * 34.0)))
		moon.light_energy = float(mood.get("e", 0.75)) + k * 3.2
		env.ambient_light_energy = 0.55 + k * 0.7
	if sunrise > 0.0:
		sunrise += d
		var k := smoothstep(0.0, 5.0, sunrise)
		moon.light_color = Color(mood.moon).lerp(Color(1.0, 0.72, 0.42), k)
		moon.light_energy = lerpf(1.1, 3.4, k)
		moon.rotation.x = lerpf(-0.95, -0.5, k)
		env.ambient_light_color = Color(mood.amb).lerp(Color(0.52, 0.5, 0.82), k)
		env.ambient_light_energy = lerpf(0.55, 0.8, k)
		env.fog_light_color = Color(mood.fog).lerp(Color(0.16, 0.1, 0.12), k)
		rain.amount_ratio = 0.45 * (1.0 - k)

## Rebondissements du récit.
func _story(d: float) -> void:
	beat_t -= d
	if beat_t > 0.0 or beats.is_empty(): return
	beat_t = 0.4
	for q in beats.duplicate():
		if not _due(q.at[0], q.at[1]): continue
		beats.erase(q)
		var n := 0
		for l in q.get("say", []):
			hud.say(C.say(l), 0.3 + n * 0.1)
			n += 1
		if q.has("wave"): _reinforce(q.wave)
		if q.has("moths") and swarm:
			swarm.fresh()
			var l := leader()
			if l: swarm.flight(l.position, q.moths)
			hud.toast("Un vol de Phalènes approche", Color("ff5fa8"))
		return

func _due(k: String, v: float) -> bool:
	match k:
		"step": return step >= int(v)
		"relays": return city.relays.filter(func(r): return r.on).size() >= int(v)
		"done": return (city.terminals + city.vaults + city.kilns).filter(func(r): return r.on).size() >= int(v)
		"crowd": return pw.followers.size() >= int(v)
		"turned": return pw.turned >= int(v)
		"hold": return holding and step_t >= v
		"towers": return city.towers.size() <= int(v)
		"convoy": return units.filter(func(u): return u.has_meta("convoy") and u.alive).size() <= int(v)
		"marks": return step > 0 and units.filter(func(u): return u.has_meta("mark") and u.alive and u.team == "guard").size() <= int(v)
		"boss": return boss != null and boss.hp <= boss.hp_max * v
	return false

## Bilan utile aux défis.
func tally() -> Dictionary:
	return {"t": elapsed, "fell": fell, "kills": kills, "rel": city.relays.filter(func(r): return r.on).size(), "rels": city.relays.size(), "grip": pw.gripped,
		"kept": pw.followers.filter(func(u): return u.bond == "appel").size(), "razed": city.razed, "hijack": hijacked}

# --- Boucle -------------------------------------------------------------------
func _process(d: float) -> void:
	var now := Time.get_ticks_usec()
	var rd := minf((now - last_us) / 1e6, 0.05)      # temps réel : la caméra vit pendant la pause
	last_us = now
	d = minf(d, 0.12)
	if intro > 0.0:
		intro = maxf(0.0, intro - rd)
		var k := smoothstep(0.0, 1.0, clampf((INTRO - 1.4 - intro) / (INTRO - 1.4), 0.0, 1.0))
		focus = intro_a.lerp(intro_b, k)
		dist = lerpf(54.0, dist_goal, k)
		env.ambient_light_energy = 0.55 + 0.6 * (1.0 - k)
		moon.light_energy = float(mood.get("e", 0.75)) + 0.7 * (1.0 - k)
	_camera(rd)
	var pl := cam.get_frustum()
	var ad := 0.0 if paused else d
	for u in units:
		if is_instance_valid(u) and u.position.distance_squared_to(focus) < 14400.0:
			var o: Vector3 = u.position + Vector3(0, 1.2, 0)
			u.animate(ad, pl.all(func(q): return q.distance_to(o) < (8.0 if u.kind == "boss" else 3.5)))
	for q in rides: q.animate(ad)
	if paused or over or intro > 0.0:
		return
	elapsed += d
	if Engine.get_process_frames() % 10 == 0 or close.is_empty(): _sort_near()
	for u in units.duplicate():
		if not is_instance_valid(u): continue
		if u.near or u.team == "op":
			u.tick(d)
			continue
		# Loin de l'équipe, la ville vit au ralenti de calcul, pas de vitesse.
		u.lag += d
		if u.lag >= 0.2:
			var t := minf(u.lag, 0.3)
			u.lag = 0.0
			u.tick(t)
	for q in rides: q.tick(d)
	_lighting(d)
	_fields(d)
	pw.tick(d)
	if surge:
		swarm.tick(d)
		surge.tick(d)
	_visibility(d)
	_objectives(d)
	_alarm(d)
	_sky(d)
	_story(d)
	for b in get_tree().get_nodes_in_group("boat"):
		b.position.y = -1.0 + sin(elapsed * 1.1 + b.position.x) * 0.09
	if bot:
		_bot(d)

func _sort_near() -> void:
	close.clear()
	for u in units:
		var v := u.position.distance_squared_to(focus) < 3600.0
		for o in ops:
			if v: break
			v = o.alive and o.position.distance_squared_to(u.position) < 4900.0
		if v and not u.near: u.lag = 0.0
		elif u.near and not v: u.lag = randf() * 0.2
		u.near = v
		if v: close.append(u)

func _camera(rd: float) -> void:
	var mv := Vector2.ZERO
	if not over:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv.y -= 1
		if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv.y += 1
		if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv.x -= 1
		if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv.x += 1
		if Input.is_key_pressed(KEY_C): yaw_goal += rd * 1.8
		if Input.is_key_pressed(KEY_V): yaw_goal -= rd * 1.8
		if DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN and not bot and not vigil:
			var mp := get_viewport().get_mouse_position()
			var vs := get_viewport().get_visible_rect().size
			if mp.x < 4: mv.x -= 1
			if mp.x > vs.x - 5: mv.x += 1
			if mp.y < 4: mv.y -= 1
			if mp.y > vs.y - 5: mv.y += 1
	if vigil:
		steer = Vector3(mv.x, 0, mv.y).normalized().rotated(Vector3.UP, yaw) if mv != Vector2.ZERO and not paused else (steer if bot else Vector3.ZERO)
		var l := leader()
		if l: focus = focus.lerp(l.position + steer * 2.0, 1.0 - exp(-6.0 * rd))
	elif mv != Vector2.ZERO:
		mv = mv.normalized() * rd * dist * 0.85
		focus += Vector3(mv.x, 0, mv.y).rotated(Vector3.UP, yaw)
	focus.x = clampf(focus.x, 4, city.w - 4)
	focus.z = clampf(focus.z, 4, city.h - 4)
	yaw = lerp_angle(yaw, yaw_goal, 1.0 - exp(-9 * rd))
	dist = lerpf(dist, dist_goal, 1.0 - exp(-9 * rd))
	shake = maxf(0.0, shake - rd * 1.6)
	var pitch := lerpf(0.72, 0.98, inverse_lerp(16, 58, dist))
	var off := Vector3(0, sin(pitch), cos(pitch)) * dist
	var tgt := cam.position.lerp(focus + off.rotated(Vector3.UP, yaw), 1.0 - exp(-14 * rd))
	cam.position = tgt if elapsed > 0.1 else focus + off.rotated(Vector3.UP, yaw)
	cam.rotation = Vector3(-pitch, yaw, 0)
	var s2 := shake * shake * float(G.quake)
	cam.h_offset = sin(Time.get_ticks_msec() * 0.061) * s2 * 0.6
	cam.v_offset = sin(Time.get_ticks_msec() * 0.083) * s2 * 0.6
	rain.position = focus + Vector3(0, 21, 0)
	mouse_w = ground(get_viewport().get_mouse_position())
	hover = pick(get_viewport().get_mouse_position())
	_cutaway(rd)

func ground(sp: Vector2) -> Vector3:
	var o := cam.project_ray_origin(sp)
	var n := cam.project_ray_normal(sp)
	return o + n * (-o.y / minf(n.y, -0.01))

func _cutaway(rd: float) -> void:
	var pts: Array[Vector3] = []
	for u in units:
		if u.position.distance_to(focus) > dist * 1.4 + 10.0: continue
		if u.alive and (u.team in ["op", "ally"] or (u.team == "guard" and u.visible) or u.kind == "ilse"):
			pts.append(u.position + Vector3(0, 0.9, 0))
		elif u.team == "op" and u.down_t > 0.0:
			pts.append(u.position + Vector3(0, 0.5, 0))
	pts.append(mouse_w)
	if intro > 1.0: pts.clear()      # survol : la ville reste entière
	for b in city.buildings:
		var hide_ := false
		var bx: AABB = b.box.grow(0.4)
		var seen_: bool = absf(bx.position.x + 4.0 - focus.x) < dist * 1.5 + 12.0 and absf(bx.position.z + 4.0 - focus.z) < dist * 1.5 + 12.0
		if not seen_ and b.cut > b.h: continue
		# Caméra tout près d'une tour : elle s'ouvre avant qu'on y entre, sinon l'écran devient noir.
		if bx.grow(3.0).has_point(cam.position): hide_ = true
		for p in (pts if seen_ and not hide_ else []):
			if bx.intersects_segment(p, cam.position):
				hide_ = true
				break
		var goal: float = 0.9 if hide_ else b.h + 1.0
		var c: float = b.cut
		if c > b.h + 1.0:
			c = b.h + 1.0
		c = goal if bx.grow(0.6).has_point(cam.position) else lerpf(c, goal, 1.0 - exp(-8.0 * rd))
		if absf(c - goal) < 0.02:
			c = goal
		if c != b.cut:
			b.cut = c
			for q in b.parts:
				q.set_instance_shader_parameter("cut", c if c < b.h + 0.9 else 200.0)
			for q in b.props:
				q.visible = c >= q.position.y

func _lighting(d: float) -> void:
	for i in city.relays.size():
		city.zone_lit[i] = move_toward(city.zone_lit[i], 1.0 if city.relays[i].on or sunrise > 0.0 else 0.0, d * 0.45)
	for l in city.lamps:
		var z: float = 0.0 if l.zone < 0 else city.zone_lit[l.zone]
		# L'allumage se propage depuis le relais.
		if l.zone >= 0:
			z = clampf(z * 2.2 - l.pos.distance_to(city.relays[l.zone].pos) / 28.0, 0.0, 1.0)
		if pw.dark_at(l.pos): z = 0.0
		if l.get("z", -1.0) == z and (z <= 0.0 or z >= 1.0): continue
		l.z = z
		var e := z * 7.0
		if z > 0.0 and z < 1.0 and randf() < 0.3:
			e *= 0.2
		l.light.light_energy = e
		l.light.visible = e > 0.01
		l.spr.set_instance_shader_parameter("power", z if e > 0.0 else 0.0)
	for b in city.buildings:
		var z: float = 0.0 if b.zone < 0 else city.zone_lit[b.zone]
		if b.get("z", -1.0) == z: continue
		b.z = z
		for q in b.parts:
			q.set_instance_shader_parameter("lit", z)
	for s in city.signs:
		var z: float = 0.0 if s.zone < 0 else city.zone_lit[s.zone]
		if s.get("z", -1.0) == z: continue
		s.z = z
		s.node.set_instance_shader_parameter("lit", z)
	for r in city.relays:
		var g: float = 1.0 if r.on else clampf(r.prog, 0, 1) * 0.5
		r.spr.set_instance_shader_parameter("power", 0.15 + 1.6 * g + (0.0 if r.on else 0.12 * sin(elapsed * 3.0)))
		r.light.light_energy = 0.8 + 5.0 * g
	for l in get_tree().get_nodes_in_group("beam"):
		l.rotation.y += d * 0.35

func flare_at(p: Vector3) -> float:
	for f in flares:
		if f.pos.distance_to(p) < 7.5:
			return 1.0
	return 0.0

func _fields(d: float) -> void:
	for f in flares.duplicate():
		f.t -= d
		f.light.light_energy = 9.0 * clampf(f.t, 0, 1) * randf_range(0.85, 1.0)
		for o in ops:
			if o.alive and o.position.distance_to(f.pos) < 7.0:
				o.hp = minf(o.hp_max, o.hp + 5.0 * d)
				if o.kind != "fanal":
					o.energy = minf(100, o.energy + 9.0 * d)
		if f.t <= 0:
			f.light.queue_free()
			flares.erase(f)
	for f in domes.duplicate():
		f.t -= d
		f.node.scale = Vector3.ONE * minf(1.0, minf((9.0 - f.t) * 5.0, f.t * 4.0) + 0.001)
		if f.t <= 0:
			f.node.queue_free()
			domes.erase(f)

func _visibility(d: float) -> void:
	for u in units:
		if u.team != "guard":
			continue
		u.think += 0.0
		if Engine.get_process_frames() % 6 == u.get_index() % 6:
			var v := u.kind == "boss"
			for o in (ops if u.near else []):
				if v:
					break
				if o.alive and o.position.distance_to(u.position) < (30.0 if city.light_at(u.position) > 0.5 else 24.0) and city.los(o.position, u.position):
					v = true
			u.shown = v
			u.visible = v
			if u.torch:
				u.torch.visible = v and u.stun <= 0.0 and u.alive

func _alarm(d: float) -> void:
	var fight := vigil
	for u in units:
		if u.team == "guard" and u.alive and u.state == Unit.COMBAT:
			fight = true
			break
	if sunrise > 0.0: Sfx.music({"dawn": 0.8})
	elif vigil: Sfx.music({"night": 0.62, "rain": 0.25})
	elif fight and boss: Sfx.music({"boss": 0.66, "rain": _wet()})
	else: Sfx.music({"calm": 0.0 if fight else 0.55, "combat": 0.6 if fight else 0.0, "rain": _wet()})
	if holding or vigil or sunrise > 0.0:
		return
	if fight:
		alarm = minf(3.0, alarm + d * 0.045)
		wave_t += d
		if wave_t > 38.0 - alarm * 4.0:
			wave_t = 0.0
			_reinforce(1 + int(alarm))
	else:
		alarm = maxf(0.0, alarm - d * 0.05)

func _reinforce(n: int) -> void:
	var l := leader()
	if l == null:
		return
	var alive_n := 0
	var big := 0
	for u in units:
		if u.team == "guard" and u.alive and u.position.distance_to(l.position) < 70.0:
			alive_n += 1
			if u.kind == "heavy": big += 1
	if alive_n > (26 if holding else 14):
		return
	var c: Array[Vector3] = []
	for s in city.streets:
		var dd := s.distance_to(l.position)
		if dd > 26.0 and dd < 60.0 and not city.los(s, l.position):
			c.append(s)
	if c.is_empty():
		c = city.streets
	var p: Vector3 = c.pick_random()
	hud.toast("Renforts du Ténor en approche")
	Sfx.at("alert", l.position, -6)
	for i in n + 1:
		var k := "guard"
		if big < 2 and randf() < 0.1 * alarm + 0.04:
			k = "heavy"
			big += 1
		elif randf() < 0.22: k = "drone"
		var u := foe(k, p + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
		u.state = Unit.COMBAT
		u.search_t = 25.0
		u.last_seen = l.position

func leader() -> Unit:
	for o in ops:
		if o.alive:
			return o
	return null

func nearest_foe(o: Unit) -> Unit:
	var best: Unit = null
	var bd := INF
	for u in units:
		if u.team == "guard" and u.alive and u.shown:
			var dd := o.position.distance_to(u.position)
			if pw.fogged(o.position, u.position): continue
			if u.kind == "boss" and boss_exposure() < 0.4:
				dd += 12.0
			if dd < bd and o._can_hit(u):
				bd = dd
				best = u
	return best

func boss_exposure() -> float:
	var n := 0
	for r in city.relays:
		if r.on: n += 1
	return lerpf(0.06, 1.0, float(n) / maxf(1, city.relays.size()))

func guard_alarm(g: Unit, src: Unit) -> void:
	if not seen:
		seen = true
	if stealth and src.team == "op":
		stealth = false
		hud.toast("Repérés ! Feu à volonté")
	Sfx.at("alert", g.position, -8)
	for u in units:
		if u.team == "guard" and u.alive and u.state != Unit.COMBAT and u.position.distance_to(g.position) < 15.0:
			u.state = Unit.COMBAT
			u.search_t = 8.0
			u.last_seen = src.position
			u.detect = 1.0

# --- Tirs et effets -------------------------------------------------------------
func shoot(a: Unit, t: Unit) -> void:
	var w: Dictionary = a.st.get("fx", {})
	a.body.shot()
	var from := a.muzzle.global_position + Vector3(0, a.ride.alt if a.ride else 0.0, 0)
	if w.has("blast"):
		if w.has("fuse"):
			fire_point(a, t.position, w)
		else:
			Sfx.at(a.st.snd, a.position)
			fx.muzzle(from, a.fwd(), Guns.M.verrier, Color(1.0, 0.45, 0.2) if a.team == "guard" else Guns.M.verrier.col)
			fx.smoke("fumee", from - a.fwd() * 1.7, 7, 1.0, -a.fwd(), 24.0, 4.0, Vector2(0.4, 0.9))
			launch(a.barrel(), t.position, {"blast": w.blast, "bore": w.bore, "dmg": a.st.dmg}, a)
		if a.team == "op": a.spend()
		_heard(a)
		return
	var col := Color(1.0, 0.62, 0.25) if a.team != "guard" else Color(1.0, 0.18, 0.15)
	var x := a.st if a.team == "op" else {}
	var arm := Guns.name_of(a._gun()) if a.body is Puppet else ""
	var look: Dictionary = Guns.M.get(arm, {})
	if not look.is_empty(): col = look.col if a.team != "guard" else col.lerp(look.col, 0.0 if arm == "veilleuse" else 0.4)
	Sfx.at(a.st.snd, a.position, -4.0)
	fx.muzzle(from, (t.chest() - from).normalized(), look, col)
	var dd := a.position.distance_to(t.position)
	var ambush := a.team == "op" and t.team == "guard" and t.state != Unit.COMBAT
	for i in a.st.pellets:
		var p: float = a.st.acc * (1.15 - 0.45 * dd / a.st.range)
		if a.moving: p *= 0.75
		if a.team == "op": p += [0.15, 0.0, -0.1][a.tempo]
		if city.cover(t.position, a.position) and a.kind != "drone" and t.kind != "boss" and not t.ride: p *= 0.5
		if _parked(t, a): p *= 0.5
		if ambush: p = 1.0
		var hit := randf() < p
		var to := t.chest() + Vector3(randf_range(-0.2, 0.2), randf_range(-0.3, 0.3), randf_range(-0.2, 0.2))
		if not hit:
			to += Vector3(randf_range(-1.6, 1.6), randf_range(-0.9, 0.6), randf_range(-1.6, 1.6))
			to += (to - from).normalized() * 2.0
		var end := to
		if not hit and to.y < from.y:      # le coup manqué finit sa course au sol
			var far := (from.y - 0.05) / (from.y - to.y)
			if from.distance_to(to) * (far - 1.0) < 6.0:
				end = from + (to - from) * far
				if look.get("fx", "") != "flamme": fx.ground(end, col)
		if not w.has("pierce"): fx.shot(look, from, end, col)      # le rayon perçant est tracé d'un bout à l'autre plus bas
		if hit:
			var dm: float = a.st.dmg * randf_range(0.85, 1.15) * (2.4 if ambush else 1.0)
			var crit: bool = randf() * 100.0 < x.get("x_crit", 0.0)
			if crit: dm *= 1.8
			if a.team == "op" and a.hp < a.hp_max * 0.35: dm *= 1.0 + a.mul.get("rage", 0.0) / 100.0
			for f in domes:
				if t.team != "guard" and f.pos.distance_to(t.position) < 4.6 and f.pos.distance_to(a.position) > 4.6:
					dm *= 0.2
			if look.get("fx", "") != "flamme": fx.impact(to, (from - to).normalized(), col, clampf(a.st.dmg / 26.0, 0.6, 1.8), t.wheels() or t.kind in ["drone", "boss", "heavy"], look.get("fx", ""))
			if w.has("chain") and (t.wheels() or t.kind in ["drone", "boss"]): dm *= 2.0
			if a.team == "op":
				a.hp = minf(a.hp_max, a.hp + minf(dm, t.hp) * x.x_leech / 100.0)
				if crit: hud.pop(t.chest(), "Critique", Color("ffd23a"))
				if not t.wheels() and randf() * 100.0 < x.x_fire: t.burn = maxf(t.burn, 3.0)
				if t.kind != "boss" and randf() * 100.0 < x.x_stun: t.stun = maxf(t.stun, 1.1)
			t.hurt(dm, a)
			if w.has("burn") and not t.wheels() and t.alive: t.burn = maxf(t.burn, w.burn)
			if w.has("chain"): _chain(a, t, w.chain, dm * 0.6)
			if a.team == "op" and a.idx in [0, 3] or t.team == "op":
				Sfx.at("hit", t.position, -8)
		else:
			_hit_barrel(a.barrel(), to)      # origine fixe : la règle ne dépend pas de l'animation
	if w.has("pierce"):
		var end: Vector3 = a.position + (t.position - a.position).normalized() * a.st.range
		for u in units.duplicate():
			if u != t and u.alive and u.team == "guard" and city.los(a.position, u.position) and Geometry3D.get_closest_point_to_segment(u.position, a.position, end).distance_to(u.position) < 0.9 + u.radius():
				u.hurt(a.st.dmg, a)
		tracer(from, Vector3(end.x, 1.2, end.z), col, 0.075, 0.34)
	if a.st.dmg > 30 and not w.has("quiet"): shake = minf(1.0, shake + 0.2)
	var quiet: bool = w.has("quiet")
	if a.team == "op": a.spend()
	if not quiet: _heard(a)

func _heard(a: Unit) -> void:
	for u in units:
		if u.alive and u.position.distance_to(a.position) < 13.0:
			if u.team == "civ": u.panic = 6.0
			elif u.team == "guard" and a.team != "guard": u.hear(a.position)

## Une carrosserie arrêtée juste devant la cible fait écran.
func _parked(t: Unit, a: Unit) -> bool:
	if t.ride: return false
	for q in rides:
		if q.alt < 1.0 and q.position.distance_to(t.position) < 3.2 and Geometry3D.get_closest_point_to_segment(q.position, a.position, t.position).distance_to(q.position) < 1.5: return true
	return false

func _chain(a: Unit, t: Unit, n: int, dm: float) -> void:
	var from := t
	var done := [t]
	for i in n:
		var best: Unit = null
		for u in units:
			if u.alive and u.team == t.team and not done.has(u) and u.position.distance_to(from.position) < 5.5 and (best == null or u.position.distance_to(from.position) < best.position.distance_to(from.position)): best = u
		if best == null: return
		fx.bolt(from.chest(), best.chest(), Color(0.65, 0.35, 1.0), 0.06)
		best.hurt(dm * (2.0 if best.wheels() or best.kind == "drone" else 1.0), a)
		done.append(best)
		from = best

## Tir sur un point : façade, véhicule vide, groupe derrière un angle. Une charge à retard est posée.
func fire_point(o: Unit, p: Vector3, w: Dictionary) -> void:
	if w.has("fuse"):
		var sp := Prop.make("petard", 1.8, "arm")
		sp.position = p + Vector3(0, 0.35, 0)
		sp.rotation = Vector3(-PI / 2, randf() * TAU, 0)
		add_child(sp)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.15)
		l.omni_range = 5.0
		l.position = p + Vector3(0, 0.8, 0)
		add_child(l)
		pw.charges.append({"pos": p, "t": w.fuse, "spr": sp, "light": l, "blast": w.blast, "dmg": o.st.dmg, "bore": w.bore, "by": o, "aimed": o.siege.get("b", {})})
		Sfx.at("alert", p, -8)
		return
	var from := o.muzzle.global_position + Vector3(0, o.ride.alt if o.ride else 0.0, 0)
	Sfx.at(w.snd, o.position)
	fx.muzzle(from, (p - from).normalized(), Guns.M.verrier, Guns.M.verrier.col)
	launch(o.barrel(), p, {"blast": w.blast, "bore": w.bore, "dmg": o.st.dmg, "aimed": o.siege.get("b", {})}, o)
	_heard(o)

func launch(from: Vector3, to: Vector3, w: Dictionary, by: Unit) -> void:
	var end := to + Vector3(0, 0.9, 0)
	var col: Color = Color(1.0, 0.4, 0.2) if by and by.team == "guard" else Guns.M.verrier.col
	var v := 12.0 if by and by.team == "guard" else 28.0
	if by and by.team == "guard": hud.blasts.append({"p": to, "r": w.blast, "t": from.distance_to(end) / v})
	fx.shell(from, end, col, v, func():
		explode(to, w.blast, w.dmg, false, by if is_instance_valid(by) else null, w.bore, w.get("aimed", {}), col))

func smoke(p: Vector3, sz: float, t: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = 26
	c.lifetime = 2.6
	c.direction = Vector3.UP
	c.spread = 18.0
	c.initial_velocity_min = 1.2
	c.initial_velocity_max = 2.6
	c.gravity = Vector3(0.4, 0.5, 0)
	c.anim_offset_max = 1.0
	c.scale_amount_curve = Fx.grow(0.35)
	c.mesh = Fx.quad()
	c.material_override = Fx.mat("noire")
	c.scale_amount_min = sz * 0.35
	c.scale_amount_max = sz * 0.85
	add_child(c)
	c.position = p
	if t != INF:
		var tw := c.create_tween()
		tw.tween_interval(t)
		tw.tween_callback(func(): c.emitting = false)
		tw.tween_interval(3.0)
		tw.tween_callback(c.queue_free)
	return c

func _fade() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.2, Color.WHITE)
	return g

func _puff(sz: float, a: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * sz
	var mt := StandardMaterial3D.new()
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.vertex_color_use_as_albedo = true
	mt.albedo_color = Color(0.2, 0.22, 0.26, a)
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, Color.WHITE)
	gt.gradient.set_color(1, Color(1, 1, 1, 0))
	mt.albedo_texture = gt
	mt.roughness = 1.0
	q.material = mt
	return q

func on_collapse(b: Dictionary, mid: Vector3) -> void:
	Sfx.at("collapse", mid, 6.0)
	shake = 1.0
	var c := CPUParticles3D.new()
	c.amount = 90
	c.one_shot = true
	c.explosiveness = 0.55
	c.lifetime = 4.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(4, 1, 4)
	c.direction = Vector3.UP
	c.spread = 85.0
	c.initial_velocity_min = 2.0
	c.initial_velocity_max = 7.5
	c.damping_min = 1.5
	c.damping_max = 3.0
	c.gravity = Vector3(0.3, 0.2, 0)
	c.mesh = _puff(4.5, 0.4)
	c.color_ramp = _fade()
	fx.add_child(c)
	c.position = mid + Vector3(0, 1.0, 0)
	c.emitting = true
	c.finished.connect(c.queue_free)
	flash(mid + Vector3(0, 2, 0), Color(1, 0.55, 0.25), 10.0, 1.2, 16.0)
	hud.toast("Antenne abattue" if b.get("tower", false) else "Immeuble effondré : l'île ne l'oubliera pas")
	for u in units.duplicate():
		if not u.alive or u.aboard or u.kind == "boss": continue
		var dd := city.box_dist(b, u.position)
		if dd < 3.0 and u.kind != "drone": u.hurt(55.0 * (1.0 - dd / 4.0), null)
		if u.team == "civ" and dd < 18.0: u.panic = 10.0
		elif u.team == "guard" and dd < 30.0: u.hear(mid)
	for q in rides:
		if city.box_dist(b, q.position) < 2.0 and q.alt < 3.0: q.hurt(180.0)

func throw_stone(c: Unit, g: Unit) -> void:
	if c.body is Puppet: c.body.gesture()
	tracer(c.position + Vector3(0, 1.8, 0), g.chest(), Color(0.8, 0.6, 0.4), 0.05)
	g.hurt(3.0, c)
	if g.target == null:
		g.face(c.position, 0.3)

func _hit_barrel(a: Vector3, b: Vector3) -> void:
	for q in city.barrels:
		if q.alive and Geometry3D.get_closest_point_to_segment(q.pos + Vector3(0, 0.6, 0), a, b).distance_to(q.pos + Vector3(0, 0.6, 0)) < 0.8:
			blow(q)
			return

func blow(q: Dictionary) -> void:
	q.alive = false
	q.node.queue_free()
	city.setc(q.cell, City.FREE)
	city.crates.erase(q.cell)
	city.refresh(Rect2i(q.cell, Vector2i.ONE))
	explode(q.pos, 5.5, 85.0)

func explode(p: Vector3, r: float, dmg: float, spare := false, by: Unit = null, bore := -1.0, aimed := {}, col := Color(1.0, 0.55, 0.2)) -> void:
	Sfx.at("boom", p, 2.0)
	shake = minf(1.0, shake + 0.7)
	fx.explosion(p, r, col)
	if swarm and dmg > 0.0 and (by == null or by.team != "guard"): swarm.area(p, r, dmg, 2.5)
	for u in units.duplicate():
		if u.aboard: continue
		var dd := maxf(0.0, u.position.distance_to(p) - (1.2 if u.wheels() else 0.0))
		if spare and u.team != "guard": continue
		if u.alive and dd < r:
			var mate: bool = by != null and ((u.team == "guard") == (by.team == "guard"))
			u.hurt(dmg * (1.0 - 0.6 * dd / r) * (0.3 if mate else 1.0), by if by and not mate else null)
	for q in city.barrels:
		if q.alive and q.pos.distance_to(p) < r:
			get_tree().create_timer(0.18, false).timeout.connect(func(): if q.alive: blow(q))
	if spare or dmg <= 0.0: return
	for q in rides:
		if q.alive and q.position.distance_to(p) < r + 1.0 and q.alt < 3.0: q.hurt(dmg * 1.4)
	for c in city.crates.keys():
		if city.crates.has(c) and not city.crates[c].has("barrel") and Vector2(c.x + 0.5 - p.x, c.y + 0.5 - p.z).length() < r * 0.6: city.break_crate(c, self)
	city.batter(p, r, dmg * 1.2 if bore < 0.0 else bore, self, aimed)

func _glow(col: Color, e := 4.0) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.albedo_color = Color(col.r * e, col.g * e, col.b * e, 1.0)
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mt

func tracer(a: Vector3, b: Vector3, col: Color, w: float, t := 0.16) -> void:
	fx.line("rayon", a, b, col, w * 7.0, t)

func flash(p: Vector3, col: Color, e: float, t := 0.07, r := 6.0) -> void:
	fx.light(p, col, e, t, r)

func sparks(p: Vector3, col: Color, n: int, v := 4.0) -> void:
	fx.sparks(p, col, n, v)

func shock(p: Vector3, r: float, col: Color) -> void:
	fx.ring(p, r, col)

# --- Capacités -------------------------------------------------------------------
func can_cast(o: Unit) -> bool:
	return o.alive and o.stun <= 0.0 and o.energy >= o.st.cost

func cast(o: Unit, p: Vector3) -> void:
	if not can_cast(o):
		return
	var v := p - o.position
	v.y = 0
	p = o.position + v.limit_length(o.st.arange)
	o.energy -= o.st.cost
	cast_n += 1
	o.job = {}
	o.face(p, 1.0)
	match o.kind:
		"fanal":
			Sfx.at("flare", p)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.6, 0.25)
			l.omni_range = 13.0
			l.position = p + Vector3(0, 2.2, 0)
			l.shadow_enabled = true
			l.light_volumetric_fog_energy = 3.0
			add_child(l)
			flares.append({"pos": p, "t": 9.0, "light": l})
			tracer(o.muzzle.global_position, p + Vector3(0, 1, 0), Color(1, 0.7, 0.3), 0.1)
			sparks(p + Vector3(0, 1.5, 0), Color(1, 0.7, 0.3), 40, 6)
			shock(p, 7, Color(1, 0.7, 0.3))
			_stun(p, 7.0, 2.6, false)
		"mascaret":
			Sfx.at("relay", p, -5)
			var i := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 4.5
			s.height = 9.0
			i.mesh = s
			var mt := StandardMaterial3D.new()
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mt.albedo_color = Color(0.25, 0.9, 0.85, 0.10)
			mt.emission_enabled = true
			mt.emission = Color(0.2, 0.9, 0.85)
			mt.emission_energy_multiplier = 0.25
			mt.rim_enabled = true
			mt.roughness = 0.05
			i.material_override = mt
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.position = p
			add_child(i)
			domes.append({"pos": p, "t": 9.0, "node": i})
			shock(p, 4.5, Color(0.3, 1, 0.9))
		"vingtdeux":
			Sfx.at("emp", p)
			flash(p + Vector3(0, 1.5, 0), Color(0.4, 0.8, 1), 12, 0.5, 13)
			shock(p, 6, Color(0.4, 0.8, 1))
			sparks(p + Vector3(0, 1, 0), Color(0.5, 0.85, 1), 50, 9)
			_stun(p, 6.0, 5.5, true)
		"cormoran":
			var dir := (p - o.position).normalized()
			if dir == Vector3.ZERO: dir = o.fwd()
			var end := o.position
			while end.distance_to(o.position) < 28.0 and city.at(city.cell(end + dir * 0.5)) != City.HIGH:
				end += dir * 0.5
			Sfx.at("rail", o.position, 3)
			shake = minf(1, shake + 0.45)
			tracer(o.muzzle.global_position, end + Vector3(0, 1.2, 0), Color(0.6, 0.85, 1), 0.22)
			for u in units:
				if u.team == "guard" and u.alive:
					var c := Geometry3D.get_closest_point_to_segment(u.position, o.position, end)
					if c.distance_to(u.position) < 1.3 + u.radius():
						sparks(u.chest(), Color(0.6, 0.85, 1), 20, 6)
						u.hurt(130.0 * o.mul.dmg, o)
			if swarm: swarm.ray(o.position, end, 1.6, 170.0 * o.mul.dmg, 999, 0.1)
	if o.kind != "mascaret" and stealth:
		stealth = false

func _stun(p: Vector3, r: float, t: float, emp: bool) -> void:
	if swarm: swarm.area(p, r, 30.0 * swarm.scale_hp if emp else 4.0, 0.0, 0.0, t)
	for u in units:
		if u.team == "guard" and u.alive and u.position.distance_to(p) < r:
			if u.kind == "boss": t *= 0.35
			u.stun = maxf(u.stun, t * (1.6 if emp and u.kind == "drone" else 1.0))
			if emp:
				u.hurt(30.0 if u.kind == "drone" else 8.0, null)

func overdrive() -> void:
	var any := false
	for o in sel:
		if o.alive and o.energy >= 35.0 and o.boost <= 0.0:
			o.energy -= 35.0
			o.boost = 6.0
			any = true
			shock(o.position, 1.6, o.st.col)
	if any:
		Sfx.ui("flare", -10)

func heal() -> void:
	var worst: Unit = null
	for o in sel:
		if o.alive and o.kits > 0 and o.hp < o.hp_max * 0.95 and (worst == null or o.hp / o.hp_max < worst.hp / worst.hp_max):
			worst = o
	if worst:
		worst.kits -= 1
		worst.hp = minf(worst.hp_max, worst.hp + 70.0 * worst.st.get("heal", 1.0))
		Sfx.ui("heal")
		shock(worst.position, 1.3, Color(0.4, 1, 0.6))

# --- Événements -------------------------------------------------------------------
func on_down(u: Unit) -> void:
	Sfx.at("down", u.position, -5)
	if u.kind == "boss":
		explode(u.position, 9.0, 0.0)
		explode(u.position + Vector3(1, 0, 1), 6.0, 0.0)
	elif u.wheels():
		explode(u.position, 4.5, 60.0)
		smoke(u.position + Vector3(0, 1.2, 0), 1.6, 12.0)
		for i in 3: pw.drop(u.position + Vector3(i - 1, 0, 2))
	elif u.kind == "drone":
		sparks(u.chest(), Color(0.6, 0.9, 1), 30, 6)
	if u.team == "op":
		fell += 1
		if bot: print("à terre : ", u.kind, " t=%d " % elapsed, units.filter(func(q): return q.team == "guard" and q.alive and q.state == Unit.COMBAT and q.position.distance_to(u.position) < 25.0).map(func(q): return q.kind + ("+" if q.has_meta("arm") else "")))
		hud.toast("%s est à terre ! %d s pour le relever, sinon c'est la mort" % [u.st.name, int(u.down_t)])
		sel.erase(u)
		var any := false
		for o in ops:
			any = any or o.alive
		if not any:
			finish(false, "Toute l'équipe est tombée.")
	elif u.team == "guard":
		kills += 1
		if u.kind == "heavy" or randf() < 0.4: pw.drop(u.position)
		var arm: String = u.get_meta("arm") if u.has_meta("arm") else u.st.get("gun", "")
		if arm != "" and (u.has_meta("arm") or u.elite or randf() < (0.6 if u.kind == "heavy" else 0.18)):
			pw.drop_arm(u.position, Arms.roll(arm, C.luck(), 1 if u.elite else 0))
		_spoils(u)
		if surge: surge.on_foe(u)
	elif u == ilse:
		finish(false, "Ilse Varga n'a pas survécu.")
	if u.team != "op":
		var tw := u.create_tween()
		tw.tween_interval(14.0)
		tw.tween_callback(func():
			units.erase(u)
			u.queue_free())

var xp := {}             # expérience gagnée pendant la mission, par poste
var _chainkill := false

## Expérience et pouvoirs déclenchés par un ennemi abattu.
func _spoils(u: Unit) -> void:
	var v: int = {"guard": 10, "drone": 8, "heavy": 30, "rhino": 50, "fourgon": 40, "boss": 150}.get(u.kind, 10) * (3 if u.elite else 1)
	var k: Unit = u.by if is_instance_valid(u.by) else null
	for o in ops:
		if o.alive: xp[o.kind] = xp.get(o.kind, 0.0) + v * (1.0 if o == k else 0.35)
	if u.elite.get("id", "") == "volatil":
		var sp := Prop.make("petard", 1.4, "arm")
		sp.position = u.position + Vector3(0, 0.3, 0)
		var l := OmniLight3D.new()
		l.light_color = u.elite.col
		l.position = u.position + Vector3(0, 0.8, 0)
		add_child(sp)
		add_child(l)
		pw.charges.append({"pos": u.position, "t": 1.6, "spr": sp, "light": l, "blast": 3.6, "dmg": 45.0, "bore": 0.0})
		hud.blasts.append({"p": u.position, "r": 3.6, "t": 1.6})
	if k == null or k.team != "op" or not k.alive: return
	k.energy = minf(100.0, k.energy + k.st.get("x_soul", 0.0))
	var nova: float = k.st.get("x_nova", 0.0)
	if nova > 0.0 and not _chainkill:
		_chainkill = true      # un éclat n'en déclenche pas un autre
		fx.explosion(u.position, 2.2, Guns.M.get(Guns.name_of(k._gun()), Guns.M.verrier).col)
		for q in units.duplicate():
			if q != u and q.alive and q.team == "guard" and q.position.distance_to(u.position) < 3.0 + q.radius(): q.hurt(nova, k)
		_chainkill = false

func op_lost(u: Unit) -> void:
	if vigil: return
	# Mort définitive : enregistrée tout de suite, son sac reste au sol.
	C.bury(u.kind, "%s, %s" % [data.name, data.place])
	G.save_game()
	hud.toast("%s ne se relèvera pas" % u.st.name)
	Sfx.at("down", u.position, 2)
	if u.ring: u.ring.visible = false
	for i in range(1, u.bag.size()):
		if u.bag[i].ammo > 0 and not u.bag[i].get("issued", false):
			pw.drop_arm(u.position + Vector3(i - 1.5, 0, 0.8), u.bag[i].id)
			pw.loot.back().ammo = u.bag[i].ammo
	u.bag = [u.bag[0]]
	u.held = 0

## Mission perdue ou quittée : qui est à terre est perdu.
func forsake() -> Array:
	var lost := []
	if vigil: return lost
	for o in ops:
		if not o.alive and o.down_t > 0.0:
			o.down_t = 0.0
			lost.append("%s ne reviendra pas" % C.who(o.kind))
			C.bury(o.kind, "%s, %s" % [data.name, data.place])
	if not lost.is_empty(): G.save_game()
	return lost

func finish_job(t: String, o: Dictionary, by: Unit) -> void:
	match t:
		"relay":
			o.on = true
			Sfx.at("relay", o.pos, 4)
			shock(o.pos, 26, Color(1, 0.65, 0.3))
			shake = minf(1, shake + 0.3)
			hud.toast("Relais ranimé : il frappe l'essaim tant qu'il brûle" if vigil else "Quartier rallumé. Les habitants se soulèvent")
			if swarm and not vigil and G.current > 0:
				# La lumière attire ce qui vit dans le noir.
				swarm.scale_hp = 1.0 + 0.12 * G.current
				swarm.scale_dmg = 1.0 + 0.04 * G.current
				swarm.fresh()
				swarm.flight(o.pos, 14 + 3 * G.current)
				if G.current >= 4: swarm.flight(o.pos, G.current / 2, Swarm.RAMPANTE)
				if G.current >= 6: swarm.flight(o.pos, 1, Swarm.SPHINX)
				hud.toast("La lumière attire des Phalènes", Color("ff5fa8"))
			for u in units:
				if u.team == "guard":
					if u.position.distance_to(o.pos) < 26.0: u.hear(o.pos)
		"terminal":
			o.on = true
			o.spr.set_instance_shader_parameter("tint", Color(1.0, 0.6, 0.25, 0.35))
			o.light.light_color = Color(1.0, 0.6, 0.25)
			Sfx.at("confirm", o.pos, 4)
			hud.toast("Cylindre copié")
		"vault":
			o.on = true
			o.spr.set_instance_shader_parameter("tint", Color(0, 0, 0, 0.6))
			o.light.visible = false
			pw.money += 300
			pw.frag_found += 3
			pw.drop_arm(by.position if by else o.pos, Arms.roll(Arms.W.keys().pick_random(), C.luck() + 1.0, 1))
			Sfx.at("relay", o.pos, 4)
			hud.toast("Coffre ouvert : 300 lumens, 3 fragments")
			_reinforce(1)
		"charge":
			o.on = true
			pw.charges.append({"pos": o.pos, "t": 4.0, "spr": o.spr, "light": o.light})
			Sfx.at("alert", o.pos)
			hud.toast("Charge posée : reculez !")
		"board": pw.board(o.boat, by)
		"ride": if o.ride.alive: o.ride.enter(by)
		"hijack": hijack(o.unit, by)
		"free":
			o.on = true
			ilse.job = {"free": true}
			Sfx.at("confirm", o.pos, 4)
			hud.say("Ilse : « Vous en avez mis du temps. Par où sort-on ? »", 0.2)
		"revive":
			var u: Unit = o.unit
			u.alive = true
			u.down_t = 0.0
			u.hp = u.hp_max * 0.4
			Sfx.at("heal", u.position, 3)

## Un véhicule paralysé change de mains ; son équipage en sort sonné.
func hijack(u: Unit, by: Unit) -> void:
	if not u.alive: return
	var q := add_ride(u.kind, u.position)
	q.position = u.position
	q.facing = u.facing
	q.hp = u.hp
	units.erase(u)
	u.alive = false
	u.queue_free()
	hijacked += 1
	hud.toast("%s détourné" % q.st.name)
	Sfx.at("confirm", q.position, 4)
	for i in 2:
		var g := foe("guard", q.position + Vector3(3, 0, i * 2 - 1))
		g.stun = 5.0
	q.enter(by)

func _objectives(d: float) -> void:
	if step >= data.steps.size():
		return
	var s: Dictionary = data.steps[step]
	var ok := false
	match s.t:
		"vigil":
			step_t = elapsed
			ok = elapsed >= s.time
		"relays": ok = city.relays.all(func(r): return r.on)
		"terminals": ok = city.terminals.all(func(r): return r.on)
		"rally": ok = pw.followers.filter(func(u): return u.kind != "drone").size() >= s.n
		"turn": ok = pw.turned >= s.n
		"vaults": ok = city.vaults.all(func(r): return r.on)
		"sabotage": ok = city.kilns.all(func(r): return r.on) and pw.charges.is_empty()
		"purge": ok = not units.any(func(u): return u.has_meta("mark") and u.alive and u.team == "guard")
		"raze": ok = city.towers.is_empty()
		"convoy": ok = not units.any(func(u): return u.has_meta("convoy") and u.alive)
		"rescue": ok = ilse.job.has("free")
		"center": ok = center_relay().on
		"boss":
			if not boss.alive:
				if sunrise <= 0.0:
					sunrise = 0.01
					hud.toast("La Sentinelle est tombée")
					for u in units: if u.team == "guard" and u.alive: u.stun = 99.0
				ok = sunrise > 6.0
		"hold":
			holding = true
			step_t += d
			wave_t += d
			if wave_t > 13.0:
				wave_t = 0.0
				alarm = minf(3.0, step_t / 45.0)
				_reinforce(1 + int(step_t / 45.0))
			ok = step_t >= s.time
		"extract":
			ok = true
			var n := 0
			for o in ops:
				if o.alive:
					n += 1
					if o.position.distance_to(city.exit_pos) > 6.5: ok = false
				elif o.down_t > 0.0 and o.position.distance_to(city.exit_pos) > 9.0: ok = false
			if ilse and ilse.position.distance_to(city.exit_pos) > 8.0: ok = false
			if n == 0: ok = false
			if step > 0 and data.steps[step - 1].t in ["rally", "turn"]:
				# On n'abandonne pas ceux qui ont suivi.
				var near := 0
				for u in pw.followers: if u.position.distance_to(city.exit_pos) < 13.0: near += 1
				if near < mini(4, pw.followers.size()): ok = false
	if ok:
		step += 1
		Sfx.ui("confirm")
		if step >= data.steps.size():
			finish(true, "")
		else:
			hud.toast("Nouvel objectif : " + data.steps[step].txt)

func center_relay() -> Dictionary:
	var best: Dictionary = city.relays[0]
	for r in city.relays:
		if r.pos.distance_to(city.start) < best.pos.distance_to(city.start): best = r
	return best

func goals() -> Array[Vector3]:
	var a: Array[Vector3] = []
	if step >= data.steps.size(): return a
	match data.steps[step].t:
		"relays":
			for r in city.relays: if not r.on: a.append(r.pos)
		"terminals":
			for r in city.terminals: if not r.on: a.append(r.pos)
		"vaults":
			for r in city.vaults: if not r.on: a.append(r.pos)
		"sabotage":
			for r in city.kilns: if not r.on: a.append(r.pos)
		"purge":
			for u in units: if u.has_meta("mark") and u.alive and u.team == "guard": a.append(u.position)
		"raze":
			for b in city.towers: a.append(city.wall_point(b, leader().position if leader() else city.start))
		"convoy":
			for u in units: if u.has_meta("convoy") and u.alive: a.append(u.position)
		"rescue": a.append(ilse.position)
		"center": a.append(center_relay().pos)
		"boss":
			for r in city.relays: if not r.on: a.append(r.pos)
			a.append(boss.position)
		"extract": a.append(city.exit_pos)
	return a

func finish(win: bool, why: String) -> void:
	if over: return
	over = true
	if vigil:
		_dawn(win, why)
		return
	var standing := 0
	for o in ops: if o.alive: standing += 1
	var rel := 0
	for r in city.relays: if r.on: rel += 1
	var pay := 0
	var replay: bool = G.done.has(G.current)
	if win:
		pay = data.pay + standing * 50 + rel * 60 + (150 if not seen else 0)
		if G.hard: pay = int(pay * 1.3)
		if G.done.has(G.current): pay = pay / 2
		pay += pw.money
		G.complete(G.current, pay)
	var log_ := []
	if win:
		for u in pw.followers:
			if u.engineer: C.engineers += 1
		C.frags += pw.frag_found / (2 if replay else 1)
		C.wounded = []
		for o in ops:
			if o.alive or o.down_t > 0.0: C.crew[o.kind].runs += 1
			if not o.alive and o.down_t > 0.0: C.wounded.append(o.kind)
			elif not o.alive: log_.append("Mort au combat : %s" % o.st.name)
		var ups_ := []
		for o in ops:
			var got: float = (xp.get(o.kind, 0.0) + 60.0 + 8.0 * G.current) * (0.5 if replay else 1.0) * (1.2 if G.hard else 1.0)
			if C.gain(o.kind, int(got)) > 0: ups_.append("%s niveau %d" % [C.who(o.kind), C.crew[o.kind].lv])
		if not ups_.is_empty(): log_.append("Montée de niveau : %s. Points à répartir dans l'onglet Équipe" % ", ".join(ups_))
		var kept := pw.followers.filter(func(u): return u.bond == "appel").size()
		log_.append_array(C.turn(data.isle, true, mini(kept, 12), pw.gripped))
		log_.append_array(C.stow(ops, data.isle, city.razed))
		log_.append_array(C.light_stars(G.current, tally()))
		G.save_game()
	else: log_ = forsake()
	Sfx.music({"menu": 0.6, "rain": 0.25})
	if auto: print("SAGA mission %d win=%s t=%.0f debout=%d tombés=%d lanternes=%s cartes=%d" % [G.current + 1, win, elapsed, standing, fell, C.star_of(G.current), surge.lv - 1 if surge else 0])
	elif bot:
		print("BOT rallies=%d emprises=%d fragments=%d " % [pw.followers.size(), pw.gripped, pw.frag_found], "" if surge == null else "cartes=%d phalenes=%d " % [surge.lv - 1, swarm.killed], "ips=%d mission=%d win=%s %s t=%.0f debout=%d kills=%d relais=%d" % [Engine.get_frames_per_second(), G.current + 1, win, why, elapsed, standing, kills, rel])
		_shot("fin")
		await get_tree().create_timer(0.3, true, false, true).timeout
		get_tree().quit(0 if win else 3)
		return
	hud.end_screen(win, why, {"Temps": "%d:%02d" % [int(elapsed) / 60, int(elapsed) % 60], "Passeurs debout": "%d / %d" % [standing, ops.size()],
		"Relais ranimés": "%d / %d" % [rel, city.relays.size()], "Veilleurs neutralisés": str(kills), "Jamais repérés": "oui" if not seen else "non", "Ralliés ramenés": str(pw.followers.filter(func(u): return u.bond == "appel").size()),
		"Emprises": str(pw.gripped), "Immeubles détruits": str(city.razed), "Fragments": str(pw.frag_found), "Lumens gagnés": str(pay)}, log_)

## Fin d'une Nuit blanche : personne ne meurt, on repart avec sa part et ses records.
func _dawn(win: bool, why: String) -> void:
	var k := swarm.killed + kills
	var mn := elapsed / 60.0
	var pay := int((k * 0.06 + mn * 20.0 + (200 if win else 0)) * (1.3 if G.hard else 1.0)) + pw.money
	var frag := pw.frag_found / 2 + surge.opened
	var log_ := []
	if win: why = "L'aube se lève. L'essaim se défait dans la lumière."
	elif why != "": why = "L'équipe s'effondre. Marraine vous ramène avant le jour : personne ne manque."
	log_.append_array(C.night_over(G.night, {"t": elapsed, "k": k, "lv": surge.lv, "combo": surge.best, "evo": surge.evolved.size(), "win": win}))
	G.lumens += pay
	C.frags += frag
	var ups_ := []
	for o in ops:
		if C.gain(o.kind, int(minf(m_xp(o), 260.0))) > 0: ups_.append("%s niveau %d" % [C.who(o.kind), C.crew[o.kind].lv])
		for q in o.bag:
			if q.id != "sig" and not C.loadout[o.kind].has(q.id):
				C.stock[q.id] = C.stock.get(q.id, 0) + 1
				log_.append("Trouvé : " + Arms.of(q.id).name)
	if not ups_.is_empty(): log_.append("Montée de niveau : " + ", ".join(ups_))
	if not surge.picks.is_empty(): log_.append("Évolutions : " + ", ".join(surge.picks))
	G.save_game()
	Sfx.music({"menu": 0.6, "rain": 0.25})
	if bot:
		print("BOT nuit=%d win=%s t=%.0f tues=%d niveau=%d serie=%d evo=%d coffres=%d armes=%s ips=%d paie=%d" % [G.night, win, elapsed, k, surge.lv, surge.best, surge.evolved.size(), surge.opened, surge.got, Engine.get_frames_per_second(), pay])
		_shot("fin")
		await get_tree().create_timer(0.3, true, false, true).timeout
		get_tree().quit(0)
		return
	hud.end_screen(win, why, {"Temps tenu": "%d:%02d" % [int(elapsed) / 60, int(elapsed) % 60], "Abattus": str(k), "Niveau atteint": str(surge.lv), "Meilleure série": str(surge.best),
		"Coffres ouverts": str(surge.opened), "Fragments": str(frag), "Lumens gagnés": str(pay)}, log_)

func m_xp(o: Unit) -> float:
	return xp.get(o.kind, 0.0) + elapsed / 12.0

# --- Ordres ------------------------------------------------------------------------
func pick(sp: Vector2, all := false) -> Unit:
	var best: Unit = null
	var bd := 34.0
	for u in units:
		if (u.team in ["civ", "ally"] and not all) or not u.visible or (not u.alive and u.down_t <= 0.0): continue
		var c := u.chest()
		if cam.is_position_behind(c): continue
		var dd := cam.unproject_position(c).distance_to(sp)
		if u.kind == "boss": dd -= 45
		if dd < bd:
			bd = dd
			best = u
	return best

func thing(p: Vector3) -> Dictionary:
	for r in city.relays:
		if not r.on and r.pos.distance_to(p) < 2.2: return {"t": "relay", "obj": r}
	for r in city.terminals:
		if not r.on and r.pos.distance_to(p) < 2.2: return {"t": "terminal", "obj": r}
	for r in city.vaults:
		if not r.on and r.pos.distance_to(p) < 2.2: return {"t": "vault", "obj": r}
	for r in city.kilns:
		if not r.on and r.pos.distance_to(p) < 2.2: return {"t": "charge", "obj": r}
	var b := pw.boat_at(p)
	for q in rides:
		if q.usable() and q.alt < 0.5 and q.position.distance_to(p) < 2.6: return {"t": "ride", "obj": {"pos": q.position, "prog": 0.0, "reach": 3.4, "ride": q}}
	if not b.is_empty() and b.path.is_empty(): return {"t": "board", "obj": {"pos": b.pos, "prog": 0.0, "reach": 6.5, "boat": b}}
	return {}

func order(p: Vector3, u: Unit) -> void:
	if sel.is_empty(): return
	var ride := pw.riding(sel)
	if not ride.is_empty() and not (u and u.team == "guard"):
		pw.steer(ride, p)
		hud.ping(p, Color(0.4, 0.75, 1.0))
		return
	var car: Ride = null
	for o in sel:
		if o.ride: car = o.ride
	if car and not (u and u.team == "guard"):
		var foot := sel.filter(func(o): return o.ride != car)
		if car.position.distance_to(p) < 3.0 and not car.moving():
			if car.alt > 0.5: hud.toast("Impossible de descendre ici")
			else: car.exit_all()
			return
		if not car.drive(p): hud.toast("%s ne passe pas par là" % car.st.name)
		elif not thing(p).is_empty() and thing(p).t != "ride": car.after = p
		if not foot.is_empty(): _move_group(p, foot)
		hud.ping(p, Color(0.4, 0.75, 1.0))
		return
	if u and u.wheels() and u.stun > 0.0 and car == null:
		for o in sel:
			o.clear_orders()
			o.stop()
			o.job = {"t": "hijack", "obj": {"unit": u, "pos": u.position, "prog": 0.0, "reach": 3.6}}
		hud.ping(u.position, Color(0.4, 0.75, 1.0))
		return
	if u and u.team == "guard":
		if car and car.position.distance_to(u.position) > 9.0: car.drive(u.position)
		for o in sel:
			o.clear_orders()
			o.target = u
			o.forced = true
		hud.ping(u.position, Color(1, 0.35, 0.25))
		return
	var j := thing(p)
	if u and u.team == "op" and not u.alive: j = {"t": "revive", "obj": {"unit": u, "prog": 0.0}}
	if u and u == ilse and not u.job.has("free"):
		if not u.has_meta("o"): u.set_meta("o", {"unit": u, "prog": 0.0, "pos": u.position})
		j = {"t": "free", "obj": u.get_meta("o")}
	if not j.is_empty() and j.t == "ride":
		for o in sel:
			o.clear_orders()
			o.stop()
			o.job = {"t": "ride", "obj": j.obj.duplicate()}
		hud.ping(p, Color(0.4, 0.75, 1.0))
		return
	if not j.is_empty() and j.t == "board":
		for o in sel:
			o.stop()
			o.target = null
			o.forced = false
			o.job = {"t": "board", "obj": {"pos": j.obj.pos, "prog": 0.0, "reach": 6.5, "boat": j.obj.boat}}
		hud.ping(p, Color(0.4, 0.75, 1.0))
		return
	if not j.is_empty():
		var tgt: Vector3 = j.obj.unit.position if j.obj.has("unit") else j.obj.pos
		# Le plus compétent travaille, les autres couvrent.
		var w: Unit = sel[0]
		for o in sel:
			var a := o.position.distance_to(tgt) - (8.0 if o.kind == "vingtdeux" else 0.0)
			if a < w.position.distance_to(tgt) - (8.0 if w.kind == "vingtdeux" else 0.0): w = o
		_move_group(tgt, sel.filter(func(o): return o != w))
		w.clear_orders()
		w.job = j
		w.stop()
		hud.ping(tgt, Color(1, 0.75, 0.3))
		return
	_move_group(p, sel)
	hud.ping(p, Color(0.4, 0.95, 0.85))

func _move_group(p: Vector3, who: Array) -> void:
	var i := 0
	for o in who:
		var off := Vector3.ZERO
		if who.size() > 1:
			var a := i * TAU / who.size() + 0.7
			off = Vector3(cos(a), 0, sin(a)) * 1.5
		o.clear_orders()
		var q := p + off
		o.go(q if city.walkable(q) else p)
		i += 1

func set_pause(v: bool) -> void:
	paused = v
	Engine.time_scale = 0.0 if v else 1.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	G.night = -1 if not get_tree() or not G.again else G.night
	G.again = false
	if not over: forsake()

func _unhandled_input(e: InputEvent) -> void:
	if intro > 0.0:
		# Toute action écourte le survol.
		if (e is InputEventMouseButton or e is InputEventKey) and e.pressed:
			intro = 0.0
			focus = intro_b
			env.ambient_light_energy = 0.55
			moon.light_energy = mood.get("e", 0.75)
		if not e is InputEventKey: return
	if over or (surge and surge.deal): return
	if e is InputEventMouseMotion and map_drag:
		var q := hud.map_point(e.position)
		if q != Vector3.INF: focus = q
		return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and map_drag:
			map_drag = false
			return
		var q := hud.map_point(e.position)
		if e.pressed and q != Vector3.INF:
			if e.button_index == MOUSE_BUTTON_LEFT:
				focus = q
				map_drag = true
			else: order(q, null)
			return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: dist_goal = maxf(16, dist_goal * 0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: dist_goal = minf(74, dist_goal * 1.1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if aiming:
				if e.pressed:
					fire_aim(ground(e.position), pick(e.position, true))
				return
			if e.pressed:
				drag_from = e.position
			elif drag_from != Vector2.INF:
				var r := Rect2(drag_from, Vector2.ZERO).expand(e.position)
				if r.size.length() > 12:
					var n: Array[Unit] = []
					for o in ops:
						if o.alive and r.has_point(cam.unproject_position(o.chest())): n.append(o)
					if not n.is_empty(): sel = n
				else:
					var u := pick(e.position)
					if u and u.team == "op" and u.alive:
						if e.shift_pressed:
							if sel.has(u): sel.erase(u)
							else: sel.append(u)
						else: sel = [u]
						Sfx.ui("click")
				drag_from = Vector2.INF
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			if aiming: aiming = null
			else: order(ground(e.position), pick(e.position))
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		yaw_goal -= e.relative.x * 0.006
	elif e is InputEventKey and e.pressed and not e.echo:
		var n: int = [KEY_1, KEY_2, KEY_3, KEY_4].find(e.physical_keycode)
		if n >= 0:
			select(n, e.shift_pressed)
			return
		match e.keycode:
			KEY_TAB: sel = ops.filter(func(o): return o.alive)
			KEY_SPACE: set_pause(not paused)
			KEY_R: aim()
			KEY_T: cycle_tempo()
			KEY_H: pw.toggle_call()
			KEY_N: aim_as("grip")
			KEY_B: aim_as("gadget")
			KEY_J: aim_as("wall")
			KEY_K: aim_as("lure")
			KEY_E: overdrive()
			KEY_G: heal()
			KEY_F: toggle_stealth()
			KEY_Y: next_arm()
			KEY_U: aim_as("fire")
			KEY_I: hud.bag()
			KEY_O: leave_ride()
			KEY_X:
				for o in sel:
					o.stop()
					o.clear_orders()
					if o.ride:
						o.ride.path = PackedVector3Array()
						o.ride.dest = Vector3.INF
			KEY_ESCAPE:
				if aiming: aiming = null
				else: hud.menu()

func select(n: int, add := false) -> void:
	if n >= ops.size(): return
	var o := ops[n]
	if not o.alive:
		focus = o.position
		return
	if sel.size() == 1 and sel[0] == o: focus = o.position
	if add and not sel.has(o): sel.append(o)
	elif not add: sel = [o]
	Sfx.ui("click")

func cycle_tempo() -> void:
	if sel.is_empty(): return
	var t := (sel[0].tempo + 1) % 3
	for o in sel: o.tempo = t
	Sfx.ui("click")

func next_arm() -> void:
	for o in sel: if o.alive: o.next_arm()
	Sfx.ui("click")

func leave_ride() -> void:
	for o in sel:
		if o.ride:
			if o.ride.alt > 0.5: hud.toast("Posez-vous d'abord")
			else: o.ride.exit_all()
			return
	hud.toast("Personne à bord : clic droit sur un véhicule pour monter")

## Case d'une arme capable d'entamer un mur, l'arme en main d'abord. -1 si aucune.
func breacher(o: Unit) -> int:
	if o.weapon().has("blast"): return o.held
	for i in range(1, o.bag.size()):
		if o.bag[i].ammo > 0 and o.weapon(i).has("blast"): return i
	return -1

func order_fire(p: Vector3, b: Dictionary) -> void:
	var n := 0
	for o in sel:
		if not o.alive: continue
		var i := breacher(o)
		if i < 0: continue
		if o.weapon(i).has("fuse") and n > 0 and not b.is_empty(): continue      # une charge à la fois suffit
		o.clear_orders()
		o.hold(i)
		o.siege = {"b": b} if not b.is_empty() else {"p": p}
		n += 1
	if n == 0: hud.toast("Il faut un lance-verre ou une charge creuse")
	else:
		stealth = false
		hud.ping(p, Color(1, 0.35, 0.25))

func aim_building() -> Dictionary:
	var mp := get_viewport().get_mouse_position()
	return city.building_on(cam.project_ray_origin(mp), cam.project_ray_normal(mp))

func aim_as(mode: String) -> void:
	if mode == "fire" and not sel.any(func(o): return o.alive and breacher(o) >= 0):
		hud.toast("Il faut un lance-verre ou une charge creuse")
		return
	for o in sel:
		if not o.alive: continue
		if mode == "grip" and o.energy < pw.grip_cost(o): continue
		if mode == "gadget" and pw.gadget_left[o] <= 0: continue
		aiming = o
		aim_mode = mode
		return
	hud.toast("Plus de gadget" if mode == "gadget" else "Charge de lanterne insuffisante")

func fire_aim(p: Vector3, u: Unit) -> void:
	var o := aiming
	aiming = null
	match aim_mode:
		"abil": cast(o, p)
		"gadget": pw.gadget(o, p)
		"fire":
			var b := aim_building()
			if b.get("hp", 0.0) == INF: hud.toast("Le Phare ne tombera pas ainsi")
			else: order_fire(p, b)
		"wall": pw.barricade(p)
		"lure": pw.diversion(p)
		"grip":
			if not pw.grip(o, u): hud.toast("Emprise : visez une personne à moins de 10 m, en vue")

func aim() -> void:
	aim_mode = "abil"
	if aiming:
		# Appuis répétés : passe au passeur suivant.
		var i := sel.find(aiming)
		for k in range(1, sel.size() + 1):
			var o: Unit = sel[(i + k) % sel.size()]
			if can_cast(o):
				aiming = o
				return
	for o in sel:
		if can_cast(o):
			aiming = o
			return
	hud.toast("Charge de lanterne insuffisante")

func toggle_stealth() -> void:
	if vigil: return
	stealth = not stealth
	Sfx.ui("click")

# --- Pilote automatique de test ------------------------------------------------------
func _shot(tag: String) -> void:
	if G.args.has("shots"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/m%d_%s.png" % [G.args.shots, G.current + 1, tag])

func _bot(d: float) -> void:
	if vigil:
		_bot_night(d)
		return
	if step >= data.steps.size(): return
	bot_t -= d
	if G.args.has("shots") and elapsed > [2, 25, 60, 110, 1e9][mini(bot_shot, 4)]:
		bot_shot += 1
		_shot(str(bot_shot))
	if elapsed > 1800:
		finish(false, "délai du bot dépassé")
		return
	var l := leader()
	if l == null: return
	focus = focus.lerp(l.position, minf(1.0, d * 2))
	if bot_t > 0: return
	bot_t = 1.5
	for o in ops:
		if not o.alive and o.down_t > 0 and l.job.is_empty():
			sel = [l]
			order(o.position, o)
			return
	sel = ops.filter(func(o): return o.alive)
	heal()
	var kind_: String = data.steps[step].t
	if pw.caller == null and l.energy > 60.0 and kind_ in ["rally", "turn"]: pw.toggle_call()
	if pw.caller and not units.any(func(u): return u.team == "guard" and u.alive and u.state == Unit.COMBAT) and units.any(func(u): return u.alive and u.conv > 0.05 and u.position.distance_to(pw.caller.position) < 7.0):
		for o in sel: o.stop()
		return
	if kind_ in ["turn", "purge"] or (kind_ == "rally" and elapsed > 90.0):
		for o in sel:
			for u in units:
				if u.team == ("civ" if kind_ == "rally" else "guard") and u.alive and o.energy >= pw.grip_cost(o, u) and pw.grip(o, u): break
	var fighting := 0
	for o in sel:
		if o.target: fighting += 1
	if fighting > 0:
		overdrive()
		for o in sel:
			if o.target and can_cast(o): cast(o, o.position if o.kind in ["mascaret", "fanal"] else o.target.position)
	for o in sel:
		if not o.job.is_empty(): return
	if fighting >= 1 and randf() < 0.85: return
	var g := goals()
	if not pw.charges.is_empty() and pw.charges.any(func(q): return q.pos.distance_to(l.position) < 9.0):
		_move_group(city.start, sel)
		return
	if kind_ == "raze":
		if not pw.charges.is_empty() or sel.any(func(o): return not o.siege.is_empty()): return
		var who := sel.filter(func(o): return breacher(o) >= 0)
		if who.is_empty(): return
		var t: Dictionary = city.towers[0]
		for b in city.towers: if city.box_dist(b, l.position) < city.box_dist(t, l.position): t = b
		if city.box_dist(t, l.position) > 9.0: _move_group(city.wall_point(t, l.position), sel)
		else:
			sel.assign([who[0]])
			order_fire(city.wall_point(t, l.position), t)
		return
	if kind_ == "extract" and ilse == null and pw.followers.is_empty():
		if l.ride:
			if not l.ride.moving(): order(city.exit_pos, null)
			if l.ride and l.ride.moving(): return
		for q in rides:
			if q.usable() and l.ride == null and q.position.distance_to(l.position) < 16.0 and sel.size() <= q.st.seats and l.position.distance_to(city.exit_pos) > 25.0:
				order(q.position, null)
				return
	if g.is_empty() and kind_ in ["rally", "turn"]:
		# Ralliement : on marche vers l'habitant ou le Veilleur le plus proche.
		for u in units:
			if u.alive and u.conv < 0.1 and u.team == ("guard" if kind_ == "turn" and pw.followers.size() >= 5 else "civ"): g.append(u.position)
	if g.is_empty(): return
	var far := 0.0
	for o in sel: far = maxf(far, o.position.distance_to(l.position))
	if far > 9.0:
		_move_group(l.position, sel)
		return
	var best := g[0]
	if data.steps[step].t != "boss" or g.size() > 1:
		for p in g:
			if boss and p == boss.position: continue
			if boss and best == boss.position or p.distance_to(l.position) < best.distance_to(l.position): best = p
	if boss and best == boss.position: order(best, boss)
	elif data.steps[step].t == "convoy":
		for u in units: if u.has_meta("convoy") and u.alive and u.position == best: order(best, u)
	elif data.steps[step].t == "rescue": order(best, ilse)
	else: order(best, null)

## Pilote de la Nuit blanche : fuit la foule, passe sur les braises, relève les siens.
func _bot_night(d: float) -> void:
	if G.args.has("shots") and elapsed > [20, 90, 200, 320, 420, 540, 1e9][mini(bot_shot, 6)]:
		bot_shot += 1
		_shot(str(bot_shot))
	bot_t -= d
	if bot_t > 0.0: return
	bot_t = 0.2
	if int(elapsed) / 60 > night_min:
		night_min = int(elapsed) / 60
		print("  min %d : debout %d, vie %s, essaim %d, niveau %d, tués %d" % [night_min, ops.filter(func(o): return o.alive).size(), ops.map(func(o): return int(100 * o.hp / o.hp_max)), swarm.n, surge.lv, swarm.killed])
	var l := leader()
	if l == null: return
	sel = ops.filter(func(o): return o.alive)
	if sel.any(func(o): return o.hp < o.hp_max * 0.4): heal()
	var near := swarm.nearest(l.position, 5.0)
	if near >= 0:
		overdrive()
		for o in sel: if can_cast(o): cast(o, o.position if o.kind in ["mascaret", "fanal"] else swarm.pos[near])
	var best := -INF
	var dir := Vector3.ZERO
	for i in 17:
		var v := Vector3.ZERO if i == 16 else Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16))
		var free := 0.0
		for s in [1.0, 2.5, 4.0, 6.0]:
			if not city.walkable(l.position + v * s): break
			free += 1.0
		var q := l.position + v * 3.0
		var s := free * 1.6 - 8.0 * float(free < 2.0 and i < 16) + (0.8 if v.dot(steer) > 0.7 else 0.0)
		for j in swarm.n:
			if swarm.dead[j] >= 0.0: continue
			var dd := swarm.pos[j].distance_to(q)
			if dd < 7.0: s -= (7.0 - dd) * 0.16 * (3.0 if swarm.kind[j] >= Swarm.SPHINX else 1.0)
		var gem := 0.0
		for j in surge.g:
			var dd := surge.gp[j].distance_to(q)
			if dd < 12.0: gem += (12.0 - dd) * 0.02
		s += minf(gem, 3.0)
		for b in hud.blasts: if b.p.distance_to(q) < b.r + 1.0: s -= 4.0
		for it in surge.items: s += maxf(0.0, 26.0 - it.p.distance_to(q)) * 0.10
		for o in ops: if not o.alive: s += maxf(0.0, 14.0 - o.position.distance_to(q)) * 0.35
		if s > best:
			best = s
			dir = v
	steer = dir
