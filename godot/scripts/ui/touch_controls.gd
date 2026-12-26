class_name TouchControls
extends Control
## Dokunmatik kontroller: solda yön kolu, sağda başparmak yayına dizili düğmeler.
## Her düğmenin yeri ve boyu Ayarlar > Dokunmatik düzeni ekranından değişir (UiPrefs.touch).
## Parmaklar tek tek izlenir; yön kolu ve düğmeler aynı anda kullanılır.

signal edit_finished

## kimlik: [köşe, x, y, yarıçap, simge, iş, ne zaman görünür]
const DEFS := {
	"stick": ["L", 136.0, 136.0, 70.0, "", "", "foot"],
	"steer_l": ["L", 88.0, 108.0, 52.0, "left", "move_left", "drive"],
	"steer_r": ["L", 218.0, 108.0, 52.0, "right", "move_right", "drive"],
	"interact": ["R", 96.0, 100.0, 48.0, "hand", "interact", "foot"],
	"ride": ["R", 208.0, 74.0, 38.0, "car", "toggle_vehicle", "foot"],
	"run": ["R", 104.0, 212.0, 36.0, "run", "nitro", "foot"],
	"gas": ["R", 92.0, 116.0, 52.0, "gas", "move_up", "drive"],
	"brake": ["R", 212.0, 74.0, 42.0, "brake", "move_down", "drive"],
	"nos": ["R", 92.0, 240.0, 36.0, "nos", "nitro", "drive"],
	"handbrake": ["R", 208.0, 180.0, 36.0, "drift", "handbrake", "drive"],
	"leave": ["R", 320.0, 66.0, 32.0, "exit", "toggle_vehicle", "drive"],
	"use": ["R", 320.0, 148.0, 32.0, "hand", "interact", "drive"],
	"rotate": ["R", 104.0, 110.0, 44.0, "rotate", "@rotate", "arrange"],
	"pause": ["T", 0.0, 34.0, 24.0, "gear", "pause", "race"]
}

var joy_vector: Vector2 = Vector2.ZERO
var hints: WorldHints
var stage: WorldStage
var editing: bool = false
var _mode: String = "foot"
var _edit_drive: bool = false
var _picked: String = ""
var _drag: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _fingers: Dictionary = {}     ## parmak -> düğme kimliği
var _knob: Vector2 = Vector2.ZERO
var _panel: PanelContainer
var _name_lbl: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _spec(id: String) -> Array: return UiPrefs.touch.get(id, [DEFS[id][1], DEFS[id][2], 1.0])
func center(id: String) -> Vector2:
	var q := _spec(id)
	match DEFS[id][0]:
		"L": return Vector2(q[0], size.y - q[1])
		"T": return Vector2(size.x * 0.5 + q[0], q[1])
	return Vector2(size.x - q[0], size.y - q[1])
func radius(id: String) -> float: return float(DEFS[id][3]) * float(_spec(id)[2])

func _shown(id: String) -> bool:
	var w: String = DEFS[id][6]
	if editing: return w == "all" or w == ("drive" if _edit_drive else "foot")
	if stage != null and stage.arrange_mode:
		if id == "rotate": return stage.selected_arrange_id != ""
		return id == "stick"
	if w == "all": return true
	if w == "race": return Underground.is_racing()
	if w == "arrange": return false
	if Underground.is_racing() and id in ["leave", "use"]: return false
	return w == _mode

## Şu an basınca bir işe yarar mı? Yaramayan düğme yerinde durur ama soluklaşır.
func _ready_now(id: String) -> bool:
	if editing or hints == null: return true
	if DEFS[id][5] == "interact": return not hints.current("interact").is_empty()
	if id == "ride": return not hints.current("toggle_vehicle").is_empty()
	return true

func _icon(id: String) -> String:
	if DEFS[id][5] == "interact" and hints and not hints.current("interact").is_empty(): return WorldHints.icon_of(hints.current("interact")["kind"])
	return DEFS[id][4]

func _process(_delta: float) -> void:
	visible = editing or (UiPrefs.is_touch() and not GameState.time_paused)
	if not visible:
		_release_all()
		return
	_mode = "drive" if str(GameState.s.get("drivingVehicleUid", "")) != "" else "foot"
	for f in _fingers.keys():
		if not _shown(_fingers[f]): _up(f)
	queue_redraw()

func _release_all() -> void:
	for f in _fingers.keys(): _up(f)
	joy_vector = Vector2.ZERO

func owns_point(pos: Vector2) -> bool:
	return visible and not editing and _hit(pos) != ""

func _input(event: InputEvent) -> void:
	if not visible: return
	if editing: return
	if event is InputEventScreenTouch:
		if event.pressed: _down(event.index, event.position)
		else:
			if _fingers.has(event.index):
				_up(event.index)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if _fingers.has(event.index):
			_move(event.index, event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if UiPrefs.has_touch_screen():
			# Android dokunmatiklerde üretilen sanal fare tıklamasının dünya/düzenleme moduna sızmasını engelle
			if _hit(event.position) != "":
				get_viewport().set_input_as_handled()
		else: # masaüstünde deneme: fare tek parmak sayılır
			if event.pressed: _down(-1, event.position)
			else:
				if _fingers.has(-1):
					_up(-1)
					get_viewport().set_input_as_handled()
	elif not UiPrefs.has_touch_screen() and event is InputEventMouseMotion and _fingers.has(-1):
		_move(-1, event.position)
		get_viewport().set_input_as_handled()

func _hit(pos: Vector2) -> String:
	var best := ""
	var near: float = INF
	for id in DEFS:
		if not _shown(id): continue
		var d: float = pos.distance_to(center(id)) / (radius(id) * (1.5 if id == "stick" else 1.18))
		if d <= 1.0 and d < near: near = d; best = id
	return best

func _down(finger: int, pos: Vector2) -> void:
	var id := _hit(pos)
	if id == "" or id in _fingers.values(): return
	_fingers[finger] = id
	get_viewport().set_input_as_handled()
	if id == "stick": _move(finger, pos); return
	var act: String = DEFS[id][5]
	if act == "@rotate": stage.rotate_selected()
	elif act in ["interact", "toggle_vehicle", "pause"]: _tap(act)
	else: Input.action_press(act)

func _tap(act: String) -> void:
	for on in [true, false]:
		var e := InputEventAction.new()
		e.action = act; e.pressed = on
		Input.parse_input_event(e)

func _move(finger: int, pos: Vector2) -> void:
	if _fingers.get(finger, "") != "stick": return
	var d: Vector2 = (pos - center("stick")).limit_length(radius("stick"))
	_knob = d
	joy_vector = d / radius("stick")

func _up(finger: int) -> void:
	if not _fingers.has(finger): return
	var id: String = _fingers[finger]
	_fingers.erase(finger)
	if id == "stick": joy_vector = Vector2.ZERO; _knob = Vector2.ZERO
	elif DEFS[id][5] in ["move_up", "move_down", "move_left", "move_right", "nitro", "handbrake"]: Input.action_release(DEFS[id][5])

func _draw() -> void:
	if editing: draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.02, 0.45))
	for id in DEFS:
		if not _shown(id): continue
		var c := center(id); var r := radius(id)
		var held: bool = id in _fingers.values() or (editing and id == _picked)
		var a: float = 1.0 if editing else (0.92 if held else (0.78 if _ready_now(id) else 0.34))
		if id == "stick":
			draw_texture_rect(UiKit.part_tex("stick_base"), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, a * 0.8))
			var k: float = r * 0.46
			draw_texture_rect(UiKit.part_tex("stick_knob"), Rect2(c + _knob - Vector2(k, k), Vector2(k, k) * 2.0), false, Color(1, 1, 1, a))
		else:
			draw_texture_rect(UiKit.part_tex("round_down" if held else "round"), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, a))
			var px: float = 32.0 if r < 42.0 else 48.0
			px *= maxf(1.0, _spec(id)[2]) if r >= 42.0 else 1.0
			var tex := UiKit.icon_tex(_icon(id))
			if tex: draw_texture_rect(tex, Rect2(c - Vector2(px, px) * 0.5 + Vector2(0, 2 if held else -2), Vector2(px, px)), false, Color(1, 1, 1, a))
		if editing: draw_arc(c, r + 6.0, 0.0, TAU, 40, Color("#ffd98a") if id == _picked else Color(1, 1, 1, 0.5), 3.0 if id == _picked else 2.0)

# --- Düzenleme ----------------------------------------------------------------
func start_edit() -> void:
	editing = true; _picked = "stick"; _edit_drive = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_panel()

func _build_panel() -> void:
	if _panel: _panel.queue_free()
	_panel = UiKit.panel("board", [22, 18])
	_panel.theme = UiKit.theme()
	add_child(_panel)
	var v := UiKit.col(8)
	_panel.add_child(v)
	v.add_child(UiKit.label("Dokunmatik düzeni", UiKit.F_BIG))
	v.add_child(UiKit.body("Düğmeyi sürükle, boyunu aşağıdan değiştir."))
	var tabs := UiKit.row(6)
	v.add_child(tabs)
	for q in [["Yürürken", false], ["Sürerken", true]]:
		tabs.add_child(UiKit.button(q[0], "green" if _edit_drive == q[1] else "cream", func(): _edit_drive = q[1]; _picked = "steer_l" if _edit_drive else "stick"; _build_panel()))
	var h := UiKit.row(8)
	v.add_child(h)
	h.add_child(UiKit.button("Küçült", "wood", _resize.bind(-0.1)))
	_name_lbl = UiKit.label("%100")
	_name_lbl.custom_minimum_size.x = 70
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_name_lbl)
	h.add_child(UiKit.button("Büyüt", "wood", _resize.bind(0.1)))
	var h2 := UiKit.row(8)
	v.add_child(h2)
	h2.add_child(UiKit.button("Sıfırla", "red", func(): UiPrefs.touch = {}; _picked = "steer_l" if _edit_drive else "stick"; _sync()))
	h2.add_child(UiKit.button("Kaydet ve bitir", "green", finish_edit))
	_sync()
	await get_tree().process_frame
	if is_instance_valid(_panel): _panel.position = Vector2((size.x - _panel.size.x) * 0.5, 40.0).round()

func finish_edit() -> void:
	editing = false; mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _panel: _panel.queue_free(); _panel = null
	UiPrefs.save()
	edit_finished.emit()

func _sync() -> void:
	if _name_lbl: _name_lbl.text = Loc.f("%%%d", [roundi(float(_spec(_picked)[2]) * 100.0)])
	queue_redraw()

func _resize(by: float) -> void:
	var q: Array = _spec(_picked).duplicate()
	q[2] = clampf(float(q[2]) + by, 0.7, 1.8)
	UiPrefs.touch[_picked] = q
	_place(_picked, center(_picked)); _sync()

func _place(id: String, at: Vector2) -> void:
	var r := radius(id)
	at = at.clamp(Vector2(r + 6, r + 6), size - Vector2(r + 6, r + 6))
	var q: Array = _spec(id).duplicate()
	match DEFS[id][0]:
		"L": q[0] = at.x; q[1] = size.y - at.y
		"T": q[0] = at.x - size.x * 0.5; q[1] = at.y
		_: q[0] = size.x - at.x; q[1] = size.y - at.y
	UiPrefs.touch[id] = q

func _gui_input(event: InputEvent) -> void:
	if not editing: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = false
		if event.pressed:
			var id := _hit(event.position)
			if id != "": _picked = id; _dragging = true; _drag = center(id) - event.position; _sync()
	elif event is InputEventMouseMotion and _dragging:
		_place(_picked, event.position + _drag); queue_redraw()
