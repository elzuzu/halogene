extends SceneTree
## Ambiance des missions : -s tools/ciel.gd -- --out=DOSSIER --missions=1,2,3
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var a: Dictionary = G.args.duplicate()
	for n in str(a.missions).split(","):
		G.args = {"bot": n, "speed": "1", "nosave": "1", "sans": "1"}
		G.reset()
		seed(5)
		var m = load("res://mission.tscn").instantiate()
		root.add_child(m)
		for i in 3: await process_frame
		m.bot = false
		m.hud.toasts.clear()
		m.city.relays[0].on = true
		m.focus = m.city.relays[0].pos if n != "1" else m.city.start
		m.dist = 46.0; m.dist_goal = 46.0
		if a.has("aube"): m.sunrise = 0.01
		await create_timer(float(a.get("t", "3.2"))).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/ciel_%02d.png" % [a.out, int(n)])
		m.queue_free()
		await process_frame
		await process_frame
	quit()
