extends SceneTree

# Bakes one clip from the CC0 Universal Animation Library (Unreal-named rig)
# onto the player's Mixamo-named rig as a rotation-only Animation resource.
# Run: Godot --headless --path . --script res://tools/bake_retarget.gd

const SRC := "res://models/ual_anim.glb"
const DST := "res://models/man_rigged.glb"
const CLIP := "Idle_Torch"
const OUT := "res://anim/idle_torch.tres"

const FRAME := Basis(Vector3(1, 0, 0), PI / 2.0)

const MAP := {
	"pelvis": "Hips",
	"spine_01": "Spine",
	"spine_02": "Spine01",
	"spine_03": "Spine02",
	"neck_01": "neck",
	"head": "Head",
	"clavicle_l": "LeftShoulder",
	"upperarm_l": "LeftArm",
	"lowerarm_l": "LeftForeArm",
	"hand_l": "LeftHand",
	"clavicle_r": "RightShoulder",
	"upperarm_r": "RightArm",
	"lowerarm_r": "RightForeArm",
	"hand_r": "RightHand",
	"thigh_l": "LeftUpLeg",
	"calf_l": "LeftLeg",
	"foot_l": "LeftFoot",
	"ball_l": "LeftToeBase",
	"thigh_r": "RightUpLeg",
	"calf_r": "RightLeg",
	"foot_r": "RightFoot",
	"ball_r": "RightToeBase",
}

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null:
			return r
	return null

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r != null:
			return r
	return null

func _init() -> void:
	var src_inst: Node = (load(SRC) as PackedScene).instantiate()
	var dst_inst: Node = (load(DST) as PackedScene).instantiate()
	get_root().add_child(src_inst)
	get_root().add_child(dst_inst)
	var src: Skeleton3D = _find_skel(src_inst)
	var dst: Skeleton3D = _find_skel(dst_inst)
	var ap: AnimationPlayer = _find_ap(src_inst)
	if src == null or dst == null or ap == null:
		print("BAKE fail: missing skeleton or animation player")
		quit(1)
		return
	if not ap.has_animation(CLIP):
		print("BAKE fail: no clip ", CLIP, " in ", ap.get_animation_list())
		quit(1)
		return
	var src_anim: Animation = ap.get_animation(CLIP)
	var dur: float = src_anim.length
	ap.play(CLIP)
	ap.seek(0.0, true)

	# bone index pairs
	var pairs: Array = []
	for sname in MAP.keys():
		var si := src.find_bone(str(sname))
		var di := dst.find_bone(str(MAP[sname]))
		if si >= 0 and di >= 0:
			pairs.append([si, di, str(MAP[sname])])
	print("BAKE pairs=", pairs.size(), " dur=", dur)

	var skel_path: String = str(dst_inst.get_path_to(dst))
	print("BAKE skel_path=", skel_path)
	var out := Animation.new()
	out.length = dur
	out.loop_mode = Animation.LOOP_LINEAR
	var tracks := {}
	for pr in pairs:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, NodePath(skel_path + ":" + str(pr[2])))
		out.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		tracks[pr[0]] = t

	# the source rig rests in an A-pose, this one in a T-pose, so a pure delta
	# leaves the arms stuck out sideways. Drop them by a fixed angle about the
	# skeleton's forward axis before writing the keys.
	var arm_drop := deg_to_rad(42.0)
	var arm_bones := {"LeftArm": -arm_drop, "RightArm": arm_drop}
	var order: Array = []
	for pr in pairs:
		order.append(pr)
	order.sort_custom(func(a, b): return int(a[1]) < int(b[1]))
	var fps := 30.0
	var frames := int(ceil(dur * fps)) + 1
	for f in range(frames):
		var time: float = minf(float(f) / fps, dur)
		ap.seek(time, true)
		src.force_update_all_bone_transforms()
		var computed: Dictionary = {}
		for pr in order:
			var si: int = pr[0]
			var di: int = pr[1]
			var g_src: Transform3D = src.get_bone_global_pose(si)
			var r_src_rest: Transform3D = src.get_bone_global_rest(si)
			var r_delta: Basis = g_src.basis * r_src_rest.basis.inverse()
			# the source rig is Z-up in its skeleton space, this one is Y-up
			r_delta = FRAME * r_delta * FRAME.inverse()
			var g_dst_rest: Transform3D = dst.get_bone_global_rest(di)
			var want_global: Basis = r_delta * g_dst_rest.basis
			if arm_bones.has(str(pr[2])):
				var drop: float = arm_bones[str(pr[2])]
				want_global = Basis(Vector3(0, 0, 1), drop) * want_global
			var parent_global: Basis = Basis()
			var par := dst.get_bone_parent(di)
			if par >= 0:
				parent_global = computed[par] if computed.has(par) else dst.get_bone_global_rest(par).basis
			var local: Basis = parent_global.inverse() * want_global
			computed[di] = want_global
			out.track_insert_key(tracks[si], time, local.get_rotation_quaternion())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://anim"))
	var err := ResourceSaver.save(out, OUT)
	print("BAKE saved err=", err, " frames=", frames, " tracks=", out.get_track_count())
	quit()
