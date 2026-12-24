class_name Guns
## Les douze armes : modèle peint (assets/arm), posture de tir et aspect du coup de feu. Les dégâts et portées sont dans arms.gd.

## tip : bout du canon. hold : posture. fx : trait, arc, rayon, flamme. col : couleur du tir. w : épaisseur. len : longueur du trait.
const M := {
	"fanal": {"tip": Vector3(0, 0.055, 0.74), "hold": "", "fx": "arc", "col": Color(1.0, 0.62, 0.18), "w": 0.05, "flash": 2.2},
	"mascaret": {"tip": Vector3(0, 0.07, 0.75), "hold": "", "fx": "trait", "col": Color(0.45, 1.0, 0.85), "w": 0.07, "len": 0.7, "flash": 5.0, "red": 0.5, "puff": 0.9},
	"vingtdeux": {"tip": Vector3(0, 0.06, 0.48), "hold": "", "fx": "trait", "col": Color(1.0, 0.32, 0.22), "w": 0.055, "len": 0.55, "flash": 1.2, "red": 0.7},
	"cormoran": {"tip": Vector3(0, 0.06, 1.30), "hold": "", "fx": "rayon", "col": Color(0.45, 0.75, 1.0), "w": 0.05, "time": 0.45, "flash": 3.2},
	"aiguille": {"tip": Vector3(0, 0.068, 0.58), "hold": "_poing", "fx": "trait", "col": Color(0.5, 1.0, 1.0), "w": 0.022, "len": 1.1, "flash": 0.0},
	"veilleuse": {"tip": Vector3(0, 0.066, 0.70), "hold": "", "fx": "trait", "col": Color(1.0, 0.75, 0.5), "w": 0.035, "len": 1.6, "flash": 1.4, "red": 0.7},
	"crecelle": {"tip": Vector3(0, 0.04, 0.85), "hold": "_hanche", "fx": "trait", "col": Color(1.0, 0.85, 0.25), "w": 0.045, "len": 2.6, "flash": 2.4, "red": 1.0, "rotor": 0.04},
	"chalumeau": {"tip": Vector3(0, 0.07, 0.80), "hold": "_hanche", "fx": "flamme", "col": Color(1.0, 0.45, 0.08), "w": 0.0, "flash": 1.6, "red": 1.0},
	"foudre": {"tip": Vector3(0, 0.055, 0.88), "hold": "", "fx": "arc", "col": Color(0.65, 0.35, 1.0), "w": 0.075, "flash": 4.0},
	"verrier": {"tip": Vector3(0, 0.12, 0.82), "hold": "_epaule", "fx": "trait", "col": Color(0.35, 1.0, 0.6), "w": 0.1, "flash": 4.0, "puff": 1.3},
	"meridien": {"tip": Vector3(0, 0.055, 1.0), "hold": "", "fx": "rayon", "col": Color(1.0, 0.85, 0.35), "w": 0.11, "time": 0.3, "flash": 4.0},
	"petard": {"tip": Vector3(0, 0.02, 0.26), "hold": "_poing", "fx": "trait", "col": Color(1.0, 0.6, 0.2), "w": 0.05, "flash": 0.0},
}
## Les ennemis portent les armes que l'on peut leur prendre.
const LIKE := {"guard": "veilleuse", "heavy": "crecelle"}
static var _c := {}

static func name_of(id: String) -> String:
	id = LIKE.get(id, id)
	return id if M.has(id) else "veilleuse"

static func model(id: String) -> Dictionary:
	id = name_of(id)
	if not _c.has(id):
		var p := Prop.make(id, 1.0, "arm")
		_c[id] = {"mesh": p.mesh, "mat": p.material_override, "tip": M[id].tip, "hold": M[id].hold}
		p.free()
	return _c[id]
