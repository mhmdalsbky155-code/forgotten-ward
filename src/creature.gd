class_name Creature
extends CharacterBody3D

# The woman. She advances only when you are not looking, freezes in the torch
# beam, and takes you back to the last checkpoint if she reaches you.

var main: Node = null
var body: Node3D
var head: MeshInstance3D
var hair: MeshInstance3D
var speed := 0.95
var active := false
var frozen_by_light := 0.0
var _whisper: AudioStreamPlayer3D
var _breath: AudioStreamPlayer3D
var _dist := 999.0
var _attack_cd := 0.0
var _walk_phase := 0.0
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _torch_hint := 0.0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	cs.shape = cap
	cs.position = Vector3(0, 0.88, 0)
	add_child(cs)
	_build()
	_whisper = Audio.loop_player(self, "whisper", -60.0, Vector3(0, 1.4, 0))
	_breath = Audio.loop_player(self, "breath_loop", -60.0, Vector3(0, 1.4, 0))
	visible = false

func _build() -> void:
	body = Node3D.new()
	add_child(body)
	# long gown, thin frame, bare feet
	_mesh_capsule(body, Vector3(0, 0.95, 0), 0.19, 0.85, "gown")
	_mesh_box(body, Vector3(0, 0.55, 0), Vector3(0.42, 0.55, 0.26), "gown")
	_mesh_box(body, Vector3(0, 0.35, 0.02), Vector3(0.46, 0.18, 0.28), "gown_blood")
	_mesh_box(body, Vector3(0, 1.42, 0), Vector3(0.09, 0.12, 0.09), "skin_pale")
	head = _mesh_sphere(body, Vector3(0, 1.57, 0.01), 0.115, "skin_pale")
	hair = _mesh_sphere(body, Vector3(0, 1.61, -0.02), 0.14, "hair")
	_mesh_box(body, Vector3(0, 1.5, 0.08), Vector3(0.23, 0.26, 0.06), "hair")
	_mesh_box(body, Vector3(0, 1.34, -0.11), Vector3(0.26, 0.5, 0.1), "hair")
	_mesh_box(body, Vector3(-0.1, 1.28, 0.06), Vector3(0.08, 0.5, 0.06), "hair")
	_mesh_box(body, Vector3(0.1, 1.24, 0.06), Vector3(0.08, 0.6, 0.06), "hair")
	_arm_l = _limb(body, Vector3(-0.24, 1.36, 0), 0.05, 0.62, "skin_pale")
	_arm_r = _limb(body, Vector3(0.24, 1.36, 0), 0.05, 0.62, "skin_pale")
	_leg_l = _limb(body, Vector3(-0.09, 0.72, 0), 0.07, 0.7, "skin_pale")
	_leg_r = _limb(body, Vector3(0.09, 0.72, 0), 0.07, 0.7, "skin_pale")
	# dark hollows where the eyes should be
	_mesh_box(body, Vector3(-0.045, 1.58, 0.1), Vector3(0.03, 0.03, 0.02), "dark")
	_mesh_box(body, Vector3(0.045, 1.58, 0.1), Vector3(0.03, 0.03, 0.02), "dark")

func _mesh_capsule(parent: Node3D, pos: Vector3, radius: float, height: float, mat: String) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 5
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Mats.get_mat(mat)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _mesh_sphere(parent: Node3D, pos: Vector3, rad: float, mat: String) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 12
	sm.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = Mats.get_mat(mat)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _mesh_box(parent: Node3D, pos: Vector3, size: Vector3, mat: String) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = Mats.get_mat(mat)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _limb(parent: Node3D, pos: Vector3, radius: float, length: float, mat: String) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = length
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Mats.get_mat(mat)
	mi.position = Vector3(0, -length * 0.5, 0)
	pivot.add_child(mi)
	return pivot

func place(pos: Vector3) -> void:
	global_position = pos
	visible = true
	active = true

func _physics_process(delta: float) -> void:
	if not active or main == null:
		return
	var p = main.player
	if p == null:
		return
	var to_player: Vector3 = p.global_position - global_position
	_dist = to_player.length()
	if _dist > 40.0:
		_reposition()
		return
	# is the player looking at her, with the torch on?
	var fwd: Vector3 = -p.cam_pivot.global_transform.basis.z
	var dir: Vector3 = -to_player.normalized()
	var facing: float = fwd.dot(-to_player.normalized() * -1.0)
	var looked_at := fwd.dot(to_player.normalized()) > 0.72
	if looked_at and p.torch_on:
		frozen_by_light = 1.6
		if _torch_hint < 3.0:
			_torch_hint += delta
			if _torch_hint > 1.2 and main.hud != null:
				main.hud.toast("She does not like the light.")
	if frozen_by_light > 0.0:
		frozen_by_light -= delta
		_animate(delta, 0.0)
	else:
		# advance only when not seen
		var dir_xz := Vector3(to_player.x, 0, to_player.z).normalized()
		velocity.x = dir_xz.x * speed
		velocity.z = dir_xz.z * speed
		if not is_on_floor():
			velocity.y -= 16.0 * delta
		move_and_slide()
		_animate(delta, velocity.length())
		if _dist < 2.0:
			_look_at(p.global_position)
	# audio by distance
	if _whisper != null:
		_whisper.volume_db = clampf(-6.0 - _dist * 1.6, -60.0, -6.0)
	if _breath != null:
		_breath.volume_db = clampf(-10.0 - _dist * 2.0, -60.0, -10.0)
	# attack
	_attack_cd = maxf(0.0, _attack_cd - delta)
	if _dist < 1.3 and _attack_cd <= 0.0:
		_attack_cd = 8.0
		main.creature_attack()

func _look_at(p: Vector3) -> void:
	var d := p - global_position
	rotation.y = atan2(d.x, d.z)

func _animate(delta: float, move_speed: float) -> void:
	_walk_phase += delta * (2.2 + move_speed * 2.0)
	var sw := sin(_walk_phase) * 0.5
	if _leg_l != null:
		_leg_l.rotation.x = sw
		_leg_r.rotation.x = -sw
		_arm_l.rotation.x = -sw * 0.5
		_arm_r.rotation.x = sw * 0.5
	body.position.y = absf(sin(_walk_phase * 2.0)) * 0.02
	if head != null:
		head.rotation.z = sin(_walk_phase * 0.5) * 0.12

func _reposition() -> void:
	# she waits further down the corridor, ahead of where the player is heading
	var p = main.player
	var fwd: Vector3 = -p.cam_pivot.global_transform.basis.z
	var target: Vector3 = p.global_position + Vector3(fwd.x, 0, fwd.z).normalized() * 16.0
	target.y = p.global_position.y
	global_position = target
	visible = true

func disappear() -> void:
	active = false
	visible = false
