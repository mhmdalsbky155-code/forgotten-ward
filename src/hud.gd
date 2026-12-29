class_name Hud
extends CanvasLayer

# Touch-first HUD: movement stick bottom-left, everything else on the right.
# Panels are swapped into a single holder so only one is open at a time.

signal action(name: String)
signal stick(vec: Vector2)
signal look(rel: Vector2)

var main: Node = null
var root: Control
var joy_base: Panel
var joy_knob: Panel
var prompt_label: Label
var toast_label: Label
var battery_fill: ColorRect
var hold_fill: ColorRect
var crosshair: Control
var holder: Control
var panel: Control = null
var buttons: Array = []
var vignette: TextureRect
var fade: ColorRect
var stick_vec := Vector2.ZERO
var _joy_id := -1
var _look_id := -1
var _joy_center := Vector2.ZERO
var _look_last := Vector2.ZERO
var _scale := 1.0
var _hud_scale := 1.0
var _time := 0.0

func build() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	vignette = TextureRect.new()
	var vt = load("res://textures/ui/vignette.png")
	if vt != null:
		vignette.texture = vt
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate = Color(1, 1, 1, 0.85)
	root.add_child(vignette)
	var grade := ColorRect.new()
	grade.color = Color(0.12, 0.26, 0.32, 0.10)
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(grade)
	# joystick
	joy_base = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.11, 0.28)
	sb.border_color = Color(0.8, 0.8, 0.75, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(200)
	joy_base.add_theme_stylebox_override("panel", sb)
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joy_base)
	joy_knob = Panel.new()
	var kb := StyleBoxFlat.new()
	kb.bg_color = Color(0.85, 0.85, 0.8, 0.25)
	kb.set_corner_radius_all(200)
	joy_knob.add_theme_stylebox_override("panel", kb)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joy_knob)
	# labels
	prompt_label = Panels.label("", 20, Color(0.92, 0.9, 0.84), Panels.font_body())
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_top = -170
	prompt_label.offset_bottom = -140
	prompt_label.offset_left = -300
	prompt_label.offset_right = 300
	root.add_child(prompt_label)
	toast_label = Panels.label("", 22, Color(0.95, 0.9, 0.7), Panels.font_body())
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_top = 90
	toast_label.offset_left = -360
	toast_label.offset_right = 360
	toast_label.modulate = Color(1, 1, 1, 0)
	root.add_child(toast_label)
	# crosshair
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := ColorRect.new()
	dot.color = Color(0.9, 0.9, 0.85, 0.35)
	dot.size = Vector2(4, 4)
	dot.position = Vector2(-2, -2)
	crosshair.add_child(dot)
	root.add_child(crosshair)
	# battery
	var bat_bg := ColorRect.new()
	bat_bg.color = Color(0.08, 0.08, 0.08, 0.6)
	bat_bg.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bat_bg.position = Vector2(28, 26)
	bat_bg.size = Vector2(150, 10)
	root.add_child(bat_bg)
	battery_fill = ColorRect.new()
	battery_fill.color = Color(0.85, 0.75, 0.4, 0.9)
	battery_fill.position = Vector2(0, 0)
	battery_fill.size = Vector2(150, 10)
	bat_bg.add_child(battery_fill)
	var bat_lbl := Panels.label("TORCH", 13, Color(0.7, 0.7, 0.65), Panels.font_body())
	bat_lbl.position = Vector2(28, 40)
	root.add_child(bat_lbl)
	# fade for attacks and transitions
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	# holder for panels
	holder = Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(holder)
	_make_buttons()
	_layout()

func _mk_button(nm: String, text: String, dx: float, dy: float, size: float) -> void:
	var c := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.09, 0.1, 0.42)
	sb.border_color = Color(0.75, 0.73, 0.66, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(size * 0.5))
	c.add_theme_stylebox_override("panel", sb)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Panels.label(text, int(16 * _hud_scale), Color(0.9, 0.88, 0.82), Panels.font_title())
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(l)
	root.add_child(c)
	buttons.append({"name": nm, "node": c, "dx": dx, "dy": dy, "size": size, "label": l})

func _make_buttons() -> void:
	for b in buttons:
		b["node"].queue_free()
	buttons.clear()
	_mk_button("interact", "USE", 30, 40, 104)
	_mk_button("torch", "TORCH", 30, 160, 82)
	_mk_button("bag", "BAG", 148, 60, 76)
	_mk_button("view", "VIEW", 148, 152, 72)
	_mk_button("run", "RUN", 236, 44, 66)
	_mk_button("sneak", "SNEAK", 240, 124, 66)
	_mk_button("notebook", "BOOK", 300, 210, 62)
	_mk_button("pause", "II", 26, 250, 54)

func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	var s := _scale
	for b in buttons:
		var size: float = b["size"] * s
		var c: Control = b["node"]
		c.size = Vector2(size, size)
		c.position = Vector2(vs.x - b["dx"] * s - size, vs.y - b["dy"] * s - size)
		b["label"].add_theme_font_size_override("font_size", int(16 * s * _hud_scale))
	var jr := 120.0 * s
	joy_base.size = Vector2(jr * 2, jr * 2)
	joy_base.position = Vector2(46 * s, vs.y - jr * 2 - 40 * s)
	_joy_center = joy_base.position + Vector2(jr, jr)
	joy_knob.size = Vector2(jr * 0.7, jr * 0.7)
	joy_knob.position = _joy_center - joy_knob.size * 0.5

func set_btn_scale(v: float) -> void:
	_scale = v
	_layout()

func set_hud_scale(v: float) -> void:
	_hud_scale = v
	_layout()

func _input(event: InputEvent) -> void:
	if panel != null:
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if _hit_button(p) != "":
				return
			if _joy_id == -1 and p.x < get_viewport().get_visible_rect().size.x * 0.42:
				_joy_id = event.index
				_joy_center = joy_base.position + joy_base.size * 0.5
				_update_stick(p)
			elif _look_id == -1:
				_look_id = event.index
				_look_last = p
		else:
			if event.index == _joy_id:
				_joy_id = -1
				stick_vec = Vector2.ZERO
				stick.emit(Vector2.ZERO)
				joy_knob.position = _joy_center - joy_knob.size * 0.5
			elif event.index == _look_id:
				_look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == _joy_id:
			_update_stick(event.position)
		elif event.index == _look_id:
			var d: Vector2 = event.position - _look_last
			_look_last = event.position
			look.emit(d)

func _update_stick(p: Vector2) -> void:
	var r := joy_base.size.x * 0.5
	var d := p - _joy_center
	var l := d.length()
	if l > r:
		d = d.normalized() * r
	stick_vec = d / r
	if stick_vec.length() < 0.12:
		stick_vec = Vector2.ZERO
	stick.emit(stick_vec)
	joy_knob.position = _joy_center + d - joy_knob.size * 0.5

func _hit_button(p: Vector2) -> String:
	for b in buttons:
		var c: Control = b["node"]
		var r := c.get_global_rect().grow(14)
		if r.has_point(p):
			Audio.play_ui(root, "keypad_beep", -14.0)
			action.emit(b["name"])
			return b["name"]
	return ""

func _process(delta: float) -> void:
	_time += delta
	if toast_label.modulate.a > 0.01:
		toast_label.modulate.a = maxf(0.0, toast_label.modulate.a - delta * 0.4)

func fade_to(a: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, secs)

func set_prompt(t: String) -> void:
	if prompt_label.text != t:
		prompt_label.text = t

func toast(t: String) -> void:
	toast_label.text = t
	toast_label.modulate.a = 1.0

func set_battery(v: float) -> void:
	battery_fill.size.x = 150.0 * clampf(v, 0.0, 1.0)
	battery_fill.color = Color(0.85, 0.75, 0.4, 0.9) if v > 0.25 else Color(0.85, 0.3, 0.25, 0.9)

func show_panel(p: Control) -> void:
	close_panel()
	panel = p
	holder.add_child(p)
	holder.mouse_filter = Control.MOUSE_FILTER_STOP

func close_panel() -> void:
	if panel != null:
		panel.queue_free()
		panel = null
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

func open_notebook(clues: Array, free_text: String, on_save: Callable, on_close: Callable) -> void:
	var p := Panels.panel_root(760, 820)
	var vb: VBoxContainer = p["box"]
	vb.add_child(Panels.label("NOTEBOOK", 30, Color(0.92, 0.88, 0.76), Panels.font_title()))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	for c in clues:
		var l := Panels.label("- " + str(c), 18, Color(0.8, 0.79, 0.72), Panels.font_type())
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(680, 0)
		col.add_child(l)
	if clues.size() == 0:
		col.add_child(Panels.label("Nothing written yet.", 18, Color(0.6, 0.6, 0.55), Panels.font_body()))
	col.add_child(HSeparator.new())
	var te := TextEdit.new()
	te.text = free_text
	te.custom_minimum_size = Vector2(680, 200)
	te.add_theme_font_size_override("font_size", 20)
	te.add_theme_font_override("font", Panels.font_type())
	te.placeholder_text = "write what you noticed..."
	col.add_child(te)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var save := Panels.button("SAVE", 20, 130)
	save.pressed.connect(func():
		on_save.call(te.text)
		on_close.call())
	var close := Panels.button("CLOSE", 20, 130)
	close.pressed.connect(on_close)
	row.add_child(save)
	row.add_child(close)
	vb.add_child(row)
	show_panel(p["root"])

func open_bag(items: Array, selected: String, on_select: Callable, on_close: Callable) -> void:
	var p := Panels.panel_root(700, 520)
	var vb: VBoxContainer = p["box"]
	vb.add_child(Panels.label("BAG", 30, Color(0.92, 0.88, 0.76), Panels.font_title()))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	if items.size() == 0:
		col.add_child(Panels.label("Empty. Only the torch, and it is dying.", 18, Color(0.6, 0.6, 0.55), Panels.font_body()))
	for it in items:
		var nm := str(it)
		var b := Panels.button(("> " if nm == selected else "  ") + nm, 22, 620)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): on_select.call(nm))
		col.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var close := Panels.button("CLOSE", 20, 130)
	close.pressed.connect(on_close)
	row.add_child(close)
	vb.add_child(row)
	show_panel(p["root"])

func open_settings(cfg: Dictionary, on_change: Callable, on_close: Callable) -> void:
	var p := Panels.panel_root(700, 700)
	var vb: VBoxContainer = p["box"]
	vb.add_child(Panels.label("SETTINGS", 30, Color(0.92, 0.88, 0.76), Panels.font_title()))
	var grid := VBoxContainer.new()
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("separation", 14)
	vb.add_child(grid)
	_slider_row(grid, "Look sensitivity", 0.3, 3.0, float(cfg.get("sens", 1.0)), func(v): on_change.call("sens", v))
	_slider_row(grid, "Stick sensitivity", 0.5, 2.5, float(cfg.get("stick", 1.0)), func(v): on_change.call("stick", v))
	_slider_row(grid, "Button size", 0.7, 1.6, float(cfg.get("btn", 1.0)), func(v): on_change.call("btn", v))
	_slider_row(grid, "Volume", 0.0, 1.0, float(cfg.get("vol", 0.9)), func(v): on_change.call("vol", v))
	var qrow := HBoxContainer.new()
	qrow.add_child(Panels.label("Graphics", 20, Color(0.85, 0.84, 0.78), Panels.font_body()))
	var opt := OptionButton.new()
	opt.add_item("Low", 0)
	opt.add_item("Medium", 1)
	opt.add_item("High", 2)
	opt.selected = int(cfg.get("quality", 1))
	opt.item_selected.connect(func(i): on_change.call("quality", i))
	qrow.add_child(opt)
	grid.add_child(qrow)
	var inv := CheckButton.new()
	inv.text = "Invert vertical look"
	inv.button_pressed = bool(cfg.get("invert", false))
	inv.toggled.connect(func(v): on_change.call("invert", v))
	grid.add_child(inv)
	var lefty := CheckButton.new()
	lefty.text = "Movement pad on the right"
	lefty.button_pressed = bool(cfg.get("lefty", false))
	lefty.toggled.connect(func(v): on_change.call("lefty", v))
	grid.add_child(lefty)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var close := Panels.button("CLOSE", 20, 130)
	close.pressed.connect(on_close)
	row.add_child(close)
	vb.add_child(row)
	show_panel(p["root"])

func _slider_row(parent: Control, text: String, lo: float, hi: float, val: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var l := Panels.label(text, 20, Color(0.85, 0.84, 0.78), Panels.font_body())
	l.custom_minimum_size = Vector2(240, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = val
	s.custom_minimum_size = Vector2(300, 30)
	s.value_changed.connect(func(v): cb.call(v))
	row.add_child(s)
	parent.add_child(row)
