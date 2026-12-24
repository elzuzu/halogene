extends SceneTree
## Joue la campagne de bout en bout (victoires simulées), avec sauvegarde et relecture à chaque mission.
## À lancer avec APPDATA pointant vers un dossier temporaire : écrit user://campagne.json.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var C = root.get_node("C")
	if G.has_save():
		print("FAIL une sauvegarde existe déjà ici, arrêt"); quit(1); return
	G.reset()
	for i in G.MISSIONS.size():
		ok(G.unlocked == i, "mission %d débloquée" % [i + 1])
		G.current = i
		var m = load("res://mission.tscn").instantiate()
		root.add_child(m)
		for k in 3: await process_frame
		for k in 3: m.pw.rally(m.units.filter(func(u): return u.team == "civ")[0], "appel")
		m.pw.frag_found = 4
		m.finish(true, "")
		ok(m.hud.panel != null, "écran de fin")
		m.free()
		if C.pending >= 0:
			var menu = load("res://menu.tscn").instantiate()
			root.add_child(menu)
			await process_frame
			menu.hub()
			C.choose("b")
			menu.hub()
			menu.free()
		if C.project == "":
			for p in C.PROJECTS:
				if not C.tech.has(p.id) and C.frags >= p.frag:
					C.frags -= p.frag; C.project = p.id; C.work = 0
					break
		if C.spare() > 0: C.power[i % 5] += 1
		G.save_game()
		var a := JSON.stringify([G.lumens, G.done, G.unlocked, C.to_dict()])
		G.reset()
		G.load_game()
		ok(JSON.stringify([G.lumens, G.done, G.unlocked, C.to_dict()]) == a, "sauvegarde %d identique après relecture" % [i + 1])
	ok(G.done.size() == G.MISSIONS.size(), "toutes les missions terminées")
	ok(C.ending() == "voix", "fin obtenue : " + C.ENDINGS[C.ending()][0])
	print("lumens=%d fragments=%d projets=%s espoir=%s" % [G.lumens, C.frags, C.tech, C.hope])
	print("ÉCHECS: %d" % bad)
	quit(bad)
