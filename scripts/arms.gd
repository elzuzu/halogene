class_name Arms
## Arsenal : données des armes. Chaque passeur garde son arme attitrée et porte trois armes de plus.

## after : nombre de missions réussies avant la mise en vente (une arme ramenée du terrain est vendue tout de suite).
## Options : quiet, slow, burn, chain, pierce, blast (rayon), bore (dégâts aux immeubles), fuse (charge posée), manual (tir sur ordre).
const W := {
	"aiguille": {"name": "Aiguille", "icon": 4, "price": 250, "after": 0, "ammo": 36, "dmg": 40.0, "rate": 1.3, "range": 12.0, "acc": 0.9, "pellets": 1, "snd": "click", "quiet": true,
		"desc": "Silencieuse. Un Veilleur surpris tombe sans donner l'alerte."},
	"veilleuse": {"name": "Veilleuse", "icon": 10, "price": 200, "after": 1, "ammo": 130, "dmg": 13.0, "rate": 3.4, "range": 14.0, "acc": 0.75, "pellets": 1, "snd": "guard",
		"desc": "Fusil réglementaire du Ténor. Fiable, facile à ramasser."},
	"chalumeau": {"name": "Chalumeau", "icon": 6, "price": 450, "after": 2, "ammo": 220, "dmg": 4.5, "rate": 12.0, "range": 6.5, "acc": 0.95, "pellets": 1, "snd": "flame", "burn": 3.5,
		"desc": "Très courte portée. Met le feu : les brûlures continuent seules."},
	"crecelle": {"name": "Crécelle", "icon": 5, "price": 600, "after": 2, "ammo": 280, "dmg": 8.5, "rate": 11.0, "range": 12.0, "acc": 0.55, "pellets": 1, "snd": "smg", "slow": 0.8,
		"desc": "Canons rotatifs des Cuirassés. Déluge de feu, marche ralentie."},
	"petard": {"name": "Charge creuse", "icon": 11, "price": 350, "after": 3, "ammo": 2, "dmg": 150.0, "rate": 1.0, "range": 3.2, "acc": 1.0, "pellets": 1, "snd": "click", "blast": 6.5, "bore": 950.0, "fuse": 4.0, "manual": true,
		"desc": "À poser contre un mur, avec U. Un immeuble entier s'effondre."},
	"foudre": {"name": "Fourche-foudre", "icon": 7, "price": 700, "after": 4, "ammo": 48, "dmg": 27.0, "rate": 1.5, "range": 11.0, "acc": 0.9, "pellets": 1, "snd": "emp", "chain": 3,
		"desc": "L'arc saute sur trois ennemis voisins. Double dégât sur les machines."},
	"verrier": {"name": "Lance-verre", "icon": 8, "price": 900, "after": 5, "ammo": 6, "dmg": 110.0, "rate": 0.5, "range": 19.0, "acc": 1.0, "pellets": 1, "snd": "launch", "blast": 4.5, "bore": 330.0, "manual": true,
		"desc": "Obus de verre. Véhicules, groupes, façades. Tire seulement sur ordre."},
	"meridien": {"name": "Méridien", "icon": 9, "price": 1000, "after": 7, "ammo": 30, "dmg": 52.0, "rate": 0.9, "range": 22.0, "acc": 0.95, "pellets": 1, "snd": "rail", "pierce": true,
		"desc": "Rayon qui traverse tous les ennemis alignés."},
}
const SIG := {"fanal": "Carabine à arc", "mascaret": "Tromblon", "vingtdeux": "Riveteuse", "cormoran": "Harpon long"}
const SLOTS := 3


# --- Raretés et propriétés tirées au sort -------------------------------------------
## Une arme est une chaîne : "crecelle" (modèle courant) ou "crecelle|2|dmg:18,fire:7" (modèle, rareté, propriétés).
const TIER := ["Réglementaire", "Modifiée", "Rare", "Légendaire"]
const TINT := [Color("e8ecdf"), Color("5fd6c8"), Color("ffb648"), Color("ff5fa8")]
const COST := [1.0, 1.5, 2.2, 4.0]
## lo, hi : bornes du tirage. suf : fin du nom. Les chances par balle sont réduites sur les armes rapides (voir _pace).
const PROPS := {
	"dmg": {"lo": 8, "hi": 26, "txt": "+%d %% de dégâts", "suf": "de forge"},
	"rate": {"lo": 6, "hi": 20, "txt": "+%d %% de cadence", "suf": "à ressort"},
	"range": {"lo": 6, "hi": 20, "txt": "+%d %% de portée", "suf": "au long cours"},
	"acc": {"lo": 4, "hi": 12, "txt": "+%d %% de précision", "suf": "d'horloger"},
	"ammo": {"lo": 20, "hi": 60, "txt": "+%d %% de munitions", "suf": "de contrebande"},
	"crit": {"lo": 5, "hi": 15, "txt": "+%d %% de coups critiques", "suf": "du guet-apens"},
	"leech": {"lo": 3, "hi": 8, "txt": "%d %% des dégâts rendus en vitalité", "suf": "des sangsues"},
	"fire": {"lo": 10, "hi": 26, "txt": "%d %% de chances d'embraser", "suf": "des braises"},
	"stun": {"lo": 6, "hi": 14, "txt": "%d %% de chances de sonner", "suf": "du tocsin"},
	"soul": {"lo": 3, "hi": 9, "txt": "+%d de charge par ennemi abattu", "suf": "des veillées"},
	"blast": {"lo": 10, "hi": 30, "txt": "+%d %% de rayon d'explosion", "suf": "des démolisseurs"},
	"nova": {"lo": 45, "hi": 60, "txt": "Un ennemi abattu éclate : %d dégâts sur 3 m", "suf": ""},
	"chain": {"lo": 2, "hi": 2, "txt": "L'arc touche %d ennemis de plus", "suf": ""},
}
## Pièces uniques : une par modèle, un pouvoir fixe et deux propriétés tirées au sort.
const UNIQ := {
	"aiguille": ["Chuchote", "crit:30"], "veilleuse": ["Dernière Ronde", "leech:14"], "chalumeau": ["Mère des braises", "nova:45"],
	"crecelle": ["Mille-Langues", "stun:5"], "petard": ["Point final", "blast:40"], "foudre": ["Orage d'août", "chain:2"],
	"verrier": ["Vitrail", "ammo:100"], "meridien": ["Minuit plein", "nova:60"],
}
static var _memo := {}

static func base(key: String) -> String:
	return key.get_slice("|", 0)

static func tier(key: String) -> int:
	return clampi(int(key.get_slice("|", 1)), 0, 3) if "|" in key else 0

static func valid(key) -> bool:
	return key is String and W.has(base(key))

static func props(key: String) -> Array:
	var out := []
	if key.get_slice_count("|") < 3: return out
	for q in key.get_slice("|", 2).split(",", false):
		var kv := q.split(":")
		if kv.size() == 2 and PROPS.has(kv[0]): out.append([kv[0], int(kv[1])])
	return out

static func _pace(id: String) -> float:
	return clampf(2.5 / W[id].rate, 0.25, 1.0)

static func _fits(id: String) -> Array:
	var w: Dictionary = W[id]
	if id == "petard": return ["dmg", "blast", "ammo", "soul"]
	if w.has("blast"): return ["dmg", "blast", "ammo", "soul", "range", "rate"]
	var a := ["dmg", "rate", "range", "ammo", "crit", "leech", "stun", "soul"]
	if w.acc < 0.93: a.append("acc")
	if not w.has("burn"): a.append("fire")
	return a

## Tire une rareté : luck 0 au début, environ 1 à la fin de la campagne.
static func rare(luck: float, least := 0) -> int:
	var ws := [62.0, 27.0 * (1.0 + luck), 9.0 * (1.0 + 2.0 * luck), 1.6 * (1.0 + 3.0 * luck)]
	var sum := 0.0
	for i in range(least, 4): sum += ws[i]
	var x := randf() * sum
	for i in range(least, 4):
		x -= ws[i]
		if x <= 0.0: return i
	return least

static func roll(id: String, luck := 0.0, least := 0) -> String:
	return forge(id, rare(luck, least))

static func forge(id: String, r: int) -> String:
	if r <= 0: return id
	var a := []
	var pool := _fits(id)
	pool.shuffle()
	if r == 3:
		var own: String = UNIQ[id][1]
		a.append(own)
		pool.erase(own.get_slice(":", 0))
	for k in pool.slice(0, [0, 1, 2, 2][r]):
		var q: Dictionary = PROPS[k]
		var v := lerpf(q.lo, q.hi, clampf(randf() * 0.65 + r * 0.12, 0.0, 1.0))
		if k in ["fire", "stun"]: v *= _pace(id)
		a.append("%s:%d" % [k, maxi(1, roundi(v))])
	return "%s|%d|%s" % [id, r, ",".join(a)]

## Valeurs de l'arme, propriétés comprises.
static func of(key: String, op := "") -> Dictionary:
	if valid(key):
		if not "|" in key: return W[key]
		if not _memo.has(key): _memo[key] = _build(key)
		return _memo[key]
	for i in G.OPS.size():
		var o: Dictionary = G.OPS[i]
		if o.id == op:
			return {"name": SIG[op], "icon": i, "ammo": -1, "dmg": o.dmg, "rate": o.rate, "range": o.range, "acc": o.acc, "pellets": o.pellets, "snd": o.snd}
	return {}

static func _build(key: String) -> Dictionary:
	var id := base(key)
	var w: Dictionary = W[id].duplicate()
	var ps := props(key)
	for q in ps:
		var v: int = q[1]
		match q[0]:
			"dmg", "rate", "range", "blast": w[q[0]] = w[q[0]] * (1.0 + v / 100.0)
			"acc": w.acc = minf(1.0, w.acc + v / 100.0)
			"ammo": w.ammo = ceili(w.ammo * (1.0 + v / 100.0))
			"chain": w.chain += v
			_: w[q[0]] = float(v)
	w.short = w.name
	if tier(key) == 3:
		w.name = UNIQ[id][0]
		w.short = w.name
		w.desc = "%s unique. %s" % [W[id].name, w.desc]
	elif not ps.is_empty():
		w.name += " " + PROPS[ps[0][0]].suf
	return w

static func tint(key: String) -> Color:
	return TINT[tier(key)]

static func perks(key: String) -> Array:
	return props(key).map(func(q): return PROPS[q[0]].txt % q[1])

static func price(key: String) -> int:
	return int(W[base(key)].price * COST[tier(key)])

static func resale(key: String) -> int:
	return int(price(key) * (0.5 if tier(key) == 0 else 0.3))

static func line(w: Dictionary) -> String:
	return "Dégâts %s · cadence %.1f · portée %d m · %s" % [("%.1f" % w.dmg if w.dmg < 15.0 else "%d" % w.dmg) + (" × %d" % w.pellets if w.pellets > 1 else ""), w.rate, w.range, "sans limite" if w.ammo < 0 else "%d coups" % w.ammo]

# --- Armes des ennemis ----------------------------------------------------------------
## w : poids du tirage, from : première mission (indice). Les autres clés remplacent celles de l'ennemi.
const FOE := {
	"guard": {
		"veilleuse": {"w": 55, "from": 0},
		"aiguille": {"w": 12, "from": 0, "name": "Veilleur à l'aiguille", "dmg": 16.0, "rate": 1.0, "range": 15.0, "acc": 0.72, "snd": "click", "fx": {"quiet": true}},
		"crecelle": {"w": 13, "from": 2, "name": "Mitrailleur", "dmg": 3.6, "rate": 8.0, "range": 11.5, "acc": 0.45, "snd": "smg", "salvo": 16},
		"chalumeau": {"w": 9, "from": 2, "name": "Incendiaire", "dmg": 1.9, "rate": 8.0, "range": 6.2, "acc": 0.9, "snd": "flame", "salvo": 16, "speed": 4.2, "fx": {"burn": 1.2}},
		"foudre": {"w": 10, "from": 4, "name": "Foudreur", "dmg": 12.0, "rate": 0.95, "range": 10.5, "acc": 0.8, "snd": "emp", "fx": {"chain": 1}},
		"meridien": {"w": 6, "from": 6, "name": "Tireur au Méridien", "dmg": 25.0, "rate": 0.42, "range": 19.0, "acc": 0.85, "snd": "rail"},
	},
	"heavy": {
		"crecelle": {"w": 68, "from": 0},
		"chalumeau": {"w": 16, "from": 3, "name": "Cuirassé incendiaire", "dmg": 3.4, "rate": 8.0, "range": 7.0, "acc": 0.9, "snd": "flame", "fx": {"burn": 1.5}},
		"foudre": {"w": 16, "from": 4, "name": "Cuirassé foudreur", "dmg": 17.0, "rate": 1.1, "range": 11.0, "acc": 0.85, "snd": "emp", "fx": {"chain": 1}},
	},
}
const ELITE := [
	{"id": "blinde", "name": "blindé", "col": Color("9fb8ff"), "tough": 0.6},
	{"id": "enrage", "name": "enragé", "col": Color("ff5a2e"), "rate": 1.35, "speed": 1.25},
	{"id": "volatil", "name": "volatil", "col": Color("ffd23a")},
	{"id": "tenace", "name": "tenace", "col": Color("6dff8a"), "regen": 6.0},
	{"id": "traqueur", "name": "traqueur", "col": Color("c58bff"), "range": 1.3, "acc": 0.12},
]

static func foe_arm(kind: String, n: int) -> String:
	var t: Dictionary = FOE[kind]
	var sum := 0
	for id in t: if n >= t[id].from: sum += t[id].w
	var x := randi() % sum
	for id in t:
		if n < t[id].from: continue
		x -= t[id].w
		if x < 0: return id
	return t.keys()[0]

static func icon_rect(i: int, cell := 256.0) -> Rect2:
	return Rect2(Vector2(i % 4, i / 4) * cell, Vector2(cell, cell))

static func on_sale(id: String) -> bool:
	return C.known.has(id) or G.done.size() >= W[id].after
