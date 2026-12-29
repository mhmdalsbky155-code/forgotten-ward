class_name Station
extends StaticBody3D

# An interactive point in the world. Invisible box; the visible prop is drawn
# by the world builder. Clicking/using it asks main to open its panel.

var id: String = ""
var kind: String = "note"
var data: Dictionary = {}
var prompt_text: String = "Use"
var solved: bool = false
var once: bool = true
var flag: String = ""
var gives_item: String = ""
var letter: String = ""
var clue: String = ""
var unlocks: String = ""
var message: String = ""
var locked_if: String = ""
var locked_msg: String = "It will not open."
var main: Node = null
var target_floor: int = -1

func setup(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	position = pos
	rotation.y = rot_y
	collision_layer = 4
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	add_child(cs)

func get_prompt() -> String:
	if solved and once:
		return ""
	return prompt_text

func interact(player) -> void:
	if main == null:
		return
	if solved and once:
		return
	if locked_if != "" and not main.has_flag(locked_if):
		main.toast(locked_msg)
		Audio.play_3d(main.get_node("World"), global_position, "door_locked", -4.0)
		return
	main.open_station(self)

func complete() -> void:
	solved = true
	if flag != "":
		main.set_flag(flag)
	if gives_item != "":
		main.give_item(gives_item)
	if clue != "":
		main.add_clue(clue)
	if unlocks != "":
		main.unlock(unlocks)
