class_name Puppet
extends Node3D
## Personnage 3D peint : squelette animé, foulée calée sur la vitesse au sol, buste qui vise pendant que les jambes marchent.

const SCALE := 1.3
const LOOPS := ["idle", "walk", "run", "aim", "aimwalk", "stun", "work", "cower", "aim_hanche", "aimwalk_hanche", "aim_poing", "aimwalk_poing", "aim_epaule", "aimwalk_epaule"]
## Vitesse au sol des clips, en mètres du modèle : foulée / durée.
const PACE := {"walk": 1.42 / 1.02, "run": 2.55 / 0.66, "aimwalk": 1.05 / 0.92}

static var _mats := {}
static var _src := {}      # modèles gardés en mémoire : déchargés, ils reviendraient sans leurs réglages
static var _ink: ShaderMaterial
var skel: Skeleton3D
var ap: AnimationPlayer
var mesh: MeshInstance3D
var root: Node3D
var hold: BoneAttachment3D
var gun: MeshInstance3D
var gun_id := ""
var hold_ := ""      # posture de l'arme : _hanche, _poing, _epaule, ou rien pour l'épaulé ordinaire
var muzzle: Node3D
var clip := ""
var shot_t := 9.0
var ges := 0.0
var heat := 0.0      # chaleur de l'arme : monte à chaque tir
var whirl := 0.0     # vitesse des canons tournants
var spin := 0.0
var lower := 0.0
var lean := 0.0
var last := Vector3.INF
var dir := Vector3.ZERO
var yaw0 := 0.0
var still := 0.0
var owed := 0.0
var k := 1.0
var _b := {}

static func ink() -> ShaderMaterial:
	if _ink == null:
		_ink = ShaderMaterial.new()
		_ink.shader = load("res://shaders/ink.gdshader")
	return _ink

static func make(who: String) -> Puppet:
	var p := Puppet.new()
	if not _src.has(who): _src[who] = load("res://assets/ppl/%s.glb" % who)
	p.root = _src[who].instantiate()
	p.add_child(p.root)
	p.root.rotation.y = PI
	p.root.scale = Vector3.ONE * SCALE
	p.skel = p.root.find_children("*", "Skeleton3D", true, false)[0]
	p.mesh = p.root.find_children("*", "MeshInstance3D", true, false)[0]
	p.ap = p.root.find_children("*", "AnimationPlayer", true, false)[0]
	if not _mats.has(who):
		var q := ShaderMaterial.new()
		q.shader = load("res://shaders/puppet.gdshader")
		q.set_shader_parameter("paint", load("res://assets/ppl/%s.png" % who))
		q.set_shader_parameter("gloss", {"guard": 0.7, "heavy": 0.8, "vingtdeux": 1.0, "civ_a": 0.8}.get(who, 0.35))
		q.next_pass = ink()
		_mats[who] = q
	# À chaque création, jamais une seule fois : sans boucle, la marche se fige après deux pas.
	for a in LOOPS:
		if p.ap.has_animation(a): p.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	p.mesh.material_override = _mats[who]
	p.mesh.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.6), Vector3(3.2, 2.7, 3.2))
	p.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.ap.deterministic = true
	for b in ["Root", "pelvis", "spine_01", "arme"]: p._b[b] = p.skel.find_bone(b)
	p.k = p.skel.get_bone_global_rest(p._b.pelvis).origin.y / 0.87
	p.hold = BoneAttachment3D.new()
	p.hold.bone_name = "arme"
	p.skel.add_child(p.hold)
	p.gun = MeshInstance3D.new()
	p.gun.transform = Transform3D(p.skel.get_bone_global_rest(p._b.arme).basis.orthonormalized().inverse(), Vector3.ZERO)
	p.gun.scale = Vector3.ONE * 1.12      # un peu plus grande que nature : lisible de haut
	p.hold.add_child(p.gun)
	p.muzzle = Node3D.new()
	p.gun.add_child(p.muzzle)
	p._play("idle", 0.0)
	p.ap.seek(randf() * 3.0, true)
	return p

func set_instance_shader_parameter(n: StringName, v: Variant) -> void:
	mesh.set_instance_shader_parameter(n, v)
	if n != &"tint": gun.set_instance_shader_parameter(n, v)

func layer(n: int) -> void:
	mesh.layers = n
	gun.layers = n

func arm(id: String) -> void:
	if id == gun_id: return
	gun_id = id
	gun.visible = id != ""
	if id == "": return
	var g := Guns.model(id)
	gun.mesh = g.mesh
	gun.material_override = g.mat
	hold_ = g.hold
	muzzle.position = g.tip

func _play(n: String, blend := 0.16) -> void:
	if n in ["aim", "shoot", "aimwalk"] and ap.has_animation(n + hold_): n += hold_
	if n == clip or not ap.has_animation(n): return
	# De la marche à la course, le pied d'appui reste le même.
	var ph := -1.0
	if PACE.has(n.get_slice("_", 0)) and PACE.has(clip.get_slice("_", 0)): ph = ap.current_animation_position / ap.current_animation_length
	clip = n
	ap.play(n, blend)
	if ph >= 0.0: ap.seek(ph * ap.current_animation_length)

func shot() -> void:
	shot_t = 0.0
	heat = minf(1.0, heat + 0.28)
	whirl = 26.0

func gesture() -> void:
	ges = 1.7

## Avance l'animation de d secondes. seen : dans le champ de la caméra.
func drive(u: Unit, d: float, seen: bool) -> void:
	shot_t += d
	ges = maxf(0.0, ges - d)
	owed += d
	if not seen or d <= 0.0: return
	d = minf(owed, 0.25)
	owed = 0.0
	if heat > 0.0:
		heat = maxf(0.0, heat - d * (0.9 if shot_t < 0.5 else 0.55))
		gun.set_instance_shader_parameter(&"heat", heat)
	if whirl > 0.0 and gun_id != "":
		whirl = maxf(0.0, whirl - d * 13.0)
		if Guns.M[Guns.name_of(gun_id)].has("rotor"):
			spin = fmod(spin + whirl * d, TAU)
			gun.set_instance_shader_parameter(&"spin", spin)
	var rate := 1.0
	var want := 0.0
	var step := (u.position - last) if last != Vector3.INF else Vector3.ZERO
	last = u.position
	step.y = 0.0
	if step.length() > 0.002 and step.length() < 3.0: dir = dir.lerp(step.normalized(), 1.0 - exp(-14.0 * d))
	var armed := gun_id != ""
	var aiming: bool = armed and u.alive and (shot_t < 1.1 or (is_instance_valid(u.target) and u.target.alive and u.position.distance_to(u.target.position) < u.st.range * 1.1))
	if not u.alive:
		still = still + d if clip.begins_with("death") else 0.0
		if still > 1.5: return
		_play("death_a" if u.idx % 2 == 0 else "death_b", 0.12)
	elif u.stun > 0.0: _play("stun")
	elif not u.moving and u.job.has("obj") and u.job.obj.get("prog", 0.0) > 0.0: _play("work", 0.25)
	elif u.moving:
		var v: float = u._speed() / (SCALE * k)
		var n: String = "aimwalk" if aiming else ("run" if v > (2.0 if clip == "run" else 2.3) else "walk")
		rate = clampf(v / float(PACE[n]), 0.45, 2.4)
		if aiming and v > 2.6:      # tir en pleine course : jambes de course, buste en joue
			rate = clampf(v / PACE.aimwalk, 0.45, 2.0)
		if aiming and dir.length() > 0.3:
			want = wrapf(atan2(-dir.x, -dir.z) - u.facing, -PI, PI)
			if absf(want) > 1.75:
				want -= signf(want) * PI
				rate = -rate
		_play(n)
	elif aiming:
		if shot_t < d * 1.5 and shot_t < 0.12:
			_play("shoot", 0.03)
			ap.seek(0.0)
		elif not clip.begins_with("shoot") or shot_t > 0.3: _play("aim", 0.14)
	elif ges > 0.0: _play("call", 0.12)
	elif u.team == "civ" and u.panic > 0.0 and ap.has_animation("cower"): _play("cower", 0.3)
	else: _play("idle", 0.22)
	ap.speed_scale = rate
	ap.advance(d)
	if not armed or u.team == "civ" and not aiming: gun.visible = false
	elif u.alive or fmod(still, 1.0) >= 0.0: gun.visible = clip != "work"
	# Bassin tourné vers la marche, buste ramené vers la cible.
	lower = lerp_angle(lower, clampf(want, -1.35, 1.35), 1.0 - exp(-12.0 * d))
	var turn := wrapf(u.facing - yaw0, -PI, PI) / d
	yaw0 = u.facing
	lean = lerpf(lean, clampf(turn * 0.035, -0.14, 0.14) if u.moving and u.alive else 0.0, 1.0 - exp(-7.0 * d))
	root.rotation = Vector3(0.0, PI + lower, lean)
	if absf(lower) > 0.02: _twist(-lower)

func _twist(a: float) -> void:
	var q := Basis(Vector3.UP, a)
	var p := skel.get_bone_global_pose(_b.pelvis).basis.orthonormalized()
	var piv := skel.get_bone_global_pose(_b.spine_01).origin
	var g := skel.get_bone_global_pose(_b.arme)
	skel.set_bone_pose_rotation(_b.spine_01, (p.inverse() * q * p * Basis(skel.get_bone_pose_rotation(_b.spine_01))).get_rotation_quaternion())
	g = skel.get_bone_global_pose(_b.Root).affine_inverse() * Transform3D(q * g.basis, piv + q * (g.origin - piv))
	skel.set_bone_pose_position(_b.arme, g.origin)
	skel.set_bone_pose_rotation(_b.arme, g.basis.get_rotation_quaternion())
