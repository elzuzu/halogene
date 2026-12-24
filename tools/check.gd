extends SceneTree
## Compile tous les scripts et signale les erreurs.
func _initialize() -> void:
	await process_frame
	var bad := 0
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and (load("res://scripts/" + f) == null or not load("res://scripts/" + f).can_instantiate()):
			print("FAIL ", f); bad += 1
	print("compilation : %d erreurs" % bad)
	quit(bad)
