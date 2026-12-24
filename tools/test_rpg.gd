extends SceneTree
## Vérifie raretés, propriétés, armes des ennemis, élites, niveaux, talents, atelier et sauvegarde.
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func wait(m, t: float) -> void:
	for i in int(t / 0.05):
		for u in m.units.duplicate(): if is_instance_valid(u): u.tick(0.05)
		m.pw.tick(0.05)
		m._lighting(0.05)
func load_m(G, i: int):
	G.current = i
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for k in 3: await process_frame
	m.set_process(false)
	return m
func clear(m) -> void:
	for u in m.units.duplicate():
		if u.team != "op": m.units.erase(u); u.queue_free()
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var C = root.get_node("C")
	var A = load("res://scripts/arms.gd")
	if G.has_save(): print("FAIL une sauvegarde existe déjà ici, arrêt"); quit(1); return
	G.args = {}
	G.reset()
	seed(11)
	# --- tirages
	var sane := true
	var kinds := {}
	for id in A.W:
		for r in 4:
			for n in 60:
				var k: String = A.forge(id, r)
				kinds[k] = 1
				var w: Dictionary = A.of(k)
				var ps: Array = A.props(k)
				if A.base(k) != id or A.tier(k) != r or ps.size() != [0, 1, 2, 3][r]: sane = false; print(k)
				if w.dmg < A.W[id].dmg or w.ammo < A.W[id].ammo or w.acc > 1.0 or w.rate < A.W[id].rate: sane = false; print(k)
				if ps.any(func(q): return ps.filter(func(z): return z[0] == q[0]).size() > 1): sane = false; print(k)
				if A.perks(k).any(func(s): return "%d" in s): sane = false
	ok(sane, "1 920 armes tirées, toutes cohérentes")
	ok(kinds.size() > 900, "tirages variés (%d différents)" % kinds.size())
	var cnt := [[0, 0, 0, 0], [0, 0, 0, 0]]
	for n in 6000: cnt[0][A.rare(0.0)] += 1; cnt[1][A.rare(1.0)] += 1
	ok(cnt[0][0] > cnt[0][1] and cnt[0][1] > cnt[0][2] and cnt[0][2] > cnt[0][3] and cnt[0][3] > 0, "rareté décroissante %s" % [cnt[0]])
	ok(cnt[1][3] > cnt[0][3] * 1.6 and cnt[1][0] < cnt[0][0], "meilleur butin en fin de campagne %s" % [cnt[1]])
	ok(A.rare(0.0, 1) >= 1, "rareté minimale respectée")
	# --- ennemis
	var m = await load_m(G, 0)
	ok(m.units.all(func(u): return u.elite.is_empty()), "pas d'élite dans la première mission")
	m.free()
	m = await load_m(G, 9)
	var held := {}
	var el := 0
	for u in m.units:
		if u.kind in ["guard", "heavy"] and u.team == "guard":
			held[u._gun()] = held.get(u._gun(), 0) + 1
			if not u.elite.is_empty(): el += 1
	print("     armes en mission 10 : ", held, " élites ", el)
	ok(held.size() >= 6 and el > 0, "armes variées et élites sur le terrain")
	clear(m)
	m.stealth = false
	var o = m.ops[0]
	for x in m.ops: x.clear_orders()
	for i in range(1, 4): m.ops[i].position += Vector3(0, 0, -30)      # hors de portée des arcs
	for id in A.FOE.guard:
		var g = null
		for n in 400:
			g = m.foe("guard", o.position + Vector3(5, 0, 0))
			if g.st.gun == id and g.elite.is_empty(): break
			m.units.erase(g); g.free()
		o.hp = o.hp_max; o.burn = 0.0
		var lost := 0.0
		for n in 200:
			g.cool = 0.0
			var h: float = o.hp
			m.shoot(g, o)
			lost += h - o.hp
			o.hp = o.hp_max
			if o.burn > 0.0 and id != "chalumeau": lost = -9999.0
		var dps: float = lost / 200.0 * g.st.rate
		ok(g._gun() == id and dps > 2.0 and dps < 18.0, "%s tire avec sa propre arme (%.1f dégâts/s)" % [g.st.name, dps])
		m.units.erase(g); g.free()
	o.burn = 0.0
	# --- élites
	for e in A.ELITE:
		var g = m.foe("guard", o.position + Vector3(6, 0, 0))
		while not g.elite.is_empty() : m.units.erase(g); g.free(); g = m.foe("guard", o.position + Vector3(6, 0, 0))
		var h0: float = g.hp_max
		m.promote(g, e.id)
		var n0: int = m.pw.loot.filter(func(l): return l.has("arm") and A.tier(l.arm) > 0).size()
		var x0: float = m.xp.get("fanal", 0.0)
		g.hurt(20.0, o)
		var took: float = g.hp_max - g.hp
		g.stun = 99.0
		g.hurt(99999.0, o)
		ok(g.hp_max > h0 * 1.6 and (took < 13.0) == (e.id == "blinde") and m.xp.fanal == x0 + 30.0 and m.pw.loot.filter(func(l): return l.has("arm") and A.tier(l.arm) > 0).size() == n0 + 1, "élite %s : plus solide, triple expérience, butin assuré" % e.name)
		if e.id == "volatil":
			ok(m.pw.charges.size() == 1, "  et sa charge s'arme")
			o.position += Vector3(0, 0, 14); wait(m, 2.0)
			ok(m.pw.charges.is_empty(), "  puis éclate")
	# --- pouvoirs d'armes
	clear(m)
	var fight := func(key: String, n: int, hp: float) -> Array:
		o.bag = [{"id": "sig", "ammo": -1}, {"id": key, "ammo": 999}]
		o.hold(1)
		var a := []
		for i in n:
			var g = m.foe("heavy", o.position + Vector3(4, 0, 0) + Vector3(i * 3.0, 0, 0))
			g.stun = 99.0; g.hp_max = hp; g.hp = hp; g.burn = 0.0
			a.append(g)
		return a
	var a: Array = fight.call("veilleuse|2|leech:50,crit:0", 1, 9999.0)
	o.hp = 10.0
	for i in 30: m.shoot(o, a[0])
	ok(o.hp > 40.0, "sangsues : vitalité rendue (%d)" % o.hp)
	clear(m)
	a = fight.call("veilleuse|2|fire:100,stun:100", 1, 9999.0); a[0].stun = 0.0
	for i in 10: m.shoot(o, a[0])
	ok(a[0].burn > 0.0 and a[0].stun > 0.0, "braises et tocsin : embrasé et sonné")
	clear(m)
	a = fight.call("veilleuse|3|nova:60", 3, 40.0); o.energy = 10.0
	a[0].hurt(999.0, o)
	ok(not a[1].alive and a[2].alive, "éclat : le voisin tombe, sans réaction en chaîne")
	clear(m)
	o.sat = 0.0; o.tempo = 1
	a = fight.call("veilleuse|1|crit:100", 1, 99999.0); a[0].state = 2
	for i in 60: m.shoot(o, a[0])
	var hi: float = a[0].hp_max - a[0].hp
	clear(m)
	a = fight.call("veilleuse", 1, 99999.0); a[0].state = 2
	o.st.x_crit = 0.0
	for i in 60: m.shoot(o, a[0])
	ok(hi > (a[0].hp_max - a[0].hp) * 1.4, "critiques plus forts")
	clear(m)
	# --- ramassage
	o.bag = [{"id": "sig", "ammo": -1}, {"id": "crecelle|1|dmg:9", "ammo": 5}]
	ok(o.take("crecelle", 50) and o.bag.size() == 2 and o.bag[1].ammo == 55, "l'arme courante recharge la modifiée")
	ok(o.take("crecelle|2|dmg:9,ammo:20", 50) and o.bag.size() == 3, "une autre pièce prend sa case")
	m.hud.bag(); await process_frame; m.hud.bag()
	m.finish(true, "")
	ok(C.loadout.fanal[1] == "crecelle|2|dmg:9,ammo:20", "pièces rapportées avec leurs propriétés")
	print("     xp : ", m.xp, m.ops.map(func(x): return [x.kind, x.alive, int(x.hp)]))
	ok(m.xp.size() == 4 and C.crew.fanal.xp + C.crew.fanal.lv > 1, "expérience versée (niveau %d, %d)" % [C.crew.fanal.lv, C.crew.fanal.xp])
	m.free()
	# --- niveaux
	G.reset()
	for k in C.crew: if C.crew[k].at.reduce(func(x, y): return x + y) != 20: ok(false, "somme des attributs de départ")
	var n: int = C.gain("fanal", 99999)
	var q: Dictionary = C.crew.fanal
	ok(n == 9 and q.lv == 10 and q.pts == 9 and q.picks.size() == 3 and q.picks[0].size() == 3, "niveau 10 : neuf points, trois talents à choisir")
	var hp0: float = C.bonus("fanal", "hp")
	C.raise_attr("fanal", 1)
	ok(is_equal_approx(C.bonus("fanal", "hp"), hp0 + 0.05) and q.pts == 8, "un point de Vigueur vaut 5 % de vitalité")
	q.picks[0] = ["lourd", "vif", "cuir"]; q.picks[1] = ["lourd", "pile", "rage"]
	var d0: float = C.bonus("fanal", "dmg")
	C.learn("fanal", "lourd")
	ok(is_equal_approx(C.bonus("fanal", "dmg"), d0 * 1.12) and q.picks.size() == 2 and not q.picks[0].has("lourd"), "talent acquis une seule fois")
	# --- recrues, colporteur, atelier
	ok(C.rolls.size() == 4 and C.offer.size() == 3 and C.offer.all(func(k): return A.tier(k) >= 1), "fiches des recrues et étal du colporteur")
	C.stock = {"crecelle|2|dmg:9,ammo:20": 1}; C.frags = 9
	var nk: String = C.recast("crecelle|2|dmg:9,ammo:20")
	ok(C.frags == 5 and C.stock == {nk: 1} and A.tier(nk) == 2, "refonte : même rareté, %s" % nk)
	C.loadout.fanal[0] = nk
	# --- sauvegarde
	G.save_game()
	var before := JSON.stringify(C.to_dict())
	G.reset(); G.load_game()
	ok(JSON.stringify(C.to_dict()) == before, "sauvegarde relue à l'identique")
	var menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	for t in ["equipe", "armurerie"]:
		menu.tab = t; menu.hub(); await process_frame
	menu.shelf = "ratelier"; menu.slot = ["fanal", 0]; menu.hub(); await process_frame
	menu._equip(""); ok(C.loadout.fanal[0] == "" and C.stock[nk] == 2, "remise au râtelier")
	menu.slot = ["fanal", 2]; menu._equip(nk); ok(C.loadout.fanal[2] == nk and C.stock[nk] == 1, "équipée depuis le râtelier")
	menu.free()
	# vieille sauvegarde : une sortie vaut un niveau
	var f = FileAccess.open(G.SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"ver": 3, "done": [0, 1, 2], "unlocked": 3, "camp": {"crew": {"fanal": {"id": -1, "runs": 3}, "mascaret": {}, "vingtdeux": {"id": 2, "runs": 0}, "cormoran": {"id": -1, "runs": 1}}, "pool": [0, 1], "met": 4, "stock": {"crecelle": 2}, "loadout": {"fanal": ["foudre", "", ""]}}})); f.close()
	G.reset(); G.load_game()
	ok(C.crew.fanal.lv == 4 and C.crew.fanal.pts == 3 and C.vacant("mascaret") and C.rolls.size() == 2 and C.stock == {"crecelle": 2} and C.loadout.fanal[0] == "foudre", "ancienne campagne convertie")
	print("ÉCHECS: %d" % bad)
	quit(bad)
