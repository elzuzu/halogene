extends SceneTree
## Vérifie armes, butin, armurerie, immeubles destructibles, véhicules, détournement et reprise des anciennes sauvegardes.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func wait(m, t: float) -> void:
	for i in int(t / 0.05):
		for u in m.units.duplicate(): if is_instance_valid(u): u.tick(0.05)
		for q in m.rides: q.tick(0.05)
		m.pw.tick(0.05)
		m._lighting(0.05)
		m._cutaway(0.05)
func load_m(G, i: int):
	G.args = {"bot": str(i + 1)}
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for k in 3: await process_frame
	m.set_process(false)
	m.bot = false
	for u in m.ops: u.stop(); u.clear_orders()
	for u in m.units.duplicate():
		if u.team == "guard" and not u.wheels():
			m.units.erase(u); u.queue_free()
	return m
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var C = root.get_node("C")
	G.args = {"bot": "0"}
	G.reset()
	var m = await load_m(G, 9)
	m.stealth = false
	var o = m.ops[0]
	for u in m.units.duplicate():
		if u.wheels(): m.units.erase(u); u.queue_free()
	# --- armes
	ok(o.bag.size() == 2 and o.bag[1].id == "petard", "charges confiées pour la mission")
	var A = load("res://scripts/arms.gd")
	for id in A.W:
		if id == "petard": continue
		o.bag = [{"id": "sig", "ammo": -1}, {"id": id, "ammo": A.W[id].ammo}]
		for z in m.ops: z.hp = z.hp_max      # les essais d'explosifs ne doivent pas user l'équipe
		o.hold(1)
		var g = m.foe("heavy", o.position + Vector3(4, 0, 0))
		var g2 = m.foe("heavy", g.position + Vector3(2, 0, 0))
		g.stun = 99.0; g2.stun = 99.0
		m.sel.assign([o]); o.target = g; o.forced = true
		wait(m, 5.0)
		for k in 6: await create_timer(0.1).timeout
		ok(g.hp < g.hp_max and o.bag[1].ammo < A.W[id].ammo, "%s touche et consomme (%d restants)" % [A.W[id].name, o.bag[1].ammo])
		if id == "foudre" or id == "verrier": ok(g2.hp < g2.hp_max, "  et atteint le voisin")
		if id == "chalumeau": ok(g.burn > 0.0 or not g.alive, "  et brûle")
		for x in [g, g2]: m.units.erase(x); x.queue_free()
		o.clear_orders()
	o.bag = [{"id": "sig", "ammo": -1}, {"id": "aiguille", "ammo": 1}]
	o.hold(1); o.spend()
	ok(o.held == 0 and o.st.dmg == G.OPS[0].dmg, "chargeur vide : retour à l'arme attitrée")
	var gq = m.foe("guard", o.position + Vector3(5, 0, 0))
	while not gq.elite.is_empty(): m.units.erase(gq); gq.free(); gq = m.foe("guard", o.position + Vector3(5, 0, 0))
	o.bag[1].ammo = 5; o.hold(1); m.stealth = true; o.target = gq; o.forced = true; gq.facing = 0.0; gq.stun = 9.0
	wait(m, 4.0)
	ok(not gq.alive and m.stealth, "l'Aiguille abat sans donner l'alerte")
	m.stealth = false
	o.clear_orders()
	m.pw.drop_arm(o.position, "crecelle"); wait(m, 0.1)
	ok(o.bag.size() == 3 and o.bag[2].id == "crecelle", "arme ramassée au sol")
	m.hud.bag(); ok(m.hud.panel != null and m.paused, "inventaire ouvert, temps arrêté")
	# Échange : receveur à portée, une case libre, sans l'arme en double (le butin au sol est aléatoire)
	m.ops[1].bag = m.ops[1].bag.slice(0, 2); m.ops[1].position = o.position + Vector3(1, 0, 0)
	m.hud._give(o, 2); m.hud._bag_fill(); ok(m.ops[1].bag.any(func(q): return q.id == "crecelle") and o.bag.size() == 2, "arme passée à Mascaret")
	m.hud.bag(); ok(not m.paused, "inventaire refermé")
	# --- immeubles
	var b = m.city.buildings.filter(func(x): return x.hp != INF and not x.tower)[0]
	var mid: Vector3 = b.box.get_center() * Vector3(1, 0, 1)
	ok(not m.city.walkable(mid), "l'immeuble bloque")
	m.city.batter(mid, 3.0, b.max * 0.6, m)
	ok(m.city.buildings.has(b) and b.hp < b.max, "il encaisse une première charge")
	m.city.batter(mid, 3.0, b.max, m)
	wait(m, 0.5)
	for k in 20: await create_timer(0.1).timeout
	var fr := 0
	for z in 8: for x in 8: if m.city.walkable(b.box.position + Vector3(x + .5, 0, z + .5)): fr += 1
	ok(not m.city.buildings.has(b) and m.city.razed == 1 and fr > 10, "il s'effondre, gravats praticables (%d cases sur 64)" % fr)
	ok(m.city.los(mid + Vector3(-3.4, 0, .5), mid + Vector3(3.4, 0, .5)), "la vue passe au-dessus des gravats")
	var t = m.city.towers[0]
	o.bag = [{"id": "sig", "ammo": -1}, {"id": "petard", "ammo": 2}]
	var cc = m.city.near_free(m.city.wall_point(t, m.city.start)); o.position = Vector3(cc.x + .5, 0, cc.y + .5)
	m.sel.assign([o]); m.order_fire(o.position, t)
	wait(m, 9.0)
	ok(m.city.towers.size() == 2 and o.alive, "charge posée, recul, antenne abattue (vie %d, reste %d, solidité %d, charges %d, munitions %d, distance %.1f)" % [o.hp, m.city.towers.size(), t.hp, m.pw.charges.size(), o.bag[1].ammo, m.city.box_dist(t, o.position)])
	ok(m.city.razed == 1, "les immeubles voisins tiennent")
	# --- véhicules
	for u in m.ops: u.hp = u.hp_max
	var fl = m.rides.filter(func(q): return q.kind == "glisseur")[0]
	for u in m.ops: var c = m.city.near_free(fl.position + Vector3(2, 0, 0)); u.position = Vector3(c.x + .5, 0, c.y + .5); u.clear_orders(); u.stop()
	m.sel.assign(m.ops); m.order(fl.position, null); wait(m, 4.0)
	ok(fl.riders.size() == 4, "l'équipe monte dans le glisseur")
	m.order(m.city.exit_pos, null); wait(m, 2.5)
	ok(fl.alt > 5.0, "il décolle")
	wait(m, 25.0)
	ok(fl.position.distance_to(m.city.exit_pos) < 3.0 and fl.alt < 0.5, "il survole la ville et se pose")
	m.leave_ride(); ok(fl.riders.is_empty() and o.visible and m.city.walkable(o.position), "l'équipe descend")
	var car = m.add_ride("berline", m.city.start)
	for u in m.ops: car.enter(u)
	var far = m.city.streets.filter(func(s): return m.city.road_path(car.position, s).size() > 12)[0]
	var p0: Vector3 = car.position
	m.order(far, null); wait(m, 15.0)
	ok(car.position.distance_to(p0) > 12.0, "la berline roule (%d m)" % car.position.distance_to(p0))
	var h0 = o.hp
	o.hurt(50.0, null); ok(o.hp == h0 and car.hp < car.st.hp, "la carrosserie encaisse pour les passagers")
	car.hurt(9999.0); ok(not car.alive and not o.aboard and o.ride == null and o.alive, "détruite : passagers éjectés, vivants")
	# circulation
	var ai = m.add_ride("berline", m.city.start); ai.cruise(); p0 = ai.position
	var loin := 0.0          # le plus loin atteint : une ronde peut revenir à son départ
	for k in 40:
		wait(m, 0.5)
		loin = maxf(loin, ai.position.distance_to(p0))
	ok(loin > 4.0, "la circulation civile roule (%d m)" % loin)
	# ennemi et détournement
	for u in m.ops: u.hp = u.hp_max; u.clear_orders()
	var rh = m.foe("rhino", o.position + Vector3(6, 0, 0))
	rh.stun = 3.0
	m.sel.assign([o]); m.order(rh.position, rh); wait(m, 6.0)
	ok(m.hijacked == 1 and o.ride != null and o.ride.kind == "rhino", "Rhino paralysé puis détourné")
	var gg = m.foe("guard", o.position + Vector3(9, 0, 0)); gg.stun = 9.0; gg.shown = true
	m.finish_job("ride", {"ride": o.ride}, m.ops[1])
	m.leave_ride()
	var rk = m.foe("rhino", o.position + Vector3(8, 0, 0)); rk.hurt(99999.0, o)
	ok(not rk.alive, "Rhino ennemi destructible")
	m.free()
	# --- campagne
	G.reset(); G.lumens = 500
	C.loadout["fanal"][0] = "aiguille"; C.stock = {"verrier": 1}
	var fake := [{"alive": true, "kind": "fanal", "st": {"name": "F"}, "bag": [{"id": "sig", "ammo": -1}, {"id": "aiguille", "ammo": 0}, {"id": "crecelle", "ammo": 280}, {"id": "petard", "ammo": 1, "issued": true}]}]
	C.stow(fake, 0, 2)
	ok(C.loadout["fanal"] == ["aiguille", "crecelle", ""] and C.known.has("crecelle") and G.lumens == 470 and C.hope[0] == 42, "retour : butin rangé, munitions payées, espoir en baisse")
	fake[0].alive = false; C.stow(fake, 0, 0)
	ok(C.loadout["fanal"] == ["", "", ""], "évacué : armes perdues")
	var d = JSON.parse_string(JSON.stringify(C.to_dict())); C.reset(); C.from_dict(d)
	ok(C.stock.get("verrier", 0) == 1 and C.known.has("crecelle"), "armurerie sauvegardée")
	if OS.get_environment("HALO_TMP") == "1" and not G.has_save():
		G.args = {}
		for q in [[1, {"done": [0, 1, 2], "unlocked": 3}, [0, 1, 3], 4], [2, {"done": [0, 1, 2, 3, 4, 5, 6], "unlocked": 7}, [0, 1, 2, 3, 4, 5, 7], 8], [2, {"done": range(10), "unlocked": 9}, [0, 1, 2, 3, 4, 5, 7, 8, 10, 11], 11]]:
			q[1].ver = q[0]
			var f = FileAccess.open(G.SAVE, FileAccess.WRITE); f.store_string(JSON.stringify(q[1])); f.close()
			G.reset(); G.load_game()
			ok(G.done == q[2] and G.unlocked == q[3], "ancienne sauvegarde v%d reprise : %s, mission %d ouverte" % [q[0], G.done, G.unlocked + 1])
	# Chaque arme a son modèle, sa peinture et son tir.
	var guns = load("res://scripts/guns.gd")
	var seen := {}
	var shots := {}
	for id in load("res://scripts/arms.gd").W.keys() + ["fanal", "mascaret", "vingtdeux", "cormoran"]:
		ok(guns.M.has(id), "arme décrite : " + id)
		var g = guns.model(id)
		seen[g.mesh] = true
		shots["%s %s" % [guns.M[id].fx, guns.M[id].col]] = true
		var box: AABB = g.mesh.get_aabb()
		ok(absf(box.end.z - g.tip.z) < 0.12, "bout du canon de %s au bout du modèle" % id)
	ok(seen.size() == 12 and shots.size() == 12, "douze armes, douze modèles, douze tirs")
	print("ÉCHECS: %d" % bad)
	quit(bad)
