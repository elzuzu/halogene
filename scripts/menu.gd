extends Control
## Écran titre et cachette (carte, briefing, atelier).

const AMB := Color("f2a945")
const PALE := Color("e8ecdf")
var root: Control
var pick := 0
var tab := "carte"

func _ready() -> void:
	G.night = G.night if G.args.has("bot") else -1
	if G.args.has("bot"):
		get_tree().change_scene_to_file.call_deferred("res://mission.tscn")
		return
	Sfx.music({"menu": 0.7, "rain": 0.2})
	pick = G.unlocked
	if G.args.has("saga") and not get_tree().root.has_node("Pilote"):
		var p := Pilot.new()
		p.name = "Pilote"
		get_tree().root.add_child.call_deferred(p)
	if G.goto_hub:
		G.goto_hub = false
		if C.manned() < 4: tab = "equipe"
		hub()
	else:
		title()
	if G.args.has("uishots"):
		await _shots()

func _shots() -> void:
	for k in ["titre", "scene", "scene2", "choix", "fin", "generique", "souvenirs", "options", "carte", "equipe", "releve", "perdu", "atelier", "reseau", "labo", "greffes", "armurerie", "ratelier", "niveaux", "nuit", "dilemme"]:
		if k == "scene": _scene(Saga.PROLOGUE.slice(4), hub)
		elif k == "scene2": _scene(Saga.AFTER[4].slice(2), hub)
		elif k == "choix": _last_choice()
		elif k == "fin":
			C.ends = ["voix"]
			C.stars = {"0": [true, true, true], "1": [true, false, true], "2": [true, false, false]}
			_after_end()
		elif k == "generique": _credits(title)
		elif k == "souvenirs":
			C.briefed = [0, 1, 2]
			C.told = [0, 1]
			_memories()
		elif k == "options": options()
		elif k == "releve":
			C.bury("mascaret", "Passagère, Bassin des Pontons")
			C.bury("cormoran", "Le Grand Livre, Quartier des Archives")
			C.enlist("mascaret", 1)
			for x in 5: C._meet()
			tab = "equipe"
			hub()
		elif k == "perdu":
			var keep := [C.to_dict().duplicate(true), G.lumens]
			for q in C.GRAFTS: C.bury(q, "Zénith, Île du Phare")
			C.pool = []
			hub()
			C.from_dict(keep[0])
			G.lumens = keep[1]
		elif k == "ratelier":
			for id in Arms.W: for r in 4: C.stock[Arms.forge(id, r)] = 1
			for q in 3: C.loadout["fanal"][q] = Arms.forge(["crecelle", "foudre", "meridien"][q], q + 1)
			G.lumens += 3000; C.frags += 20
			tab = "armurerie"
			hub()
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/ui_colporteur.png" % G.args.uishots)
			shelf = "ratelier"
			hub()
		elif k == "niveaux":
			for q in C.crew: C.gain(q, 1500)
			C.learn("fanal", C.crew["fanal"].picks[0][0])
			tab = "equipe"
			hub()
		elif k == "dilemme":
			C.pending = 1
			hub()
			C.pending = -1
		elif k != "titre":
			tab = k
			hub()
		await get_tree().create_timer({"scene": 5.0, "scene2": 5.0, "generique": 9.0}.get(k, 0.7)).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/ui_%s.png" % [G.args.uishots, k])
		for q in get_children(): if q is Cine: q.queue_free()
	get_tree().quit()

func _clear(img: String, dim: float) -> void:
	if root: root.queue_free()
	root = Control.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(root)
	var t := TextureRect.new()
	t.texture = G.img(img)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.modulate = Color(dim, dim, dim)
	root.add_child(t)
	Ui.cover(t, get_viewport_rect().size, img)
	get_viewport().size_changed.connect(func(): if is_instance_valid(t): Ui.cover(t, get_viewport_rect().size, img), CONNECT_REFERENCE_COUNTED)

func _box(pos: Vector2, w: float, right := false) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = w
	v.add_theme_constant_override("separation", 12)
	root.add_child(v)
	if right:
		v.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
		v.offset_left = -w - pos.x
		v.offset_right = -pos.x
		v.offset_top = pos.y
	else: v.position = pos
	return v

## Écran titre : l'illustration respire, la pluie tombe, une lanterne vacille.
func title() -> void:
	_clear("keyart", 0.9)
	Sfx.music({"menu": 0.7, "rain": 0.2})
	var bg: TextureRect = root.get_child(0)
	bg.pivot_offset = get_viewport_rect().size * Vector2(0.62, 0.6)
	bg.scale = Vector2.ONE * 1.02
	var tw := bg.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tw.tween_property(bg, "scale", Vector2.ONE * 1.09, 22.0)
	tw.tween_property(bg, "scale", Vector2.ONE * 1.02, 22.0)
	root.add_child(Ui.rain(0.8))
	var sh := ColorRect.new()
	sh.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sh.mouse_filter = MOUSE_FILTER_IGNORE
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/title.gdshader")
	sh.material = gm
	root.add_child(sh)
	var v := _box(Vector2(110, 90), 460)
	var t := Ui.label("HALOGÈNE", 132, Color("ffb547"), 700)
	v.add_child(t)
	var fl := t.create_tween().set_loops()
	for q in [[1.0, 2.6], [0.72, 0.05], [1.0, 0.06], [0.8, 0.05], [1.0, 3.9]]: fl.tween_property(t, "modulate:a", q[0], q[1])
	v.add_child(Ui.label("Port-Sélène, 2091. La lumière appartient au Ténor. Volez-la.", 26, PALE))
	var sp := Control.new()
	sp.custom_minimum_size.y = 60
	v.add_child(sp)
	var b := VBoxContainer.new()
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = 420
	b.add_theme_constant_override("separation", 12)
	v.add_child(b)
	if G.has_save(): b.add_child(Ui.button("Continuer", hub, 26))
	b.add_child(Ui.button("Nouvelle campagne", _new, 26))
	b.add_child(Ui.button("Nuit blanche", _night, 26))
	if not C.told.is_empty() or not C.briefed.is_empty(): b.add_child(Ui.button("Souvenirs", _memories, 26))
	b.add_child(Ui.button("Options", options, 26))
	b.add_child(Ui.button("Générique", _credits.bind(title), 26))
	b.add_child(Ui.button("Quitter", func(): get_tree().quit(), 26))
	if G.has_save():
		var st := "%d / %d missions · %d / 36 lanternes" % [G.done.size(), G.MISSIONS.size(), C.star_total()]
		if G.cycle > 0: st += " · boucle %d" % (G.cycle + 1)
		v.add_child(Ui.label(st, 19, Color(PALE, 0.7)))

func _new() -> void:
	if G.has_save() and not has_meta("sure"):
		set_meta("sure", true)
		var l := Ui.label("Une campagne existe déjà. Cliquez encore sur « Nouvelle campagne » pour l'effacer.", 20, Color("ff8a6a"))
		l.position = Vector2(560, 400)
		root.add_child(l)
		return
	G.reset()
	G.save_game()
	pick = 0
	tab = "carte"
	_scene(Saga.PROLOGUE, hub)

## Joue une scène par-dessus le menu, puis enchaîne.
func _scene(lines: Array, then: Callable, track := "story") -> void:
	if Cine.able(lines).is_empty():
		then.call()
		return
	Cine.play(self, lines, func():
		Sfx.music({"menu": 0.7, "rain": 0.2})
		then.call(), track)

## Scènes de retour pas encore vues. Rend vrai s'il y en a une à jouer.
func _tell() -> bool:
	for i in G.done:
		if i in C.told: continue
		if i == G.MISSIONS.size() - 1:
			_scene(Saga.AFTER[i], _last_choice)
			return true
		_scene(Saga.AFTER[i], func():
			C.told.append(i)
			G.save_game()
			hub())
		return true
	return false

## Le dernier choix, au sommet du Phare.
func _last_choice() -> void:
	_clear(Saga.CHOICE.img, 0.45)
	Sfx.music({"story": 0.7})
	var v := _box(Vector2(110, 200), 900)
	v.add_child(Ui.label("AU SOMMET DU PHARE", 18, Color("5fd6c8"), 700))
	v.add_child(Ui.label(Saga.CHOICE.title, 60, AMB, 700))
	v.add_child(_text(Saga.CHOICE.text, 24, 900))
	for k in ["libre", "emprise"]:
		v.add_child(Ui.button("%s\n%s" % Saga.CHOICE[k], func():
			C.final = k
			var e: String = C.ending()
			if not C.ends.has(e): C.ends.append(e)
			C.told.append(G.MISSIONS.size() - 1)
			G.save_game()
			_scene(Saga.epilogue(e), _credits.bind(_after_end), "story" if e == "emprise" else "dawn"), 24))

func _after_end() -> void:
	_clear("f_" + C.ending(), 0.4)
	Sfx.music({"menu": 0.7, "rain": 0.2})
	var v := _box(Vector2(110, 180), 900)
	v.add_child(Ui.label(C.ENDINGS[C.ending()][0], 60, AMB, 700))
	v.add_child(_text("Campagne terminée. Fins découvertes : %d sur 3. Lanternes : %d sur 36." % [C.ends.size(), C.star_total()], 24, 900))
	v.add_child(Ui.button("Nouvelle boucle\nLa ville retombe dans le noir. Équipe, armes, greffes et lanternes restent. Le Ténor aussi a appris.", _loop_again, 24))
	v.add_child(Ui.button("Rejouer librement\nToutes les missions restent ouvertes, pour les défis et les Nuits blanches.", hub, 24))
	v.add_child(Ui.button("Écran titre", title, 24))

func _loop_again() -> void:
	G.next_cycle()
	pick = 0
	tab = "carte"
	_scene(Saga.PROLOGUE, hub)

func _credits(then: Callable) -> void:
	_clear("keyart", 0.28)
	Sfx.music({"dawn": 0.75})
	root.add_child(Ui.rain(0.5))
	var vs := get_viewport_rect().size
	var names := "\n".join(C.GRAFTS.keys().filter(func(k): return not C.vacant(k)).map(func(k): return "%s, %s" % [C.name_of(C.crew[k].id, k), C.real_of(C.crew[k].id, k)]))
	var l := Ui.label(Saga.CREDITS.trim_prefix("HALOGÈNE\n\n\n") % names, 30, Color("f3ead6"), 400)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(vs.x, 0)
	l.position = Vector2(0, vs.y)
	root.add_child(l)
	var big := Ui.label("HALOGÈNE", 120, AMB, 700)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.size = Vector2(vs.x, 0)
	big.position = Vector2(0, -210)
	l.add_child(big)
	var here := root
	var end := func():
		if is_instance_valid(here) and here == root:
			Sfx.music({"menu": 0.7, "rain": 0.2})
			then.call()
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", -l.get_combined_minimum_size().y - 40, 46.0 if not G.args.has("saga") else 1.0)
	tw.tween_callback(end)
	var b := Ui.button("Passer", end, 20)
	root.add_child(b)
	b.position = Vector2(vs.x - 170, vs.y - 90)

## Revoir les scènes déjà vécues.
func _memories() -> void:
	_clear("p3", 0.35)
	var v := _box(Vector2(110, 80), 520)
	v.add_child(Ui.label("Souvenirs", 60, AMB, 700))
	v.add_child(Ui.button("Écran titre", title, 22))
	v.add_child(Ui.button("Prologue", func(): _scene(Saga.PROLOGUE, _memories), 22))
	for e in C.ends: v.add_child(Ui.button("Fin : " + C.ENDINGS[e][0], func(): _scene(Saga.epilogue(e), _memories, "story" if e == "emprise" else "dawn"), 22))
	var g := GridContainer.new()
	g.columns = 2
	g.position = Vector2(700, 150)
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 10)
	root.add_child(g)
	for i in G.MISSIONS.size():
		for k in 2:
			var seen_: bool = i in ([C.briefed, C.told][k])
			var b := Ui.button("%s · %s" % [G.MISSIONS[i].name, ["départ", "retour"][k]] if seen_ else "…", func(): _scene([Saga.BEFORE, Saga.AFTER][k][i], _memories), 19)
			b.disabled = not seen_
			b.custom_minimum_size.x = 400
			g.add_child(b)

func options() -> void:
	_clear("keyart", 0.4)
	var v := _box(Vector2(110, 80), 620)
	v.add_child(Ui.label("Options", 60, AMB, 700))
	for o in [["Volume général", "volume"], ["Musique", "vol_music"], ["Effets et pluie", "vol_fx"]]:
		v.add_child(Ui.label(o[0], 20, PALE))
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = G.get(o[1])
		s.custom_minimum_size.y = 26
		s.value_changed.connect(func(x):
			G.set(o[1], x)
			G.apply_volume())
		v.add_child(s)
	var q := ["Légère", "Équilibrée", "Maximale (brouillard volumétrique)"]
	v.add_child(Ui.button("Qualité : " + q[G.quality], func():
		G.quality = (G.quality + 1) % 3
		options()))
	v.add_child(Ui.button("Difficulté : " + ("Nuit noire" if G.hard else "Crépuscule"), func():
		G.hard = not G.hard
		options()))
	v.add_child(Ui.button("Tremblements de caméra : " + ("oui" if G.quake else "non"), func():
		G.quake = not G.quake
		options()))
	v.add_child(Ui.button("Braises et cartes en campagne : " + ("oui" if G.embers else "non"), func():
		G.embers = not G.embers
		options()))
	v.add_child(Ui.button("Fenêtre / plein écran", func():
		var fs := DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)))
	v.add_child(Ui.button("Retour", func():
		G.save_game()
		title()))

func hub() -> void:
	if C.is_over():
		_lost()
		return
	if tab != "nuit" and _tell(): return
	if C.pending >= 0:
		_dilemma()
		return
	match tab:
		"reseau": _grid()
		"labo": _lab()
		"greffes": _grafts()
		"armurerie": _armory()
		"atelier": _shop()
		"equipe": _crew()
		"nuit": _vigil()
		_: _map()
	var h := HBoxContainer.new()
	h.position = Vector2(60, 40)
	h.add_theme_constant_override("separation", 14)
	root.add_child(h)
	for q in [["carte", "Carte"], ["equipe", "Équipe"], ["reseau", "Réseau"], ["labo", "Laboratoire"], ["armurerie", "Armurerie"], ["atelier", "Atelier"], ["greffes", "Greffes"], ["nuit", "Nuit blanche"]]:
		var todo: bool = q[0] == "equipe" and C.crew.values().any(func(c): return not c.is_empty() and (c.pts > 0 or not c.picks.is_empty()))
		var tb := Ui.button(q[1] + (" ●" if todo else ""), func():
			tab = q[0]
			slot = []
			hub())
		if tab == q[0]: tb.add_theme_stylebox_override("normal", Ui.sb(Color(0.28, 0.18, 0.05, 0.95), AMB, 10))
		h.add_child(tb)
	h.add_child(Ui.button("Écran titre", title))
	h.add_child(Ui.label("  %d lumens · %d fragments · ◆ %d" % [G.lumens, C.frags, C.star_total()], 24, AMB, 700))

func _map() -> void:
	_clear("map", 0.75)
	var vs := get_viewport_rect().size
	var k := maxf(vs.x / 1536.0, vs.y / 1024.0)
	var org := (vs - Vector2(1536, 1024) * k) / 2
	for i in G.MISSIONS.size():
		var ms: Dictionary = G.MISSIONS[i]
		var ok := i <= G.unlocked
		var b := Ui.button(("✓ " if G.done.has(i) else "") + ms.name + ("\n" + "".join(C.star_of(i).map(func(x): return "◆ " if x else "◇ ")) if ok else ""), func():
			pick = i
			hub(), 20)
		b.disabled = not ok
		if i == pick: b.add_theme_stylebox_override("normal", Ui.sb(Color(0.28, 0.18, 0.05, 0.95), AMB, 10))
		root.add_child(b)
		var p: Vector2 = org + ms.pos * Vector2(1536, 1024) * k
		b.position = Vector2(clampf(p.x - 70, 40, vs.x - 780), clampf(p.y, 130, vs.y - 90))
	var m: Dictionary = G.MISSIONS[pick]
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.035, 0.05, 0.93)
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	bg.offset_left = -600
	var v := _box(Vector2(40, 40), 520, true)
	var t := TextureRect.new()
	t.texture = G.img(m.img)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.custom_minimum_size = Vector2(520, 230)
	v.add_child(t)
	v.add_child(Ui.label(m.act, 16, Color(PALE, 0.6), 700))
	v.add_child(Ui.label(m.name, 46, AMB, 700))
	var hp_: int = C.hope[m.isle]
	v.add_child(Ui.label("%s · espoir %d %%%s" % [m.place, hp_, " · %d volontaires" % C.volunteers(m.isle) if C.volunteers(m.isle) > 0 else (" · rondes doublées" if hp_ < 20 else "")], 20, Color("5fd6c8"), 600))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	var pt := TextureRect.new()
	pt.texture = G.img("npc_director" if pick == G.MISSIONS.size() - 1 else "npc_dispatch")
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.custom_minimum_size = Vector2(110, 110)
	pt.size_flags_vertical = SIZE_SHRINK_BEGIN
	h.add_child(pt)
	var l := Ui.label(C.say(m.brief), 19, PALE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 390
	h.add_child(l)
	for s in m.steps: v.add_child(Ui.label("•  " + s.txt, 20, PALE, 600))
	var gl := VBoxContainer.new()
	gl.add_theme_constant_override("separation", 2)
	v.add_child(gl)
	for n in 3:
		var got: bool = C.star_of(pick)[n]
		gl.add_child(Ui.label(("◆  " if got else "◇  ") + Saga.GOALS[pick][n][0], 18, AMB if got else Color(PALE, 0.7)))
	for q in Saga.TIERS:
		if C.star_total() < q[0]:
			gl.add_child(Ui.label("À %d lanternes : %s" % [q[0], q[2]], 16, Color("5fd6c8")))
			break
	v.add_child(Ui.label("Prime : %d lumens%s" % [m.pay, " (moitié en rejouant)" if G.done.has(pick) else ""], 20, AMB))
	if C.manned() < 4: v.add_child(Ui.label("Équipe incomplète : %d sur 4. Voir l'onglet Équipe." % C.manned(), 19, Color("ff8a6a"), 600))
	var go := Ui.button("Lancer l'opération", func():
		G.current = pick
		var start := func(): get_tree().change_scene_to_file("res://mission.tscn")
		if pick in C.briefed: start.call()
		else:
			C.briefed.append(pick)
			G.save_game()
			Cine.play(self, Saga.BEFORE[pick], start), 28)
	go.disabled = C.manned() == 0
	v.add_child(go)
	if G.done.size() == G.MISSIONS.size(): v.add_child(Ui.button("Nouvelle boucle", _after_end, 20))

func _night() -> void:
	tab = "nuit"
	hub()

## Nuit blanche : trois lieux, records et défis.
func _vigil() -> void:
	_clear("veillee", 0.55)
	var v := _box(Vector2(60, 116), 760)
	v.add_child(Ui.label("Nuit blanche", 58, AMB, 700))
	var l := Ui.label("Les lanternes attirent les Phalènes, par centaines. Tenez dix minutes, jusqu'à l'aube. Ramassez les braises, choisissez vos cartes, faites évoluer vos armes.\nPersonne n'y meurt pour de bon, et vous gardez lumens, fragments, expérience et trouvailles.", 20, PALE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 760
	v.add_child(l)
	for i in G.NIGHTS.size():
		var n: Dictionary = G.NIGHTS[i]
		var ok: bool = n.after == 0 or G.done.has(n.after)
		var b := Ui.button("%s\n%s" % [n.name, ("Record : " + C.night_best(i) + "\n" + n.txt) if ok else "S'ouvre après la mission « %s »" % G.MISSIONS[n.after].name], func():
			G.night = i
			get_tree().change_scene_to_file("res://mission.tscn"), 19)
		b.disabled = not ok or C.manned() == 0
		v.add_child(b)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.035, 0.05, 0.9)
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	bg.offset_left = -520
	var w := _box(Vector2(40, 116), 440, true)
	w.add_child(Ui.label("Défis", 34, AMB, 700))
	for f in C.FEATS:
		var got: bool = C.feats.has(f.id)
		w.add_child(Ui.label("%s  %s" % ["✓" if got else "○", f.txt], 19, Color("5fd6c8") if got else PALE, 600))
		w.add_child(Ui.label("      %d lumens, %d fragments" % [f.lum, f.frag], 15, Color(PALE, 0.55)))

## Équipe : qui tient chaque poste, la relève, et le mémorial.
func _crew() -> void:
	_clear("m2", 0.3)
	var vs := get_viewport_rect().size
	var cw := minf(440, (vs.x - 120) / 4 - 20)
	for i in 4:
		var o: Dictionary = G.OPS[i]
		var v := _box(Vector2(60 + i * (cw + 20), 120), cw)
		v.add_theme_constant_override("separation", 8)
		if C.vacant(o.id):
			v.add_child(Ui.label("Poste vacant", 34, Color("ff8a6a"), 700))
			v.add_child(Ui.label(C.ROLES[o.id], 18, PALE))
			var cost := C.hire_cost()
			v.add_child(Ui.label("Confier le poste · " + ("gratuit" if cost == 0 else "%d lumens" % cost) if not C.pool.is_empty() else "Personne pour prendre la relève", 18, AMB, 600))
			var sc := ScrollContainer.new()
			sc.custom_minimum_size = Vector2(cw, vs.y - 440)
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			v.add_child(sc)
			var ls := VBoxContainer.new()
			ls.size_flags_horizontal = SIZE_EXPAND_FILL
			sc.add_child(ls)
			for id in C.pool:
				var r: Array = C.RECRUITS[id]
				var b := Ui.button("%s · niveau %d\n%s : %s\n%s" % [r[0], C.rolls[str(id)].lv, r[2], r[3], _marks(C.rolls[str(id)])], _change.bind(func(): C.enlist(o.id, id)), 16)
				b.icon = C.face_of(id, o.id)
				b.expand_icon = true
				b.add_theme_constant_override("icon_max_width", 72)
				b.tooltip_text = r[1] + "".join(C.rolls[str(id)].tal.map(func(k): return "\n%s : %s" % [C.TALENTS[k][0], C.TALENTS[k][1]]))
				b.custom_minimum_size = Vector2(cw - 14, 96)
				ls.add_child(b)
			continue
		_sheet(v, o, cw)
	var w := _box(Vector2(60, vs.y - 170), vs.x - 120)
	w.add_theme_constant_override("separation", 6)
	w.add_child(Ui.label("Mémorial", 28, AMB, 700))
	if C.fallen.is_empty(): w.add_child(_text("Personne, pour l'instant. Une personne laissée à terre 45 secondes meurt pour de bon, avec ses greffes et ses armes.", 18, vs.x - 120))
	else: w.add_child(_text("   ·   ".join(C.fallen.map(func(f): return "%s (%s), %s, %d sortie%s" % [C.name_of(f.id, f.kind), C.real_of(f.id, f.kind), f.at, f.runs, "s" if f.runs > 1 else ""])), 17, vs.x - 120))
	w.add_child(Ui.label("En réserve : %d · chaque victoire amène une recrue, jusqu'à douze en tout" % C.pool.size(), 17, Color("5fd6c8")))

func _marks(q: Dictionary) -> String:
	var a := []
	for i in 4: a.append("%s %d" % [C.ATTR[i].name.left(3), q.at[i]])
	return " · ".join(a)

## Fiche d'une personne : niveau, attributs, talents à choisir.
func _sheet(v: VBoxContainer, o: Dictionary, cw: float) -> void:
	var q: Dictionary = C.crew[o.id]
	v.add_theme_constant_override("separation", 5)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var t := TextureRect.new()
	t.texture = C.face_of(q.id, o.id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.custom_minimum_size = Vector2(150, 150)
	h.add_child(t)
	var n := VBoxContainer.new()
	h.add_child(n)
	n.add_child(Ui.label(C.who(o.id).to_upper(), 30, o.col, 700))
	n.add_child(_text(C.real_of(q.id, o.id) + "\n" + C.ROLES[o.id], 15, cw - 170))
	n.add_child(Ui.label("Niveau %d · %d sortie%s" % [q.lv, q.runs, "s" if q.runs > 1 else ""], 19, AMB, 700))
	var b := ProgressBar.new()
	b.max_value = C.need(q.lv)
	b.value = q.xp if q.lv < C.LV_MAX else C.need(q.lv)
	b.show_percentage = false
	b.custom_minimum_size = Vector2(cw, 10)
	b.tooltip_text = "Niveau maximal" if q.lv >= C.LV_MAX else "%d / %d points d'expérience" % [q.xp, C.need(q.lv)]
	b.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.6)))
	b.add_theme_stylebox_override("fill", _flat(o.col))
	v.add_child(b)
	if q.id >= 0: v.add_child(_text("%s : %s" % [C.RECRUITS[q.id][2], C.RECRUITS[q.id][3]], 15, cw, Color("5fd6c8")))
	if C.wounded.has(o.id): v.add_child(_text("Blessure : vitalité réduite à la prochaine sortie", 15, cw, Color("ff8a6a")))
	v.add_child(Ui.label("%d point%s à répartir" % [q.pts, "s" if q.pts > 1 else ""] if q.pts > 0 else "Attributs", 18, AMB if q.pts > 0 else Color(PALE, 0.7), 600))
	for i in 4:
		var r := HBoxContainer.new()
		r.tooltip_text = "Par point : " + C.ATTR[i].fx
		r.mouse_filter = MOUSE_FILTER_STOP
		v.add_child(r)
		var l := Ui.label(C.ATTR[i].name, 18, PALE)
		l.custom_minimum_size.x = 92
		r.add_child(l)
		var x := Ui.label("●".repeat(mini(q.at[i], 14)), 13, o.col)
		x.custom_minimum_size.x = cw - 92 - 88
		x.size_flags_vertical = SIZE_SHRINK_CENTER
		r.add_child(x)
		var d := Ui.label(str(q.at[i]), 19, PALE, 700)
		d.custom_minimum_size.x = 32
		r.add_child(d)
		var up := Ui.button("+", _change.bind(C.raise_attr.bind(o.id, i)), 15)
		for k in ["normal", "hover", "pressed", "disabled"]:
			var sb: StyleBoxFlat = up.get_theme_stylebox(k).duplicate()
			sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 2; sb.content_margin_bottom = 2
			up.add_theme_stylebox_override(k, sb)
		up.tooltip_text = C.ATTR[i].fx
		up.modulate.a = 1.0 if q.pts > 0 else 0.0
		up.disabled = q.pts <= 0
		r.add_child(up)
	for k in q.tal: v.add_child(_text("%s : %s" % [C.TALENTS[k][0], C.TALENTS[k][1]], 15, cw, Color("ffb648")))
	if not q.picks.is_empty():
		v.add_child(Ui.label("Un talent à choisir", 18, AMB, 700))
		for k in q.picks[0]:
			var c := Ui.button("%s\n%s" % [C.TALENTS[k][0], C.TALENTS[k][1]], _change.bind(C.learn.bind(o.id, k)), 15)
			c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c.custom_minimum_size.x = cw
			v.add_child(c)

func _flat(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	return s

func _lost() -> void:
	_clear("keyart", 0.18)
	var v := _box(Vector2(110, 130), 1100)
	v.add_child(Ui.label("Plus personne sur le quai", 60, Color("ff8a6a"), 700))
	v.add_child(_text("Il n'y a plus de passeurs, et plus personne pour prendre une lanterne. Marraine laisse la radio ouverte toute la nuit. Au matin, le Ténor envoie une facture.", 24, 1100))
	for f in C.fallen: v.add_child(Ui.label("%s · %s · %s" % [C.name_of(f.id, f.kind), C.real_of(f.id, f.kind), f.at], 18, PALE))
	v.add_child(Ui.button("Nouvelle campagne", func():
		G.reset()
		G.save_game()
		pick = 0
		tab = "carte"
		hub(), 26))
	v.add_child(Ui.button("Écran titre", title, 26))

func _shop() -> void:
	_clear("m1", 0.35)
	var vs := get_viewport_rect().size
	var cw := minf(440, (vs.x - 120) / 4 - 20)
	for i in 4:
		var o: Dictionary = G.OPS[i]
		var v := _box(Vector2(60 + i * (cw + 20), 130), cw)
		v.add_theme_constant_override("separation", 7)
		var t := TextureRect.new()
		t.texture = G.img("op_" + o.id) if C.vacant(o.id) else C.face_of(C.crew[o.id].id, o.id)
		if C.vacant(o.id): t.modulate = Color(0.25, 0.25, 0.3)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.custom_minimum_size = Vector2(cw, cw * 0.78)
		v.add_child(t)
		v.add_child(Ui.label("Poste vacant" if C.vacant(o.id) else C.who(o.id).to_upper(), 34, o.col, 700))
		v.add_child(Ui.label(("" if C.vacant(o.id) else C.real_of(C.crew[o.id].id, o.id)) + "\n" + C.ROLES[o.id], 18, PALE))
		var l := Ui.label(o.abil + " : " + o.desc, 17, Color(PALE, 0.8))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(cw, 78)
		v.add_child(l)
		for k in 3:
			var lv: int = G.ups[o.id][k]
			var cost: int = COST(lv)
			var tr: Dictionary = G.TRACKS[k]
			var b := Ui.button("%s  %s\n%s" % [tr.name, "●".repeat(lv) + "○".repeat(3 - lv), "Au maximum" if lv >= 3 else "%s · %d lumens" % [tr.fx, cost]], func():
				G.lumens -= cost
				G.ups[o.id][k] += 1
				G.save_game()
				Sfx.ui("confirm")
				hub(), 18)
			b.disabled = lv >= 3 or G.lumens < cost
			v.add_child(b)

func COST(lv: int) -> int:
	return G.COSTS[mini(lv, 2)]

func _text(t: String, sz: int, w: float, col := PALE) -> Label:
	var l := Ui.label(t, sz, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l

func _change(f: Callable) -> void:
	f.call()
	G.save_game()
	hub()

func _grid() -> void:
	_clear("map", 0.3)
	var v := _box(Vector2(60, 130), 1000)
	v.add_child(Ui.label("Réseau", 46, AMB, 700))
	v.add_child(_text("Vos dérivations rapportent %d mégawatts. Donnez-les aux îles pour nourrir l'espoir, ou gardez-les : chaque mégawatt libre est vendu 60 lumens après une opération.\nÀ partir de 60 %% d'espoir, des volontaires vous rejoignent. Sous 20 %%, le Ténor double ses rondes." % C.megawatts(), 19, 1000))
	v.add_child(Ui.label("Libres : %d MW · vente prévue : %d lumens" % [C.spare(), C.spare() * 60], 24, Color("5fd6c8"), 700))
	for i in 5:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 18)
		v.add_child(h)
		var n := Ui.label(C.ISLES[i], 24, PALE, 600)
		n.custom_minimum_size.x = 270
		h.add_child(n)
		var b := ProgressBar.new()
		b.value = C.hope[i]
		b.custom_minimum_size = Vector2(300, 30)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.add_theme_stylebox_override("background", Ui.sb(Color(0, 0, 0, 0.6), PALE, 0))
		b.add_theme_stylebox_override("fill", Ui.sb(Color("8a5a1c") if C.hope[i] >= 20 else Color("8a2a1c"), AMB, 0))
		h.add_child(b)
		var less := Ui.button("−", _change.bind(func(): C.power[i] -= 1), 24)
		less.disabled = C.power[i] <= 0
		h.add_child(less)
		var p := Ui.label("%d MW" % C.power[i], 24, AMB, 700)
		p.custom_minimum_size.x = 80
		h.add_child(p)
		var more := Ui.button("+", _change.bind(func(): C.power[i] += 1), 24)
		more.disabled = C.spare() <= 0 or C.power[i] >= 4
		h.add_child(more)
		var dl: int = (C.power[i] - 1) * 6 - (2 if C.power[i] < 2 else 0)
		h.add_child(Ui.label("%+d par opération" % dl, 18, Color(PALE, 0.7)))
	var j := _box(Vector2(60, 130), 560, true)
	j.add_child(Ui.label("Journal", 34, AMB, 700))
	if C.journal.is_empty(): j.add_child(_text("Rien encore. La ville retient son souffle.", 19, 560))
	for t in C.journal: j.add_child(_text("•  " + t, 18, 560))
	j.add_child(_text("Ralliés de plein gré : %d\nTraces d'Emprise : %d" % [C.call_score, C.grip_score], 20, 560, Color("5fd6c8")))

func _lab() -> void:
	_clear("m4", 0.3)
	var v := _box(Vector2(60, 130), 1100)
	v.add_child(Ui.label("Laboratoire", 46, AMB, 700))
	v.add_child(_text("Ilse et ses ingénieurs démontent ce que vous rapportez. Les fragments tombent des Veilleurs et des coffres ; chaque ingénieur rallié en mission accélère les travaux.\nIngénieurs : %d · avance de %d par opération" % [C.engineers, 2 + C.engineers], 19, 1100))
	if C.project != "":
		v.add_child(Ui.label("En cours : %s (%d / %d)" % [C.proj(C.project).name, C.work, C.proj(C.project).work], 24, Color("5fd6c8"), 700))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 14)
	v.add_child(g)
	for p in C.PROJECTS:
		var own: bool = C.tech.has(p.id)
		var b := Ui.button("%s%s\n%s\n%s" % ["✓ " if own else "", p.name, p.desc, "Acquis" if own else ("En cours" if C.project == p.id else "%d fragments · %d de travail" % [p.frag, p.work])], _change.bind(func():
			C.frags -= p.frag
			C.project = p.id
			C.work = 0), 19)
		b.custom_minimum_size = Vector2(620, 108)
		b.disabled = own or C.project != "" or C.frags < p.frag
		g.add_child(b)

func _grafts() -> void:
	_clear("m1", 0.3)
	var vs := get_viewport_rect().size
	var cw := minf(440, (vs.x - 120) / 4 - 20)
	for i in 4:
		var o: Dictionary = G.OPS[i]
		var v := _box(Vector2(60 + i * (cw + 20), 130), cw)
		v.add_theme_constant_override("separation", 9)
		v.add_child(Ui.label("Poste vacant" if C.vacant(o.id) else C.who(o.id).to_upper(), 34, o.col, 700))
		v.add_child(Ui.label("Blessure : vitalité réduite à la prochaine sortie" if C.wounded.has(o.id) else "Une greffe est définitive et exclut l'autre.", 16, Color("ff8a6a") if C.wounded.has(o.id) else Color(PALE, 0.7)))
		for t in 2:
			var cost: int = C.GRAFT_COST[t]
			v.add_child(Ui.label("Palier %d · %d lumens" % [t + 1, cost], 20, AMB, 600))
			for c in 2:
				var gr: Array = C.GRAFTS[o.id][t][c]
				var cur: int = C.grafts[o.id][t]
				var b := Ui.button("%s%s\n%s" % ["✓ " if cur == c else "", gr[0], gr[1]], _change.bind(func():
					G.lumens -= cost
					C.grafts[o.id][t] = c), 18)
				b.disabled = C.vacant(o.id) or cur >= 0 or G.lumens < cost or (t == 1 and C.grafts[o.id][0] < 0)
				v.add_child(b)
		v.add_child(Ui.label("Gadget emporté", 20, AMB, 600))
		var av: Array = C.gadgets()
		v.add_child(Ui.button(C.GADGETS[C.gear[o.id]] + ("  ▸" if av.size() > 1 else ""), _change.bind(func():
			C.gear[o.id] = av[(av.find(C.gear[o.id]) + 1) % av.size()]), 20))

var shelf := "boutique"      # boutique ou ratelier
var slot := []               # case de paquetage en cours de choix [passeur, case]

func _armory() -> void:
	_clear("m3", 0.3)
	var vs := get_viewport_rect().size
	var lw := vs.x * 0.56
	var v := _box(Vector2(60, 112), lw)
	v.add_theme_constant_override("separation", 10)
	var n := 0
	for k in C.stock: n += C.stock[k]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for q in [["boutique", "Boutique"], ["ratelier", "Râtelier (%d)" % n]]:
		var b := Ui.button(q[1], func():
			shelf = q[0]
			slot = []
			hub(), 24)
		if shelf == q[0]: b.add_theme_stylebox_override("normal", Ui.sb(Color(0.28, 0.18, 0.05, 0.95), AMB, 10))
		h.add_child(b)
	if shelf == "boutique": _shelf_shop(v, lw)
	else: _shelf_rack(v, lw, vs)
	var ew := vs.x - lw - 170
	var e := _box(Vector2(50, 112), ew, true)
	e.add_child(Ui.label("Paquetages", 36, AMB, 700))
	e.add_child(_text("Cliquez sur une case, puis sur une arme du râtelier. Qui tombe perd les siennes ; les munitions tirées sont facturées au retour.", 16, ew))
	for i in 4:
		var o: Dictionary = G.OPS[i]
		e.add_child(Ui.label("%s · %s" % ["Poste vacant" if C.vacant(o.id) else C.who(o.id).to_upper(), Arms.SIG[o.id]], 20, o.col, 700))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		e.add_child(r)
		for j in Arms.SLOTS:
			var key: String = C.loadout[o.id][j]
			var b := Ui.button(Arms.of(key).name if key != "" else "Libre", func():
				shelf = "ratelier"
				slot = [o.id, j]
				hub(), 14)
			b.custom_minimum_size = Vector2((ew - 20) / 3, 112)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.disabled = C.vacant(o.id)
			if slot == [o.id, j]: b.add_theme_stylebox_override("normal", Ui.sb(Color(0.28, 0.18, 0.05, 0.95), AMB, 10))
			if key != "":
				b.icon = _atlas(Arms.of(key).icon)
				b.expand_icon = true
				b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
				b.add_theme_color_override("font_color", Arms.tint(key))
				b.tooltip_text = _about(key)
			r.add_child(b)

func _about(key: String) -> String:
	var w := Arms.of(key)
	return "%s · %s\n%s%s\n%s" % [w.name, Arms.TIER[Arms.tier(key)], Arms.line(w), "".join(Arms.perks(key).map(func(p): return "\n" + p)), w.desc]

func _shelf_shop(v: VBoxContainer, lw: float) -> void:
	v.add_child(Ui.label("Colporteur · trois pièces modifiées, renouvelées après chaque victoire", 18, AMB, 600))
	var of := HBoxContainer.new()
	of.add_theme_constant_override("separation", 10)
	v.add_child(of)
	for key in C.offer:
		var b := Ui.button("%s\n%s\n%d lumens" % [Arms.of(key).name, "\n".join(Arms.perks(key)), Arms.price(key)], _change.bind(func():
			G.lumens -= Arms.price(key)
			C.offer.erase(key)
			C.stock[key] = C.stock.get(key, 0) + 1), 15)
		b.icon = _atlas(Arms.of(key).icon)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 58)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2((lw - 20) / 3, 128)
		b.add_theme_color_override("font_color", Arms.tint(key))
		b.tooltip_text = _about(key)
		b.disabled = G.lumens < Arms.price(key)
		of.add_child(b)
	if C.offer.is_empty(): of.add_child(Ui.label("Tout est vendu. Il repassera.", 17, Color(PALE, 0.7)))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for id in Arms.W:
		var w: Dictionary = Arms.W[id]
		var sale := Arms.on_sale(id)
		var c := HBoxContainer.new()
		g.add_child(c)
		c.add_child(_icon(w.icon, 84))
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 2)
		c.add_child(t)
		t.add_child(Ui.label(w.name, 20, AMB if sale else Color(PALE, 0.5), 700))
		t.add_child(_text(w.desc, 14, lw / 2 - 110))
		t.add_child(Ui.label(Arms.line(w), 13, Color(PALE, 0.65)))
		var buy := Ui.button("Acheter · %d" % w.price if sale else "Après %d mission%s, ou sur un ennemi" % [w.after, "s" if w.after > 1 else ""], _change.bind(func():
			G.lumens -= w.price
			C.stock[id] = C.stock.get(id, 0) + 1), 15)
		buy.disabled = not sale or G.lumens < w.price
		t.add_child(buy)

func _shelf_rack(v: VBoxContainer, lw: float, vs: Vector2) -> void:
	if slot.is_empty():
		v.add_child(_text("Refondre retire au sort les propriétés d'une pièce, sans changer sa rareté. Démonter la change en fragments.", 17, lw))
	else:
		var cur: String = C.loadout[slot[0]][slot[1]]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		v.add_child(h)
		h.add_child(Ui.label("Case %d de %s" % [slot[1] + 1, C.who(slot[0])], 20, AMB, 700))
		if cur != "":
			h.add_child(Ui.label(Arms.of(cur).name, 18, Arms.tint(cur), 600))
			h.add_child(Ui.button("Remettre au râtelier", _change.bind(_equip.bind("")), 15))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(lw, vs.y - 260)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var ls := VBoxContainer.new()
	ls.add_theme_constant_override("separation", 10)
	sc.add_child(ls)
	var keys: Array = C.stock.keys().filter(func(k): return C.stock[k] > 0)
	keys.sort_custom(func(a, b): return Arms.price(a) > Arms.price(b) if Arms.tier(a) == Arms.tier(b) else Arms.tier(a) > Arms.tier(b))
	if keys.is_empty(): ls.add_child(_text("Râtelier vide. Achetez une arme, ou ramenez-en une du terrain : elle reste dans le paquetage de qui l'a prise.", 18, lw))
	for key in keys:
		var w := Arms.of(key)
		var r := Arms.tier(key)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		ls.add_child(h)
		h.add_child(_icon(w.icon, 72))
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 1)
		t.custom_minimum_size.x = lw - 470
		h.add_child(t)
		t.add_child(Ui.label(w.name + (" × %d" % C.stock[key] if C.stock[key] > 1 else ""), 20, Arms.tint(key), 700))
		t.add_child(_text(Arms.TIER[r] + " · " + Arms.line(w), 14, lw - 470, Color(PALE, 0.7)))
		if r > 0: t.add_child(_text(" · ".join(Arms.perks(key)), 15, lw - 470, Color("ffd08a")))
		var acts := []
		if not slot.is_empty(): acts.append(["Équiper", _equip.bind(key), C.loadout[slot[0]].has(key), "Mettre dans la case choisie"])
		else:
			acts.append(["Vendre · %d" % Arms.resale(key), func():
				G.lumens += Arms.resale(key)
				C.stock[key] -= 1
				if C.stock[key] <= 0: C.stock.erase(key), false, ""])
			if r > 0:
				acts.append(["Refondre · %d" % C.RECAST[r], C.recast.bind(key), C.frags < C.RECAST[r], "%d fragments : nouvelles propriétés au hasard" % C.RECAST[r]])
				acts.append(["Démonter · +%d" % [0, 1, 3, 7][r], C.scrap.bind(key), false, "Rend %d fragment%s" % [[0, 1, 3, 7][r], "s" if r > 1 else ""]])
		for q in acts:
			var b := Ui.button(q[0], _change.bind(q[1]), 14)
			for k in ["normal", "hover", "pressed", "disabled"]:
				var sb: StyleBoxFlat = b.get_theme_stylebox(k).duplicate()
				sb.content_margin_left = 10; sb.content_margin_right = 8
				b.add_theme_stylebox_override(k, sb)
			b.size_flags_vertical = SIZE_SHRINK_CENTER
			b.disabled = q[2]
			b.tooltip_text = q[3]
			h.add_child(b)

## Place une arme du râtelier dans la case choisie ; l'ancienne retourne au râtelier. Vide : on range seulement.
func _equip(key: String) -> void:
	var old: String = C.loadout[slot[0]][slot[1]]
	if old != "": C.stock[old] = C.stock.get(old, 0) + 1
	C.loadout[slot[0]][slot[1]] = key
	if key != "":
		C.stock[key] -= 1
		if C.stock[key] <= 0: C.stock.erase(key)
	slot = []

func _atlas(i: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/spr/arms.png")
	a.region = Arms.icon_rect(i)
	return a

func _icon(i: int, sz: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _atlas(i)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(sz, sz)
	t.modulate = Color(1.7, 1.7, 1.7)
	return t

func _dilemma() -> void:
	_clear("keyart", 0.3)
	var e: Dictionary = C.EVENTS[C.pending]
	var v := _box(Vector2(110, 170), 900)
	v.add_child(Ui.label("À LA CACHETTE", 18, Color("5fd6c8"), 700))
	v.add_child(Ui.label(e.title, 60, AMB, 700))
	v.add_child(_text(C.say(e.text), 24, 900))
	for k in ["a", "b"]:
		var fx := []
		for q in e[k][1]:
			fx.append("%+d %s" % [e[k][1][q], {"lumens": "lumens", "frag": "fragments", "hope": "d'espoir partout", "grip": "à l'Emprise", "call": "à l'Appel"}[q]])
		v.add_child(Ui.button("%s\n%s" % [e[k][0], ", ".join(fx)], func():
			var out: String = C.choose(k)
			_clear("keyart", 0.3)
			var w := _box(Vector2(110, 220), 900)
			w.add_child(_text(out, 28, 900))
			w.add_child(Ui.button("Continuer", hub, 26)), 24))
