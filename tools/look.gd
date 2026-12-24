extends SceneTree
## Vues fixes pour juger le rendu : -s tools/look.gd -- --out=DOSSIER --tag=avant [--mission=4]
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var a: Dictionary = G.args.duplicate()
	if a.has("q"): G.quality = int(a.q)
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	G.args = {"bot": a.get("mission", "4"), "speed": "1", "nosave": "1"}
	G.reset()
	seed(7)
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for i in 3: await process_frame
	m.bot = false; m.stealth = true
	m.hud.visible = false
	if a.has("size"):
		var z: PackedStringArray = a.size.split("x")
		root.size = Vector2i(int(z[0]), int(z[1]))
	for k in String(a.get("off", "")).split(",", false): m.env.set(k, false)
	var c = m.city
	for i in 2: c.relays[i].on = true; c.zone_lit[i] = 1.0
	var r: Vector3 = c.relays[0].pos
	var views := [["depart", c.start + Vector3(8, 0, 8), 40.0, 0.6], ["relais", r, 34.0, 0.6], ["large", r + Vector3(6, 0, 6), 70.0, 2.2], ["pres", r, 18.0, -0.9]]
	for v in views:
		m.focus = v[1]; m.dist = v[2]; m.dist_goal = v[2]; m.yaw = v[3]; m.yaw_goal = v[3]
		await create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [a.out, a.tag, v[0]])
		var t := 0.0
		for i in 40:
			await process_frame
			t += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 40.0
		print("%s gpu=%.2f ms ips=%d %s" % [v[0], t, Engine.get_frames_per_second(), root.size])
	# Effondrement : la façade doit tomber avec le mur.
	var b: Dictionary = {}
	for q in c.buildings:
		if q.hp != INF and (b.is_empty() or c.box_dist(q, r) < c.box_dist(b, r)): b = q
	m.focus = b.box.get_center() * Vector3(1, 0, 1); m.dist = 46.0; m.dist_goal = 46.0
	await create_timer(0.8).timeout
	c.collapse(b, m)
	await create_timer(0.85).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_chute.png" % [a.out, a.tag])
	quit()
