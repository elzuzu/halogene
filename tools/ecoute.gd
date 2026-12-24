extends SceneTree
## Enregistre le mélange sonore réel sans rien jouer dans les enceintes : -s tools/ecoute.gd -- --out=FICHIER.wav --quoi=titre|N|nuit [--duree=45]
func _initialize() -> void:
	await process_frame
	var G = root.get_node("G")
	var a: Dictionary = G.args.duplicate()
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	G.args = {"bot": "1", "speed": "1", "ups": "2", "lv": "5"}
	G.reset()
	if a.quoi == "titre":
		G.args = {"nosave": "1"}
		root.add_child(load("res://menu.tscn").instantiate())
	else:
		if a.quoi == "nuit": G.night = 0
		else: G.current = int(a.quoi) - 1
		root.add_child(load("res://mission.tscn").instantiate())
	rec.set_recording_active(true)
	await create_timer(float(a.get("duree", "45")), true, false, true).timeout
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav(a.out)
	print("ÉCOUTE ", a.quoi)
	quit()
