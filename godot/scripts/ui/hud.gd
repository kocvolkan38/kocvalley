extends CanvasLayer
class_name GameHUD
## 1:1 Port of src/ui/uiManager.ts + styles.css + touchControls.ts
## Stardew Valley parchment & wood aesthetic, Milestone Tracker, Corner Minimap, Touch Controls,
## Android Phone (4 themes, 12 apps), Car Trading & Offers, 6 Business Types, Scenarios, Gifting, Cargo.

@export var world_stage_path: NodePath

const WOOD_DARK := Color("#3b2314")
const WOOD_LIGHT := Color("#9e653a")
const PARCHMENT := Color("#f5e6c8")
const PARCHMENT_DARK := Color("#e3cca1")
const INK := Color("#2b1a0e")

var world_stage: WorldStage
var minigame: RepairMinigame
var android_phone: AndroidPhoneUI
var dialogue_box: StardewDialogueBox
var minimap: CornerMinimap
var fade_rect: ColorRect
var atmosphere_rect: ColorRect
var touch_layer: Control
var _root_theme: Theme

var title_overlay: ColorRect
var loc_label: Label
var milestone_panel: PanelContainer
var milestone_label: Label
var date_label: Label
var money_label: Label
var level_label: Label
var rep_label: Label
var xp_bar: ProgressBar
var energy_val_label: Label
var energy_bar: ProgressBar
var hunger_val_label: Label
var hunger_bar: ProgressBar
var fuel_bar: ProgressBar
var fuel_row: VBoxContainer
var race_panel: PanelContainer
var race_label: Label
var prompt_panel: PanelContainer
var prompt_label: Label
var speedo_panel: Control
var speedo_widget: SpeedoWidget
var season_icon_rect: TextureRect
var clock_label: Label
var toast_panel: PanelContainer
var toast_label: Label
var _silkscreen_font: Font

var modal_overlay: ColorRect
var modal_panel: PanelContainer
var modal_title: Label
var modal_body: VBoxContainer
var pause_overlay: ColorRect
var _toast_timer: float = 0.0
var _last_toast_text: String = ""
var _toast_repeat_count: int = 0
var _pending_minigame_cb: Callable

func _ready() -> void:
	if world_stage_path != NodePath():
		world_stage = get_node(world_stage_path) as WorldStage
	_build_ui()

	GameState.state_changed.connect(_refresh_hud)
	GameState.time_changed.connect(func(_m): _refresh_hud())
	GameState.notification_pushed.connect(_show_toast)
	GameState.daily_report_ready.connect(_open_daily_report)
	RetroAudio.track_changed.connect(func(t): _show_toast("♪ Şimdi Çalıyor: " + t, "info"))
	SceneRouter.scene_loaded.connect(func(_s, _p): _refresh_hud())

	if world_stage:
		world_stage.prompt_changed.connect(_on_prompt_changed)
		world_stage.race_banner_changed.connect(_on_race_banner_changed)
		world_stage.interact_action_triggered.connect(_on_interact_action)
		world_stage.npc_talk_requested.connect(_open_npc_modal)

	_refresh_hud()
	_set_paused(true)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false
	if fade_rect:
		fade_rect.color = Color(0.086, 0.058, 0.043, Juice.fade_alpha)
		fade_rect.visible = Juice.fade_alpha > 0.01
	if atmosphere_rect and not GameState.s.is_empty():
		var sc: Dictionary = Catalog.get_scene(str(GameState.s.get("currentScene", "")))
		var is_ext: bool = bool(sc.get("isExterior", false))
		var hr: float = float(GameState.s.get("timeMinutes", 480.0)) / 60.0
		var tint := Color(0, 0, 0, 0)
		if is_ext:
			if hr < 8.5:
				tint = Color(1.0, 0.86, 0.68, 0.08 * (1.0 - (hr - 7.0) / 1.5))
			elif hr >= 17.5 and hr < 20.0:
				tint = Color(0.95, 0.44, 0.14, ((hr - 17.5) / 2.5) * 0.22)
			elif hr >= 20.0:
				tint = Color(0.05, 0.09, 0.26, 0.20 + minf(1.0, (hr - 20.0) / 1.8) * 0.34)
		atmosphere_rect.color = tint
		atmosphere_rect.visible = tint.a > 0.005
	if touch_layer and world_stage and world_stage.player and touch_layer.has_method("set_touch_enabled"):
		world_stage.player.touch_vector = touch_layer.get("joy_vector") if touch_layer.visible else Vector2.ZERO
	if speedo_widget and world_stage and world_stage.player:
		var driving: bool = str(GameState.s.get("drivingVehicleUid", "")) != ""
		speedo_widget.visible = driving
		if driving:
			speedo_widget.speed_kmh = world_stage.player.current_speed_kmh
			speedo_widget.nos_active = world_stage.player.nos_active
			speedo_widget.is_drifting = world_stage.player.is_drifting
			speedo_widget.drift_score = int(world_stage.player.drift_score_chain)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if title_overlay and title_overlay.visible: return
	if minigame and minigame.visible: return
	if dialogue_box and dialogue_box.visible: return
	if pause_overlay and pause_overlay.visible:
		if event.is_action_pressed("ui_cancel"):
			_toggle_pause_menu(false)
		return
	if android_phone and android_phone.visible:
		if event.is_action_pressed("open_phone") or event.is_action_pressed("ui_cancel"):
			android_phone.close_phone()
		return
	if event.is_action_pressed("open_map"):
		if modal_overlay.visible: _close_modal()
		else: _open_world_map()
	elif event.is_action_pressed("open_phone"):
		if modal_overlay.visible: _close_modal()
		_open_phone_home()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		if modal_overlay.visible: _close_modal()
		else: _open_inventory_modal()
	elif event.is_action_pressed("ui_cancel"):
		if modal_overlay.visible: _close_modal()
		else: _toggle_pause_menu(true)

func _set_paused(p: bool) -> void:
	GameState.time_paused = p
	if world_stage and world_stage.player:
		world_stage.player.input_blocked = p

func _stardew_box(bg: Color = PARCHMENT, border: Color = WOOD_DARK, radius: int = 8, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

func _ui_9slice(png_name: String, pad_h: int = 12, pad_v: int = 8) -> StyleBox:
	# Razor-sharp, crisp Stardew Valley parchment & walnut StyleBoxFlat palette
	# (replaces muddy stretched 9-slice PNGs with clean bevels, warm wood borders & soft shadows!)
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	match png_name:
		"panel_parchment":
			sb.bg_color = Color("#f5e7c8")
			sb.border_color = Color("#5a3218")
			sb.border_width_left = 3; sb.border_width_right = 3; sb.border_width_top = 3; sb.border_width_bottom = 4
			sb.set_corner_radius_all(8)
			sb.shadow_color = Color(0.08, 0.04, 0.02, 0.36); sb.shadow_size = 5; sb.shadow_offset = Vector2(0, 3)
		"panel_inset":
			sb.bg_color = Color("#fbf2dc")
			sb.border_color = Color("#c4a06a")
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(6)
		"panel_header":
			sb.bg_color = Color("#5e3419")
			sb.border_color = Color("#361b0b")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(7)
			sb.shadow_color = Color(0.06, 0.03, 0.01, 0.30); sb.shadow_size = 3; sb.shadow_offset = Vector2(0, 2)
		"panel_dock":
			sb.bg_color = Color("#734222")
			sb.border_color = Color("#381d0c")
			sb.border_width_left = 3; sb.border_width_right = 3; sb.border_width_top = 3; sb.border_width_bottom = 4
			sb.set_corner_radius_all(10)
			sb.shadow_color = Color(0.06, 0.03, 0.01, 0.42); sb.shadow_size = 6; sb.shadow_offset = Vector2(0, 3)
		"panel_tuner":
			sb.bg_color = Color("#4a2915")
			sb.border_color = Color("#d99c38")
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(8)
			sb.shadow_color = Color(0.06, 0.03, 0.01, 0.38); sb.shadow_size = 5; sb.shadow_offset = Vector2(0, 2)
		"btn_normal":
			sb.bg_color = Color("#f7e8c6")
			sb.border_color = Color("#754624")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
		"btn_hover":
			sb.bg_color = Color("#fff3d4")
			sb.border_color = Color("#9c5f2d")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
		"btn_pressed":
			sb.bg_color = Color("#e0c896")
			sb.border_color = Color("#593218")
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(6)
		"btn_green":
			sb.bg_color = Color("#449450")
			sb.border_color = Color("#225229")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
		"btn_red":
			sb.bg_color = Color("#c43f35")
			sb.border_color = Color("#691c16")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
		_:
			sb.bg_color = PARCHMENT
			sb.border_color = WOOD_DARK
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(6)
	return sb

func _ui_icon(ic_name: String, sz: int = 18) -> TextureRect:
	var tr := TextureRect.new()
	var tex: Texture2D = load("res://assets/ui/" + ic_name + ".png")
	if tex: tr.texture = tex
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _make_dock_btn(ic_name: String, label_txt: String, key_txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(88 if label_txt != "" else 50, 46)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _ui_9slice("btn_normal", 6, 4))
	btn.add_theme_stylebox_override("hover", _ui_9slice("btn_hover", 6, 4))
	btn.add_theme_stylebox_override("pressed", _ui_9slice("btn_pressed", 6, 4))
	btn.pressed.connect(func(): RetroAudio.click(); cb.call())

	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)
	hb.add_child(_ui_icon(ic_name, 20))
	if label_txt != "":
		var l := Label.new()
		l.text = label_txt
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", INK)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(l)
	if key_txt != "":
		var kb := Label.new()
		kb.text = key_txt
		kb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		kb.offset_left = -20; kb.offset_right = -4; kb.offset_top = 2; kb.offset_bottom = 14
		kb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		kb.add_theme_font_size_override("font_size", 9)
		kb.add_theme_color_override("font_color", Color("#6b3c18"))
		kb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(kb)
	return btn

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Hand-crafted 9-Slice Stardew Oak & Parchment Theme + Google Fonts (Nunito + Silkscreen!)
	var th := Theme.new()
	var nunito: Font = load("res://assets/fonts/Nunito.ttf")
	_silkscreen_font = load("res://assets/fonts/Silkscreen-Bold.ttf")
	if nunito:
		th.default_font = nunito
		th.default_font_size = 15 if bool(GameState.s.get("highContrastFont", false)) else 13
	th.set_stylebox("normal", "Button", _ui_9slice("btn_normal", 10, 6))
	th.set_stylebox("hover", "Button", _ui_9slice("btn_hover", 10, 6))
	th.set_stylebox("pressed", "Button", _ui_9slice("btn_pressed", 10, 6))
	th.set_stylebox("disabled", "Button", _stardew_box(Color("#b8a894"), Color("#6e5d4f"), 6, 6))
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", INK)
	th.set_color("font_pressed_color", "Button", INK)
	th.set_color("font_disabled_color", "Button", Color("#5e4f42"))
	_root_theme = th
	root.theme = th
	add_child(root)

	# Ultra-lightweight Zero-Shader Day/Sunset/Night Tint Layer (locked 60+ FPS!)
	atmosphere_rect = ColorRect.new()
	atmosphere_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmosphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosphere_rect.color = Color(0, 0, 0, 0)
	atmosphere_rect.visible = false
	root.add_child(atmosphere_rect)

	# --- TOP LEFT: Carved Wood Location Plaque + Cozy Quest Banner ---
	var tl_col := VBoxContainer.new()
	tl_col.position = Vector2(14, 14)
	tl_col.add_theme_constant_override("separation", 8)
	root.add_child(tl_col)

	var loc_panel := PanelContainer.new()
	loc_panel.add_theme_stylebox_override("panel", _ui_9slice("panel_parchment", 12, 8))
	tl_col.add_child(loc_panel)
	var loc_hb := HBoxContainer.new()
	loc_hb.add_theme_constant_override("separation", 7)
	loc_panel.add_child(loc_hb)
	loc_hb.add_child(_ui_icon("ic_pin", 20))
	loc_label = Label.new()
	if _silkscreen_font: loc_label.add_theme_font_override("font", _silkscreen_font)
	loc_label.add_theme_font_size_override("font_size", 13)
	loc_label.add_theme_color_override("font_color", INK)
	loc_hb.add_child(loc_label)

	milestone_panel = PanelContainer.new()
	milestone_panel.custom_minimum_size = Vector2(278, 0)
	milestone_panel.add_theme_stylebox_override("panel", _ui_9slice("panel_inset", 12, 8))
	tl_col.add_child(milestone_panel)
	var ms_hb := HBoxContainer.new()
	ms_hb.add_theme_constant_override("separation", 8)
	milestone_panel.add_child(ms_hb)
	ms_hb.add_child(_ui_icon("ic_quest", 20))
	milestone_label = Label.new()
	milestone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	milestone_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	milestone_label.add_theme_font_size_override("font_size", 12)
	milestone_label.add_theme_color_override("font_color", INK)
	ms_hb.add_child(milestone_label)

	# --- TOP RIGHT: Clean Stardew Valley Parchment Status Card ---
	var tr := PanelContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -256
	tr.offset_top = 14
	tr.offset_right = -14
	tr.offset_bottom = 196
	tr.add_theme_stylebox_override("panel", _ui_9slice("panel_parchment", 12, 10))
	root.add_child(tr)
	var trv := VBoxContainer.new()
	trv.add_theme_constant_override("separation", 5)
	tr.add_child(trv)

	# Header Row: Season Icon + Date + Clock Icon + Time
	var dt_row := HBoxContainer.new()
	dt_row.add_theme_constant_override("separation", 5)
	trv.add_child(dt_row)
	season_icon_rect = _ui_icon("ic_spring", 16)
	dt_row.add_child(season_icon_rect)
	date_label = Label.new()
	date_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	date_label.add_theme_font_size_override("font_size", 12)
	date_label.add_theme_color_override("font_color", INK)
	dt_row.add_child(date_label)
	dt_row.add_child(_ui_icon("ic_clock", 15))
	clock_label = Label.new()
	if _silkscreen_font: clock_label.add_theme_font_override("font", _silkscreen_font)
	clock_label.add_theme_font_size_override("font_size", 12)
	clock_label.add_theme_color_override("font_color", Color("#5c2e0e"))
	dt_row.add_child(clock_label)

	# Recessed Brass/Leather Money Counter with Crisp Coin Pixel Icon
	var mbox := PanelContainer.new()
	mbox.add_theme_stylebox_override("panel", _ui_9slice("panel_inset", 10, 5))
	trv.add_child(mbox)
	var mhb := HBoxContainer.new()
	mhb.add_theme_constant_override("separation", 6)
	mbox.add_child(mhb)
	mhb.add_child(_ui_icon("ic_coin", 20))
	money_label = Label.new()
	money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _silkscreen_font: money_label.add_theme_font_override("font", _silkscreen_font)
	money_label.add_theme_font_size_override("font_size", 15)
	money_label.add_theme_color_override("font_color", Color("#1d6b28"))
	mhb.add_child(money_label)

	# Row: Star Icon + Level + Rep + Sapphire XP Bar
	var lv_row := HBoxContainer.new()
	lv_row.add_theme_constant_override("separation", 5)
	trv.add_child(lv_row)
	lv_row.add_child(_ui_icon("ic_star", 15))
	level_label = Label.new()
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_label.add_theme_font_size_override("font_size", 11)
	level_label.add_theme_color_override("font_color", INK)
	lv_row.add_child(level_label)
	rep_label = Label.new()
	rep_label.add_theme_font_size_override("font_size", 11)
	rep_label.add_theme_color_override("font_color", Color("#6b3c18"))
	lv_row.add_child(rep_label)
	xp_bar = _make_thin_bar(trv, Color("#3482dc"))

	# Row: Energy Bolt Icon + Energy + Emerald Bar
	var en_row := HBoxContainer.new()
	en_row.add_theme_constant_override("separation", 5)
	trv.add_child(en_row)
	en_row.add_child(_ui_icon("ic_energy", 15))
	var enl := Label.new(); enl.text = "Enerji"; enl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enl.add_theme_font_size_override("font_size", 11); enl.add_theme_color_override("font_color", INK)
	en_row.add_child(enl)
	energy_val_label = Label.new(); energy_val_label.add_theme_font_size_override("font_size", 11); energy_val_label.add_theme_color_override("font_color", INK)
	en_row.add_child(energy_val_label)
	energy_bar = _make_thin_bar(trv, Color("#3ec454"))

	# Row: Hunger Icon + Tokluk + Warm Honey-Amber Bar
	var hu_row := HBoxContainer.new()
	hu_row.add_theme_constant_override("separation", 5)
	trv.add_child(hu_row)
	hu_row.add_child(_ui_icon("ic_hunger", 15))
	var hul := Label.new(); hul.text = "Tokluk"; hul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hul.add_theme_font_size_override("font_size", 11); hul.add_theme_color_override("font_color", INK)
	hu_row.add_child(hul)
	hunger_val_label = Label.new(); hunger_val_label.add_theme_font_size_override("font_size", 11); hunger_val_label.add_theme_color_override("font_color", INK)
	hu_row.add_child(hunger_val_label)
	hunger_bar = _make_thin_bar(trv, Color("#e27c24"))

	# Fuel (only visible while driving)
	fuel_row = VBoxContainer.new()
	var f_hb := HBoxContainer.new(); f_hb.add_theme_constant_override("separation", 5)
	f_hb.add_child(_ui_icon("ic_fuel", 15))
	var fl := Label.new(); fl.text = "Yakıt"; fl.add_theme_font_size_override("font_size", 11); fl.add_theme_color_override("font_color", INK)
	f_hb.add_child(fl); fuel_row.add_child(f_hb)
	fuel_bar = _make_thin_bar(fuel_row, Color("#e04434"))
	fuel_row.visible = false
	trv.add_child(fuel_row)

	# --- BOTTOM RIGHT: Cached Wooden Corner Minimap ---
	minimap = CornerMinimap.new()
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.offset_left = -184
	minimap.offset_right = -14
	minimap.offset_top = -126
	minimap.offset_bottom = -14
	root.add_child(minimap)

	# --- RACE BANNER ---
	race_panel = PanelContainer.new()
	race_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	race_panel.offset_left = -280
	race_panel.offset_right = 280
	race_panel.offset_top = 60
	race_panel.offset_bottom = 98
	race_panel.visible = false
	race_panel.add_theme_stylebox_override("panel", _ui_9slice("panel_tuner", 14, 8))
	root.add_child(race_panel)
	race_label = Label.new()
	race_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _silkscreen_font: race_label.add_theme_font_override("font", _silkscreen_font)
	race_label.add_theme_color_override("font_color", Color("#7df9ff"))
	race_panel.add_child(race_label)

	# --- INTERACTION PROMPT (Carved Dark Oak + Gold Glow Pill) ---
	prompt_panel = PanelContainer.new()
	prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.offset_left = -280
	prompt_panel.offset_right = 280
	prompt_panel.offset_top = -122
	prompt_panel.offset_bottom = -80
	prompt_panel.visible = false
	prompt_panel.add_theme_stylebox_override("panel", _ui_9slice("panel_header", 16, 8))
	root.add_child(prompt_panel)
	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 14)
	prompt_label.add_theme_color_override("font_color", Color("#ffefc7"))
	prompt_panel.add_child(prompt_label)

	# --- BOTTOM CENTER: Hand-crafted Wooden Hotbar Dock with Crisp Pixel Icons & Keycaps! ---
	var bot_bar := PanelContainer.new()
	bot_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot_bar.offset_left = -282
	bot_bar.offset_right = 282
	bot_bar.offset_top = -70
	bot_bar.offset_bottom = -12
	bot_bar.add_theme_stylebox_override("panel", _ui_9slice("panel_dock", 10, 6))
	root.add_child(bot_bar)
	var bhbox := HBoxContainer.new()
	bhbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bhbox.add_theme_constant_override("separation", 6)
	bot_bar.add_child(bhbox)
	bhbox.add_child(_make_dock_btn("ic_phone", "Telefon", "P", _open_phone_home))
	bhbox.add_child(_make_dock_btn("ic_map", "Harita", "M", _open_world_map))
	bhbox.add_child(_make_dock_btn("ic_bag", "Çanta", "I", _open_inventory_modal))
	bhbox.add_child(_make_dock_btn("ic_car", "Araç", "F", func(): if world_stage: world_stage.trigger_toggle_vehicle()))
	bhbox.add_child(_make_dock_btn("ic_wrench", "", "B", func(): if world_stage: world_stage.toggle_arrange_mode()))
	bhbox.add_child(_make_dock_btn("ic_gamepad", "", "", func(): GameState.s["forceTouchControls"] = not bool(GameState.s.get("forceTouchControls", false)); GameState.state_changed.emit()))

	# --- BOTTOM LEFT: Stardew Valley × Classic 90s Analog Speedometer! ---
	speedo_widget = SpeedoWidget.new()
	speedo_widget.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	speedo_widget.offset_left = 14
	speedo_widget.offset_right = 264
	speedo_widget.offset_top = -112
	speedo_widget.offset_bottom = -14
	speedo_widget.visible = false
	root.add_child(speedo_widget)
	speedo_panel = speedo_widget

	# --- TOAST BANNER ---
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -320
	toast_panel.offset_right = 320
	toast_panel.offset_top = 14
	toast_panel.offset_bottom = 54
	toast_panel.visible = false
	toast_panel.add_theme_stylebox_override("panel", _ui_9slice("panel_parchment", 14, 8))
	root.add_child(toast_panel)
	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_color_override("font_color", INK)
	toast_panel.add_child(toast_label)

	# --- MOBILE TOUCH CONTROLS (Android sensorLandscape virtual joystick + action buttons) ---
	var tc_script: Script = load("res://scripts/ui/touch_controls.gd")
	if tc_script:
		touch_layer = tc_script.new()
		root.add_child(touch_layer)
	else:
		_build_touch_controls(root)

	# --- STARDEW 9-SLICE PARCHMENT MODAL (dead-center via CenterContainer) ---
	modal_overlay = ColorRect.new()
	modal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.05, 0.03, 0.02, 0.66)
	modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_overlay.visible = false
	root.add_child(modal_overlay)

	var mcenter := CenterContainer.new()
	mcenter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_overlay.add_child(mcenter)

	modal_panel = PanelContainer.new()
	modal_panel.custom_minimum_size = Vector2(820, 560)
	modal_panel.add_theme_stylebox_override("panel", _ui_9slice("panel_parchment", 10, 10))
	mcenter.add_child(modal_panel)

	var mvbox := VBoxContainer.new()
	mvbox.add_theme_constant_override("separation", 6)
	modal_panel.add_child(mvbox)

	var mhead_panel := PanelContainer.new()
	mhead_panel.add_theme_stylebox_override("panel", _ui_9slice("panel_header", 14, 10))
	mvbox.add_child(mhead_panel)

	var mhead := HBoxContainer.new()
	mhead_panel.add_child(mhead)
	modal_title = Label.new()
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _silkscreen_font: modal_title.add_theme_font_override("font", _silkscreen_font)
	modal_title.add_theme_font_size_override("font_size", 15)
	modal_title.add_theme_color_override("font_color", Color("#ffefc7"))
	mhead.add_child(modal_title)
	var xbtn := Button.new()
	xbtn.text = "Kapat [ESC]"
	xbtn.add_theme_stylebox_override("normal", _ui_9slice("btn_red", 10, 5))
	xbtn.add_theme_stylebox_override("hover", _ui_9slice("btn_red", 10, 5))
	xbtn.add_theme_color_override("font_color", Color.WHITE)
	xbtn.add_theme_color_override("font_hover_color", Color.WHITE)
	xbtn.pressed.connect(_close_modal)
	mhead.add_child(xbtn)

	var body_pad := MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 14)
	body_pad.add_theme_constant_override("margin_right", 14)
	body_pad.add_theme_constant_override("margin_top", 12)
	body_pad.add_theme_constant_override("margin_bottom", 12)
	mvbox.add_child(body_pad)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_child(scroll)
	modal_body = VBoxContainer.new()
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_theme_constant_override("separation", 8)
	scroll.add_child(modal_body)

	# --- REALISTIC ANDROID SMARTPHONE OVERLAY ---
	android_phone = AndroidPhoneUI.new()
	android_phone.closed.connect(func(): _set_paused(false))
	android_phone.open_map_requested.connect(_open_world_map)
	android_phone.open_underground_requested.connect(func(): _open_underground_hub("crews"))
	root.add_child(android_phone)

	# --- STARDEW VALLEY COMPACT BOTTOM DIALOGUE BOX ---
	dialogue_box = StardewDialogueBox.new()
	dialogue_box.closed.connect(func(): _set_paused(false))
	root.add_child(dialogue_box)

	# --- ESC PAUSE MENU ---
	_build_pause_menu(root)

	# --- MINIGAME LAYER ---
	minigame = RepairMinigame.new()
	minigame.finished.connect(func(q):
		_set_paused(false)
		var cb: Callable = _pending_minigame_cb
		_pending_minigame_cb = Callable()
		if cb.is_valid():
			cb.call(q)
	)
	root.add_child(minigame)

	# --- SCENE TRANSITION FADE ---
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.visible = false
	root.add_child(fade_rect)

	# --- TITLE SCREEN ---
	_build_title_screen(root)

func _build_touch_controls(root: Control) -> void:
	touch_layer = Control.new()
	touch_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_layer.visible = false
	root.add_child(touch_layer)

	# D-Pad on bottom-left (above minimap)
	var dpad := GridContainer.new()
	dpad.columns = 3
	dpad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dpad.offset_left = 20
	dpad.offset_top = -270
	dpad.offset_right = 180
	dpad.offset_bottom = -135
	touch_layer.add_child(dpad)
	var dirs := [
		["", Vector2.ZERO], ["^", Vector2.UP], ["", Vector2.ZERO],
		["<", Vector2.LEFT], ["", Vector2.ZERO], [">", Vector2.RIGHT],
		["", Vector2.ZERO], ["v", Vector2.DOWN], ["", Vector2.ZERO]
	]
	for d in dirs:
		if d[0] == "":
			dpad.add_child(Control.new())
		else:
			var b := Button.new()
			b.text = d[0]
			b.custom_minimum_size = Vector2(46, 42)
			var vec: Vector2 = d[1]
			b.button_down.connect(func(): if world_stage and world_stage.player: world_stage.player.touch_vector = vec)
			b.button_up.connect(func(): if world_stage and world_stage.player: world_stage.player.touch_vector = Vector2.ZERO)
			dpad.add_child(b)

	# Action buttons on bottom-right
	var acts := HBoxContainer.new()
	acts.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	acts.offset_left = -310
	acts.offset_right = -16
	acts.offset_top = -84
	acts.offset_bottom = -18
	acts.add_theme_constant_override("separation", 8)
	touch_layer.add_child(acts)
	for ap in [
		["Harita", _open_world_map],
		["Tel", _open_phone_home],
		["Bin/İn", func(): if world_stage: world_stage.trigger_toggle_vehicle()],
		["Etkileş", func(): if world_stage: world_stage.trigger_interact()]
	]:
		var b := Button.new()
		b.text = ap[0]
		b.custom_minimum_size = Vector2(68, 58)
		b.pressed.connect(ap[1])
		acts.add_child(b)

func _build_pause_menu(root: Control) -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.05, 0.03, 0.02, 0.72)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.visible = false
	root.add_child(pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(390, 420)
	panel.add_theme_stylebox_override("panel", _ui_9slice("panel_parchment", 12, 12))
	center.add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _ui_9slice("panel_header", 12, 10))
	outer.add_child(hdr)
	var hlbl := Label.new()
	hlbl.text = "OYUN DURAKLATILDI"
	hlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _silkscreen_font: hlbl.add_theme_font_override("font", _silkscreen_font)
	hlbl.add_theme_font_size_override("font_size", 16)
	hlbl.add_theme_color_override("font_color", Color("#ffefc7"))
	hdr.add_child(hlbl)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 22); pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 16); pad.add_theme_constant_override("margin_bottom", 18)
	outer.add_child(pad)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	pad.add_child(vbox)

	var items := [
		["Oyuna Devam Et [ESC]", func(): _toggle_pause_menu(false), true],
		["Oyunu Kaydet [F5]", func(): GameState.save_game(); GameState.notify("Oyun kaydedildi!", "good"), false],
		["Ayarlar (Ses / Ekran / Dokunmatik)", func(): _toggle_pause_menu(false); _open_settings_modal(), false],
		["Kontroller Rehberi", func(): _toggle_pause_menu(false); _open_controls_modal(), false],
		["Ana Menüye Dön", func(): GameState.save_game(); _toggle_pause_menu(false); title_overlay.visible = true; _set_paused(true), false],
		["Oyundan Çık", func(): GameState.save_game(); get_tree().quit(), false]
	]
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(300, 42)
		if bool(it[2]):
			b.add_theme_stylebox_override("normal", _ui_9slice("btn_green", 10, 6))
			b.add_theme_stylebox_override("hover", _ui_9slice("btn_green", 10, 6))
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
		elif str(it[0]) == "Oyundan Çık":
			b.add_theme_stylebox_override("normal", _ui_9slice("btn_red", 10, 6))
			b.add_theme_stylebox_override("hover", _ui_9slice("btn_red", 10, 6))
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.pressed.connect(it[1])
		vbox.add_child(b)

func _toggle_pause_menu(show_menu: bool) -> void:
	pause_overlay.visible = show_menu
	_set_paused(show_menu)
	RetroAudio.click()

func _open_controls_modal() -> void:
	_open_modal("Kontroller Rehberi")
	_add_row_card("WASD / Yön Tuşları", "Yürü / Araç Sür", "", Callable())
	_add_row_card("SHIFT (Basılı Tut)", "Yürürken Hızlı Koşma | Sürerken NOS Nitro!", "", Callable())
	_add_row_card("SPACE (Sürerken)", "El Freni Drifti (Lastik İzi & Duman)", "", Callable())
	_add_row_card("E veya SPACE", "Kapıdan Gir, NPC ile Konuş, Tamir/Etkileşim", "", Callable())
	_add_row_card("F Tuşu", "Araca Bin / Araçtan İn", "", Callable())
	_add_row_card("B Tuşu (Ev / Garaj / Dükkan)", "Serbest Eşya Düzenleme & Yerleştirme Modu", "", Callable())
	_add_row_card("P / M / F5 / F11 / ESC", "Telefon / Harita / Kaydet / Tam Ekran / Duraklat", "", Callable())

func _build_title_screen(root: Control) -> void:
	title_overlay = ColorRect.new()
	title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Warm translucent vignette so the live animated 2:1 isometric KocValley world breathes behind the title!
	title_overlay.color = Color(0.06, 0.04, 0.03, 0.56)
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(title_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_overlay.add_child(center)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(510, 520)
	frame.add_theme_stylebox_override("panel", _ui_9slice("panel_parchment", 26, 22))
	center.add_child(frame)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	frame.add_child(box)

	var logo := TextureRect.new()
	logo.texture = Catalog.get_sprite("logo_kocvalley")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(430, 170)
	box.add_child(logo)

	var sub := Label.new()
	sub.text = "STARDEW KASABA YAŞAMI  ×  90s / 2000s TUNER & YARIŞ"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _silkscreen_font: sub.add_theme_font_override("font", _silkscreen_font)
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", Color("#6b3c18"))
	box.add_child(sub)

	var cont_btn := Button.new()
	cont_btn.text = "Oyuna Devam Et  (Yıl %d %s Gün %d • %d TL)" % [int(GameState.s.get("year", 1)), Catalog.SEASON_INFO[GameState.s.get("season", "spring")]["name"], int(GameState.s.get("day", 1)), int(GameState.s.get("money", 3500))]
	cont_btn.custom_minimum_size = Vector2(390, 50)
	cont_btn.add_theme_stylebox_override("normal", _ui_9slice("btn_green", 12, 8))
	cont_btn.add_theme_stylebox_override("hover", _ui_9slice("btn_green", 12, 8))
	cont_btn.add_theme_color_override("font_color", Color.WHITE)
	cont_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	cont_btn.pressed.connect(func():
		RetroAudio.click()
		title_overlay.visible = false
		_set_paused(false)
		_show_toast("KoçVadisi'ne hoş geldin! [SHIFT] Koş/NOS  [SPACE] Drift  [B] Düzenle  [ESC] Menü", "info")
	)
	box.add_child(cont_btn)

	var new_btn := Button.new()
	new_btn.text = "Yeni Kariyer Başlat"
	new_btn.custom_minimum_size = Vector2(360, 40)
	new_btn.pressed.connect(func():
		RetroAudio.click()
		GameState.reset_new_game()
		GameState.save_game()
		SceneRouter.go_to("home_yard", Vector2(11 * 32, 11 * 32), false)
		title_overlay.visible = false
		_set_paused(false)
	)
	box.add_child(new_btn)

	var ctrl_btn := Button.new()
	ctrl_btn.text = "Kontroller & Ayarlar"
	ctrl_btn.custom_minimum_size = Vector2(360, 38)
	ctrl_btn.pressed.connect(func():
		title_overlay.visible = false
		_open_controls_modal()
	)
	box.add_child(ctrl_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Oyundan Çık"
	quit_btn.custom_minimum_size = Vector2(360, 38)
	quit_btn.add_theme_stylebox_override("normal", _stardew_box(Color("#c44135"), Color("#5c1913"), 6, 6))
	quit_btn.add_theme_color_override("font_color", Color.WHITE)
	quit_btn.pressed.connect(func(): get_tree().quit())
	box.add_child(quit_btn)

func _make_thin_bar(parent: VBoxContainer, fill_col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(210, 10)
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#402e20"); bg.border_color = WOOD_DARK; bg.set_border_width_all(2); bg.set_corner_radius_all(3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col; fg.set_corner_radius_all(2)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	parent.add_child(b)
	return b

func _open_inventory_modal() -> void:
	_open_modal("🎒 Çanta & Envanter (Yedek Parçalar, Kiler & Araçlar)")
	_add_row_card("Yedek Parçalar", "", "", Callable())
	for pid in GameState.s.get("parts", {}).keys():
		var cnt: int = int(GameState.s["parts"][pid])
		if cnt > 0 and Catalog.PART_MAP.has(pid):
			_add_row_card("🔧 %s" % Catalog.PART_MAP[pid]["name"], "Adet: %d | Değer: %d TL" % [cnt, int(Catalog.PART_MAP[pid]["basePrice"])], "", Callable())
	if not GameState.s.get("usedParts", []).is_empty():
		for up in GameState.s["usedParts"]:
			var pn: String = Catalog.PART_MAP[up["partId"]]["name"]
			_add_row_card("♻ Çıkma: %s (%%%d)" % [pn, int(up["condition"])], "Hurdacı Rıza veya Parçacı Tarık'a satabilirsin.", "", Callable())
	_add_row_card("Yiyecek & Kiler", "", "", Callable())
	for fid in GameState.s.get("pantry", {}).keys():
		var cnt: int = int(GameState.s["pantry"][fid])
		if cnt > 0 and Catalog.FOOD_MAP.has(fid):
			_add_row_card("🍎 %s (Adet: %d)" % [Catalog.FOOD_MAP[fid]["name"], cnt], "", "", Callable())

func _refresh_hud() -> void:
	if not loc_label or GameState.s.is_empty(): return
	var s: Dictionary = GameState.s
	var season_key: String = str(s["season"])
	var s_name: String = str(Catalog.SEASON_INFO[season_key]["name"])
	loc_label.text = Catalog.get_district_name(str(s["currentScene"]))
	date_label.text = "Yıl %d • %s %d" % [int(s["year"]), s_name, int(s["day"])]
	if clock_label: clock_label.text = GameState.format_time()
	if season_icon_rect:
		var stex: Texture2D = load("res://assets/ui/ic_" + season_key + ".png")
		if stex: season_icon_rect.texture = stex
	money_label.text = "%d TL" % int(s["money"])
	var next_xp: int = Catalog.xp_for_next_level(int(s["level"]))
	level_label.text = "Sv.%d (%d/%d)" % [int(s["level"]), int(s["xp"]), next_xp]
	rep_label.text = "Ün: %d" % int(s["reputation"])
	xp_bar.max_value = float(next_xp)
	xp_bar.value = float(s["xp"])
	energy_val_label.text = "%d/%d" % [int(s["energy"]), int(s["maxEnergy"])]
	energy_bar.max_value = float(s["maxEnergy"])
	energy_bar.value = float(s["energy"])
	hunger_val_label.text = "%%%d" % int(s["hunger"])
	hunger_bar.max_value = 100.0
	hunger_bar.value = float(s["hunger"])

	var v: Dictionary = GameState.get_active_vehicle()
	fuel_row.visible = not v.is_empty()
	if not v.is_empty():
		fuel_bar.max_value = float(v["maxFuel"])
		fuel_bar.value = float(v["fuel"])

	var m: Dictionary = Sim.get_active_milestone()
	milestone_panel.visible = not m.is_empty()
	if not m.is_empty():
		milestone_label.text = "HEDEF: %s\n%s" % [m["title"], m["hint"]]

	if touch_layer:
		var show_t: bool = DisplayServer.is_touchscreen_available() or bool(s.get("forceTouchControls", false))
		if touch_layer.has_method("set_touch_enabled"):
			touch_layer.call("set_touch_enabled", show_t)
		else:
			touch_layer.visible = show_t
	if _root_theme:
		_root_theme.default_font_size = 15 if bool(s.get("highContrastFont", false)) else 13

func _on_prompt_changed(text: String) -> void:
	prompt_panel.visible = text != ""
	prompt_label.text = text

func _on_race_banner_changed(text: String) -> void:
	race_panel.visible = text != ""
	race_label.text = text

func _show_toast(text: String, kind: String = "info") -> void:
	# Cap identical consecutive notifications to at most 3 times!
	if text == _last_toast_text:
		_toast_repeat_count += 1
		if _toast_repeat_count > 3:
			return
	else:
		_last_toast_text = text
		_toast_repeat_count = 1
	toast_label.text = text
	var col := Color("#f0be3c")
	if kind == "good" or kind == "success": col = Color("#3f9c4f")
	elif kind == "bad" or kind == "error": col = Color("#c93f32")
	elif kind == "warn": col = Color("#d98a26")
	toast_panel.add_theme_stylebox_override("panel", _stardew_box(PARCHMENT, col, 8, 8))
	toast_panel.visible = true
	_toast_timer = 4.2

func _open_modal(title: String, bg: Color = PARCHMENT, border: Color = WOOD_DARK) -> void:
	for ch in modal_body.get_children():
		ch.queue_free()
	modal_panel.add_theme_stylebox_override("panel", _stardew_box(bg, border, 8, 0))
	modal_title.text = title
	modal_title.add_theme_color_override("font_color", Color("#fff3d6"))
	modal_overlay.visible = true
	_set_paused(true)
	RetroAudio.click()

func _close_modal() -> void:
	modal_overlay.visible = false
	_set_paused(false)

func _add_row_card(title: String, subtitle: String, btn_text: String, cb: Callable, btn_disabled: bool = false, btn2_text: String = "", cb2: Callable = Callable(), icon_tex: Texture2D = null, icon_tint: Color = Color.WHITE) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _ui_9slice("panel_inset", 12, 10))
	modal_body.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	if icon_tex != null:
		var thumb_frame := PanelContainer.new()
		thumb_frame.custom_minimum_size = Vector2(64, 48)
		thumb_frame.add_theme_stylebox_override("panel", _stardew_box(Color("#d8c29d"), Color("#6b4125"), 6, 3))
		h.add_child(thumb_frame)
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.modulate = icon_tint
		tr.custom_minimum_size = Vector2(56, 40)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb_frame.add_child(tr)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var l1 := Label.new()
	l1.text = title
	l1.add_theme_font_size_override("font_size", 14)
	l1.add_theme_color_override("font_color", INK)
	v.add_child(l1)
	if subtitle != "":
		var l2 := Label.new()
		l2.text = subtitle
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", 12)
		l2.add_theme_color_override("font_color", Color("#5c4330"))
		v.add_child(l2)
	if btn_text != "":
		var b := Button.new()
		b.text = btn_text
		b.disabled = btn_disabled
		if not btn_disabled:
			b.add_theme_stylebox_override("normal", _ui_9slice("btn_green", 12, 6))
			b.add_theme_stylebox_override("hover", _ui_9slice("btn_green", 12, 6))
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.pressed.connect(cb)
		h.add_child(b)
	if btn2_text != "":
		var b2 := Button.new()
		b2.text = btn2_text
		b2.add_theme_stylebox_override("normal", _ui_9slice("btn_hover", 12, 6))
		b2.add_theme_stylebox_override("hover", _ui_9slice("btn_hover", 12, 6))
		b2.add_theme_color_override("font_color", INK)
		b2.pressed.connect(cb2)
		h.add_child(b2)

func _on_interact_action(action: String, data: Dictionary) -> void:
	match action:
		"open_map": _open_world_map()
		"sleep": Sim.sleep_and_advance_day(false)
		"cook", "fridge": _open_kitchen_modal()
		"heritage_car", "home_workbench": _open_heritage_modal()
		"shop_workbay": _open_workbay_modal()
		"shop_desk": _open_pricing_modal()
		"shop_customize": _open_shop_furniture_modal()
		"apprentice_board": _open_apprentice_modal()
		"used_car_market": _open_used_cars_modal()
		"market_shop", "gas_shop": _open_food_shop("market", "Koç Market & Pazar")
		"restaurant_menu": _open_food_shop("restaurant", "Ayşe Lokantası Menüsü")
		"parts_store": _open_parts_modal("instant", "Parçacı Tarık (Anında Teslim & Çıkma Alım)")
		"fuel_pump": Sim.refuel_active_vehicle()
		"rival_prices_hasan": _open_rival_prices("hasan", "Hasan Oto Fiyat Listesi")
		"rival_prices_simsek": _open_rival_prices("simsek", "Şimşek Servis Fiyat Listesi")
		"barber_shop": _open_barber_modal()
		"clothes_shop": _open_clothes_modal()
		"shoes_shop": _open_shoes_modal()
		"furniture_store", "appliances_store": _open_home_items_modal("store")
		"tuner_paint": _open_tuner_modal("paint", "Tuner Boya & Kaplama Atölyesi")
		"vinyl_studio": _open_vinyl_studio_modal()
		"tuner_body": _open_tuner_modal("body", "Kaporta & Bodykit Atölyesi")
		"tuner_neon": _open_tuner_modal("neon", "Neon & Ses Sistemi")
		"tuner_engine": _open_tuner_modal("engine", "Motor & Turbo Atölyesi")
		"dyno_bay": _open_underground_hub("dyno")
		"junk_dealer": _open_junk_dealer_modal()
		"business_slot": _open_business_modal(str(data.get("businessSlotId", "")))
		"salvage_scrap":
			if float(GameState.s["energy"]) < 10.0:
				GameState.notify("Hurda sökmek için en az 10 enerji gerekli! Yemek ye veya uyu.", "warn")
				return
			var node_id: String = str(data.get("id", ""))
			_pending_minigame_cb = func(_q): Sim.salvage_scrap_node(node_id)
			_set_paused(true)
			minigame.launch("bolts", "Hurdalık Paslı Civata Sökümü")

func _open_world_map() -> void:
	_open_modal("KoçVadisi Dünya Haritası — Bölge Seç & Hızlı Seyahat")
	var map_wrap := Control.new()
	map_wrap.custom_minimum_size = Vector2(740, 340)
	modal_body.add_child(map_wrap)

	var img := TextureRect.new()
	img.texture = Catalog.get_sprite("world_map")
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_SCALE
	map_wrap.add_child(img)

	var nr: Dictionary = GameState.s.get("nightRace", {})
	var race_scene: String = str(nr.get("scene", ""))
	var race_live: bool = float(GameState.s["timeMinutes"]) >= 21 * 60 and not bool(nr.get("completedTonight", false))

	for node in Catalog.WORLD_MAP_NODES:
		var nscene: String = str(node.get("scene", "home_yard"))
		var nname: String = str(node.get("name", nscene))
		var rx: float = float(node.get("rx", 0.5))
		var ry: float = float(node.get("ry", 0.5))
		var sx: float = float(node.get("spawnX", 14)) * 32.0
		var sy: float = float(node.get("spawnY", 14)) * 32.0
		var ncol := Color(str(node.get("color", "#4f9c54")))
		var is_here: bool = str(GameState.s["currentScene"]) == nscene

		var pin := Button.new()
		pin.text = ("★ " if is_here else "") + nname + (" 🏁" if (race_live and race_scene == nscene) else "")
		pin.tooltip_text = str(node.get("desc", ""))
		pin.position = Vector2(rx * 740.0 - 76.0, ry * 340.0 - 18.0)
		pin.custom_minimum_size = Vector2(152, 34)
		pin.add_theme_stylebox_override("normal", _stardew_box(ncol, Color("#fff5cc") if is_here else WOOD_DARK, 8, 4))
		pin.add_theme_stylebox_override("hover", _stardew_box(ncol.lightened(0.15), Color.WHITE, 8, 4))
		pin.add_theme_color_override("font_color", Color.WHITE)
		pin.add_theme_color_override("font_hover_color", Color.WHITE)
		pin.add_theme_font_size_override("font_size", 12)
		pin.pressed.connect(func():
			_close_modal()
			SceneRouter.go_to(nscene, Vector2(sx, sy), str(GameState.s.get("drivingVehicleUid", "")) != "")
			GameState.notify("%s bölgesine gidildi." % nname, "info")
		)
		map_wrap.add_child(pin)

	if not nr.is_empty():
		_add_row_card(
			"Gece Sokak Yarışı (21:00–02:00): %s" % str(nr.get("routeName", "")),
			"Bölge: %s | Giriş: %d TL | 1. Ödül: %d TL" % [Catalog.get_district_name(race_scene), int(nr.get("entryFee", 0)), int(nr.get("prizeMoney", 0))],
			"", Callable()
		)

func _open_phone_home() -> void:
	if modal_overlay.visible:
		modal_overlay.visible = false
	_set_paused(true)
	android_phone.open_phone("home")

func _veh_thumb_tex(cat: String, model_id: String, stage: int = -1) -> Texture2D:
	return Catalog.get_sprite(PixelArt.get_vehicle_sprite_name(cat, model_id, stage))

func _veh_tint(color_hex: String) -> Color:
	if color_hex == "": return Color.WHITE
	return Color.WHITE.lerp(Color(color_hex), 0.50)

func _make_swatch_tex(base_hex: String, stripe_hex: String = "") -> ImageTexture:
	var img := Image.create(48, 32, false, Image.FORMAT_RGBA8)
	var bc := Color(base_hex)
	img.fill(bc)
	# Gloss highlight top band
	for y in range(2, 7):
		for x in range(2, 46):
			img.set_pixel(x, y, bc.lightened(0.28))
	if stripe_hex != "":
		var sc := Color(stripe_hex)
		for y in range(11, 15):
			for x in range(2, 46): img.set_pixel(x, y, sc)
		for y in range(18, 22):
			for x in range(2, 46): img.set_pixel(x, y, sc)
	# Crisp dark frame
	for x in range(48):
		img.set_pixel(x, 0, Color("#24160c")); img.set_pixel(x, 31, Color("#24160c"))
	for y in range(32):
		img.set_pixel(0, y, Color("#24160c")); img.set_pixel(47, y, Color("#24160c"))
	return ImageTexture.create_from_image(img)

func _furniture_thumb(fid: String) -> Texture2D:
	var smap := {
		"desk_basic": "in_checkout", "desk_luxury": "in_checkout",
		"tool_cabinet": "f_cabinet", "pc_desktop": "in_tv", "laptop_pro": "in_tv",
		"shop_heater": "in_cooler", "coffee_corner": "home_espresso",
		"hydraulic_lift": "f_lift", "neon_sign": "in_poster"
	}
	return Catalog.get_sprite(str(smap.get(fid, "f_cabinet")))

func _open_my_cars_modal() -> void:
	_open_modal("Araçlarım, Tamir & İkinci El Al-Sat")
	for v in GameState.s["vehicles"]:
		var uid: String = v["uid"]
		var cond: int = int(v["condition"])
		var m: Dictionary = Catalog.CAR_MODEL_MAP.get(v["modelId"], {})
		var est_val: int = int(round(float(m.get("baseUsedPrice", 12000)) * (0.55 + float(cond) / 140.0) * float(GameState.s["carDemand"].get(v["category"], 1.0))))
		var sub := "Kondisyon: %%%d | Yakıt: %d/%d | Konum: %s | Tahmini Değer: %d TL" % [cond, int(v["fuel"]), int(v["maxFuel"]), Catalog.get_district_name(v["parkedScene"]), est_val]
		var vtex: Texture2D = _veh_thumb_tex(str(v["category"]), str(v["modelId"]), int(v.get("heritageStage", -1)))
		var pcol: String = str(v.get("tunerMods", {}).get("paintColor", v.get("color", "")))
		var vtint: Color = _veh_tint(pcol)
		if v.has("pendingOffer"):
			var off: Dictionary = v["pendingOffer"]
			_add_row_card("%s — TEKLİF VAR: %d TL (%s)" % [v["name"], int(off["amount"]), off["buyerName"]], off["message"], "Teklifi Kabul Et!", func():
				if Sim.accept_car_offer(uid): _open_my_cars_modal()
			, false, "", Callable(), vtex, vtint)
		else:
			_add_row_card(
				"%s %s" % [v["name"], "[İLANDA: %d TL]" % int(v["askingPrice"]) if bool(v.get("forSale", false)) else ""],
				sub,
				"Tamir Et" if cond < 99 else "Tam",
				func(): if Sim.repair_own_vehicle(uid): _open_my_cars_modal(),
				cond >= 99,
				"" if bool(v.get("isHeritage", false)) else ("İlandan Kaldır" if bool(v.get("forSale", false)) else "İlana Koy (%d TL)" % est_val),
				func(): Sim.toggle_car_for_sale(uid, est_val); _open_my_cars_modal(),
				vtex, vtint
			)

func _open_race_info_modal() -> void:
	var nr: Dictionary = GameState.s.get("nightRace", {})
	_open_modal("Gece Sokak Yarışları (21:00 – 02:00)")
	_add_row_card("Bu Geceki Rota: %s" % nr.get("routeName", "-"), "Bölge: %s | Giriş: %d TL | 1. Ödül: %d TL | Durum: %s" % [Catalog.get_district_name(nr.get("scene", "")), int(nr.get("entryFee", 0)), int(nr.get("prizeMoney", 0)), "Tamamlandı" if bool(nr.get("completedTonight", false)) else "21:00'de Başlar"], "Bölgeye Git", func(): _close_modal(); SceneRouter.fast_travel(nr["scene"]))

func _open_cargo_modal() -> void:
	_open_modal("Kargolarım & Yoldaki Parça Siparişleri")
	for ord in GameState.s.get("pendingOrders", []):
		_add_row_card("Yedek Parça: %dx %s" % [int(ord["qty"]), Catalog.PART_MAP[ord["partId"]]["name"]], "Varış: Gün %d, %s" % [int(ord["arrivalDay"]), GameState.format_time(float(ord["arrivalMinute"]))], "", Callable())
	for cb in GameState.s.get("cargoBoxes", []):
		if bool(cb["opened"]): continue
		var cid: String = cb["id"]
		_add_row_card("Kargo Kutusu: %s" % cb["name"], "Durum: %s" % ("Kapıda! Hemen açabilirsin." if bool(cb["delivered"]) else "Yolda (Gün %d)" % int(cb["arrivalDay"])), "Aç" if bool(cb["delivered"]) else "", func(): if Sim.open_cargo_box(cid): _open_cargo_modal())

func _open_quests_modal() -> void:
	_open_modal("Görevler & Sandbox Hedefleri")
	var flags: Dictionary = GameState.s.get("scenarioFlags", {})
	for m in Sim.MILESTONES:
		var done: bool = bool(flags.get("done_" + str(m["id"]), false))
		_add_row_card("%s %s" % [m["title"], "[TAMAMLANDI]" if done else ""], "%s | Ödül: +%d TL, +%d XP" % [m["hint"], int(m["rewardMoney"]), int(m["rewardXp"])], "", Callable())

func _open_settings_modal() -> void:
	_open_modal("Ayarlar, Ses & Telefon Teması")
	_add_row_card("Ses Efektleri (SFX)", "Durum: %s" % ("Kapalı" if RetroAudio.muted else "Açık"), "Aç / Kapat", func():
		RetroAudio.muted = not RetroAudio.muted
		GameState.s["soundMuted"] = RetroAudio.muted
		_open_settings_modal()
	)
	_add_row_card("Arka Plan Müziği (Chiptune)", "Durum: %s" % ("Kapalı" if RetroAudio.music_muted else "Açık"), "Aç / Kapat", func():
		RetroAudio.music_muted = not RetroAudio.music_muted
		GameState.s["musicMuted"] = RetroAudio.music_muted
		_open_settings_modal()
	)
	_add_row_card("Dokunmatik Mobil Kontroller (Android Yatay)", "Durum: %s" % ("Açık" if bool(GameState.s.get("forceTouchControls", false)) else "Kapalı"), "Aç / Kapat", func():
		GameState.s["forceTouchControls"] = not bool(GameState.s.get("forceTouchControls", false))
		GameState.state_changed.emit()
		_open_settings_modal()
	)
	_add_row_card("Erişilebilirlik: Ekran Sarsıntısını Azalt", "Durum: %s" % ("Açık" if bool(GameState.s.get("reducedShake", false)) else "Kapalı"), "Aç / Kapat", func():
		GameState.s["reducedShake"] = not bool(GameState.s.get("reducedShake", false))
		GameState.state_changed.emit()
		_open_settings_modal()
	)
	_add_row_card("Erişilebilirlik: Yüksek Okunabilirlik / Büyük Yazı", "Durum: %s" % ("Açık" if bool(GameState.s.get("highContrastFont", false)) else "Kapalı"), "Aç / Kapat", func():
		GameState.s["highContrastFont"] = not bool(GameState.s.get("highContrastFont", false))
		GameState.state_changed.emit()
		_open_settings_modal()
	)
	for th in [["blue", "Klasik Mavi"], ["amoled", "AMOLED Siyah"], ["gold", "Altın Patron"], ["tuner", "90s Neon Tuner"]]:
		var tid: String = th[0]
		_add_row_card("Telefon Teması: " + th[1], "", "Seç", func(): GameState.s["phoneTheme"] = tid; _open_phone_home())

func _open_workbay_modal() -> void:
	var mom: int = int(Sim.get_shop_momentum())
	_open_modal("Koç Oto Tamir — Müşteri Kuyruğu (Müşteri Akışı: %%%d)" % mom)
	var q: Array = GameState.s["shopQueue"]
	if q.is_empty():
		_add_row_card("Şu an bekleyen müşteri yok", "Dükkan açıkken (08:00–20:00) ününe ve fiyatlarına göre Ekonomik / Standart / VIP müşteriler gelir.", "", Callable())
		return
	for i in range(q.size()):
		var job: Dictionary = q[i]
		var job_id: String = str(job.get("id", ""))
		var sv: Dictionary = Catalog.SERVICE_MAP[job["serviceId"]]
		var req_str := ""
		for pid in sv["parts"].keys():
			req_str += "%s (%d/%d) " % [Catalog.PART_MAP[pid]["name"], int(GameState.s["parts"].get(pid, 0)), int(sv["parts"][pid])]
		var sid: String = str(job["serviceId"])
		var mg_mode := "torque"
		if sid in ["oil_change", "antifreeze"]: mg_mode = "oil"
		elif sid in ["battery_spark", "tune_chip"]: mg_mode = "wire"
		elif sid in ["timing_belt", "engine_overhaul"]: mg_mode = "spark"
		elif sid in ["tire_balance", "suspension"]: mg_mode = "balance"
		elif sid in ["filter_change", "tune_exhaust"]: mg_mode = "bolts"
		var tier_lbl: String = str(job.get("tierLabel", "Standart"))
		var pat: int = int(job.get("patience", 100.0))
		var check: Dictionary = Sim.can_start_player_job(job_id)
		var can_do: bool = bool(check["ok"])
		var car_n: String = str(job.get("carName", ""))
		var j_spr: String = Sim.get_job_car_sprite(job)
		var c_tex: Texture2D = Catalog.get_sprite(j_spr)
		var c_tint: Color = Color.WHITE if j_spr.begins_with("v_tuner_") else _veh_tint(str(job.get("carColor", "")))
		_add_row_card(
			"[%s] %s — %s (%s)" % [tier_lbl, job["customerName"], sv["name"], car_n],
			"Ücret: %d TL | Sabır: %%%d | Süre: %d dk | Enerji: %d | Parça: %s%s" % [int(job["quotedPrice"]), pat, int(sv["baseMinutes"]), int(sv["energyCost"]), req_str, ("" if can_do else ("\n⚠ " + str(check["reason"])))],
			"Tamir Et!" if can_do else "Eksik Var",
			func():
				var chk2: Dictionary = Sim.can_start_player_job(job_id)
				if not bool(chk2["ok"]):
					GameState.notify(str(chk2["reason"]), "warn")
					return
				_close_modal()
				_pending_minigame_cb = func(qual): Sim.complete_player_job_by_id(job_id, qual)
				_set_paused(true)
				minigame.launch(mg_mode, sv["name"]),
			not can_do, "", Callable(), c_tex, c_tint
		)

func _open_pricing_modal() -> void:
	_open_modal("Hizmet Fiyatlandırma & Dükkan Yönetimi")
	var is_open: bool = bool(GameState.s.get("shopOpen", true))
	_add_row_card("Dükkan Durumu: %s" % ("AÇIK (Müşteri Geliyor)" if is_open else "KAPALI"), "Kapalıyken yeni müşteri sıraya girmez.", "Kapat" if is_open else "Aç", func():
		GameState.s["shopOpen"] = not is_open
		GameState.state_changed.emit()
		_open_pricing_modal()
	)
	for sv in Catalog.SERVICES:
		var sid: String = sv["id"]
		var cur: int = int(GameState.s["servicePrices"].get(sid, sv["marketPrice"]))
		var h_p: int = int(GameState.s["rivalPrices"]["hasan"].get(sid, sv["marketPrice"]))
		var s_p: int = int(GameState.s["rivalPrices"]["simsek"].get(sid, sv["marketPrice"]))
		_add_row_card(
			"%s (Sv.%d) — Fiyatın: %d TL" % [sv["name"], int(sv["minLevel"]), cur],
			"Piyasa: %d TL | Hasan Oto: %d TL | Şimşek: %d TL" % [int(sv["marketPrice"]), h_p, s_p],
			"-50 TL", func(): GameState.s["servicePrices"][sid] = maxi(100, cur - 50); _open_pricing_modal(), false,
			"+50 TL", func(): GameState.s["servicePrices"][sid] = cur + 50; _open_pricing_modal()
		)

func _open_parts_modal(mode: String, title: String) -> void:
	_open_modal(title)
	var has_app: bool = GameState.s.get("apprentices", []).size() > 0
	for p in Catalog.PARTS:
		var pid: String = p["id"]
		var have: int = int(GameState.s["parts"].get(pid, 0))
		_add_row_card(
			"%s (Stok: %d)" % [p["name"], have],
			"Fiyat: %d TL | Kategori: %s" % [int(p["basePrice"]), p["category"]],
			"1 Adet Al (%d TL)" % int(p["basePrice"]),
			func(): if Sim.order_part(pid, 1, mode): _open_parts_modal(mode, title), false,
			"Çırak Gönder (15dk)" if (mode == "online" and has_app) else "",
			func(): if Sim.order_part(pid, 1, "apprentice"): _open_parts_modal(mode, title)
		)
	if mode == "instant" and not GameState.s.get("usedParts", []).is_empty():
		for up in GameState.s["usedParts"]:
			var uid: String = up["uid"]
			var pn: String = Catalog.PART_MAP[up["partId"]]["name"]
			_add_row_card("Çıkma Sat: %s (%%%d)" % [pn, int(up["condition"])], "Parçacı Tarık çıkma parçaları iyi fiyata alır!", "Sat", func(): if Sim.sell_used_part(uid, 0.50): _open_parts_modal(mode, title))

func _open_heritage_modal() -> void:
	var dogan: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
	var st: int = int(dogan.get("heritageStage", 0))
	_open_modal("Dede Mirası 1994 Tofaş Doğan SLX (Aşama %d/6)" % st)
	var dtex: Texture2D = _veh_thumb_tex("classic", "dogan_slx", st)
	_add_row_card("1994 Tofaş Doğan SLX — Güncel Durum", "Restorasyon Aşaması: %d/6 | Kondisyon: %%%d | %s" % [st, int(dogan.get("condition", 12)), "Sürülebilir!" if st >= 5 else "Aşama 5 tamamlanınca yola çıkar!"], "", Callable(), false, "", Callable(), dtex)
	for hs in Catalog.HERITAGE_STAGES:
		var hst: int = int(hs["stage"])
		var done: bool = hst <= st
		var is_next: bool = hst == st + 1
		var req := ""
		for pid in hs["parts"].keys():
			req += "%s (%d/%d) " % [Catalog.PART_MAP[pid]["name"], int(GameState.s["parts"].get(pid, 0)), int(hs["parts"][pid])]
		_add_row_card("%s %s" % [hs["title"], "[TAMAMLANDI]" if done else ""], "Sv.%d | Enerji: %d | Parçalar: %s" % [int(hs["minLevel"]), int(hs["energyCost"]), req], "Restore Et!" if is_next else ("Bitti" if done else "Kilitli"), func(): if Sim.restore_heritage_next_stage(): _open_heritage_modal(), not is_next)

func _open_kitchen_modal() -> void:
	_open_modal("Ev Mutfağı — Yemek Pişir")
	for f in Catalog.FOODS:
		if f["source"] != "recipe": continue
		var fid: String = f["id"]
		var ings := ""
		for iid in f["ingredients"].keys():
			ings += "%s (%d/%d) " % [Catalog.FOOD_MAP[iid]["name"], int(GameState.s["pantry"].get(iid, 0)), int(f["ingredients"][iid])]
		_add_row_card("%s (+%d Enerji, +%d Tokluk)" % [f["name"], int(f["energy"]), int(f["hunger"])], "Cihaz: %s | Malzemeler: %s" % [str(f.get("appliance", "stove")), ings], "Pişir & Ye", func(): if Sim.cook_recipe(fid): _open_kitchen_modal())

func _open_food_shop(src: String, title: String) -> void:
	_open_modal(title)
	for f in Catalog.FOODS:
		if f["source"] != src: continue
		var fid: String = f["id"]
		_add_row_card("%s — %d TL" % [f["name"], int(f["price"])], "%s (+%d Enerji, +%d Tokluk)" % [f["description"], int(f["energy"]), int(f["hunger"])], "Satın Al", func(): Sim.buy_food(fid))

func _open_shop_furniture_modal() -> void:
	_open_modal("Dükkan Ekipmanları & Yükseltmeler")
	for fu in Catalog.FURNITURE:
		var fid: String = fu["id"]
		var owned: bool = GameState.s["ownedFurniture"].has(fid)
		_add_row_card("%s (Sv.%d) — %d TL" % [fu["name"], int(fu["minLevel"]), int(fu["price"])], fu["description"], "Kurulu" if owned else "Satın Al", func(): if Sim.buy_furniture(fid, "store"): _open_shop_furniture_modal(), owned, "", Callable(), _furniture_thumb(fid))

func _open_home_items_modal(source: String = "store") -> void:
	_open_modal("EvModa — Mobilya & Beyaz Eşya (%s)" % ("Online 2 Gün Kargo" if source == "online" else "Mağaza"))
	for hi in Catalog.HOME_ITEMS:
		var hid: String = hi["id"]
		var owned: bool = GameState.s["ownedHomeItems"].has(hid)
		_add_row_card("%s — %d TL" % [hi["name"], int(hi["price"])], hi["description"], "Sahipsin" if owned else "Satın Al", func(): if Sim.buy_home_item(hid, source): _open_home_items_modal(source), owned, "", Callable(), Catalog.get_sprite(hid))

func _open_apprentice_modal() -> void:
	_open_modal("Sanayiİlan — Çırak Ekibi & İşe Alım")
	var hired: Array = GameState.s.get("apprentices", [])
	if not hired.is_empty():
		for ha in hired:
			var htex: Texture2D = PixelArt.get_character_texture({"shirt": str(ha.get("shirtColor", "#3b6ea5")), "hair": str(ha.get("hairColor", "#2d241e")), "pants": "#26303d", "skin": "#ecc39e", "dir": "s", "frame": 0, "moving": false})
			_add_row_card("[ÇALIŞIYOR] %s — Sv.%d" % [ha["name"], int(ha.get("level", 1))], "Moral: %%%d | Günlük Ücret: %d TL | Zeka:%d Zanaat:%d Hız:%d" % [int(ha.get("morale", 90)), int(ha["dailyWage"]), int(ha["intelligence"]), int(ha["craft"]), int(ha["speed"])], "Ekipte", Callable(), true, "", Callable(), htex)
	for tpl in Catalog.APPRENTICE_POOL:
		var aid: String = tpl["id"]
		var already := false
		for ha in hired:
			if str(ha["id"]) == aid: already = true; break
		if already: continue
		var atex: Texture2D = PixelArt.get_character_texture({"shirt": str(tpl.get("shirtColor", "#3b6ea5")), "hair": str(tpl.get("hairColor", "#2d241e")), "pants": "#26303d", "skin": "#ecc39e", "dir": "s", "frame": 0, "moving": false})
		_add_row_card("%s — İşe Alım: %d TL (Günlük: %d TL)" % [tpl["name"], int(tpl["hireFee"]), int(tpl["dailyWage"])], "%s | Zeka:%d Zanaat:%d Hız:%d" % [tpl["bio"], int(tpl["intelligence"]), int(tpl["craft"]), int(tpl["speed"])], "İşe Al", func(): if Sim.hire_apprentice(aid): _open_apprentice_modal(), false, "", Callable(), atex)

func _open_otonet_modal() -> void:
	_open_modal("OtoNet — Sıfır Araçlar & 90s/2000s Tuner Efsaneleri")
	for m in Catalog.CAR_MODELS:
		var mid: String = m["id"]
		var cols: Array = m.get("colors", ["#ffffff"])
		var c0: String = str(cols[0]) if not cols.is_empty() else ""
		var c1: String = str(cols[1]) if cols.size() > 1 else c0
		var vtex: Texture2D = _veh_thumb_tex(str(m["category"]), mid, -1)
		_add_row_card(
			"%s — %d TL" % [m["name"], int(m["newPrice"])],
			"%s | Hız: %d | Kategori: %s | (%d Renk Seçeneği)" % [m["description"], int(m["maxSpeed"]), m["category"], cols.size()],
			"Satın Al", func(): Sim.buy_car_new(mid, c0),
			false,
			"Farklı Renk Al" if cols.size() > 1 else "",
			func(): Sim.buy_car_new(mid, c1),
			vtex, _veh_tint(c0)
		)

func _open_used_cars_modal() -> void:
	_open_modal("Sanayi İkinci El Oto Pazarı")
	for l in GameState.s["usedMarket"]:
		var lid: String = l["id"]
		var m: Dictionary = Catalog.CAR_MODEL_MAP.get(l["modelId"], {})
		var vtex: Texture2D = _veh_thumb_tex(str(m.get("category", "sedan")), str(l["modelId"]), -1)
		_add_row_card("%s (%%%d Kondisyon) — %d TL" % [l["name"], int(l["condition"]), int(l["price"])], "%d km | %s" % [int(l["km"]), l["sellerNote"]], "Satın Al", func(): if Sim.buy_used_car(lid): _open_used_cars_modal(), false, "", Callable(), vtex, _veh_tint(str(l.get("color", ""))))

func _open_market_demand_modal() -> void:
	_open_modal("KoçVadisi Araç Piyasası & Talep")
	for cat in GameState.s["carDemand"].keys():
		var mult: float = float(GameState.s["carDemand"][cat])
		var lbl: String = str(Catalog.CAR_CATEGORY_LABELS.get(cat, cat))
		var status := "PATLAMA!" if mult >= 1.25 else ("Düşük" if mult <= 0.8 else "Normal")
		_add_row_card("%s: x%.2f (%s)" % [lbl, mult, status], "Talep katsayısı 2 günde bir ve mevsime göre değişir.", "", Callable())

func _open_business_modal(focus_slot_id: String) -> void:
	_open_modal("Kiralık / Satılık Ticari İşletmeler & Konum Uyumu")
	for slot in GameState.s["businesses"]:
		if focus_slot_id != "" and slot["id"] != focus_slot_id: continue
		var sid: String = slot["id"]
		var st: String = str(slot["status"])
		var dist: String = str(slot["district"])
		_add_row_card("%s (%s) — Durum: %s" % [slot["name"], Catalog.get_district_name(dist), st], "Günlük Kira: %d TL | Satın Alma: %d TL" % [int(slot["dailyRent"]), int(slot["buyPrice"])], "", Callable())
		if st == "vacant":
			for bt in Catalog.BUSINESS_TYPE_INFO.keys():
				var bi: Dictionary = Catalog.BUSINESS_TYPE_INFO[bt]
				var syn: float = float(bi["synergy"].get(dist, 1.0))
				var syn_txt := "MÜKEMMEL UYUM (x%.2f)" % syn if syn >= 1.2 else ("DÜŞÜK UYUM (x%.2f)" % syn if syn <= 0.6 else "Orta Uyum (x%.2f)" % syn)
				var btype: String = bt
				_add_row_card("  -> %s | %s" % [bi["name"], syn_txt], "Kurulum: %d TL | %s" % [int(bi["setupCost"]), bi["desc"]], "Kirala", func(): if Sim.rent_or_buy_business(sid, btype, false): _open_business_modal(focus_slot_id), false, "Satın Al", func(): if Sim.rent_or_buy_business(sid, btype, true): _open_business_modal(focus_slot_id))

func _open_vinyl_studio_modal(veh_uid: String = "") -> void:
	var vehicles: Array = GameState.s.get("vehicles", [])
	if vehicles.is_empty():
		GameState.notify("Vinil tasarlamak için önce bir araca sahip olmalısın!", "warn")
		return
	var v: Dictionary = GameState.get_vehicle(veh_uid) if veh_uid != "" else GameState.get_active_vehicle()
	if v.is_empty(): v = vehicles[0]
	_open_modal("Katmanlı Vinil & Kaplama Stüdyosu — %s" % str(v["name"]))
	if vehicles.size() > 1:
		var vrow := HBoxContainer.new()
		vrow.add_theme_constant_override("separation", 6)
		modal_body.add_child(vrow)
		for veh in vehicles:
			var uid: String = str(veh["uid"])
			var vb := Button.new()
			vb.text = ("★ " if uid == str(v["uid"]) else "") + str(veh["name"])
			vb.pressed.connect(func(): _open_vinyl_studio_modal(uid))
			vrow.add_child(vb)
	var studio := VinylStudioWidget.new()
	studio.custom_minimum_size = Vector2(760, 440)
	modal_body.add_child(studio)
	studio.setup(v)

func _open_tuner_modal(kind: String, title: String, veh_uid: String = "") -> void:
	var vehicles: Array = GameState.s.get("vehicles", [])
	if vehicles.is_empty(): return
	var v: Dictionary = GameState.get_vehicle(veh_uid) if veh_uid != "" else GameState.get_active_vehicle()
	if v.is_empty(): v = vehicles[0]
	_open_modal("%s — %s" % [title, str(v["name"])])
	if vehicles.size() > 1:
		var vrow := HBoxContainer.new()
		vrow.add_theme_constant_override("separation", 6)
		modal_body.add_child(vrow)
		for veh in vehicles:
			var uid: String = str(veh["uid"])
			var vb := Button.new()
			vb.text = ("★ " if uid == str(v["uid"]) else "") + str(veh["name"])
			vb.pressed.connect(func(): _open_tuner_modal(kind, title, uid))
			vrow.add_child(vb)
	if kind == "paint":
		var vtex: Texture2D = _veh_thumb_tex(str(v["category"]), str(v["modelId"]), int(v.get("heritageStage", -1)))
		var pcol: String = str(v.get("tunerMods", {}).get("paintColor", v.get("color", "")))
		_add_row_card(
			"Katmanlı Vinil & Özel Kaplama Stüdyosu",
			"Aracının üzerine katman katman şerit, alev, tribal, yıldız, karbon kaput tasarla (konum, ölçek, açı, renk)!",
			"Vinil Stüdyosunu Aç!",
			func(): _open_vinyl_studio_modal(str(v["uid"])),
			false, "", Callable(), vtex, _veh_tint(pcol)
		)
	var list: Array = Catalog.TUNER_PAINT_CATALOG if kind == "paint" else (Catalog.TUNER_BODY_CATALOG if kind == "body" else (Catalog.TUNER_NEON_CATALOG if kind == "neon" else Catalog.TUNER_ENGINE_CATALOG))
	for item in list:
		var itex: Texture2D = null
		if kind == "paint":
			itex = _make_swatch_tex(str(item["color"]), str(item.get("stripe", "")) if item.get("stripe", null) != null else "")
		elif kind == "neon" and str(item.get("key", "")) == "underglow":
			itex = _make_swatch_tex(str(item["value"]))
		_add_row_card("%s — %d TL" % [item["name"], int(item["price"])], "%s (Araç: %s)" % [item["desc"], v["name"]], "Uygula", func():
			if int(GameState.s["money"]) < int(item["price"]): GameState.notify("Yetersiz bakiye!", "bad"); return
			GameState.s["money"] = int(GameState.s["money"]) - int(item["price"])
			if not v.has("tunerMods"): v["tunerMods"] = {}
			if kind == "paint":
				v["tunerMods"]["paintColor"] = item["color"]
				v["tunerMods"]["stripeColor"] = item.get("stripe", null)
				v["color"] = item["color"]
			elif kind == "neon": v["tunerMods"][item["key"]] = item["value"]
			elif kind == "body": v["tunerMods"][item["key"]] = item["value"]
			elif kind == "engine":
				v["tunerMods"][item["key"]] = true
				v["maxSpeed"] = float(v["maxSpeed"]) + float(item.get("speed", 0))
				v["accel"] = float(v["accel"]) + float(item.get("accel", 0))
			RetroAudio.wrench()
			GameState.save_game()
			GameState.notify("%s aracına uygulandı!" % item["name"], "good")
			GameState.state_changed.emit()
			_open_tuner_modal(kind, title, str(v["uid"]))
		, false, "", Callable(), itex)

func _open_barber_modal() -> void:
	_open_modal("Berber Salih — Saç, Renk & Sakal")
	for hs in Catalog.BARBER_HAIR_STYLES:
		_add_row_card("Saç: %s — %d TL" % [hs["name"], int(hs["price"])], "", "Uygula", func():
			if int(GameState.s["money"]) >= int(hs["price"]):
				GameState.s["money"] = int(GameState.s["money"]) - int(hs["price"])
				GameState.s["appearance"]["hairStyle"] = hs["id"]
				GameState.s["appearance"]["hatStyle"] = "none"
				RetroAudio.cash(); GameState.notify("Yeni saç stilin harika oldu!", "good"); GameState.state_changed.emit()
		)
	for bd in Catalog.BARBER_BEARD_STYLES:
		_add_row_card("Sakal: %s — %d TL" % [bd["name"], int(bd["price"])], "", "Uygula", func():
			if int(GameState.s["money"]) >= int(bd["price"]):
				GameState.s["money"] = int(GameState.s["money"]) - int(bd["price"])
				GameState.s["appearance"]["beardStyle"] = bd["id"]
				RetroAudio.cash(); GameState.notify("Sakal tıraşın tamam!", "good"); GameState.state_changed.emit()
		)
	for hc in Catalog.BARBER_HAIR_COLORS:
		_add_row_card("Saç Rengi: %s — 140 TL" % hc["name"], "Anında saç rengin boyanır.", "Boya", func():
			if int(GameState.s["money"]) >= 140:
				GameState.s["money"] = int(GameState.s["money"]) - 140
				GameState.s["appearance"]["hairColor"] = hc["color"]
				RetroAudio.cash(); GameState.notify("Saç rengin %s oldu!" % hc["name"], "good"); GameState.state_changed.emit()
		)

func _open_clothes_modal() -> void:
	_open_modal("Kıyafet Butiği")
	for cl in Catalog.CLOTHES_CATALOG:
		_add_row_card("%s — %d TL" % [cl["name"], int(cl["price"])], cl["desc"], "Giy / Al", func():
			if int(GameState.s["money"]) >= int(cl["price"]):
				GameState.s["money"] = int(GameState.s["money"]) - int(cl["price"])
				GameState.s["appearance"]["shirtColor"] = cl["shirt"]
				GameState.s["appearance"]["pantsColor"] = cl["pants"]
				GameState.s["appearance"]["hatStyle"] = cl["hat"]
				RetroAudio.cash(); GameState.notify("%s giyildi!" % cl["name"], "good"); GameState.state_changed.emit()
		)

func _open_shoes_modal() -> void:
	_open_modal("Ayakkabı Dükkanı")
	for sh in Catalog.SHOES_CATALOG:
		_add_row_card("%s — %d TL" % [sh["name"], int(sh["price"])], sh["desc"], "Giy / Al", func():
			if int(GameState.s["money"]) >= int(sh["price"]):
				GameState.s["money"] = int(GameState.s["money"]) - int(sh["price"])
				GameState.s["appearance"]["shoeColor"] = sh["color"]
				GameState.s["appearance"]["walkSpeedBonus"] = int(sh["speedBonus"])
				RetroAudio.cash(); GameState.notify("%s giyildi! Yürüme hızı +%d" % [sh["name"], int(sh["speedBonus"])], "good"); GameState.state_changed.emit()
		)

func _open_junk_dealer_modal() -> void:
	_open_modal("Hurdacı Rıza — Çıkma Parça Alım & Satım")
	for up in GameState.s.get("usedParts", []):
		var uid: String = up["uid"]
		var pn: String = Catalog.PART_MAP[up["partId"]]["name"]
		_add_row_card("Çantandan Sat: %s (%%%d)" % [pn, int(up["condition"])], "Hurdacı Rıza nakit alır.", "Sat", func(): if Sim.sell_used_part(uid, 0.42): _open_junk_dealer_modal())
	for item in GameState.s.get("junkDealerStock", []):
		var p: Dictionary = Catalog.PART_MAP[item["partId"]]
		_add_row_card("Satın Al: %s (%%%d) — %d TL" % [p["name"], int(item["condition"]), int(item["price"])], "", "Al", func():
			if int(GameState.s["money"]) >= int(item["price"]):
				GameState.s["money"] = int(GameState.s["money"]) - int(item["price"])
				GameState.s["parts"][item["partId"]] = int(GameState.s["parts"].get(item["partId"], 0)) + 1
				RetroAudio.cash(); GameState.notify("%s alındı!" % p["name"], "good"); GameState.state_changed.emit()
		)

func _open_rival_prices(key: String, title: String) -> void:
	_open_modal(title)
	var rp: Dictionary = GameState.s["rivalPrices"][key]
	for sv in Catalog.SERVICES:
		var sid: String = sv["id"]
		_add_row_card("%s: %d TL" % [sv["name"], int(rp.get(sid, sv["marketPrice"]))], "Senin fiyatın: %d TL" % int(GameState.s["servicePrices"].get(sid, sv["marketPrice"])), "", Callable())

func _open_npc_modal(npc: Dictionary) -> void:
	if modal_overlay.visible:
		modal_overlay.visible = false
	_set_paused(true)
	RetroAudio.click()
	dialogue_box.open_npc(npc, "chat")

func _open_underground_hub(tab: String = "dyno") -> void:
	var v: Dictionary = GameState.get_active_vehicle()
	if v.is_empty() and not GameState.s["vehicles"].is_empty():
		v = GameState.s["vehicles"][0]
	var stars: float = Underground.calc_visual_rating(v)
	var respect: int = Underground.get_respect()
	_open_modal("Underground Hub — Saygı: %d | Görsel: %.1f★ (%s)" % [respect, stars, v.get("name", "-")])

	# Tabs row
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	modal_body.add_child(tabs)
	for tp in [["dyno", "SLRR Motor & Dyno"], ["mag", "NFSU2 Görsel & Dergi (%.1f★)" % stars], ["crews", "Juiced Çeteler & Ruhsatına"]]:
		var tb := Button.new()
		tb.text = tp[1]
		var tid: String = tp[0]
		if tid == tab:
			tb.add_theme_stylebox_override("normal", _stardew_box(Color("#4c9c56"), Color("#1f4d25"), 6, 6))
			tb.add_theme_color_override("font_color", Color.WHITE)
		tb.pressed.connect(func(): _open_underground_hub(tid))
		tabs.add_child(tb)

	if tab == "dyno":
		var tun: Dictionary = Underground.ensure_tuning(v)
		var stats: Dictionary = Underground.calc_dyno(v)
		var graph := DynoGraphWidget.new()
		graph.custom_minimum_size = Vector2(720, 145)
		graph.peak_hp = float(stats["hp"])
		graph.peak_nm = float(stats["torque"])
		modal_body.add_child(graph)

		_add_row_card(
			"Dyno Ölçümü: %d HP | %d Nm | 0-100: %.1fs | Max: %d km/h" % [int(stats["hp"]), int(stats["torque"]), float(stats["zeroTo100"]), int(stats["topKmh"])],
			"Turbo Basıncı: %.0f PSI | ECU Haritası: x%.2f | Dişli Oranı: %.2f" % [float(tun["boostPsi"]), float(tun["ecuMap"]), float(tun["gearRatio"])],
			"DYNO TESTİ BAŞLAT!",
			func():
				var st2 := Underground.calc_dyno(v)
				graph.run_test(float(st2["hp"]), float(st2["torque"]))
				if world_stage: world_stage.trigger_dyno_animation()
		)
		_add_row_card("Turbo Basıncı (Boost PSI: %.0f)" % float(tun["boostPsi"]), "Daha yüksek PSI = daha fazla beygir gücü!", "-2 PSI", func(): tun["boostPsi"] = maxf(0.0, float(tun["boostPsi"]) - 2.0); _open_underground_hub("dyno"), false, "+2 PSI", func(): tun["boostPsi"] = minf(24.0, float(tun["boostPsi"]) + 2.0); _open_underground_hub("dyno"))
		_add_row_card("ECU Yakıt/Avans Haritası (x%.2f)" % float(tun["ecuMap"]), "Agresif harita motor gücünü artırır.", "-0.05", func(): tun["ecuMap"] = maxf(0.90, float(tun["ecuMap"]) - 0.05); _open_underground_hub("dyno"), false, "+0.05", func(): tun["ecuMap"] = minf(1.25, float(tun["ecuMap"]) + 0.05); _open_underground_hub("dyno"))
		_add_row_card("Şanzıman Son Dişli (%.2f)" % float(tun["gearRatio"]), "Düşük oran = Yüksek son hız | Yüksek oran = Çabuk kalkış", "Uzun (-0.05)", func(): tun["gearRatio"] = maxf(0.85, float(tun["gearRatio"]) - 0.05); _open_underground_hub("dyno"), false, "Kısa (+0.05)", func(): tun["gearRatio"] = minf(1.20, float(tun["gearRatio"]) + 0.05); _open_underground_hub("dyno"))

		for sp in Underground.SLRR_PARTS:
			var pid: String = sp["id"]
			var installed: bool = tun.get("parts", []).has(pid)
			_add_row_card("%s (+%d HP) — %d TL" % [sp["name"], int(sp["hp"]), int(sp["price"])], sp["desc"], "Takılı" if installed else "Satın Al & Tak", func(): if Underground.install_slrr_part(v, pid): _open_underground_hub("dyno"), installed)

	elif tab == "mag":
		_add_row_card("Aktif Araç Görsel Puanı: %.1f★ / 10.0★" % stars, "Sanayi'deki 4 Tuner Atölyesinden (Boya, Bodykit, Neon, Motor) parça ekleyerek yıldız puanını yükselt!", "", Callable())
		var flags: Dictionary = GameState.s["scenarioFlags"]
		for mag in Underground.MAGAZINES:
			var mid: String = mag["id"]
			var done: bool = bool(flags.get("done_" + mid, false))
			_add_row_card("%s (Min %.1f★) %s" % [mag["title"], float(mag["min_stars"]), "[ÇEKİLDİ]" if done else ""], "%s | Ödül: +%d TL, +%d Saygı" % [mag["desc"], int(mag["reward_money"]), int(mag["reward_respect"])], "Çekildi" if done else "Kapak Çek!", func(): if Underground.shoot_magazine_cover(mid, v): _open_underground_hub("mag"), done)

	elif tab == "crews":
		_add_row_card("Sokak Saygınlığın (Respect): %d" % respect, "Çeteleri yenerek ve dergi kapağı çekerek saygı kazan. Yeterli saygıda RUHSATINA (Pink Slip) yarış açılır!", "", Callable())
		for c in Underground.CREWS:
			var locked: bool = respect < int(c["min_respect"])
			var can_ps: bool = respect >= int(c["pink_slip_respect"])
			var bet: int = int(c["bet_min"])
			var crew_ref: Dictionary = c
			var btex: Texture2D = _veh_thumb_tex("tuner", str(c["car_model"]), -1)
			_add_row_card(
				"%s — Patron: %s" % [c["name"], c["boss"]],
				"%s | Min Saygı: %d | Ruhsatına: %d Saygı" % [c["desc"], int(c["min_respect"]), int(c["pink_slip_respect"])],
				"Kilitli" if locked else "Bahis (%d TL)" % bet,
				func(): _close_modal(); if world_stage: world_stage.start_crew_race(crew_ref, bet, false),
				locked,
				"RUHSATINA YARIŞ!" if can_ps else "",
				func(): _close_modal(); if world_stage: world_stage.start_crew_race(crew_ref, 0, true),
				btex, _veh_tint(str(c.get("color", "")))
			)

func _open_daily_report(rep: Dictionary) -> void:
	_open_modal("Gün Sonu Raporu — Yıl %d %s Gün %d" % [int(rep["year"]), Catalog.SEASON_INFO[rep["season"]]["name"], int(rep["day"])])
	_add_row_card("Tamir Gelirleri: +%d TL (%d iş)" % [int(rep["incomeJobs"]), int(rep["jobsCompleted"])], "", "", Callable())
	_add_row_card("Araç/Parça Satışı: +%d TL | Yarış: +%d TL" % [int(rep["incomeSales"]), int(rep["incomeRaces"])], "", "", Callable())
	_add_row_card("İşletme Gelirleri: %+d TL" % int(rep.get("incomeBusinesses", 0)), "", "", Callable())
	_add_row_card("Kira & Faturalar: -%d TL" % int(rep["expenseRent"]), "Çırak: -%d TL | Parça: -%d TL | Yemek/Yakıt: -%d TL" % [int(rep["expenseApprentices"]), int(rep["expenseParts"]), int(rep["expenseFoodFuel"])], "", Callable())
