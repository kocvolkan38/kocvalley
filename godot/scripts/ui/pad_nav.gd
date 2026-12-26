class_name PadNav
extends Control
## Pencerelerde gamepad ile gezinme: çubuk ya da yön tuşu en yakın düğmeye atlar, A basar, omuz tuşları sekme değiştirir,
## sağ çubuk listeyi kaydırır. Düğmelerin odak düzeni gerekmez; seçili düğme altın köşelerle işaretlenir.

var windows: Callable            ## Üstten alta açık pencereler (Control dizisi)
var game: RepairMinigame
var _on: BaseButton
var _win: Control
var _rect := Rect2()
var _stick := Vector2i.ZERO
var _held := Vector2i.ZERO
var _repeat: float = 0.0
var _t: float = 0.0
var _seen_tabs: bool = false

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE; process_mode = Node.PROCESS_MODE_ALWAYS

func _top() -> Control:
	for w in windows.call(): if w != null and w.is_visible_in_tree(): return w
	return null

static func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is CanvasItem and not c.visible: continue
		if c is BaseButton and not c.disabled and c.size.x > 1.0: out.append(c)
		_collect(c, out)

func _buttons() -> Array:
	var out: Array = []
	if _win != null: _collect(_win, out)
	return out

static func _scroll_of(c: Node) -> ScrollContainer:
	var p: Node = c.get_parent()
	while p != null and not p is ScrollContainer: p = p.get_parent()
	return p as ScrollContainer

func _process(delta: float) -> void:
	_t += delta
	var w := _top() if Binds.pad else null
	if w != _win: _win = w; _on = null; _rect = Rect2()
	if _win == null: visible = false; return
	visible = true
	var list := _buttons()
	if not is_instance_valid(_on) or not _on in list: _on = _pick_start(list)
	if _on != null: _rect = _on.get_global_rect()
	_seen_tabs = list.any(func(b): return b.has_meta("tab"))
	if _held != Vector2i.ZERO:
		_repeat -= delta
		if _repeat <= 0.0: _repeat = 0.11; _step(_held)
	var y: float = Input.get_joy_axis(Binds.device, JOY_AXIS_RIGHT_Y)
	if absf(y) > 0.25:
		var sc := _find_scroll(_win)
		if sc: sc.scroll_vertical += int(y * 900.0 * delta)
	queue_redraw()

func _find_scroll(n: Node) -> ScrollContainer:
	if _on != null and is_instance_valid(_on) and _scroll_of(_on): return _scroll_of(_on)
	for c in n.find_children("*", "ScrollContainer", true, false): if c.is_visible_in_tree(): return c
	return null

## Liste yenilenince seçim yerinde kalır; yeni pencerede gövdedeki ilk düğmeden başlar.
func _pick_start(list: Array) -> BaseButton:
	if list.is_empty(): return null
	if _rect.size != Vector2.ZERO:
		var c := _rect.get_center(); var best: BaseButton = list[0]
		for b in list: if b.get_global_rect().get_center().distance_squared_to(c) < best.get_global_rect().get_center().distance_squared_to(c): best = b
		return best
	for b in list: if b.has_meta("start"): return b
	for b in list: if _scroll_of(b) != null and not b.has_meta("tab"): return b
	return list[0]

func _step(d: Vector2i) -> void:
	var list := _buttons()
	if list.is_empty() or _on == null or not is_instance_valid(_on): return
	var from := _on.get_global_rect(); var best: BaseButton = null; var score: float = INF
	for b in list:
		if b == _on: continue
		var r: Rect2 = b.get_global_rect()
		var gap: float; var side: float
		if d.x != 0:
			gap = (r.get_center().x - from.get_center().x) * d.x
			side = maxf(0.0, maxf(r.position.y - from.end.y, from.position.y - r.end.y)) + absf(r.get_center().y - from.get_center().y) * 0.4
		else:
			gap = (r.get_center().y - from.get_center().y) * d.y
			side = maxf(0.0, maxf(r.position.x - from.end.x, from.position.x - r.end.x)) + absf(r.get_center().x - from.get_center().x) * 0.15
		if gap < 6.0: continue
		var q: float = gap + side * 2.4
		if q < score: score = q; best = b
	if best == null: return
	_on = best; _rect = best.get_global_rect(); _t = 0.0
	var sc := _scroll_of(best)
	if sc: sc.ensure_control_visible(best)
	RetroAudio.tone(520.0, 0.025, "triangle", 0.05)

func _tab(d: int) -> bool:
	var tabs: Array = _buttons().filter(func(b): return b.has_meta("tab"))
	for i in range(tabs.size()):
		if tabs[i].get_meta("tab"):
			var j: int = i + d
			if j >= 0 and j < tabs.size(): tabs[j].pressed.emit(); _rect = Rect2(); _on = null
			return true
	return false

func _input(e: InputEvent) -> void:
	if not (e is InputEventJoypadButton or e is InputEventJoypadMotion) or Binds.capturing: return
	_win = _top()
	if _win == null: _held = Vector2i.ZERO; _stick = Vector2i.ZERO; return
	var list := _buttons()
	var playing: bool = _win == game and list.is_empty()
	if e is InputEventJoypadMotion:
		if e.axis > JOY_AXIS_LEFT_Y: return
		var v := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y))
		var k: float = 0.35 if _stick != Vector2i.ZERO else 0.55
		var d := Vector2i.ZERO
		if v.length() > k: d = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
		if d != _stick: _stick = d; _press(d, playing)
		get_viewport().set_input_as_handled()
		return
	var dir: Vector2i = {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}.get(e.button_index, Vector2i.ZERO)
	if dir != Vector2i.ZERO:
		_press(dir if e.pressed else Vector2i.ZERO, playing)
		get_viewport().set_input_as_handled()
	elif list.is_empty(): return
	elif e.pressed and e.button_index == JOY_BUTTON_A:
		if not is_instance_valid(_on) or not _on in list: _on = _pick_start(list)
		get_viewport().set_input_as_handled()
		_on.pressed.emit()
	elif e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		if _tab(-1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1): get_viewport().set_input_as_handled()

func _press(d: Vector2i, playing: bool) -> void:
	if playing:
		_held = Vector2i.ZERO
		if d != Vector2i.ZERO: game.nudge(d)
		return
	_held = d; _repeat = 0.36
	if d != Vector2i.ZERO: _step(d)

func _draw() -> void:
	if _win == null: return
	var inv := get_global_transform().affine_inverse()
	if _on != null and is_instance_valid(_on):
		var r: Rect2 = (inv * _on.get_global_rect()).grow(5.0 + roundf(1.0 + sin(_t * 6.0)) * 2.0)
		r = Rect2(r.position.round(), r.size.round())
		for q in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
			for w in [[8.0, Color("#23150e"), 0.0], [4.0, Color("#ffd04a"), 2.0]]:
				var o: float = w[2]; var th: float = w[0]
				for s in [Vector2(18.0 - o * 2.0, th), Vector2(th, 18.0 - o * 2.0)]:
					var p: Vector2 = q[0] + Vector2(q[1], q[2]) * o
					draw_rect(Rect2(p + Vector2(minf(0.0, q[1]) * s.x, minf(0.0, q[2]) * s.y), s), w[1])
	if _win == game: return
	# Alttaki yardım şeridi
	var items: Array = [[[0], "Seç"], [[1], "Geri"]]
	if _seen_tabs: items.append([[9, 10], "Sekme"])
	var total: float = 12.0
	for it in items: total += it[0].size() * 34.0 + PixelFont.width(Loc.t(it[1])) * 2.0 + 24.0
	var at := Vector2(roundf((size.x - total) * 0.5), size.y - 42.0)
	draw_style_box(UiKit.box("prompt"), Rect2(at, Vector2(total, 40)))
	at += Vector2(12, 4)
	for it in items:
		for c in it[0]: KeyCap.paint(self, at, true, c); at.x += 34.0
		UiKit.draw_text(self, at + Vector2(4, 22), Loc.t(it[1]), 16, UiKit.CREAM); at.x += PixelFont.width(Loc.t(it[1])) * 2.0 + 24.0
