extends SceneTree

func _init() -> void:
	for path in ["res://models/man_rigged.glb", "res://ual_test.glb"]:
		var ps = load(path)
		if ps == null:
			print(path, " LOAD FAIL")
			continue
		var inst = ps.instantiate()
		var sk: Skeleton3D = null
		var stack: Array = [inst]
		while not stack.is_empty():
			var n = stack.pop_back()
			if n is Skeleton3D:
				sk = n
				break
			for c in n.get_children():
				stack.append(c)
		if sk == null:
			print(path, " no skeleton")
			continue
		print("== ", path, " bones=", sk.get_bone_count())
		for i in range(mini(6, sk.get_bone_count())):
			var nm := sk.get_bone_name(i)
			var rest: Transform3D = sk.get_bone_rest(i)
			print("   ", i, " ", nm, " origin=", rest.origin.snapped(Vector3(0.001,0.001,0.001)), " basis=", rest.basis.get_rotation_quaternion())
	quit()
