class_name Panels
extends RefCounted

# Factory functions for the UI panels. Every panel is a full-screen Control
# with a dimmed backdrop; the game keeps running behind it only for notes.

const C_BG := Color(0.04, 0.045, 0.05, 0.94)
const C_LINE := Color(0.55, 0.52, 0.44, 0.55)
const C_TEXT := Color(0.86, 0.85, 0.8)
const C_DIM := Color(0.62, 0.6, 0.55)

static func font_title() -> Font:
	return load("res://fonts/Oswald.ttf")

static func font_body() -> Font:
	return load("res://fonts/Inter.ttf")

static func font_type() -> Font:
	return load("res://fonts/IBMPlexMono-Regular.ttf.ttf")

static func label(text: String, size: int = 20, col: Color = C_TEXT, f: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if f != null:
		l.add_theme_font_override("font", f)
	return l

static func button(text: String, size: int = 22, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", font_title())
	b.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.11, 0.9)
	sb.border_color = Color(0.4, 0.38, 0.32, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	b.add_theme_stylebox_override("normal", sb)
	var sb2 := sb.duplicate()
	sb2.bg_color = Color(0.22, 0.2, 0.16, 0.95)
	b.add_theme_stylebox_override("hover", sb2)
	b.add_theme_stylebox_override("pressed", sb2)
	if min_w > 0:
		b.custom_minimum_size.x = min_w
	return b

static func panel_root(w: float, h: float) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var frame := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.border_color = C_LINE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel", sb)
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.custom_minimum_size = Vector2(w, h)
	frame.size = Vector2(w, h)
	frame.position = Vector2(-w * 0.5, -h * 0.5)
	frame.anchor_left = 0.5
	frame.anchor_top = 0.5
	frame.anchor_right = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -w * 0.5
	frame.offset_top = -h * 0.5
	frame.offset_right = w * 0.5
	frame.offset_bottom = h * 0.5
	root.add_child(frame)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 28
	vb.offset_top = 22
	vb.offset_right = -28
	vb.offset_bottom = -22
	vb.add_theme_constant_override("separation", 12)
	frame.add_child(vb)
	return {"root": root, "frame": frame, "box": vb}

static func note(head: String, date: String, body: String, on_close: Callable) -> Control:
	var p := panel_root(660, 760)
	var vb: VBoxContainer = p["box"]
	var title := label(head, 30, Color(0.92, 0.88, 0.76), font_title())
	vb.add_child(title)
	if date != "":
		vb.add_child(label(date, 16, C_DIM, font_type()))
	var line := HSeparator.new()
	vb.add_child(line)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var txt := label(body, 22, Color(0.86, 0.84, 0.76), font_type())
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(590, 0)
	scroll.add_child(txt)
	var close := button("CLOSE", 22, 160)
	close.pressed.connect(on_close)
	vb.add_child(close)
	return p["root"]

static func puzzle_frame(title: String, prompt: String, w: float, h: float) -> Dictionary:
	var p := panel_root(w, h)
	var vb: VBoxContainer = p["box"]
	vb.add_child(label(title, 30, Color(0.92, 0.88, 0.76), font_title()))
	if prompt != "":
		var pr := label(prompt, 18, C_DIM, font_body())
		pr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pr.custom_minimum_size = Vector2(w - 60, 0)
		vb.add_child(pr)
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	vb.add_child(content)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	return {"root": p["root"], "box": vb, "content": content, "row": row}

static func keypad(data: Dictionary, on_submit: Callable, on_close: Callable) -> Control:
	var p := puzzle_frame(str(data.get("title", "KEYPAD")), str(data.get("prompt", "")), 560, 700)
	var content: VBoxContainer = p["content"]
	var entry := label("_", 40, Color(0.9, 0.92, 0.85), font_type())
	entry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(entry)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)
	var code := ""
	var upd := func():
		entry.text = code.rpad(4, "_") if code.length() < 4 else code
	for i in range(1, 10):
		var n := str(i)
		var btn := button(n, 26, 0)
		btn.custom_minimum_size = Vector2(150, 74)
		btn.pressed.connect(func():
			if code.length() < 5:
				code += n
				upd.call()
				Audio.play_ui(btn, "keypad_beep", -6.0))
		grid.add_child(btn)
	var clr := button("C", 24, 0)
	clr.custom_minimum_size = Vector2(150, 74)
	clr.pressed.connect(func():
		code = ""
		upd.call())
	grid.add_child(clr)
	var zero := button("0", 26, 0)
	zero.custom_minimum_size = Vector2(150, 74)
	zero.pressed.connect(func():
		if code.length() < 5:
			code += "0"
			upd.call()
			Audio.play_ui(zero, "keypad_beep", -6.0))
	grid.add_child(zero)
	var ent := button("E", 24, 0)
	ent.custom_minimum_size = Vector2(150, 74)
	ent.pressed.connect(func():
		on_submit.call(code))
	grid.add_child(ent)
	var close := button("BACK", 20, 130)
	close.pressed.connect(on_close)
	p["row"].add_child(close)
	return p["root"]

static func order(data: Dictionary, on_submit: Callable, on_close: Callable) -> Control:
	var p := puzzle_frame(str(data.get("title", "ORDER")), str(data.get("prompt", "")), 620, 640)
	var content: VBoxContainer = p["content"]
	var items: Array = data.get("items", []).duplicate()
	var picked: Array = []
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	content.add_child(list)
	var progress := label("", 18, C_DIM, font_body())
	content.add_child(progress)
	var rebuild: Callable
	rebuild = func():
		for c in list.get_children():
			c.queue_free()
		progress.text = "Order: " + (", ".join(picked) if picked.size() > 0 else "-")
		for it in items:
			var btn := button(str(it), 22, 520)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.pressed.connect(func():
				picked.append(it)
				Audio.play_ui(btn, "keypad_beep", -8.0)
				rebuild.call()
				if picked.size() >= items.size():
					on_submit.call(picked))
			list.add_child(btn)
	rebuild.call()
	var reset := button("RESET", 20, 130)
	reset.pressed.connect(func():
		picked.clear()
		rebuild.call())
	p["row"].add_child(reset)
	var close := button("BACK", 20, 130)
	close.pressed.connect(on_close)
	p["row"].add_child(close)
	return p["root"]

static func wire(data: Dictionary, on_submit: Callable, on_close: Callable) -> Control:
	var p := puzzle_frame(str(data.get("title", "PANEL")), str(data.get("prompt", "")), 660, 620)
	var content: VBoxContainer = p["content"]
	var left: Array = data.get("left", [])
	var right: Array = data.get("right", [])
	var links: Array = []
	var state := label("", 18, C_DIM, font_body())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 60)
	content.add_child(cols)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 8)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 8)
	cols.add_child(lcol)
	cols.add_child(rcol)
	var refresh := func():
		var s := "Connected: "
		for i in links.size():
			s += "%s-%s  " % [left[i], right[int(links[i])]]
		state.text = s if links.size() > 0 else "Connect each wire."
	for i in left.size():
		var idx := i
		var lb := button(str(left[i]), 22, 180)
		lb.pressed.connect(func():
			links.append(idx)
			Audio.play_ui(lb, "keypad_beep", -8.0)
			refresh.call())
		lcol.add_child(lb)
		var rb := button(str(right[i]), 22, 180)
		rb.pressed.connect(func():
			pass)
		rcol.add_child(rb)
	content.add_child(state)
	var go := button("CONNECT", 20, 150)
	go.pressed.connect(func(): on_submit.call(links))
	p["row"].add_child(go)
	var close := button("BACK", 20, 130)
	close.pressed.connect(on_close)
	p["row"].add_child(close)
	return p["root"]

static func toggle(data: Dictionary, on_submit: Callable, on_close: Callable) -> Control:
	var p := puzzle_frame(str(data.get("title", "SWITCHES")), str(data.get("prompt", "")), 620, 560)
	var content: VBoxContainer = p["content"]
	var labels: Array = data.get("labels", [])
	var values: Array = data.get("values", [])
	var cur: Array = []
	for i in labels.size():
		cur.append(int(values[i]) if i < values.size() else 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	content.add_child(row)
	var readouts: Array = []
	for i in labels.size():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.add_child(label(str(labels[i]), 18, C_DIM, font_body()))
		var val := label("0", 30, C_TEXT, font_type())
		readouts.append(val)
		col.add_child(val)
		var plus := button("+", 24, 70)
		var minus := button("-", 24, 70)
		var idx := i
		plus.pressed.connect(func():
			cur[idx] = mini(int(cur[idx]) + 1, 9)
			readouts[idx].text = str(cur[idx])
			Audio.play_ui(plus, "keypad_beep", -8.0))
		minus.pressed.connect(func():
			cur[idx] = maxi(int(cur[idx]) - 1, 0)
			readouts[idx].text = str(cur[idx]))
		col.add_child(plus)
		col.add_child(minus)
		row.add_child(col)
		readouts[i].text = str(cur[i])
	var go := button("SET", 20, 130)
	go.pressed.connect(func(): on_submit.call(cur))
	p["row"].add_child(go)
	var close := button("BACK", 20, 130)
	close.pressed.connect(on_close)
	p["row"].add_child(close)
	return p["root"]

static func dial(data: Dictionary, on_submit: Callable, on_close: Callable) -> Control:
	var p := puzzle_frame(str(data.get("title", "TUNER")), str(data.get("prompt", "")), 620, 520)
	var content: VBoxContainer = p["content"]
	var val := label("80.0 MHz", 40, Color(0.7, 0.95, 0.7), font_type())
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(val)
	var slider := HSlider.new()
	slider.min_value = 80.0
	slider.max_value = 95.0
	slider.step = 0.1
	slider.value = 80.0
	slider.custom_minimum_size = Vector2(520, 40)
	content.add_child(slider)
	var noise := label("", 18, C_DIM, font_body())
	content.add_child(noise)
	slider.value_changed.connect(func(v):
		val.text = "%.1f MHz" % v
		var d: float = absf(v - float(data.get("target", 87.6)))
		noise.text = "signal: " + ("clear" if d < 0.4 else ("faint" if d < 2.0 else "static")))
	var go := button("LOCK", 20, 130)
	go.pressed.connect(func(): on_submit.call(slider.value))
	p["row"].add_child(go)
	var close := button("BACK", 20, 130)
	close.pressed.connect(on_close)
	p["row"].add_child(close)
	return p["root"]

static func text_entry(data: Dictionary, on_submit: Callable, on_close: Callable) -> Control:
	var p := puzzle_frame(str(data.get("title", "SAY IT")), str(data.get("prompt", "")), 620, 420)
	var content: VBoxContainer = p["content"]
	var edit := LineEdit.new()
	edit.placeholder_text = "say it out loud"
	edit.add_theme_font_size_override("font_size", 28)
	edit.add_theme_font_override("font", font_type())
	content.add_child(edit)
	edit.grab_focus()
	var go := button("SAY IT", 22, 160)
	go.pressed.connect(func(): on_submit.call(edit.text))
	edit.text_submitted.connect(func(t): on_submit.call(t))
	p["row"].add_child(go)
	var close := button("BACK", 20, 130)
	close.pressed.connect(on_close)
	p["row"].add_child(close)
	return p["root"]
