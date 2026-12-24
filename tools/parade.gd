extends SceneTree
## Revue des personnages en mission : -s tools/parade.gd -- --out=DOSSIER --part=revue|course|tir
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var a: Dictionary = G.args.duplicate()
	G.args = {"bot": a.get("mission", "4"), "speed": "1", "nosave": "1"}
	G.reset()
	seed(7)
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for i in 3: await process_frame
	m.bot = false; m.stealth = true
	m.hud.visible = false
	var c: Vector3 = m.city.start + Vector3(6, 0, 6)
	c = m.city.street_near(c, 6.0)
	m.city.zone_lit[0] = 1.0
	m.yaw = 0.6; m.yaw_goal = 0.6
	var right := Vector3(cos(0.6), 0, -sin(0.6))
	var shoot := func(n: String) -> void:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [a.out, n])
	if a.part in ["ennemis", "butin", "sac"]:
		m.paused = true
		m.focus = c; m.dist = 13.0; m.dist_goal = 13.0
		for u in m.units: if u.team != "op" and u.position.distance_to(c) < 16.0: u.position.y = -50.0
		if a.part == "ennemis":
			G.current = 11
			var want := [["guard", "veilleuse", ""], ["guard", "aiguille", "traqueur"], ["guard", "crecelle", ""], ["guard", "chalumeau", "volatil"], ["guard", "foudre", ""], ["guard", "meridien", "blinde"], ["heavy", "chalumeau", "enrage"], ["heavy", "foudre", "tenace"]]
			for i in want.size():
				var g = null
				for n in 900:
					g = m.foe(want[i][0], c)
					if g.st.gun == want[i][1] and g.elite.is_empty(): break
					m.units.erase(g); g.free()
				if want[i][2] != "": m.promote(g, want[i][2])
				g.position = c + right * (i - 3.5) * 1.75
				g.facing = 0.6 + PI + (i - 3.5) * 0.1
				g.rotation.y = g.facing
				g.state = 2; g.stun = 0.0; g.target = m.ops[0]; g.visible = true; g.shown = true
			for o in m.ops: o.position = c + Vector3(sin(0.6), 0, cos(0.6)) * 30.0
			m.hud.visible = true
		else:
			var A = load("res://scripts/arms.gd")
			var ids := ["veilleuse", "crecelle", "foudre", "meridien"]
			for i in 4:
				m.pw.drop_arm(c + right * (i - 1.5) * 3.0, A.forge(ids[i], i))
			for i in 4: m.ops[i].position = c + right * (i - 1.5) * 2.0 + Vector3(sin(0.6), 0, cos(0.6)) * -4.0
			m.hud.visible = true
			if a.part == "sac":
				for i in 4:
					for r in 3: m.ops[i].take(A.forge(A.W.keys()[(i * 2 + r) % 8], (r + i) % 4), 30)
				m.paused = false; m.hud.bag()
		await create_timer(1.6, true, false, true).timeout
		await shoot.call(a.part)
		quit()
		return
	if a.part == "revue":
		m.paused = true
		m.focus = c; m.dist = 13.0; m.dist_goal = 13.0
		var kinds := ["fanal", "mascaret", "vingtdeux", "cormoran", "ilse", "guard", "heavy", "civ", "civ", "civ", "civ"]
		var used := []
		for i in kinds.size():
			var pick = null
			for u in m.units:
				if u.kind == kinds[i] and not used.has(u): pick = u; break
			if pick == null: continue
			used.append(pick)
			pick.position = c + right * (i - 4) * 1.45
			pick.facing = 0.6 + PI + (i - 4) * 0.12
			pick.rotation.y = pick.facing
			pick.visible = true
			pick.body.arm(pick._gun())
			if a.has("tire"): pick.body.shot()
			for j in 4: pick.body.drive(pick, 0.2 if not a.has("tire") else 0.09, true)
		for u in m.units: if not used.has(u): u.visible = false
		await create_timer(0.8).timeout
		await shoot.call("revue")
		m.dist = 6.5; m.dist_goal = 6.5
		right *= 1.0
		for q in [[-4.6, "g1"], [-1.8, "g2"], [1.6, "g3"], [4.4, "g4"]]:
			m.focus = c + right * q[0] - Vector3(sin(0.6), 0, cos(0.6)) * 0.9
			await create_timer(0.4).timeout
			await shoot.call(q[1])
	elif a.part == "boss":
		var b = m.boss
		m.yaw = 0.4; m.yaw_goal = 0.4; m.dist = 24.0; m.dist_goal = 24.0
		b.think = 99.0
		b.go(m.city.street_near(b.position + Vector3(10, 0, 6), 8.0))
		for i in 6:
			m.focus = b.position
			await create_timer(0.35).timeout
			await shoot.call("boss_%d" % i)
			if i == 3: b.hp = 1.0; m.boss.alive = false; b.stop()
	elif a.part == "armes":
		# Les douze armes, quatre par quatre : en joue, puis au moment du tir.
		m.stealth = false; m.paused = true
		for u in m.units: if not m.ops.has(u): u.position += Vector3(0, 0, 900)
		var fw := Vector3(-sin(0.6), 0, -cos(0.6))
		var foe = m.foe("heavy", c + Vector3(0, 0, 40)); foe.hp = 99999.0
		var sets := [["fanal", "mascaret", "vingtdeux", "cormoran"], ["aiguille", "veilleuse", "crecelle", "chalumeau"], ["foudre", "verrier", "meridien", "petard"]]
		for s in 3:
			for i in 4:
				var o = m.ops[i]
				o.bag = [{"id": "sig", "ammo": -1}]
				if s > 0: o.bag.append({"id": sets[s][i], "ammo": 99})
				o.hold(1 if s > 0 else 0)
				o.body.arm(o._gun())
				o.position = c + right * (i * 1.9 - 2.85)
				o.facing = 0.6 + PI * 0.5 + 0.35
				o.rotation.y = o.facing
				for j in 8:
					o.body.shot()
					o.body.drive(o, 0.09, true)
			foe.position = c + Vector3(0, 0, 60)
			m.focus = c - fw * 0.3; m.dist = 9.5; m.dist_goal = 9.5
			await create_timer(0.7).timeout
			await shoot.call("armes_%d" % s)
			for i in 4: m.ops[i].body.heat = 0.0; m.ops[i].body.gun.set_instance_shader_parameter("heat", 0.0)
			for i in 2:
				m.focus = c + right * (i * 3.6 - 2.5) + fw * 1.5; m.dist = 4.6; m.dist_goal = 4.6
				await create_timer(0.3).timeout
				await shoot.call("pres_%d%d" % [s, i])
			for i in 4:
				var o = m.ops[i]
				o.position = c + fw * (i * 3.0 - 4.5) - right * 0.0 + right * 4.0
				foe.position = o.position - right * 8.0
				o.facing = 0.6 + PI * 0.5; o.rotation.y = o.facing
				for j in 3: o.body.shot(); o.body.drive(o, 0.09, true)
			m.focus = c; m.dist = 21.0; m.dist_goal = 21.0
			await create_timer(0.5).timeout
			for i in 4:
				var o = m.ops[i]
				foe.position = o.position - right * 8.0
				if sets[s][i] == "petard": continue
				for j in (3 if sets[s][i] in ["crecelle", "chalumeau"] else 1): m.shoot(o, foe)
			m.focus = c; m.dist = 21.0; m.dist_goal = 21.0
			for j in 3: await process_frame
			await shoot.call("tirs_%d" % s)
			await create_timer(1.2).timeout
	elif a.part == "decor":
		m.stealth = false; m.paused = true
		var b = get_nodes_in_group("boat")
		var pts := [["relais", m.city.relays[0].pos], ["console", m.city.terminals[0].pos if not m.city.terminals.is_empty() else c]]
		if not b.is_empty(): pts.append(["barque", b[0].global_position])
		if not m.pw.boats.is_empty(): pts.append(["bac", m.pw.boats[0].spr.global_position])
		for q in pts:
			m.focus = q[1]; m.dist = 14.0; m.dist_goal = 14.0
			await create_timer(1.2).timeout
			await shoot.call("decor_" + q[0])
		m.pw.drop_arm(c, "foudre"); m.pw.drop_arm(c + right * 2.0, "crecelle"); m.pw.drop_arm(c - right * 2.0, "verrier")
		m.ops[3].position = c + right * 3.0
		m.ops[3].bag.append({"id": "chalumeau", "ammo": 99}); m.ops[3].hold(m.ops[3].bag.size() - 1); m.ops[3].body.arm("chalumeau")
		var foe = m.foe("heavy", c - right * 4.0); foe.hp = 99999.0
		m.focus = c; m.dist = 14.0; m.dist_goal = 14.0
		await create_timer(0.8).timeout
		for j in 3:
			m.shoot(m.ops[3], foe)
			await create_timer(0.1).timeout
		await shoot.call("decor_sol")
	elif a.part == "vfx":
		# Effets au ralenti : le temps est figé à chaque prise.
		m.stealth = false; m.paused = true
		for u in m.units: if not m.ops.has(u): u.position += Vector3(0, 0, 900)
		var foe = m.foe("guard", c); foe.hp = 99999.0
		var snap := func(n: String, waits: Array):
			for k in waits.size():
				Engine.time_scale = 1.0
				var stop: float = m.fx.get_meta("t0") + waits[k]
				while m.fx.get_meta("now") < stop: await process_frame
				Engine.time_scale = 0.0
				await shoot.call("vfx_%s_%d" % [n, k])
			Engine.time_scale = 1.0
			await create_timer(1.0).timeout
		m.fx.set_meta("now", 0.0)
		process_frame.connect(func(): m.fx.set_meta("now", m.fx.get_meta("now") + minf(m.get_process_delta_time(), 0.1)))
		var sets := [["fanal", "mascaret", "vingtdeux", "cormoran"], ["aiguille", "veilleuse", "crecelle", "chalumeau"], ["foudre", "verrier", "meridien"]]
		m.focus = c; m.dist = 15.0; m.dist_goal = 15.0
		for s in 3:
			for i in 4:
				var o = m.ops[i]
				o.bag = [{"id": "sig", "ammo": -1}]
				if s > 0 and i < sets[s].size(): o.bag.append({"id": sets[s][i], "ammo": 99})
				o.hold(o.bag.size() - 1); o.body.arm(o._gun())
				o.position = c + Vector3(-sin(0.6), 0, -cos(0.6)) * (i * 2.2 - 3.3) + right * 3.5
				o.facing = 0.6 + PI * 0.5; o.rotation.y = o.facing
				for j in 8: o.body.shot(); o.body.drive(o, 0.09, true)
			await create_timer(0.8).timeout
			m.fx.set_meta("t0", m.fx.get_meta("now"))
			for i in sets[s].size():
				foe.position = m.ops[i].position - right * 7.5
				m.shoot(m.ops[i], foe)
				if sets[s][i] == "chalumeau":
					for j in 9: create_timer(0.1 * j).timeout.connect(func(): m.fx.flame(m.ops[i].muzzle.global_position, m.ops[i].position - right * 6.0 + Vector3(0, 1.2, 0)))
			foe.position = c + Vector3(0, 0, 60)
			await snap.call("tir%d" % s, [0.017, 0.05, 0.16, 0.6])
		for o in m.ops: o.position = c + right * 6.0 + Vector3(0, 0, m.ops.find(o))
		m.fx.set_meta("t0", m.fx.get_meta("now"))
		m.fx.explosion(c, 5.0)
		await snap.call("boum", [0.02, 0.1, 0.25, 0.5, 1.0, 1.8])
	elif a.part == "rues":
		# Carrefour, rue et mobilier, puis la circulation image par image.
		var q = m.city.roads.keys().filter(func(k): return m.city.roads[k].size() == 4)
		q.sort_custom(func(x, y): return m.city.mc(x.x, x.y).distance_to(m.city.start) < m.city.mc(y.x, y.y).distance_to(m.city.start))
		for i in m.city.zone_lit.size(): m.city.relays[i].on = true
		m.dist = 40.0; m.dist_goal = 40.0
		m.focus = m.city.mc(q[0].x, q[0].y)
		await create_timer(1.0).timeout
		await shoot.call("rues_carrefour")
		m.dist = 18.0; m.dist_goal = 18.0
		await create_timer(0.8).timeout
		await shoot.call("rues_pres")
		var b = m.city.barrels[0].pos
		m.focus = b; await create_timer(0.8).timeout
		await shoot.call("rues_baril")
		m.dist = 26.0; m.dist_goal = 26.0
		m.focus = m.city.relays[0].pos; await create_timer(2.5).timeout
		await shoot.call("rues_lumiere")
		var car = m.rides.filter(func(r): return r.ai)[0]
		m.dist = 34.0; m.dist_goal = 34.0
		for i in 4:
			m.focus = car.position
			await create_timer(1.2).timeout
			await shoot.call("rues_auto_%d" % i)
	elif a.part in ["machines", "epaves"]:
		for u in m.units: u.visible = false
		var fw := Vector3(-sin(0.6), 0, -cos(0.6))
		var i := 0
		var all := []
		m.yaw = 0.0; m.yaw_goal = 0.0; right = Vector3.RIGHT; fw = Vector3.FORWARD
		c = m.city.start + Vector3(4, 0, 4)
		for k in ["berline", "fourgon", "rhino", "glisseur", "drone", "boss"]:
			var b = load("res://scripts/machine.gd").make(k)
			b.set_instance_shader_parameter("base", 0.2)
			m.add_child(b)
			b.position = c + right * ((i % 3) * 5.2 - 5.2) + fw * ((i / 3) * 7.0 - 1.0) + Vector3(0, 3.0 if k == "drone" else 0.0, 0)
			b.rotation.y = PI + 0.7 - i * 0.12
			all.append(b); i += 1
		m.focus = c + fw * 1.5; m.dist = 24.0; m.dist_goal = 24.0
		for j in 50:
			await process_frame
			for b in all:
				if b.kind == "boss": b.position += Vector3(-sin(b.rotation.y), 0, -cos(b.rotation.y)) * 0.035
				b.drive(0.02, true, a.part == "machines" or j < 5, false, 2.0 if b.kind == "glisseur" else 0.0, true)
		await shoot.call(a.part)
		m.dist = 15.0; m.dist_goal = 15.0
		m.focus = all[5].position; await create_timer(0.5).timeout; await shoot.call(a.part + "_boss")
	else:
		for o in m.ops: o.go(o.position + Vector3(14, 0, 10))
		if a.part == "tir":
			m.stealth = false
			var g = m.foe("guard", c); g.hp = 900.0
			g = m.foe("heavy", c + right * 3.0); g.hp = 900.0
		m.dist = 16.0; m.dist_goal = 16.0
		await create_timer(0.9).timeout
		for i in 6:
			m.focus = m.ops[0].position
			await shoot.call("%s_%d" % [a.part, i])
			await create_timer(0.05).timeout
	quit()
