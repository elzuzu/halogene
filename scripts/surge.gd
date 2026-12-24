class_name Surge
extends Node3D
## La montée : braises, niveaux de nuit, cartes, armes automatiques, évolutions, coffres, séries.
## Sert les missions de campagne (dose légère) et la Nuit blanche (vagues, survie).

const SLOTS := 5
const TOP := 5
const NIGHT := 600.0
const ARMS := {
	"ronde": {"name": "Ronde de lanternes", "ic": 0, "pair": "trefle", "evo": "Couronne solaire", "col": Color("ffb648"),
		"txt": "Des lanternes tournent autour de leur porteur et brûlent ce qu'elles touchent.", "up": "Plus de lanternes, plus larges, plus vives.", "big": "Huit lanternes sur deux orbites, dégâts doublés."},
	"bobine": {"name": "Bobine", "ic": 1, "pair": "poing", "evo": "Orage captif", "col": Color("b07cff"),
		"txt": "La foudre tombe au hasard et rebondit.", "up": "Plus d'éclairs, plus souvent.", "big": "Dix éclairs par seconde ou presque, qui paralysent."},
	"ecume": {"name": "Onde d'écume", "ic": 2, "pair": "lentille", "evo": "Grande marée", "col": Color("4fe0cf"),
		"txt": "Une vague circulaire blesse et repousse tout ce qui approche.", "up": "Vague plus large, plus fréquente.", "big": "Une marée qui balaie la rue entière."},
	"rivets": {"name": "Volée de rivets", "ic": 3, "pair": "rouage", "evo": "Scie de rivets", "col": Color("ff6a52"),
		"txt": "Un éventail de rivets part vers la menace la plus proche.", "up": "Plus de rivets, plus vite.", "big": "Les rivets partent dans toutes les directions."},
	"harpon": {"name": "Harpon de quai", "ic": 4, "pair": "bottes", "evo": "Trois harpons", "col": Color("9fd0ff"),
		"txt": "Un harpon lourd traverse toute la file.", "up": "Plus de dégâts, recharge plus courte.", "big": "Trois harpons en croix qui figent sur place."},
	"brasero": {"name": "Brasero", "ic": 5, "pair": "cuirasse", "evo": "Volcan", "col": Color("ff8a2a"),
		"txt": "Jette une flaque de feu là où l'essaim se masse.", "up": "Flaques plus grandes, plus longues.", "big": "Chaque flaque éclate en tombant, puis brûle deux fois plus fort."},
	"lucioles": {"name": "Lucioles", "ic": 6, "pair": "aimant", "evo": "Oiseau de nuit", "col": Color("a4ff4a"),
		"txt": "Des lucioles mécaniques traquent leur proie et explosent.", "up": "Une luciole de plus.", "big": "Neuf lucioles, souffle doublé."},
	"phare": {"name": "Petit phare", "ic": 7, "pair": "coeur", "evo": "Double feu", "col": Color("ffe9a0"),
		"txt": "Un faisceau tourne sans fin et brûle ce qu'il éclaire.", "up": "Faisceau plus long, plus chaud.", "big": "Deux faisceaux opposés, dégâts doublés."},
}
const STATS := {
	"poing": {"name": "Poing plombé", "ic": 8, "col": Color("ff5a4a"), "txt": "+12 % de dégâts, armes de l'équipe comprises"},
	"rouage": {"name": "Rouage", "ic": 9, "col": Color("5fd6e8"), "txt": "+9 % de cadence partout"},
	"lentille": {"name": "Lentille", "ic": 10, "col": Color("5fd6c8"), "txt": "+12 % de zone d'effet"},
	"aimant": {"name": "Aimant", "ic": 11, "col": Color("ff9a4a"), "txt": "+45 % de portée de ramassage, +6 % de braises"},
	"cuirasse": {"name": "Plastron", "ic": 12, "col": Color("8fb4d9"), "txt": "-8 % de dégâts reçus"},
	"bottes": {"name": "Bottes ailées", "ic": 13, "col": Color("6fe08a"), "txt": "+7 % de vitesse"},
	"coeur": {"name": "Cœur de verre", "ic": 14, "col": Color("ff7ab0"), "txt": "+8 % de vitalité, +0,6 point rendu par seconde"},
	"trefle": {"name": "Trèfle de laiton", "ic": 15, "col": Color("c8e05a"), "txt": "+6 % de coups critiques, meilleurs coffres, une relance"},
}
const EMBER := [Color(1.0, 0.55, 0.12), Color(0.2, 1.0, 0.75), Color(1.0, 0.16, 0.22)]
const MAXG := 320

var m: Mission
var lv := 1
var ember := 0.0
var got := {}            # carte -> niveau
var evolved := {}
var rerolls := 2
var due := 0             # niveaux gagnés, cartes à choisir
var chests := 0          # coffres à ouvrir
var opened := 0
var deal: Deal
var clock := {}
var spin := 0.0
var base := {}
var streak := 0
var streak_t := 0.0
var best := 0
var picks := []          # journal des choix, pour l'écran de fin
var items := []
var pools := []
var bugs := []
var lamps: Array[Node3D] = []
var beams: Array[MeshInstance3D] = []
# braises
var g := 0
var gp := PackedVector3Array()
var gv := PackedFloat32Array()
var gs := PackedFloat32Array()
var gmm: MultiMesh
var gbuf := PackedFloat32Array()
# vagues
var pace := 0.0
var beat := 0
var help := {}

func setup(mission: Mission) -> void:
	m = mission
	gmm = MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.use_colors = true
	gmm.use_custom_data = true
	gmm.mesh = _gem()
	gmm.instance_count = MAXG
	gmm.visible_instance_count = 0
	gbuf.resize(MAXG * 20)
	var i := MultiMeshInstance3D.new()
	i.multimesh = gmm
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(0, -2, 0), Vector3(m.city.w, 12, m.city.h))
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/ember.gdshader")
	i.material_override = s
	add_child(i)
	for o in m.ops:
		base[o] = {"dmg": o.mul.dmg, "rate": o.mul.rate, "walk": o.walk, "tough": o.st.get("tough", 1.0), "hp": o.hp_max}
	if m.vigil:
		due = 1      # première arme dès l'ouverture
		rerolls = 3

static func _gem() -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_smooth_group(-1)
	var up := Vector3(0, 0.42, 0)
	var dn := Vector3(0, -0.30, 0)
	for i in 5:
		var a := Vector3(cos(i * TAU / 5), 0.18, sin(i * TAU / 5)) * Vector3(0.21, 0.4, 0.21)
		var b := Vector3(cos((i + 1) * TAU / 5), 0.18, sin((i + 1) * TAU / 5)) * Vector3(0.21, 0.4, 0.21)
		for v in [up, b, a, dn, a, b]: t.add_vertex(v)
	t.generate_normals()
	return t.commit()

func need(l: int) -> float:
	return (6.0 + 8.0 * l + 1.0 * l * l) if m.vigil else (9.0 + 5.0 * l + 0.5 * l * l)

func has(k: String) -> int:
	return got.get(k, 0)

func arms() -> Array:
	return got.keys().filter(func(k): return ARMS.has(k))

func stats() -> Array:
	return got.keys().filter(func(k): return STATS.has(k))

# --- Braises ------------------------------------------------------------------------
func scatter(p: Vector3, v: float, c := 1) -> void:
	for i in c:
		var q := p + (Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9)) if c > 1 else Vector3.ZERO)
		if not m.city.walkable(q):
			var f := m.city.near_free(q)
			q = Vector3(f.x + 0.5, 0, f.y + 0.5)
		if g >= MAXG:      # trop au sol : la plus ancienne grossit
			var j := randi() % g
			gv[j] += v
			continue
		if gp.size() <= g:
			gp.resize(g + 1)
			gv.resize(g + 1)
			gs.resize(g + 1)
		gp[g] = Vector3(q.x, 0.55, q.z)
		gv[g] = v
		gs[g] = 0.0
		g += 1

## En campagne on se bat de loin et à couvert : les braises viennent d'elles-mêmes.
func magnet() -> float:
	return (2.9 if m.vigil else 15.0) * (1.0 + 0.45 * has("aimant"))

func _embers(d: float) -> void:
	var r2 := magnet() * magnet()
	var ops: Array[Unit] = []
	for o in m.ops: if o.alive: ops.append(o)
	var i := 0
	while i < g:
		var p := gp[i]
		var o: Unit = null
		var bd := INF
		for q in ops:
			var dd: float = (q.position.x - p.x) * (q.position.x - p.x) + (q.position.z - p.z) * (q.position.z - p.z)
			if dd < bd:
				bd = dd
				o = q
		if o and (gs[i] > 0.0 or bd < r2):
			gs[i] = gs[i] + d * 26.0 if gs[i] > 0.0 else 3.0
			gp[i] = p.move_toward(o.position + Vector3(0, 0.9, 0), gs[i] * d)
			if bd < 0.6 or p.distance_to(o.position) < gs[i] * d + 0.7:
				gain(gv[i])
				g -= 1
				gp[i] = gp[g]
				gv[i] = gv[g]
				gs[i] = gs[g]
				continue
		i += 1
	for j in g:
		var o := j * 20
		var s := 0.8 if gv[j] < 3.0 else (1.15 if gv[j] < 15.0 else 1.7)
		var hue: Color = EMBER[0 if gv[j] < 3.0 else (1 if gv[j] < 15.0 else 2)]
		var p := gp[j]
		gbuf[o] = s
		gbuf[o + 3] = p.x
		gbuf[o + 5] = s
		gbuf[o + 7] = p.y
		gbuf[o + 10] = s
		gbuf[o + 11] = p.z
		gbuf[o + 12] = hue.r
		gbuf[o + 13] = hue.g
		gbuf[o + 14] = hue.b
		gbuf[o + 15] = 1.0
		gbuf[o + 16] = fmod(p.x * 0.37 + p.z * 0.71, 1.0)
	gmm.visible_instance_count = g
	if g > 0: gmm.buffer = gbuf

var _pitch := 0.0
func gain(v: float) -> void:
	ember += v * (1.0 + 0.06 * has("aimant")) * (1.0 + minf(streak, 200) / 400.0)
	_pitch = minf(1.0, _pitch + 0.07)
	Sfx.tick(_pitch)
	while ember >= need(lv):
		ember -= need(lv)
		lv += 1
		due += 1

func on_moth(k: int, p: Vector3) -> void:
	scatter(p, Swarm.K[k].xp if k < Swarm.SPHINX else Swarm.K[k].xp / 5.0, 1 if k < Swarm.SPHINX else 5)
	_combo()
	for o in m.ops: if o.alive: m.xp[o.kind] = m.xp.get(o.kind, 0.0) + [0.06, 0.15, 3.0, 25.0][k]
	if k >= Swarm.SPHINX: item("coffre", p)
	elif randf() < 0.004: item(["soin", "aimant", "eclair"].pick_random(), p)

func on_foe(u: Unit) -> void:
	scatter(u.position, {"heavy": 12.0, "rhino": 20.0, "fourgon": 20.0, "boss": 50.0}.get(u.kind, 4.0) * (2.0 if u.elite else 1.0))
	_combo()
	if u.elite and randf() < 0.6 or u.kind in ["heavy", "rhino"] and randf() < 0.3: item("coffre", u.position)

func _combo() -> void:
	streak += 1
	streak_t = 2.6
	best = maxi(best, streak)
	if streak in [25, 50, 100, 200, 350, 500, 750, 1000]:
		m.hud.toast("Série de %d : braises +%d %%" % [streak, int(minf(streak, 200) / 4.0)], Color("ffd23a"))
		Sfx.ui("streak", -8)

## Chaque morsure entame la série : c'est l'esquive qui la fait monter.
func bitten() -> void:
	streak = int(streak * 0.9)

# --- Objets au sol ---------------------------------------------------------------------
func item(k: String, p: Vector3) -> void:
	if not m.city.walkable(p):
		var f := m.city.near_free(p)
		p = Vector3(f.x + 0.5, 0, f.y + 0.5)
	var s := Sprite3D.new()
	var c: int = {"coffre": 8, "soin": 10, "eclair": 11, "aimant": 27}[k]
	var a := AtlasTexture.new()
	a.atlas = G.img("cartes" if c >= 16 else "cartes2")
	c = c - 16 if c >= 16 else c
	a.region = Rect2(c % 4 * 256, c / 4 * 256, 256, 256)
	s.texture = a
	s.pixel_size = 0.0085 if k == "coffre" else 0.0058
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.modulate = Color(1.5, 1.5, 1.5)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.albedo_texture = a.atlas
	mt.albedo_color = Color(1.7, 1.7, 1.7)
	s.material_override = mt
	s.position = p + Vector3(0, 1.15, 0)
	add_child(s)
	var l := OmniLight3D.new()
	l.light_color = {"coffre": Color(1, 0.7, 0.25), "soin": Color(1, 0.25, 0.2), "eclair": Color(0.9, 0.95, 1), "aimant": Color(1, 0.5, 0.2)}[k]
	l.omni_range = 5.0
	l.light_energy = 3.0
	s.add_child(l)
	if k == "coffre": m.pw._beam(s, p - Vector3(0.6, 0, 0.4), 3)
	items.append({"k": k, "p": p, "node": s})
	if k == "coffre": Sfx.at("relay", p, -8.0)

func _items() -> void:
	for q in items.duplicate():
		q.node.position.y = 1.15 + sin(m.elapsed * 3.0 + q.p.x) * 0.14
		for o in m.ops:
			if not o.alive or Vector2(o.position.x - q.p.x, o.position.z - q.p.z).length() > 1.9: continue
			items.erase(q)
			q.node.queue_free()
			match q.k:
				"coffre": chests += 1
				"soin":
					Sfx.ui("heal")
					for x in m.ops:
						if x.alive:
							x.hp = minf(x.hp_max, x.hp + x.hp_max * 0.35)
							m.shock(x.position, 1.4, Color(0.4, 1, 0.6))
					m.hud.toast("Lanterne de secours : équipe soignée", Color("7ff0a0"))
				"aimant":
					for i in g: gs[i] = maxf(gs[i], 9.0)
					m.hud.toast("Toutes les braises affluent", Color("ff9a4a"))
				"eclair":
					m.flash(o.position + Vector3(0, 3, 0), Color(1, 0.97, 0.9), 26.0, 0.7, 34.0)
					m.shock(o.position, 22.0, Color(1, 0.97, 0.9))
					Sfx.at("boom", o.position, 2.0)
					m.swarm.area(o.position, 22.0, 160.0 * m.swarm.scale_hp, 2.0, 0.0, 1.5)
					m.hud.toast("Éclair blanc", PALE)
			break

const PALE := Color("e8ecdf")

# --- Cartes --------------------------------------------------------------------------------
func ripe(k: String) -> bool:
	return ARMS.has(k) and has(k) >= TOP and not evolved.has(k) and has(ARMS[k].pair) > 0

func options(count := 3) -> Array:
	var bag := {}
	for k in ARMS:
		if has(k) == 0:
			if arms().size() < SLOTS: bag[k] = 2.0 + (1.6 if has(ARMS[k].pair) else 0.0)
		elif has(k) < TOP: bag[k] = 3.0
	for k in STATS:
		if has(k) == 0:
			if stats().size() < SLOTS: bag[k] = 1.5 + (1.6 if ARMS.keys().any(func(a): return has(a) > 0 and ARMS[a].pair == k) else 0.0)
		elif has(k) < TOP: bag[k] = 2.0
	var out := []
	for k in ARMS: if ripe(k) and out.size() < count: out.append("+" + k)
	if arms().is_empty():      # sans arme, on ne propose que des armes
		for k in STATS: bag.erase(k)
	while out.size() < count and not bag.is_empty():
		var sum := 0.0
		for k in bag: sum += bag[k]
		var r := randf() * sum
		for k in bag:
			r -= bag[k]
			if r <= 0.0:
				out.append(k)
				bag.erase(k)
				break
	if out.is_empty(): out = ["soin", "prime"]
	return out

func take(k: String) -> void:
	if k == "soin":
		for o in m.ops: if o.alive: o.hp = minf(o.hp_max, o.hp + o.hp_max * 0.4)
	elif k == "prime": m.pw.money += 25
	elif k.begins_with("+"):
		k = k.substr(1)
		evolved[k] = true
		picks.append(ARMS[k].evo)
		m.hud.toast("Évolution : %s" % ARMS[k].evo, ARMS[k].col)
		m.shake = minf(1.0, m.shake + 0.6)
		var b := bearer(k)
		if b: m.fx.ring(b.position, 12.0, ARMS[k].col, 0.9)
	else:
		got[k] = has(k) + 1
		if k == "trefle": rerolls += 1
		if STATS.has(k): _apply()

func _apply() -> void:
	for o in m.ops:
		var b: Dictionary = base[o]
		o.mul.dmg = b.dmg * (1.0 + 0.12 * has("poing"))
		o.mul.rate = b.rate * (1.0 + 0.09 * has("rouage"))
		o.walk = b.walk * (1.0 + 0.07 * has("bottes"))
		o.st.tough = b.tough * pow(0.92, has("cuirasse"))
		var h: float = b.hp * (1.0 + 0.08 * has("coeur"))
		if o.alive: o.hp += maxf(0.0, h - o.hp_max)
		o.hp_max = h
		if o.armed >= 0 and o.armed < o.bag.size(): o.arm(o.armed)

## Contenu d'un coffre : une évolution mûre d'abord, puis 1, 3 ou 5 améliorations.
func loot() -> Array:
	opened += 1
	var luck := 0.05 * has("trefle")
	var r := randf()
	var c := 5 if r < 0.04 + luck * 0.4 else (3 if r < 0.22 + luck else 1)
	var out := []
	for k in ARMS: if ripe(k) and out.is_empty(): out.append("+" + k)
	var lvl := got.duplicate()
	while out.size() < c:
		var own := lvl.keys().filter(func(k): return lvl[k] < TOP)
		if own.is_empty():
			out.append("prime")
			continue
		var k: String = own.pick_random()
		lvl[k] += 1
		out.append(k)
	return out

func info(k: String) -> Dictionary:
	if k == "soin": return {"name": "Lanterne de secours", "txt": "Rend 40 % de vitalité à l'équipe.", "ic": 26, "col": Color("ff6a5a"), "tag": "SECOURS", "lv": 0}
	if k == "prime": return {"name": "Bourse", "txt": "25 lumens de plus au retour.", "ic": 28, "col": Color("ffb648"), "tag": "PRIME", "lv": 0}
	if k.begins_with("+"):
		var e: Dictionary = ARMS[k.substr(1)]
		return {"name": e.evo, "txt": e.big, "ic": 16 + e.ic, "col": e.col, "tag": "ÉVOLUTION", "lv": 0, "evo": true}
	if ARMS.has(k):
		var a: Dictionary = ARMS[k]
		return {"name": a.name, "txt": a.txt if has(k) == 0 else a.up, "ic": a.ic, "col": a.col, "tag": "NOUVELLE ARME" if has(k) == 0 else "ARME", "lv": has(k) + 1,
			"pair": STATS[a.pair].name, "pic": STATS[a.pair].ic, "own": has(a.pair) > 0, "to": a.evo}
	var s: Dictionary = STATS[k]
	var w: String = ARMS.keys().filter(func(a): return ARMS[a].pair == k)[0]
	return {"name": s.name, "txt": s.txt, "ic": s.ic, "col": s.col, "tag": "ATOUT", "lv": has(k) + 1, "pair": ARMS[w].name, "pic": ARMS[w].ic, "own": has(w) > 0, "to": ARMS[w].evo}

## Dessine une vignette ; les numéros à partir de 16 sont sur la seconde planche.
static func icon(c: Control, i: int, r: Rect2, col := Color.WHITE) -> void:
	var t := G.img("cartes2" if i >= 16 else "cartes")
	i = i % 16
	if t: c.draw_texture_rect_region(t, r, Rect2(i % 4 * 256 + 3, i / 4 * 256 + 3, 250, 250), col)

func _open() -> void:
	if deal or m.over or m.aiming: return
	if chests <= 0 and due <= 0: return
	if m.hud.panel: return
	if m.bot:
		if chests > 0:
			chests -= 1
			for k in loot(): take(k)
		else:
			due -= 1
			take(_choose(options()))
			_burst()
		return
	# On laisse finir un ordre ou une pause avant de poser les cartes.
	if m.paused: return
	deal = Deal.new()
	deal.s = self
	if chests > 0:
		chests -= 1
		deal.prize = loot()
	else:
		due -= 1
		deal.opts = options()
	m.set_pause(true)
	m.hud.panel = deal
	m.hud.add_child(deal)

func closed() -> void:
	m.hud.panel = null
	deal = null
	m.set_pause(false)
	_burst()

## Au retour des cartes, une onde écarte l'essaim : on ne meurt pas d'avoir lu.
func _burst() -> void:
	for o in m.ops:
		if o.alive: m.swarm.area(o.position, 4.5, 3.0, 3.2)
	var l := m.leader()
	if l: m.fx.ring(l.position, 5.0, Color(1.0, 0.72, 0.3), 0.5)

func _choose(o: Array) -> String:
	for k in o: if k.begins_with("+"): return k
	var b: String = o[0]
	var bs := -1.0
	for k in o:
		var s := randf() * 0.8
		if ARMS.has(k): s += 1.0 + 0.25 * has(k) + (0.8 if has(k) == 0 and arms().size() < 4 else 0.0)
		elif STATS.has(k): s += 0.7 + (0.8 if has(k) == 0 and arms().any(func(a): return ARMS[a].pair == k) else 0.0)
		if s > bs:
			bs = s
			b = k
	return b

# --- Boucle -----------------------------------------------------------------------------------
func tick(d: float) -> void:
	_pitch = maxf(0.0, _pitch - d * 0.55)
	streak_t -= d
	if streak_t <= 0.0: streak = 0
	if has("coeur") > 0:
		for o in m.ops: if o.alive: o.hp = minf(o.hp_max, o.hp + 0.6 * has("coeur") * d)
	_embers(d)
	_items()
	if m.vigil: _night(d)
	if not m.stealth: _weapons(d)
	elif not beams.is_empty() or not lamps.is_empty(): _hide()
	_open()

func power() -> float:
	var s := 0.0
	for o in m.ops: s += o.mul.dmg
	return s / maxf(1.0, m.ops.size())

func wide() -> float: return 1.0 + 0.12 * has("lentille")
func fast(t: float) -> float: return t / (1.0 + 0.09 * has("rouage"))
func crit() -> float: return 0.04 + 0.06 * has("trefle")

func bearer(k: String) -> Unit:
	var a := m.ops.filter(func(o): return o.alive and not o.aboard)
	return null if a.is_empty() else a[maxi(0, arms().find(k)) % a.size()]

func _foes(p: Vector3, r: float) -> Array:
	return m.close.filter(func(u): return is_instance_valid(u) and u.alive and u.team == "guard" and u.shown and u.position.distance_to(p) < r + u.radius())

func _zone(o: Unit, p: Vector3, r: float, dmg: float, shove := 0.0, stop := 0.0) -> void:
	m.swarm.area(p, r, dmg, shove, crit(), stop)
	for u in _foes(p, r):
		u.hurt(dmg, o)
		if stop > 0.0 and u.kind != "boss": u.stun = maxf(u.stun, stop * 0.6)

func _line(o: Unit, a: Vector3, b: Vector3, w: float, dmg: float, most := 999, stop := 0.0) -> void:
	m.swarm.ray(a, b, w, dmg, most, crit(), stop)
	for u in _foes((a + b) * 0.5, a.distance_to(b) * 0.5 + 1.0):
		if Geometry3D.get_closest_point_to_segment(u.position, a, b).distance_to(u.position) < w + u.radius():
			u.hurt(dmg, o)
			if stop > 0.0 and u.kind != "boss": u.stun = maxf(u.stun, stop * 0.6)

## Une cible en vue : au hasard, ou la plus proche.
func _prey(p: Vector3, r: float, close_ := false) -> Vector3:
	var i := m.swarm.nearest(p, r, true) if close_ else m.swarm.any(p, r)
	if i >= 0: return m.swarm.pos[i]
	var f := _foes(p, r).filter(func(u): return m.city.los(p, u.position))
	return Vector3.INF if f.is_empty() else (f[0] if close_ else f.pick_random()).position

func _due(k: String, t: float, d: float) -> bool:
	clock[k] = clock.get(k, 0.4) - d
	if clock[k] > 0.0: return false
	clock[k] = fast(t)
	return true

func _wait(k: String) -> void:
	clock[k] = 0.25      # personne à portée : on réessaie vite

func _weapons(d: float) -> void:
	var pw := power()
	for k in arms():
		var o := bearer(k)
		if o == null: continue
		var l := has(k)
		var x: bool = evolved.has(k)
		var c: Color = ARMS[k].col
		var p := o.position
		m.swarm.fx_left = maxi(m.swarm.fx_left, 3)
		match k:
			"ronde": _lanterns(o, l, x, pw, d)
			"phare": _beam(o, l, x, pw, d)
			"bobine":
				if not _due(k, 0.95 if x else 2.5 - 0.24 * l, d): continue
				var any_ := false
				for i in (10 if x else 1 + l):
					var t := _prey(p, 15.0)
					if t == Vector3.INF: break
					any_ = true
					if i < 5: m.fx.bolt(t + Vector3(randf_range(-1.5, 1.5), 9.0, randf_range(-1.5, 1.5)), t, c, 0.07)
					_zone(o, t, 1.5 * wide(), (30.0 + 7.0 * l) * (1.4 if x else 1.0) * pw, 0.0, 0.7 if x else 0.0)
				if any_: Sfx.at("emp", p, -14.0)
				else: _wait(k)
			"ecume":
				if not _due(k, 1.9 if x else 4.3 - 0.35 * l, d): continue
				var r := (8.5 if x else 3.6 + 0.45 * l) * wide()
				if _prey(p, r) == Vector3.INF:
					_wait(k)
					continue
				m.fx.ring(p, r * 1.05, c, 0.55)
				m.fx.ring(p, r * 0.7, c * Color(1, 1, 1, 0.6), 0.45)
				_zone(o, p, r, (13.0 + 6.0 * l) * (2.0 if x else 1.0) * pw, 3.0 if x else 2.2)
				Sfx.at("wave", p, -10.0)
			"rivets":
				if not _due(k, 0.8 if x else 1.35 - 0.09 * l, d): continue
				var t := _prey(p, 11.0, true)
				if t == Vector3.INF:
					_wait(k)
					continue
				var dir := (t - p) * Vector3(1, 0, 1)
				dir = dir.normalized()
				var c_ := 20 if x else 3 + l
				for i in c_:
					var a: float = TAU * i / c_ + spin if x else (i - (c_ - 1) * 0.5) * 0.16
					var e := p + dir.rotated(Vector3.UP, a) * 10.0 * wide()
					m.fx.line("trait", p + Vector3(0, 1.2, 0), e + Vector3(0, 1.0, 0), c, 0.24, 0.16, 1.8)
					_line(o, p, e, 0.35, (9.0 + 2.6 * l) * pw, 4 if x else 2)
				Sfx.at("smg", p, -14.0)
			"harpon":
				if not _due(k, 1.5 if x else 3.5 - 0.3 * l, d): continue
				var t := _prey(p, 17.0)
				if t == Vector3.INF:
					_wait(k)
					continue
				var dir := ((t - p) * Vector3(1, 0, 1)).normalized()
				for a in ([-0.35, 0.0, 0.35] if x else [0.0]):
					var e := p + dir.rotated(Vector3.UP, a) * 21.0
					m.fx.line("rayon", p + Vector3(0, 1.2, 0), e + Vector3(0, 1.0, 0), c, 0.9 * wide(), 0.3)
					m.fx.line("trait", p + Vector3(0, 1.2, 0), e + Vector3(0, 1.0, 0), Color.WHITE, 0.5, 0.22, 4.0)
					_line(o, p, e, 0.8 * wide(), (42.0 + 15.0 * l) * pw, 999, 1.4 if x else 0.0)
				Sfx.at("rail", p, -12.0)
			"brasero":
				if not _due(k, 2.2 if x else 4.6 - 0.35 * l, d): continue
				var t := _prey(p, 9.0)
				if t == Vector3.INF:
					_wait(k)
					continue
				t.y = 0.0
				var r := (3.0 if x else 1.7 + 0.18 * l) * wide()
				m.fx.shell(p + Vector3(0, 1.4, 0), t + Vector3(0, 0.3, 0), c, 22.0, func():
					if m.over: return
					if x:
						m.fx.explosion(t, r, c)
						_zone(o, t, r, 55.0 * pw, 2.0)
						Sfx.at("boom", t, -8.0)
					m.flash(t + Vector3(0, 0.8, 0), c, 5.0, 0.4, 6.0)
					pools.append({"p": t, "r": r, "t": 3.0 + 0.35 * l, "dmg": (17.0 + 5.0 * l) * (2.0 if x else 1.0) * pw, "n": 0.0, "f": 0.0}))
			"lucioles":
				if not _due(k, 1.7 if x else 2.5 - 0.1 * l, d): continue
				if _prey(p, 16.0) == Vector3.INF:
					_wait(k)
					continue
				for i in (9 if x else 1 + l):
					var s := m.fx._live(Fx.quad(), "eclat", 5.0, c, {"points": 0.0})
					s.scale = Vector3.ONE * 0.75
					s.position = p + Vector3(0, 1.6, 0)
					var a := randf() * TAU
					bugs.append({"n": s, "v": Vector3(cos(a), 0, sin(a)) * 9.0, "t": 2.4, "o": o, "goal": Vector3.INF, "think": 0.0, "r": (1.9 if x else 1.0) * wide(), "dmg": (17.0 + 4.0 * l) * (1.4 if x else 1.0) * pw, "c": c})
	spin += d
	for q in pools.duplicate():
		q.t -= d
		q.n -= d
		q.f -= d
		if q.f <= 0.0:
			q.f = 0.09
			var a := randf() * TAU
			var e: Vector3 = q.p + Vector3(cos(a), 0.25, sin(a)) * q.r * sqrt(randf())
			var b := m.fx.burst("jet", e, 2, 0.6, Vector3.UP, 18.0, 1.9, 2.0, Vector2(0.45, 0.85))
			b.scale_amount_curve = Fx.grow(0.5)
		if q.n <= 0.0:
			q.n = 0.3
			_zone(null, q.p, q.r, q.dmg * 0.3)
			m.flash(q.p + Vector3(0, 0.9, 0), Color(1.0, 0.45, 0.12), 3.0, 0.34, q.r * 2.4)
		if q.t <= 0.0: pools.erase(q)
	for b in bugs.duplicate():
		if not is_instance_valid(b.n):
			bugs.erase(b)
			continue
		b.t -= d
		b.think -= d
		var p: Vector3 = b.n.position
		if b.think <= 0.0:
			b.think = 0.15
			b.goal = _prey(p, 13.0, true)
		if b.goal != Vector3.INF: b.v = b.v.lerp((b.goal - p).normalized() * 14.0, 1.0 - exp(-7.0 * d))
		b.n.position = p + b.v * d
		if randf() < d * 14.0: m.fx.line("trait", p, b.n.position, b.c, 0.2, 0.25, 9.0)
		if b.t <= 0.0 or b.goal != Vector3.INF and Vector2(p.x - b.goal.x, p.z - b.goal.z).length() < 0.8:
			var w: Unit = b.o if is_instance_valid(b.o) else null
			_zone(w, Vector3(p.x, 0, p.z), b.r, b.dmg)
			m.fx.star(p, b.c, 0.5 + b.r * 0.3, 0.14, 6.0)
			m.fx.sparks(p, b.c, 6, 3.0)
			b.n.queue_free()
			bugs.erase(b)

func _lantern() -> Node3D:
	var r := Node3D.new()
	var c := MeshInstance3D.new()
	var q := CylinderMesh.new()
	q.top_radius = 0.10
	q.bottom_radius = 0.19
	q.height = 0.46
	q.radial_segments = 6
	c.mesh = q
	c.material_override = Unit.mat(Color(1.0, 0.62, 0.2), 0.4, 0.0, 3.2)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(c)
	for y in [0.27, -0.25]:
		var t := MeshInstance3D.new()
		var z := CylinderMesh.new()
		z.top_radius = 0.13 if y > 0 else 0.23
		z.bottom_radius = 0.21 if y > 0 else 0.23
		z.height = 0.09
		z.radial_segments = 6
		t.mesh = z
		t.material_override = Unit.mat(Color(0.16, 0.10, 0.05), 0.35, 0.9)
		t.position.y = y
		r.add_child(t)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 1.6
	l.omni_range = 4.0
	r.add_child(l)
	add_child(r)
	return r

func _lanterns(o: Unit, l: int, x: bool, pw: float, d: float) -> void:
	var c: int = 8 if x else [2, 3, 3, 4, 5][l - 1]
	while lamps.size() < c: lamps.append(_lantern())
	var hit := _due("ronde", 0.16, d)
	for i in lamps.size():
		var inner := x and i % 2 == 1
		var r := (1.9 if inner else 2.5 + 0.12 * l + (1.0 if x else 0.0)) * wide()
		var a := (spin * (-3.4 if inner else 2.7)) + TAU * i / c
		var p := o.position + Vector3(cos(a) * r, 1.15, sin(a) * r)
		var was := lamps[i].position
		lamps[i].visible = true
		lamps[i].position = p
		if hit:
			if was.distance_to(p) < 3.0: m.fx.line("vapeur", was, p, ARMS.ronde.col * Color(1, 1, 1, 0.7), 0.5, 0.3)
			_zone(o, Vector3(p.x, 0, p.z), 0.85 * wide(), (6.0 + 2.0 * l) * (1.6 if x else 1.0) * pw, 0.5)

func _beam(o: Unit, l: int, x: bool, pw: float, d: float) -> void:
	while beams.size() < (2 if x else 1):
		var b := MeshInstance3D.new()
		b.mesh = _fan()
		b.material_override = ShaderMaterial.new()
		b.material_override.shader = load("res://shaders/lamp_beam.gdshader")
		b.material_override.set_shader_parameter("col", ARMS.phare.col)
		b.material_override.set_shader_parameter("noise", load("res://assets/fx/noise.png"))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.extra_cull_margin = 4.0
		add_child(b)
		var s := SpotLight3D.new()
		s.light_color = ARMS.phare.col
		s.light_energy = 9.0
		s.spot_angle = 13.0
		s.spot_range = 15.0
		s.light_volumetric_fog_energy = 4.0
		b.add_child(s)
		s.top_level = true
		beams.append(b)
	var r := (13.0 if x else 7.0 + 0.7 * l) * wide()
	var hit := _due("phare", 0.18, d)
	for i in beams.size():
		var a := spin * 1.25 + PI * i
		var z := Vector3(cos(a), 0, sin(a))
		var from := o.position + Vector3(0, 1.9, 0)
		beams[i].visible = true
		var y := (z + Vector3(0, -0.07, 0)).normalized()
		var sx := y.cross(Vector3.UP).normalized()
		beams[i].material_override.set_shader_parameter("wide", wide())
		beams[i].transform = Transform3D(Basis(sx, y.cross(sx), y * r), from)
		var s: SpotLight3D = beams[i].get_child(0)
		s.look_at_from_position(from, from + z * 5.0 + Vector3(0, -0.9, 0))
		s.spot_range = r * 1.15
		if hit: _line(o, o.position, o.position + z * r, 0.75 * wide(), (6.5 + 2.4 * l) * (2.0 if x else 1.0) * pw)

func _fan() -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in 8: for x in 4:
		var a := Vector3(x / 4.0 - 0.5, 0, z / 8.0)
		var b := a + Vector3(0.25, 0, 0)
		var c := a + Vector3(0, 0, 0.125)
		for v in [a, b, c, b, b + Vector3(0, 0, 0.125), c]: t.add_vertex(v)
	return t.commit()

func _hide() -> void:
	for q in lamps: q.visible = false
	for q in beams: q.visible = false

# --- Nuit blanche ---------------------------------------------------------------------------------
func _night(d: float) -> void:
	var l := m.leader()
	if l == null: return
	var t := m.elapsed
	var s := m.swarm
	var mn := t / 60.0
	s.scale_hp = (1.0 + 0.30 * mn + 0.055 * mn * mn) * (1.25 if G.hard else 1.0)
	s.scale_dmg = (1.0 + 0.20 * mn) * (1.3 if G.hard else 1.0)
	# Une nuit respire : la houle monte et retombe toutes les quarante secondes.
	var tide := 0.75 + 0.45 * sin(t * TAU / 40.0 - 1.2)
	var cap := minf(Swarm.MAX - 40.0, 55.0 + t * 0.95)
	pace += d * (4.0 + mn * 2.6) * tide
	var live := s.n
	while pace >= 1.0:
		pace -= 1.0
		if live >= cap: continue
		live += 1
		var p := s.gate(l.position)
		if p == Vector3.INF: continue
		s.spawn(Swarm.RAMPANTE if t > 70.0 and randf() < minf(0.34, 0.08 + mn * 0.035) else Swarm.PHALENE, p)
	# Rendez-vous fixes, un toutes les trente secondes.
	if t >= (beat + 1) * 30.0:
		beat += 1
		_event(beat, l.position)
	_kin(d)
	_beacons(d)

func _event(b: int, p: Vector3) -> void:
	var s := m.swarm
	if b * 30.0 >= m.data.steps[0].time: return
	if b in [10, 18]:
		m.hud.toast("LA SATURNIE S'ÉVEILLE", Color("bfe9ff"))
		Sfx.ui("alert", -2)
		var q := s.gate(p, 22.0)
		if q != Vector3.INF: s.spawn(Swarm.SATURNIE, q)
	elif b in [5, 9, 13, 17]:
		m.hud.toast("Encerclement !", Color("ff5fa8"))
		Sfx.ui("alert", -4)
		s.ring(p, 26 + b * 2, Swarm.PHALENE if b < 13 else Swarm.RAMPANTE)
	elif b in [7, 14]:
		m.hud.toast("Une patrouille du Ténor s'en mêle", Color("ff6a4d"))
		m.alarm = 2.0
		m._reinforce(2 + b / 7)
	elif b % 2 == 0 or b > 12:
		for i in 1 + b / 9:
			var q := s.gate(p, 22.0)
			if q != Vector3.INF: s.spawn(Swarm.SPHINX, q)
		m.hud.toast("Un Sphinx porte un coffre", Color("ff8a5a"))
		Sfx.ui("alert", -8)

## Un passeur à terre se relève si un autre reste près de lui.
func _kin(d: float) -> void:
	for u in m.ops:
		if u.alive or u.down_t <= 0.0: continue
		u.down_t = maxf(u.down_t, 1.0)      # personne ne meurt pendant une Nuit blanche
		var near := m.ops.any(func(o): return o.alive and o.position.distance_to(u.position) < 2.6)
		help[u] = maxf(0.0, help.get(u, 0.0) + (d / 3.5 if near else -d * 0.3))
		if help[u] >= 1.0:
			help[u] = 0.0
			m.finish_job("revive", {"unit": u}, null)
			m.shock(u.position, 3.0, Color(0.5, 1, 0.7))
			m.swarm.area(u.position, 4.0, 5.0, 4.0)
			if not m.sel.has(u): m.sel.append(u)

## Les relais se raniment en restant à côté ; allumés, ils frappent en cadence puis s'épuisent.
func _beacons(d: float) -> void:
	for r in m.city.relays:
		if not r.on:
			r.cool = maxf(0.0, r.get("cool", 0.0) - d)
			var near: bool = r.cool <= 0.0 and m.ops.any(func(o): return o.alive and o.position.distance_to(r.pos) < 3.4)
			r.prog = clampf(r.prog + (d / 3.0 if near else -d / 6.0), 0.0, 1.0)
			if r.prog >= 1.0:
				m.finish_job("relay", r, null)
				r.left = 55.0
				r.puls = 0.5
			continue
		r.left -= d
		r.puls -= d
		if r.puls <= 0.0:
			r.puls = 3.0
			m.fx.ring(r.pos, 11.0, Color(1.0, 0.65, 0.3), 0.8)
			m.swarm.area(r.pos, 11.0, 26.0 * m.swarm.scale_hp, 2.6)
		if r.left <= 0.0:
			r.on = false
			r.prog = 0.0
			r.cool = 40.0

# --- Affichage en jeu ---------------------------------------------------------------------------------
func draw(h: Hud) -> void:
	var w := h.size.x
	var v := clampf(ember / need(lv), 0.0, 1.0)
	h.draw_rect(Rect2(0, 0, w, 15), Color(0.01, 0.02, 0.03, 0.92))
	h.draw_rect(Rect2(0, 2, w * v, 11), Color("ff9a2e"))
	h.draw_rect(Rect2(0, 2, w * v, 4), Color(1.0, 0.86, 0.55, 0.65))
	if v > 0.0: h.draw_rect(Rect2(w * v - 3, 0, 6, 15), Color(1, 0.95, 0.8, 0.6 + 0.4 * _pitch))
	h._txt(Vector2(w - 130, 14), "NIVEAU %d" % lv, 14, PALE, true, HORIZONTAL_ALIGNMENT_RIGHT, 118)
	# Cartes en main
	var y: float = 82.0 + m.data.steps.size() * 30.0
	var row := 0
	for list in [arms(), stats()]:
		if list.is_empty(): continue
		for i in list.size():
			var k: String = list[i]
			var r := Rect2(28 + i * 47, y + row * 50, 43, 43)
			var q: Dictionary = ARMS[k] if ARMS.has(k) else STATS[k]
			var x: bool = evolved.has(k)
			h.draw_rect(r, Color.BLACK)
			icon(h, q.ic + (16 if x else 0), r.grow(-2))
			h.draw_rect(r, q.col if x else Color(q.col, 0.45), false, 2.0 if x else 1.0)
			for j in (0 if x else has(k)): h.draw_rect(Rect2(r.position.x + 3 + j * 8, r.end.y - 4, 6, 3), q.col)
		row += 1
	if streak >= 10:
		var p := Vector2(w - 288, 262)
		var a := clampf(streak_t / 0.8, 0.25, 1.0)
		h._txt(p, "×%d" % streak, 30 + mini(streak / 20, 14), Color(1.0, 0.82, 0.25, a), true, HORIZONTAL_ALIGNMENT_RIGHT, 260)
		h._bar(Rect2(p.x + 140, p.y + 9, 120, 4), streak_t / 2.6, Color(1.0, 0.82, 0.25))

## Partie attachée au terrain : sous les panneaux.
func draw_low(h: Hud) -> void:
	var w := h.size.x
	var cam: Camera3D = m.cam
	for q in m.swarm.nums:
		if not cam.is_position_behind(q.p): h._txt(cam.unproject_position(q.p + Vector3(0, (0.6 - q.t) * 2.2, 0)) + Vector2(-30, 0), q.s, 15 if q.c.b > 0.5 else 21, Color(q.c, minf(1.0, q.t * 4.0)), true, HORIZONTAL_ALIGNMENT_CENTER, 60)
	for i in m.swarm.n:
		if m.swarm.kind[i] < Swarm.SPHINX or m.swarm.dead[i] >= 0.0 or cam.is_position_behind(m.swarm.pos[i]): continue
		if m.swarm.kind[i] == Swarm.SATURNIE:
			h._txt(Vector2(0, 52), "SATURNIE", 22, Color("bfe9ff"), true, HORIZONTAL_ALIGNMENT_CENTER, w)
			h._bar(Rect2(w / 2 - 310, 62, 620, 12), m.swarm.hp[i] / m.swarm.full[i], Color("bfe9ff"))
		else:
			var c: Vector2 = cam.unproject_position(m.swarm.pos[i] + Vector3(0, 1.6, 0))
			h._bar(Rect2(c + Vector2(-32, 0), Vector2(64, 5)), m.swarm.hp[i] / m.swarm.full[i], Color("ff6a4d"))
	if m.vigil:
		for q in items: if q.k == "coffre": h._wring(q.p, 1.2 + 0.2 * sin(m.elapsed * 5.0), Color("ffb648"), 2.5)
		for r in m.city.relays:
			if not r.on and r.prog > 0.0: h.draw_arc(cam.unproject_position(r.pos + Vector3(0, 5, 0)), 20, -PI / 2, -PI / 2 + TAU * r.prog, 32, Color("ffb648"), 6, true)
			elif r.on and not cam.is_position_behind(r.pos): h._txt(cam.unproject_position(r.pos + Vector3(0, 6, 0)) + Vector2(-30, 0), "%d s" % int(r.left), 15, Color("ffb648"), true, HORIZONTAL_ALIGNMENT_CENTER, 60)
		for u in m.ops:
			if not u.alive and help.get(u, 0.0) > 0.0: h.draw_arc(cam.unproject_position(u.position + Vector3(0, 1.0, 0)), 24, -PI / 2, -PI / 2 + TAU * help[u], 32, Color("7ff0a0"), 6, true)
