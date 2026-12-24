extends Node
## Données de campagne, progression et sauvegarde.

const SAVE := "user://campagne.json"

const OPS := [
	{"id": "fanal", "name": "FANAL", "real": "Maëve Korr", "role": "Meneuse · carabine à arc", "col": Color("e9b23a"),
	 "hp": 110.0, "speed": 4.6, "dmg": 11.0, "rate": 4.0, "range": 15.0, "acc": 0.8, "pellets": 1, "snd": "carbine",
	 "abil": "Balise", "icon": 0, "cost": 40.0, "arange": 16.0, "aradius": 7.0,
	 "desc": "Lance une fusée éclairante : recharge et soigne l'équipe, aveugle les Veilleurs."},
	{"id": "mascaret", "name": "MASCARET", "real": "Idris Belkacem", "role": "Rempart · tromblon", "col": Color("2fa39a"),
	 "hp": 175.0, "speed": 4.1, "dmg": 8.0, "rate": 1.2, "range": 8.5, "acc": 0.75, "pellets": 6, "snd": "scatter",
	 "abil": "Dôme d'écume", "icon": 1, "cost": 50.0, "arange": 9.0, "aradius": 4.5,
	 "desc": "Déploie un dôme qui absorbe 80 % des tirs venus de l'extérieur."},
	{"id": "vingtdeux", "name": "VINGT-DEUX", "real": "Suzu Okabe", "role": "Électricienne · riveteuse", "col": Color("ee6b52"),
	 "hp": 90.0, "speed": 5.2, "dmg": 6.0, "rate": 9.0, "range": 11.0, "acc": 0.66, "pellets": 1, "snd": "smg",
	 "abil": "Court-circuit", "icon": 2, "cost": 45.0, "arange": 14.0, "aradius": 6.0,
	 "desc": "Paralyse Veilleurs et drones. Interagit deux fois plus vite avec les machines."},
	{"id": "cormoran", "name": "CORMORAN", "real": "Tomas Lind", "role": "Harponneur · longue portée", "col": Color("8fb4d9"),
	 "hp": 90.0, "speed": 4.4, "dmg": 62.0, "rate": 0.6, "range": 24.0, "acc": 0.95, "pellets": 1, "snd": "rail",
	 "abil": "Harpon perforant", "icon": 3, "cost": 45.0, "arange": 28.0, "aradius": 1.3,
	 "desc": "Un trait qui traverse tout ce qui se trouve sur sa ligne."},
]

const FOES := {
	"guard": {"name": "Veilleur", "hp": 78.0, "speed": 3.8, "dmg": 8.0, "rate": 2.4, "range": 13.5, "acc": 0.62, "pellets": 1, "snd": "guard"},
	"heavy": {"name": "Cuirassé", "hp": 290.0, "speed": 2.8, "dmg": 8.0, "rate": 5.0, "range": 11.0, "acc": 0.55, "pellets": 1, "snd": "scatter"},
	"drone": {"name": "Noctule", "hp": 60.0, "speed": 5.0, "dmg": 6.0, "rate": 3.0, "range": 10.5, "acc": 0.55, "pellets": 1, "snd": "guard"},
	"rhino": {"name": "Rhino", "hp": 750.0, "speed": 3.0, "dmg": 36.0, "rate": 0.25, "range": 18.0, "acc": 1.0, "pellets": 1, "snd": "launch", "fx": {"blast": 3.2, "bore": 170.0}},
	"fourgon": {"name": "Fourgon du Ténor", "hp": 420.0, "speed": 4.6, "dmg": 6.0, "rate": 2.6, "range": 12.0, "acc": 0.5, "pellets": 1, "snd": "guard"},
	"boss": {"name": "SENTINELLE-PHARE", "hp": 2500.0, "speed": 2.1, "dmg": 12.0, "rate": 2.6, "range": 19.0, "acc": 0.6, "pellets": 1, "snd": "rail"},
}

const TRACKS := [
	{"id": "arme", "name": "Armement", "fx": "+18 % de dégâts"},
	{"id": "ciré", "name": "Blindage", "fx": "+20 % de vitalité"},
	{"id": "lanterne", "name": "Lanterne", "fx": "+25 % de recharge"},
]
const COSTS := [200, 400, 700]

const MISSIONS := [
	{"name": "Allumage", "isle": 0, "act": "ACTE I · LES MÈCHES", "place": "Quai des Brumes", "img": "m1", "pay": 600, "seed": 11, "pos": Vector2(0.2, 0.76),
	 "brief": "Trois relais du vieux réseau tiennent encore debout sur le Quai des Brumes. Ranimez-les : le Ténor facture la lumière à la minute, nous allons la rendre gratuite. Puis filez par l'embarcadère.\n\nLes Veilleurs patrouillent au projecteur. Dans le noir, ils y voient à peine.",
	 "steps": [{"t": "relays", "txt": "Ranimer les relais"}, {"t": "extract", "txt": "Rejoindre l'embarcadère"}],
	 "radio": ["Ici Marraine. Les Veilleurs ne voient bien que ce qu'ils éclairent. Restez dans l'ombre tant que vous pouvez.",
		"Un relais ranimé, c'est tout un pâté de maisons qui respire. Vos lanternes s'y rechargent, et les gens s'en souviennent."],
	 "map": "allumage"},
	{"name": "Passagère", "isle": 1, "act": "ACTE I · LES MÈCHES", "place": "Bassin des Pontons", "img": "m2", "pay": 750, "seed": 23, "pos": Vector2(0.21, 0.2),
	 "brief": "Ilse Varga a dessiné le Phare du Zénith avant de refuser de l'allumer. Le Ténor la garde sur les pontons sud, derrière un Cuirassé.\n\nLibérez-la et ramenez-la vivante. Elle vous suivra partout, mais elle ne sait pas se battre.",
	 "steps": [{"t": "rescue", "txt": "Libérer Ilse Varga"}, {"t": "extract", "txt": "Escorter Ilse jusqu'au canot"}],
	 "radio": ["Deux relais dans le secteur. Facultatifs, mais une foule en colère vaut bien une diversion.",
		"Les Cuirassés encaissent. Prenez-les par surprise, ou laissez {vingtdeux} leur griller les nerfs.",
		"Touche T : le tempo. En fureur vous frappez vite, mais la saturation monte. Le sang-froid la purge."],
	 "map": "passagere"},
	{"name": "Voix basses", "place": "Quai des Brumes", "isle": 0, "act": "ACTE I · LES MÈCHES", "img": "s3", "pay": 700, "seed": 71, "pos": Vector2(0.09, 0.86),
	 "brief": "Les gens nous regardent passer derrière leurs volets. Il est temps de leur parler. Lancez l'Appel, ralliez huit habitants et conduisez-les au passage sûr.\n\nLa lumière porte la voix : près d'un relais ranimé, on vous croit plus vite.",
	 "steps": [{"t": "rally", "txt": "Rallier des habitants", "n": 8}, {"t": "extract", "txt": "Les conduire au passage sûr"}],
	 "radio": ["Touche H pour l'Appel. Il s'entend de loin, y compris par les Veilleurs. Choisissez votre moment.",
		"L'Emprise, touche N, marche sur n'importe qui. Mais ceux qui vous voient faire ne vous suivront plus."],
	 "map": "voix"},
	{"name": "Le Grand Livre", "isle": 2, "act": "ACTE I · LES MÈCHES", "place": "Quartier des Archives", "img": "m3", "pay": 900, "seed": 37, "pos": Vector2(0.81, 0.2),
	 "brief": "Chaque dette de lumière de Port-Sélène est gravée dans trois cylindres de verre. Copiez-les, et plus personne ne devra rien.\n\nDes drones Noctule survolent les cours. Ils se moquent des couverts, mais pas des courts-circuits.",
	 "steps": [{"t": "terminals", "txt": "Copier les cylindres du Grand Livre"}, {"t": "extract", "txt": "Quitter les Archives"}],
	 "radio": ["Trois consoles, trois cylindres. {vingtdeux} ira deux fois plus vite que les autres.",
		"Si l'alarme monte, ils enverront des renforts. Ne vous attardez pas."],
	 "map": "livre"},
	{"name": "Coffre-jour", "place": "Bassin des Pontons", "isle": 1, "act": "ACTE II · LE COURANT", "img": "s5", "pay": 900, "seed": 83, "pos": Vector2(0.1, 0.31),
	 "brief": "Le Ténor ne stocke pas d'or : il stocke des jours de lumière, dans deux coffres du Bassin. Ouvrez-les.\n\nDes navettes dorment à quai. Elles passent où les ponts sont gardés.",
	 "steps": [{"t": "vaults", "txt": "Vider les coffres de lumière"}, {"t": "extract", "txt": "Filer avec le butin"}],
	 "radio": ["Clic droit sur une navette pour embarquer, puis sur l'eau ou un quai pour la diriger.",
		"Forcer un coffre fait un vacarme du diable. Installez-vous avant."],
	 "map": "coffre"},
	{"name": "Contre-courant", "isle": 3, "act": "ACTE II · LE COURANT", "place": "Centrale marémotrice", "img": "m4", "pay": 1100, "seed": 41, "pos": Vector2(0.8, 0.77),
	 "brief": "La centrale peut nourrir toute la ville, à condition de tourner deux minutes sans qu'on la coupe. Ranimez le relais central, puis tenez la place.\n\nIls viendront de partout. Utilisez les caisses, le dôme et les condensateurs.",
	 "steps": [{"t": "center", "txt": "Ranimer le relais central"}, {"t": "hold", "txt": "Tenir la centrale", "time": 120.0}],
	 "radio": ["Les turbines montent en charge. Deux minutes, mes enfants. Deux petites minutes.",
		"Les relais des rives sont à portée. Plus il y a de lumière, plus il y a de monde avec vous."],
	 "map": "courant"},
	{"name": "Convoi de nuit", "place": "Rocade des Brumes", "isle": 0, "act": "ACTE II · LE COURANT", "img": "s7", "pay": 1000, "seed": 131, "pos": Vector2(0.3, 0.9),
	 "brief": "Trois fourgons blindés tournent sur la rocade, chargés de lentilles pour le Phare. Aucun ne doit arriver.\n\nDétruisez-les, ou comptez sur {vingtdeux} pour les paralyser, et prenez le volant. Une berline vous attend au coin.",
	 "steps": [{"t": "convoy", "txt": "Arrêter les fourgons"}, {"t": "extract", "txt": "Quitter la rocade"}],
	 "radio": ["Clic droit sur un véhicule pour monter, sur la route pour rouler. Touche O pour descendre.",
		"Le Court-circuit cale un moteur aussi bien qu'un casque. Clic droit sur un fourgon paralysé, et il est à vous."],
	 "map": "convoi"},
	{"name": "Les Déserteurs", "place": "Casernes des Archives", "isle": 2, "act": "ACTE II · LE COURANT", "img": "s8", "pay": 1000, "seed": 97, "pos": Vector2(0.88, 0.31),
	 "brief": "Sous les casques, il y a des gens endettés comme les autres. Retournez quatre Veilleurs, par la parole ou par l'Emprise, et sortez avec eux.\n\nPour qu'un Veilleur doute, il faut une foule autour de vous et de la lumière sur son visage.",
	 "steps": [{"t": "turn", "txt": "Retourner des Veilleurs", "n": 4}, {"t": "extract", "txt": "Quitter les casernes"}],
	 "radio": ["Ralliez d'abord les habitants. Un Veilleur seul face à six voix commence à réfléchir.",
		"Ceux que vous forcez vous lâcheront. Ceux que vous convainquez garderont leur fusil, et votre camp."],
	 "map": "deserteurs"},
	{"name": "Verre noir", "place": "Fonderie marémotrice", "isle": 3, "act": "ACTE III · LE ZÉNITH", "img": "s9", "pay": 1200, "seed": 101, "pos": Vector2(0.9, 0.63),
	 "brief": "Le Ténor coule ici les lentilles du Phare : un verre qui boit la lumière au lieu de la rendre. Détruisez les quatre fours.\n\nLes charges explosent quatre secondes après la pose. Ne restez pas pour regarder.",
	 "steps": [{"t": "sabotage", "txt": "Détruire les fours à verre"}, {"t": "extract", "txt": "Évacuer la fonderie"}],
	 "radio": ["Quatre fours. Posez la charge, reculez, comptez jusqu'à quatre.",
		"Les canaux coupent la fonderie en deux. La navette vous évitera les ponts."],
	 "map": "verre"},
	{"name": "Tours de silence", "place": "Crêtes des Archives", "isle": 2, "act": "ACTE III · LE ZÉNITH", "img": "s10", "pay": 1250, "seed": 149, "pos": Vector2(0.6, 0.1), "issue": "petard",
	 "brief": "Trois antennes couvrent la ville d'un bourdonnement qui rend docile. Il faut les coucher.\n\nMarraine vous confie des charges creuses : touche U, puis cliquez sur l'immeuble. Un glisseur attend sur le quai. Un Rhino garde les lieux.",
	 "steps": [{"t": "raze", "txt": "Abattre les antennes"}, {"t": "extract", "txt": "Quitter les crêtes"}],
	 "radio": ["Seules les antennes sont vides. Dans les autres immeubles, il y a des gens. Regardez où vous frappez.",
		"Le glisseur passe au-dessus des toits, mais tout le monde vous voit arriver."],
	 "map": "tours"},
	{"name": "Marée noire", "place": "Digues de la Marémotrice", "isle": 3, "act": "ACTE III · LE ZÉNITH", "img": "s11", "pay": 1300, "seed": 113, "pos": Vector2(0.9, 0.7),
	 "brief": "Sauvange envoie ses Cuirassés reprendre la centrale, rue par rue. Ils ont l'ordre d'éteindre, pas d'arrêter.\n\nVous commencez au milieu. Tenez la première vague, puis abattez ou retournez chaque Cuirassé avant l'aube.",
	 "steps": [{"t": "hold", "txt": "Tenir la première vague", "time": 60.0}, {"t": "purge", "txt": "Neutraliser les Cuirassés"}],
	 "radio": ["Ils sont quatre, bien entourés. Les habitants tiennent les barricades si vous les ralliez : touche J.",
		"Après ça, il ne restera plus que le Phare."],
	 "map": "maree"},
	{"name": "Zénith", "isle": 4, "act": "ACTE III · LE ZÉNITH", "place": "Île du Phare", "img": "m5", "pay": 1500, "seed": 59, "pos": Vector2(0.5, 0.42),
	 "brief": "Le Phare aspire la lumière des quatre autres îles. À son pied, une Sentinelle dont le blindage est alimenté par le réseau du Ténor.\n\nChaque relais que vous détournez affaiblit sa cuirasse. Rallumez la ville, et elle tombera.",
	 "steps": [{"t": "boss", "txt": "Abattre la Sentinelle-Phare"}],
	 "radio": ["Ne l'attaquez pas de front ! Tant que les relais la nourrissent, vos tirs glisseront dessus.",
		"Toute la ville est à l'écoute. Montrez-leur le matin."],
	 "map": "zenith"},
]

## Nuits blanches : lieu, mission qui l'ouvre, carte empruntée.
const NIGHTS := [
	{"name": "Quai des Brumes", "after": 0, "map": 0, "txt": "Des rues droites et peu d'abris. La nuit la plus lisible pour commencer."},
	{"name": "Quartier des Archives", "after": 3, "map": 3, "txt": "Des cours étroites où l'essaim s'entasse. Les harpons y font merveille."},
	{"name": "Centrale marémotrice", "after": 5, "map": 5, "txt": "Des places ouvertes entre les canaux. On y est vite encerclé."},
]
var night := -1          # Nuit blanche en cours, sinon -1
var again := false
var embers := true       # braises et cartes pendant la campagne

func night_data() -> Dictionary:
	var q: Dictionary = MISSIONS[NIGHTS[night].map].duplicate()
	q.merge({"name": "Nuit blanche", "place": NIGHTS[night].name, "steps": [{"t": "vigil", "txt": "Tenir jusqu'à l'aube", "time": float(args.get("time", Surge.NIGHT))}],
		"radio": ["Ici Marraine. ZQSD ou les flèches pour déplacer toute l'équipe. Vos armes tirent seules.",
			"Ramassez les braises : à chaque niveau, une carte. Une arme au maximum et son atout, et elle évolue.",
			"Restez près d'un relais éteint : il se ranime, frappe l'essaim, puis s'épuise. Près d'un blessé, il se relève."]}, true)
	q.erase("issue")
	return q

var lumens := 0
var unlocked := 0
var done := []
var ups := {}
var hard := false
var volume := 0.8
var vol_music := 0.8
var vol_fx := 1.0
var quake := true         # tremblements de caméra
var cycle := 0           # campagnes déjà bouclées avec cette équipe
var quality := 2
var current := 0
var goto_hub := false
var last_report := {}
var args := {}
var _img := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("night"): night = clampi(int(args.night) - 1, 0, NIGHTS.size() - 1)
	if args.has("sans"): embers = false
	reset()
	if not args.has("bot"):
		load_game()
	apply_volume()
	apply_volume.call_deferred()

func reset() -> void:
	lumens = 0
	unlocked = 0
	cycle = 0
	done = []
	for o in OPS:
		ups[o.id] = [0, 0, 0]
	C.reset()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE)

func save_game() -> void:
	if args.has("bot") or args.has("nosave"):
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lumens": lumens, "unlocked": unlocked, "done": done, "ups": ups, "hard": hard, "volume": volume, "quality": quality, "embers": embers, "music": vol_music, "fx": vol_fx, "quake": quake, "cycle": cycle, "ver": 4, "camp": C.to_dict()}))

func load_game() -> void:
	if not has_save():
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if typeof(d) != TYPE_DICTIONARY:
		return
	lumens = int(d.get("lumens", 0))
	unlocked = maxi(0, int(d.get("unlocked", 0)))
	for x in d.get("done", []):
		done.append(int(x))
	var u: Dictionary = d.get("ups", {})
	for k in ups:
		if u.has(k) and u[k].size() == 3:
			ups[k] = [int(u[k][0]), int(u[k][1]), int(u[k][2])]
	if int(d.get("ver", 1)) < 2:
		# Ancienne campagne à cinq missions : on replace la progression.
		var old := [0, 1, 3, 5, 9]
		done = done.map(func(x): return old[clampi(x, 0, 4)])
		unlocked = 9 if done.has(9) else [0, 1, 2, 4, 6][clampi(unlocked, 0, 4)]
	C.from_dict(d.get("camp", {}))
	if int(d.get("ver", 1)) < 3:
		# Campagne à dix missions : deux nouvelles s'intercalent (rangs 6 et 9).
		var to := [0, 1, 2, 3, 4, 5, 7, 8, 10, 11]
		done = done.map(func(x): return to[clampi(x, 0, 9)])
		unlocked = [0, 1, 2, 3, 4, 5, 6, 8, 9, 11][clampi(unlocked, 0, 9)]
		if C.pending >= 0: C.pending = to[clampi(C.pending, 0, 9)]
	unlocked = clampi(unlocked, 0, MISSIONS.size() - 1)
	hard = bool(d.get("hard", false))
	volume = float(d.get("volume", 0.8))
	quality = int(d.get("quality", 2))
	embers = bool(d.get("embers", true))
	vol_music = float(d.get("music", 0.8))
	vol_fx = float(d.get("fx", 1.0))
	quake = bool(d.get("quake", true))
	cycle = int(d.get("cycle", 0))
	# Campagne d'avant les scènes : on ne rejoue pas ce qui est déjà vécu.
	if int(d.get("ver", 1)) < 4: C.told = done.filter(func(x): return x < 11)

func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	for q in [["Musique", vol_music], ["Effets", vol_fx]]:
		var b := AudioServer.get_bus_index(q[0])
		if b >= 0: AudioServer.set_bus_volume_db(b, linear_to_db(maxf(q[1], 0.0001)))

## Nouvelle boucle : l'équipe, les armes et les lanternes restent, la ville retombe dans le noir.
func next_cycle() -> void:
	cycle += 1
	done = []
	unlocked = 0
	C.renew()
	save_game()

func complete(idx: int, pay: int) -> void:
	lumens += pay
	if not done.has(idx):
		done.append(idx)
		if C.EVENTS.has(idx): C.pending = idx
	unlocked = clampi(maxi(unlocked, idx + 1), 0, MISSIONS.size() - 1)

func img(n: String) -> Texture2D:
	if not _img.has(n):
		var p := "res://assets/img/%s.png" % n
		_img[n] = load(p) if ResourceLoader.exists(p) else null
	return _img[n]

func font(weight := 400) -> Font:
	var k := "font%d" % weight
	if not _img.has(k):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Noto Sans"])
		f.font_weight = weight
		_img[k] = f
	return _img[k]
