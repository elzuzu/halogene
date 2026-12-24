extends SceneTree
## Vérifie cartes, ordres souris/clavier, pause, discrétion, capacités, fin de mission.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func key(m, k: int) -> void:
	var e := InputEventKey.new()
	e.keycode = k; e.physical_keycode = k; e.pressed = true
	m._unhandled_input(e)
func mouse(m, b: int, p: Vector2, down := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b; e.position = p; e.pressed = down
	m._unhandled_input(e)
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	G.args = {"bot": "0"}      # empêche toute écriture de la vraie sauvegarde
	for i in G.MISSIONS.size():
		var c = load("res://scripts/city.gd").new()
		root.add_child(c)
		c.build(G.MISSIONS[i])
		var pts := []
		for r in c.relays + c.terminals + c.vaults + c.kilns: pts.append(r.pos)
		for s in c.spawns: pts.append(s.pos)
		pts.append_array(c.engineers)
		if c.exit_pos != Vector3.INF: pts.append(c.exit_pos)
		if c.captive != Vector3.INF: pts.append(c.captive)
		var miss := 0
		for p in pts:
			var pa = c.path(c.start, p)
			if pa.is_empty() or pa[-1].distance_to(p) > 4.0: miss += 1
		ok(miss == 0, "mission %d : %d points tous accessibles" % [i + 1, pts.size()])
		for b in c.towers: pts.append(c.wall_point(b, c.start))
		for q in c.garage + c.spawns.filter(func(x): return x.kind in ["rhino", "convoy"]):
			var n := 0
			for s in c.streets: if c.road_path(q.pos, s).size() > 3: n += 1
			ok(q.kind == "glisseur" or n > c.streets.size() * 0.5, "mission %d : %s rejoint %d rues sur %d" % [i + 1, q.kind, n, c.streets.size()])
		for dk in c.docks:
			var a = c.near_water(dk)
			var far = c.near_water(Vector3(c.w - 4, 0, c.h - 4))
			ok(a.x >= 0 and c.water.get_id_path(a, far).size() > 5, "mission %d : navette libre de naviguer" % [i + 1])
		c.free()
	G.args = {"nosave": "1"}
	G.reset()
	G.current = 0
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for i in 5: await process_frame
	ok(m.stealth and m.sel.size() == 4, "départ en discrétion, équipe sélectionnée")
	key(m, KEY_3); ok(m.sel.size() == 1 and m.sel[0].kind == "vingtdeux", "touche 3 sélectionne Vingt-Deux")
	key(m, KEY_TAB); ok(m.sel.size() == 4, "Tab sélectionne tout")
	key(m, KEY_SPACE); ok(m.paused and Engine.time_scale == 0.0, "Espace met en pause")
	var dest: Vector3 = m.city.start + Vector3(0, 0, 12)
	mouse(m, MOUSE_BUTTON_RIGHT, m.cam.unproject_position(dest))
	ok(m.ops[0].path.size() > 0, "ordre donné pendant la pause")
	var p0: Vector3 = m.ops[0].position
	for i in 5: await process_frame
	ok(m.ops[0].position == p0, "personne ne bouge en pause")
	key(m, KEY_SPACE)
	for i in 40: await process_frame
	ok(m.ops[0].position != p0, "reprise du déplacement")
	mouse(m, MOUSE_BUTTON_LEFT, Vector2.ZERO); mouse(m, MOUSE_BUTTON_LEFT, m.root_size() if m.has_method("root_size") else Vector2(4000, 4000), false)
	ok(m.sel.size() >= 1, "sélection au cadre")
	key(m, KEY_F); ok(not m.stealth, "F quitte la discrétion")
	for o in m.ops:
		var g = m.foe("guard", o.position + Vector3(3, 0, 0))
		m.sel.assign([o]); o.energy = 100.0
		key(m, KEY_R); ok(m.aiming == o, "visée " + o.st.abil)
		mouse(m, MOUSE_BUTTON_LEFT, m.cam.unproject_position(g.position))
		ok(m.aiming == null and o.energy < 70.0, "capacité lancée")
		if o.kind == "vingtdeux": ok(g.stun > 3.0, "court-circuit paralyse")
		if o.kind == "cormoran": ok(not g.alive, "harpon abat")
	var v = m.ops[1]
	v.hurt(9999, null); ok(not v.alive and v.down_t > 0, "passeur à terre")
	m.finish_job("revive", {"unit": v}, m.ops[0]); ok(v.alive and v.hp > 0, "passeur relevé")
	m.blow(m.city.barrels[0]) if m.city.barrels.size() else null
	key(m, KEY_ESCAPE); ok(m.hud.panel != null and m.paused, "menu pause"); key(m, KEY_ESCAPE)
	for o in m.ops: if o.alive: o.hurt(9999, null)
	ok(m.over and m.hud.panel != null, "équipe éliminée : écran d'échec")
	await process_frame
	ok(root.get_node("C").manned() == 0 and root.get_node("C").fallen.size() == 4, "équipe perdue : quatre morts définitives")
	print("ÉCHECS: %d" % bad)
	quit(bad)
