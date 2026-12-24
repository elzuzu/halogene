extends SceneTree
## Circulation : sur chaque carte, les voitures restent sur la chaussée, avancent et ne se traversent pas. -s tools/test_roads.gd -- --only=1,2 [--foule=1 : avec les habitants, --fourgons=1 : engins ennemis en patrouille, --graine=N : autre tirage]
var bad := 0
func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "ÉCHEC ") + t)
	if not c: bad += 1

func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var only = G.args.get("only", "")
	var crowd: bool = G.args.has("foule")
	var van: bool = G.args.has("fourgons")      # les engins ennemis patrouillent aussi
	var graine: String = G.args.get("graine", "0")
	for i in 12:
		if only != "" and not String(only).split(",").has(str(i + 1)): continue
		seed(11 + i + 100 * int(graine))
		G.args = {"nosave": "1"}
		G.reset()
		G.current = i
		var m = load("res://mission.tscn").instantiate()
		root.add_child(m)
		await process_frame
		m.set_process(false)
		var cars = m.rides.filter(func(r): return r.ai)
		var out := 0
		var hit := 0
		var run := {}
		var idle := 0.0
		for r in cars: run[r] = 0.0
		if not crowd:
			for u in m.units: u.position += Vector3(0, 0, 900)      # rues vides : on juge les voitures seules
		for t in (1200 if crowd else 2400):
			if crowd:
				for u in m.units.duplicate(): if is_instance_valid(u) and (u.team == "civ" or van and u.wheels()): u.tick(0.05)
			for r in cars:
				var p: Vector3 = r.position
				r.tick(0.05)
				run[r] += p.distance_to(r.position)
				var f := Vector3(-sin(r.facing), 0, -cos(r.facing))
				var s := f.cross(Vector3.UP)
				if t > 20:
					for q in [f * 2.1 + s * 0.9, f * 2.1 - s * 0.9, s * 0.9 - f * 2.1, -s * 0.9 - f * 2.1]:
						var e: Vector3 = r.position + q
						if m.city._gap(m.city.near_road(e), e) > 0.05:
							out += 1
							if out < 4: print("      dehors : case ", m.city.macro(r.position), " ", m.city.ch(m.city.macro(r.position).x, m.city.macro(r.position).y), " de ", snappedf(m.city._gap(m.city.near_road(e), e), 0.01), " m")
			if t % 10 == 0:
				for x in cars.size():
					for y in x: if cars[x].position.distance_to(cars[y].position) < 1.7: hit += 1
		var low := 1e9
		for r in cars:
			low = minf(low, run[r])
			if run[r] < 60.0:
				var near := []
				for u in m.units: if u.alive and u.position.distance_to(r.position) < 6.0: near.append("%s/%s %s" % [u.kind, u.team, r._ahead(u.position).snappedf(0.1)])
				for q in m.rides: if q != r and q.position.distance_to(r.position) < 8.0: near.append("voiture %s ia=%s %s" % [q.kind, q.ai, r._ahead(q.position).snappedf(0.1)])
				print("      lente %d m : case %s, wait %.1f stuck %.1f nudge %.1f want %s path %d | %s" % [run[r], m.city.macro(r.position), r.wait, r.stuck, r.nudge, r.want, r.path.size(), near])
		ok(cars.size() >= 8, "mission %d : %d voitures" % [i + 1, cars.size()])
		ok(out == 0, "mission %d : roues hors chaussée %d fois" % [i + 1, out])
		ok(hit == 0, "mission %d : voitures l'une dans l'autre %d fois" % [i + 1, hit])
		ok(low > (60.0 if crowd else 200.0), "mission %d : la plus lente a fait %d m en %d min" % [i + 1, low, 1 if crowd else 2])
		var bump := 0
		for r in m.rides: if not r.ai and r.kind != "glisseur" and m.city.road_path(r.position, m.city.exit_pos if m.city.exit_pos != Vector3.INF else m.city.start).is_empty(): bump += 1
		ok(bump == 0, "mission %d : véhicules garés sans accès à la rue %d" % [i + 1, bump])
		m.queue_free()
		await process_frame
	print("ÉCHECS: ", bad)
	quit(1 if bad else 0)
