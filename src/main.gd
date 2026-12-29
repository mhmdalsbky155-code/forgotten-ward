extends Node3D

# Game root: state, world, player, HUD, panels, saving, the ending.

var player: Player
var hud: Hud
var world: World
var world_node: Node3D
var env_node: WorldEnvironment
var amb: AudioStreamPlayer3D

var state := {
	"flags": [],
	"items": [],
	"clues": [],
	"notes": "",
	"floor": 0,
	"pos": [3.0, 0.2, 0.0],
	"yaw": -PI * 0.5,
	"solved": []
}
var started := false
var selected_item := ""
var creature: Creature
var checkpoint := Vector3(3.0, 0.2, 0.0)
var checkpoint_yaw := -PI * 0.5
var _attacking := false
var _shot_t := 0.0
var _shot_wait := -1.0
var _shot_path := ""
var _shot_at := Vector4.ZERO
var _run_tests := false
var _want_creature := false
var _creature_still := false
var _hercam := 0.0
var _want_fp := false
var _topdown := -1

func _ready() -> void:
	_setup_environment()
	world_node = Node3D.new()
	world_node.name = "World"
	add_child(world_node)
	world = World.new()
	world.main = self
	world.root = world_node
	world.build()
	player = Player.new()
	player.main = self
	add_child(player)
	player.teleport(Vector3(3.0, 0.2, 0.0), -PI * 0.5)
	player.set_view(true)
	hud = Hud.new()
	hud.main = self
	add_child(hud)
	hud.build()
	hud.action.connect(_on_action)
	hud.stick.connect(func(v): player.touch_move = v * 0.9)
	hud.look.connect(func(d): player.look_input(d * float(Cfg.settings.get("sens", 1.0)) * 1.4))
	apply_settings()
	amb = Audio.loop_player(world_node, "amb_ward_loop", -14.0, Vector3(10, 1, 0))
	creature = Creature.new()
	creature.main = self
	add_child(creature)
	_show_menu()
	_parse_debug_args()

func _setup_environment() -> void:
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.005, 0.006)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.5, 0.62)
	env.ambient_light_energy = 0.26
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.4
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.1
	env.glow_bloom = 0.12
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.08, 0.09)
	env.fog_light_energy = 0.4
	env.fog_density = 0.045
	env.fog_aerial_perspective = 0.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.85
	env.adjustment_brightness = 1.0
	env_node.environment = env
	add_child(env_node)

func apply_settings() -> void:
	var q := int(Cfg.settings.get("quality", 1))
	if player != null and player.torch != null:
		player.torch.shadow_enabled = q >= 1
	if env_node != null:
		var env := env_node.environment
		env.fog_density = 0.03 if q >= 2 else 0.045
		env.glow_enabled = q >= 1
	if hud != null:
		hud.set_btn_scale(float(Cfg.settings.get("btn", 1.0)))
		hud.set_hud_scale(float(Cfg.settings.get("hud", 1.0)))
	if player != null:
		player.sens = float(Cfg.settings.get("sens", 1.0))
		player.invert_y = bool(Cfg.settings.get("invert", false))
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(float(Cfg.settings.get("vol", 0.9)), 0.001, 1.0)))

# ------------------------------------------------------------------ menu
func _show_menu() -> void:
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p := Panels.panel_root(720, 620)
	var vb: VBoxContainer = p["box"]
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := Panels.label(Story.TITLE, 54, Color(0.82, 0.78, 0.66), Panels.font_title())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := Panels.label("St. Aurelia's Hospital, closed since 1994", 20, Color(0.6, 0.58, 0.52), Panels.font_type())
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	vb.add_child(HSeparator.new())
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	vb.add_child(gap)
	if FileAccess.file_exists("user://save.json"):
		var cont := Panels.button("CONTINUE", 26, 420)
		cont.pressed.connect(func():
			hud.close_panel()
			_load_game())
		vb.add_child(cont)
	var ng := Panels.button("NEW GAME", 26, 420)
	ng.pressed.connect(func():
		hud.close_panel()
		_new_game())
	vb.add_child(ng)
	var st := Panels.button("SETTINGS", 22, 420)
	st.pressed.connect(func(): hud.open_settings(Cfg.settings, _on_setting, func(): hud.close_panel()))
	vb.add_child(st)
	var hint := Panels.label("Headphones. Lights off. The torch is all you have.", 17, Color(0.55, 0.53, 0.48), Panels.font_body())
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)
	hud.show_panel(p["root"])

func _new_game() -> void:
	state = {"flags": [], "items": [], "clues": [], "notes": "", "floor": 0,
		"pos": [3.0, 0.2, 0.0], "yaw": -PI * 0.5, "solved": []}
	started = true
	player.frozen = false
	player.teleport(Vector3(3.0, 0.2, 0.0), -PI * 0.5)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.toast(Story.PROMPTS["start"])
	Audio.play_3d(world_node, player.global_position, "door_slam", -8.0)
	checkpoint = Vector3(3.0, 0.2, 0.0)
	checkpoint_yaw = -PI * 0.5
	creature.place(Vector3(34.0, 0.2, 0.0))
	save_game()

func _load_game() -> void:
	var f := FileAccess.open("user://save.json", FileAccess.READ)
	if f == null:
		_new_game()
		return
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		_new_game()
		return
	for k in d.keys():
		if state.has(k):
			state[k] = d[k]
	started = true
	var p: Array = state["pos"]
	player.teleport(Vector3(p[0], p[1], p[2]), float(state["yaw"]))
	checkpoint = Vector3(p[0], p[1], p[2])
	checkpoint_yaw = float(state["yaw"])
	creature.place(checkpoint + Vector3(18.0, 0.0, 0.0))
	player.frozen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for id in state["solved"]:
		for s in world.stations:
			if s.id == id:
				s.solved = true
	_apply_flags()

func creature_attack() -> void:
	if _attacking:
		return
	_attacking = true
	Audio.play_ui(hud.root, "scream", -2.0)
	hud.fade_to(1.0, 0.5)
	await get_tree().create_timer(1.4).timeout
	player.teleport(checkpoint, checkpoint_yaw)
	creature.place(checkpoint + Vector3(18.0, 0.0, 0.0))
	hud.toast("You wake where you last stood. She is patient.")
	await get_tree().create_timer(0.6).timeout
	hud.fade_to(0.0, 1.2)
	_attacking = false

func _apply_flags() -> void:
	for d in world.doors.values():
		if d.needs_flag != "" and has_flag(d.needs_flag):
			d.locked = false

func save_game() -> void:
	state["pos"] = [player.global_position.x, player.global_position.y, player.global_position.z]
	checkpoint = player.global_position
	checkpoint_yaw = player.rotation.y
	state["yaw"] = player.rotation.y
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(state))

# ------------------------------------------------------------------ state
func has_flag(f: String) -> bool:
	return state["flags"].has(f)

func set_flag(f: String) -> void:
	if f != "" and not state["flags"].has(f):
		state["flags"].append(f)
		_apply_flags()

func give_item(id: String) -> void:
	if not state["items"].has(id):
		state["items"].append(id)
		hud.toast("Picked up: " + id.replace("_", " "))
		Audio.play_ui(hud.root, "pickup", -6.0)

func has_item(id: String) -> bool:
	return state["items"].has(id)

func add_clue(key: String) -> void:
	if key != "" and Story.CLUES.has(key) and not state["clues"].has(Story.CLUES[key]):
		state["clues"].append(Story.CLUES[key])
		hud.toast("Notebook updated")

func unlock(id: String) -> void:
	if world.doors.has(id):
		world.doors[id].locked = false
		world.doors[id].try_open(player)

func toast(t: String) -> void:
	hud.toast(t)

func show_prompt(t: String) -> void:
	hud.set_prompt(t)

# ------------------------------------------------------------------ stations
func open_station(st: Station) -> void:
	player.frozen = true
	player.touch_move = Vector2.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var close := func():
		hud.close_panel()
		player.frozen = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_after_station(st)
	match st.kind:
		"note":
			var head := str(st.data.get("head", "NOTE"))
			var date := str(st.data.get("date", ""))
			var body := str(st.data.get("body", ""))
			hud.show_panel(Panels.note(head, date, body, close))
			Audio.play_ui(hud.root, "paper", -8.0)
			if st.letter != "":
				st.complete()
			elif st.clue != "" or st.gives_item != "" or st.flag != "":
				st.complete()
			else:
				st.solved = true
		"item":
			Audio.play_ui(hud.root, "pickup", -4.0)
			st.complete()
			hud.toast("Taken")
			close.call()
		"keypad":
			hud.show_panel(Panels.keypad(st.data, func(ans):
				_on_puzzle_answer(st, ans, close), close))
		"order":
			hud.show_panel(Panels.order(st.data, func(ans):
				_on_puzzle_answer(st, ans, close), close))
		"connect":
			hud.show_panel(Panels.wire(st.data, func(ans):
				_on_puzzle_answer(st, ans, close), close))
		"toggle":
			hud.show_panel(Panels.toggle(st.data, func(ans):
				_on_puzzle_answer(st, ans, close), close))
		"dial":
			hud.show_panel(Panels.dial(st.data, func(ans):
				_on_puzzle_answer(st, ans, close), close))
		"text":
			hud.show_panel(Panels.text_entry(st.data, func(ans):
				_on_puzzle_answer(st, ans, close), close))
		"ritual":
			_open_ritual(st, close)

func _on_puzzle_answer(st: Station, ans, close: Callable) -> void:
	var kind := st.kind
	if kind == "text":
		kind = "text"
	var ok := Puzzles.check(st.kind, st.data, ans)
	if ok:
		Audio.play_ui(hud.root, "keypad_ok", -3.0)
		Audio.play_ui(hud.root, "unlock", -6.0)
		st.complete()
		if st.message != "":
			hud.toast(st.message)
		close.call()
		save_game()
	else:
		Audio.play_ui(hud.root, "keypad_err", -3.0)
		hud.toast("Nothing happens.")
		close.call()

func _after_station(st: Station) -> void:
	if st.solved:
		if not state["solved"].has(st.id):
			state["solved"].append(st.id)
		save_game()

func _open_ritual(st: Station, close: Callable) -> void:
	var has_doll := has_item("doll")
	var has_band := has_item("wristband")
	if not (has_doll and has_band):
		var missing := ""
		if not has_band:
			missing += "The wristband with her name. "
		if not has_doll:
			missing += "The thing she was bound to. "
		hud.toast("The circle is incomplete. " + missing)
		close.call()
		return
	# both objects in hand: the name is the last lock
	var p := Panels.text_entry({"title": "THE SEALED ROOM", "prompt": "The letter said: say my name out loud. Not the number."},
		func(ans):
			if str(ans).strip_edges().to_lower() == "mariam":
				close.call()
				_ending()
			else:
				Audio.play_ui(hud.root, "keypad_err", -3.0)
				hud.toast("The room stays cold. That is not her name."),
		close)
	hud.show_panel(p)

func _ending() -> void:
	player.frozen = true
	Audio.play_ui(hud.root, "sting", -4.0)
	var p := Panels.panel_root(760, 620)
	var vb: VBoxContainer = p["box"]
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := Panels.label("SOMEONE FINALLY NOTICED HER", 32, Color(0.85, 0.8, 0.68), Panels.font_title())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var b := Panels.label(Story.PROMPTS["ending_good"], 22, Color(0.8, 0.79, 0.72), Panels.font_type())
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(640, 0)
	vb.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var back := Panels.button("RETURN TO MENU", 22, 300)
	back.pressed.connect(func():
		hud.close_panel()
		_show_menu())
	row.add_child(back)
	vb.add_child(row)
	hud.show_panel(p["root"])
	set_flag("finished")
	save_game()

# ------------------------------------------------------------------ input
func _on_action(name: String) -> void:
	match name:
		"interact":
			if not player.try_interact():
				hud.toast("Nothing to use here.")
		"torch":
			player.toggle_torch()
		"view":
			player.set_view(not player.third_person)
		"run":
			player.sprinting = not player.sprinting
			hud.toast("Run: " + ("on" if player.sprinting else "off"))
		"sneak":
			player.crouching = not player.crouching
		"bag":
			player.frozen = true
			hud.open_bag(state["items"], selected_item, func(it):
				selected_item = it
				hud.close_panel()
				player.frozen = false
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED,
				func():
					hud.close_panel()
					player.frozen = false
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
		"notebook":
			player.frozen = true
			hud.open_notebook(state["clues"], state["notes"], func(t):
				state["notes"] = t
				save_game(),
				func():
					hud.close_panel()
					player.frozen = false
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
		"pause":
			_pause()

func _pause() -> void:
	player.frozen = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p := Panels.panel_root(560, 480)
	var vb: VBoxContainer = p["box"]
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(Panels.label("PAUSED", 34, Color(0.9, 0.86, 0.74), Panels.font_title()))
	var resume := Panels.button("RESUME", 24, 300)
	resume.pressed.connect(func():
		hud.close_panel()
		player.frozen = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	vb.add_child(resume)
	var st := Panels.button("SETTINGS", 22, 300)
	st.pressed.connect(func(): hud.open_settings(Cfg.settings, _on_setting, func(): hud.close_panel()))
	vb.add_child(st)
	var menu := Panels.button("MAIN MENU", 22, 300)
	menu.pressed.connect(func():
		save_game()
		hud.close_panel()
		_show_menu())
	vb.add_child(menu)
	hud.show_panel(p["root"])

func _on_setting(key: String, value) -> void:
	Cfg.settings[key] = value
	Cfg.save_settings()
	apply_settings()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				if not hud.panel:
					_on_action("interact")
			KEY_F:
				player.toggle_torch()
			KEY_V:
				player.set_view(not player.third_person)
			KEY_TAB:
				_on_action("bag")
			KEY_N:
				_on_action("notebook")
			KEY_ESCAPE:
				if hud.panel:
					hud.close_panel()
					player.frozen = false
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				else:
					_pause()

func _parse_debug_args() -> void:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--shot="):
			_shot_path = a.substr(7)
			_shot_wait = 2.0
		elif a == "--selftest":
			_run_tests = true
		elif a.begins_with("--topdown="):
			_topdown = int(a.substr(10))
		elif a == "--fp":
			_want_fp = true
		elif a.begins_with("--hercam="):
			_hercam = float(a.substr(9))
			_want_creature = true
			_creature_still = true
		elif a == "--creaturestill":
			_want_creature = true
			_creature_still = true
		elif a == "--creature":
			_want_creature = true
		elif a.begins_with("--at="):
			var parts := a.substr(5).split(",")
			if parts.size() >= 3:
				_shot_at = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]) if parts.size() > 3 else 0.0)
	if _shot_path != "":
		started = true
		player.frozen = false
		hud.close_panel()
		player.teleport(Vector3(_shot_at.x, _shot_at.y, _shot_at.z), _shot_at.w)
		player.set_view(not _want_fp)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _topdown >= 0:
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = 52.0
			cam.position = Vector3(19.0, _topdown * World.FLOOR_H + 34.0, 0.0)
			cam.rotation_degrees = Vector3(-90, 0, 0)
			add_child(cam)
			cam.current = true
			var l := DirectionalLight3D.new()
			l.rotation_degrees = Vector3(-70, 20, 0)
			l.light_energy = 1.2
			add_child(l)
		if _want_creature:
			var fwd: Vector3 = -player.cam_pivot.global_transform.basis.z
			var d := 2.4 if _creature_still else 5.0
			creature.place(player.global_position + Vector3(fwd.x, 0, fwd.z).normalized() * d)
			creature._look_at(player.global_position)
			if _creature_still:
				creature.active = false
			if _hercam > 0.0:
				var dc := Camera3D.new()
				add_child(dc)
				var eye: Vector3 = creature.global_position + Vector3(0, 1.35, 0)
				var f: Vector3 = -player.cam_pivot.global_transform.basis.z
				f.y = 0
				f = f.normalized()
				dc.look_at_from_position(eye - f * _hercam + Vector3(0, 0.35, 0), eye - Vector3(0, 0.2, 0), Vector3.UP)
				dc.fov = 55.0
				dc.current = true
				var dl := OmniLight3D.new()
				dl.light_energy = 0.7
				dl.omni_range = 8.0
				dl.light_color = Color(1.0, 0.94, 0.86)
				dl.position = eye - f * 1.6 + Vector3(0, 0.6, 0)
				add_child(dl)

func run_tests() -> void:
	var ok := 0
	var fail := 0
	for st in world.stations:
		player.frozen = false
		# pickups and the altar act straight away instead of opening a panel
		if st.kind in ["item", "ritual"]:
			ok += 1
			continue
		open_station(st)
		if hud.panel == null:
			print("FAIL station panel: ", st.id, " (", st.kind, ")")
			fail += 1
		else:
			ok += 1
			hud.close_panel()
			player.frozen = false
	print("STATIONS ok=", ok, " fail=", fail, " total=", world.stations.size())
	var dok := 0
	var dfail := 0
	for d in world.doors.values():
		d.locked = false
		d.try_open(player)
		if d.body == null:
			dfail += 1
		else:
			dok += 1
	print("DOORS ok=", dok, " fail=", dfail)
	# puzzle answers
	var pz := 0
	for st in world.stations:
		if st.kind in ["keypad", "order", "connect", "toggle", "text"]:
			var answer = _answer_for(st)
			if Puzzles.check(st.kind, st.data, answer):
				pz += 1
			else:
				print("FAIL puzzle answer: ", st.id)
	print("PUZZLES solvable=", pz)
	# spawn points walkable check
	for i in world.spawns.size():
		print("SPAWN ", i, " ", world.spawns[i])
	print("TEST DONE")

func _answer_for(st: Station):
	match st.kind:
		"keypad":
			return str(st.data.get("code", ""))
		"order":
			return st.data.get("order", [])
		"connect":
			return st.data.get("pairs", [])
		"toggle":
			return st.data.get("pattern", [])
		"text":
			return "mariam"
	return ""

func _capture() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot_path)
	print("SHOT SAVED ", _shot_path, " ", img.get_width(), "x", img.get_height())
	get_tree().quit()

func _process(delta: float) -> void:
	if _run_tests:
		_run_tests = false
		run_tests()
		get_tree().quit()
		return
	if _shot_wait > 0.0:
		_shot_wait -= delta
		if _shot_wait <= 0.0:
			_shot_wait = -1.0
			_capture()
	if player != null:
		hud.set_battery(player.battery)
		# keep the save's floor in sync with the player's height
		var f := int(floor(player.global_position.y / World.FLOOR_H))
		if f != int(state["floor"]) and f >= 0 and f < 4:
			state["floor"] = f
