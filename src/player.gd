class_name Player
extends CharacterBody3D

# Player controller: first and third person, torch, footsteps, interaction.

const WALK := 2.3
const RUN := 4.1
const CROUCH_SPEED := 1.1
const USE_MODEL_BODY := true
const ACCEL := 12.0
const JUMP_V := 4.4
const EYE_H := 1.62
const CROUCH_H := 0.95

var main: Node = null
var cam_pivot: Node3D
var cam: Camera3D
var arm: SpringArm3D
var torch: SpotLight3D
var spill: OmniLight3D
var fill: OmniLight3D
var wide: SpotLight3D
var body: Node3D
var eye_point: Node3D

var third_person := true
var crouching := false
var sprinting := false
var torch_on := true
var battery := 1.0
var touch_move := Vector2.ZERO
var touch_look := Vector2.ZERO
var sens := 1.0
var invert_y := false
var frozen := false

var _bob := 0.0
var _step_dist := 0.0
var _walk_phase := 0.0
var _flicker_t := 0.0
var _interact_target: Node = null
var _ray: RayCast3D
var _cam_off_fp := Vector3(0, EYE_H, 0)
var _cam_off_tp := Vector3(0.62, 1.5, 0)
var _cam_dist := 2.8
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _torch_hand: Node3D
var _beam: MeshInstance3D
var _model: Node3D
var _anim: AnimationPlayer
var _walk_clip := ""
var _run_clip := ""
var _bone_att: BoneAttachment3D
var _body_model: Node3D = null
var _idle_t := 0.0
var _idle_clip := ""
var _step_player: AudioStreamPlayer3D
var _surfaces := ["floor_tile", "floor_lino", "floor_concrete", "floor_carpet", "wood"]

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.7
	cs.shape = cap
	cs.position = Vector3(0, 0.85, 0)
	add_child(cs)
	_build_body()
	_build_camera()
	_build_torch()
	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -2.6)
	_ray.collision_mask = 1 | 4
	_ray.collide_with_areas = true
	_ray.collide_with_bodies = true
	_ray.enabled = true
	_ray.position = Vector3(0, EYE_H, 0)
	add_child(_ray)
	_step_player = AudioStreamPlayer3D.new()
	_step_player.unit_size = 3.0
	_step_player.max_distance = 18.0
	add_child(_step_player)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_body() -> void:
	body = Node3D.new()
	body.name = "Body"
	add_child(body)
	# torso and hips
	_mesh_capsule(body, Vector3(0, 1.16, 0), 0.2, 0.62, "jacket")
	_mesh_box(body, Vector3(0, 0.86, 0), Vector3(0.36, 0.24, 0.24), "denim")
	_mesh_box(body, Vector3(0, 1.34, 0), Vector3(0.42, 0.12, 0.24), "jacket")
	# neck and head
	_mesh_box(body, Vector3(0, 1.42, 0), Vector3(0.1, 0.1, 0.1), "skin")
	_mesh_sphere(body, Vector3(0, 1.55, 0.015), 0.105, "skin")
	_mesh_sphere(body, Vector3(0, 1.585, -0.025), 0.112, "hair")
	# backpack
	_mesh_box(body, Vector3(0, 1.16, 0.17), Vector3(0.26, 0.34, 0.13), "denim")
	_mesh_box(body, Vector3(0, 1.3, 0.11), Vector3(0.28, 0.05, 0.08), "boot")
	# limbs on pivots so they swing from the joint
	_leg_l = _limb(body, Vector3(-0.1, 0.82, 0), 0.085, 0.78, "denim")
	_leg_r = _limb(body, Vector3(0.1, 0.82, 0), 0.085, 0.78, "denim")
	_arm_l = _limb(body, Vector3(-0.25, 1.36, 0), 0.06, 0.58, "jacket")
	_arm_r = _limb(body, Vector3(0.25, 1.36, 0), 0.06, 0.58, "jacket")
	_mesh_box(_arm_r, Vector3(0, -0.6, 0.02), Vector3(0.09, 0.1, 0.09), "skin")
	_mesh_box(_leg_l, Vector3(0, -0.82, 0.03), Vector3(0.12, 0.1, 0.24), "boot")
	_mesh_box(_leg_r, Vector3(0, -0.82, 0.03), Vector3(0.12, 0.1, 0.24), "boot")
	_torch_hand = Node3D.new()
	_torch_hand.position = Vector3(0, -0.62, 0.0)
	_arm_r.add_child(_torch_hand)
	if USE_MODEL_BODY:
		_build_model_body()
	_mesh_box(_torch_hand, Vector3(0, 0, -0.09), Vector3(0.06, 0.06, 0.2), "boot")
	_mesh_box(_torch_hand, Vector3(0, 0, -0.21), Vector3(0.075, 0.075, 0.05), "wood")

# real rigged CC0 body (Grab3D casual man, walk + run clips) instead of boxes.
# The primitive body stays in the tree as the torch mount and is made invisible.
func _build_model_body() -> void:
	var packed = load("res://models/man_rigged.glb")
	if packed == null:
		return
	var inst: Node3D = packed.instantiate()
	if inst == null:
		return
	add_child(inst)
	_model = inst
	var meshes: Array = []
	_collect(inst, meshes)
	if meshes.is_empty():
		return
	# hide the box body, keep its nodes so the torch still has a mount
	_hide_meshes(body)
	# scale from the skeleton and stand him on the floor
	var sk: Skeleton3D = null
	sk = _find_skel(inst)
	var lo := 1e9
	var hi := -1e9
	if sk != null:
		for b in sk.get_bone_count():
			var y: float = sk.get_bone_global_rest(b).origin.y
			lo = minf(lo, y)
			hi = maxf(hi, y)
	# the mesh is already 1.8 m tall; its bone rest pose is in centimetres, so it
	# must not be used for scaling
	inst.scale = Vector3.ONE
	inst.position = Vector3.ZERO
	# the mesh faces +Z; the player's forward is -Z
	inst.rotation.y = PI
	# put the torch in his right hand
	if sk != null:
		var att := BoneAttachment3D.new()
		sk.add_child(att)
		att.bone_name = "RightHand"
		_bone_att = att
		if _torch_hand != null and _torch_hand.get_parent() != null:
			_torch_hand.get_parent().remove_child(_torch_hand)
			att.add_child(_torch_hand)
			_torch_hand.position = Vector3(0, -0.05, 0)
			_torch_hand.rotation = Vector3.ZERO
	_body_model = inst
	var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
	if ap != null:
		_anim = ap
		for nm in ap.get_animation_list():
			var l := str(nm).to_lower()
			if l.contains("run"):
				_run_clip = str(nm)
			elif l.contains("walk"):
				_walk_clip = str(nm)
		# idle baked from the CC0 Universal Animation Library onto this rig
		var idle_res = load("res://anim/idle_torch.tres")
		if idle_res is Animation:
			var lib: AnimationLibrary = ap.get_animation_library("")
			if lib == null:
				lib = AnimationLibrary.new()
				ap.add_animation_library("", lib)
			lib.add_animation("idle_torch", idle_res)
			_idle_clip = "idle_torch"
		if _idle_clip != "":
			ap.play(_idle_clip)
			ap.seek(0.0, true)
		elif _walk_clip != "":
			# fallback: hold the walk at a natural stance
			ap.play(_walk_clip)
			ap.seek(0.9, true)
			ap.pause()

func _hide_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		n.visible = false
		return
	for c in n.get_children():
		_hide_meshes(c)

func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D and n.mesh != null:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null:
			return r
	return null

func _update_body_anim() -> void:
	if _anim == null:
		return
	var sp := Vector2(velocity.x, velocity.z).length()
	if sp < 0.2:
		if _idle_clip != "":
			if _anim.current_animation != _idle_clip:
				_anim.play(_idle_clip, 0.25)
			_anim.speed_scale = 1.0
			if not _anim.is_playing():
				_anim.play(_idle_clip)
			if _body_model != null:
				_body_model.rotation.x = 0.0
				_body_model.rotation.z = 0.0
				_body_model.position.y = 0.0
			return
		if _anim.is_playing():
			_anim.pause()
		# breathing on a frozen walk pose: he shifts his weight and his chest
		# lifts, so standing still is not a photograph
		_idle_t += get_physics_process_delta_time()
		if _body_model != null:
			var br := sin(_idle_t * 1.15)
			var sh := sin(_idle_t * 0.43)
			_body_model.rotation.x = br * 0.011
			_body_model.rotation.z = sh * 0.009
			_body_model.position.y = br * 0.006
		return
	if _body_model != null:
		_body_model.rotation.x = 0.0
		_body_model.rotation.z = 0.0
		_body_model.position.y = 0.0
	var clip := _run_clip if sp > 3.4 else _walk_clip
	if clip == "":
		return
	if _anim.current_animation != clip:
		_anim.play(clip, 0.2)
	if not _anim.is_playing():
		_anim.play(clip)
	_anim.speed_scale = clampf(sp / (4.2 if sp > 3.4 else 2.4), 0.6, 1.6)

func _limb(parent: Node3D, pos: Vector3, radius: float, length: float, mat: String) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = length
	cm.radial_segments = 10
	cm.rings = 4
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Mats.get_mat(mat)
	mi.position = Vector3(0, -length * 0.5, 0)
	pivot.add_child(mi)
	return pivot

func _mesh_box(parent: Node3D, pos: Vector3, size: Vector3, mat: String) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = Mats.get_mat(mat)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _mesh_capsule(parent: Node3D, pos: Vector3, radius: float, height: float, mat: String) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	cm.radial_segments = 12
	cm.rings = 6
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

func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, EYE_H, 0)
	add_child(cam_pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 2.6
	arm.collision_mask = 1
	arm.margin = 0.3
	arm.position = Vector3(0.55, 0.16, 0)
	arm.add_excluded_object(get_rid())
	cam_pivot.add_child(arm)
	cam = Camera3D.new()
	cam.fov = 74.0
	cam.near = 0.05
	cam.far = 45.0
	cam_pivot.add_child(cam)
	cam.current = true
	fill = OmniLight3D.new()
	fill.light_color = Color(0.55, 0.68, 0.9)
	fill.light_energy = 1.3
	fill.omni_range = 6.0
	fill.omni_attenuation = 1.6
	fill.position = Vector3(0, 0, 0)
	cam.add_child(fill)

func _build_torch() -> void:
	torch = SpotLight3D.new()
	torch.light_color = Color(1.0, 0.93, 0.84)
	torch.light_energy = 6.8
	torch.spot_range = 26.0
	torch.spot_angle = 27.0
	torch.spot_angle_attenuation = 1.25
	torch.spot_attenuation = 1.0
	torch.shadow_enabled = true
	torch.shadow_bias = 0.03
	torch.shadow_normal_bias = 1.4
	var cookie = load("res://textures/ui/torch_cookie.png")
	if cookie != null:
		torch.light_projector = cookie
	torch.position = Vector3(0, 0, 0)
	_torch_hand.add_child(torch)
	wide = SpotLight3D.new()
	wide.light_color = Color(0.9, 0.93, 1.0)
	wide.light_energy = 0.9
	wide.spot_range = 14.0
	wide.spot_angle = 52.0
	wide.spot_attenuation = 1.4
	wide.shadow_enabled = false
	wide.position = Vector3(0, 0, 0)
	_torch_hand.add_child(wide)
	spill = OmniLight3D.new()
	spill.light_color = Color(1.0, 0.85, 0.65)
	spill.light_energy = 0.4
	spill.omni_range = 3.2
	spill.omni_attenuation = 1.4
	spill.position = Vector3(0, 0, -0.4)
	_torch_hand.add_child(spill)
	# visible shaft in the air, so the torch is a beam and not a painted circle
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 1.25
	cyl.height = 9.0
	cyl.radial_segments = 18
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	beam.mesh = cyl
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.93, 0.82, 0.05)
	bm.disable_receive_shadows = true
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.rotation_degrees = Vector3(-90, 0, 0)
	beam.position = Vector3(0, 0, -4.5)
	beam.visible = false
	_torch_hand.add_child(beam)
	_beam = beam
	# dust hanging in the air
	var dust := CPUParticles3D.new()
	dust.amount = 130
	dust.lifetime = 7.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(3.2, 1.7, 4.5)
	dust.direction = Vector3(0, -1, 0)
	dust.spread = 40.0
	dust.gravity = Vector3(0, -0.02, 0)
	dust.initial_velocity_min = 0.01
	dust.initial_velocity_max = 0.07
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.4
	var qm := QuadMesh.new()
	qm.size = Vector2(0.025, 0.025)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.albedo_color = Color(1.0, 0.96, 0.9, 0.2)
	dm.disable_receive_shadows = true
	qm.material = dm
	dust.mesh = qm
	dust.position = Vector3(0, 0.15, -3.2)
	cam_pivot.add_child(dust)

func set_view(tp: bool) -> void:
	third_person = tp
	body.visible = tp
	if _model != null:
		_model.visible = tp
	_place_torch(tp)
	if tp:
		cam_pivot.position = Vector3(0, 1.52, 0)
		arm.spring_length = 2.8
		cam.position = Vector3(0, 0, 0)
	else:
		cam_pivot.position = Vector3(0, EYE_H, 0)
		arm.spring_length = 0.0
		cam.position = Vector3(0, 0, 0)
	_apply_cam_offset()

# third person: the torch sits in his right hand. first person: it goes with the
# camera, or the beam would come out of his hip.
func _place_torch(tp: bool) -> void:
	if _torch_hand == null:
		return
	var parent := _torch_hand.get_parent()
	if parent != null:
		parent.remove_child(_torch_hand)
	if tp and _bone_att != null:
		_bone_att.add_child(_torch_hand)
		_torch_hand.position = Vector3(0, -0.05, 0)
		_torch_hand.rotation = Vector3.ZERO
	else:
		cam_pivot.add_child(_torch_hand)
		_torch_hand.position = Vector3(0.22, -0.20, -0.45)
		_torch_hand.rotation = Vector3.ZERO
		# the torch body would fill the lens at this distance: keep its light,
		# hide its mesh while the camera is inside it
		for c in _torch_hand.get_children():
			if c is MeshInstance3D or c is Node3D and not (c is Light3D):
				c.visible = tp

func _apply_cam_offset() -> void:
	if third_person:
		arm.position = Vector3(0.55, 0.16, 0)

# keeps the over-shoulder framing readable in tight rooms: if the spring arm is
# squeezed against a wall we fade the body out instead of shoving the camera
# into the back of his head.
func _update_cam_fade() -> void:
	if body == null:
		return
	if not third_person:
		body.visible = false
		return
	body.visible = _cam_dist > 1.7

func _process(delta: float) -> void:
	if cam == null or cam_pivot == null:
		return
	if not third_person:
		_cam_dist = 0.0
		cam.position = Vector3(0, 0, 0)
		cam.rotation = Vector3.ZERO
		return
	var xf: Transform3D = cam_pivot.global_transform
	var origin: Vector3 = xf.origin + xf.basis * Vector3(0.5, 0.14, 0.0)
	var back: Vector3 = xf.basis.z.normalized()
	var want := 2.8
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + back * want, 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	var d := want
	if not hit.is_empty():
		d = clampf(origin.distance_to(hit.position) - 0.28, 0.25, want)
	_cam_dist = d
	cam.global_position = origin + back * d
	cam.global_rotation = cam_pivot.global_rotation
	body.visible = d > 1.7

func look_input(rel: Vector2) -> void:
	if frozen:
		return
	var s := sens * 0.0032
	rotate_y(-rel.x * s)
	var pitch: float = cam_pivot.rotation.x - rel.y * s * (-1.0 if invert_y else 1.0)
	pitch = clampf(pitch, deg_to_rad(-78.0), deg_to_rad(78.0))
	cam_pivot.rotation.x = pitch

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_input(event.relative)
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		move_and_slide()
		_update_cam_fade()
		return
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input.x += 1
	input += touch_move
	if input.length() > 1.0:
		input = input.normalized()
	crouching = Input.is_key_pressed(KEY_CTRL) or crouching
	sprinting = (Input.is_key_pressed(KEY_SHIFT)) and not crouching
	var speed := WALK
	if sprinting:
		speed = RUN
	if crouching:
		speed = CROUCH_SPEED
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	if dir.length_squared() > 0.001:
		velocity.x = lerpf(velocity.x, dir.x * speed, ACCEL * delta)
		velocity.z = lerpf(velocity.z, dir.z * speed, ACCEL * delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, 18.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 18.0 * delta)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif Input.is_key_pressed(KEY_SPACE):
		velocity.y = JUMP_V
		Audio.play_3d(self, global_position, "jump", -8.0)
	move_and_slide()
	_update_steps(delta, input.length(), speed)
	_update_bob(delta)
	_update_torch(delta)
	_update_interaction()

func _update_steps(delta: float, move_amt: float, speed: float) -> void:
	if move_amt < 0.1 or not is_on_floor():
		return
	_step_dist += velocity.length() * delta
	var stride := 0.85 if speed < 1.6 else (1.25 if speed < 3.0 else 1.55)
	if _step_dist > stride:
		_step_dist = 0.0
		_play_step()

func surface_under() -> String:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position + Vector3(0, -0.4, 0))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return "floor_tile"
	var col = hit.collider
	if col != null and col.has_meta("surface"):
		return str(col.get_meta("surface"))
	return "floor_tile"

func _play_step() -> void:
	var surf := surface_under()
	var name := "step_" + surf
	Audio.play_3d(_step_player, global_position, name, -14.0)
	Audio.play_3d(_step_player, global_position, "step_cloth", -22.0)

func _update_bob(delta: float) -> void:
	var moving := velocity.length() > 0.4 and is_on_floor()
	if moving:
		_walk_phase += delta * (7.0 if sprinting else 5.0)
		_bob = sin(_walk_phase) * (0.035 if not crouching else 0.018)
	else:
		_bob = lerpf(_bob, 0.0, delta * 6.0)
		_walk_phase = lerpf(_walk_phase, 0.0, delta * 2.0)
	if not third_person:
		cam_pivot.position.y = EYE_H + _bob + (-0.55 if crouching else 0.0)
		cam_pivot.rotation.z = sin(_walk_phase * 0.5) * 0.012
	else:
		cam_pivot.position.y = 1.45 + _bob * 0.6 + (-0.5 if crouching else 0.0)
	# limb swing
	if _leg_l != null:
		var sw := sin(_walk_phase) * (0.6 if moving else 0.0)
		_leg_l.rotation.x = sw
		_leg_r.rotation.x = -sw
		_arm_l.rotation.x = -sw * 0.6
		_arm_r.rotation.x = sw * 0.3

func _update_torch(delta: float) -> void:
	if torch == null:
		return
	torch.visible = torch_on
	if _beam != null:
		# in first person the cone would sit in front of the lens
		_beam.visible = torch_on and third_person
		if torch_on:
			var a: float = 0.075 * clampf(battery * 3.0, 0.0, 1.0)
			var bmat = _beam.material_override
			if bmat != null:
				bmat.albedo_color.a = a
	if not torch_on:
		return
	_flicker_t += delta
	battery = maxf(0.0, battery - delta * 0.0016)
	var weak := clampf(battery * 3.0, 0.0, 1.0)
	var flick := 1.0
	if battery < 0.25:
		flick = 0.55 + 0.45 * absf(sin(_flicker_t * 9.3)) * (0.5 + 0.5 * sin(_flicker_t * 2.1))
	torch.light_energy = 6.8 * (0.35 + 0.65 * weak) * flick
	torch.light_color = Color(1.0, 0.93, 0.84).lerp(Color(0.9, 0.7, 0.4), 1.0 - weak)
	# aim the beam where the camera looks, but keep the light in the hand
	if third_person:
		torch.global_rotation = cam_pivot.global_rotation + Vector3(sin(_flicker_t * 0.9) * 0.012, 0, sin(_flicker_t * 0.6) * 0.01)
	else:
		torch.rotation.x = sin(_flicker_t * 0.9) * 0.012
		torch.rotation.z = sin(_flicker_t * 0.6) * 0.01

func toggle_torch() -> void:
	torch_on = not torch_on
	Audio.play_3d(self, global_position, "torch_click", -6.0)

func add_battery(amount: float) -> void:
	battery = clampf(battery + amount, 0.0, 1.0)

func _update_interaction() -> void:
	if _ray == null:
		return
	_ray.force_raycast_update()
	var target: Node = null
	if _ray.is_colliding():
		var c = _ray.get_collider()
		if c != null and c.has_method("get_prompt"):
			target = c
	_interact_target = target
	if main != null:
		if target != null:
			main.show_prompt(target.get_prompt())
		else:
			main.show_prompt("")

func try_interact() -> bool:
	if _interact_target == null:
		return false
	if _interact_target.has_method("interact"):
		_interact_target.interact(self)
		return true
	return false

func teleport(pos: Vector3, yaw: float) -> void:
	global_position = pos
	rotation.y = yaw
	velocity = Vector3.ZERO
