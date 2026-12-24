extends SceneTree
## Chaque carte a son identité : ouvrage, matières, enseignes ; rien ne gêne le jeu et tout s'effondre proprement. --missions=1,2,3
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var Z = load("res://scripts/zones.gd")
	var B = load("res://scripts/bati.gd")
	var rep := {}
	var sig := {}
	for z in Z.MAPS.values():
		rep[z.repere] = true
		sig[str([z.fac, z.sol, z.repere])] = true
	ok(Z.MAPS.size() == 12 and rep.size() == 12 and sig.size() == 12, "douze cartes, douze ouvrages, douze palettes")
	ok(rep.keys().all(func(q): return q in B.NUS), "chaque ouvrage est dessiné")
	for k in B.MAT: ok(ResourceLoader.exists("res://assets/img/%s.png" % B.MAT[k][0]) and ResourceLoader.exists("res://assets/img/%s.png" % B.MAT[k][1]), "matière %s" % k)
	var want: String = str(G.args.get("missions", "1,2,3,4,5,6,7,8,9,10,11,12"))
	for n in want.split(","):
		G.args = {"bot": n, "nosave": "1", "sans": "1"}
		G.reset()
		var m = load("res://mission.tscn").instantiate()
		root.add_child(m)
		for i in 3: await process_frame
		m.set_process(false)
		var c = m.city
		ok(c.marks.size() >= 5, "carte %s : %d ouvrages « %s »" % [n, c.marks.size(), c.id.repere])
		ok(c.marks.keys().all(func(q): return c.rows[q.y][q.x] == "#"), "  posés sur des immeubles, jamais dans une rue")
		ok(c.buildings.filter(func(b): return b.has("at") and c.marks.has(b.at)).all(func(b): return b.parts.size() > 0), "  tous bâtis")
		var bas: int = c.links.filter(func(l): return l.node.position.y < 3.5).size()
		ok(bas == 0, "  %d liens, aucun à hauteur d'homme" % c.links.size())
		if not c.links.is_empty():
			var l = c.links[0]
			var h = c.buildings.filter(func(b): return b.get("at") == l.cells[0])[0]
			var avant: int = c.links.size()
			c.collapse(h, m)
			ok(c.links.size() < avant and not c.links.has(l), "  l'immeuble tombe, ses guirlandes aussi")
		var o = c.buildings.filter(func(b): return b.has("at") and c.marks.has(b.at))[0]
		c.collapse(o, m)
		await create_timer(0.3).timeout
		for i in 5: m._lighting(0.05); m._cutaway(0.05)
		ok(not c.buildings.has(o), "  l'ouvrage s'effondre")
		for r in c.relays: r.on = true
		for i in 5: m._lighting(0.05); m._cutaway(0.05)
		m.queue_free()
		await process_frame
		await process_frame
	print("ÉCHECS: %d" % bad)
	quit(1 if bad else 0)
