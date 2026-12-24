extends Node
## Effets sonores (réserve de lecteurs) et musique adaptative à deux couches.

var pool: Array[AudioStreamPlayer3D] = []
var ui_p: AudioStreamPlayer
var tracks := {}
var goal := {}
var cache := {}
var last := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Musique", "Effets"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 22.0
		p.max_distance = 120.0
		p.attenuation_filter_cutoff_hz = 20500.0
		p.bus = "Effets"
		add_child(p)
		pool.append(p)
	ui_p = AudioStreamPlayer.new()
	ui_p.max_polyphony = 6
	ui_p.bus = "Effets"
	add_child(ui_p)
	for n in ["menu", "calm", "combat", "rain", "boss", "night", "story", "dawn"]:
		var path := "res://assets/audio/%s.ogg" % n
		var t := AudioStreamPlayer.new()
		if ResourceLoader.exists(path):
			var s: AudioStreamOggVorbis = load(path)
			s.loop = true
			t.stream = s
		t.volume_db = -60.0
		t.bus = "Musique" if n != "rain" else "Effets"
		add_child(t)
		tracks[n] = t
		goal[n] = 0.0

func _stream(n: String) -> AudioStream:
	if not cache.has(n):
		var p := "res://assets/audio/%s.wav" % n
		cache[n] = load(p) if ResourceLoader.exists(p) else null
	return cache[n]

func at(n: String, pos: Vector3, db := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last.get(n, -1000)) < 35:
		return
	last[n] = now
	var s := _stream(n)
	if s == null:
		return
	for p in pool:
		if not p.playing:
			p.stream = s
			p.global_position = pos
			p.volume_db = db
			p.pitch_scale = randf_range(0.93, 1.07)
			p.play()
			return

func ui(n: String, db := -6.0) -> void:
	var s := _stream(n)
	if s:
		ui_p.stream = s
		ui_p.volume_db = db
		ui_p.play()

## Braise ramassée : la note monte tant qu'on enchaîne.
var _ding: AudioStreamPlayer
func tick(k: float) -> void:
	var now := Time.get_ticks_msec()
	if now - int(last.get("ember", -1000)) < 45: return
	last.ember = now
	if _ding == null:
		_ding = AudioStreamPlayer.new()
		_ding.max_polyphony = 5
		_ding.bus = "Effets"
		_ding.volume_db = -17.0
		_ding.stream = _stream("ember")
		add_child(_ding)
	_ding.pitch_scale = 0.85 + k * 0.95
	_ding.play()

func music(levels: Dictionary) -> void:
	for n in tracks:
		goal[n] = float(levels.get(n, 0.0))

func _process(_d: float) -> void:
	var d := 1.0 / maxf(Engine.get_frames_per_second(), 20.0)
	for n in tracks:
		var t: AudioStreamPlayer = tracks[n]
		var v := move_toward(db_to_linear(t.volume_db), goal[n], d * 0.5)
		t.volume_db = linear_to_db(maxf(v, 0.001))
		if goal[n] > 0.0 and not t.playing and t.stream:
			# Les deux couches de mission démarrent ensemble pour rester synchronisées.
			if n == "calm" or n == "combat":
				tracks.calm.play()
				tracks.combat.play()
			else:
				t.play()
