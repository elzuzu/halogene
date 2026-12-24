extends SceneTree
## Première mission guidée et écran de fin : -s tools/lecon.gd -- --out=DOSSIER
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var out: String = G.args.out
	G.args = {"nosave": "1"}
	G.reset()
	seed(5)
	var m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	await create_timer(5.5, true, false, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/lecon_0.png")
	await create_timer(7.0, true, false, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/lecon_a.png")
	print("leçon ", m.lesson)
	m._move_group(m.city.street_near(m.city.start + Vector3(10, 0, 10), 8.0), m.ops)
	await create_timer(5.5, true, false, true).timeout
	print("après marche : ", m.lesson)
	m.dist_goal = 34.0
	await create_timer(3.0, true, false, true).timeout
	m.select(1)
	await create_timer(3.0, true, false, true).timeout
	m.set_pause(true)
	await create_timer(3.0, true, false, true).timeout
	m.set_pause(false)
	print("après pause : ", m.lesson)
	m.kills = 22; m.elapsed = 200.0
	m.finish(true, "")
	await create_timer(2.4, true, false, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/lecon_fin.png")
	quit()
