extends SceneTree
## Vérifie foule, Emprise, tempo, gadgets, navettes, coffres, réseau, laboratoire, dilemmes et fins.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func wait(m, t: float) -> void:
	for i in int(t / 0.05):
		for u in m.units.duplicate(): if is_instance_valid(u): u.tick(0.05)
		for q in m.rides: q.tick(0.05)
		m.pw.tick(0.05)
func load_m(G, i: int):
	G.args = {"bot": str(i + 1)}
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for k in 3: await process_frame
	m.set_process(false)
	for u in m.ops:
		u.stop()
		u.job = {}
	for u in m.units.duplicate():
		if u.team == "guard":
			m.units.erase(u)
			u.queue_free()
	return m
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var C = root.get_node("C")
	G.args = {}
	G.reset()
	var real = G.SAVE
	G.args = {"bot": "0"}
	var m = await load_m_safe(G, 4)
	var pw = m.pw
	var o = m.ops[0]
	m.stealth = true
	var near := func(d: Vector3) -> Vector3: return o.position + d
	# Appel
	for i in 9: m._spawn("civ", "civ", m.civ_stats(), near.call(Vector3(2 + i % 3, 0, i / 3)))
	m.sel.assign([o]); pw.toggle_call()
	ok(pw.caller == o, "l'Appel démarre")
	for i in 10:
		o.energy = 100.0
		wait(m, 1.0)
	ok(pw.followers.size() >= 5, "des habitants suivent (%d)" % pw.followers.size())
	# Un Veilleur doute
	var g = m.foe("guard", near.call(Vector3(3, 0, 0)))
	g.stun = 999.0
	for i in 40:
		o.energy = 100.0
		wait(m, 1.0)
		if g.team == "ally": break
	ok(g.team == "ally" and g.bond == "appel" and pw.turned == 1, "un Veilleur est convaincu")
	pw.toggle_call()
	ok(pw.caller == null, "l'Appel s'arrête")
	# Emprise
	var g2 = m.foe("guard", near.call(Vector3(-2, 0, 1)))
	g2.stun = 5.0
	o.energy = 100.0
	ok(pw.grip(o, g2) and g2.team == "ally" and o.energy < 60.0, "l'Emprise saisit un Veilleur et coûte de la charge")
	g2.bond_t = 0.01
	wait(m, 0.2)
	ok(g2.team == "guard" and g2.stun > 0.0, "l'Emprise se rompt")
	g2.hurt(9999, null)
	var dr = m.foe("drone", near.call(Vector3(1, 0, 1)))
	o.energy = 100.0
	ok(not pw.grip(o, dr), "pas d'Emprise sur un drone")
	dr.hurt(9999, null)
	# Tempo
	o.tempo = 2
	wait(m, 15.0)
	ok(o.tempo == 0 and o.sat < 100.0, "la fureur finit en contrecoup")
	# Gadgets
	for k in ["fumee", "nuit", "prisme", "luciole"]:
		C.gear[o.kind] = k
		pw.gadget_left[o] = 1
		var n0 = m.units.size()
		pw.gadget(o, near.call(Vector3(5, 0, 0)))
		var yes: bool = {"fumee": pw.veils.size() == 1, "nuit": pw.dark_at(near.call(Vector3(5, 0, 0))), "prisme": pw.mines.size() == 1, "luciole": m.units.size() == n0 + 1}[k]
		ok(yes and pw.gadget_left[o] == 0, "gadget " + k)
	var g3 = m.foe("guard", pw.mines[0].pos)
	g3.stun = 9.0
	pw.tick(0.05)
	ok(pw.mines.is_empty() and g3.hp < g3.hp_max, "la mine touche le Veilleur")
	# Barricade et diversion
	var spot = null
	for s in m.city.streets:
		var lib := true
		for dz in range(-4, 5): for dx in range(-4, 5): if not m.city.walkable(s + Vector3(dx, 0, dz)): lib = false
		if lib: spot = s
	if spot != null:
		pw.barricade(spot)
		ok(not m.city.walkable(spot + Vector3(0.5, 0, 0.5)), "barricade dressée")
	pw.diversion(near.call(Vector3(6, 0, 0)))
	ok(pw.free_hands().any(func(u): return u.errand > 0.0), "diversion envoyée")
	# Navette
	var b = pw.boats[0]
	for q in m.ops:
		var c = m.city.near_free(b.pos)
		q.position = Vector3(c.x + 0.5, 0, c.y + 0.5)
		q.sat = 0.0
	m.sel.assign(m.ops)
	m.order(b.pos, null)
	wait(m, 3.0)
	ok(b.riders.size() >= 4 and m.ops.all(func(u): return u.aboard), "l'équipe embarque")
	m.order(m.city.docks[1], null)
	var p0 = b.pos
	wait(m, 4.0)
	ok(b.pos.distance_to(p0) > 10.0, "la navette avance")
	wait(m, 60.0)
	m.order(m.city.streets.filter(func(s): return s.distance_to(m.city.docks[1]) < 9.0)[0], null)
	wait(m, 20.0)
	ok(m.ops.all(func(u): return not u.aboard and u.visible), "l'équipe débarque")
	# Coffre et charge
	m.finish_job("vault", m.city.vaults[0], o)
	ok(pw.money == 300 and pw.frag_found >= 3, "coffre vidé")
	var hp0 = m.ops[1].hp
	m.ops[1].position = near.call(Vector3(0, 0, 0))
	pw.charges.append({"pos": m.ops[1].position, "t": 0.2, "spr": m.city.vaults[0].spr, "light": m.city.vaults[0].light})
	wait(m, 0.5)
	ok(pw.charges.is_empty() and m.ops[1].hp < hp0, "la charge explose")
	m.free()
	# Stratégie
	C.reset(); G.lumens = 1000
	C.power[0] = 3
	C.project = "portevoix"; C.work = 0; C.engineers = 1
	C.turn(0, true, 5, 0)
	ok(C.tech.has("portevoix") and C.project == "", "le laboratoire livre")
	ok(C.hope[0] > 60 and C.hope[1] < 50, "l'espoir suit le courant")
	ok(C.volunteers(0) > 0, "des volontaires arrivent")
	C.grafts["fanal"][0] = 1
	ok(is_equal_approx(C.graft("fanal", "acc"), 0.12) and C.graft("fanal", "hp") == 1.0, "greffe appliquée")
	for k in C.EVENTS:
		for w in ["a", "b"]:
			C.pending = k
			ok(C.choose(w) != "" and C.pending == -1, "dilemme %d%s" % [k, w])
	C.reset(); C.call_score = 40
	ok(C.ending() == "voix", "fin : la ville se rallume")
	C.grip_score = 30
	ok(C.ending() == "emprise", "fin : le calme")
	C.reset(); C.hope = [10, 10, 10, 10, 10]
	ok(C.ending() == "braise", "fin : lumière vacillante")
	var d = JSON.parse_string(JSON.stringify(C.to_dict()))
	C.reset(); C.from_dict(d)
	ok(C.hope[3] == 10 and C.gear["fanal"] == "fumee", "sauvegarde relue")
	print("ÉCHECS: %d" % bad)
	quit(bad)
func load_m_safe(G, i: int):
	return await load_m(G, i)
