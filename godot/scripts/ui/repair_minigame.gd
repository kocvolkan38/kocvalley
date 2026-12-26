extends ColorRect
class_name RepairMinigame
## 6 Bug-Free, Visual Mechanic Mini-Games with 0.28s input debounce:
## 1) torque (Timing bar w/ visual green zone)
## 2) oil (Glass tank hold-to-fill w/ MIN-MAX band)
## 3) wire (True left-to-right shuffled color cable matching)
## 4) bolts (6 clickable hex bolts that unscrew)
## 5) spark (4-cylinder 1-3-4-2 firing order tap)
## 6) balance (Wheel balance bubble centering w/ A/D or buttons)

signal finished(quality_mult: float)

var mode: String = "torque"
var _active: bool = false
var _showing_result: bool = false
var _closed_once: bool = false
var _pending_quality: float = 1.0
var _lock_timer: float = 0.0

# State variables
var _needle: float = 0.0
var _needle_dir: float = 1.0
var _fill: float = 0.0
var _holding: bool = false

# Wire matching
var _wire_selected_left: int = -1
var _wire_matched: Array[int] = []
var _wire_right_order: Array[int] = [2, 0, 3, 1]
var _wire_colors: Array[Color] = [Color("#e74c3c"), Color("#3498db"), Color("#f1c40f"), Color("#2ecc71")]
var _wire_names: Array[String] = ["Kırmızı +12V", "Mavi Sensör", "Sarı ECU", "Yeşil Şase"]

# Bolts (6 hex bolts, 2 taps each)
var _bolt_hp: Array[int] = []

# Spark (1-3-4-2 firing order)
var _spark_order: Array[int] = [0, 2, 3, 1]
var _spark_step: int = 0
var _spark_mistakes: int = 0

# Balance
var _bal_pos: float = 0.22 # -1..1
var _bal_vel: float = 0.35
var _bal_hold_sec: float = 0.0
var _bal_push: float = 0.0

var _panel: PanelContainer
var _title_lbl: Label
var _desc_lbl: Label
var _visual_canvas: Control
var _interactive_area: HBoxContainer
var _action_row: HBoxContainer
var _action_btn: Button
var _left_btn: Button
var _right_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.06, 0.04, 0.02, 0.74)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _stardew_style(bg: Color, border: Color, rad: int = 8, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(rad)
	sb.set_content_margin_all(pad)
	return sb

func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(540, 340)
	_panel.add_theme_stylebox_override("panel", _stardew_style(Color("#f5e6c8"), Color("#3b2314"), 10, 0))
	center.add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	_panel.add_child(outer)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _stardew_style(Color("#6b4125"), Color("#3b2314"), 6, 10))
	outer.add_child(hdr)
	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", Color("#fff3d6"))
	hdr.add_child(_title_lbl)

	var pad_m := MarginContainer.new()
	pad_m.add_theme_constant_override("margin_left", 20)
	pad_m.add_theme_constant_override("margin_right", 20)
	pad_m.add_theme_constant_override("margin_top", 16)
	pad_m.add_theme_constant_override("margin_bottom", 16)
	outer.add_child(pad_m)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	pad_m.add_child(vbox)

	_desc_lbl = Label.new()
	_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_font_size_override("font_size", 14)
	_desc_lbl.add_theme_color_override("font_color", Color("#2b1a0e"))
	vbox.add_child(_desc_lbl)

	_visual_canvas = Control.new()
	_visual_canvas.custom_minimum_size = Vector2(480, 110)
	_visual_canvas.draw.connect(_draw_visual_canvas)
	vbox.add_child(_visual_canvas)

	_interactive_area = HBoxContainer.new()
	_interactive_area.alignment = BoxContainer.ALIGNMENT_CENTER
	_interactive_area.add_theme_constant_override("separation", 12)
	vbox.add_child(_interactive_area)

	_action_row = HBoxContainer.new()
	_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row.add_theme_constant_override("separation", 14)
	vbox.add_child(_action_row)

	_left_btn = Button.new()
	_left_btn.text = "◀ SOLA [A]"
	_left_btn.focus_mode = Control.FOCUS_NONE
	_left_btn.custom_minimum_size = Vector2(140, 44)
	_left_btn.button_down.connect(func(): _bal_push = -1.0)
	_left_btn.button_up.connect(func(): _bal_push = 0.0)
	_action_row.add_child(_left_btn)

	_action_btn = Button.new()
	_action_btn.focus_mode = Control.FOCUS_NONE
	_action_btn.custom_minimum_size = Vector2(260, 46)
	_action_btn.add_theme_stylebox_override("normal", _stardew_style(Color("#4c9c56"), Color("#1f4d25"), 8, 8))
	_action_btn.add_theme_stylebox_override("hover", _stardew_style(Color("#5cb567"), Color("#1f4d25"), 8, 8))
	_action_btn.add_theme_color_override("font_color", Color.WHITE)
	_action_btn.add_theme_font_size_override("font_size", 15)
	_action_btn.button_down.connect(_on_btn_down)
	_action_btn.button_up.connect(_on_btn_up)
	_action_btn.pressed.connect(_on_action_btn_pressed)
	_action_row.add_child(_action_btn)

	_right_btn = Button.new()
	_right_btn.text = "SAĞA [D] ▶"
	_right_btn.focus_mode = Control.FOCUS_NONE
	_right_btn.custom_minimum_size = Vector2(140, 44)
	_right_btn.button_down.connect(func(): _bal_push = 1.0)
	_right_btn.button_up.connect(func(): _bal_push = 0.0)
	_action_row.add_child(_right_btn)

func launch(game_mode: String, title: String) -> void:
	mode = game_mode
	_active = true
	_showing_result = false
	_closed_once = false
	_pending_quality = 1.0
	_lock_timer = 0.28 # Debounce so opening E/Space never misfires!
	visible = true
	_needle = 0.05; _needle_dir = 1.0
	_fill = 0.0; _holding = false
	_wire_selected_left = -1; _wire_matched.clear()
	_wire_right_order = [0, 1, 2, 3]; _wire_right_order.shuffle()
	_bolt_hp = [2, 2, 2, 2, 2, 2]
	_spark_step = 0; _spark_mistakes = 0
	_bal_pos = 0.35 if randf() > 0.5 else -0.35; _bal_vel = 0.25; _bal_hold_sec = 0.0; _bal_push = 0.0

	_title_lbl.text = title
	for ch in _interactive_area.get_children(): ch.queue_free()

	_visual_canvas.visible = (mode in ["torque", "oil", "balance"])
	_interactive_area.visible = (mode in ["wire", "bolts", "spark"])
	_action_btn.visible = (mode in ["torque", "oil"])
	_left_btn.visible = (mode == "balance")
	_right_btn.visible = (mode == "balance")

	match mode:
		"torque":
			_desc_lbl.text = "İbre YEŞİL tork aralığındayken SPACE veya TORKLA butonuna bas!"
			_action_btn.text = "TORKLA! [SPACE]"
		"oil":
			_desc_lbl.text = "Basılı tutarak sıvıyı YEŞİL MIN-MAX aralığına doldur ve BIRAK!"
			_action_btn.text = "BASILI TUT & DOLDUR"
		"balance":
			_desc_lbl.text = "A / D (veya butonlar) ile balans balonunu YEŞİL merkezde 2.5 sn tut!"
		"wire":
			_desc_lbl.text = "Soldan bir ECU kablosu seç, sonra sağdaki AYNI RENK sokete tıkla!"
			_rebuild_wire_ui()
		"bolts":
			_desc_lbl.text = "6 paslı civatanın her birine 2 kez tıklayarak gevşet ve sök!"
			_rebuild_bolts_ui()
		"spark":
			_desc_lbl.text = "4 Silindir Ateşleme Sırası (1 -> 3 -> 4 -> 2): Parlayan silindire tıkla!"
			_rebuild_spark_ui()

	_visual_canvas.queue_redraw()

func _rebuild_wire_ui() -> void:
	for ch in _interactive_area.get_children(): ch.queue_free()
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 6)
	var mid_lbl := Label.new()
	mid_lbl.text = "  ━━━▶  "
	mid_lbl.add_theme_color_override("font_color", Color("#2b1a0e"))
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 6)
	_interactive_area.add_child(left_col); _interactive_area.add_child(mid_lbl); _interactive_area.add_child(right_col)

	for i in range(4):
		var lb := Button.new()
		lb.focus_mode = Control.FOCUS_NONE
		lb.text = _wire_names[i] + (" ✓" if _wire_matched.has(i) else (" ◀" if _wire_selected_left == i else ""))
		lb.custom_minimum_size = Vector2(150, 34)
		lb.disabled = _wire_matched.has(i)
		lb.add_theme_stylebox_override("normal", _stardew_style(_wire_colors[i], Color.WHITE if _wire_selected_left == i else Color("#2b1a0e"), 6, 4))
		lb.add_theme_color_override("font_color", Color.WHITE)
		var idx := i
		lb.pressed.connect(func():
			if not _active: return
			RetroAudio.click()
			_wire_selected_left = idx
			call_deferred("_rebuild_wire_ui")
		)
		left_col.add_child(lb)

	for r_idx in _wire_right_order:
		var rb := Button.new()
		rb.focus_mode = Control.FOCUS_NONE
		rb.text = ("✓ BAĞLI" if _wire_matched.has(r_idx) else _wire_names[r_idx])
		rb.custom_minimum_size = Vector2(150, 34)
		rb.disabled = _wire_matched.has(r_idx)
		rb.add_theme_stylebox_override("normal", _stardew_style(_wire_colors[r_idx], Color("#2b1a0e"), 6, 4))
		rb.add_theme_color_override("font_color", Color.WHITE)
		var target_id: int = r_idx
		rb.pressed.connect(func():
			if not _active: return
			if _wire_selected_left == target_id:
				RetroAudio.cash()
				_wire_matched.append(target_id)
				_wire_selected_left = -1
				if _wire_matched.size() >= 4: _finish(1.24)
				else: call_deferred("_rebuild_wire_ui")
			elif _wire_selected_left != -1:
				RetroAudio.crash()
				_wire_selected_left = -1
				call_deferred("_rebuild_wire_ui")
		)
		right_col.add_child(rb)

func _rebuild_bolts_ui() -> void:
	for ch in _interactive_area.get_children(): ch.queue_free()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_interactive_area.add_child(grid)
	for i in range(6):
		var hp: int = _bolt_hp[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(124, 50)
		b.disabled = (hp <= 0)
		b.text = "✓ Söküldü" if hp <= 0 else ("⚙ Civata #%d (%d)" % [i + 1, hp])
		b.add_theme_stylebox_override("normal", _stardew_style(Color("#8c4a27") if hp == 2 else Color("#d9952b"), Color("#3b2314"), 10, 6))
		b.add_theme_stylebox_override("hover", _stardew_style(Color("#a85c32") if hp == 2 else Color("#ebaa38"), Color("#fff3d6"), 10, 6))
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		var bi := i
		b.pressed.connect(func():
			if not _active or _bolt_hp[bi] <= 0: return
			RetroAudio.wrench()
			_bolt_hp[bi] -= 1
			var new_hp: int = _bolt_hp[bi]
			if new_hp <= 0:
				b.disabled = true
				b.text = "✓ Söküldü"
				b.add_theme_stylebox_override("disabled", _stardew_style(Color("#3f8a4b"), Color("#1f4d25"), 10, 6))
			else:
				b.text = "⚙ Civata #%d (%d)" % [bi + 1, new_hp]
				b.add_theme_stylebox_override("normal", _stardew_style(Color("#d9952b"), Color("#3b2314"), 10, 6))
				b.add_theme_stylebox_override("hover", _stardew_style(Color("#ebaa38"), Color("#fff3d6"), 10, 6))
			var rem := 0
			for h in _bolt_hp: rem += h
			if rem <= 0:
				_finish(1.22)
		)
		grid.add_child(b)

func _rebuild_spark_ui() -> void:
	for ch in _interactive_area.get_children(): ch.queue_free()
	var target_cyl: int = _spark_order[_spark_step]
	for i in range(4):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(106, 68)
		var is_lit := (i == target_cyl)
		b.text = "Silindir #%d\n%s" % [i + 1, "⚡ ATEŞLE!" if is_lit else "..."]
		b.add_theme_stylebox_override("normal", _stardew_style(Color("#f0be3c") if is_lit else Color("#5e534a"), Color("#3b2314"), 8, 6))
		b.add_theme_color_override("font_color", Color("#2b1a0e") if is_lit else Color.WHITE)
		var ci := i
		b.pressed.connect(func():
			if not _active: return
			if ci == target_cyl:
				RetroAudio.cash()
				_spark_step += 1
				if _spark_step >= 4:
					_finish(1.25 if _spark_mistakes == 0 else 1.05)
				else:
					call_deferred("_rebuild_spark_ui")
			else:
				RetroAudio.crash()
				_spark_mistakes += 1
		)
		_interactive_area.add_child(b)

func _process(delta: float) -> void:
	if _lock_timer > 0.0:
		_lock_timer = maxf(0.0, _lock_timer - delta)
	if not _active: return
	if mode == "torque":
		_needle += _needle_dir * delta * 1.25
		if _needle >= 1.0: _needle = 1.0; _needle_dir = -1.0
		elif _needle <= 0.0: _needle = 0.0; _needle_dir = 1.0
		_visual_canvas.queue_redraw()
	elif mode == "oil":
		if _holding:
			_fill = minf(1.0, _fill + delta * 0.56)
			_visual_canvas.queue_redraw()
			if _fill >= 1.0:
				_holding = false
				_finish(0.90) # Overfilled!
	elif mode == "balance":
		var inp: float = Input.get_axis("move_left", "move_right")
		if absf(_bal_push) > 0.1: inp = _bal_push
		_bal_vel += (inp * 2.4 + randf_range(-1.1, 1.1)) * delta
		_bal_vel *= (1.0 - minf(0.9, delta * 2.2))
		_bal_pos = clampf(_bal_pos + _bal_vel * delta, -0.95, 0.95)
		if absf(_bal_pos) < 0.24:
			_bal_hold_sec += delta
			if _bal_hold_sec >= 2.3:
				_finish(1.24)
		else:
			_bal_hold_sec = maxf(0.0, _bal_hold_sec - delta * 0.4)
		_visual_canvas.queue_redraw()

func _draw_visual_canvas() -> void:
	var w := _visual_canvas.size.x
	var h := _visual_canvas.size.y
	var f := ThemeDB.fallback_font
	_visual_canvas.draw_rect(Rect2(0, 0, w, h), Color("#26201c"))
	_visual_canvas.draw_rect(Rect2(0, 0, w, h), Color("#6b4125"), false, 3.0)

	if mode == "torque":
		# Bar track + green sweet spot (38%..62%) + moving needle
		var bx := 24.0; var bw := w - 48.0; var by := 36.0; var bh := 38.0
		_visual_canvas.draw_rect(Rect2(bx, by, bw, bh), Color("#473b33"))
		_visual_canvas.draw_rect(Rect2(bx + bw * 0.38, by, bw * 0.24, bh), Color("#3f9c4f"))
		_visual_canvas.draw_rect(Rect2(bx + bw * 0.47, by, bw * 0.06, bh), Color("#70ff85"))
		var nx := bx + bw * _needle
		_visual_canvas.draw_rect(Rect2(nx - 4, by - 8, 8, bh + 16), Color("#ff4757"))
		_visual_canvas.draw_string(f, Vector2(bx, by - 12), "DÜŞÜK                        MÜKEMMEL TORK                        AŞIRI", HORIZONTAL_ALIGNMENT_LEFT, bw, 11, Color("#fff3d6"))
	elif mode == "oil":
		# Horizontal fluid fill bar with green MIN-MAX (68%..88%)
		var bx := 24.0; var bw := w - 48.0; var by := 36.0; var bh := 38.0
		_visual_canvas.draw_rect(Rect2(bx, by, bw, bh), Color("#1e2530"))
		var fill_col := Color("#4cd964") if (_fill >= 0.68 and _fill <= 0.88) else (Color("#ff4757") if _fill > 0.88 else Color("#f0a830"))
		_visual_canvas.draw_rect(Rect2(bx, by, bw * _fill, bh), fill_col)
		_visual_canvas.draw_rect(Rect2(bx + bw * 0.68, by - 4, bw * 0.20, bh + 8), Color("#63e6be"), false, 3.0)
		_visual_canvas.draw_string(f, Vector2(bx, by - 12), "DOLUM: %%%d   (HEDEF: %%68 - %%88)" % int(_fill * 100.0), HORIZONTAL_ALIGNMENT_CENTER, bw, 12, Color("#fff3d6"))
	elif mode == "balance":
		var bx := 24.0; var bw := w - 48.0; var by := 30.0; var bh := 34.0
		_visual_canvas.draw_rect(Rect2(bx, by, bw, bh), Color("#1e2530"))
		_visual_canvas.draw_rect(Rect2(bx + bw * 0.38, by, bw * 0.24, bh), Color("#3f9c4f"))
		var cx := bx + bw * ((_bal_pos + 1.0) * 0.5)
		_visual_canvas.draw_circle(Vector2(cx, by + bh * 0.5), 13.0, Color("#36f5ff"))
		# Progress bar below
		var pct := clampf(_bal_hold_sec / 2.3, 0.0, 1.0)
		_visual_canvas.draw_rect(Rect2(bx, by + 48, bw, 14), Color("#3b2314"))
		_visual_canvas.draw_rect(Rect2(bx, by + 48, bw * pct, 14), Color("#4cd964"))

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if _showing_result:
		if _lock_timer <= 0.0 and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
			_confirm_close()
			get_viewport().set_input_as_handled()
		return
	if not _active or _lock_timer > 0.0: return
	if event.is_action_pressed("interact"):
		_on_btn_down()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("interact"):
		_on_btn_up()

func _on_action_btn_pressed() -> void:
	if _showing_result and _lock_timer <= 0.0:
		_confirm_close()

func _on_btn_down() -> void:
	if _showing_result:
		return
	if not _active or _lock_timer > 0.0: return
	if mode == "torque":
		var dist: float = absf(_needle - 0.5)
		var q: float = 1.25 if dist <= 0.12 else (1.10 if dist <= 0.22 else 0.95)
		_finish(q)
	elif mode == "oil":
		_holding = true

func _on_btn_up() -> void:
	if not _active or _showing_result or mode != "oil" or not _holding: return
	_holding = false
	# Ignore accidental micro-taps under 8% fill so player can press & hold reliably!
	if _fill < 0.08:
		return
	var q: float = 1.25 if (_fill >= 0.68 and _fill <= 0.88) else (1.05 if (_fill >= 0.55 and _fill <= 0.94) else 0.92)
	_finish(q)

func _finish(quality_mult: float) -> void:
	if _showing_result: return
	_active = false
	_showing_result = true
	_pending_quality = quality_mult
	_lock_timer = 0.14
	_interactive_area.visible = false
	_left_btn.visible = false
	_right_btn.visible = false
	_action_btn.visible = true
	var grade: String = "MÜKEMMEL İŞÇİLİK! (+%%25 Bahşiş)" if quality_mult >= 1.2 else ("İYİ İŞÇİLİK! (+%%10 Bahşiş)" if quality_mult >= 1.05 else "TAMAMLANDI (Normal Ödeme)")
	_desc_lbl.text = "SONUÇ: %s" % grade
	_action_btn.text = "✓ Tamam & Ödülü Al [SPACE]"
	RetroAudio.cash() if quality_mult >= 1.05 else RetroAudio.wrench()

func _confirm_close() -> void:
	if _closed_once: return
	_closed_once = true
	_showing_result = false
	_active = false
	visible = false
	finished.emit(_pending_quality)
