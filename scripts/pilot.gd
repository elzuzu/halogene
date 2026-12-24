class_name Pilot
extends Node
## Joue toute la campagne en pressant les vrais boutons : -- --saga=libre|emprise|braise [--dur] [--stop=N] [--speed=7]
## Sert à prouver que le jeu va du titre au générique, sauvegarde comprise.

var wait := 0.6
var idle := 0.0
var tries := {}
var last := -1
var spent := -1

func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS

func _press(t: String) -> bool:
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.text.begins_with(t) and not b.is_queued_for_deletion():
			b.pressed.emit()
			return true
	return false

func _seen(t: String) -> bool:
	return get_tree().root.find_children("*", "Button", true, false).any(func(b): return b.is_visible_in_tree() and b.text == t)

func _process(d: float) -> void:
	d /= maxf(Engine.time_scale, 0.01)
	wait -= d
	if G.args.has("dur"): G.hard = true
	if wait > 0.0: return
	wait = 0.25
	var sc := get_tree().current_scene
	if sc == null or sc is Mission: 
		idle = 0.0
		return
	Engine.time_scale = 1.0
	if sc.get_children().any(func(q): return q is Cine): return
	idle += 0.25
	if idle > 20.0:
		print("SAGA BLOQUÉE : ", get_tree().root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text))
		get_tree().quit(4)
		return
	if G.done.size() >= int(G.args.get("stop", "99")):
		print("SAGA arrêt demandé, %d missions" % G.done.size())
		get_tree().quit(0)
		return
	# Du plus précis au plus général.
	if _press("Éteindre le Phare" if G.args.saga != "emprise" else "Garder le Phare"): return
	for e in C.EVENTS.values():
		if _press(e["b" if G.args.saga == "libre" else "a"][0]):
			print("SAGA dilemme : ", e.title)
			idle = 0.0
			return
	if _seen("Passer"): return      # générique
	var fin: String = C.ENDINGS[C.ending()][0]
	if _press("Nouvelle boucle\n"):
		print("SAGA FIN « %s » lanternes=%d morts=%d lumens=%d reprises=%s espoir=%s dur=%s" % [fin, C.star_total(), C.fallen.size(), G.lumens, tries, C.hope, G.hard])
		G.args.stop = "1"
		return
	if _press("Continuer"): return
	if C.is_over():
		print("SAGA équipe anéantie, campagne perdue : écran de fin affiché=%s, missions faites=%d" % [_seen("Nouvelle campagne"), G.done.size()])
		get_tree().quit(6)
		return
	if not G.has_save() and _press("Nouvelle campagne"):
		print("SAGA nouvelle campagne")
		return
	if sc.tab == "carte" or sc.tab == "equipe":
		_spend()
		var next: int = mini(G.done.size(), G.MISSIONS.size() - 1)
		for i in G.MISSIONS.size(): if not G.done.has(i): next = i; break
		if sc.pick != next or sc.tab != "carte":
			sc.pick = next
			sc.tab = "carte"
			sc.hub()
			return
		tries[next + 1] = tries.get(next + 1, 0) + 1
		if tries[next + 1] > 6:
			print("SAGA ÉCHEC : mission %d perdue six fois" % (next + 1))
			get_tree().quit(5)
			return
		idle = 0.0
		if not _press("Lancer l'opération"): print("SAGA : lancement impossible")

## Dépenses raisonnables d'un joueur moyen : relève, fiches, talents, atelier, laboratoire.
func _spend() -> void:
	# braise : le joueur coupe le courant des îles, l'espoir s'y éteint.
	if G.args.saga == "braise": for i in 5: C.power[i] = 0
	for k in C.GRAFTS: if C.vacant(k) and not C.pool.is_empty(): C.enlist(k, C.pool[0])
	for k in C.crew:
		if C.vacant(k): continue
		var n := 0
		while C.crew[k].pts > 0 and n < 40:
			C.raise_attr(k, n % 4)
			n += 1
		while not C.crew[k].picks.is_empty() and n < 60:
			C.learn(k, C.crew[k].picks[0][0])
			n += 1
	for lv in 3:
		for t in [1, 0, 2]:
			for k in G.ups:
				if G.ups[k][t] == lv and G.lumens >= G.COSTS[lv] + 260:
					G.lumens -= G.COSTS[lv]
					G.ups[k][t] += 1
	if C.project == "":
		for p in C.PROJECTS:
			if not C.tech.has(p.id) and C.frags >= p.frag:
				C.frags -= p.frag
				C.project = p.id
				break
	G.save_game()
