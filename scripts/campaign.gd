extends Node
## Couche stratégique : réseau électrique, laboratoire, greffes, gadgets, dilemmes et fins.

const ISLES := ["Quai des Brumes", "Bassin des Pontons", "Les Archives", "La Marémotrice", "Île du Phare"]

const PROJECTS := [
	{"id": "portevoix", "name": "Porte-voix", "frag": 3, "work": 2, "desc": "L'Appel porte à 10 m au lieu de 7."},
	{"id": "prisme", "name": "Mine-prisme", "frag": 4, "work": 2, "gadget": true, "desc": "Gadget : éclate au passage d'un Veilleur, épargne les vôtres."},
	{"id": "nuit", "name": "Grenade de nuit", "frag": 4, "work": 2, "gadget": true, "desc": "Gadget : éteint toute lumière sur 9 m pendant 14 s."},
	{"id": "luciole", "name": "Luciole", "frag": 7, "work": 4, "gadget": true, "desc": "Gadget : drone allié qui garde une position 35 s."},
	{"id": "ancre", "name": "Ancre neurale", "frag": 6, "work": 3, "desc": "L'Emprise dure 75 s au lieu de 40."},
	{"id": "trousse", "name": "Trousses scellées", "frag": 4, "work": 2, "desc": "Une trousse de soin de plus par passeur."},
	{"id": "coque", "name": "Coque furtive", "frag": 5, "work": 3, "desc": "Navettes plus rapides, équipage mieux protégé."},
	{"id": "rempart", "name": "Barricades lestées", "frag": 5, "work": 3, "desc": "Une barricade demande deux voix au lieu de quatre."},
]
const GADGETS := {"fumee": "Voile de brume", "prisme": "Mine-prisme", "nuit": "Grenade de nuit", "luciole": "Luciole"}

## Deux paliers de greffes par passeur ; à chaque palier, un seul des deux choix.
const GRAFT_COST := [350, 800]
const GRAFTS := {
	"fanal": [[["Voix de cuivre", "L'Appel convainc 50 % plus vite", {"voice": 1.5}], ["Poignet stable", "+12 % de précision", {"acc": 0.12}]],
		[["Cœur-pile", "Capacité 30 % moins chère", {"cost": 0.7}], ["Pas de brume", "Repérée 25 % moins vite", {"hide": 0.75}]]],
	"mascaret": [[["Vérins longs", "+20 % de vitesse", {"speed": 1.2}], ["Plaque dorsale", "+25 % de vitalité", {"hp": 1.25}]],
		[["Ancrage", "Saturation 40 % plus lente", {"sat": 0.6}], ["Gueule large", "+25 % de portée", {"range": 1.25}]]],
	"vingtdeux": [[["Doigts-clés", "Machines 50 % plus rapides", {"job": 1.5}], ["Réflexes câblés", "+20 % de cadence", {"rate": 1.2}]],
		[["Boucle fantôme", "Emprise 35 % moins chère", {"grip": 0.65}], ["Condensateur", "Capacité 30 % moins chère", {"cost": 0.7}]]],
	"cormoran": [[["Œil de nuit", "+20 % de portée", {"range": 1.2}], ["Plumes sourdes", "Repéré 25 % moins vite", {"hide": 0.75}]],
		[["Souffle lent", "Saturation 40 % plus lente", {"sat": 0.6}], ["Pointe froide", "+25 % de dégâts", {"dmg": 1.25}]]],
}

## Dilemmes joués à la cachette après certaines missions (clé : indice de mission terminée).
const EVENTS := {
	1: {"title": "Le prix d'Ilse", "text": "Ilse pose sur la table une clé gravée : elle ouvre n'importe quelle puce neurale du Ténor. « Je l'ai conçue pour soigner des migraines. Ils s'en servent pour faire obéir. À vous de voir ce que vous en ferez. »",
		"a": ["L'étudier de près", {"grip": 3, "frag": 5}, "Vous démontez la clé. Marraine quitte la pièce sans un mot."],
		"b": ["Publier ses plans", {"hope": 10}, "Au matin, des milliers d'habitants savent enfin d'où viennent leurs trous de mémoire."]},
	3: {"title": "Dettes effacées", "text": "Les cylindres du Grand Livre contiennent aussi les noms de ceux qui ont dénoncé leurs voisins contre une heure de courant. La liste est longue.",
		"a": ["Les faire chanter", {"lumens": 500, "grip": 2}, "L'argent arrive vite. Les regards se détournent plus vite encore."],
		"b": ["Brûler la liste", {"hope": 8, "call": 2}, "« On a tous eu froid », dit {mascaret} en regardant les noms noircir."]},
	7: {"title": "Ceux d'en face", "text": "Un des déserteurs, Anselme, propose de retourner sa caserne. Il lui faut soit des vivres pour les familles, soit la clé d'Ilse.",
		"a": ["Lui donner la clé", {"grip": 4, "frag": 8}, "La caserne se rend dans un silence parfait. Personne ne cligne des yeux."],
		"b": ["Envoyer les vivres", {"lumens": -300, "hope": 12, "call": 3}, "Trois jours plus tard, quarante uniformes flottent dans le canal. Vides."]},
	9: {"title": "Sous les gravats", "text": "Les antennes sont tombées, et un pan de façade avec elles. Trente familles dorment dans la gare. Dans les décombres, {vingtdeux} a trouvé le cœur d'un émetteur, intact.",
		"a": ["Garder l'émetteur", {"grip": 2, "frag": 7}, "Il chauffe doucement dans sa caisse. Certains soirs, on jurerait qu'il murmure."],
		"b": ["Reloger les familles", {"lumens": -400, "hope": 10, "call": 3}, "{mascaret} porte les matelas deux par deux. Personne n'ose lui dire de ralentir."]},
	10: {"title": "Dernière veille", "text": "La voix de la directrice du Ténor, Aurèle Sauvange, emplit la radio. « Vous rallumez, ils se battent pour la prise. J'éteins, ils dorment. Laissez-moi le Phare et gardez vos îles. »",
		"a": ["Garder la ligne ouverte", {"grip": 3, "lumens": 600}, "Vous notez ses fréquences. Elles pourraient servir, une fois le Phare à vous."],
		"b": ["Couper la radio", {"hope": 10, "call": 3}, "Marraine arrache le fil. « Voilà. On s'entend mieux. »"]},
}

const ENDINGS := {
	"voix": ["Port-Sélène se rallume", "Le Phare s'éteint. Une seconde de nuit complète, puis chaque fenêtre s'allume, île après île.\nLe réseau n'a plus de propriétaire : il a des tours de garde, des disputes et des repas partagés.\nMarraine éteint sa radio. Pour la première fois, elle n'en a plus besoin."],
	"emprise": ["Le calme", "Le Phare change de main, pas de fréquence. La clé d'Ilse parle désormais à toute la ville, d'une voix douce : la vôtre.\nPlus personne n'a froid. Plus personne n'élève la voix.\nMarraine a laissé son casque sur la table, et la porte ouverte."],
	"braise": ["Une lumière qui vacille", "Le Phare tombe, mais les îles n'attendaient plus rien. Certaines s'allument, d'autres gardent leurs volets clos.\nIl faudra des années pour que les gens reviennent aux fenêtres.\n{fanal} raccroche sa lanterne au quai, et la laisse allumée, au cas où."],
}

## Équipe d'origine et relève. Une personne tombée ne revient pas ; la relève est limitée à ces douze noms.
const ORIGIN := {"fanal": "Fanal", "mascaret": "Mascaret", "vingtdeux": "Vingt-Deux", "cormoran": "Cormoran"}
const ROLES := {"fanal": "Commandement · carabine à arc", "mascaret": "Rempart · tromblon", "vingtdeux": "Électricité · riveteuse", "cormoran": "Longue portée · harpon"}
const RECRUITS := [
	["Bruine", "Nadia Ferhat", "Sang lent", "saturation 25 % plus lente", {"sat": 0.75}],
	["Tison", "Colm Adair", "Pied léger", "+10 % de vitesse", {"speed": 1.1}],
	["Grand-Voile", "Odile Kermadec", "Main sûre", "+6 % de précision", {"acc": 0.06}],
	["Enclume", "Viktor Hradek", "Carrure", "+20 % de vitalité", {"hp": 1.2}],
	["Sirocco", "Amadou Sissé", "Longue foulée", "+10 % de vitesse", {"speed": 1.1}],
	["Ressac", "Ingrid Solheim", "Vue perçante", "+10 % de portée", {"range": 1.1}],
	["Mercure", "Sacha Lindqvist", "Doigts vifs", "machines 40 % plus rapides", {"job": 1.4}],
	["Cabestan", "Teodora Ilieva", "Dos solide", "+20 % de vitalité", {"hp": 1.2}],
	["Feu-Follet", "Lazare Mirek", "Pas de chat", "vu 20 % moins vite", {"hide": 0.8}],
	["Galène", "Arjun Mehta", "Courant propre", "capacité 15 % moins chère", {"cost": 0.85}],
	["Mouette", "Lin Baird", "Réflexes", "+12 % de cadence", {"rate": 1.12}],
	["Baliste", "Rangi Teohaere", "Coup lourd", "+12 % de dégâts", {"dmg": 1.12}],
]
const HIRE := 250

## Fiche de personnage. 5 est la valeur neutre ; chaque point au-dessus ou en dessous compte.
const ATTR := [
	{"name": "Adresse", "fx": "+2 % de précision, +1 % de critiques"},
	{"name": "Vigueur", "fx": "+5 % de vitalité"},
	{"name": "Réflexes", "fx": "+3 % de cadence, +1 % de vitesse"},
	{"name": "Volonté", "fx": "capacité et Emprise 3 % moins chères, recharge +4 %, saturation 3 % plus lente"},
]
const BENT := {"fanal": [5, 4, 5, 6], "mascaret": [4, 7, 4, 5], "vingtdeux": [4, 4, 7, 5], "cormoran": [7, 4, 4, 5]}
const LV_MAX := 10
const PICK_AT := [3, 6, 9]
## Talents : trois sont tirés au sort aux niveaux 3, 6 et 9, on en garde un.
const TALENTS := {
	"guetapens": ["Guet-apens", "+8 % de coups critiques", {"crit": 8.0}],
	"sangsue": ["Second souffle", "4 % des dégâts infligés rendus en vitalité", {"leech": 4.0}],
	"moisson": ["Moisson", "+6 de charge par ennemi abattu", {"soul": 6.0}],
	"rage": ["Dos au mur", "Sous 35 % de vitalité : +35 % de dégâts", {"rage": 35.0}],
	"etincelle": ["Doigts brûlants", "6 % de chances d'embraser la cible", {"fire": 6.0}],
	"cuir": ["Peau tannée", "Dégâts reçus réduits de 12 %", {"tough": 0.88}],
	"longue": ["Œil de vigie", "+12 % de portée", {"range": 1.12}],
	"lourd": ["Main lourde", "+12 % de dégâts", {"dmg": 1.12}],
	"vif": ["Gâchette vive", "+10 % de cadence", {"rate": 1.1}],
	"leger": ["Pas léger", "+8 % de vitesse, vu 10 % moins vite", {"speed": 1.08, "hide": 0.9}],
	"soigneur": ["Mains de soigneur", "Les trousses rendent 60 % de plus", {"heal": 1.6}],
	"coriace": ["Dur à cuire", "Tient 80 s à terre au lieu de 45", {"bleed": 1.78}],
	"pile": ["Lanterne vive", "+30 % de recharge", {"regen": 1.3}],
	"chanceux": ["Nez fin", "Meilleur butin pour toute l'équipe", {"luck": 0.6}],
}
const PLUS := ["acc", "crit", "leech", "soul", "rage", "fire", "luck"]      # effets qui s'additionnent

var crew := {}           # poste -> {id, runs} ; vide si le poste est vacant ; id -1 : titulaire d'origine
var pool := []           # recrues disponibles (indices de RECRUITS)
var met := 0             # recrues déjà présentées
var fallen := []         # {id, kind, runs, at}
var hope := [50, 50, 50, 50, 50]
var power := [1, 1, 1, 1, 1]
var frags := 2
var tech := []
var project := ""
var work := 0
var engineers := 0
var grafts := {}
var gear := {}
var wounded := []
var stock := {}          # armes au râtelier {id: nombre}
var loadout := {}        # passeur -> trois armes emportées ("" : case libre)
var known := []          # modèles ramenés du terrain, vendus sans attendre
var call_score := 0      # personnes ralliées librement
var grip_score := 0      # recours à l'Emprise
var pending := -1        # dilemme en attente
var journal := []
var told := []           # missions dont la scène de retour a été vue
var briefed := []        # missions dont le dialogue de départ a été vu
var stars := {}          # lanternes gagnées {"mission": [bool, bool, bool]}
var final := ""          # dernier choix : "libre" ou "emprise"
var ends := []           # fins déjà vues
var rolls := {}          # fiches des recrues en attente {"indice": fiche}
var offer := []          # pièces du colporteur, renouvelées après chaque victoire

func reset() -> void:
	feats = []
	hope = [50, 50, 50, 50, 50]
	power = [1, 1, 1, 1, 1]
	frags = 2
	tech = []
	project = ""
	work = 0
	engineers = 0
	wounded = []
	call_score = 0
	grip_score = 0
	pending = -1
	journal = []
	told = []
	briefed = []
	stars = {}
	final = ""
	ends = []
	crew = {}
	pool = []
	met = 0
	fallen = []
	rolls = {}
	for i in 4: _meet()
	for k in GRAFTS:
		crew[k] = {"id": -1, "runs": 0}
		crew[k].merge(sheet(k))
		grafts[k] = [-1, -1]
		gear[k] = "fumee"
		loadout[k] = ["", "", ""]
	stock = {}
	known = []
	restock()

func to_dict() -> Dictionary:
	return {"hope": hope, "power": power, "frags": frags, "tech": tech, "project": project, "work": work, "engineers": engineers,
		"grafts": grafts, "gear": gear, "wounded": wounded, "call": call_score, "grip": grip_score, "pending": pending, "journal": journal,
		"crew": crew, "pool": pool, "met": met, "fallen": fallen, "stock": stock, "loadout": loadout, "known": known, "rolls": rolls, "offer": offer, "nights": nights, "feats": feats, "told": told, "briefed": briefed, "stars": stars, "final": final, "ends": ends}

func from_dict(d: Dictionary) -> void:
	reset()
	for i in 5:
		if d.get("hope", []).size() == 5: hope[i] = int(d.hope[i])
		if d.get("power", []).size() == 5: power[i] = int(d.power[i])
	frags = int(d.get("frags", 2))
	tech = d.get("tech", [])
	project = d.get("project", "")
	work = int(d.get("work", 0))
	engineers = int(d.get("engineers", 0))
	wounded = d.get("wounded", [])
	call_score = int(d.get("call", 0))
	grip_score = int(d.get("grip", 0))
	pending = int(d.get("pending", -1))
	journal = d.get("journal", [])
	for k in GRAFTS:
		var g: Array = d.get("grafts", {}).get(k, [-1, -1])
		if g.size() == 2: grafts[k] = [int(g[0]), int(g[1])]
		gear[k] = d.get("gear", {}).get(k, "fumee")
		var l: Array = d.get("loadout", {}).get(k, [])
		for i in mini(3, l.size()): if Arms.valid(l[i]): loadout[k][i] = l[i]
	if d.has("crew"):
		pool = d.get("pool", []).map(func(x): return int(x))
		met = int(d.get("met", 4))
		fallen = d.get("fallen", []).map(func(f): return {"id": int(f.id), "kind": f.kind, "runs": int(f.runs), "at": f.at, "lv": int(f.get("lv", 1))})
		for k in GRAFTS:
			var q: Dictionary = d.crew.get(k, {})
			crew[k] = {} if q.is_empty() else {"id": int(q.id), "runs": int(q.runs)}
			if not q.is_empty(): crew[k].merge(_sheet_in(q, k))
		rolls = {}
		for id in pool:
			var r: Dictionary = d.get("rolls", {}).get(str(id), {})
			rolls[str(id)] = sheet("", 1 + G.done.size() / 2) if r.is_empty() else _sheet_in(r, "")
	if d.has("offer"): offer = d.offer.filter(func(x): return Arms.valid(x))
	for id in d.get("stock", {}): if Arms.valid(id): stock[id] = int(d.stock[id])
	nights = {}
	for k in d.get("nights", {}): nights[str(k)] = d.nights[k]
	feats = d.get("feats", []).filter(func(x): return FEATS.any(func(f): return f.id == x))
	known = d.get("known", [])
	told = d.get("told", []).map(func(x): return int(x))
	briefed = d.get("briefed", []).map(func(x): return int(x))
	stars = {}
	for k in d.get("stars", {}): if d.stars[k].size() == 3: stars[str(k)] = d.stars[k].map(func(x): return bool(x))
	final = d.get("final", "")
	ends = d.get("ends", [])

func megawatts() -> int:
	return 5 + G.done.size() / 2

func spare() -> int:
	var s := megawatts()
	for p in power: s -= p
	return s

func proj(id: String) -> Dictionary:
	for p in PROJECTS:
		if p.id == id: return p
	return {}

func gadgets() -> Array:
	var a := ["fumee"]
	for p in PROJECTS:
		if p.has("gadget") and tech.has(p.id): a.append(p.id)
	return a

## Effet cumulé d'une clé de greffe (produit, sauf la précision qui s'additionne).
func graft(op: String, key: String) -> float:
	var v := 0.0 if key == "acc" else 1.0
	for t in 2:
		var c: int = grafts.get(op, [-1, -1])[t]
		if c >= 0:
			var e: Dictionary = GRAFTS[op][t][c][2]
			if e.has(key): v = v + e[key] if key == "acc" else v * e[key]
	# Don personnel de la recrue.
	var who: Dictionary = crew.get(op, {})
	if not who.is_empty():
		var fx: Dictionary = RECRUITS[who.id][4] if who.id >= 0 else {}
		if fx.has(key): v = v + fx[key] if key == "acc" else v * fx[key]
	return v

# --- Niveaux, attributs, talents ----------------------------------------------------
## Fiche tirée au sort : penchant du poste, quatre points jetés au hasard, puis les niveaux déjà acquis.
func sheet(kind: String, lv := 1) -> Dictionary:
	var a: Array = BENT.get(kind, [5, 5, 5, 5]).duplicate()
	if kind == "":
		for i in 5:      # une recrue a des forces et des faiblesses plus marquées
			var x := randi() % 4
			var y := randi() % 4
			if a[x] > 2: a[x] -= 1; a[y] += 1
	else:
		var y := randi() % 4
		a[(y + 1 + randi() % 3) % 4] -= 1
		a[y] += 1
	var s := {"lv": 1, "xp": 0, "at": a, "pts": 0, "tal": [], "picks": []}
	for i in clampi(lv, 1, LV_MAX) - 1: _rise(s)
	while s.pts > 0:
		s.at[randi() % 4] += 1
		s.pts -= 1
	for p in s.picks: s.tal.append(p.filter(func(t): return not s.tal.has(t)).pick_random())
	s.picks = []
	return s

func _sheet_in(q: Dictionary, kind: String) -> Dictionary:
	if q.get("at", []).size() != 4:
		# Sauvegarde d'avant les niveaux : une sortie vaut un niveau, à répartir.
		var s := sheet(kind)
		for i in mini(int(q.get("runs", 0)), LV_MAX - 1): _rise(s)
		return s
	return {"lv": int(q.lv), "xp": int(q.xp), "at": q.at.map(func(x): return int(x)), "pts": int(q.pts),
		"tal": q.tal.filter(func(t): return TALENTS.has(t)), "picks": q.picks.map(func(p): return p.filter(func(t): return TALENTS.has(t))).filter(func(p): return not p.is_empty())}

func _rise(s: Dictionary) -> void:
	s.lv += 1
	s.pts += 1
	if PICK_AT.has(s.lv):
		var a := TALENTS.keys().filter(func(t): return not s.tal.has(t))
		a.shuffle()
		s.picks.append(a.slice(0, 3))

func need(lv: int) -> int:
	return 100 + 50 * (lv - 1)

## Ajoute de l'expérience et renvoie le nombre de niveaux gagnés.
func gain(kind: String, xp: int) -> int:
	if vacant(kind): return 0
	var s: Dictionary = crew[kind]
	var n := 0
	s.xp += xp
	while s.lv < LV_MAX and s.xp >= need(s.lv):
		s.xp -= need(s.lv)
		_rise(s)
		n += 1
	if s.lv >= LV_MAX: s.xp = 0
	return n

func raise_attr(kind: String, i: int) -> void:
	if crew[kind].pts <= 0: return
	crew[kind].pts -= 1
	crew[kind].at[i] += 1

func learn(kind: String, t: String) -> void:
	var s: Dictionary = crew[kind]
	if s.picks.is_empty() or not s.picks[0].has(t): return
	s.picks.pop_front()
	s.tal.append(t)
	for p in s.picks: p.erase(t)

## Effet total d'une clé : greffes, don, attributs et talents.
func bonus(op: String, key: String) -> float:
	var v := graft(op, key) if not key in PLUS or key == "acc" else 0.0
	if vacant(op): return v
	var s: Dictionary = crew[op]
	var a: Array = s.at.map(func(x): return x - 5)
	match key:
		"acc": v += 0.02 * a[0]
		"crit": v += maxf(0.0, 4.0 + a[0])
		"hp": v *= 1.0 + 0.05 * a[1]
		"rate": v *= 1.0 + 0.03 * a[2]
		"speed": v *= 1.0 + 0.01 * a[2]
		"cost", "grip", "sat": v *= 1.0 - 0.03 * a[3]
		"regen": v *= 1.0 + 0.04 * a[3]
	for t in s.tal:
		var e: Dictionary = TALENTS[t][2]
		if e.has(key): v = v + e[key] if key in PLUS else v * e[key]
	return v

## Chance au butin : avancée de la campagne et talents.
func luck() -> float:
	var v := G.done.size() / 11.0
	for k in ORIGIN: v += bonus(k, "luck")
	return v

func restock() -> void:
	var ids := Arms.W.keys().filter(func(id): return known.has(id) or Arms.W[id].after <= G.done.size() + 2)
	offer = []
	for i in 3: offer.append(Arms.roll(ids.pick_random(), luck(), 1))

## L'atelier retire au sort les propriétés d'une pièce sans changer sa rareté.
const RECAST := [0, 2, 4, 8]
func recast(key: String) -> String:
	frags -= RECAST[Arms.tier(key)]
	stock[key] -= 1
	if stock[key] <= 0: stock.erase(key)
	var k := Arms.forge(Arms.base(key), Arms.tier(key))
	stock[k] = stock.get(k, 0) + 1
	return k

func scrap(key: String) -> void:
	frags += [0, 1, 3, 7][Arms.tier(key)]
	stock[key] -= 1
	if stock[key] <= 0: stock.erase(key)

# --- Équipe et mort définitive ---------------------------------------------------
func _meet() -> bool:
	if met >= RECRUITS.size(): return false
	pool.append(met)
	rolls[str(met)] = sheet("", 1 + G.done.size() / 2)
	met += 1
	return true

func name_of(id: int, kind: String) -> String:
	return RECRUITS[id][0] if id >= 0 else ORIGIN[kind]

func real_of(id: int, kind: String) -> String:
	if id >= 0: return RECRUITS[id][1]
	for o in G.OPS: if o.id == kind: return o.real
	return ""

func face_of(id: int, kind: String) -> Texture2D:
	if id < 0: return G.img("op_" + kind)
	var t := G.img("recrues")
	if t == null: return null
	var a := AtlasTexture.new()
	var c := Vector2(t.get_width() / 4.0, t.get_height() / 3.0)
	a.atlas = t
	a.region = Rect2(Vector2(id % 4, id / 4) * c, c).grow(-4)
	return a

func vacant(kind: String) -> bool:
	return crew.get(kind, {}).is_empty()

func manned() -> int:
	return crew.values().filter(func(q): return not q.is_empty()).size()

func who(kind: String) -> String:
	if not vacant(kind): return name_of(crew[kind].id, kind)
	return "votre spécialiste machines" if kind == "vingtdeux" else "quelqu'un"

## Remplace {poste} par le nom de la personne qui le tient aujourd'hui.
func say(t: String) -> String:
	for k in ORIGIN:
		var n := who(k)
		if t.begins_with("{%s}" % k): n = n.left(1).to_upper() + n.substr(1)
		t = t.replace(". {%s}" % k, ". " + n.left(1).to_upper() + n.substr(1)).replace("{%s}" % k, n)
	return t

## Mort définitive : la personne, ses greffes et ses armes sont perdues, son équipement perd un niveau.
func bury(kind: String, at: String) -> void:
	if vacant(kind): return
	fallen.append({"id": crew[kind].id, "kind": kind, "runs": crew[kind].runs, "at": at, "lv": crew[kind].lv})
	journal.push_front("%s ne reviendra pas. %s" % [who(kind), at])
	journal = journal.slice(0, 14)
	crew[kind] = {}
	grafts[kind] = [-1, -1]
	loadout[kind] = ["", "", ""]
	wounded.erase(kind)
	G.ups[kind] = G.ups[kind].map(func(x): return maxi(0, x - 1))

func hire_cost() -> int:
	return 0 if manned() == 0 else mini(HIRE, G.lumens)

func enlist(kind: String, id: int) -> void:
	if not vacant(kind) or not pool.has(id): return
	G.lumens -= hire_cost()
	pool.erase(id)
	crew[kind] = {"id": id, "runs": 0}
	crew[kind].merge(rolls.get(str(id), sheet("")))
	rolls.erase(str(id))

func is_over() -> bool:
	return manned() == 0 and pool.is_empty()

## Volontaires présents au départ d'une mission, selon l'espoir de l'île.
func volunteers(isle: int) -> int:
	return clampi((hope[isle] - 50) / 10, 0, 5)

## Une mission passe : le réseau produit, l'espoir évolue, le laboratoire avance.
func turn(isle: int, won: bool, followers: int, gripped: int) -> Array:
	var log_ := []
	if won:
		hope[isle] = clampi(hope[isle] + 8 + followers, 0, 100)
		call_score += followers
		restock()
		if _meet(): log_.append("Relève : %s attend à la cachette" % RECRUITS[pool.back()][0])
	grip_score += gripped
	hope[isle] = clampi(hope[isle] - gripped * 2, 0, 100)
	var sold := maxi(0, spare()) * 60
	if sold > 0:
		G.lumens += sold
		log_.append("Courant vendu : +%d lumens" % sold)
	for i in 5:
		var before: int = hope[i]
		hope[i] = clampi(hope[i] + (power[i] - 1) * 6 - (2 if power[i] < 2 else 0), 0, 100)
		if hope[i] < 20 and before >= 20:
			log_.append("%s se referme : le Ténor y double ses rondes" % ISLES[i])
		elif hope[i] >= 70 and before < 70:
			log_.append("%s s'organise : des volontaires vous rejoindront" % ISLES[i])
	if project != "":
		work += 2 + engineers
		var p := proj(project)
		if work >= p.work:
			tech.append(project)
			log_.append("Laboratoire : %s prêt" % p.name)
			project = ""
			work = 0
	for l in log_: journal.push_front(l)
	journal = journal.slice(0, 14)
	return log_

## Retour de mission : armes rapportées, équipement perdu, recharges, immeubles détruits.
func stow(ops: Array, isle: int, razed: int) -> Array:
	var log_ := []
	var prizes := []
	var cost := 0.0
	for o in ops:
		var back := ["", "", ""]
		if not o.alive:
			if loadout[o.kind].any(func(x): return x != ""): log_.append("%s : armes perdues dans l'évacuation" % o.st.name)
		else:
			var i := 0
			for q in o.bag:
				if q.id == "sig" or q.get("issued", false): continue
				var w := Arms.of(q.id)
				var id := Arms.base(q.id)
				if Arms.tier(q.id) > 0 and not loadout[o.kind].has(q.id): prizes.append(q.id)
				if not known.has(id):
					known.append(id)
					if G.done.size() < w.after: log_.append("Modèle étudié : %s, disponible à l'armurerie" % Arms.W[id].name)
				cost += (1.0 - float(q.ammo) / w.ammo) * w.price * 0.12
				if i < 3: back[i] = q.id
				i += 1
		loadout[o.kind] = back
	if not prizes.is_empty(): log_.append("Butin : " + ", ".join(prizes.map(func(k): return "%s (%s)" % [Arms.of(k).name, Arms.TIER[Arms.tier(k)].to_lower()])))
	var bill := mini(int(cost), G.lumens)
	if bill > 0:
		G.lumens -= bill
		log_.append("Munitions : -%d lumens" % bill)
	if razed > 0:
		hope[isle] = clampi(hope[isle] - razed * 4, 0, 100)
		log_.append("%d immeuble%s détruit%s : l'espoir recule de %d sur l'île" % [razed, "s" if razed > 1 else "", "s" if razed > 1 else "", razed * 4])
	for l in log_: journal.push_front(l)
	journal = journal.slice(0, 14)
	return log_

func choose(which: String) -> String:
	var e: Array = EVENTS[pending][which]
	var fx: Dictionary = e[1]
	G.lumens = maxi(0, G.lumens + int(fx.get("lumens", 0)))
	frags += int(fx.get("frag", 0))
	grip_score += int(fx.get("grip", 0))
	call_score += int(fx.get("call", 0))
	for i in 5: hope[i] = clampi(hope[i] + int(fx.get("hope", 0)), 0, 100)
	journal.push_front(EVENTS[pending].title + " : " + e[0].to_lower())
	pending = -1
	G.save_game()
	return say(e[2])

## Lanternes : trois défis par mission.
func star_of(i: int) -> Array:
	return stars.get(str(i), [false, false, false])

func star_total() -> int:
	var n := 0
	for k in stars: n += stars[k].count(true)
	return n

func tier(n: int) -> bool:
	return star_total() >= Saga.TIERS[n][0]

## Compte les défis tenus ; chaque lanterne neuve paie, chaque palier franchi s'annonce.
func light_stars(i: int, s: Dictionary) -> Array:
	var before := star_total()
	var q: Array = star_of(i).duplicate()
	var log_ := []
	for k in 3:
		if not q[k] and Saga.passed(Saga.GOALS[i][k], s):
			q[k] = true
			G.lumens += 80
			frags += 1
			log_.append("Défi réussi : %s (+80 lumens, +1 fragment)" % Saga.GOALS[i][k][0])
	stars[str(i)] = q
	var now := star_total()
	for t in Saga.TIERS:
		if before < t[0] and now >= t[0]:
			log_.append("Palier « %s » : %s" % [t[1], t[2]])
			if t[0] == 36:
				for id in ["foudre", "meridien", "crecelle", "chalumeau"]:
					var a := Arms.forge(id, 3)
					stock[a] = stock.get(a, 0) + 1
	return log_

## Nouvelle boucle : le récit et les îles repartent de zéro, le reste est acquis.
func renew() -> void:
	hope = [50, 50, 50, 50, 50]
	call_score = 0
	grip_score = 0
	pending = -1
	wounded = []
	told = []
	briefed = []
	final = ""
	journal = ["Une nouvelle nuit commence. L'équipe, elle, se souvient."]
	restock()

func ending() -> String:
	if final == "emprise": return "emprise"
	var avg := 0
	for h in hope: avg += h
	avg /= 5
	if final == "" and grip_score * 3 > call_score and grip_score >= 10: return "emprise"
	return "voix" if avg >= 45 else "braise"

# --- Nuits blanches ---------------------------------------------------------------
var nights := {}         # nuit -> {t, k, lv, win}
var feats := []          # défis réussis, payés une seule fois
const FEATS := [
	{"id": "cinq", "txt": "Tenir cinq minutes", "k": "t", "n": 300, "lum": 150, "frag": 2},
	{"id": "aube", "txt": "Voir l'aube", "k": "t", "n": 600, "lum": 400, "frag": 6},
	{"id": "mille", "txt": "Abattre 1000 insectes en une nuit", "k": "k", "n": 1000, "lum": 200, "frag": 3},
	{"id": "serie", "txt": "Série de 200", "k": "combo", "n": 200, "lum": 150, "frag": 2},
	{"id": "evo", "txt": "Faire évoluer une arme", "k": "evo", "n": 1, "lum": 150, "frag": 3},
	{"id": "evo3", "txt": "Trois évolutions la même nuit", "k": "evo", "n": 3, "lum": 300, "frag": 5},
	{"id": "niv30", "txt": "Atteindre le niveau 30", "k": "lv", "n": 30, "lum": 250, "frag": 4},
]

func night_best(i: int) -> String:
	var r: Dictionary = nights.get(str(i), {})
	return "aucun" if r.is_empty() else "%d:%02d · %d abattus · niveau %d" % [int(r.t) / 60, int(r.t) % 60, int(r.k), int(r.lv)]

func night_over(i: int, s: Dictionary) -> Array:
	var log_ := []
	var r: Dictionary = nights.get(str(i), {"t": 0, "k": 0, "lv": 0})
	if s.t > r.t + 1.0 and r.t > 0: log_.append("Nouveau record de temps")
	if s.k > r.k and r.k > 0: log_.append("Nouveau record d'abattus")
	nights[str(i)] = {"t": maxf(r.t, s.t), "k": maxi(int(r.k), s.k), "lv": maxi(int(r.lv), s.lv)}
	for f in FEATS:
		if feats.has(f.id) or s[f.k] < f.n: continue
		feats.append(f.id)
		G.lumens += f.lum
		frags += f.frag
		log_.append("Défi réussi : %s (+%d lumens, +%d fragments)" % [f.txt, f.lum, f.frag])
	return log_
