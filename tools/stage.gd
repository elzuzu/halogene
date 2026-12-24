extends SceneTree
## Captures mises en scène : véhicules, vol, effondrement, inventaire. usage : -s tools/stage.gd -- --out=DOSSIER
var m
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/st_%s.png" % [root.get_node("G").args.out, n])
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var out: String = G.args.out
	G.args = {"bot": "10", "speed": "1", "zoom": "36", "out": out}
	G.reset()
	m = load("res://mission.tscn").instantiate()
	root.add_child(m)
	for i in 3: await process_frame
	m.bot = false; m.stealth = true
	var s: Vector3 = m.city.start
	m.add_ride("berline", s + Vector3(8, 0, 6)); m.add_ride("fourgon", s + Vector3(1, 0, 9))
	var r = m.foe("rhino", s + Vector3(9, 0, 13)); r.stun = 60.0
	m.focus = s + Vector3(5, 0, 6)
	await create_timer(1.5).timeout
	await shot("garage")
	for o in m.ops: o.take("verrier", 4); o.take("crecelle", 200)
	m.hud.bag(); for i in 5: await process_frame
	await shot("sac"); m.hud.bag()
	var f = m.rides.filter(func(q): return q.kind == "glisseur")[0]
	for o in m.ops: f.enter(o)
	f.drive(m.city.wall_point(m.city.towers[0], s) + Vector3(0, 0, -14))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2200: m.focus = f.position; await process_frame
	await shot("vol")
	var b = m.city.towers[0]
	var mid: Vector3 = b.box.get_center() * Vector3(1, 0, 1)
	m.focus = mid; m.dist_goal = 50.0
	await create_timer(0.7).timeout
	m.aim_mode = "fire"; m.aiming = m.ops[0]; await process_frame; await shot("vise"); m.aiming = null
	m.explode(mid + Vector3(0, 0, 4.5), 6.0, 100.0, false, null, 2000.0)
	await create_timer(0.9).timeout
	await shot("chute")
	await create_timer(3.5).timeout
	await shot("ruine")
	quit()
