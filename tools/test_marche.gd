extends SceneTree
## La marche ne se fige jamais, y compris quand un modèle a été déchargé puis rechargé (deuxième mission, piétons renouvelés).
var bad := 0
func ok(c: bool, n: String) -> void:
	print(("ok   " if c else "FAIL ") + n)
	if not c: bad += 1
func essai(titre: String) -> void:
	for f in DirAccess.get_files_at("res://assets/ppl"):
		if not f.ends_with(".glb.import"): continue
		var who := f.trim_suffix(".glb.import")
		var p = load("res://scripts/puppet.gd").make(who)
		root.add_child(p)
		var fige := []
		for c in p.LOOPS:
			if not p.ap.has_animation(c): continue
			p.ap.play(c)
			p.ap.advance(p.ap.current_animation_length * 3.4)
			var a: float = p.ap.current_animation_position if p.ap.is_playing() else -1.0
			p.ap.advance(0.1)
			if a < 0.0 or not p.ap.is_playing() or is_equal_approx(p.ap.current_animation_position, a): fige.append(c)
		ok(fige.is_empty(), "%s, %s : figés %s" % [titre, who, fige])
		p.free()
func _initialize() -> void:
	await process_frame
	essai("premier chargement")
	for i in 5: await process_frame
	load("res://scripts/puppet.gd")._src.clear()      # force un vrai rechargement
	for i in 3: await process_frame
	essai("rechargé")
	# En jeu : deuxième mission de suite, chaque passant en marche fait avancer son animation.
	var G = root.get_node("G")
	for tour in 2:
		G.args = {"bot": "1", "nosave": "1", "sans": "1"}
		G.reset()
		var m = load("res://mission.tscn").instantiate()
		root.add_child(m)
		for i in 3: await process_frame
		m.set_process(false)
		var vus := {}
		var gel := {}
		for i in 160:
			for u in m.units.duplicate():
				if not is_instance_valid(u) or u.team != "civ": continue
				u.tick(0.05)
				if not is_instance_valid(u) or not u.body.has_method("drive"): continue
				u.animate(0.05, true)
				if not u.alive or not u.moving: continue
				vus[u] = true
				if not u.body.ap.is_playing(): gel[u] = u.body.clip
		ok(vus.size() > 5 and gel.is_empty(), "mission n° %d : %d passants en marche, %d figés" % [tour + 1, vus.size(), gel.size()])
		m.free()
		await process_frame
		await process_frame
	print("ÉCHECS: %d" % bad)
	quit(1 if bad else 0)
