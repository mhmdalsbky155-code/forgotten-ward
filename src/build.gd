class_name Build
extends RefCounted

# Merges static geometry per material into a few meshes, and collects box
# colliders into one StaticBody3D. One Build instance per room so frustum
# culling still works.

var st: Dictionary = {}
var shapes: Array = []
var tri_count: int = 0

func _st(key: String) -> SurfaceTool:
	if not st.has(key):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		st[key] = s
	return st[key]

# A, B, C, D must be given clockwise as seen from outside.
func face(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uw: float, uh: float) -> void:
	var t := Mats.tile(key)
	var n := (c - a).cross(b - a)
	if n.length_squared() < 0.0000001:
		return
	n = n.normalized()
	var s := _st(key)
	var u1 := Vector2(0.0, 0.0)
	var u2 := Vector2(uw / t, 0.0)
	var u3 := Vector2(uw / t, uh / t)
	var u4 := Vector2(0.0, uh / t)
	var verts := [a, b, c, a, c, d]
	var uvs := [u1, u2, u3, u1, u3, u4]
	for i in 6:
		s.set_normal(n)
		s.set_uv(uvs[i])
		s.add_vertex(verts[i])
	tri_count += 2

func box(key: String, center: Vector3, size: Vector3, rot_y: float = 0.0, collide: bool = true) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), center)
	box_xf(key, xf, size, collide)

func box_xf(key: String, xf: Transform3D, size: Vector3, collide: bool = true) -> void:
	var h := size * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3:
		return xf * Vector3(x, y, z)
	# +Z
	face(key, p.call(-h.x, h.y, h.z), p.call(h.x, h.y, h.z), p.call(h.x, -h.y, h.z), p.call(-h.x, -h.y, h.z), size.x, size.y)
	# -Z
	face(key, p.call(h.x, h.y, -h.z), p.call(-h.x, h.y, -h.z), p.call(-h.x, -h.y, -h.z), p.call(h.x, -h.y, -h.z), size.x, size.y)
	# +X
	face(key, p.call(h.x, h.y, h.z), p.call(h.x, h.y, -h.z), p.call(h.x, -h.y, -h.z), p.call(h.x, -h.y, h.z), size.z, size.y)
	# -X
	face(key, p.call(-h.x, h.y, -h.z), p.call(-h.x, h.y, h.z), p.call(-h.x, -h.y, h.z), p.call(-h.x, -h.y, -h.z), size.z, size.y)
	# +Y
	face(key, p.call(-h.x, h.y, -h.z), p.call(h.x, h.y, -h.z), p.call(h.x, h.y, h.z), p.call(-h.x, h.y, h.z), size.x, size.z)
	# -Y
	face(key, p.call(-h.x, -h.y, h.z), p.call(h.x, -h.y, h.z), p.call(h.x, -h.y, -h.z), p.call(-h.x, -h.y, -h.z), size.x, size.z)
	if collide:
		shapes.append([xf, size])

func collider(center: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	shapes.append([Transform3D(Basis(Vector3.UP, rot_y), center), size])

# Axis aligned slab from x0..x1, z0..z1 at height y. up=true means the visible
# face points up (floor), false means down (ceiling).
func slab(key: String, x0: float, z0: float, x1: float, z1: float, y: float, up: bool, collide: bool = true) -> void:
	var w := absf(x1 - x0)
	var d := absf(z1 - z0)
	if w < 0.001 or d < 0.001:
		return
	var t := Mats.tile(key)
	var s := _st(key)
	var n := Vector3(0, 1, 0) if up else Vector3(0, -1, 0)
	var corners: Array
	if up:
		corners = [Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0)]
	else:
		corners = [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]
	var uvs := [Vector2(0, 0), Vector2(0, d / t), Vector2(w / t, d / t), Vector2(w / t, 0)]
	if not up:
		uvs = [Vector2(0, 0), Vector2(w / t, 0), Vector2(w / t, d / t), Vector2(0, d / t)]
	var verts := [corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]]
	var uvv := [uvs[0], uvs[1], uvs[2], uvs[0], uvs[2], uvs[3]]
	for i in 6:
		s.set_normal(n)
		s.set_uv(uvv[i])
		s.add_vertex(verts[i])
	tri_count += 2
	if collide:
		collider(Vector3((x0 + x1) * 0.5, y - 0.05 if up else y + 0.05, (z0 + z1) * 0.5), Vector3(w, 0.1, d))

# Vertical wall from (x0,z0) to (x1,z1) between y0 and y1. Both sides visible.
func wall(key: String, x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, thickness: float = 0.16, collide: bool = true) -> void:
	var dx := x1 - x0
	var dz := z1 - z0
	var length := sqrt(dx * dx + dz * dz)
	if length < 0.001 or absf(y1 - y0) < 0.001:
		return
	var h := y1 - y0
	var cy := (y0 + y1) * 0.5
	var center := Vector3((x0 + x1) * 0.5, cy, (z0 + z1) * 0.5)
	var angle := atan2(dx, dz)  # rotation around Y so local Z runs along the wall
	box(key, center, Vector3(thickness, h, length), angle, false)
	if collide:
		collider(center, Vector3(thickness, h, length), angle)

# A wall with rectangular holes (doors, windows). holes entries:
# {u: distance from (x0,z0) to hole centre, w: width, y0: bottom, y1: top}
func wall_holes(key: String, x0: float, z0: float, x1: float, z1: float, y0: float, y1: float,
		holes: Array, thickness: float = 0.16) -> void:
	var dx := x1 - x0
	var dz := z1 - z0
	var length := sqrt(dx * dx + dz * dz)
	if length < 0.001:
		return
	var dir := Vector2(dx, dz) / length
	var sorted := holes.duplicate()
	sorted.sort_custom(func(a, b): return a.u < b.u)
	var cursor := 0.0
	for hole in sorted:
		var h_start: float = hole.u - hole.w * 0.5
		var h_end: float = hole.u + hole.w * 0.5
		if h_start > cursor:
			_seg(key, Vector3(x0, 0, z0), dir, cursor, h_start, y0, y1, thickness)
		if hole.y0 > y0:
			_seg(key, Vector3(x0, 0, z0), dir, h_start, h_end, y0, hole.y0, thickness)
		if hole.y1 < y1:
			_seg(key, Vector3(x0, 0, z0), dir, h_start, h_end, hole.y1, y1, thickness)
		cursor = h_end
	if cursor < length:
		_seg(key, Vector3(x0, 0, z0), dir, cursor, length, y0, y1, thickness)

func _seg(key: String, origin: Vector3, dir: Vector2, u0: float, u1: float, y0: float, y1: float, thickness: float) -> void:
	if u1 - u0 < 0.001 or y1 - y0 < 0.001:
		return
	var a := origin + Vector3(dir.x * u0, 0, dir.y * u0)
	var b := origin + Vector3(dir.x * u1, 0, dir.y * u1)
	var center := Vector3((a.x + b.x) * 0.5, (y0 + y1) * 0.5, (a.z + b.z) * 0.5)
	var angle := atan2(dir.x, dir.y)
	box(key, center, Vector3(thickness, y1 - y0, u1 - u0), angle, false)
	collider(center, Vector3(thickness, y1 - y0, u1 - u0), angle)

func commit(parent: Node3D) -> void:
	for key in st.keys():
		var s: SurfaceTool = st[key]
		s.generate_tangents()
		var mesh: ArrayMesh = s.commit()
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = Mats.get_mat(key)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.name = "m_" + key
		parent.add_child(mi)
	if shapes.size() > 0:
		var body := StaticBody3D.new()
		body.name = "collision"
		body.collision_layer = 1
		body.collision_mask = 0
		for sh in shapes:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = sh[1]
			cs.shape = bs
			cs.transform = sh[0]
			body.add_child(cs)
		parent.add_child(body)
	st.clear()
	shapes.clear()
