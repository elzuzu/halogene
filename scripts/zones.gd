class_name Zones
## Identité des quartiers : une architecture par île, une signature par carte.
## fac / shop / roof : numéros d'images dans assets/img/arch. ht : hauteurs mini et maxi. forme : silhouette des immeubles.
## lien : ce qui traverse les rues. repere : l'ouvrage propre à la carte, dressé près des objectifs.

const ISLES := [
	{"forme": "pignon", "shop": [4, 4, 0, 1], "roof": [4], "ht": [6.5, 12.5], "lien": "lampions", "part": 0.6, "lamp": Color(1.0, 0.6, 0.27),
		"mer": Color(0.008, 0.045, 0.055), "neon": [Color(1.0, 0.35, 0.08), Color(1.0, 0.12, 0.2), Color(1.0, 0.7, 0.3)], "cour": "cabanes", "bord": Color(0.9, 0.9, 0.95), "ads": false, "echelle": [6.0, 5.0]},
	{"forme": "conteneurs", "shop": [5, 5, 1], "roof": [5], "ht": [3.6, 10.0], "lien": "fanions", "part": 0.6, "lamp": Color(1.0, 0.66, 0.3),
		"mer": Color(0.006, 0.075, 0.08), "neon": [Color(0.1, 0.9, 0.8), Color(1.0, 0.45, 0.08), Color(1.0, 0.85, 0.2)], "cour": "caisses", "bord": Color(0.9, 0.55, 0.3), "ads": false, "echelle": [6.0, 6.0]},
	{"forme": "monument", "shop": [6, 6, 2], "roof": [6], "ht": [10.0, 20.0], "lien": "bannieres", "part": 0.55, "lamp": Color(1.0, 0.76, 0.5),
		"mer": Color(0.008, 0.03, 0.07), "neon": [Color(0.55, 0.75, 1.0), Color(1.0, 0.8, 0.45), Color(0.4, 0.55, 1.0)], "cour": "steles", "bord": Color(0.95, 0.72, 0.42), "ads": false, "echelle": [6.0, 8.0]},
	{"forme": "usine", "shop": [7, 7, 1], "roof": [7], "ht": [9.0, 16.0], "lien": "tuyaux", "part": 0.55, "lamp": Color(1.0, 0.5, 0.16),
		"mer": Color(0.012, 0.045, 0.04), "neon": [Color(1.0, 0.4, 0.05), Color(1.0, 0.15, 0.05), Color(1.0, 0.75, 0.1)], "cour": "tuyaux", "bord": Color(1.2, 0.8, 0.1), "ads": false, "echelle": [8.0, 6.0]},
	{"forme": "ivoire", "shop": [8, 8, 3], "roof": [8], "ht": [12.0, 26.0], "lien": "filaments", "part": 0.6, "lamp": Color(1.0, 0.82, 0.58),
		"mer": Color(0.012, 0.05, 0.085), "neon": [Color(1.0, 0.82, 0.45), Color(0.8, 0.92, 1.0), Color(1.0, 0.7, 0.3)], "cour": "jardins", "bord": Color(1.2, 0.85, 0.4), "ads": true, "echelle": [8.0, 6.0]},
]
const MAPS := {
	"allumage": {"fac": [8, 8, 9], "repere": "halle", "sol": Color(1.0, 0.95, 0.88)},
	"voix": {"fac": [9, 2, 9], "repere": "clocher", "sol": Color(0.95, 0.86, 1.0), "mur": Color(1.0, 0.88, 0.95), "lien": "votifs", "part": 0.75, "neon": [Color(0.75, 0.3, 1.0), Color(1.0, 0.3, 0.6), Color(1.0, 0.65, 0.35)]},
	"convoi": {"fac": [1, 9, 1], "shop": [1, 4, 1], "roof": [2, 0], "repere": "garage", "sol": Color(0.85, 0.88, 0.95), "ht": [9.0, 18.0], "forme": "hangar", "lien": "cables", "part": 0.5, "neon": [Color(1.0, 0.55, 0.05), Color(1.0, 0.1, 0.1), Color(0.95, 0.9, 0.8)], "ads": true},
	"passagere": {"fac": [10, 10, 11], "repere": "grue", "sol": Color(0.95, 1.0, 1.0)},
	"coffre": {"fac": [11, 11, 5], "repere": "gazometre", "sol": Color(1.1, 0.95, 0.75), "mur": Color(1.1, 1.0, 0.85), "lien": "votifs", "part": 0.5, "neon": [Color(1.0, 0.75, 0.2), Color(1.0, 0.5, 0.1), Color(0.2, 0.8, 0.9)]},
	"livre": {"fac": [12, 12, 13], "repere": "rotonde", "sol": Color(1.0, 0.98, 0.94)},
	"deserteurs": {"fac": [12, 0, 0], "shop": [6, 1, 2], "roof": [1, 0], "repere": "mirador", "sol": Color(0.8, 0.84, 0.9), "mur": Color(0.82, 0.86, 0.95), "ht": [9.0, 17.0], "forme": "caserne", "part": 0.75, "tissu": Color(0.42, 0.03, 0.04), "neon": [Color(1.0, 0.12, 0.08), Color(0.7, 0.85, 1.0), Color(1.0, 0.3, 0.1)]},
	"tours": {"fac": [13, 13, 4], "repere": "pylone", "sol": Color(0.6, 0.66, 0.85), "mur": Color(0.85, 0.92, 1.1), "ht": [11.0, 21.0], "lien": "cables", "part": 0.5, "neon": [Color(0.35, 0.5, 1.0), Color(0.6, 0.4, 1.0), Color(0.8, 0.9, 1.0)]},
	"courant": {"fac": [14, 14, 1], "repere": "turbine", "sol": Color(1.0, 1.0, 1.0)},
	"verre": {"fac": [9, 14, 9], "repere": "four", "sol": Color(0.95, 0.72, 0.6), "mur": Color(1.1, 0.8, 0.68), "forme": "usine", "neon": [Color(1.0, 0.3, 0.05), Color(1.0, 0.5, 0.1), Color(1.0, 0.12, 0.04)]},
	"maree": {"fac": [15, 15, 14], "roof": [7], "repere": "vanne", "sol": Color(0.8, 0.95, 0.98), "mur": Color(0.86, 1.0, 1.0), "forme": "digue", "neon": [Color(1.0, 0.6, 0.1), Color(0.2, 0.85, 0.8), Color(1.0, 0.2, 0.1)]},
	"zenith": {"fac": [16, 17, 16], "repere": "couronne", "sol": Color(1.0, 1.0, 1.0)},
}

static func of(map: String, isle: int) -> Dictionary:
	var z: Dictionary = ISLES[isle].duplicate()
	z.merge({"mur": Color.WHITE, "tissu": Color(0.03, 0.05, 0.16)})
	z.merge(MAPS.get(map, {}), true)
	z.isle = isle
	return z
