class_name Props
extends RefCounted

# Prop library. Everything is merged into the room's Build, so props are cheap
# to place in large numbers. Sizes are in metres, positions are world space.

static func cyl(b: Build, key: String, center: Vector3, radius: float, height: float,
		segments: int = 10, collide: bool = false) -> void:
	var half := height * 0.5
	var st := b._st(key)
	var t := Mats.tile(key)
	var ring_top: Array = []
	var ring_bot: Array = []
	for i in segments + 1:
		var a := TAU * float(i) / float(segments)
		var x := cos(a) * radius
		var z := sin(a) * radius
		ring_top.append(center + Vector3(x, half, z))
		ring_bot.append(center + Vector3(x, -half, z))
	for i in segments:
		var a0: Vector3 = ring_top[i]
		var a1: Vector3 = ring_top[i + 1]
		var b0: Vector3 = ring_bot[i]
		var b1: Vector3 = ring_bot[i + 1]
		var n := (a1 - a0).cross(b0 - a0).normalized()
		if n.length_squared() < 0.001:
			n = Vector3(0, 1, 0)
		var uv0 := Vector2(float(i) / segments * radius * TAU / t, 0)
		var uv1 := Vector2(float(i + 1) / segments * radius * TAU / t, 0)
		var uv2 := Vector2(float(i + 1) / segments * radius * TAU / t, height / t)
		var uv3 := Vector2(float(i) / segments * radius * TAU / t, height / t)
		for pair in [[a0, uv0], [a1, uv1], [b1, uv2], [a0, uv0], [b1, uv2], [b0, uv3]]:
			st.set_normal(n)
			st.set_uv(pair[1])
			st.add_vertex(pair[0])
	# caps
	for up in [true, false]:
		var y := half if up else -half
		var n2 := Vector3(0, 1, 0) if up else Vector3(0, -1, 0)
		for i in segments:
			var a0 := TAU * float(i) / float(segments)
			var a1 := TAU * float(i + 1) / float(segments)
			var p0 := center + Vector3(cos(a0) * radius, y, sin(a0) * radius)
			var p1 := center + Vector3(cos(a1) * radius, y, sin(a1) * radius)
			var tri: Array
			if up:
				tri = [center + Vector3(0, y, 0), p1, p0]
			else:
				tri = [center + Vector3(0, y, 0), p0, p1]
			for v in tri:
				st.set_normal(n2)
				st.set_uv(Vector2(v.x, v.z) / t)
				st.add_vertex(v)
	if collide:
		b.collider(center, Vector3(radius * 2, height, radius * 2))

static func chair(b: Build, pos: Vector3, rot_y: float = 0.0) -> void:
	# moulded waiting-room chair: seat, back, thin legs, chrome frame
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	b.box("paint_blue", p.call(Vector3(0, 0.44, 0)), Vector3(0.48, 0.05, 0.46), rot_y)
	b.box("paint_blue", p.call(Vector3(0, 0.70, -0.21)), Vector3(0.46, 0.5, 0.05), rot_y)
	b.box("chrome", p.call(Vector3(0.2, 0.22, 0.2)), Vector3(0.04, 0.44, 0.04), rot_y)
	b.box("chrome", p.call(Vector3(-0.2, 0.22, 0.2)), Vector3(0.04, 0.44, 0.04), rot_y)
	b.box("chrome", p.call(Vector3(0.2, 0.22, -0.2)), Vector3(0.04, 0.44, 0.04), rot_y)
	b.box("chrome", p.call(Vector3(-0.2, 0.22, -0.2)), Vector3(0.04, 0.44, 0.04), rot_y)
	b.collider(p.call(Vector3(0, 0.4, 0)), Vector3(0.5, 0.8, 0.5), rot_y)

static func chair_row(b: Build, start: Vector3, rot_y: float, count: int, gap: float = 0.56) -> void:
	var r := Basis(Vector3.UP, rot_y)
	for i in count:
		chair(b, start + r * Vector3(gap * i, 0, 0), rot_y)
		# chrome arm rail joining the row
	if count > 1:
		var span := gap * (count - 1)
		b.box("chrome", start + r * Vector3(span * 0.5, 0.62, -0.24), Vector3(span + 0.1, 0.04, 0.04), rot_y)

static func gurney(b: Build, pos: Vector3, rot_y: float = 0.0, sheet: bool = true) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	b.box("chrome", p.call(Vector3(0, 0.62, 0)), Vector3(0.72, 0.06, 1.85), rot_y)
	b.box("fabric", p.call(Vector3(0, 0.72, 0)), Vector3(0.68, 0.14, 1.8), rot_y)
	if sheet:
		b.box("paint_white", p.call(Vector3(0, 0.83, 0.25)), Vector3(0.7, 0.08, 1.2), rot_y)
	for sx in [-0.3, 0.3]:
		for sz in [-0.8, 0.8]:
			b.box("chrome", p.call(Vector3(sx, 0.32, sz)), Vector3(0.05, 0.62, 0.05), rot_y)
			b.box("rubber", p.call(Vector3(sx, 0.06, sz)), Vector3(0.12, 0.12, 0.12), rot_y)
	# side rails
	b.box("chrome", p.call(Vector3(0.36, 0.95, 0)), Vector3(0.03, 0.04, 1.5), rot_y)
	b.box("chrome", p.call(Vector3(-0.36, 0.95, 0)), Vector3(0.03, 0.04, 1.5), rot_y)
	b.collider(p.call(Vector3(0, 0.5, 0)), Vector3(0.8, 1.0, 1.9), rot_y)

static func bed(b: Build, pos: Vector3, rot_y: float = 0.0, occupied: bool = false) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	b.box("metal", p.call(Vector3(0, 0.55, 0)), Vector3(0.95, 0.12, 2.05), rot_y)
	b.box("paint_white", p.call(Vector3(0, 0.66, 0.05)), Vector3(0.9, 0.16, 1.9), rot_y)
	b.box("paint_white", p.call(Vector3(0, 0.74, 0.6)), Vector3(0.85, 0.08, 0.7), rot_y)
	b.box("chrome", p.call(Vector3(0, 1.0, -0.98)), Vector3(0.9, 0.9, 0.05), rot_y)
	b.box("chrome", p.call(Vector3(0, 1.0, 0.98)), Vector3(0.9, 0.9, 0.05), rot_y)
	for sx in [-0.42, 0.42]:
		for sz in [-0.9, 0.9]:
			b.box("metal", p.call(Vector3(sx, 0.25, sz)), Vector3(0.06, 0.5, 0.06), rot_y)
	if occupied:
		b.box("paint_white", p.call(Vector3(0, 0.86, 0.1)), Vector3(0.6, 0.28, 1.5), rot_y)
		b.box("skin_pale", p.call(Vector3(0, 0.92, -0.55)), Vector3(0.26, 0.26, 0.3), rot_y)
	b.collider(p.call(Vector3(0, 0.5, 0)), Vector3(1.0, 1.0, 2.1), rot_y)

static func iv_stand(b: Build, pos: Vector3) -> void:
	cyl(b, "chrome", pos + Vector3(0, 1.0, 0), 0.02, 2.0, 8)
	cyl(b, "chrome", pos + Vector3(0, 0.05, 0), 0.28, 0.04, 10)
	for i in 5:
		var a := TAU * float(i) / 5.0
		b.box("chrome", pos + Vector3(cos(a) * 0.16, 0.1, sin(a) * 0.16), Vector3(0.04, 0.12, 0.04))
	b.box("chrome", pos + Vector3(0, 1.95, 0), Vector3(0.3, 0.02, 0.02))
	b.box("paint_white", pos + Vector3(0.13, 1.78, 0), Vector3(0.12, 0.28, 0.06))
	b.collider(pos + Vector3(0, 0.9, 0), Vector3(0.3, 1.8, 0.3))

static func screen(b: Build, pos: Vector3, rot_y: float, panels: int = 3) -> void:
	# folding privacy screen
	var r := Basis(Vector3.UP, rot_y)
	for i in panels:
		var off: Vector3 = r * Vector3(0.62 * float(i) - 0.62, 0, 0)
		var tilt := 0.0
		b.box("fabric", pos + off + Vector3(0, 0.95, 0), Vector3(0.6, 1.7, 0.02), rot_y + tilt)
		b.box("chrome", pos + off + Vector3(0, 1.85, 0), Vector3(0.64, 0.03, 0.04), rot_y)
		b.box("chrome", pos + off + Vector3(0, 0.08, 0), Vector3(0.64, 0.03, 0.04), rot_y)
	b.collider(pos + Vector3(0, 0.9, 0), Vector3(1.9, 1.8, 0.1), rot_y)

static func trolley(b: Build, pos: Vector3, rot_y: float = 0.0) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	for y in [0.25, 0.55, 0.85]:
		b.box("metal", p.call(Vector3(0, y, 0)), Vector3(0.6, 0.03, 0.45), rot_y)
	for sx in [-0.27, 0.27]:
		for sz in [-0.19, 0.19]:
			b.box("chrome", p.call(Vector3(sx, 0.45, sz)), Vector3(0.03, 0.9, 0.03), rot_y)
			b.box("rubber", p.call(Vector3(sx, 0.04, sz)), Vector3(0.07, 0.07, 0.07), rot_y)
	# tray clutter
	b.box("paint_white", p.call(Vector3(0.05, 0.59, 0.02)), Vector3(0.2, 0.08, 0.14), rot_y)
	b.box("chrome", p.call(Vector3(-0.14, 0.59, -0.05)), Vector3(0.12, 0.06, 0.1), rot_y)
	b.collider(p.call(Vector3(0, 0.45, 0)), Vector3(0.62, 0.9, 0.48), rot_y)

static func bin(b: Build, pos: Vector3) -> void:
	cyl(b, "metal", pos + Vector3(0, 0.3, 0), 0.19, 0.6, 10, true)
	b.box("rubber", pos + Vector3(0, 0.61, 0), Vector3(0.36, 0.02, 0.36))

static func desk(b: Build, pos: Vector3, rot_y: float, w: float = 1.8, d: float = 0.7) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	b.box("wood", p.call(Vector3(0, 0.74, 0)), Vector3(w, 0.06, d), rot_y)
	b.box("wood", p.call(Vector3(0, 0.72, -d * 0.42)), Vector3(w, 0.9, 0.04), rot_y)
	for sx in [-w * 0.45, w * 0.45]:
		b.box("wood", p.call(Vector3(sx, 0.36, 0)), Vector3(0.05, 0.72, d * 0.9), rot_y)
	b.collider(p.call(Vector3(0, 0.4, 0)), Vector3(w, 0.8, d), rot_y)

static func cabinet(b: Build, pos: Vector3, rot_y: float, w: float = 0.9, h: float = 1.9, d: float = 0.5, key: String = "metal") -> void:
	b.box(key, pos + Vector3(0, h * 0.5, 0), Vector3(w, h, d), rot_y)
	b.box("chrome", pos + Vector3(0, h * 0.62, d * 0.5), Vector3(w * 0.7, 0.03, 0.03), rot_y)
	b.collider(pos + Vector3(0, h * 0.5, 0), Vector3(w, h, d), rot_y)

static func lockers(b: Build, pos: Vector3, rot_y: float, count: int = 4) -> void:
	var r := Basis(Vector3.UP, rot_y)
	for i in count:
		var off := r * Vector3(0.42 * float(i) - 0.42 * float(count - 1) * 0.5, 0, 0)
		b.box("metal", pos + off + Vector3(0, 1.0, 0), Vector3(0.4, 2.0, 0.45), rot_y)
		b.box("dark", pos + off + Vector3(0, 1.0, 0.23), Vector3(0.34, 1.9, 0.02), rot_y)
		b.box("chrome", pos + off + Vector3(0, 1.3, 0.25), Vector3(0.06, 0.04, 0.03), rot_y)
	b.collider(pos + Vector3(0, 1.0, 0), Vector3(0.42 * count, 2.0, 0.45), rot_y)

static func wheelchair(b: Build, pos: Vector3, rot_y: float = 0.0) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	b.box("paint_blue", p.call(Vector3(0, 0.5, 0)), Vector3(0.45, 0.05, 0.45), rot_y)
	b.box("paint_blue", p.call(Vector3(0, 0.75, -0.2)), Vector3(0.42, 0.5, 0.04), rot_y)
	cyl(b, "rubber", p.call(Vector3(0.26, 0.3, -0.1)), 0.3, 0.04, 12)
	cyl(b, "rubber", p.call(Vector3(-0.26, 0.3, -0.1)), 0.3, 0.04, 12)
	cyl(b, "rubber", p.call(Vector3(0.22, 0.1, 0.25)), 0.1, 0.04, 10)
	cyl(b, "rubber", p.call(Vector3(-0.22, 0.1, 0.25)), 0.1, 0.04, 10)
	b.collider(p.call(Vector3(0, 0.5, 0)), Vector3(0.6, 1.0, 0.6), rot_y)

static func sink(b: Build, pos: Vector3, rot_y: float) -> void:
	b.box("paint_white", pos + Vector3(0, 0.8, 0), Vector3(0.6, 0.2, 0.45), rot_y)
	b.box("chrome", pos + Vector3(0, 0.95, -0.18), Vector3(0.04, 0.25, 0.04), rot_y)
	b.box("paint_white", pos + Vector3(0, 0.4, 0), Vector3(0.15, 0.8, 0.15), rot_y)

static func radiator(b: Build, pos: Vector3, rot_y: float, w: float = 1.2) -> void:
	var r := Basis(Vector3.UP, rot_y)
	for i in 8:
		var off := r * Vector3(w * (float(i) / 7.0 - 0.5), 0, 0)
		b.box("metal_rust", pos + off + Vector3(0, 0.45, 0), Vector3(0.08, 0.6, 0.12), rot_y)

static func pipes(b: Build, x0: float, z0: float, x1: float, z1: float, y: float, r: float = 0.05) -> void:
	# one continuous run, not a row of short segments that read as hanging cans
	var dx := x1 - x0
	var dz := z1 - z0
	var mid := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	if absf(dx) >= absf(dz):
		b.box("metal_rust", mid, Vector3(absf(dx), r * 2.0, r * 2.0), 0.0)
	else:
		b.box("metal_rust", mid, Vector3(r * 2.0, r * 2.0, absf(dz)), 0.0)

static func debris(b: Build, pos: Vector3, rng: RandomNumberGenerator, amount: int = 6) -> void:
	for i in amount:
		var off := Vector3(rng.randf_range(-0.85, 0.85), 0, rng.randf_range(-0.85, 0.85))
		var s := Vector3(rng.randf_range(0.06, 0.3), rng.randf_range(0.01, 0.06), rng.randf_range(0.06, 0.4))
		var key: String = ["wall_plaster", "wood", "metal_rust", "paper"][rng.randi_range(0, 3)]
		b.box(key, pos + off + Vector3(0, s.y * 0.5 + 0.01, 0), s, rng.randf_range(0, TAU), false)

static func papers(b: Build, pos: Vector3, rng: RandomNumberGenerator, amount: int = 8) -> void:
	# sheets fall in a loose pile, not scattered across the whole room
	var cx := pos + Vector3(rng.randf_range(-0.35, 0.35), 0.006, rng.randf_range(-0.35, 0.35))
	for i in amount:
		var off := Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6))
		b.box("paper", cx + off, Vector3(rng.randf_range(0.12, 0.2), 0.004, rng.randf_range(0.16, 0.26)), rng.randf_range(0, TAU), false)

static func ceiling_light(b: Build, pos: Vector3, rot_y: float = 0.0, state: String = "dead") -> void:
	# recessed fluorescent fitting flush with the ceiling
	b.box("metal", pos + Vector3(0, -0.04, 0), Vector3(1.2, 0.06, 0.4), rot_y)
	var key := "lamp_dead"
	if state == "on":
		key = "lamp_cold"
	elif state == "warm":
		key = "lamp_warm"
	b.box(key, pos + Vector3(0, -0.075, 0), Vector3(1.05, 0.02, 0.3), rot_y)

static func hanging_fixture(b: Build, pos: Vector3, state: String = "dead") -> void:
	# an older pendant lamp on a cable
	b.box("metal_rust", pos + Vector3(0, 0.25, 0), Vector3(0.02, 0.5, 0.02))
	b.box("metal_rust", pos + Vector3(0, 0.0, 0), Vector3(0.34, 0.12, 0.34))
	var key := "lamp_dead"
	if state == "warm":
		key = "lamp_warm"
	b.box(key, pos + Vector3(0, -0.06, 0), Vector3(0.26, 0.02, 0.26))

static func poster(b: Build, pos: Vector3, rot_y: float, path: String, w: float = 0.5, h: float = 0.7) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = Mats.textured(path, Color(1, 1, 1))
	mi.position = pos
	mi.rotation = Vector3(0, rot_y, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b_static_parent(mi)

static var _pending: Array = []

static func b_static_parent(node: Node) -> void:
	_pending.append(node)

static func flush_pending(parent: Node3D) -> void:
	for n in _pending:
		parent.add_child(n)
	_pending.clear()

static func decal_quad(b: Build, pos: Vector3, rot_y: float, path: String, size: float, tint := Color(1, 1, 1)) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = Mats.decal(path, tint)
	mi.position = pos
	mi.rotation = Vector3(0, rot_y, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b_static_parent(mi)

# ---- density pass: the things that make a ward read as abandoned in a hurry
static func bed_rails(b: Build, pos: Vector3, rot_y: float = 0.0) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	for sx in [-0.47, 0.47]:
		b.box("chrome", p.call(Vector3(sx, 0.68, 0.0)), Vector3(0.035, 0.035, 1.3))
		b.box("chrome", p.call(Vector3(sx, 0.42, 0.0)), Vector3(0.03, 0.03, 1.24))
		b.box("chrome", p.call(Vector3(sx, 0.55, -0.62)), Vector3(0.035, 0.34, 0.035))
		b.box("chrome", p.call(Vector3(sx, 0.55, 0.62)), Vector3(0.035, 0.34, 0.035))

static func curtain_rail(b: Build, pos: Vector3, length: float, rot_y: float = 0.0, h: float = 2.3) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	b.box("chrome", p.call(Vector3(0, h, 0)), Vector3(length, 0.035, 0.035), rot_y)
	var n := int(length / 0.95)
	for i in n:
		var off := -length * 0.5 + 0.48 + i * 0.95
		b.box("fabric", p.call(Vector3(off, h - 0.85, 0.04)), Vector3(0.56, 1.45, 0.03), rot_y)
		b.box("chrome", p.call(Vector3(off, h - 0.06, 0.02)), Vector3(0.05, 0.05, 0.05), rot_y)

static func wall_monitor(b: Build, pos: Vector3, rot_y: float = 0.0, h: float = 1.72) -> void:
	var r := Basis(Vector3.UP, rot_y)
	var p := func(l: Vector3) -> Vector3: return pos + r * l
	b.box("chrome", p.call(Vector3(0, h, 0.22)), Vector3(0.05, 0.05, 0.46), rot_y)
	b.box("chrome", p.call(Vector3(0, h - 0.14, 0.44)), Vector3(0.04, 0.28, 0.04), rot_y)
	b.box("dark", p.call(Vector3(0, h, 0.5)), Vector3(0.46, 0.32, 0.05), rot_y)
	b.box("lamp_cold", p.call(Vector3(0, h, 0.475)), Vector3(0.4, 0.26, 0.02), rot_y)
