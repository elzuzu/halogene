extends SceneTree
## Récit : scènes, rebondissements, défis, fins, nouvelle boucle, sauvegardes.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var C = root.get_node("C")
	var Sg = load("res://scripts/saga.gd")
	var Ci = load("res://scripts/cine.gd")
	if G.has_save(): print("FAIL une sauvegarde existe déjà ici, arrêt"); quit(1); return
	G.args = {}
	G.reset()
	# --- matière
	var all := [Sg.PROLOGUE]
	for k in 12: all.append_array([Sg.BEFORE[k], Sg.AFTER[k]])
	for e in Sg.ENDS: all.append(Sg.epilogue(e))
	var miss := []
	var long := []
	for sc in all:
		for l in sc:
			if l[0] != "" and G.img(l[0]) == null: miss.append(l[0])
			if l[1] != "" and not Sg.CAST.has(l[1]) and not C.ORIGIN.has(l[1]): miss.append(l[1])
			if l[2].length() > 215: long.append(l[2].left(30))
	for q in Sg.CAST.values(): if G.img(q[1]) == null: miss.append(q[1])
	for ms in G.MISSIONS: if G.img(ms.img) == null: miss.append(ms.img)
	ok(miss.is_empty(), "images et voix de toutes les scènes présentes %s" % [miss])
	ok(long.is_empty(), "aucune réplique trop longue %s" % [long])
	ok(all.all(func(q): return q[0][0] != ""), "chaque scène ouvre sur une image")
	var types := ["whole", "fast", "kills", "relays", "nogrip", "crowd", "clean", "hijack"]
	ok(range(12).all(func(i): return Sg.GOALS[i].size() == 3 and Sg.GOALS[i].all(func(g): return g[1] in types)), "trois défis valides par mission")
	ok(Sg.MOODS.size() == 12 and Sg.BEATS.size() == 12, "ambiance et rebondissements pour les douze missions")
	# --- morts et relève
	C.bury("cormoran", "x")
	C.crew["fanal"].id = 3
	var t7: Array = Ci.able(Sg.BEFORE[7])
	ok(t7.size() >= 1 and not t7.any(func(l): return l[1] == "cormoran"), "un mort ne parle plus, la scène tient debout")
	ok(not Ci.able(Sg.AFTER[8]).any(func(l): return l[2].contains("née aux Brumes")), "la relève ne récite pas le passé d'une autre")
	ok(range(12).all(func(i): return not Ci.able(Sg.BEFORE[i]).is_empty() and not Ci.able(Sg.AFTER[i]).is_empty()), "aucune scène vide")
	ok(Sg.epilogue("voix").any(func(l): return l[2].contains("lanterne par absent")), "l'épilogue nomme les absents")
	for k in C.GRAFTS: C.crew[k] = {}
	ok(range(12).all(func(i): return not Ci.able(Sg.AFTER[i]).is_empty()), "même sans personne")
	G.reset()
	# --- défis
	var s := {"t": 100.0, "fell": 0, "kills": 50, "rel": 3, "rels": 3, "grip": 0, "kept": 20, "razed": 0, "hijack": 1}
	var lum: int = G.lumens
	var lg: Array = C.light_stars(0, s)
	ok(C.star_of(0) == [true, true, true] and G.lumens == lum + 240 and lg.size() == 3, "trois lanternes, payées")
	C.light_stars(0, s)
	ok(G.lumens == lum + 240, "payées une seule fois")
	s.fell = 1
	C.light_stars(1, s)
	ok(C.star_of(1) == [false, true, true], "un défi manqué reste éteint")
	s.fell = 0
	for i in 12: C.light_stars(i, s)
	ok(C.star_total() == 36 and C.tier(3) and C.stock.size() >= 4, "36 lanternes : armes légendaires (%d)" % C.stock.size())
	# --- fins
	C.final = "libre"
	C.grip_score = 99
	ok(C.ending() == "voix", "éteindre le Phare : jamais la fin Emprise")
	C.hope = [10, 10, 10, 10, 10]
	ok(C.ending() == "braise", "sans espoir : la lumière vacille")
	C.final = "emprise"
	ok(C.ending() == "emprise", "garder le Phare")
	# --- sauvegarde
	C.told = [0, 1, 2]; C.briefed = [0]; C.ends = ["voix"]
	G.done = [0, 1, 2]; G.cycle = 1; G.vol_music = 0.3
	G.save_game()
	G.reset()
	G.done = []
	G.load_game()
	ok(C.told == [0, 1, 2] and C.briefed == [0] and C.star_total() == 36 and C.final == "emprise" and C.ends == ["voix"] and G.cycle == 1 and is_equal_approx(G.vol_music, 0.3), "tout survit à la sauvegarde")
	var f := FileAccess.open(G.SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"lumens": 5, "unlocked": 11, "done": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], "ver": 3, "camp": {"frags": 3}}))
	f.close()
	G.reset()
	G.done = []
	G.load_game()
	ok(C.told.size() == 11 and not (11 in C.told), "ancienne partie terminée : seule la fin reste à voir")
	# --- nouvelle boucle
	C.stars = {"0": [true, true, true]}
	C.crew["fanal"].lv = 7
	G.next_cycle()
	ok(G.cycle == 1 and G.done.is_empty() and G.unlocked == 0 and C.crew["fanal"].lv == 7 and C.star_total() == 3 and C.told.is_empty(), "nouvelle boucle : équipe et lanternes gardées, récit à neuf")
	# --- en mission : déclencheurs, ambiance, aube
	for i in 12:
		G.current = i
		var m = load("res://mission.tscn").instantiate()
		root.add_child(m)
		await process_frame
		m.set_process(false)
		var bads: Array = m.beats.filter(func(q): return m._due(q.at[0], q.at[1]) and q.at[0] != "hold")
		var known: bool = Sg.BEATS[i].all(func(q): return q.at[0] in ["step", "relays", "done", "crowd", "turned", "hold", "towers", "convoy", "marks", "boss"])
		var want: int = 0
		for q in m.beats: if q.at[0] == "done": want = maxi(want, q.at[1])
		var have: int = (m.city.terminals + m.city.vaults + m.city.kilns).size()
		var rel: int = 0
		for q in m.beats: if q.at[0] == "relays": rel = maxi(rel, q.at[1])
		var goal: Array = Sg.GOALS[i].filter(func(g): return g[1] == "relays" and m.city.relays.is_empty())
		ok(bads.is_empty() and known and want <= have and rel <= m.city.relays.size() and goal.is_empty(), "mission %d : rebondissements atteignables, aucun d'emblée %s" % [i + 1, bads.map(func(q): return q.at)])
		if i == 0:
			ok(m.lesson == -1, "pas de leçon en deuxième boucle")
			m.units.filter(func(u): return u.team == "guard")[0]
			G.cycle = 0
			var a = m.foe("guard", m.ops[0].position).hp
			G.cycle = 2
			var ok_ := true
			for z in 4: if m.foe("drone", m.ops[0].position).hp_max < G.FOES.drone.hp * 1.5: ok_ = false
			ok(ok_, "ennemis plus durs à chaque boucle")
		if i == 11:
			m.boss.hurt(1e9, m.ops[0])
			for k in 10: m._objectives(0.2)
			ok(m.sunrise > 0.0 and not m.over, "la Sentinelle tombe : l'aube avant le bilan")
			for k in 80:
				m._sky(0.1)
			m._objectives(0.2)
			ok(m.over, "puis la mission s'achève")
		m.queue_free()
		await process_frame
	print("%d ÉCHECS" % bad)
	quit(bad)
