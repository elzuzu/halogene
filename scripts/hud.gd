class_name Hud
extends Control
## Interface de mission, dessinée en grande partie à la main.

const AMB := Color("f2a945")
const TEAL := Color("5fd6c8")
const INK := Color(0.015, 0.045, 0.06, 0.86)
const PALE := Color("e8ecdf")

var m: Mission
var cards := []
var faces := []
var plan: ImageTexture
var plan_t := 0
var abil: Array[Button] = []
const ACTS := [["T", "Tempo", "Sang-froid : précis, discret, purge la saturation.\nMesure : équilibre.\nFureur : rapide et violent, mais la saturation monte jusqu'au contrecoup. (T)"],
	["H", "Appel", "Convainc les gens autour de vous. Plus fort dans la lumière et avec une foule.\nÀ 5 ralliés, un Veilleur peut douter ; à 8, un Cuirassé. S'entend de loin. (H)"],
	["N", "Emprise", "Prend le contrôle d'une personne à moins de 10 m, tout de suite, pour un temps limité.\nEffraie les témoins et entame l'espoir de l'île. (N)"],
	["B", "Gadget", "Gadget choisi à la cachette, deux par passeur et par mission. (B)"],
	["J", "Barricade", "Les ralliés dressent un abri là où vous visez. (J)"],
	["K", "Diversion", "Trois ralliés attirent les Veilleurs vers un point. (K)"],
	["U", "Tir ciblé", "Vise un immeuble, un véhicule ou un point du sol.\nDemande un lance-verre ou une charge creuse. Un immeuble habité détruit coûte de l'espoir. (U)"],
	["Y", "Arme", "Passe à l'arme suivante des passeurs sélectionnés. (Y)"],
	["I", "Sac", "Ouvre l'inventaire : choisir, passer ou poser une arme. (I)"],
	["O", "Descendre", "Fait descendre tout le monde du véhicule. Clic droit sur un véhicule pour monter. (O)"]]
var bag_on := false
var blasts := []         # {p, r, t} obus ennemis annoncés au sol
const TEMPO := ["Sang-froid", "Mesure", "Fureur"]
const TCOL := [Color("7fb6ff"), Color("e8ecdf"), Color("ff6a4d")]
var extra: Array[Button] = []
var toasts := []
var radio := []
var radio_now := {}
var pings := []
var pops := []           # {p, s, c, t} critiques
var panel: Control
var f: Font
var fb: Font

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	f = G.font(400)
	fb = G.font(700)
	for i in m.ops.size():
		var b := _hot(func(): m.select(i, Input.is_key_pressed(KEY_SHIFT)))
		b.tooltip_text = C.ROLES[m.ops[i].kind] + "\n" + m.ops[i].st.abil + " : " + m.ops[i].st.desc
		cards.append(b)
		faces.append(C.face_of(C.crew[m.ops[i].kind].id, m.ops[i].kind))
	for i in 4:
		abil.append(_hot([func(): m.aim(), func(): m.overdrive(), func(): m.heal(), func(): m.toggle_stealth()][i]))
	for q in ACTS:
		var b := _hot(func(): _act(q[0]))
		b.visible = not m.vigil
		b.tooltip_text = q[2]
		extra.append(b)
	abil[0].tooltip_text = "Capacité du passeur sélectionné (R)"
	abil[1].tooltip_text = "Surtension : vitesse et cadence accrues 6 s, 35 de charge (E)"
	abil[2].tooltip_text = "Trousse de soin sur le plus blessé (G)"
	abil[3].tooltip_text = "Discrétion : on marche, on ne tire pas, on est moins visible (F)"

func _act(k: String) -> void:
	match k:
		"T": m.cycle_tempo()
		"H": m.pw.toggle_call()
		"N": m.aim_as("grip")
		"B": m.aim_as("gadget")
		"J": m.aim_as("wall")
		"K": m.aim_as("lure")
		"U": m.aim_as("fire")
		"Y": m.next_arm()
		"I": bag()
		"O": m.leave_ride()

func _hot(cb: Callable) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = FOCUS_NONE
	b.pressed.connect(cb)
	for s in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	add_child(b)
	return b

## Petit mot qui monte au-dessus d'un corps.
func pop(p: Vector3, s: String, c: Color) -> void:
	if pops.size() < 14: pops.append({"p": p + Vector3(randf_range(-0.4, 0.4), 1.2, 0), "s": s, "c": c, "t": 0.7})

func toast(t: String, c := AMB) -> void:
	toasts.append({"s": t, "t": 3.6, "c": c})
	if toasts.size() > 3: toasts.pop_front()

## « qui|texte » : un personnage parle ; sans préfixe, c'est Marraine.
func say(t: String, delay: float) -> void:
	var w := "marraine"
	var s := t
	if t.contains("|"):
		w = t.get_slice("|", 0)
		s = t.get_slice("|", 1)
		if w in C.ORIGIN:
			if C.vacant(w) or not m.ops.any(func(o): return o.kind == w and o.alive): return
	radio.append({"s": s, "d": delay, "w": w})

func _voice(w: String) -> Array:
	if Saga.CAST.has(w): return [Saga.CAST[w][0], G.img(Saga.CAST[w][1]), Color("bfe3ff") if w == "sauvange" else TEAL]
	for o in m.ops: if o.kind == w: return [C.who(w), faces[o.idx], o.st.col]
	return ["", null, TEAL]

func ping(p: Vector3, c: Color) -> void:
	pings.append({"p": p, "t": 0.6, "c": c})
	Sfx.ui("click", -14)

func _process(_d: float) -> void:
	var d := 1.0 / maxf(Engine.get_frames_per_second(), 20.0)
	for t in toasts.duplicate():
		t.t -= d
		if t.t <= 0: toasts.erase(t)
	for p in pings.duplicate():
		p.t -= d
		if p.t <= 0: pings.erase(p)
	for q in pops.duplicate():
		q.t -= d
		if q.t <= 0: pops.erase(q)
	if not m.paused:
		for r in radio: r.d -= d
	if radio_now.is_empty():
		for r in radio:
			if r.d <= 0:
				radio.erase(r)
				radio_now = {"s": r.s, "t": 0.0, "v": _voice(r.w)}
				Sfx.ui("radio", -10)
				break
	else:
		radio_now.t += d
		if radio_now.t > 2.6 + radio_now.s.length() * 0.05: radio_now = {}
	_teach()
	var vs := size
	for i in 4:
		if i < cards.size():
			cards[i].position = Vector2(28 + i * 236, vs.y - 128)
			cards[i].size = Vector2(224, 100)
		abil[i].position = Vector2(28 + 4 * 236 + 16 + i * 92, vs.y - 112)
		abil[i].size = Vector2(84, 84)
	for i in extra.size():
		extra[i].position = Vector2(988 + (i % 6) * 101, vs.y - 166 - (i / 6) * 46)
		extra[i].size = Vector2(97, 42)
	queue_redraw()

func _txt(p: Vector2, s: String, sz := 18, c := PALE, bold := false, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var ff := fb if bold else f
	draw_string(ff, p + Vector2(1, 2), s, al, w, sz, Color(0, 0, 0, 0.75 * c.a))
	draw_string(ff, p, s, al, w, sz, c)

func _bar(r: Rect2, v: float, c: Color) -> void:
	draw_rect(r, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), c)

func _wring(p: Vector3, r: float, c: Color, w := 2.0) -> void:
	var a := PackedVector2Array()
	for i in 49:
		var q := p + Vector3(cos(i * TAU / 48), 0.05, sin(i * TAU / 48)) * r
		if m.cam.is_position_behind(q): return
		a.append(m.cam.unproject_position(q))
	draw_polyline(a, c, w, true)

func _draw() -> void:
	if m == null or m.cam == null: return
	if m.intro > 0.0:
		_opening()
		return
	_world()
	if m.surge: m.surge.draw_low(self)
	_top()
	_bottom()
	_minimap()
	if m.surge: m.surge.draw(self)
	_lesson()
	if m.paused and panel == null:
		draw_rect(Rect2(0, 0, size.x, size.y), Color(TEAL, 0.5), false, 5)
		_txt(Vector2(0, 118), "PAUSE TACTIQUE", 26, TEAL, true, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		_txt(Vector2(0, 144), "Vous pouvez donner des ordres. Espace pour reprendre", 17, PALE, false, HORIZONTAL_ALIGNMENT_CENTER, size.x)

## Carton d'ouverture pendant le survol.
func _opening() -> void:
	var t := Mission.INTRO - m.intro
	var a := clampf(t * 1.5, 0.0, 1.0) * clampf(m.intro * 1.6, 0.0, 1.0)
	var h := size.y * 0.09 * clampf(m.intro * 1.4, 0.0, 1.0)
	draw_rect(Rect2(0, 0, size.x, h), Color.BLACK)
	draw_rect(Rect2(0, size.y - h, size.x, h), Color.BLACK)
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0, 0, 0, clampf(1.0 - t * 1.2, 0.0, 1.0)))
	var y := size.y * 0.42
	var w := fb.get_string_size(m.data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	draw_polygon(PackedVector2Array([Vector2(0, y - 130), Vector2(size.x * 0.62, y - 130), Vector2(size.x * 0.62, y + 90), Vector2(0, y + 90)]), PackedColorArray([Color(0, 0.015, 0.025, 0.7 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0.015, 0.025, 0.7 * a)]))
	_txt(Vector2(110, y - 90), m.data.act, 22, Color(TEAL, a), true)
	_txt(Vector2(110, y), m.data.name, 96, Color(AMB, a), true)
	draw_rect(Rect2(112, y + 22, w * clampf(t * 0.7, 0.0, 1.0), 3), Color(AMB, a))
	_txt(Vector2(110, y + 62), m.data.place, 28, Color(PALE, a))

func _world() -> void:
	var cam := m.cam
	for g in m.goals():
		var q: Vector3 = g + Vector3(0, 4.6, 0)
		var s := size / 2
		var behind := cam.is_position_behind(q)
		if not behind: s = cam.unproject_position(q)
		var on := Rect2(30, 90, size.x - 60, size.y - 250).has_point(s) and not behind
		if not on:
			var dir := Vector2(g.x - m.focus.x, g.z - m.focus.z).rotated(m.yaw).normalized()
			s = Vector2(size.x / 2, size.y / 2 - 60) + dir * minf(size.x, size.y) * 0.38
			draw_colored_polygon(PackedVector2Array([s + dir * 22, s + dir.rotated(2.4) * 12, s + dir.rotated(-2.4) * 12]), Color(AMB, 0.85))
		else:
			var b := sin(Time.get_ticks_msec() * 0.004) * 4
			s.y += b
			draw_colored_polygon(PackedVector2Array([s + Vector2(0, 13), s + Vector2(-9, 0), s + Vector2(0, -13), s + Vector2(9, 0)]), AMB)
		var l := m.leader()
		if l: _txt(s + Vector2(-40, -20), "%d m" % int(l.position.distance_to(g)), 15, AMB, true, HORIZONTAL_ALIGNMENT_CENTER, 80)
	if m.city.exit_pos != Vector3.INF and m.data.steps[mini(m.step, m.data.steps.size() - 1)].t == "extract":
		_wring(m.city.exit_pos, 6.5, Color(AMB, 0.8), 3)
	for q in blasts.duplicate():
		if not m.paused: q.t -= get_process_delta_time()
		if q.t <= 0.0: blasts.erase(q)
		else: _wring(q.p, q.r, Color(1.0, 0.25, 0.15, 0.6 + 0.4 * sin(q.t * 20.0)), 3)
	for p in pings: _wring(p.p, 0.5 + p.t * 2.0, Color(p.c, p.t * 1.6), 2.5)
	for u in m.units:
		if u.ring: u.ring.visible = m.sel.has(u) and u.alive
		if not u.visible or cam.is_position_behind(u.chest()): continue
		var top := cam.unproject_position(u.position + Vector3(0, {"drone": 4.6, "boss": 10.4, "heavy": 4.3, "rhino": 5.0, "fourgon": 5.0}.get(u.kind, 3.8), 0))
		if u.team == "op" and not u.alive and u.down_t > 0:
			_txt(top + Vector2(-60, 0), "À TERRE %d s" % int(u.down_t), 16, Color("ff6a4d"), true, HORIZONTAL_ALIGNMENT_CENTER, 120)
			_wring(u.position, 1.0, Color("ff6a4d"))
		if not u.alive: continue
		if u.team == "op":
			_bar(Rect2(top + Vector2(-22, -6), Vector2(44, 5)), u.hp / u.hp_max, u.st.col)
			_txt(top + Vector2(-20, -10), str(u.idx + 1), 14, u.st.col, true, HORIZONTAL_ALIGNMENT_CENTER, 40)
			if m.sel.has(u) and not u.path.is_empty():
				var a := PackedVector2Array([cam.unproject_position(u.position)])
				for q in u.path:
					if cam.is_position_behind(q): break
					a.append(cam.unproject_position(q))
				if a.size() > 1: draw_polyline(a, Color(u.st.col, 0.45), 2, true)
			if not u.job.is_empty() and u.job.obj.get("prog", 0.0) > 0:
				draw_arc(top + Vector2(0, -34), 13, -PI / 2, -PI / 2 + TAU * u.job.obj.prog, 32, AMB, 5, true)
		elif u.team == "guard":
			if u.hp < u.hp_max and u.kind != "boss": _bar(Rect2(top + Vector2(-20, -4), Vector2(40, 4)), u.hp / u.hp_max, Color("ff6a4d"))
			if u.stun > 0: _txt(top + Vector2(-30, -8), "≈≈≈", 18, Color("8fd8ff"), true, HORIZONTAL_ALIGNMENT_CENTER, 60)
			elif u.state == Unit.COMBAT: _txt(top + Vector2(-20, -8), "!", 24, Color("ff6a4d"), true, HORIZONTAL_ALIGNMENT_CENTER, 40)
			elif u.detect > 0.03:
				draw_arc(top + Vector2(0, -16), 9, 0, TAU, 24, Color(0, 0, 0, 0.6), 4, true)
				draw_arc(top + Vector2(0, -16), 9, -PI / 2, -PI / 2 + TAU * minf(1, u.detect), 24, AMB, 4, true)
			if u.elite and m.hover != u: _txt(top + Vector2(-80, -30), u.elite.name.to_upper(), 13, u.elite.col, true, HORIZONTAL_ALIGNMENT_CENTER, 160)
			if m.hover == u:
				_wring(u.position, u.radius() + 0.5, Color("ff6a4d"), 2.5)
				_txt(top + Vector2(-140, -34 if u.elite.is_empty() else -48), u.st.name + (" · clic droit : détourner" if u.wheels() and u.stun > 0.0 else ""), 16, PALE, false, HORIZONTAL_ALIGNMENT_CENTER, 280)
	for q in pops:
		if not cam.is_position_behind(q.p): _txt(cam.unproject_position(q.p + Vector3(0, (0.7 - q.t) * 2.0, 0)) + Vector2(-60, 0), q.s, 17, Color(q.c, minf(1.0, q.t * 3.0)), true, HORIZONTAL_ALIGNMENT_CENTER, 120)
	for u in m.units:
		if u.conv > 0.02 and u.alive and u.visible and u.team in ["civ", "guard"] and not cam.is_position_behind(u.chest()):
			var c := cam.unproject_position(u.position + Vector3(0, 3.9, 0))
			draw_arc(c, 10, 0, TAU, 24, Color(0, 0, 0, 0.6), 5, true)
			draw_arc(c, 10, -PI / 2, -PI / 2 + TAU * minf(1, u.conv), 24, Color("ffb648"), 5, true)
		elif u.team == "ally" and u.alive and u.visible and u.bond_t < 1000.0 and not cam.is_position_behind(u.chest()):
			_txt(cam.unproject_position(u.position + Vector3(0, 3.6, 0)) + Vector2(-20, 0), "%d" % int(u.bond_t), 14, Color("c58bff"), true, HORIZONTAL_ALIGNMENT_CENTER, 40)
	if m.pw.caller: _wring(m.pw.caller.position, m.pw.call_radius(), Color(AMB, 0.7), 2.5)
	for b in m.pw.boats:
		if not b.riders.is_empty() and not cam.is_position_behind(b.pos):
			_txt(cam.unproject_position(b.pos + Vector3(0, 4.5, 0)) + Vector2(-60, 0), "%d à bord" % b.riders.size(), 15, Color("8fd8ff"), true, HORIZONTAL_ALIGNMENT_CENTER, 120)
	for q in m.rides:
		if not q.alive or cam.is_position_behind(q.position): continue
		var c := cam.unproject_position(q.position + Vector3(0, 4.4 + q.alt, 0))
		if not q.riders.is_empty():
			_txt(c + Vector2(-70, -8), "%s · %d à bord" % [q.st.name, q.riders.size()], 15, Color("8fd8ff"), true, HORIZONTAL_ALIGNMENT_CENTER, 140)
			_bar(Rect2(c + Vector2(-30, 0), Vector2(60, 6)), q.hp / q.st.hp, Color("8fd8ff"))
			if q.alt > 0.5: _wring(q.position, 1.6, Color("8fd8ff"), 1.5)
			if q.moving():
				var e: Vector3 = q.dest if q.dest != Vector3.INF else q.path[q.path.size() - 1]
				_wring(e, 1.2, Color(0.5, 0.85, 1.0, 0.6), 2)
	for q in m.pw.charges:
		if not cam.is_position_behind(q.pos):
			_txt(cam.unproject_position(q.pos + Vector3(0, 4.5, 0)) + Vector2(-20, 0), "%.1f" % q.t, 24, Color("ff6a4d"), true, HORIZONTAL_ALIGNMENT_CENTER, 40)
	var mp := get_viewport().get_mouse_position()
	if m.aiming and m.aim_mode != "abil":
		var o := m.aiming
		var gr := m.aim_mode == "grip"
		var b := m.aim_building() if m.aim_mode == "fire" else {}
		if not b.is_empty(): _block(b)
		var col := Color("c58bff") if gr else TEAL
		if m.aim_mode in ["grip", "gadget"]: _wring(o.position, 10.0 if gr else 12.0, Color(col, 0.4), 1.5)
		var u := m.pick(mp, true) if gr else null
		if u and u.team in ["civ", "guard"]: _wring(u.position, 0.9, col, 3)
		elif not gr and b.is_empty(): _wring(m.mouse_w, {"gadget": 4.5, "wall": 3.2}.get(m.aim_mode, 1.5), col, 2)
		_txt(mp + Vector2(22, 6), {"grip": "Emprise", "gadget": C.GADGETS[C.gear[o.kind]], "wall": "Barricade", "lure": "Diversion", "fire": "Tir ciblé"}[m.aim_mode], 18, col, true)
	elif m.aiming:
		var o := m.aiming
		var v := m.mouse_w - o.position
		v.y = 0
		var p := o.position + v.limit_length(o.st.arange)
		_wring(o.position, o.st.arange, Color(o.st.col, 0.35), 1.5)
		_wring(p, o.st.aradius, o.st.col, 3)
		draw_line(cam.unproject_position(o.position), cam.unproject_position(p), Color(o.st.col, 0.7), 2, true)
		_txt(mp + Vector2(22, 6), o.st.abil, 18, o.st.col, true)
	else:
		var t := m.thing(m.mouse_w)
		if not t.is_empty(): _txt(mp + Vector2(22, 6), {"relay": "Clic droit : ranimer le relais", "terminal": "Clic droit : copier le cylindre", "vault": "Clic droit : forcer le coffre (bruyant)", "charge": "Clic droit : poser une charge", "board": "Clic droit : embarquer", "ride": "Clic droit : monter à bord"}[t.t], 17, AMB, true)
		elif m.hover and m.hover == m.ilse and not m.hover.job.has("free"): _txt(mp + Vector2(22, 6), "Clic droit : libérer Ilse", 17, AMB, true)
		elif m.hover and m.hover.team == "op" and not m.hover.alive: _txt(mp + Vector2(22, 6), "Clic droit : relever", 17, AMB, true)
	if m.drag_from != Vector2.INF and m.drag_from.distance_to(mp) > 12:
		var r := Rect2(m.drag_from, Vector2.ZERO).expand(mp)
		draw_rect(r, Color(TEAL, 0.12))
		draw_rect(r, TEAL, false, 1.5)

## Contour et solidité de l'immeuble visé.
func _block(b: Dictionary) -> void:
	var a: AABB = b.box
	var col := Color("ff6a4d")
	var pts := PackedVector2Array()
	for q in [Vector3(0, 0.1, 0), Vector3(a.size.x, 0.1, 0), Vector3(a.size.x, 0.1, a.size.z), Vector3(0, 0.1, a.size.z), Vector3(0, 0.1, 0)]:
		if m.cam.is_position_behind(a.position + q): return
		pts.append(m.cam.unproject_position(a.position + q))
	draw_polyline(pts, col, 3, true)
	var c := m.cam.unproject_position(a.get_center() * Vector3(1, 0, 1))
	if b.hp == INF: return
	_bar(Rect2(c - Vector2(50, 0), Vector2(100, 8)), b.hp / b.max, col)
	_txt(c + Vector2(-120, -10), "Antenne du Ténor" if b.get("tower", false) else "Immeuble habité", 16, PALE, true, HORIZONTAL_ALIGNMENT_CENTER, 240)

func _top() -> void:
	draw_rect(Rect2(28, 26, 400, 46 + m.data.steps.size() * 30), INK)
	draw_rect(Rect2(28, 26, 4, 46 + m.data.steps.size() * 30), AMB)
	_txt(Vector2(46, 52), "%s · %s" % [m.data.name, m.data.place], 19, AMB, true)
	for i in m.data.steps.size():
		var s: Dictionary = m.data.steps[i]
		var t: String = s.txt
		if s.t == "relays": t += "  %d/%d" % [m.city.relays.filter(func(r): return r.on).size(), m.city.relays.size()]
		if s.t == "terminals": t += "  %d/%d" % [m.city.terminals.filter(func(r): return r.on).size(), m.city.terminals.size()]
		if s.t == "rally": t += "  %d/%d" % [mini(m.pw.followers.size(), s.n), s.n]
		if s.t == "turn": t += "  %d/%d" % [mini(m.pw.turned, s.n), s.n]
		if s.t == "vaults": t += "  %d/%d" % [m.city.vaults.filter(func(r): return r.on).size(), m.city.vaults.size()]
		if s.t == "raze": t += "  reste %d" % m.city.towers.size()
		if s.t == "convoy": t += "  reste %d" % m.units.filter(func(u): return u.has_meta("convoy") and u.alive).size()
		if s.t == "sabotage": t += "  %d/%d" % [m.city.kilns.filter(func(r): return r.on).size(), m.city.kilns.size()]
		if s.t == "purge" and i == m.step: t += "  reste %d" % m.goals().size()
		if s.t == "vigil": t += "  %d:%02d" % [int(maxf(0.0, s.time - m.elapsed)) / 60, int(maxf(0.0, s.time - m.elapsed)) % 60]
		if s.t == "hold": t += "  %d s" % int(ceil(s.time - m.step_t))
		var c := PALE if i == m.step else Color(PALE, 0.4)
		draw_arc(Vector2(54, 78 + i * 30), 6, 0, TAU, 20, c, 2, true)
		if i < m.step: draw_circle(Vector2(54, 78 + i * 30), 4, TEAL)
		_txt(Vector2(72, 84 + i * 30), t, 18, c)
	# Alerte
	var x := size.x - 288
	draw_rect(Rect2(x, 26, 260, 62 if not m.vigil else 84), INK)
	if m.vigil:
		_txt(Vector2(x + 16, 62), "%d:%02d" % [int(m.elapsed) / 60, int(m.elapsed) % 60], 34, AMB, true)
		_txt(Vector2(x + 16, 92), "Record %s" % C.night_best(G.night), 14, Color(PALE, 0.65))
		_txt(Vector2(x + 126, 56), str(m.swarm.killed + m.kills), 24, PALE, true, HORIZONTAL_ALIGNMENT_RIGHT, 118)
		_txt(Vector2(x + 126, 76), "abattus", 14, Color(PALE, 0.65), false, HORIZONTAL_ALIGNMENT_RIGHT, 118)
	else:
		_txt(Vector2(x + 16, 50), "ALERTE DU TÉNOR", 15, Color(PALE, 0.8), true)
		for i in 3: _bar(Rect2(x + 16 + i * 78, 62, 70, 9), m.alarm - i, Color("ff6a4d"))
	if m.boss and m.boss.alive:
		var w := 620.0
		var bx := (size.x - w) / 2
		_txt(Vector2(bx, 46), "SENTINELLE-PHARE", 20, PALE, true, HORIZONTAL_ALIGNMENT_CENTER, w)
		_bar(Rect2(bx, 56, w, 12), m.boss.hp / m.boss.hp_max, Color("bfe9ff"))
		_txt(Vector2(bx, 88), "Cuirasse alimentée par le réseau : %d %%" % int(100 - m.boss_exposure() * 100), 16, AMB, false, HORIZONTAL_ALIGNMENT_CENTER, w)
	for i in toasts.size():
		_txt(Vector2(0, 190 + i * 32), toasts[i].s, 24, Color(toasts[i].c, minf(1, toasts[i].t)), true, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if not radio_now.is_empty():
		var a := minf(1, radio_now.t * 4)
		var r := Rect2(size.x - 28 - 480, 106, 480, 136)
		draw_rect(r, Color(INK, 0.9 * a))
		draw_rect(Rect2(r.position, Vector2(4, r.size.y)), Color(radio_now.v[2], a))
		_txt(r.position + Vector2(124, 28), radio_now.v[0], 16, Color(radio_now.v[2], a), true)
		var tex: Texture2D = radio_now.v[1]
		if tex: draw_texture_rect(tex, Rect2(r.position + Vector2(8, 8), Vector2(102, 102)), false, Color(1, 1, 1, a))
		draw_multiline_string(f, r.position + Vector2(124, 52), radio_now.s.left(int(radio_now.t * 55)), HORIZONTAL_ALIGNMENT_LEFT, 344, 17, 5, Color(PALE, a))

func _bottom() -> void:
	for i in m.ops.size():
		var o: Unit = m.ops[i]
		var r := Rect2(cards[i].position, cards[i].size)
		var on := m.sel.has(o)
		draw_rect(r, INK)
		if on: draw_rect(r, Color(o.st.col, 0.16))
		var tex: Texture2D = faces[i]
		if tex: draw_texture_rect(tex, Rect2(r.position + Vector2(6, 6), Vector2(88, 88)), false, Color.WHITE if o.alive else Color(0.5, 0.25, 0.22))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), o.st.col if on else Color(o.st.col, 0.35))
		var p := r.position + Vector2(104, 0)
		_txt(p + Vector2(0, 25), "%d  %s" % [i + 1, o.st.name], 16, o.st.col, true)
		if not C.vacant(o.kind): _txt(r.position + Vector2(10, 90), "niv. %d" % C.crew[o.kind].lv, 13, PALE, true)
		_bar(Rect2(p + Vector2(0, 36), Vector2(110, 9)), o.hp / o.hp_max, Color("e8ecdf") if o.hp > o.hp_max * 0.35 else Color("ff6a4d"))
		_bar(Rect2(p + Vector2(0, 50), Vector2(110, 7)), o.energy / 100, AMB)
		draw_line(p + Vector2(1.1 * o.st.cost, 48), p + Vector2(1.1 * o.st.cost, 59), Color.BLACK, 2)
		_bar(Rect2(p + Vector2(0, 61), Vector2(110, 4)), o.sat / 100, Color("ff4fa0"))
		var s: String = TEMPO[o.tempo]
		if not o.alive: s = "À terre" if o.down_t > 0 else "Mort"
		elif o.stun > 0: s = "Sonné"
		elif o.boost > 0: s = "Surtension"
		elif not o.siege.is_empty(): s = "Tir ciblé"
		elif o.aboard: s = "À bord"
		elif not o.job.is_empty(): s = "Au travail"
		_txt(p + Vector2(0, 79), s, 14, TCOL[o.tempo])
		var w := o.weapon()
		_txt(p + Vector2(0, 95), w.get("short", w.name) + ("" if o.bag[o.held].ammo < 0 else "  %d" % o.bag[o.held].ammo), 13, Arms.tint(o.bag[o.held].id))
	_actions()
	var ic := G.img("icons")
	var lead: Unit = m.aiming if m.aiming else (m.sel[0] if not m.sel.is_empty() else null)
	var keys := ["R", "E", "G", "F"]
	var names := [lead.st.abil if lead else "", "Surtension", "Soin (%d)" % (lead.kits if lead else 0), "Discrétion"]
	var cells := [lead.st.icon if lead else 0, 5, 4, 6]
	for i in (3 if m.vigil else 4):
		var r := Rect2(abil[i].position, abil[i].size)
		var act: bool = [m.aiming != null, lead != null and lead.boost > 0, false, m.stealth][i]
		var can: bool = [lead != null and m.can_cast(lead), lead != null and lead.energy >= 35, lead != null and m.sel.any(func(o): return o.kits > 0), true][i]
		draw_rect(r, INK)
		if act: draw_rect(r, Color(TEAL if i == 3 else AMB, 0.3))
		elif abil[i].is_hovered(): draw_rect(r, Color(1, 1, 1, 0.08))
		var cs := Vector2(256, 256)
		if ic: draw_texture_rect_region(ic, Rect2(r.position + Vector2(14, 12), Vector2(56, 56)), Rect2(Vector2(int(cells[i]) % 4, int(cells[i]) / 4) * cs, cs), PALE if can else Color(PALE, 0.25))
		_txt(r.position + Vector2(6, 18), keys[i], 15, AMB, true)
		_txt(r.position + Vector2(-20, 102), names[i], 13, Color(PALE, 0.85), false, HORIZONTAL_ALIGNMENT_CENTER, 124)

func _actions() -> void:
	if m.vigil: return
	var lead: Unit = m.sel[0] if not m.sel.is_empty() else null
	for i in extra.size():
		var r := Rect2(extra[i].position, extra[i].size)
		var k: String = ACTS[i][0]
		var on: bool = {"T": false, "H": m.pw.caller != null, "N": m.aiming and m.aim_mode == "grip", "B": m.aiming and m.aim_mode == "gadget", "U": m.aiming and m.aim_mode == "fire", "Y": false, "I": bag_on, "O": false, "J": m.aiming and m.aim_mode == "wall", "K": m.aiming and m.aim_mode == "lure"}[k]
		var name_: String = ACTS[i][1]
		var c := PALE
		if k == "T" and lead:
			name_ = TEMPO[lead.tempo]
			c = TCOL[lead.tempo]
		if k == "N": c = Color("c58bff")
		if k == "B" and lead: name_ = "Gadget %d" % m.pw.gadget_left[lead]
		if k == "U" and not m.sel.any(func(o): return m.breacher(o) >= 0): c = Color(PALE, 0.3)
		if k == "O" and not m.sel.any(func(o): return o.ride != null): c = Color(PALE, 0.3)
		if k in ["J", "K"] and m.pw.free_hands().is_empty(): c = Color(PALE, 0.3)
		draw_rect(r, INK)
		if on: draw_rect(r, Color(AMB, 0.3))
		elif extra[i].is_hovered(): draw_rect(r, Color(1, 1, 1, 0.08))
		_txt(r.position + Vector2(6, 17), k, 14, AMB, true)
		_txt(r.position + Vector2(6, 35), name_, 15, c, true)
	if not m.pw.followers.is_empty():
		_txt(Vector2(988, size.y - 224), "%d avec vous" % m.pw.followers.size(), 18, AMB, true)

func _map_scale() -> float:
	return 296.0 / maxf(m.city.w, m.city.h)

func _map_origin() -> Vector2:
	return size - Vector2(28, 28) - Vector2(m.city.w, m.city.h) * _map_scale()

## Point du terrain sous le curseur de la minicarte, ou INF en dehors.
func map_point(p: Vector2) -> Vector3:
	var q := (p - _map_origin()) / _map_scale()
	if q.x < 0 or q.y < 0 or q.x > m.city.w or q.y > m.city.h: return Vector3.INF
	return Vector3(q.x, 0, q.y)

func _plan() -> void:
	var im := Image.create(m.city.rows[0].length(), m.city.rows.size(), false, Image.FORMAT_RGBA8)
	for z in m.city.rows.size():
		for x in m.city.rows[z].length():
			var c: String = m.city.rows[z][x]
			if c == "~": continue
			var li := m.city.light_at(m.city.mc(x, z))
			var col := Color(0.13, 0.22, 0.25).lerp(Color(0.55, 0.36, 0.14), li)
			if c == "%": col = Color(0.2, 0.17, 0.15)
			if c == "A": col = Color(0.45, 0.08, 0.06)
			elif c in ["#", "L"]: col = Color(0.05, 0.09, 0.11).lerp(Color(0.3, 0.19, 0.08), li)
			im.set_pixel(x, z, col)
	im.resize(im.get_width() * 9, im.get_height() * 9, Image.INTERPOLATE_NEAREST)
	plan = ImageTexture.create_from_image(im)

func _minimap() -> void:
	var s := _map_scale()
	var o := _map_origin()
	plan_t -= 1
	if plan == null or plan_t <= 0:
		plan_t = 30
		_plan()
	draw_rect(Rect2(o - Vector2(6, 6), Vector2(m.city.w, m.city.h) * s + Vector2(12, 12)), INK)
	draw_texture_rect(plan, Rect2(o, Vector2(m.city.w, m.city.h) * s), false)
	var mp := func(p: Vector3) -> Vector2: return o + Vector2(p.x, p.z) * s
	if m.swarm:
		for i in m.swarm.n: draw_rect(Rect2(mp.call(m.swarm.pos[i]) - Vector2(1, 1), Vector2(2, 2) if m.swarm.kind[i] < 2 else Vector2(7, 7)), Color("ff5fa8"))
		for q in m.surge.items: draw_rect(Rect2(mp.call(q.p) - Vector2(3, 3), Vector2(6, 6)), Color("ffd23a"))
	for r in m.city.relays: draw_arc(mp.call(r.pos), 5, 0, TAU, 16, AMB, 2, true)
	for b in m.pw.boats: draw_rect(Rect2(mp.call(b.pos) - Vector2(4, 3), Vector2(8, 6)), Color("8fd8ff"))
	for q in m.rides: if q.alive: draw_rect(Rect2(mp.call(q.position) - Vector2(3, 3), Vector2(6, 6)), Color("8fd8ff", 0.45 if q.ai else 1.0))
	for g in m.goals():
		draw_circle(mp.call(g), 4.5 + sin(Time.get_ticks_msec() * 0.006), AMB)
	for u in m.units:
		if u.team == "civ" or not u.alive or not u.visible: continue
		draw_circle(mp.call(u.position), 4 if u.kind != "boss" and not u.wheels() else 7, u.st.col if u.team == "op" else (Color("ff6a4d") if u.team == "guard" else (AMB if u.team == "ally" else Color("f08ad0"))))
	var v := PackedVector2Array()
	for c in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y), Vector2.ZERO]:
		var g := m.ground(c)
		v.append(mp.call(Vector3(clampf(g.x, 0, m.city.w), 0, clampf(g.z, 0, m.city.h))))
	draw_polyline(v, Color(PALE, 0.4), 1.2, true)

# --- Panneaux ----------------------------------------------------------------------
## Première mission : une consigne à la fois, validée en la faisant.
var teach_t := 0.0
var teach_ok := 0.0
func _teach() -> void:
	if m.intro > 0.0: return
	if m.lesson < 0 or m.lesson >= Saga.LESSONS.size() or panel: return
	var d := 1.0 / maxf(Engine.get_frames_per_second(), 20.0)
	if teach_ok > 0.0:
		teach_ok -= d
		if teach_ok <= 0.0:
			m.lesson += 1
			teach_t = 0.0
		return
	teach_t += d
	if teach_t < 1.2: return
	var ok := false
	match Saga.LESSONS[m.lesson][1]:
		"move": ok = m.leader() != null and m.leader().position.distance_to(m.city.start) > 5.0
		"look": ok = absf(m.dist_goal - 40.0) > 1.5 or m.focus.distance_to(m.city.start) > 9.0
		"select": ok = m.sel.size() > 0 and m.sel.size() < m.ops.size()
		"pause": ok = m.paused
		"relay": ok = m.city.relays.any(func(r): return r.on)
		"cast": ok = m.cast_n > 0
	if ok:
		teach_ok = 1.1
		Sfx.ui("confirm", -8)

func _lesson() -> void:
	if m.lesson < 0 or m.lesson >= Saga.LESSONS.size() or panel or teach_t < 0.4: return
	var s: String = Saga.LESSONS[m.lesson][0]
	var w := fb.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 110
	var r := Rect2((size.x - w) / 2, size.y - 292, w, 62)
	var done := teach_ok > 0.0
	draw_rect(r, INK)
	draw_rect(Rect2(r.position, Vector2(5, r.size.y)), TEAL if done else AMB)
	var c := r.position + Vector2(38, 31)
	draw_arc(c, 13, 0, TAU, 28, TEAL if done else AMB, 2.5, true)
	if done: draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1, 6), c + Vector2(8, -6)]), TEAL, 3, true)
	else: _txt(c + Vector2(-20, 7), str(m.lesson + 1), 17, AMB, true, HORIZONTAL_ALIGNMENT_CENTER, 40)
	_txt(r.position + Vector2(68, 39), s, 22, TEAL if done else PALE, true)

## Trois lanternes, une par défi.
func _stars(p: Vector2, st: Array, sz := 1.0) -> void:
	for i in 3:
		var c := p + Vector2(i * 26 * sz, 0)
		var on: bool = st[i]
		if on: draw_circle(c, 11 * sz, Color(AMB, 0.25))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8) * sz, c + Vector2(6, 0) * sz, c + Vector2(0, 8) * sz, c + Vector2(-6, 0) * sz]), AMB if on else Color(PALE, 0.22))

func _panel(title: String, col: Color) -> VBoxContainer:
	panel = ColorRect.new()
	panel.color = Color(0.005, 0.02, 0.03, 0.78)
	panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(panel)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel.add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 560
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	v.add_child(Ui.label(title, 54, col, 700))
	return v

## Inventaire en mission : le temps s'arrête, on choisit, on passe, on pose.
func bag() -> void:
	if m.surge and m.surge.deal: return
	if bag_on:
		bag_on = false
		if panel: panel.queue_free()
		panel = null
		m.set_pause(false)
		return
	if panel: return
	bag_on = true
	m.set_pause(true)
	_bag_fill()

func _bag_fill() -> void:
	if panel: panel.queue_free()
	var v := _panel("Inventaire", AMB)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	for o in m.ops:
		var c := VBoxContainer.new()
		c.custom_minimum_size.x = 390
		c.add_theme_constant_override("separation", 8)
		h.add_child(c)
		c.add_child(Ui.label(o.st.name, 28, o.st.col, 700))
		for i in maxi(Arms.SLOTS + 1, o.bag.size()):
			if i >= o.bag.size():
				var e := Ui.button("Case libre", func(): pass, 17)
				e.disabled = true
				e.custom_minimum_size.y = 74
				c.add_child(e)
				continue
			var w := o.weapon(i)
			var q: Dictionary = o.bag[i]
			var row := HBoxContainer.new()
			c.add_child(row)
			var b := Ui.button("%s%s\n%s%s" % ["▸ " if o.held == i else "", w.name, "sans limite" if q.ammo < 0 else "%d / %d" % [q.ammo, w.ammo], "".join(Arms.perks(q.id).map(func(s): return "\n" + s))], func():
				o.hold(i)
				_bag_fill(), 15)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_color_override("font_color", Arms.tint(q.id))
			b.icon = Arms_icon(w.icon)
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 64)
			b.custom_minimum_size = Vector2(300 if i > 0 else 390, 74)
			b.disabled = not o.alive or q.ammo == 0
			if o.held == i: b.add_theme_stylebox_override("normal", Ui.sb(Color(0.28, 0.18, 0.05, 0.95), AMB, 10))
			b.tooltip_text = w.get("desc", "Arme attitrée.") + "\n" + Arms.line(o.st.merged({"ammo": -1}, true) if o.armed == i and i == 0 else w)
			row.add_child(b)
			if i == 0: continue
			var give := Ui.button("→", func():
				_give(o, i)
				_bag_fill(), 17)
			give.tooltip_text = "Passer au passeur suivant qui a une case libre, à moins de 12 m"
			give.disabled = not o.alive
			row.add_child(give)
			var drop := Ui.button("×", func():
				m.pw.drop_arm(o.position + o.fwd() * -2.5, q.id)
				m.pw.loot.back().ammo = q.ammo
				_forget(o, i)
				_bag_fill(), 17)
			drop.tooltip_text = "Poser au sol"
			drop.disabled = not o.alive or q.get("issued", false)
			row.add_child(drop)
	v.add_child(Ui.button("Fermer (I)", bag))

func Arms_icon(i: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/spr/arms.png")
	a.region = Arms.icon_rect(i)
	return a

func _forget(o: Unit, i: int) -> void:
	o.bag.remove_at(i)
	if o.held > i: o.held -= 1
	elif o.held == i: o.held = 0
	o.arm(o.held)

func _give(o: Unit, i: int) -> void:
	for k in range(1, m.ops.size()):
		var t: Unit = m.ops[(o.idx + k) % m.ops.size()]
		if t.alive and t.position.distance_to(o.position) < 12.0 and t.bag.size() <= Arms.SLOTS and not t.bag.any(func(q): return q.id == o.bag[i].id):
			t.bag.append(o.bag[i])
			_forget(o, i)
			return
	toast("Personne d'assez proche avec une case libre")

func _again() -> void:
	if C.manned() == 0:      # plus personne : on repasse par la cachette
		_back()
		return
	G.again = true
	get_tree().reload_current_scene()

func menu() -> void:
	if m.surge and m.surge.deal: return
	if bag_on:
		bag()
		return
	if panel:
		panel.queue_free()
		panel = null
		m.set_pause(false)
		return
	m.set_pause(true)
	var v := _panel("Pause", AMB)
	v.add_child(Ui.label("Clic gauche ou cadre : sélectionner · Clic droit : agir\n1-4 et Tab : passeurs · Espace : pause tactique\nR : capacité · E : surtension · G : soin · F : discrétion · X : stop\nT : tempo · H : Appel · N : Emprise · B : gadget · J : barricade · K : diversion\nU : tir ciblé · Y : arme suivante · I : inventaire · O : descendre du véhicule\nZQSD, flèches ou bords : caméra · C / V ou molette enfoncée : pivoter\nMinicarte : clic gauche pour y aller, clic droit pour y envoyer l'équipe\nQui reste à terre 45 s, ou à terre quand vous quittez, meurt pour de bon.", 19, PALE))
	if not m.vigil: _goals_in(v, m.tally())
	v.add_child(Ui.button("Reprendre", menu))
	v.add_child(Ui.button("Recommencer la nuit" if m.vigil else "Recommencer la mission", _again))
	v.add_child(Ui.button("Abandonner et revenir à la cachette", _back))

## Les trois défis de la mission, tenus ou non.
func _goals_in(v: VBoxContainer, s: Dictionary) -> void:
	v.add_child(Ui.label("Défis", 24, AMB, 700))
	var had: Array = C.star_of(G.current)
	for i in 3:
		var g: Array = Saga.GOALS[G.current][i]
		var ok := Saga.passed(g, s)
		v.add_child(Ui.label(("◆  " if had[i] or ok else "◇  ") + g[0] + ("  (déjà gagné)" if had[i] else ""), 19, AMB if had[i] or ok else Color(PALE, 0.75)))

func _back() -> void:
	G.goto_hub = true
	get_tree().change_scene_to_file("res://menu.tscn")

func end_screen(win: bool, why: String, stats: Dictionary, log_ := []) -> void:
	if panel: panel.queue_free()
	var last := win and not m.vigil and G.current == G.MISSIONS.size() - 1
	var v := _panel("Le Phare est tombé" if last else (("L'aube" if m.vigil else "Mission accomplie") if win else ("La nuit l'emporte" if m.vigil else "Échec")), AMB if win else Color("ff6a4d"))
	if win and not m.vigil:
		var h := Control.new()
		h.custom_minimum_size = Vector2(300, 74)
		h.draw.connect(_big_stars.bind(h, Time.get_ticks_msec()))
		v.add_child(h)
		var tw := h.create_tween().set_loops(80)
		tw.tween_callback(h.queue_redraw).set_delay(0.03)
		for i in 3: if C.star_of(G.current)[i]: get_tree().create_timer(0.5 + i * 0.35).timeout.connect(func(): Sfx.ui("star", -10))
	elif why != "": v.add_child(Ui.label(why, 20, PALE))
	if win or m.vigil:
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 60)
		for k in stats:
			g.add_child(Ui.label(k, 20, Color(PALE, 0.7)))
			g.add_child(Ui.label(stats[k], 20, AMB, 700))
		v.add_child(g)
		for s in log_: v.add_child(Ui.label("•  " + s, 18, TEAL))
		if not m.vigil:
			for i in 3: if not C.star_of(G.current)[i]: v.add_child(Ui.label("◇  À reprendre : " + Saga.GOALS[G.current][i][0], 18, Color(PALE, 0.55)))
		if m.vigil: v.add_child(Ui.button("Encore une nuit", _again))
	else:
		for s in log_: v.add_child(Ui.label("•  " + s, 20, Color("ff8a6a")))
		if C.manned() > 0: v.add_child(Ui.button("Réessayer" + ("" if C.manned() == 4 else " à %d" % C.manned()), _again))
	v.add_child(Ui.button("Monter au sommet du Phare" if last else ("Continuer" if win else "Retour à la cachette"), _back))
	if m.auto:
		await get_tree().create_timer(0.3, true, false, true).timeout
		if win or C.manned() < 4: _back()
		else: _again()

func _big_stars(h: Control, t0: int) -> void:
	var st: Array = C.star_of(G.current)
	var t := (Time.get_ticks_msec() - t0) / 1000.0
	for i in 3:
		var k := clampf((t - 0.5 - i * 0.35) * 5.0, 0.0, 1.0)
		var c := Vector2(36 + i * 84, 36)
		var on: bool = st[i] and k > 0.0
		var z := 26.0 * (1.0 + 0.7 * sin(k * PI)) if on else 26.0
		if on:
			for q in 4: h.draw_circle(c, z * (1.5 - q * 0.22), Color(1.0, 0.65, 0.2, 0.08))
		h.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -z), c + Vector2(z * 0.72, 0), c + Vector2(0, z), c + Vector2(-z * 0.72, 0)]), Color("ffb648") if on else Color(1, 1, 1, 0.1))
		if on: h.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -z * 0.5), c + Vector2(z * 0.36, 0), c + Vector2(0, z * 0.5), c + Vector2(-z * 0.36, 0)]), Color("fff0cf"))
