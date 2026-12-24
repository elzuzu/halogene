class_name Deal
extends Control
## Le temps s'arrête : trois cartes à choisir, ou un coffre à ouvrir. Animé en temps réel.

const PALE := Color("e8ecdf")
var s: Surge
var opts := []
var prize := []
var t := 0.0
var last := 0
var over := -1
var done := -1.0
var chosen := -1
var stopped := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	last = Time.get_ticks_usec()
	Sfx.ui("level" if prize.is_empty() else "chest", -4)

func _slot(i: int) -> Rect2:
	var c := opts.size()
	var w := minf(330.0, (size.x - 120.0) / maxi(c, 1) - 26.0)
	var h := 430.0
	return Rect2(size.x / 2 - (c * (w + 26) - 26) / 2 + i * (w + 26), size.y / 2 - h / 2 + 10, w, h)

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	var d := minf(0.05, (now - last) / 1e6)
	last = now
	t += d
	if prize.is_empty():
		var mp := get_local_mouse_position()
		var o := -1
		for i in opts.size(): if _slot(i).has_point(mp): o = i
		if o != over and o >= 0: Sfx.ui("click", -20)
		over = o
		if done >= 0.0:
			done += d
			if done > 0.28: _close()
	else:
		var n := clampi(int((t - 1.5) / 0.42), 0, prize.size())
		if n > stopped:
			stopped = n
			Sfx.ui("streak" if not prize[n - 1].begins_with("+") else "level", -6)
	queue_redraw()

func _close() -> void:
	set_process(false)
	for k in ([opts[chosen]] if chosen >= 0 else prize): s.take(k)
	queue_free()
	s.closed()

func pick(i: int) -> void:
	if done >= 0.0 or i < 0 or i >= opts.size() or t < 0.35: return
	chosen = i
	done = 0.0
	Sfx.ui("confirm", -4)

func reroll() -> void:
	if done >= 0.0 or s.rerolls <= 0 or not prize.is_empty(): return
	s.rerolls -= 1
	opts = s.options()
	t = 0.1
	Sfx.ui("click")

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: return
	get_viewport().set_input_as_handled()
	var hit: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	var key: bool = e is InputEventKey and e.pressed and not e.echo
	if not hit and not key: return
	if not prize.is_empty():
		if stopped >= prize.size() and t > 2.0: _close()
		else: t = maxf(t, 1.5 + prize.size() * 0.42)
		return
	if hit:
		if _dice().has_point(get_local_mouse_position()): reroll()
		else: pick(over)
		return
	var n: int = [KEY_1, KEY_2, KEY_3].find(e.physical_keycode)
	if n >= 0: pick(n)
	elif e.keycode == KEY_R: reroll()

func _dice() -> Rect2:
	return Rect2(size.x / 2 - 130, size.y / 2 + 262, 260, 46)

func _say(p: Vector2, q: String, sz: int, c: Color, w: float, bold := false) -> void:
	draw_string(G.font(700 if bold else 400), p + Vector2(1, 2), q, HORIZONTAL_ALIGNMENT_CENTER, w, sz, Color(0, 0, 0, 0.8 * c.a))
	draw_string(G.font(700 if bold else 400), p, q, HORIZONTAL_ALIGNMENT_CENTER, w, sz, c)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.004, 0.012, 0.022, 0.80 * minf(1.0, t * 6.0)))
	if t < 0.25: draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.75, 0.4, 0.35 * (1.0 - t * 4.0)))
	if prize.is_empty(): _cards()
	else: _chest()

func _cards() -> void:
	_say(Vector2(0, size.y / 2 - 262), ("NIVEAU %d" % s.lv) if s.lv > 1 or not s.got.is_empty() else "PREMIÈRE ARME", 44, Color("ffb648"), size.x, true)
	_say(Vector2(0, size.y / 2 - 230), "Choisissez une carte, à la souris ou avec 1, 2, 3", 18, Color(PALE, 0.8), size.x)
	for i in opts.size():
		var a := clampf((t - 0.06 - i * 0.07) * 5.0, 0.0, 1.0)
		if a <= 0.0: continue
		var e := 1.0 - pow(1.0 - a, 3.0)
		var r := _slot(i)
		r.position.y += (1.0 - e) * 90.0 - (12.0 if over == i and done < 0.0 else 0.0)
		if done >= 0.0:
			if i == chosen: r = r.grow(done * 60.0)
			else: a *= maxf(0.0, 1.0 - done * 6.0)
		var q := s.info(opts[i])
		var x: bool = q.has("evo")
		var c: Color = q.col
		if x or over == i:
			for g in 5: draw_rect(r.grow(4 + g * 5), Color(c, (0.10 if x else 0.06) * a * (0.7 + 0.3 * sin(t * 5.0))), false, 5)
		draw_rect(r, Color(0.012, 0.022, 0.032, 0.98 * a))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 34)), Color(c, 0.24 * a))
		draw_rect(r, Color(c, (1.0 if over == i or x else 0.55) * a), false, 3.0 if over == i or x else 1.5)
		_say(r.position + Vector2(0, 24), q.tag, 15, Color(c, a), r.size.x, true)
		draw_string(G.font(700), r.position + Vector2(12, 24), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(PALE, 0.7 * a))
		var ir := Rect2(r.position + Vector2(r.size.x / 2 - 82, 44), Vector2(164, 164))
		draw_rect(ir, Color(0, 0, 0, a))
		Surge.icon(self, q.ic, ir, Color(1, 1, 1, a))
		_say(r.position + Vector2(0, 240), q.name, 25, Color(PALE, a), r.size.x, true)
		if q.lv > 0:
			for j in Surge.TOP:
				var b := Rect2(r.position + Vector2(r.size.x / 2 - 62 + j * 26, 254), Vector2(20, 7))
				var on: bool = j < q.lv - 1
				draw_rect(b, Color(c, a) if on else (Color(c, a * (0.45 + 0.45 * sin(t * 7.0))) if j == q.lv - 1 else Color(1, 1, 1, 0.13 * a)))
		draw_multiline_string(G.font(400), r.position + Vector2(20, 292), q.txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 40, 17, 4, Color(PALE, 0.9 * a))
		if q.has("pair"):
			var y := r.end.y - 50
			draw_line(Vector2(r.position.x + 20, y), Vector2(r.end.x - 20, y), Color(1, 1, 1, 0.12 * a))
			var pr := Rect2(r.position.x + 14, y + 6, 38, 38)
			draw_rect(pr, Color(0, 0, 0, a))
			Surge.icon(self, q.pic, pr, Color(1, 1, 1, a * (1.0 if q.own else 0.45)))
			draw_string(G.font(600), Vector2(pr.end.x + 8, y + 22), ("Avec %s" if q.own else "Il faut %s") % q.pair, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 74, 13, Color(Color("9ff0b0") if q.own else PALE, 0.8 * a))
			draw_string(G.font(600), Vector2(pr.end.x + 8, y + 40), "→ " + q.to, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 74, 14, Color(c, 0.9 * a))
	var k := _dice()
	draw_rect(k, Color(0.02, 0.08, 0.1, 0.9))
	draw_rect(k, Color("5fd6c8") if s.rerolls > 0 else Color(1, 1, 1, 0.15), false, 1.5)
	_say(k.position + Vector2(0, 30), "R  ·  Relancer (%d)" % s.rerolls, 18, PALE if s.rerolls > 0 else Color(PALE, 0.35), k.size.x, true)

func _chest() -> void:
	var mid := size / 2
	var open := t > 0.95
	_say(Vector2(0, mid.y - 260), "COFFRE DU SPHINX" if s.m.vigil else "COFFRE DU TÉNOR", 42, Color("ffb648"), size.x, true)
	if open:
		var q := minf(1.0, (t - 0.95) * 3.0)
		for i in 14:
			var a := i * TAU / 14.0 + t * 0.25
			var o := mid + Vector2(0, 130)
			draw_polygon(PackedVector2Array([o, o + Vector2(cos(a - 0.10), sin(a - 0.10)) * 820.0, o + Vector2(cos(a + 0.10), sin(a + 0.10)) * 820.0]), PackedColorArray([Color(1.0, 0.72, 0.28, 0.38 * q), Color(1.0, 0.5, 0.1, 0.0), Color(1.0, 0.5, 0.1, 0.0)]))
	var sh := Vector2(sin(t * 70.0), cos(t * 57.0)) * (6.0 * clampf(t / 0.9, 0.0, 1.0) if not open else 0.0)
	var r := Rect2(mid + Vector2(-120, 20) + sh, Vector2(240, 240))
	Surge.icon(self, 16 + (9 if open else 8), r)
	if not open: return
	var c := prize.size()
	for i in c:
		var b := Rect2(mid.x - (c * 176 - 20) / 2.0 + i * 176, mid.y - 215, 156, 156)
		var fin := i < stopped
		var q := s.info(prize[i])
		var col: Color = q.col if fin else Color(PALE, 0.5)
		if fin: for g in 4: draw_rect(b.grow(3 + g * 5), Color(col, 0.10), false, 5)
		draw_rect(b, Color.BLACK)
		Surge.icon(self, q.ic if fin else int(t * 22.0 + i * 5) % 16, b.grow(-4), Color.WHITE if fin else Color(1, 1, 1, 0.6))
		draw_rect(b, col, false, 3)
		if fin: _say(Vector2(b.position.x - 10, b.end.y + 24), q.name, 17, col, b.size.x + 20, true)
	if stopped >= c: _say(Vector2(0, size.y / 2 + 300), "Cliquez pour continuer", 19, Color(PALE, 0.6 + 0.4 * sin(t * 4.0)), size.x)
