class_name Cine
extends Control
## Lecteur de scènes : illustration qui respire, pluie, portrait, texte qui s'écrit.
## Clic, Espace ou Entrée : la suite. Échap : passer la scène.

signal over
var lines := []
var i := -1
var shown := 0.0
var age := 0.0          # âge de l'illustration en cours
var a: TextureRect
var b: TextureRect
var mix := 1.0
var veil := 1.0         # fondu au noir
var out := false
var face: Texture2D
var who := ""
var col := Color("f2a945")
var text := ""
var drift := Vector2.ONE
var track := "story"
var speed := 46.0
var plate := ["", ""]

## Garde les répliques qu'on peut encore dire : un passeur mort ne parle plus.
static func able(src: Array) -> Array:
	var r := []
	var img := ""
	for l in src:
		if l[0] != "": img = l[0]
		if l[1] in C.ORIGIN and C.vacant(l[1]): continue
		if l.size() > 3 and (C.vacant(l[3]) or C.crew[l[3]].id >= 0): continue
		r.append([img, l[1], C.say(l[2])])
	return r

static func play(host: Node, src: Array, done: Callable, music := "story") -> Cine:
	var c := Cine.new()
	c.lines = able(src)
	c.track = music
	host.add_child(c)
	c.over.connect(done, CONNECT_ONE_SHOT)
	return c

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	a = _plate()
	b = _plate()
	add_child(Ui.rain(0.5))
	var top := Control.new()
	top.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	top.mouse_filter = MOUSE_FILTER_IGNORE
	top.draw.connect(_paint.bind(top))
	top.name = "Dessus"
	add_child(top)
	Sfx.music({track: 0.75, "rain": 0.18})
	_next()

func _plate() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(t)
	return t

func _next() -> void:
	i += 1
	if i >= lines.size():
		out = true
		return
	var l: Array = lines[i]
	var tex := G.img(l[0])
	if tex and tex != b.texture:
		a.texture = b.texture
		a.scale = b.scale
		a.pivot_offset = b.pivot_offset
		b.texture = tex
		plate = [plate[1], l[0]]
		mix = 0.0 if a.texture else 1.0
		age = 0.0
		drift = Vector2([0.3, 0.7, 0.5][i % 3], [0.4, 0.6, 0.35][i % 3])
	who = ""
	face = null
	if Saga.CAST.has(l[1]):
		who = Saga.CAST[l[1]][0]
		face = G.img(Saga.CAST[l[1]][1])
		col = Color("bfe3ff") if l[1] == "sauvange" else Color("5fd6c8")
	elif l[1] != "":
		who = C.who(l[1])
		face = C.face_of(C.crew[l[1]].id, l[1])
		for o in G.OPS: if o.id == l[1]: col = o.col
	text = l[2]
	shown = 0.0
	if who != "" and l[1] in ["marraine", "sauvange"]: Sfx.ui("radio", -16)

func _process(d: float) -> void:
	d = minf(d, 0.05)
	if G.args.has("saga"): d *= 12.0
	veil = move_toward(veil, 1.0 if out else 0.0, d * (1.6 if out else 1.1))
	mix = move_toward(mix, 1.0, d * 0.8)
	age += d
	Ui.cover(a, size, plate[0])
	Ui.cover(b, size, plate[1])
	b.position.y += (size.y - b.size.y) * 0.12 * (1.0 - exp(-age * 0.12)) * float(b.size.y > size.y + 40.0 and Ui.FOCUS.get(plate[1], 0.4) < 0.8)
	b.pivot_offset = Vector2(size.x * drift.x, -b.position.y + size.y * 0.35)
	b.scale = Vector2.ONE * (1.03 + 0.07 * (1.0 - exp(-age * 0.05)) * 2.0)
	b.modulate = Color(1, 1, 1, mix)
	a.visible = mix < 1.0
	var before := int(shown)
	if veil < 0.5 and not out: shown += d * speed
	if int(shown) / 3 != before / 3 and shown < text.length(): Sfx.ui("type", -26)
	if G.args.has("saga") and shown > text.length() + 20.0 and not out: _next()
	get_node("Dessus").queue_redraw()
	if out and veil >= 1.0:
		set_process(false)
		over.emit()
		queue_free()

func _paint(t: Control) -> void:
	var s := t.size
	var h := s.y * (0.075 if s.x / s.y < 2.0 else 0.045)
	# Bas assombri pour porter le texte.
	t.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.52), Vector2(s.x, s.y * 0.52), s, Vector2(0, s.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.0, 0.012, 0.02, 0.96), Color(0.0, 0.012, 0.02, 0.96)]))
	t.draw_rect(Rect2(0, 0, s.x, h), Color.BLACK)
	t.draw_rect(Rect2(0, s.y - h, s.x, h), Color.BLACK)
	var vis := text.left(int(shown))
	var w := minf(1100.0, s.x - 520.0)
	if text == "FIN":
		t.draw_string(G.font(700), Vector2(0, s.y * 0.5), "FIN", HORIZONTAL_ALIGNMENT_CENTER, s.x, 120, Color(1, 0.86, 0.6, clampf(shown / 40.0, 0, 1)))
	elif who == "":
		var x := (s.x - w) / 2
		_para(t, Vector2(x, s.y * 0.79), vis, w, 32, Color("f3ead6"), HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var sz := s.y * 0.235
		var p := Vector2((s.x - w - sz - 40) / 2, s.y - h - sz - 26)
		if face:
			t.draw_rect(Rect2(p - Vector2(3, 3), Vector2(sz, sz) + Vector2(6, 6)), Color(col, 0.9))
			t.draw_texture_rect(face, Rect2(p, Vector2(sz, sz)), false)
		var q := p + Vector2(sz + 40, 46)
		t.draw_string(G.font(700), q, who, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, col)
		_para(t, q + Vector2(0, 52), vis, w, 31, Color("f3f1e6"), HORIZONTAL_ALIGNMENT_LEFT)
	if shown > text.length() + 8 and not out:
		var y := s.y - h * 0.38
		t.draw_string(G.font(600), Vector2(0, y), "Espace ou clic : suite      Échap : passer", HORIZONTAL_ALIGNMENT_RIGHT, s.x - 50, 18, Color(1, 1, 1, 0.45 + 0.2 * sin(age * 3.0)))
	t.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, veil))

func _para(t: Control, p: Vector2, s: String, w: float, sz: int, c: Color, al: int) -> void:
	var f := G.font(400)
	t.draw_multiline_string(f, p + Vector2(1, 2), s, al, w, sz, -1, Color(0, 0, 0, 0.8))
	t.draw_multiline_string(f, p, s, al, w, sz, -1, c)

func _step() -> void:
	if out or veil > 0.6: return
	if shown < text.length(): shown = text.length()
	else:
		Sfx.ui("click", -14)
		_next()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_step()

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _step()
		elif e.keycode == KEY_ESCAPE: out = true
		else: return
		get_viewport().set_input_as_handled()
