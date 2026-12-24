class_name Prop
extends MeshInstance3D
## Objets en 3D : mobilier (assets/prop) et armes (assets/arm, faites par tools/people/guns.py).

static var _mesh := {}
static var _mat := {}

static func make(k: String, size := 1.0, from := "prop") -> Prop:
	var id := k
	k = from + "/" + k
	if not _mesh.has(k):
		var src: Node = load("res://assets/%s.glb" % k).instantiate()
		_mesh[k] = (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		src.free()
		var q := ShaderMaterial.new()
		q.shader = load("res://shaders/%s.gdshader" % ("arm" if from == "arm" else "puppet"))
		q.set_shader_parameter("paint", load("res://assets/%s.png" % k))
		if from == "arm":
			q.set_shader_parameter("mat", load("res://assets/%s_m.png" % k))
			q.set_shader_parameter("relief", load("res://assets/%s_n.png" % k))
			q.set_shader_parameter("tip", Guns.M[id].tip.z)
			q.set_shader_parameter("tir", Guns.M[id].get("red", 0.0))
			q.set_shader_parameter("rotor", Guns.M[id].get("rotor", 0.0))
		else: q.set_shader_parameter("gloss", 0.6)
		q.next_pass = Puppet.ink()
		_mat[k] = q
	var p := Prop.new()
	p.name = id
	p.mesh = _mesh[k]
	p.material_override = _mat[k]
	p.scale = Vector3.ONE * size
	p.set_instance_shader_parameter("base", 0.10)
	return p
