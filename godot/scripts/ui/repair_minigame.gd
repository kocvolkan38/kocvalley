extends ColorRect
class_name RepairMinigame
## Mini oyun penceresi: başlık, kural, çizilmiş sahne ve sonuç. Oyunların kendisi scripts/minigame/ içindedir.
## launch(oyun, başlık) açar, finished(kalite) kapanınca gelir. pit = true iken kalite yerine süre önemlidir (elapsed).

signal finished(quality_mult: float)

var mode: String = "torque"
var scene: MiniScene
var pit: bool = false
var shift: bool = false          ## İşletme mesaisi: sonuç yazısı kasayı anlatır
var elapsed: float = 0.0
var _active: bool = false
var _showing_result: bool = false
var _closed_once: bool = false
var _pending_quality: float = 1.0
var _lock: float = 0.0
var _end: float = 0.0
var _auto: float = 0.0

var _title_lbl: Label
var _desc_lbl: Label
var _clock: Label
var _canvas: Control
var _foot: HBoxContainer
var _keys: HBoxContainer
var _ok: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.06, 0.04, 0.02, 0.74)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel("board")
	center.add_child(panel)
	var v := UiKit.col(8)
	panel.add_child(v)
	var hdr := UiKit.panel("header")
	v.add_child(hdr)
	var hr := UiKit.row(8)
	hdr.add_child(hr)
	_title_lbl = UiKit.label("", UiKit.F_BIG, UiKit.CREAM)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(_title_lbl)
	_clock = UiKit.label("", UiKit.F_BIG, Color("#ffd98a"))
	hr.add_child(_clock)
	_desc_lbl = UiKit.body("", UiKit.INK)
	_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_lbl.custom_minimum_size = Vector2(600, 0)
	v.add_child(_desc_lbl)
	var fr := UiKit.panel("inset_dark", [4, 4])
	fr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(fr)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(MiniScene.W, MiniScene.H) * 2.0
	_canvas.clip_contents = true
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_canvas.draw.connect(func(): if scene: scene.render(_canvas); _draw_result())
	_canvas.gui_input.connect(_on_canvas_input)
	fr.add_child(_canvas)
	_foot = UiKit.row(10)
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.custom_minimum_size = Vector2(0, 48)
	v.add_child(_foot)
	_keys = UiKit.row(6)
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_child(_keys)
	_ok = UiKit.button("Tamam", "green", _confirm_close, "check")
	_ok.custom_minimum_size = Vector2(200, 46)
	_foot.add_child(_ok)

func launch(game: String, title: String, is_pit: bool = false, seed_n: int = 0, is_shift: bool = false) -> void:
	mode = game; pit = is_pit; shift = is_shift
	scene = MiniGames.make(game)
	scene.diff = 0.85 if is_pit else Difficulty.repair_factor()
	if seed_n != 0: scene.rng.seed = seed_n
	else: scene.rng.randomize()
	scene.start()
	_active = true; _showing_result = false; _closed_once = false; _pending_quality = 1.0; elapsed = 0.0
	_lock = 0.28 ## Pencereyi açan tuş oyuna sayılmasın
	_title_lbl.text = Loc.t(title)
	_title_lbl.add_theme_font_size_override("font_size", UiKit.F if PixelFont.width(_title_lbl.text) * 3 > 480 else UiKit.F_BIG)
	_desc_lbl.text = Loc.t(scene.rule())
	_clock.visible = pit
	_ok.visible = false
	UiKit.clear(_keys)
	_keys.visible = not UiPrefs.is_touch()
	if _keys.visible:
		for k in scene.keys(): _keys.add_child(KeyCap.make({"left": "move_left", "right": "move_right", "up": "move_up", "down": "move_down"}.get(k, "interact")))
		if not Binds.pad: _keys.add_child(UiKit.label("ya da fare", UiKit.F, UiKit.SOFT))
	visible = true
	_canvas.queue_redraw()

## Yarış mini oyun bitmeden sona ererse pencere sessizce kapanır.
func cancel() -> void:
	_active = false; _showing_result = false; _closed_once = true; visible = false

func _process(delta: float) -> void:
	if not visible or scene == null: return
	_lock = maxf(0.0, _lock - delta)
	if _active and _lock <= 0.0:
		scene.axis = Input.get_vector("move_left", "move_right", "move_up", "move_down") if scene.free_cursor else Vector2.ZERO
		if scene.free_cursor: scene.axis = (scene.axis + Binds.dpad()).limit_length(1.0)
		scene.update(delta)
		elapsed = scene.time
		if scene.done: _end += delta
		else: _end = 0.0
		if scene.done and _end > (0.35 if pit else 0.7): _finish(quality_of(scene.score))
	elif _showing_result:
		scene.update(delta)
		if pit:
			_auto -= delta
			if _auto <= 0.0: _confirm_close()
	if pit: _clock.text = Loc.f("%.1f sn", [elapsed])
	_canvas.queue_redraw()

static func stars_of(q: float) -> int: return 3 if q >= 1.2 else (2 if q >= 1.05 else 1)
static func quality_of(s: float) -> float: return 1.25 if s >= 0.82 else (1.10 if s >= 0.5 else 0.95)

func _draw_result() -> void:
	if not _showing_result or pit: return
	_canvas.draw_rect(Rect2(150, 96, 300, 108), Color(0.10, 0.06, 0.04, 0.86)); _canvas.draw_rect(Rect2(150, 96, 300, 4), Color("#f0bb4e")); _canvas.draw_rect(Rect2(150, 200, 300, 4), Color("#f0bb4e"))
	for i in range(3): _canvas.draw_texture_rect(MiniScene.tex("star" if i < stars_of(_pending_quality) else "star_off"), Rect2(198 + i * 72, 120, 60, 60).grow(-4), false)

func _on_canvas_input(e: InputEvent) -> void:
	if not (e is InputEventMouse): return
	var p: Vector2 = e.position / 2.0
	if _showing_result:
		if e is InputEventMouseButton and e.pressed and _lock <= 0.0: _confirm_close()
		return
	if not _active or _lock > 0.0 or scene.done: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		scene.key_mode = false; scene.held = e.pressed
		if e.pressed: scene.press(p)
		else: scene.release(p)
	elif e is InputEventMouseMotion and (scene.held or not scene.key_mode): scene.drag(p)

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	get_viewport().set_input_as_handled()
	if event.is_echo(): return
	var hit: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if _showing_result:
		if _lock <= 0.0 and (hit or event.is_action_pressed("ui_cancel")): _confirm_close()
		return
	if not _active or _lock > 0.0 or scene.done: return
	if hit: scene.action(true)
	elif event.is_action_released("interact") or event.is_action_released("ui_accept"): scene.action(false)
	else:
		for q in [["move_left", Vector2i(-1, 0)], ["move_right", Vector2i(1, 0)], ["move_up", Vector2i(0, -1)], ["move_down", Vector2i(0, 1)]]:
			if event.is_action_pressed(q[0]): scene.move_focus(q[1]); return

func nudge(d: Vector2i) -> void: if _active and _lock <= 0.0 and not scene.done: scene.move_focus(d)

func _finish(quality_mult: float) -> void:
	if _showing_result: return
	_active = false; _showing_result = true; _pending_quality = quality_mult; _lock = 0.2; _auto = 0.5
	_keys.visible = false; _ok.visible = not pit
	if pit: _desc_lbl.text = Loc.f("Bitti! %.1f saniye", [elapsed])
	elif shift: _desc_lbl.text = Loc.t("Müşteriler bayıldı, kasa doldu!" if quality_mult >= 1.2 else ("İyi bir mesaiydi." if quality_mult >= 1.05 else "Müşteriler pek memnun kalmadı."))
	elif mode == "fish": _desc_lbl.text = Loc.t("Balık elinde!") if scene.score > 0.0 else Loc.t("Balık kaçtı.")
	else: _desc_lbl.text = Loc.t("Kusursuz işçilik! +%25 bahşiş" if stars_of(quality_mult) >= 3 else ("İyi işçilik, normal ödeme" if stars_of(quality_mult) == 2 else "İş tamam, normal ödeme"))
	RetroAudio.cash() if (stars_of(quality_mult) >= 3 or (shift and quality_mult >= 1.05)) else RetroAudio.wrench()

func _confirm_close() -> void:
	if _closed_once: return
	_closed_once = true
	_showing_result = false; _active = false; visible = false
	finished.emit(_pending_quality)
