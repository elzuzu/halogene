extends SceneTree
## Identité des cartes : -s tools/quartiers.gd -- --out=DOSSIER --missions=1,2 [--dist=46] [--eteint=1]
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var a: Dictionary = G.args.duplicate()
	for n in str(a.missions).split(","):
		G.args = {"bot": n, "speed": "1", "nosave": "1", "sans": "1"}
		G.reset()
		seed(5)
		var t0 := Time.get_ticks_msec()
		var m = load("res://mission.tscn").instantiate()
		root.add_child(m)
		var t1 := Time.get_ticks_msec() - t0
		for i in 3: await process_frame
		m.bot = false
		m.hud.visible = false
		var c = m.city
		var best = null
		var bd := 1e9
		for q in c.marks:
			for r in c.relays:
				var d: float = c.mc(q.x, q.y).distance_to(r.pos)
				if d < bd:
					bd = d
					best = [c.mc(q.x, q.y), r]
		if not a.has("eteint"): best[1].on = true
		m.focus = (best[0] + best[1].pos) / 2
		if a.has("rue"):      # à hauteur de jeu, là où pendent guirlandes et tuyaux
			var l: Array = c.links.map(func(q): return q.node.position)
			if l.is_empty(): l = c.signs.map(func(q): return q.node.position)
			l.sort_custom(func(x, y): return x.distance_to(best[1].pos) < y.distance_to(best[1].pos))
			m.focus = l[0] * Vector3(1, 0, 1)
		m.dist = float(a.get("dist", "46")); m.dist_goal = m.dist
		await create_timer(3.4).timeout
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.resize(1280, int(1280.0 * im.get_height() / im.get_width()), Image.INTERPOLATE_LANCZOS)
		im.save_png("%s/q_%02d.png" % [a.out, int(n)])
		print("QUARTIER %s ouvrages=%d liens=%d chargement=%d ms dessins=%d" % [n, c.marks.size(), c.links.size(), t1, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		m.queue_free()
		await process_frame
		await process_frame
	quit()
