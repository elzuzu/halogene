extends SceneTree
## Vérifie l'essaim, les braises, les cartes, les évolutions, les coffres, la Nuit blanche et la sauvegarde.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func load_m(G, i: int, night := -1):
	G.night = night
	G.current = i
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for k in 3: await process_frame
	m.set_process(false)
	if m.surge and m.surge.deal:
		m.surge.deal.queue_free()
		m.surge.closed()
	if m.surge: m.surge.due = 0
	return m
func run(m, t: float) -> void:
	for i in int(t / 0.05):
		m.elapsed += 0.05
		for u in m.ops: u.tick(0.05)
		m.pw.tick(0.05)
		m.swarm.tick(0.05)
		m.surge.tick(0.05)
func wipe(m) -> void:
	m.swarm.n = 0
	m.surge.g = 0
	m.surge.due = 0
	m.surge.ember = 0.0
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var C = root.get_node("C")
	var S = load("res://scripts/surge.gd")
	var W = load("res://scripts/swarm.gd")
	if G.has_save(): print("FAIL une sauvegarde existe déjà ici, arrêt"); quit(1); return
	G.args = {}
	G.reset()
	seed(7)
	# --- données
	var pairs := {}
	for k in S.ARMS:
		pairs[S.ARMS[k].pair] = 1
	ok(S.ARMS.size() == 8 and S.STATS.size() == 8 and pairs.size() == 8 and pairs.keys().all(func(k): return S.STATS.has(k)), "huit armes, huit atouts, un pour chacune")
	# --- nuit
	var m = await load_m(G, 0, 0)
	ok(m.vigil and m.data.steps[0].t == "vigil" and G.MISSIONS[0].name == "Allumage", "la nuit emprunte la carte sans toucher à la mission")
	ok(not m.units.any(func(u): return u.team == "guard"), "aucun Veilleur au départ")
	var s = m.surge
	var w = m.swarm
	wipe(m)
	var o = m.ops[0]
	s.pace = -1e9      # pas de vagues pendant les essais
	s.beat = 9999
	for i in 12: w._flow(m.ops)
	# marche : contourne les murs
	var far: Vector3 = w.gate(o.position, 24.0)
	ok(far != Vector3.INF and m.city.at(m.city.cell(far)) != 2, "point d'apparition hors d'un mur")
	var i: int = w.spawn(0, far)
	for q in m.ops: q.cool = 1e9
	var d0: float = w.pos[i].distance_to(o.position)
	var wall := false
	for k in 200:
		m.elapsed += 0.05
		w.tick(0.05)
		if w.n > 0 and m.city.at(m.city.cell(w.pos[0])) == 2: wall = true
	ok(w.n == 1 and w.pos[0].distance_to(o.position) < 4.0 and d0 > 15.0, "la Phalène rejoint l'équipe (%.0f m puis %.1f m)" % [d0, w.pos[0].distance_to(o.position)])
	ok(not wall, "elle ne traverse aucun mur")
	var h: float = m.ops.reduce(func(a, q): return a + q.hp, 0.0)
	for k in 60: w.tick(0.05)
	ok(m.ops.reduce(func(a, q): return a + q.hp, 0.0) < h, "elle mord")
	# tir des passeurs
	for q in m.ops: q.cool = 0.0; q.hp = q.hp_max
	run(m, 4.0)
	ok(w.killed == 1 and w.n == 0, "les passeurs l'abattent seuls")
	ok(s.g > 0 or s.ember > 0.0, "elle laisse une braise")
	# espacement et suppression
	wipe(m)
	for k in 80: w.spawn(k % 2, o.position + Vector3(9, 0, 0))
	for q in m.ops: q.cool = 1e9
	for k in 30: w.tick(0.05)
	var close := 0
	for a in w.n: for b in range(a + 1, w.n): if w.pos[a].distance_to(w.pos[b]) < 0.15: close += 1
	ok(close < 40, "la foule s'étale (%d paires confondues sur 3160)" % close)
	var n0: int = w.n
	w.area(w.pos[0], 60.0, 1e6)
	for k in 30: w.tick(0.05)
	ok(n0 == 80 and w.n == 0, "tout meurt et se retire proprement")
	# limite
	for k in 900: w.spawn(0, o.position + Vector3(20, 0, 0))
	ok(w.n == W.MAX, "la foule est plafonnée")
	var us := Time.get_ticks_usec()
	for k in 60: w.tick(0.016)
	print("     essaim plein : %.2f ms par image" % ((Time.get_ticks_usec() - us) / 60000.0))
	wipe(m)
	# braises : au sol, aimantées, niveaux
	for k in 500: s.scatter(o.position + Vector3(12, 0, 0), 1.0)
	var sum := 0.0
	for k in s.g: sum += s.gv[k]
	ok(s.g <= S.MAXG and absf(sum - 500.0) < 0.1, "trop de braises : elles grossissent, aucune perdue")
	wipe(m)
	s.scatter(o.position + Vector3(1.5, 0, 0), 3.0)
	run(m, 1.0)
	ok(s.g == 0 and s.ember >= 3.0, "l'aimant les ramène")
	s.ember = 0.0
	s.lv = 1
	s.gain(s.need(1) + 0.1)
	ok(s.lv == 2 and s.due == 1, "niveau gagné, une carte due")
	# cartes
	s._open()
	ok(s.deal != null and m.paused and s.deal.opts.size() == 3, "trois cartes, temps arrêté")
	ok(s.deal.opts.all(func(k): return S.ARMS.has(k)), "la première main ne propose que des armes")
	m.hud.menu()
	ok(s.deal != null and m.paused, "Échap ne fait pas perdre la main")
	var key: String = s.deal.opts[1]
	var r0: int = s.rerolls
	s.deal.reroll()
	ok(s.rerolls == r0 - 1 and s.deal.opts.size() == 3, "relance")
	s.deal.t = 1.0
	key = s.deal.opts[1]
	s.deal.pick(1)
	s.deal._close()
	await process_frame
	ok(s.has(key) == 1 and not m.paused and s.deal == null, "la carte est prise, le temps reprend")
	# atouts
	var dmg: float = m.ops[1].st.dmg
	var hp: float = m.ops[1].hp_max
	for k in ["poing", "poing", "coeur", "rouage", "cuirasse", "bottes"]: s.take(k)
	ok(absf(m.ops[1].st.dmg / dmg - 1.24) < 0.01 and absf(m.ops[1].hp_max / hp - 1.08) < 0.01, "les atouts s'appliquent à l'équipe")
	s._apply()
	ok(absf(m.ops[1].st.dmg / dmg - 1.24) < 0.01, "sans se cumuler deux fois")
	# évolution
	s.got = {"harpon": 5}
	ok(not s.ripe("harpon"), "pas d'évolution sans l'atout")
	s.got["bottes"] = 1
	ok(s.ripe("harpon") and s.options()[0] == "+harpon", "arme au maximum et atout : l'évolution est offerte")
	ok(s.loot()[0] == "+harpon", "le coffre la donne d'abord")
	s.take("+harpon")
	ok(s.evolved.has("harpon") and not s.ripe("harpon"), "une seule fois")
	var fits := true
	for t in 300:
		s.got = {}
		s.evolved = {}
		for k in 70: s.take(s._choose(s.options()))
		if s.arms().size() > S.SLOTS or s.stats().size() > S.SLOTS or s.got.values().max() > S.TOP: fits = false
		if t % 50 == 0:
			for q in s.loot(): if not s.info(q).has("name"): fits = false
	ok(fits, "300 parties de cartes : cinq armes, cinq atouts, niveau 5 au plus")
	# chaque arme tue, à tout niveau et évoluée
	for k in S.ARMS:
		for lv in [1, 5, 6]:
			wipe(m)
			s.got = {k: mini(lv, 5)}
			s.evolved = {k: true} if lv == 6 else {}
			s.clock = {}
			for q in m.ops: q.cool = 1e9; q.hp = 1e6; q.hp_max = 1e6
			w.scale_hp = 1.0
			var before: int = w.killed
			for a in 24: w.spawn(0, o.position + Vector3(cos(a * 0.26), 0, sin(a * 0.26)) * 4.0)
			run(m, 3.0)
			for b in 45: await process_frame      # le brasero vole en temps réel
			run(m, 4.0)
			ok(w.killed > before, "%s niveau %s : %d abattues" % [k, "évolué" if lv == 6 else str(lv), w.killed - before])
	# objets
	wipe(m)
	s.got = {}
	s.evolved = {}
	for q in s.items: q.node.queue_free()      # restes des essais précédents
	s.items.clear()
	m.ops[2].hp = 1.0
	for k in ["soin", "aimant", "eclair", "coffre"]: s.item(k, o.position)
	s.chests = 0
	for q in s.items.duplicate(): s._items()
	ok(m.ops[2].hp > 1.0 and s.items.is_empty() and s.chests == 1, "objets au sol")
	s.chests = 0
	# chute et relève
	for q in m.ops: q.hp_max = 100.0; q.hp = 100.0
	var v = m.ops[3]
	v.hurt(1e6, null)
	ok(not v.alive, "un passeur tombe")
	v.position = o.position + Vector3(1, 0, 0)
	var bur: int = C.fallen.size()
	run(m, 5.0)
	ok(v.alive and C.fallen.size() == bur, "il se relève près des siens, personne n'est enterré")
	# relais
	var re: Dictionary = m.city.relays[0]
	var keep: Vector3 = o.position
	for q in m.ops: q.hp_max = 1e6; q.hp = 1e6
	o.position = re.pos + Vector3(2.5, 0, 0)
	run(m, 4.0)
	ok(re.on, "le relais se ranime quand on reste à côté")
	o.position = keep
	run(m, 60.0)
	ok(not re.on, "puis il s'épuise")
	# pilotage
	wipe(m)
	m.steer = Vector3(1, 0, 0)
	var x0: float = o.position.x
	var gone := false
	for a in 8:
		m.steer = Vector3(cos(a * PI / 4), 0, sin(a * PI / 4))
		var p0: Vector3 = o.position
		for k in 20: for q in m.ops: q.tick(0.05)
		if o.position.distance_to(p0) > 2.0: gone = true
		if not m.city.walkable(o.position): gone = false
	ok(gone, "l'équipe se pilote au clavier")
	m.steer = Vector3.ZERO
	# fin
	m.elapsed = 330.0
	s.best = 250
	var lum: int = G.lumens
	m.ops[1].hurt(1e6, null)
	m.finish(false, "test")
	ok(G.lumens > lum and C.nights["0"].t >= 330.0 and C.feats.has("cinq") and C.feats.has("serie") and C.fallen.size() == bur, "fin : gains, record, défis, aucun mort")
	ok(not G.done.has(0), "la campagne n'avance pas")
	var f: Array = C.night_over(0, {"t": 400, "k": 5, "lv": 2, "combo": 250, "evo": 0})
	ok(not f.any(func(q): return q.contains("Défi")), "un défi n'est payé qu'une fois")
	var d: Dictionary = JSON.parse_string(JSON.stringify(C.to_dict()))
	C.from_dict(d)
	ok(C.night_best(0).begins_with("6:40") and C.feats.size() == 2, "records et défis sauvegardés")
	d.erase("nights")
	d.erase("feats")
	C.from_dict(d)
	ok(C.nights.is_empty() and C.feats.is_empty(), "ancienne sauvegarde acceptée")
	m.queue_free()
	await process_frame
	await process_frame
	# --- campagne
	m = await load_m(G, 5)
	ok(not m.vigil and m.surge != null and m.swarm.n == 0, "campagne : pas d'essaim au départ")
	m.ops[0].position = m.city.relays[0].pos + Vector3(2.5, 0, 0)
	m.finish_job("relay", m.city.relays[0], null)
	ok(m.swarm.n > 8, "ranimer un relais attire un vol (%d)" % m.swarm.n)
	m.swarm.n = 0
	var g1 = m.foe("guard", m.ops[0].position + Vector3(5, 0, 0))
	g1.hurt(1e6, m.ops[0])
	ok(m.surge.g > 0, "un Veilleur abattu laisse des braises")
	m.surge.got = {"bobine": 5}
	m.stealth = true
	var g2 = m.foe("guard", m.ops[0].position + Vector3(4, 0, 0))
	g2.shown = true
	m.close.append(g2)
	for k in 60: m.surge.tick(0.05)
	ok(g2.hp == g2.hp_max, "en discrétion, les armes automatiques dorment")
	m.stealth = false
	for k in 100: m.surge.tick(0.05)
	ok(g2.hp < g2.hp_max or not g2.alive, "à découvert, elles frappent les Veilleurs")
	m.queue_free()
	await process_frame
	await process_frame
	G.embers = false
	m = await load_m(G, 0)
	ok(m.surge == null and m.swarm == null, "option coupée : la mission d'avant")
	m.finish_job("relay", m.city.relays[0], null)
	m._stun(m.ops[0].position, 5.0, 1.0, true)
	m.ops[0].tick(0.05)
	m.explode(m.ops[0].position + Vector3(20, 0, 0), 3.0, 10.0)
	ok(true, "et rien ne casse sans l'essaim")
	print("%d ÉCHECS" % bad)
	quit(bad)
