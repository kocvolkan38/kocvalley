class_name TouchScroll
extends Node
## Tüm menülerde (Ayarlar, Telefon, Mağazalar, Lig vb.) kartların ve düğmelerin üstünden
## tutup sürükleyerek kaydırma + doğal ivmeli (inertia) kaydırma desteği.

const DRAG_PX: float = 10.0

var root_node: Node = null
var _finger: int = -99
var _sc: ScrollContainer = null
var _start_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _scroll_v: float = 0.0
var _scroll_h: float = 0.0
var _vel_v: float = 0.0
var _vel_h: float = 0.0
var _swallow_mouse_until: int = 0

func _process(delta: float) -> void:
	if _dragging or _sc == null or not is_instance_valid(_sc) or not _sc.is_visible_in_tree():
		return
	if absf(_vel_v) < 8.0 and absf(_vel_h) < 8.0:
		_vel_v = 0.0
		_vel_h = 0.0
		return
	var damp: float = exp(-7.8 * delta)
	_vel_v *= damp
	_vel_h *= damp
	if _sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and absf(_vel_v) >= 8.0:
		_scroll_v += _vel_v * delta
		var prev_v: int = _sc.scroll_vertical
		_sc.scroll_vertical = maxi(0, int(round(_scroll_v)))
		if _sc.scroll_vertical == prev_v and absf(_vel_v * delta) >= 1.5:
			_vel_v = 0.0
			_scroll_v = float(_sc.scroll_vertical)
	if _sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and absf(_vel_h) >= 8.0:
		_scroll_h += _vel_h * delta
		var prev_h: int = _sc.scroll_horizontal
		_sc.scroll_horizontal = maxi(0, int(round(_scroll_h)))
		if _sc.scroll_horizontal == prev_h and absf(_vel_h * delta) >= 1.5:
			_vel_h = 0.0
			_scroll_h = float(_sc.scroll_horizontal)

func _input(event: InputEvent) -> void:
	# Dokunma ile kaydırma bitince Android'in ürettiği sanal fare bırakmasının düğmeye basmasını engelle
	if event is InputEventMouseButton and not event.pressed and Time.get_ticks_msec() < _swallow_mouse_until:
		get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger == -99:
				_begin(event.index, event.position)
		elif event.index == _finger:
			_end()
	elif event is InputEventScreenDrag and event.index == _finger:
		_drag(event.position, event.relative)
	elif not UiPrefs.has_touch_screen() and UiPrefs.force_touch:
		# Masaüstünde dokunmatik önizleme açıkken fare ile sürükleyip kaydırma testi
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if _finger == -99:
					_begin(-1, event.position)
			elif _finger == -1:
				_end()
		elif event is InputEventMouseMotion and _finger == -1:
			_drag(event.position, event.relative)

func _begin(finger: int, pos: Vector2) -> void:
	if _is_over_slider(pos):
		return
	var sc := _find_scroll_at(pos)
	if sc == null:
		return
	_finger = finger
	_sc = sc
	_start_pos = pos
	_last_pos = pos
	_dragging = false
	_vel_v = 0.0
	_vel_h = 0.0
	_scroll_v = float(sc.scroll_vertical)
	_scroll_h = float(sc.scroll_horizontal)

func _drag(pos: Vector2, _rel: Vector2) -> void:
	if _sc == null or not is_instance_valid(_sc) or not _sc.is_visible_in_tree():
		_reset()
		return
	var step: Vector2 = pos - _last_pos
	_last_pos = pos
	if not _dragging:
		if pos.distance_to(_start_pos) < DRAG_PX:
			return
		_dragging = true
		_scroll_v = float(_sc.scroll_vertical)
		_scroll_h = float(_sc.scroll_horizontal)
		# Sürükleme başlarken basılı kalmış düğme varsa bırak (parmak kalkınca yanlış tıklamasın)
		var cancel := InputEventMouseMotion.new()
		cancel.position = Vector2(-9999.0, -9999.0)
		cancel.global_position = Vector2(-9999.0, -9999.0)
		get_viewport().push_input(cancel, true)
		var fo := get_viewport().gui_get_focus_owner()
		if fo != null:
			fo.release_focus()

	var sc_scale: Vector2 = _sc.get_global_transform_with_canvas().get_scale()
	var sx: float = maxf(0.25, absf(sc_scale.x))
	var sy: float = maxf(0.25, absf(sc_scale.y))
	var dt: float = maxf(0.004, get_process_delta_time())

	if _sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		var dy: float = -step.y / sy
		_scroll_v = maxf(0.0, _scroll_v + dy)
		_sc.scroll_vertical = int(round(_scroll_v))
		_scroll_v = float(_sc.scroll_vertical)
		_vel_v = lerpf(_vel_v, clampf(dy / dt, -2400.0, 2400.0), 0.45)

	if _sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		var dx: float = -step.x / sx
		_scroll_h = maxf(0.0, _scroll_h + dx)
		_sc.scroll_horizontal = int(round(_scroll_h))
		_scroll_h = float(_sc.scroll_horizontal)
		_vel_h = lerpf(_vel_h, clampf(dx / dt, -2400.0, 2400.0), 0.45)

	get_viewport().set_input_as_handled()

func _end() -> void:
	var was_drag: bool = _dragging
	_finger = -99
	_dragging = false
	if was_drag:
		_swallow_mouse_until = Time.get_ticks_msec() + 120
		get_viewport().set_input_as_handled()
	else:
		_sc = null
		_vel_v = 0.0
		_vel_h = 0.0

func _reset() -> void:
	_finger = -99
	_dragging = false
	_sc = null
	_vel_v = 0.0
	_vel_h = 0.0

func _is_over_slider(screen_pos: Vector2) -> bool:
	var host: Node = root_node if root_node != null else get_tree().root
	var stack: Array = [host]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		if n is Slider:
			var sl := n as Slider
			var r: Rect2 = sl.get_global_transform_with_canvas() * Rect2(Vector2(-8, -8), sl.size + Vector2(16, 16))
			if r.has_point(screen_pos):
				return true
		for ch in n.get_children():
			stack.append(ch)
	return false

func _find_scroll_at(screen_pos: Vector2) -> ScrollContainer:
	var host: Node = root_node if root_node != null else get_tree().root
	var best: ScrollContainer = null
	var best_depth: int = -1
	var queue: Array = [[host, 0]]
	while not queue.is_empty():
		var item: Array = queue.pop_back()
		var n: Node = item[0]
		var depth: int = int(item[1])
		if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
			continue
		if n is ScrollContainer:
			var sc := n as ScrollContainer
			var rect: Rect2 = sc.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, sc.size)
			# Sağdaki kaydırma çubuğu tutulduysa yerel scrollbar çalışsın
			var vbar := sc.get_v_scroll_bar()
			var bar_w: float = (vbar.size.x * absf(sc.get_global_transform_with_canvas().get_scale().x) + 4.0) if (vbar and vbar.visible) else 0.0
			var hit_rect := Rect2(rect.position, Vector2(maxf(0.0, rect.size.x - bar_w), rect.size.y))
			if hit_rect.has_point(screen_pos) and depth >= best_depth:
				best = sc
				best_depth = depth
		for ch in n.get_children():
			queue.append([ch, depth + 1])
	return best
