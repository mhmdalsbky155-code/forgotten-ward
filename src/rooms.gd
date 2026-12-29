class_name Rooms
extends RefCounted

const CEIL := 3.35
const CORR_Z := 1.7

# Interiors for each room type. Geometry goes into one Build (merged), props
# come from Props, and interactive stations are registered with the World.

var w: World
var node: Node3D
var r: Rect2
var y: float
var side: String
var spec: Dictionary
var rng: RandomNumberGenerator
var b: Build

# Positions inside a room are LOCAL to the floor node the room is built into
# (world.gd puts each floor's node at y = floor * FLOOR_H). Using absolute y here
# double-counted the floor height and pushed every room's furniture one floor up.
func P(x: float, z: float, h: float = 0.0) -> Vector3:
	return Vector3(x, h, z)

# absolute position, for things parented to the world root (lights, stations)
func PA(x: float, z: float, h: float = 0.0) -> Vector3:
	return Vector3(x, y + h, z)

func build() -> void:
	b = Build.new()
	var t: String = spec.get("type", "store")
	match t:
		"reception": _reception()
		"waiting": _waiting()
		"triage": _triage()
		"er": _er()
		"staff": _staff()
		"cctv": _cctv()
		"ward": _ward()
		"nurse": _nurse()
		"med": _med()
		"decon": _decon()
		"laundry": _laundry()
		"store": _store()
		"xray": _xray()
		"lab": _lab()
		"morgue": _morgue()
		"records": _records()
		"generator": _generator()
		"iso": _iso()
		"hydro": _hydro()
		"chapel": _chapel()
		"sealed": _sealed()
		_: _store()
	_clutter()
	_wall_detail()
	# one working fixture per room (the lesson: rooms read as beacons)
	var cx := r.position.x + r.size.x * 0.5
	var cz := r.position.y + r.size.y * 0.45
	var state: String = spec.get("light", "warm")
	if state != "off":
		Props.ceiling_light(b, P(cx, cz, CEIL), 0.0, state)
		w.light(PA(cx, cz, CEIL - 0.25), float(spec.get("light_energy", 0.75)) * 3.0,
			Color(1.0, 0.86, 0.62) if state == "warm" else Color(0.75, 0.88, 1.0), 15.0, bool(spec.get("flicker", false)))
	else:
		Props.ceiling_light(b, P(cx, cz, CEIL), 0.0, "dead")

	Props.flush_pending(node)
	b.commit(node)

func _clutter() -> void:
	# generic dressing so no room reads as an empty box. Big things hug walls,
	# small things cluster near them.
	var x0 := _x0()
	var x1 := _x1()
	var z0 := _z0()
	var z1 := _z1()
	var n := 5 + rng.randi_range(0, 4)
	for i in n:
		var wall := rng.randi_range(0, 3)
		var px := 0.0
		var pz := 0.0
		match wall:
			0:
				px = rng.randf_range(x0 + 1.0, x1 - 1.0)
				pz = z1 - 0.6
			1:
				px = rng.randf_range(x0 + 1.0, x1 - 1.0)
				pz = z0 + 0.6
			2:
				px = x0 + 0.7
				pz = rng.randf_range(z0 + 1.0, z1 - 1.0)
			_:
				px = x1 - 0.7
				pz = rng.randf_range(z0 + 1.0, z1 - 1.0)
		var kind := rng.randi_range(0, 6)
		match kind:
			0:
				Props.cabinet(b, P(px, pz), rng.randf_range(0, TAU), 0.9, 1.8, 0.5)
			1:
				Props.bin(b, P(px, pz))
			2:
				Props.debris(b, P(px, pz), rng, 5)
			3:
				Props.chair(b, P(px, pz), rng.randf_range(0, TAU))
			4:
				b.box("wood", P(px, pz, 0.3), Vector3(0.6, 0.6, 0.5), rng.randf_range(0, TAU))
				b.box("wood", P(px + 0.1, pz + 0.1, 0.75), Vector3(0.4, 0.3, 0.4), rng.randf_range(0, TAU))
			5:
				Props.trolley(b, P(px, pz), rng.randf_range(0, TAU))
			6:
				Props.iv_stand(b, P(px, pz))
		if rng.randf() < 0.5:
			Props.papers(b, P(px, pz), rng, 3)
	# something on the floor near the door
	Props.papers(b, P((x0 + x1) * 0.5, _wall_z() + (1.0 if side == "north" else -1.0)), rng, 2)

func _x0() -> float: return r.position.x
func _x1() -> float: return r.position.x + r.size.x
func _z0() -> float: return r.position.y
func _z1() -> float: return r.position.y + r.size.y
func _wall_z() -> float:
	return CORR_Z if side == "north" else -CORR_Z
func _inner_z() -> float:
	return _z0() + 1.2 if side == "north" else _z1() - 1.2

# ---------------------------------------------------------------- ground floor
func _reception() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	Props.desk(b, P((x0 + x1) * 0.5, zc - 1.6), 0.0, 3.2, 0.9)
	Props.cabinet(b, P(x0 + 0.8, zc + 1.6), 0.0, 0.9, 1.9, 0.5)
	Props.cabinet(b, P(x0 + 1.9, zc + 1.6), 0.0, 0.9, 1.9, 0.5)
	Props.chair(b, P((x0 + x1) * 0.5, zc - 2.6), PI)
	Props.poster(b, P(x0 + 0.4, zc - 0.2, 1.7), PI * 0.5, "res://textures/posters/p_health.jpg", 0.6, 0.85)
	Props.poster(b, P((x0 + x1) * 0.5, _z1() - 0.1, 1.6), PI, "res://textures/posters/p_visiting.jpg", 0.55, 0.8)
	Props.papers(b, P((x0 + x1) * 0.5, zc - 1.6), rng, 5)
	w.light(PA(x0 + 1.4, zc + 1.0, CEIL - 0.2), 0.5, Color(0.9, 0.95, 1.0), 7.0, true)
	# duty slip with the ward code
	w.station(PA((x0 + x1) * 0.5 + 0.8, zc - 1.6, 0.85), Vector3(0.4, 0.2, 0.3), "Read the duty slip", "note",
		{"head": "DUTY SLIP", "date": "11 March 1994",
		"body": "Sister on duty: F. NASSAR\nWard code changed this morning: 4173\n\nKeep the staff room locked. The girl in 44 got out again and stood in the corridor for an hour before anyone noticed."},
		{"id": "duty_slip", "clue": "code_ward", "once": false})
	# sealed ward note
	w.station(PA(x0 + 1.3, zc + 1.6, 1.1), Vector3(0.3, 0.2, 0.3), "Read the note", "note",
		{"head": "SISTER'S NOTE", "date": "12 March 1994", "body": "Ward B is sealed as of tonight. Do not admit anyone past the double doors.\n\nThe girl in 44 still calls out at night. I have stopped answering. God forgive me, I have stopped answering."},
		{"id": "note_sealed", "letter": "note_ward_sealed", "once": false})

func _waiting() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var rows := 4
	for i in rows:
		var z := _z0() + 1.6 + i * 1.5
		var count := int((x1 - x0) / 0.62) - 1
		Props.chair_row(b, P(x0 + 0.9, z), 0.0, count, 0.6)
	Props.chair_row(b, P(x0 + 0.9, _z1() - 1.2), PI, 8, 0.6)
	Props.gurney(b, P(x1 - 1.6, _z0() + 1.6), PI * 0.5)
	Props.wheelchair(b, P(x0 + 1.2, _z0() + 1.0), 0.6)
	Props.bin(b, P(x1 - 1.0, _z1() - 1.0))
	Props.papers(b, P((x0 + x1) * 0.5, (_z0() + _z1()) * 0.5), rng, 12)
	Props.poster(b, P((x0 + x1) * 0.5, _z1() - 0.12, 1.75), PI, "res://textures/posters/b_notice.jpg", 1.6, 1.1)
	Props.poster(b, P(x0 + 0.12, (_z0() + _z1()) * 0.5, 1.7), PI * 0.5, "res://textures/posters/p_wash.jpg", 0.5, 0.72)
	Props.decal_quad(b, P((x0 + x1) * 0.5 - 1.5, (_z0() + _z1()) * 0.5, 0.02), 0.0, "res://textures/posters/blood_a.png", 1.6)
	Props.decal_quad(b, P((x0 + x1) * 0.5 + 2.0, (_z0() + _z1()) * 0.5 - 1.0, 0.02), 0.0, "res://textures/posters/puddle.png", 2.0)
	w.light(PA((x0 + x1) * 0.5, _z0() + 2.5, CEIL - 0.15), 0.55, Color(0.8, 0.9, 1.0), 9.0, true)
	w.station(PA(x0 + 1.0, _z0() + 2.6, 0.6), Vector3(0.4, 0.3, 0.4), "Read the letter", "note",
		{"head": "PATIENT 44", "date": "undated", "body": "They wrote a number on my wrist this morning. 44.\n\nI had a name before. I am sure I had a name."},
		{"id": "letter1", "letter": "letter_1", "once": false})

func _triage() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	Props.bed(b, P(x0 + 1.4, zc), 0.0)
	Props.screen(b, P(x0 + 2.6, zc), PI * 0.5, 3)
	Props.cabinet(b, P(x1 - 0.7, _z1() - 0.5), 0.0, 0.8, 1.7, 0.45)
	Props.sink(b, P(x1 - 0.7, _z0() + 0.6), PI * 0.5)
	Props.trolley(b, P(x0 + 1.4, zc + 1.4), 0.0)
	Props.poster(b, P(x1 - 0.13, zc, 1.6), -PI * 0.5, "res://textures/posters/c_patient44.jpg", 0.5, 0.68)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.6, Color(0.95, 0.95, 1.0), 7.0, false)
	if spec.get("battery", true):
		w.station(PA(x0 + 1.4, zc + 0.5, 0.75), Vector3(0.3, 0.2, 0.3), "Take batteries", "item",
			{"item": "battery", "label": "Batteries"}, {"id": "batt_" + str(int(x0)), "item": "battery"})

func _er() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	for i in 3:
		Props.gurney(b, P(x0 + 1.5 + i * 2.2, zc - 1.2), 0.0, i != 1)
		Props.iv_stand(b, P(x0 + 2.1 + i * 2.2, zc - 0.6))
	Props.screen(b, P(x0 + 3.0, zc + 1.2), PI, 3)
	Props.trolley(b, P(x1 - 1.2, _z0() + 0.8), PI * 0.5)
	Props.decal_quad(b, P((x0 + x1) * 0.5, zc + 0.4, 0.02), 0.0, "res://textures/posters/blood_b.png", 2.4)
	Props.papers(b, P((x0 + x1) * 0.5, zc), rng, 8)
	w.light(PA(x0 + 2.0, zc - 1.0, CEIL - 0.15), 0.9, Color(0.95, 0.97, 1.0), 10.0, true)
	w.station(PA(x1 - 1.2, _z0() + 0.8, 0.9), Vector3(0.3, 0.2, 0.3), "Search the trolley", "item",
		{"item": "battery"}, {"id": "batt_er", "item": "battery"})

func _staff() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	Props.lockers(b, P(x0 + 1.4, _z1() - 0.5), 0.0, 4)
	Props.desk(b, P((x0 + x1) * 0.5, zc), 0.0, 1.8, 0.7)
	Props.chair(b, P((x0 + x1) * 0.5, zc - 0.7), PI)
	Props.chair(b, P((x0 + x1) * 0.5 + 0.8, zc - 0.7), PI)
	Props.radiator(b, P(x1 - 0.3, zc), -PI * 0.5, 1.4)
	Props.poster(b, P((x0 + x1) * 0.5, _z1() - 0.12, 1.6), PI, "res://textures/posters/p_quiet.jpg", 0.5, 0.7)
	w.station(PA((x0 + x1) * 0.5, zc, 0.78), Vector3(0.4, 0.15, 0.3), "Search the desk", "note",
		{"head": "STAFF ROOM", "date": "1994", "body": "The ward key is on the hook by the door. Take it and lock up behind you.\n\nDo not go past the double doors on the first floor. Whatever is in there is not a patient any more, whatever the doctor writes."},
		{"id": "staff_note", "item": "ward_key", "once": true, "message": "Ward key"})

func _cctv() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	Props.desk(b, P((x0 + x1) * 0.5, _z1() - 1.2), PI, 2.4, 0.8)
	Props.chair(b, P((x0 + x1) * 0.5, _z1() - 2.2), 0.0)
	for i in 6:
		b.box("dark", P(x0 + 0.8 + (i % 3) * 0.9, _z1() - 1.1, 1.35 + (i / 3) * 0.55), Vector3(0.7, 0.45, 0.06))
		b.box("lamp_cold", P(x0 + 0.8 + (i % 3) * 0.9, _z1() - 1.1, 1.32 + (i / 3) * 0.55), Vector3(0.6, 0.36, 0.02))
	Props.cabinet(b, P(x0 + 0.7, _z0() + 0.6), 0.0, 0.8, 1.6, 0.45)
	w.light(PA((x0 + x1) * 0.5, _z1() - 1.2, 1.6), 0.35, Color(0.4, 0.8, 1.0), 5.0, false)
	w.station(PA((x0 + x1) * 0.5, _z1() - 1.4, 1.0), Vector3(2.0, 1.0, 0.4), "Watch the tape", "note",
		{"head": "SECURITY TAPE", "date": "14 March 1994, 03:04",
		"body": "CAM 2 - EAST CORRIDOR.\n\nThe doctor walks past the camera at 03:10. He is carrying something the size of a doll, wrapped in a towel.\n\nHe does not come back.\n\nCAM 4 - COLD ROOM DOOR: the door is opened at 03:10 and closed at 03:11.\n\n(The tape runs on. At 03:41 something in the corridor moves that the camera does not show.)"},
		{"id": "cctv_tv", "clue": "cctv", "once": false, "flag": "cctv_seen"})

func _ward() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	var beds := int((x1 - x0) / 3.0)
	var back_z := _z1() - 0.06 if side == "north" else _z0() + 0.06
	var back_rot := PI if side == "north" else 0.0
	for i in beds:
		var bx := x0 + 1.6 + i * 3.0
		Props.bed(b, P(bx, zc - 0.6), 0.0, i == 1)
		Props.bed_rails(b, P(bx, zc - 0.6))
		Props.iv_stand(b, P(bx + 0.9, zc - 1.2))
		Props.wall_monitor(b, P(bx, back_z), back_rot, 1.72)
		Props.chair(b, P(bx + 1.15, zc + 0.55), PI * 0.5)
		Props.chair(b, P(bx - 1.15, zc + 0.55), -PI * 0.5)
		Props.bin(b, P(bx + 1.55, zc - 1.7))
		b.box("paint_white", P(bx - 0.75, zc - 0.6, 0.55), Vector3(0.4, 0.5, 0.4))
	for i in beds:
		Props.curtain_rail(b, P(x0 + 1.6 + i * 3.0 + 1.5, zc - 0.6), 2.0, PI * 0.5, 2.28)
	Props.wheelchair(b, P(x1 - 0.75, zc + 1.9), PI * 0.35)
	Props.gurney(b, P(x0 + 1.1, zc + 2.1), 0.12, false)
	Props.papers(b, P(x0 + 2.4, zc + 0.9), rng, 5)
	Props.screen(b, P((x0 + x1) * 0.5, zc + 1.4), 0.0, 3)
	Props.decal_quad(b, P((x0 + x1) * 0.5, zc - 0.2, 0.02), 0.0, "res://textures/posters/blood_smear.png", 2.0)
	Props.papers(b, P((x0 + x1) * 0.5, zc + 0.6), rng, 6)
	w.light(PA((x0 + x1) * 0.5, zc + 1.0, CEIL - 0.2), 0.5, Color(0.95, 0.9, 0.8), 8.0, true)
	w.station(PA(x0 + 1.6, zc - 0.6, 0.95), Vector3(0.5, 0.4, 0.5), "Read the letter", "note",
		{"head": "NIGHT", "date": "1994", "body": "They tie my hands to the rail at night. The sister says it is for my own good.\n\nIt is not for my own good."},
		{"id": "letter2_" + str(int(x0)), "letter": "letter_2", "once": false})

func _nurse() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	Props.desk(b, P((x0 + x1) * 0.5, zc + 1.0), PI, 3.0, 0.8)
	Props.chair(b, P((x0 + x1) * 0.5 - 0.6, zc + 0.2), 0.0)
	Props.chair(b, P((x0 + x1) * 0.5 + 0.6, zc + 0.2), 0.0)
	# drug cabinet with three drawers
	for i in 3:
		b.box("metal", P(x0 + 1.2 + i * 0.7, _z1() - 0.4, 0.9), Vector3(0.65, 0.5, 0.45))
		b.box("chrome", P(x0 + 1.2 + i * 0.7, _z1() - 0.62, 1.05), Vector3(0.3, 0.04, 0.03))
	w.light(PA((x0 + x1) * 0.5, zc + 1.0, CEIL - 0.2), 0.7, Color(1.0, 0.88, 0.7), 8.0, false)
	w.station(PA(x0 + 1.9, _z1() - 0.7, 0.95), Vector3(2.2, 0.9, 0.5), "Open the drawers", "order",
		{"title": "DRAWER ORDER", "prompt": "The trolley card says: 2, 3, 1.",
		"items": ["Drawer 1 - bandages", "Drawer 2 - ampoules", "Drawer 3 - keys"],
		"order": ["Drawer 2 - ampoules", "Drawer 3 - keys", "Drawer 1 - bandages"]},
		{"id": "drawers", "item": "decon_key", "clue": "drawers", "once": true, "message": "Decontamination key"})
	w.station(PA((x0 + x1) * 0.5, zc + 1.0, 0.82), Vector3(0.5, 0.2, 0.3), "Read the chart", "note",
		{"head": "TROLLEY CARD", "date": "13 March 1994", "body": "Morning round order for Ward B:\n\n2 - ampoules\n3 - keys\n1 - bandages\n\nDo not deviate. The keys are needed before six."},
		{"id": "trolley_card", "once": false})

func _med() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	for i in 3:
		b.box("metal", P(x0 + 0.9 + i * 1.6, _z1() - 0.4, 1.0), Vector3(1.4, 2.0, 0.4))
		for k in 3:
			b.box("chrome", P(x0 + 0.9 + i * 1.6, _z1() - 0.5, 0.5 + k * 0.6), Vector3(1.3, 0.03, 0.35))
	Props.trolley(b, P((x0 + x1) * 0.5, zc), 0.0)
	Props.poster(b, P((x0 + x1) * 0.5, _z0() + 0.12, 1.6), 0.0, "res://textures/posters/p_quarantine.jpg", 0.5, 0.7)
	w.light(PA((x0 + x1) * 0.5, zc + 0.8, CEIL - 0.2), 0.55, Color(0.9, 1.0, 0.9), 7.0, true)
	w.station(PA((x0 + x1) * 0.5, _z1() - 0.7, 1.1), Vector3(2.6, 1.2, 0.5), "Sort the vials", "order",
		{"title": "MEDICINE CABINET", "prompt": "The card reads: blue, amber, clear, red.",
		"items": ["Amber vial", "Red vial", "Blue vial", "Clear vial"],
		"order": ["Blue vial", "Amber vial", "Clear vial", "Red vial"]},
		{"id": "vials_" + str(int(x0)), "item": "fuse_a", "clue": "vials", "once": true, "message": "A 15A fuse"})

func _decon() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	b.slab("wall_tile", x0 + 0.2, zc - 1.2, x1 - 0.2, zc + 1.6, 0.02, true, false)
	for i in 3:
		b.box("chrome", P(x0 + 1.4 + i * 1.6, _z1() - 0.3, 2.4), Vector3(0.25, 0.25, 0.25))
		b.box("chrome", P(x0 + 1.4 + i * 1.6, _z1() - 0.6, 2.2), Vector3(0.06, 0.5, 0.06))
	Props.lockers(b, P(x0 + 1.2, _z0() + 0.6), 0.0, 3)
	Props.gurney(b, P(x1 - 1.4, zc), PI * 0.5)
	Props.sink(b, P(x0 + 0.7, _z1() - 0.6), PI)
	Props.decal_quad(b, P((x0 + x1) * 0.5, zc, 0.03), 0.0, "res://textures/posters/puddle.png", 2.2)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.45, Color(0.75, 0.95, 0.9), 7.0, true)
	w.station(PA(x1 - 1.4, zc, 0.95), Vector3(0.6, 0.4, 0.6), "Take the wristband", "note",
		{"head": "WRISTBAND", "date": "",
		"body": "A plastic band, cut through. On the outside, printed: 0044.\n\nOn the inside, in blue biro, in a small careful hand:\n\nMARIAM"},
		{"id": "wristband", "letter": "letter_4", "clue": "name", "item": "wristband", "once": true, "message": "Wristband - MARIAM"})

func _laundry() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	for i in 2:
		b.box("metal", P(x0 + 1.2 + i * 1.6, _z1() - 0.5, 0.9), Vector3(1.2, 1.2, 0.7))
		b.box("dark", P(x0 + 1.2 + i * 1.6, _z1() - 0.86, 0.9), Vector3(0.9, 0.9, 0.03))
	b.box("fabric", P((x0 + x1) * 0.5, zc, 0.35), Vector3(1.4, 0.7, 1.0))
	Props.debris(b, P((x0 + x1) * 0.5, zc + 1.4), rng, 5)
	Props.papers(b, P((x0 + x1) * 0.5, zc - 1.0), rng, 4)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.4, Color(0.9, 0.95, 1.0), 6.0, true)

func _store() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	for i in 2:
		for k in 3:
			b.box("metal", P(x0 + 1.0 + i * 2.0, _z1() - 0.4, 0.6 + k * 0.7), Vector3(1.8, 0.05, 0.6))
		for k in 2:
			b.box("wood", P(x0 + 1.0 + i * 2.0, _z1() - 0.4, 0.75 + k * 0.7), Vector3(0.6, 0.4, 0.5))
	Props.debris(b, P((x0 + x1) * 0.5, zc), rng, 8)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.3, Color(0.8, 0.85, 0.9), 6.0, true)
	w.station(PA(x0 + 1.0, _z1() - 0.6, 0.9), Vector3(0.5, 0.5, 0.6), "Search the shelf", "item",
		{"item": "battery"}, {"id": "batt_store_" + str(int(x0)), "item": "battery"})

# ---------------------------------------------------------------- floor 3
func _xray() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	Props.bed(b, P(x0 + 2.0, zc), PI * 0.5)
	b.box("dark", P((x0 + x1) * 0.5, _z1() - 0.15, 1.7), Vector3(1.4, 0.9, 0.08))
	for i in 3:
		b.box("lamp_cold", P((x0 + x1) * 0.5 - 0.4 + i * 0.4, _z1() - 0.2, 1.7), Vector3(0.3, 0.7, 0.02))
	Props.cabinet(b, P(x1 - 0.7, _z0() + 0.8), 0.0, 0.8, 1.6, 0.45)
	Props.poster(b, P(x0 + 0.13, zc, 1.7), PI * 0.5, "res://textures/posters/p_xray.jpg", 0.5, 0.72)
	w.light(PA((x0 + x1) * 0.5, _z1() - 0.2, 1.75), 0.6, Color(0.6, 0.85, 1.0), 5.0, false)
	w.station(PA((x0 + x1) * 0.5, _z1() - 0.6, 1.4), Vector3(1.5, 1.0, 0.5), "Order the films", "order",
		{"title": "LIGHTBOX", "prompt": "Three films, no labels. Read the dates on the corner.",
		"items": ["Film A - 1991", "Film B - 1988", "Film C - 1994"],
		"order": ["Film B - 1988", "Film A - 1991", "Film C - 1994"]},
		{"id": "xray", "clue": "xray", "once": false})

func _lab() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	Props.desk(b, P((x0 + x1) * 0.5, zc), 0.0, 3.0, 0.9)
	for i in 4:
		b.box("glass", P(x0 + 0.9 + i * 0.8, zc - 0.2, 0.9), Vector3(0.12, 0.3, 0.12))
	Props.cabinet(b, P(x0 + 0.7, _z1() - 0.5), 0.0, 0.9, 1.8, 0.5)
	Props.sink(b, P(x1 - 0.7, _z1() - 0.5), PI)
	Props.poster(b, P((x0 + x1) * 0.5, _z0() + 0.12, 1.6), 0.0, "res://textures/posters/p_health.jpg", 0.55, 0.8)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.15), 0.65, Color(0.9, 1.0, 0.95), 7.0, true)
	w.station(PA((x0 + x1) * 0.5, zc, 0.85), Vector3(0.8, 0.3, 0.5), "Balance the scale", "order",
		{"title": "PHARMACY SCALE", "prompt": "Balance the pan: 9 grams exactly.",
		"items": ["5 g", "3 g", "1 g", "10 g"],
		"order": ["5 g", "3 g", "1 g"]},
		{"id": "scale", "item": "fuse_b", "clue": "scale", "once": true, "message": "A 5A fuse"})

func _morgue() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	for i in 8:
		var gx := x0 + 1.0 + (i % 4) * 1.0
		var gz := _z1() - 0.3 - (i / 4) * 0.9
		b.box("metal", P(gx, gz, 0.7 + (i / 4) * 0.7), Vector3(0.9, 0.6, 0.06))
		b.box("chrome", P(gx, gz - 0.06, 0.7 + (i / 4) * 0.7), Vector3(0.25, 0.04, 0.03))
	Props.gurney(b, P((x0 + x1) * 0.5, zc - 1.0), 0.0, true)
	Props.decal_quad(b, P((x0 + x1) * 0.5, zc, 0.02), 0.0, "res://textures/posters/blood_b.png", 2.0)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.35, Color(0.6, 0.85, 1.0), 7.0, true)
	w.station(PA(x0 + 0.8, _z0() + 0.6, 0.9), Vector3(0.6, 0.3, 0.4), "Cold room keypad", "keypad",
		{"title": "COLD ROOM", "code": "0310", "prompt": "Four digits. The time on the tape."},
		{"id": "morgue_keypad", "flag": "cold_open", "once": true, "message": "The chain drops."})
	w.station(PA(x0 + 2.5, _z1() - 0.8, 0.9), Vector3(1.2, 0.8, 0.4), "Open drawer 44", "note",
		{"head": "DRAWER 44", "date": "",
		"body": "The drawer is empty except for a folded towel and a smell of formalin.\n\nOn the underside of the tray, scratched with a nail:\n\n13 - 27 - 4\n\nHe said it out loud like a prayer."},
		{"id": "drawer44", "letter": "letter_6", "clue": "locker", "once": true, "locked_if": "cold_open", "locked_msg": "The drawer bank is chained. Open it from the panel first."})

func _records() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	for i in 3:
		b.box("metal", P(x0 + 1.0 + i * 1.8, _z1() - 0.35, 1.0), Vector3(1.6, 2.0, 0.35))
		for k in 4:
			b.box("dark", P(x0 + 1.0 + i * 1.8, _z1() - 0.5, 0.3 + k * 0.5), Vector3(1.4, 0.42, 0.02))
	Props.desk(b, P((x0 + x1) * 0.5, zc - 1.0), 0.0, 2.0, 0.7)
	Props.lockers(b, P(x0 + 1.0, _z0() + 0.5), 0.0, 4)
	Props.papers(b, P((x0 + x1) * 0.5, zc), rng, 10)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.5, Color(1.0, 0.92, 0.75), 7.0, true)
	w.station(PA((x0 + x1) * 0.5, zc - 1.0, 0.8), Vector3(0.5, 0.2, 0.4), "Read the file", "note",
		{"head": "PATIENT FILE - 44", "date": "14 March 1994", "body": "NAME: withheld\nAGE: approx. 24\n\nCAUSE OF DEATH: respiratory failure, secondary to wrong administration.\n\nINJECTION GIVEN 03:10. VIAL MISLABELLED. NO DISCIPLINARY ACTION."},
		{"id": "file44", "letter": "file_44", "once": false})
	w.station(PA(x0 + 1.0, _z0() + 0.5, 0.9), Vector3(1.6, 1.8, 0.5), "Locker 27", "keypad",
		{"title": "LOCKER 27", "code": "13274", "prompt": "Three numbers, then the patient."},
		{"id": "locker27", "item": "doll", "clue": "", "once": true, "message": "A cloth doll, hair knotted at its throat"})

func _generator() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	b.box("metal_rust", P((x0 + x1) * 0.5, zc + 1.4, 0.8), Vector3(2.6, 1.6, 1.2))
	b.box("metal_rust", P((x0 + x1) * 0.5, zc + 1.4, 1.75), Vector3(0.3, 0.4, 0.3))
	Props.pipes(b, x0 + 0.4, zc + 0.6, x1 - 0.4, zc + 0.6, 2.6, 0.06)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.3, Color(0.9, 0.8, 0.6), 6.0, true)
	w.station(PA((x0 + x1) * 0.5, zc - 0.6, 1.2), Vector3(1.2, 1.0, 0.3), "Wire the generator", "connect",
		{"title": "BACKUP GENERATOR", "prompt": "Red-A, Blue-C, Yellow-D, Black-B.",
		"left": ["Red", "Blue", "Yellow", "Black"], "right": ["A", "B", "C", "D"],
		"pairs": [0, 2, 3, 1]},
		{"id": "wiring", "flag": "power", "clue": "generator", "once": true, "message": "The lights come on somewhere above."})

# ---------------------------------------------------------------- floor 4
func _iso() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	b.box("wall_tile", P((x0 + x1) * 0.5, _z1() - 0.1, 1.7), Vector3(1.2, 0.9, 0.08))
	for i in 4:
		b.box("chrome", P((x0 + x1) * 0.5 - 0.4 + i * 0.27, _z1() - 0.2, 1.7), Vector3(0.04, 0.85, 0.04))
	Props.bed(b, P(x0 + 1.6, zc), 0.0, true)
	Props.chair(b, P(x1 - 1.2, zc + 0.8), -PI * 0.5)
	Props.decal_quad(b, P((x0 + x1) * 0.5, zc - 0.4, 0.02), 0.0, "res://textures/posters/blood_smear.png", 1.8)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.25, Color(0.9, 0.95, 1.0), 6.0, true)
	w.station(PA(x0 + 1.6, zc, 0.95), Vector3(0.6, 0.4, 0.6), "Read the letter", "note",
		{"head": "WHAT I AM NOW", "date": "no date", "body": "I do not know what I am now. I know the corridors.\n\nYou stopped. I do not know why you stopped."},
		{"id": "letter8_" + str(int(x0)), "letter": "letter_8", "once": false})
	# the intercom: only speaks if the power is back
	b.box("metal", P(x1 - 0.25, zc, 1.35), Vector3(0.14, 0.3, 0.22))
	b.box("dark", P(x1 - 0.33, zc, 1.35), Vector3(0.02, 0.2, 0.14))
	w.station(PA(x1 - 0.45, zc, 1.35), Vector3(0.3, 0.5, 0.4), "Use the intercom", "dial",
		{"title": "INTERCOM", "prompt": "Dead. Somewhere a frequency still carries.", "target": 87.6, "tol": 0.3},
		{"id": "intercom_" + str(int(x0)), "locked_if": "power", "locked_msg": "Dead. No power in the wing.",
		"letter": "letter_7", "clue": "ritual", "once": false})

func _hydro() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	b.box("paint_white", P(x0 + 1.6, zc, 0.45), Vector3(1.8, 0.9, 1.2))
	b.slab("wall_tile", x0 + 0.2, _z0() + 0.2, x1 - 0.2, _z1() - 0.2, 0.02, true, false)
	Props.pipes(b, x0 + 0.4, _z1() - 0.4, x1 - 0.4, _z1() - 0.4, 2.2, 0.05)
	Props.decal_quad(b, P((x0 + x1) * 0.5, zc, 0.02), 0.0, "res://textures/posters/puddle.png", 3.0)
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.2), 0.35, Color(0.7, 0.9, 1.0), 7.0, true)
	w.station(PA((x0 + x1) * 0.5, _z1() - 0.7, 1.4), Vector3(1.4, 0.8, 0.3), "Set the valves", "toggle",
		{"title": "HYDROTHERAPY VALVES", "prompt": "Cold 2.4, warm 1.1, drain 3.6 bar.",
		"labels": ["Cold", "Warm", "Drain"], "values": [0.0, 1.0, 2.0], "targets": [2, 0, 3], "pattern": [2, 0, 3]},
		{"id": "valves", "item": "sealed_key", "clue": "valves", "once": true, "message": "A brass key"})

func _chapel() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	for i in 3:
		b.box("wood", P(x0 + 1.2, zc - 1.2 + i * 1.1, 0.45), Vector3(2.2, 0.1, 0.4))
		b.box("wood", P(x0 + 1.2, zc - 1.2 + i * 1.1, 0.2), Vector3(2.2, 0.4, 0.08))
	b.box("wood", P(x1 - 1.4, zc, 0.5), Vector3(0.9, 1.0, 0.6))
	for i in 3:
		b.box("lamp_warm", P(x1 - 1.6 + i * 0.2, zc - 0.4, 1.05), Vector3(0.06, 0.18, 0.06))
	w.light(PA(x1 - 1.4, zc, 1.4), 1.1, Color(1.0, 0.7, 0.4), 7.0, true)
	w.station(PA(x1 - 1.4, zc, 1.05), Vector3(0.6, 0.3, 0.6), "Read the letter", "note",
		{"head": "THE DOCTOR'S LETTER", "date": "1994", "body": "The patient in 44 died at 03:10. The vial was mislabelled by the pharmacy; the pharmacy says the order came from me.\n\nI have written what happened. I have not written who I am."},
		{"id": "letter3_chapel", "letter": "letter_3", "once": false})

func _sealed() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var zc := (_z0() + _z1()) * 0.5
	b.slab("floor_concrete", x0 + 0.2, _z0() + 0.2, x1 - 0.2, _z1() - 0.2, 0.01, true, false)
	# chalk circle
	for i in 24:
		var a := TAU * i / 24.0
		b.box("paint_white", P((x0 + x1) * 0.5 + cos(a) * 1.4, zc + sin(a) * 1.4, 0.02), Vector3(0.16, 0.01, 0.16), a, false)
	b.box("wood", P((x0 + x1) * 0.5, zc, 0.45), Vector3(1.0, 0.9, 0.7))
	b.box("fabric", P((x0 + x1) * 0.5, zc, 0.92), Vector3(1.1, 0.03, 0.8))
	w.light(PA((x0 + x1) * 0.5, zc, CEIL - 0.3), 0.4, Color(0.8, 0.7, 1.0), 6.0, true)
	w.station(PA((x0 + x1) * 0.5, zc, 1.0), Vector3(1.2, 0.6, 1.0), "The altar", "ritual",
		{"title": "THE SEALED ROOM"}, {"id": "altar", "once": false})

# The wall above the dado used to read as one flat painted plane. Give it the
# things a real ward wall carries: a conduit run, plates and sockets at hand
# height, grime where water ran down, and a vent.
func _wall_detail() -> void:
	var x0 := _x0()
	var x1 := _x1()
	var z0 := _z0()
	var z1 := _z1()
	var back_z := z1 - 0.1 if side == "north" else z0 + 0.1
	var back_rot := PI if side == "north" else 0.0
	var face := -0.1 if side == "north" else 0.1
	# conduit run high on the back wall
	Props.pipes(b, x0 + 0.45, back_z + face * 0.35, x1 - 0.45, back_z + face * 0.35, 2.62, 0.032)
	# grime running down from the ceiling line
	for i in 1 + rng.randi_range(0, 2):
		var gx := rng.randf_range(x0 + 0.8, x1 - 0.8)
		var gh := rng.randf_range(1.9, 2.7)
		Props.decal_quad(b, P(gx, back_z + face * 0.06, gh), back_rot,
			"res://textures/posters/grime.png", rng.randf_range(1.1, 2.0))
	# plates and sockets at hand height
	for i in 1 + rng.randi_range(0, 2):
		var px := rng.randf_range(x0 + 0.7, x1 - 0.7)
		b.box("paint_white", P(px, back_z + face * 0.05, 1.34), Vector3(0.09, 0.13, 0.03), back_rot)
		b.box("dark", P(px, back_z + face * 0.05, 1.34), Vector3(0.05, 0.02, 0.01), back_rot)
	# extract vent, high on a side wall
	if rng.randf() < 0.6:
		var vz := rng.randf_range(z0 + 1.2, z1 - 1.2)
		b.box("metal", P(x1 - 0.1, vz, 2.75), Vector3(0.04, 0.34, 0.5), 0.0)
		for i in 4:
			b.box("dark", P(x1 - 0.13, vz, 2.62 + i * 0.08), Vector3(0.02, 0.03, 0.44), 0.0)
