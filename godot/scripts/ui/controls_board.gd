class_name ControlsBoard
extends VBoxContainer
## Kontroller penceresi: klavye tuşları ve gamepad şeması. Bir satıra basınca yeni tuş beklenir.
## Şemadaki yerler (SPOTS) tools/generate_gamepad.gd çizimiyle aynıdır.

const SPOTS := {
	"xbox": {104: [49, 10], 9: [49, 27], "ls": [50, 52], 7: [46, 56], 4: [87, 54], 6: [113, 54], 11: [76, 71], 12: [76, 89], 13: [67, 80], 14: [85, 80], 105: [151, 10], 10: [151, 27], 3: [150, 39], 1: [163, 52], 2: [137, 52], 0: [150, 65], 8: [124, 80]},
	"ps": {104: [49, 10], 9: [49, 27], "ls": [74, 80], 7: [70, 84], 4: [67, 40], 6: [132, 40], 11: [48, 43], 12: [48, 61], 13: [39, 52], 14: [57, 52], 105: [151, 10], 10: [151, 27], 3: [152, 39], 1: [165, 52], 2: [139, 52], 0: [152, 65], 8: [126, 80]}
}
const LEFT := {"xbox": [104, 9, "ls", 7, 11, 13, 14, 12, 4], "ps": [104, 9, 4, 11, 13, 14, 12, "ls", 7]}
const RIGHT := {"xbox": [105, 10, 3, 2, 1, 0, 6, 8], "ps": [105, 10, 6, 3, 2, 1, 0, 8]}
const DRIVE_PAD := Vector2(400, 268)
const ROW := 34.0

var tab: String = "keys"
var _wait: String = ""
var _wait_pad: bool = false
var _left: float = 0.0
var _tag: Label
var _rows: Dictionary = {}

func setup(which: String) -> ControlsBoard:
	tab = which
	add_theme_constant_override("separation", 8); size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Binds.node and not Binds.node.changed.is_connected(_later): Binds.node.changed.connect(_later)
	_build()
	return self

func _later() -> void: if is_inside_tree() and _wait == "": _build.call_deferred()

func _build() -> void:
	UiKit.clear(self); _rows.clear()
	var bar := UiKit.panel("card"); add_child(bar)
	var h := UiKit.row(10); bar.add_child(h)
	var pad: bool = tab == "pad"
	h.add_child(UiKit.icon("gamepad" if pad else "chat"))
	_tag = UiKit.body(_status(), UiKit.INK); _tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(_tag)
	h.add_child(UiKit.button("Varsayılana dön", "cream", func(): Binds.reset(pad); _build(), "rotate"))
	if pad: _build_pad()
	else: _build_keys()

func _status() -> String:
	if _wait != "": return Loc.f("%s: yeni tuşa bas. Vazgeçmek için ESC ya da %d saniye bekle.", [Loc.t(Binds.ACTIONS[_wait][0]), int(ceilf(_left))])
	if tab != "pad": return Loc.t("Değiştirmek istediğin satıra bas, sonra yeni tuşa bas. Yön tuşları her zaman yürütür.")
	if Binds.connected(): return Loc.f("Bağlı: %s. Değiştirmek istediğin düğmeye bas, sonra yeni düğmeye bas.", [Binds.device_name()])
	return Loc.t("Gamepad bağlı değil. DualShock, DualSense ya da Xbox gamepad takınca kendiliğinden tanınır.")

func _ask(a: String, gamepad: bool) -> void:
	_wait = a; _wait_pad = gamepad; _left = 6.0; Binds.capturing = true
	_tag.text = _status()
	if _rows.has(a): _rows[a].modulate = Color("#ffe08a")

func _stop() -> void:
	_wait = ""
	_build()
	await get_tree().process_frame
	Binds.capturing = false

func _exit_tree() -> void: if _wait != "": _wait = ""; Binds.capturing = false

func _process(delta: float) -> void:
	if _wait == "": return
	_left -= delta
	if _left <= 0.0: _stop()
	else: _tag.text = _status()

func _input(e: InputEvent) -> void:
	if _wait == "" or not is_visible_in_tree(): return
	var code: int = -1
	if e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if e.physical_keycode == KEY_ESCAPE or e.keycode == KEY_ESCAPE: _stop(); return
		if _wait_pad or e.keycode == KEY_F11: return
		code = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	elif e is InputEventJoypadButton and e.pressed:
		get_viewport().set_input_as_handled()
		if _wait_pad and e.button_index <= JOY_BUTTON_DPAD_RIGHT and e.button_index != JOY_BUTTON_GUIDE: code = e.button_index
	elif e is InputEventJoypadMotion and e.axis >= JOY_AXIS_TRIGGER_LEFT and e.axis_value > 0.6:
		get_viewport().set_input_as_handled()
		if _wait_pad: code = 100 + e.axis
	if code < 0: return
	var other := Binds.assign(_wait, code, _wait_pad)
	if other != "": GameState.notify(Loc.f("Bu tuş “%s” içindi, ikisi yer değiştirdi.", [Loc.t(Binds.ACTIONS[other][0])]), "info")
	RetroAudio.click()
	_stop()

# --- Klavye ------------------------------------------------------------------------
func _build_keys() -> void:
	var grid := GridContainer.new(); grid.columns = 2; grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8); grid.add_theme_constant_override("v_separation", 6); add_child(grid)
	for a in Binds.ACTIONS:
		if int(Binds.ACTIONS[a][2]) == 0: continue
		var fixed: bool = a in Binds.FIXED
		var b := _row(Binds.ACTIONS[a][1], Binds.ACTIONS[a][0], int(Binds.keys[a]))
		b.disabled = fixed
		if not fixed: b.pressed.connect(func(): RetroAudio.click(); _ask(a, false))
		_rows[a] = b; grid.add_child(b)
	var full := _row("tv", "Tam ekran", KEY_F11); full.disabled = true; grid.add_child(full)

func _row(icon_name: String, text: String, code: int) -> Button:
	var b := UiKit.button("", "slot"); b.custom_minimum_size = Vector2(0, 40); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("disabled", UiKit.box("slot"))
	var h := UiKit.row(8); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 8; h.offset_right = -10; b.add_child(h)
	h.add_child(UiKit.icon(icon_name))
	var l := UiKit.label(text); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true; h.add_child(l)
	h.add_child(KeyCap.fixed(code, false))
	return b

# --- Gamepad -------------------------------------------------------------------------
## Düğmede hangi iş var?
static func _job(code: Variant) -> String:
	for a in Binds.pads: if code is int and int(Binds.pads[a]) == code: return a
	return ""

func _build_pad() -> void:
	var board := Control.new(); add_child(board)
	var n: int = maxi(LEFT[Binds.brand].size(), RIGHT[Binds.brand].size())
	board.custom_minimum_size = Vector2(0, maxf(DRIVE_PAD.y + 8.0, n * ROW + 4.0)); board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic := UiKit.picture(load("res://assets/ui/pad_%s.png" % Binds.brand), DRIVE_PAD); board.add_child(pic)
	var lines := Control.new(); lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); lines.mouse_filter = Control.MOUSE_FILTER_IGNORE; board.add_child(lines)
	var spots: Dictionary = SPOTS[Binds.brand]; var marks: Array = []
	for side in [0, 1]:
		var list: Array = (LEFT if side == 0 else RIGHT)[Binds.brand]
		for i in range(list.size()):
			var code: Variant = list[i]; var a := _job(code)
			var b := UiKit.button("", "slot"); board.add_child(b)
			var h := UiKit.row(4); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 4; h.offset_right = -4; b.add_child(h)
			var ic: Control = UiKit.icon("pad_ls") if code is String else KeyCap.fixed(code, true)
			var text: String = "Yürü / direksiyon" if code is String else (Binds.ACTIONS[a][0] if a != "" else "Boş")
			var l := UiKit.label(text, UiKit.F, UiKit.INK if a != "" or code is String else UiKit.SOFT); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true
			if side == 1: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			else: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			for c in ([l, ic] if side == 0 else [ic, l]): h.add_child(c)
			b.add_theme_stylebox_override("disabled", UiKit.box("slot"))
			if a == "": b.disabled = true
			else: b.pressed.connect(func(): RetroAudio.click(); _ask(a, true)); _rows[a] = b
			marks.append([b, side, i, Vector2(spots[code][0], spots[code][1]) * 2.0])
	var place := func() -> void:
		var w: float = board.size.x; var bw: float = floorf(minf(214.0, (w - DRIVE_PAD.x) * 0.5 - 14.0))
		pic.position = Vector2(roundf((w - DRIVE_PAD.x) * 0.5), 10); pic.size = DRIVE_PAD
		for m in marks: m[0].position = Vector2(0.0 if m[1] == 0 else w - bw, m[2] * ROW); m[0].size = Vector2(bw, ROW - 2.0)
		lines.queue_redraw()
	board.resized.connect(place)
	lines.draw.connect(func() -> void:
		for m in marks:
			var from: Vector2 = m[0].position + Vector2(m[0].size.x if m[1] == 0 else 0.0, (ROW - 2.0) * 0.5); var to: Vector2 = pic.position + m[3]
			var knee := Vector2(from.x + (10.0 if m[1] == 0 else -10.0) + (m[2] % 5) * (3.0 if m[1] == 0 else -3.0), from.y)
			var c := Color("#c8862a") if not m[0].disabled else Color("#a08a68")
			var pts := PackedVector2Array([from, knee, Vector2(knee.x, to.y), to])
			lines.draw_polyline(pts, Color("#2f1c10"), 4.0); lines.draw_polyline(pts, c, 2.0)
			lines.draw_rect(Rect2(to - Vector2(4, 4), Vector2(8, 8)), Color("#2f1c10")); lines.draw_rect(Rect2(to - Vector2(2, 2), Vector2(4, 4)), Color("#ffd04a")))
	place.call_deferred()
