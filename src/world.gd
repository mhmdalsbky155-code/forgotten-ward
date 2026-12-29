class_name World
extends RefCounted

# Builds the four floors: shells, corridors, stairwell, lights, doors and the
# interactive stations. Room interiors live in rooms.gd.

const FLOOR_H := 4.0
const CEIL := 3.35
const CORR_Z := 1.7
const ROOM_DEPTH := 7.5
const X_END := 38.0
const STAIR_X0 := 38.0
const STAIR_X1 := 45.0

var main: Node = null
var root: Node3D = null
var rng := RandomNumberGenerator.new()
var doors: Dictionary = {}
var stations: Array = []
var spawns: Array = []

const FLOORS := [
	{
		"name": "Ground floor",
		"north": [
			{"type": "reception", "w": 9.0, "name": "Reception"},
			{"type": "cctv", "w": 6.0, "name": "Security Office"},
			{"type": "staff", "w": 6.0, "name": "Staff Room", "id": "staff", "locked": true, "locked_msg": "A keypad. Four digits.", "keypad_code": "4173", "keypad_title": "STAFF ROOM"},
			{"type": "triage", "w": 7.0, "name": "Triage"},
			{"type": "store", "w": 7.0, "name": "Supply Store"}
		],
		"south": [
			{"type": "waiting", "w": 14.0, "name": "Waiting Hall"},
			{"type": "er", "w": 8.0, "name": "Emergency Bay"},
			{"type": "med", "w": 6.0, "name": "Dispensary"},
			{"type": "laundry", "w": 7.0, "name": "Laundry"}
		]
	},
	{
		"name": "Ward B",
		"north": [
			{"type": "ward", "w": 8.0, "name": "Ward B - North"},
			{"type": "ward", "w": 8.0, "name": "Ward B - Middle"},
			{"type": "nurse", "w": 6.0, "name": "Nurses' Station"},
			{"type": "med", "w": 6.0, "name": "Medicine Room"},
			{"type": "decon", "w": 7.0, "name": "Decontamination", "id": "decon", "locked": true, "needs_item": "decon_key", "locked_msg": "Locked. A key, not a code."}
		],
		"south": [
			{"type": "ward", "w": 8.0, "name": "Ward B - South"},
			{"type": "ward", "w": 8.0, "name": "Ward B - End"},
			{"type": "laundry", "w": 7.0, "name": "Laundry"},
			{"type": "store", "w": 6.0, "name": "Linen Store"},
			{"type": "staff", "w": 6.0, "name": "Duty Room"}
		]
	},
	{
		"name": "Diagnostics",
		"north": [
			{"type": "xray", "w": 8.0, "name": "Radiology"},
			{"type": "lab", "w": 7.0, "name": "Laboratory"},
			{"type": "records", "w": 7.0, "name": "Records"},
			{"type": "morgue", "w": 8.0, "name": "Cold Room", "id": "morgue"},
			{"type": "generator", "w": 5.0, "name": "Generator Room"}
		],
		"south": [
			{"type": "store", "w": 7.0, "name": "Supply Store"},
			{"type": "triage", "w": 7.0, "name": "Examination"},
			{"type": "staff", "w": 7.0, "name": "Consulting Room"},
			{"type": "laundry", "w": 6.0, "name": "Utility"},
			{"type": "records", "w": 6.0, "name": "Archive"}
		]
	},
	{
		"name": "Sealed wing",
		"north": [
			{"type": "iso", "w": 7.0, "name": "Isolation A"},
			{"type": "iso", "w": 7.0, "name": "Isolation B"},
			{"type": "hydro", "w": 8.0, "name": "Hydrotherapy"},
			{"type": "chapel", "w": 8.0, "name": "Chapel"},
			{"type": "sealed", "w": 5.0, "name": "The Sealed Room", "id": "sealed", "locked": true, "needs_item": "sealed_key", "locked_msg": "A brass lock, painted over. Sealed from the outside."}
		],
		"south": [
			{"type": "ward", "w": 8.0, "name": "Observation"},
			{"type": "records", "w": 7.0, "name": "Doctors' Office"},
			{"type": "store", "w": 7.0, "name": "Store"},
			{"type": "iso", "w": 7.0, "name": "Isolation C"},
			{"type": "laundry", "w": 6.0, "name": "Utility"}
		]
	}
]

func build() -> void:
	rng.seed = 19940311
	for i in FLOORS.size():
		_build_floor(i)

func _build_floor(i: int) -> void:
	var y := i * FLOOR_H
	var node := Node3D.new()
	node.name = "Floor%d" % i
	node.position = Vector3(0, y, 0)
	root.add_child(node)
	# ---- corridor shell
	var b := Build.new()
	b.slab("floor_tile", 0.0, -CORR_Z, X_END, CORR_Z, 0.0, true)
	_ceiling(b, 0.0, -CORR_Z, X_END, CORR_Z, 0.0, 0.06)
	b.commit(node)
	# corridor dressing
	var cb := Build.new()
	_corridor_dressing(cb, 0.0, X_END)
	cb.commit(node)
	# ---- rooms
	var holes_n: Array = []
	var holes_s: Array = []
	var x := 1.6
	for spec in FLOORS[i]["north"]:
		var w: float = spec["w"]
		var r := Rect2(x, CORR_Z, w, ROOM_DEPTH)
		var hole := _room_shell(node, r, y, "north", spec)
		holes_n.append(hole)
		_room_contents(node, r, y, spec, "north")
		x += w + 0.18
	x = 1.6
	for spec in FLOORS[i]["south"]:
		var w: float = spec["w"]
		var r := Rect2(x, -CORR_Z - ROOM_DEPTH, w, ROOM_DEPTH)
		var hole := _room_shell(node, r, y, "south", spec)
		holes_s.append(hole)
		_room_contents(node, r, y, spec, "south")
		x += w + 0.18
	# ---- corridor walls with door holes (built after we know the holes)
	var cw := Build.new()
	cw.wall_holes("wall_tile", 0.0, CORR_Z, X_END, CORR_Z, 0.0, 1.15, holes_n)
	cw.wall_holes("wall_paint", 0.0, CORR_Z, X_END, CORR_Z, 1.15, CEIL, holes_n)
	cw.wall_holes("wall_tile", 0.0, -CORR_Z, X_END, -CORR_Z, 0.0, 1.15, holes_s)
	cw.wall_holes("wall_paint", 0.0, -CORR_Z, X_END, -CORR_Z, 1.15, CEIL, holes_s)
	# dark trim line where the tile meets the paint
	cw.box("dark", Vector3(X_END * 0.5, 1.16, CORR_Z), Vector3(X_END, 0.05, 0.19), 0.0, false)
	cw.box("dark", Vector3(X_END * 0.5, 1.16, -CORR_Z), Vector3(X_END, 0.05, 0.19), 0.0, false)
	# end caps
	cw.wall_holes("wall_paint", 0.0, -CORR_Z, 0.0, CORR_Z, 0.0, CEIL, [{"u": CORR_Z, "w": 1.4, "y0": 0.0, "y1": 2.3}])
	cw.wall_holes("wall_paint", X_END, -CORR_Z, X_END, CORR_Z, 0.0, CEIL, [{"u": CORR_Z, "w": 1.6, "y0": 0.0, "y1": 2.3}])
	cw.commit(node)
	# ---- stairwell
	_build_stairwell(node, y, i)
	# ---- corridor lighting: mostly dead, one weak survivor
	_add_light(node, Vector3(8, CEIL - 0.1, 0), 0.5, Color(0.7, 0.8, 1.0), 7.0, false)
	if i == 1:
		_add_light(node, Vector3(24, CEIL - 0.1, 0), 0.7, Color(1.0, 0.85, 0.6), 8.0, true)
	if i == 2:
		_add_light(node, Vector3(15, CEIL - 0.1, 0), 0.35, Color(0.6, 0.9, 0.8), 7.0, true)
	# spawn point at the stairwell door on each floor
	spawns.append(Vector3(X_END - 3.0, y + 0.1, 0.0))

func _room_shell(node: Node3D, r: Rect2, y: float, side: String, spec: Dictionary) -> Dictionary:
	var b := Build.new()
	var x0 := r.position.x
	var x1 := r.position.x + r.size.x
	var z0 := r.position.y
	var z1 := r.position.y + r.size.y
	var corridor_z := CORR_Z if side == "north" else -CORR_Z
	b.slab("floor_tile", x0, z0, x1, z1, 0.0, true)
	_ceiling(b, x0, z0, x1, z1, 0.0, 0.08)
	var wall_key: String = spec.get("wall", "wall_paint")
	# three solid walls: tiled dado to 1.15 m, painted plaster above
	if side == "north":
		b.wall("wall_tile", x0, z1, x1, z1, 0.0, 1.15)
		b.wall(wall_key, x0, z1, x1, z1, 1.15, CEIL)
		b.wall("wall_tile", x0, z0, x0, z1, 0.0, 1.15)
		b.wall(wall_key, x0, z0, x0, z1, 1.15, CEIL)
		b.wall("wall_tile", x1, z0, x1, z1, 0.0, 1.15)
		b.wall(wall_key, x1, z0, x1, z1, 1.15, CEIL)
	else:
		b.wall("wall_tile", x0, z0, x1, z0, 0.0, 1.15)
		b.wall(wall_key, x0, z0, x1, z0, 1.15, CEIL)
		b.wall("wall_tile", x0, z0, x0, z1, 0.0, 1.15)
		b.wall(wall_key, x0, z0, x0, z1, 1.15, CEIL)
		b.wall("wall_tile", x1, z0, x1, z1, 0.0, 1.15)
		b.wall(wall_key, x1, z0, x1, z1, 1.15, CEIL)
	b.commit(node)
	var door_u := x0 + r.size.x * float(spec.get("door", 0.5)) - x0
	var door_w := float(spec.get("door_w", 1.4))
	var hole := {"u": door_u + (x0 if side == "north" else x0) - x0, "w": door_w, "y0": 0.0, "y1": 2.25}
	# wall runs from x0..x1, u measured from x0
	hole["u"] = r.size.x * float(spec.get("door", 0.5))
	# door leaf
	var leaf := Door.new()
	leaf.main = main
	leaf.locked = spec.get("locked", false)
	leaf.needs_flag = spec.get("needs_flag", "")
	leaf.needs_item = spec.get("needs_item", "")
	leaf.locked_msg = spec.get("locked_msg", "It is locked.")
	leaf.id = spec.get("id", spec.get("type", "") + str(r.position.x))
	var dx: float = x0 + float(hole["u"])
	node.add_child(leaf)
	leaf.setup(Vector3(dx, 0.02, corridor_z), 0.0, door_w, 2.2, "wood", true)
	leaf.rotation.y = 0.0 if side == "north" else PI
	doors[leaf.id] = leaf
	if spec.has("keypad_code"):
		var kx := dx + door_w * 0.5 + 0.55
		var kz := corridor_z + (0.12 if side == "north" else -0.12)
		station(Vector3(kx, y + 1.35, kz), Vector3(0.35, 0.45, 0.2), "Keypad", "keypad",
			{"title": str(spec.get("keypad_title", "KEYPAD")), "code": str(spec["keypad_code"]),
			"prompt": "Four digits."},
			{"id": "kp_" + leaf.id, "unlocks": leaf.id, "message": "The lock clicks open."})
		var kb := Build.new()
		kb.box("metal", Vector3(kx, y + 1.35, kz), Vector3(0.26, 0.34, 0.06), 0.0, false)
		kb.box("lamp_cold", Vector3(kx, y + 1.42, kz + (0.04 if side == "north" else -0.04)), Vector3(0.18, 0.1, 0.01), 0.0, false)
		kb.commit(node)
	return hole

func _ceiling(b: Build, x0: float, z0: float, x1: float, z1: float, y: float, holes: float) -> void:
	# ceiling drawn in panels so missing tiles read as gaps
	var px := 1.2
	var pz := 1.2
	var x := x0
	while x < x1 - 0.01:
		var z := z0
		while z < z1 - 0.01:
			var w := minf(px, x1 - x)
			var d := minf(pz, z1 - z)
			if rng.randf() > holes:
				b.slab("ceiling", x, z, x + w, z + d, CEIL, false, false)
			else:
				# a missing panel: show the dark void above
				b.slab("dark", x, z, x + w, z + d, CEIL + 0.35, false, false)
			z += pz
		x += px

func _corridor_dressing(b: Build, x0: float, x1: float) -> void:
	# pipes and cable trays along the ceiling, wall damage, papers
	Props.pipes(b, x0 + 1.0, CORR_Z - 0.25, x1 - 1.0, CORR_Z - 0.25, CEIL - 0.18, 0.05)
	Props.pipes(b, x0 + 1.0, -CORR_Z + 0.25, x1 - 1.0, -CORR_Z + 0.25, CEIL - 0.26, 0.04)
	var x := x0 + 2.5
	while x < x1 - 2.0:
		var side_z: float = rng.randf_range(-1.15, 1.15)
		var pick := rng.randi_range(0, 7)
		match pick:
			0:
				Props.gurney(b, Vector3(x, 0, side_z), rng.randf_range(-0.4, 0.4), rng.randf() > 0.5)
			1:
				Props.wheelchair(b, Vector3(x, 0, side_z), rng.randf_range(0, TAU))
			2:
				Props.bin(b, Vector3(x, 0, side_z))
			3:
				Props.chair(b, Vector3(x, 0, side_z), rng.randf_range(0, TAU))
			4:
				Props.iv_stand(b, Vector3(x, 0, side_z))
			5:
				Props.trolley(b, Vector3(x, 0, side_z), rng.randf_range(0, TAU))
			6:
				Props.screen(b, Vector3(x, 0, side_z), rng.randf_range(-0.6, 0.6), 3)
			7:
				Props.debris(b, Vector3(x, 0, side_z), rng, 4)
		if rng.randf() < 0.6:
			Props.papers(b, Vector3(x + 1.0, 0, rng.randf_range(-1.2, 1.2)), rng, 3)
		if rng.randf() < 0.25:
			Props.decal_quad(b, Vector3(x, 0.02, side_z), rng.randf_range(0, TAU), "res://textures/posters/puddle.png", rng.randf_range(1.2, 2.2))
		x += rng.randf_range(4.5, 6.5)

func _build_stairwell(node: Node3D, y: float, i: int) -> void:
	var b := Build.new()
	b.slab("floor_concrete", STAIR_X0, -3.2, STAIR_X1, 3.2, 0.0, true)
	b.wall("wall_plaster", STAIR_X0, -3.2, STAIR_X1, -3.2, 0.0, CEIL)
	b.wall("wall_plaster", STAIR_X0, 3.2, STAIR_X1, 3.2, 0.0, CEIL)
	b.wall("wall_plaster", STAIR_X1, -3.2, STAIR_X1, 3.2, 0.0, CEIL)
	_ceiling(b, STAIR_X0, -3.2, STAIR_X1, 3.2, 0.02, 0.15)
	# flight up: from x=39.2 z=1.2 to x=43.4 z=1.2, rising FLOOR_H
	var steps := 20
	var rise := FLOOR_H / float(steps)
	var run := 0.42
	var sx := STAIR_X0 + 1.2
	var sz := 1.4
	for s in steps:
		b.box("floor_concrete", Vector3(sx + run * (s + 0.5), rise * (s + 0.5) - rise * 0.5, sz),
			Vector3(run + 0.02, rise, 1.6), 0.0, false)
	# ramp collider along the flight
	var a := Vector3(sx, 0.0, sz)
	var c := Vector3(sx + run * steps, FLOOR_H, sz)
	var mid := (a + c) * 0.5
	var len := (c - a).length()
	var ang := atan2(FLOOR_H, run * steps)
	var xf := Transform3D(Basis(Vector3(0, 0, 1), ang), mid)
	b.shapes.append([xf, Vector3(len, 0.2, 1.6)])
	# landing at the top, plus a rail
	b.box("floor_concrete", Vector3(STAIR_X1 - 1.4, FLOOR_H, 1.4), Vector3(2.6, 0.2, 1.6), 0.0, false)
	b.collider(Vector3(STAIR_X1 - 1.4, FLOOR_H - 0.1, 1.4), Vector3(2.6, 0.2, 1.6))
	b.box("chrome", Vector3(sx + run * steps * 0.5, FLOOR_H * 0.5 + 0.5, sz - 0.82), Vector3(run * steps, 0.05, 0.05), 0.0, false)
	b.commit(node)
	_add_light(node, Vector3(STAIR_X0 + 3.0, CEIL - 0.2, 0.0), 0.5, Color(0.8, 0.85, 0.9), 8.0, i == 0)

func _add_light(node: Node3D, pos: Vector3, energy: float, col: Color, rng_m: float, flicker: bool) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_energy = energy
	l.light_color = col
	l.omni_range = rng_m
	l.omni_attenuation = 1.05
	l.shadow_enabled = false
	node.add_child(l)
	if flicker:
		var t := Timer.new()
		t.wait_time = rng.randf_range(2.5, 7.0)
		t.autostart = true
		l.add_child(t)
		t.timeout.connect(func():
			l.visible = not l.visible
			if l.visible:
				l.light_energy = energy * rng.randf_range(0.5, 1.0)
			t.wait_time = rng.randf_range(0.4, 6.0))

func _room_contents(node: Node3D, r: Rect2, y: float, spec: Dictionary, side: String) -> void:
	var room := Rooms.new()
	room.w = self
	room.node = node
	room.r = r
	room.y = y
	room.side = side
	room.spec = spec
	room.rng = rng
	room.build()

func station(pos: Vector3, size: Vector3, prompt: String, kind: String, data: Dictionary, extra: Dictionary = {}) -> Station:
	var s := Station.new()
	s.main = main
	s.id = str(extra.get("id", "st_%d" % stations.size()))
	s.kind = kind
	s.data = data
	s.prompt_text = prompt
	s.once = bool(extra.get("once", true))
	s.flag = str(extra.get("flag", ""))
	s.gives_item = str(extra.get("item", ""))
	s.letter = str(extra.get("letter", ""))
	s.clue = str(extra.get("clue", ""))
	s.unlocks = str(extra.get("unlocks", ""))
	s.locked_if = str(extra.get("locked_if", ""))
	s.locked_msg = str(extra.get("locked_msg", "It will not open."))
	s.message = str(extra.get("message", ""))
	root.add_child(s)
	s.setup(pos, size, float(extra.get("rot", 0.0)))
	stations.append(s)
	return s

func light(pos: Vector3, energy: float, col: Color, radius: float, flicker: bool = false) -> OmniLight3D:
	var parent := root.get_child(0) if root.get_child_count() > 0 else root
	var l := OmniLight3D.new()
	l.position = pos
	l.light_energy = energy
	l.light_color = col
	l.omni_range = radius
	l.omni_attenuation = 1.15
	l.shadow_enabled = false
	root.add_child(l)
	if flicker:
		var t := Timer.new()
		t.wait_time = rng.randf_range(1.5, 5.0)
		t.autostart = true
		l.add_child(t)
		t.timeout.connect(func():
			l.visible = not l.visible
			t.wait_time = rng.randf_range(0.3, 5.0))
	return l
