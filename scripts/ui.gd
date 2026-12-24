class_name Ui
## Petites fabriques d'éléments d'interface au style du jeu.

static func label(t: String, sz: int, col: Color, weight := 400) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", G.font(weight))
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	return l

static func sb(bg: Color, edge: Color, left := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.border_width_left = left
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

static func button(t: String, cb: Callable, sz := 22) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", G.font(600))
	b.add_theme_font_size_override("font_size", sz)
	b.add_theme_color_override("font_color", Color("e8ecdf"))
	b.add_theme_color_override("font_hover_color", Color("ffd08a"))
	b.add_theme_stylebox_override("normal", sb(Color(0.02, 0.08, 0.1, 0.85), Color("5fd6c8")))
	b.add_theme_stylebox_override("hover", sb(Color(0.16, 0.12, 0.05, 0.95), Color("f2a945"), 10))
	b.add_theme_stylebox_override("pressed", sb(Color(0.3, 0.2, 0.07, 0.95), Color("f2a945"), 10))
	b.add_theme_stylebox_override("disabled", sb(Color(0.02, 0.04, 0.05, 0.7), Color(0.2, 0.25, 0.27)))
	b.add_theme_stylebox_override("focus", sb(Color(1, 1, 1, 0.05), Color("f2a945")))
	b.pressed.connect(func(): Sfx.ui("click"))
	b.pressed.connect(cb)
	return b

## Pluie d'écran, devant une illustration.
static func rain(alpha := 0.6) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 150
	p.lifetime = 0.9
	p.preprocess = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1900, 40)
	p.position = Vector2(1500, -120)
	p.direction = Vector2(-0.16, 1)
	p.spread = 1.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 1500.0
	p.initial_velocity_max = 2100.0
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.75, 0.9, 1, 0), Color(0.75, 0.9, 1, 0.33 * alpha)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 2
	t.height = 64
	t.fill_to = Vector2(0, 1)
	p.texture = t
	return p

## Hauteur du sujet dans chaque illustration (0 : haut, 1 : bas) : un écran très large ne coupe plus les visages.
const FOCUS := {"lustre": 0.0, "ilse": 0.02, "p2": 0.15, "p3": 0.3, "p4": 0.08, "s3": 0.1, "s8": 0.12, "s11": 0.12, "f_braise": 0.05, "f_emprise": 0.6, "f_voix": 0.35, "keyart": 0.45, "veillee": 0.6, "m5": 0.2, "p1": 0.1, "s7": 0.45, "s10": 0.4}

## Remplit l'écran en gardant le sujet visible.
static func cover(t: TextureRect, vs: Vector2, img: String) -> void:
	if t.texture == null: return
	t.set_anchors_preset(Control.PRESET_TOP_LEFT)
	t.stretch_mode = TextureRect.STRETCH_SCALE
	var ts := t.texture.get_size()
	var k := maxf(vs.x / ts.x, vs.y / ts.y)
	t.size = ts * k
	t.position = (vs - t.size) * Vector2(0.5, FOCUS.get(img, 0.4))
