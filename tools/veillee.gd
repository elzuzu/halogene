extends SceneTree
## Captures de la Nuit blanche : godot --path . -s tools/veillee.gd -- --out=DOSSIER --night=1 --part=cartes|coffre|foule|reine|fin
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/veillee_%s.png" % [root.get_node("G").args.out, n])
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	seed(int(G.args.get("seed", "4")))
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	for k in 5: await process_frame
	var s = m.surge
	var w = m.swarm
	var part: String = G.args.get("part", "cartes")
	if s.deal:
		s.deal.set_process(false)
		s.deal.queue_free()
		s.closed()
	s.due = 0
	m.hud.radio.clear()
	match part:
		"cartes":
			for k in ["harpon", "harpon", "harpon", "harpon", "harpon", "bottes", "ronde", "poing"]: s.take(k)
			w.flight(m.ops[0].position, 60)
			for k in 60: await process_frame
			s.lv = 9
			s.due = 1
			for k in 70: await process_frame
			await shot("cartes")
			s.deal.pick(0)
			for k in 40: await process_frame
			print("carte prise, pause levée : ", not m.paused, " évolution : ", s.evolved)
		"coffre":
			for k in ["harpon", "ecume", "brasero", "lentille", "rouage", "trefle"]: s.take(k)
			s.chests = 1
			await process_frame
			await process_frame
			s.deal.prize = ["harpon", "ecume", "lentille"]
			while s.deal.t < 1.7: await process_frame
			await shot("coffre_a")
			while s.deal.t < 3.6: await process_frame
			await shot("coffre_b")
		"foule", "reine":
			for k in (["ronde", "ecume", "brasero", "phare", "harpon"] if part == "foule" else ["rivets", "bobine", "lucioles", "brasero", "ronde"]):
				for i in 5: s.take(k)
				s.evolved[k] = true
			m.elapsed = 200.0 if part == "foule" else 299.0
			s.beat = 6 if part == "foule" else 9
			w.scale_hp = 6.0
			for i in 5: w.ring(m.ops[0].position, 60 if part == "foule" else 30, 1 if i == 3 else 0)
			for o in m.ops: o.hp_max = 9e5; o.hp = 9e5
			m.dist_goal = 40.0
			for k in 7:
				for j in 34: await process_frame
				await shot("%s_%d" % [part, k])
			print("ips ", Engine.get_frames_per_second(), " essaim ", w.n)
		"mesure":
			# Temps d'image selon ce qui est présent : rien, essaim seul, essaim sans ombres, tout.
			for o in m.ops: o.hp_max = 9e5; o.hp = 9e5
			w.scale_hp = 1e5
			s.pace = -1e9
			s.beat = 999
			for mode in ["rien", "essaim", "sans ombres", "armes"]:
				if mode == "essaim": for i in 6: w.ring(m.ops[0].position, 60, 1 if i == 3 else 0)
				if mode == "sans ombres": for q in w.get_children(): q.cast_shadow = 0
				if mode == "armes":
					for k in ["ronde", "ecume", "bobine", "phare", "lucioles"]:
						for i in 5: s.take(k)
						s.evolved[k] = true
				for k in 40: await process_frame
				var t0 := Time.get_ticks_usec()
				var cpu := 0.0
				for k in 150:
					await process_frame
					cpu += Performance.get_monitor(Performance.TIME_PROCESS)
				print("%s : %.1f ms par image, scripts %.1f ms, essaim %d, objets %d, appels %d" % [mode, (Time.get_ticks_usec() - t0) / 150000.0, cpu * 1000.0 / 150.0, w.n, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		"fin":
			s.take("harpon"); s.evolved.harpon = true; s.picks = ["Trois harpons"]; w.killed = 2140; s.best = 312; m.elapsed = 431.0; s.lv = 24; s.opened = 6
			m.finish(false, "x")
			for k in 20: await process_frame
			await shot("fin")
	quit()
