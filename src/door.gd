class_name Door
extends Node3D

# A hinged door. Opens by rotating the leaf around its hinge. Locked doors
# check a flag or an item through main.

var id: String = ""
var locked: bool = false
var needs_flag: String = ""
var needs_item: String = ""
var locked_msg: String = "It is locked."
var main: Node = null
var open_angle: float = 1.9
var is_open: bool = false
var pivot: Node3D
var body: StaticBody3D
var key: String = "wood"
var _busy := false

func setup(pos: Vector3, rot_y: float, width: float, height: float, mat_key: String, hinge_left: bool = true) -> void:
	position = pos
	rotation.y = rot_y
	key = mat_key
	pivot = Node3D.new()
	pivot.position = Vector3(-width * 0.5 if hinge_left else width * 0.5, 0, 0)
	add_child(pivot)
	var b := Build.new()
	b.box(mat_key, Vector3(width * 0.5 if hinge_left else -width * 0.5, height * 0.5, 0), Vector3(width, height, 0.06), 0.0, false)
	b.box("chrome", Vector3(width * (0.42 if hinge_left else 0.58), height * 0.48, 0.05), Vector3(0.05, 0.12, 0.05))
	b.commit(pivot)
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, height, 0.1)
	cs.shape = bs
	cs.position = Vector3(width * 0.5 if hinge_left else -width * 0.5, height * 0.5, 0)
	body.add_child(cs)
	pivot.add_child(body)

func try_open(player) -> void:
	if is_open or _busy:
		return
	if locked:
		if needs_item != "" and main != null and main.has_item(needs_item):
			locked = false
			main.toast("The key turns.")
			Audio.play_3d(get_parent(), global_position, "unlock", -4.0)
		elif needs_flag != "" and main != null and main.has_flag(needs_flag):
			locked = false
		else:
			main.toast(locked_msg)
			Audio.play_3d(get_parent(), global_position, "door_locked", -4.0)
			return
	_busy = true
	Audio.play_3d(get_parent(), global_position, "door_creak", -6.0)
	var tw := create_tween()
	tw.tween_property(pivot, "rotation:y", open_angle, 1.1).set_trans(Tween.TRANS_SINE)
	tw.finished.connect(func():
		_busy = false
		is_open = true)
