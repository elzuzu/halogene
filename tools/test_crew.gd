extends SceneTree
## Vérifie la mort définitive, la relève, la sauvegarde, la fin de campagne, et la taille des cartes.
## À lancer avec APPDATA vers un dossier temporaire : écrit user://campagne.json.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func start(G):
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for k in 3: await process_frame
	m.set_process(false)
	return m
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var C = root.get_node("C")
	if G.has_save():
		print("FAIL une sauvegarde existe déjà ici, arrêt"); quit(1); return
	G.args = {}
	G.reset()
	for ms in G.MISSIONS:
		var r: Array = load("res://scripts/maps.gd").ALL[ms.map]
		if r.size() != 32 or r.any(func(q): return q.length() != 32): ok(false, "carte " + ms.map)
	ok(true, "douze cartes de 256 m de côté")
	G.lumens = 1000; G.current = 0
	G.ups["mascaret"] = [2, 1, 0]
	C.grafts["mascaret"] = [0, 1]
	C.loadout["mascaret"] = ["crecelle", "", ""]
	var m = await start(G)
	var o = m.ops[1]
	ok(o.kind == "mascaret" and o.bag.size() == 2, "Mascaret part avec sa Crécelle")
	o.hurt(99999, null)
	for i in 100: o.tick(0.1)
	ok(not C.vacant("mascaret") and o.down_t > 30.0, "à terre : encore un délai pour intervenir")
	for i in 400: o.tick(0.1)
	ok(C.vacant("mascaret") and C.fallen.size() == 1 and C.fallen[0].id == -1, "délai écoulé : mort définitive")
	ok(C.grafts["mascaret"] == [-1, -1] and G.ups["mascaret"] == [1, 0, 0] and C.loadout["mascaret"] == ["", "", ""], "greffes et armes perdues, équipement diminué")
	ok(m.pw.loot.any(func(l): return l.get("arm", "") == "crecelle"), "son arme reste au sol")
	G.reset(); G.load_game()
	ok(C.vacant("mascaret") and C.fallen.size() == 1, "la mort est déjà sauvegardée en pleine mission")
	m.finish_job("revive", {"unit": m.ops[2]}, m.ops[0])
	m.ops[3].hurt(99999, null)
	m.finish(true, "")
	ok(C.wounded == ["cormoran"] and not C.vacant("cormoran"), "à terre à la victoire : blessure, pas de mort")
	ok(C.crew["fanal"].runs == 1 and C.pool.size() == 5, "ancienneté gagnée, une recrue arrive")
	m.free()
	var l0: int = G.lumens
	C.enlist("mascaret", 1); G.save_game()
	ok(C.who("mascaret") == "Tison" and G.lumens == l0 - 250 and not C.pool.has(1), "Tison prend le poste")
	ok(C.say("x, dit {mascaret}. {fanal} part.") == "x, dit Tison. Fanal part.", "l'histoire parle des vivants")
	ok(is_equal_approx(C.graft("mascaret", "speed"), 1.1) and C.crew["fanal"].xp + C.crew["fanal"].lv > 1, "don de la recrue, expérience du vétéran")
	G.reset(); G.load_game()
	ok(C.who("mascaret") == "Tison" and C.pool.size() == 4 and C.crew["fanal"].runs == 1, "équipe relue après sauvegarde")
	# équipe à trois, abandon
	C.bury("cormoran", "essai")
	G.current = 6
	m = await start(G)
	ok(m.ops.size() == 3 and m.ops[1].st.name == "TISON", "départ à trois, la recrue porte son nom")
	m.select(3); m.hud._bag_fill()
	for i in 3: m.hud.queue_redraw(); await process_frame
	var q = m.hud.map_point(m.hud.size - Vector2(28 + 148, 28 + 148))
	ok(q.distance_to(Vector3(128, 0, 128)) < 1.0, "minicarte : le centre renvoie au centre")
	ok(m.hud.map_point(Vector2(50, 50)) == Vector3.INF, "minicarte : rien en dehors")
	m.ops[2].hurt(99999, null)
	m.free()
	ok(C.vacant("vingtdeux") and C.fallen.size() == 3, "quitter en laissant quelqu'un à terre : mort définitive")
	# anéantissement et fin de campagne
	m = await start(G)
	for u in m.ops: u.hurt(99999, null)
	ok(m.over and C.manned() == 0 and not C.is_over(), "équipe anéantie, la relève reste")
	m.free()
	ok(C.hire_cost() == 0, "sans personne, la relève est gratuite")
	var menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	for t in ["carte", "equipe", "atelier", "greffes", "armurerie", "reseau", "labo"]:
		menu.tab = t; menu.hub(); await process_frame
	ok(true, "la cachette s'affiche sans équipe")
	for k in C.GRAFTS: if not C.pool.is_empty(): C.enlist(k, C.pool[0])
	ok(C.manned() == 4, "nouvelle équipe complète")
	for k in C.GRAFTS: C.bury(k, "essai")
	C.pool = []
	menu.hub(); await process_frame
	ok(C.is_over(), "plus personne : la campagne s'arrête")
	menu.free()
	# ancienne sauvegarde sans équipe
	var f = FileAccess.open(G.SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"ver": 3, "done": [0, 1], "unlocked": 2, "camp": {"frags": 5}})); f.close()
	G.reset(); G.load_game()
	ok(C.manned() == 4 and C.pool.size() == 4 and C.frags == 5, "ancienne sauvegarde : équipe d'origine au complet")
	print("ÉCHECS: %d" % bad)
	quit(bad)
