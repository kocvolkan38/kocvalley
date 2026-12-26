extends Control
## Android sensorLandscape & Touch Controls overlay (game_design_doc.md Section 1)
## Auto-shown on touchscreens and toggleable from Settings on desktop.

var joy_vector: Vector2 = Vector2.ZERO
var _joy_touch_id: int = -1
var _joy_center: Vector2 = Vector2(126.0, 580.0)
var _joy_knob: Vector2 = Vector2(126.0, 580.0)
var _joy_radius: float = 56.0
var _enabled: bool = false

var _btn_box: Control
var _btns: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enabled = DisplayServer.is_touchscreen_available() or bool(GameState.s.get("settings", {}).get("touchControls", false))
	visible = _enabled
	_build_buttons()

func set_touch_enabled(on: bool) -> void:
	_enabled = on
	visible = on
	if not on:
		joy_vector = Vector2.ZERO
		_joy_touch_id = -1

func _build_buttons() -> void:
	_btn_box = Control.new()
	_btn_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_btn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_btn_box)

	var defs := [
		{"id": "interact", "label": "E\nEtkileşim", "x": -118, "y": -146, "w": 84, "h": 64, "col": Color("#e09838")},
		{"id": "toggle_vehicle", "label": "F\nAraç", "x": -214, "y": -138, "w": 78, "h": 56, "col": Color("#3c94b8")},
		{"id": "nitro", "label": "SHIFT\nKoş/NOS", "x": -118, "y": -224, "w": 84, "h": 56, "col": Color("#d44c3c")},
		{"id": "arrange_mode", "label": "B\nDüzenle", "x": -214, "y": -210, "w": 78, "h": 52, "col": Color("#7c68b8")},
	]
	for d in defs:
		var btn := Button.new()
		btn.text = str(d["label"])
		btn.anchor_left = 1.0
		btn.anchor_right = 1.0
		btn.anchor_top = 1.0
		btn.anchor_bottom = 1.0
		btn.offset_left = float(d["x"])
		btn.offset_right = float(d["x"]) + float(d["w"])
		btn.offset_top = float(d["y"])
		btn.offset_bottom = float(d["y"]) + float(d["h"])
		btn.focus_mode = Control.FOCUS_NONE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(d["col"]).darkened(0.25)
		sb.bg_color.a = 0.78
		sb.border_color = Color("#f6e4bc")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(14)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_color_override("font_color", Color("#fff8e8"))
		btn.add_theme_font_size_override("font_size", 11)
		var action_name: String = str(d["id"])
		btn.button_down.connect(func() -> void: Input.action_press(action_name))
		btn.button_up.connect(func() -> void: Input.action_release(action_name))
		_btn_box.add_child(btn)
		_btns[action_name] = btn

func _process(_delta: float) -> void:
	if not visible:
		return
	var sz: Vector2 = get_viewport_rect().size
	_joy_center = Vector2(118.0, sz.y - 122.0)
	if _joy_touch_id == -1:
		_joy_knob = _joy_center
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed and _joy_touch_id == -1 and pos.distance_to(_joy_center) <= _joy_radius * 1.85:
			_joy_touch_id = event.index
			_update_joy(pos)
		elif not event.pressed and event.index == _joy_touch_id:
			_joy_touch_id = -1
			joy_vector = Vector2.ZERO
			_joy_knob = _joy_center
	elif event is InputEventScreenDrag and event.index == _joy_touch_id:
		_update_joy(event.position)

func _update_joy(pos: Vector2) -> void:
	var diff: Vector2 = pos - _joy_center
	if diff.length() > _joy_radius:
		diff = diff.normalized() * _joy_radius
	_joy_knob = _joy_center + diff
	joy_vector = diff / _joy_radius

func _draw() -> void:
	if not visible:
		return
	draw_circle(_joy_center, _joy_radius, Color(0.12, 0.08, 0.05, 0.45))
	draw_arc(_joy_center, _joy_radius, 0.0, TAU, 32, Color("#f2d69b", 0.72), 2.5)
	draw_circle(_joy_knob, 24.0, Color("#e4b45c", 0.85))
	draw_arc(_joy_knob, 24.0, 0.0, TAU, 24, Color("#fff4d8", 0.9), 2.0)
