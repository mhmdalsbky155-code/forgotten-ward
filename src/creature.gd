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
var _step_t := 0.0
var _model: Node3D
var _anim: AnimationPlayer
var _walk_anim := ""
var _base_y := 0.0
var _blob: MeshInstance3D = null
var _idle_anim := ""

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
	_add_blob()

# contact shadow: a soft dark disc on the floor under her, so she is planted in
# the room instead of pasted on top of it. Generated, no texture files.
func _add_blob() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.78))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = gt
	m.albedo_color = Color(1, 1, 1, 1)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.35, 1.35)
	_blob = MeshInstance3D.new()
	_blob.mesh = pm
	_blob.material_override = m
	_blob.rotation.x = -PI / 2.0
	_blob.position = Vector3(0, 0.025, 0)
	_blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blob)

func _build() -> void:
	body = Node3D.new()
	add_child(body)
	if _build_model():
		return
	# hunched, head down, gown to the floor so she seems to drift rather than walk
	body.rotation.x = 0.08
	# gown: narrow shoulders, long skirt
	_mesh_capsule(body, Vector3(0, 1.05, 0), 0.115, 0.66, "gown")
	_mesh_box(body, Vector3(0, 0.5, 0), Vector3(0.42, 0.95, 0.24), "gown")
	_mesh_box(body, Vector3(-0.09, 0.09, 0.01), Vector3(0.2, 0.18, 0.23), "gown")
	_mesh_box(body, Vector3(0.1, 0.07, 0.01), Vector3(0.18, 0.14, 0.23), "gown")
	# blood: thin stains down the front, soaked hem
	_mesh_box(body, Vector3(0.02, 0.86, 0.122), Vector3(0.15, 0.16, 0.012), "gown_blood")
	_mesh_box(body, Vector3(-0.03, 0.7, 0.123), Vector3(0.045, 0.34, 0.012), "gown_blood")
	_mesh_box(body, Vector3(0.05, 0.6, 0.123), Vector3(0.03, 0.46, 0.012), "gown_blood")
	_mesh_box(body, Vector3(-0.1, 0.55, 0.123), Vector3(0.025, 0.22, 0.012), "gown_blood")
	_mesh_box(body, Vector3(0.12, 0.48, 0.122), Vector3(0.028, 0.3, 0.012), "gown_blood")
	_mesh_box(body, Vector3(0.0, 0.12, 0.0), Vector3(0.43, 0.09, 0.25), "gown_blood")
	# neck and head, tipped forward and to one side
	_mesh_box(body, Vector3(0, 1.4, 0.02), Vector3(0.07, 0.12, 0.07), "skin_pale")
	var head_node := Node3D.new()
	head_node.position = Vector3(0, 1.52, 0.05)
	head_node.rotation = Vector3(0.14, 0.0, 0.12)
	body.add_child(head_node)
	head = _mesh_sphere(head_node, Vector3.ZERO, 0.112, "skin_pale")
	# sunken eye hollows and a slack jaw
	_mesh_box(head_node, Vector3(-0.042, 0.015, 0.088), Vector3(0.032, 0.04, 0.016), "dark")
	_mesh_box(head_node, Vector3(0.042, 0.015, 0.088), Vector3(0.032, 0.04, 0.016), "dark")
	_mesh_box(head_node, Vector3(0, -0.06, 0.092), Vector3(0.042, 0.03, 0.014), "dark")
	# wet hair: cap, fringe over the brow, long strands either side of the face
	hair = _mesh_sphere(head_node, Vector3(0, 0.03, -0.012), 0.115, "hair")
	_mesh_box(head_node, Vector3(0, 0.085, 0.04), Vector3(0.2, 0.05, 0.08), "hair")
	_mesh_box(head_node, Vector3(-0.1, -0.12, -0.01), Vector3(0.05, 0.4, 0.12), "hair")
	_mesh_box(head_node, Vector3(0.1, -0.13, -0.01), Vector3(0.05, 0.44, 0.12), "hair")
	_mesh_box(body, Vector3(0, 1.28, -0.1), Vector3(0.24, 0.6, 0.08), "hair")
	_mesh_box(body, Vector3(-0.09, 1.06, -0.11), Vector3(0.1, 0.5, 0.07), "hair")
	_mesh_box(body, Vector3(0.09, 1.02, -0.11), Vector3(0.1, 0.56, 0.07), "hair")
	# long arms hanging past the knee, thin
	_arm_l = _limb(body, Vector3(-0.165, 1.31, 0), 0.04, 0.8, "skin_pale")
	_arm_r = _limb(body, Vector3(0.165, 1.31, 0), 0.04, 0.8, "skin_pale")
	_mesh_box(_arm_l, Vector3(0, -0.85, 0.01), Vector3(0.075, 0.13, 0.055), "skin_pale")
	_mesh_box(_arm_r, Vector3(0, -0.85, 0.01), Vector3(0.075, 0.13, 0.055), "skin_pale")
	# bare feet under the hem
	_leg_l = _limb(body, Vector3(-0.08, 0.62, 0), 0.055, 0.6, "skin_pale")
	_leg_r = _limb(body, Vector3(0.08, 0.62, 0), 0.055, 0.6, "skin_pale")
	_mesh_box(_leg_l, Vector3(0, -0.63, 0.05), Vector3(0.09, 0.05, 0.2), "skin_pale")
	_mesh_box(_leg_r, Vector3(0, -0.63, 0.05), Vector3(0.09, 0.05, 0.2), "skin_pale")

# real rigged CC0 character (Quaternius animated zombie female) instead of
# primitives. Falls back to the box body if the model is missing.
# real CC0 model: mint.gg "Zombie Woman Character", a realistic horror sculpt
# with its own textures. It is a static mesh (the animated version of it is a
# paid add-on), so she moves with a slow shamble driven here.
func _build_model() -> bool:
	var packed = load("res://models/zombie_woman_real.glb")
	if packed == null:
		return false
	var inst: Node3D = packed.instantiate()
	if inst == null:
		return false
	body.add_child(inst)
	_model = inst
	var meshes: Array = []
	_collect_meshes(inst, meshes)
	if meshes.is_empty():
		return false
	# scale her to a 1.72 m woman and stand her feet on the floor
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for mi in meshes:
		var aabb: AABB = mi.get_aabb()
		lo = Vector3(minf(lo.x, aabb.position.x), minf(lo.y, aabb.position.y), minf(lo.z, aabb.position.z))
		hi = Vector3(maxf(hi.x, aabb.end.x), maxf(hi.y, aabb.end.y), maxf(hi.z, aabb.end.z))
	# the gown is a clean white sculpt: under a torch it reads as a glowing
	# cutout. Pull the albedo down and the roughness up so she sits in the dark.
	for mi2 in meshes:
		var mm: MeshInstance3D = mi2
		for si in mm.get_surface_override_material_count():
			var sm := mm.get_surface_override_material(si)
			if sm is StandardMaterial3D:
				var d: StandardMaterial3D = sm.duplicate()
				d.albedo_color = Color(0.52, 0.5, 0.47) * Color(d.albedo_color.r, d.albedo_color.g, d.albedo_color.b, 1.0)
				d.roughness = 0.92
				d.metallic = 0.0
				mm.set_surface_override_material(si, d)
		if mm.mesh != null:
			for si2 in mm.mesh.get_surface_count():
				var sm2 := mm.get_active_material(si2)
				if sm2 is StandardMaterial3D and mm.get_surface_override_material(si2) == null:
					var d2: StandardMaterial3D = sm2.duplicate()
					d2.albedo_color = Color(0.52, 0.5, 0.47)
					d2.roughness = 0.92
					d2.metallic = 0.0
					mm.set_surface_override_material(si2, d2)
	var h: float = maxf(0.2, hi.y - lo.y)
	var s: float = 1.72 / h
	inst.scale = Vector3(s, s, s)
	inst.position.y = -lo.y * s
	_base_y = inst.position.y
	var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
	if ap != null:
		_anim = ap
		for nm in ap.get_animation_list():
			var l := str(nm).to_lower()
			if l.contains("walk") and not l.contains("carry"):
				_walk_anim = str(nm)
			elif l.contains("idle"):
				_idle_anim = str(nm)
		if _idle_anim != "":
			ap.play(_idle_anim)
	return true

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skeleton(c)
		if r != null:
			return r
	return null

func _collect_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D and n.mesh != null:
		out.append(n)
	for c in n.get_children():
		_collect_meshes(c, out)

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
		# advance only when not seen, steering around walls instead of grinding
		# into them
		var dir_xz := _steer(Vector3(to_player.x, 0, to_player.z).normalized())
		velocity.x = dir_xz.x * speed
		velocity.z = dir_xz.z * speed
		if not is_on_floor():
			velocity.y -= 16.0 * delta
		move_and_slide()
		_animate(delta, velocity.length())
		_steps(delta, velocity.length())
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

# try the straight line first, then fan out to either side until a direction is
# clear for the next metre. Cheap, but enough that she follows corridors.
func _steer(want: Vector3) -> Vector3:
	if want.length_squared() < 0.0001:
		return Vector3.ZERO
	var space := get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3(0, 1.0, 0)
	for ang in [0.0, 0.45, -0.45, 0.9, -0.9, 1.35, -1.35, 1.9, -1.9]:
		var d := want.rotated(Vector3.UP, ang)
		var q := PhysicsRayQueryParameters3D.create(from, from + d * 1.1, 1)
		q.exclude = [get_rid()]
		if space.intersect_ray(q).is_empty():
			return d
	return want

func _steps(delta: float, move_speed: float) -> void:
	if move_speed < 0.15:
		return
	_step_t += delta
	if _step_t < 0.62:
		return
	_step_t = 0.0
	Audio.play_3d(self, Vector3(0, 0.1, 0), "step_concrete_" + str(1 + randi() % 4), clampf(-4.0 - _dist * 1.8, -40.0, -4.0))

func _look_at(p: Vector3) -> void:
	var d := p - global_position
	rotation.y = atan2(d.x, d.z)

func _animate(delta: float, move_speed: float) -> void:
	if _anim != null:
		var want := _walk_anim if move_speed > 0.12 else _idle_anim
		if want != "" and _anim.current_animation != want:
			_anim.play(want, 0.25)
		if _anim.current_animation == _walk_anim and _anim.get_animation(_walk_anim) != null:
			_anim.speed_scale = clampf(move_speed / 1.0, 0.5, 1.6)
		else:
			_anim.speed_scale = 0.85
		if head != null:
			head.rotation.z = 0.0
		return
	_walk_phase += delta * (2.2 + move_speed * 2.0)
	if _model != null:
		# no rig: a slow drag, weight shifting side to side, head lolling
		var t := _walk_phase * 0.5
		_model.position.y = _base_y + absf(sin(t * 1.7)) * 0.022 * clampf(move_speed, 0.0, 1.5)
		_model.rotation.z = sin(t) * 0.035
		_model.rotation.x = 0.05 + sin(t * 1.3) * 0.02
		_model.rotation.y = sin(t * 0.7) * 0.06
		return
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
