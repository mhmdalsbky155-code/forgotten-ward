extends SceneTree
func _find(n: Node, type_name: String) -> Node:
	if n.is_class(type_name):
		return n
	for c in n.get_children():
		var r := _find(c, type_name)
		if r != null:
			return r
	return null
func _init() -> void:
	var inst: Node = (load("res://models/man_rigged.glb") as PackedScene).instantiate()
	get_root().add_child(inst)
	var sk: Skeleton3D = _find(inst, "Skeleton3D")
	var ap: AnimationPlayer = _find(inst, "AnimationPlayer")
	print("SKEL name=", sk.name, " path=", inst.get_path_to(sk))
	print("AP name=", ap.name, " root_node=", ap.root_node, " ap_path=", inst.get_path_to(ap))
	for a in ap.get_animation_list():
		var an: Animation = ap.get_animation(a)
		print("  anim ", a, " tracks=", an.get_track_count(), " path0=", an.track_get_path(0))
	quit()
