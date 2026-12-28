extends CanvasLayer
class_name GameHUD
## Oyun arayüzü: göstergeler, menü pencereleri, harita, duraklatma ve giriş ekranı.
## Görünüm UiKit parçalarından kurulur, bütün metinler Loc üzerinden geçer.

@export var world_stage_path: NodePath

## Veride kimlik olarak duran değerlerin ekrandaki adları
const APPLIANCES := {"stove": "Ocak", "oven": "Fırın", "toaster": "Tost makinesi", "espresso": "Kahve makinesi"}
const PART_KINDS := {"maintenance": "Bakım", "mechanical": "Mekanik", "restoration": "Restorasyon", "tuning": "Modifiye"}
const SLOT_STATES := {"vacant": "Boş", "ai_open": "Kiracılı", "player_rented": "Kiraladın", "player_owned": "Senin"}

var world_stage: WorldStage
var minigame: RepairMinigame
var android_phone: AndroidPhoneUI
var dialogue_box: StardewDialogueBox
var minimap: CornerMinimap
var fade_rect: ColorRect
var atmosphere_rect: ColorRect
var _night_glow: Control
var touch_layer: TouchControls
var hints: WorldHints
var _root: Control       ## boyutu ayarlanan arayüz
var _back: Control       ## boyuttan etkilenmeyen katman: hava rengi, ışıklar, nesne üstü işaretler, dokunmatik

var title_overlay: ColorRect
var intro_player: IntroPlayer
var _intro_played: bool = false
var loc_label: Label
var quest_box: QuestBox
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
var race_hud: RaceHud
var _calm_hud: Array[Control] = []  ## Yarışta ve yürürken gizlenen kasaba göstergeleri
var _quick_row: HBoxContainer
var _side: VBoxContainer
var _arrange_btn: QuickButton
var _menu_btn: QuickButton
var _move_sec: float = 0.0          ## Dinamik arayüz: ne zamandır hareket halinde
var _calm_alpha: float = 1.0
var _racing_view: bool = false
var _abandon_btn: Button
var _calm_pause_btns: Array[Button] = []
var speedo_panel: Control
var speedo_widget: SpeedoWidget
var season_icon_rect: TextureRect
var clock_label: Label
var toast_panel: PanelContainer
var toast_label: Label
var _test_drive_bar: PanelContainer
var _arrange_bar: PanelContainer
var _faint_bar: PanelContainer
var _faint_lbl: Label
var _test_drive_lbl: Label
var _fuel_val_label: Label
var _toast_icon: TextureRect
var _title_career: HFlowContainer
var _title_left: VBoxContainer
var _title_board: PanelContainer
var _title_update_btn: Button = null
var _title_anim_t: float = -1.0
var _from_title: bool = false  ## Ayarlar giriş ekranından açıldı, kapanınca oraya dönülür
var _dark: bool = false        ## Açık pencere koyu (yarış/yeraltı) görünümde mi
var _auto_update_checked: bool = false
var _update_checking: bool = false
var _update_info: Dictionary = {}
var _upd_req: HTTPRequest = null
var _upd_bar: ProgressBar = null
var _upd_lbl: Label = null
var _upd_expected: int = 0
var _upd_pct: float = 0.0
var _upd_stage: String = ""
var _sleep_fade: float = 0.0
var _sleeping: bool = false
var _race_fading: bool = false
var _sleep_pending_report: Dictionary = {}

var modal_overlay: ColorRect
var story_scene: StoryScene
var modal_panel: PanelContainer
var modal_title: Label
var modal_body: VBoxContainer
var _modal_head: PanelContainer
var _modal_icon: TextureRect
var _modal_sub: Label
var _modal_money: Label
var _modal_scroll: ScrollContainer
var pause_overlay: ColorRect
var pad_nav: PadNav
var _back_btn: Button
var _nav: Array[Callable] = []       ## Geri düğmesinin gideceği yerler, son açılan sonda
var _toast_timer: float = 0.0
var _last_toast_text: String = ""
var _toast_repeat_count: int = 0
var _pending_minigame_cb: Callable
var _pending_diff_prompt: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Loc.setup()
	UiPrefs.setup()
	add_child(Binds.new())
	if world_stage_path != NodePath():
		world_stage = get_node(world_stage_path) as WorldStage
	_build_ui()

	GameState.state_changed.connect(_refresh_hud)
	GameState.time_changed.connect(func(_m): _refresh_hud())
	GameState.notification_pushed.connect(_show_toast)
	GameState.daily_report_ready.connect(_on_daily_report_ready)
	GameState.day_changed.connect(_on_day_changed_autosave)
	GameState.fainted.connect(_open_faint_report)
	RetroAudio.track_changed.connect(func(t): _show_toast(Loc.f("♪ Şimdi çalıyor: %s", [t]), "info"))
	SceneRouter.scene_loaded.connect(func(_s, _p): _refresh_hud())

	if world_stage:
		world_stage.hints_changed.connect(func(list): hints.show_hints(list))
		world_stage.race_offer_requested.connect(_open_race_info_modal)
		world_stage.race_finished.connect(_open_race_results)
		world_stage.tow_fade_requested.connect(_begin_tow_fade)
		world_stage.race_session.pit_called.connect(_on_pit_called)
		world_stage.interact_action_triggered.connect(_on_interact_action)
		world_stage.npc_talk_requested.connect(_open_npc_modal)
		world_stage.apprentice_talk_requested.connect(_open_apprentice_talk_modal)

	get_viewport().size_changed.connect(_fit_root)
	_refresh_hud()
	_set_paused(true)
	_auto_check_updates()
	if not _intro_played and intro_player:
		_intro_played = true
		_start_intro_playback()

func change_language(code: String) -> void:
	Loc.set_language(code)
	Catalog.clear_localized_sprites()
	_rebuild_ui()

## Dil ya da boyut değişince arayüz baştan kurulur, ayarlar penceresi açık kalır.
func _rebuild_ui() -> void:
	var was_title: bool = title_overlay.visible
	var back: bool = _from_title or was_title
	_root.queue_free(); _back.queue_free()
	_calm_hud.clear(); _calm_pause_btns.clear(); _racing_view = false
	_build_ui()
	title_overlay.visible = was_title
	_from_title = back
	_refresh_hud()
	_open_settings_modal()

func _process(delta: float) -> void:
	if story_scene.visible or _sleeping or _race_fading or (intro_player and intro_player.visible): toast_panel.visible = false   # bildirimler sahne/uyku/geçiş/jenerik bitince görünür
	elif _toast_timer > 0.0:
		toast_panel.visible = true
		_toast_timer -= delta
		if _toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false
	if fade_rect:
		var a: float = maxf(maxf(Juice.fade_alpha, _faint_dark()), _sleep_fade)
		fade_rect.color = Color(0.03, 0.02, 0.02, a) if _sleep_fade > 0.01 else Color(0.086, 0.058, 0.043, a)
		fade_rect.visible = a > 0.01
		fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP if (_sleeping or _race_fading) else Control.MOUSE_FILTER_IGNORE
	# Hangi pencere nasıl açılmış olursa olsun, açıkken saat akmaz ve ESC menüsünde tüm dünya donar
	if not GameState.time_paused and _window_open(): _set_paused(true)
	_sync_world_pause()
	_update_vitals()
	if atmosphere_rect and not GameState.s.is_empty():
		var sc: Dictionary = Catalog.get_scene(str(GameState.s.get("currentScene", "")))
		var is_ext: bool = bool(sc.get("isExterior", false))
		var tint := Color(0, 0, 0, 0)
		if is_ext:
			var is_desert: bool = str(sc.get("climate", "")) == "desert"
			var rain: float = 0.0 if is_desert else Weather.rain()
			tint = Daylight.atmosphere_tint(float(GameState.s.get("timeMinutes", 480.0)), rain, is_desert)
		atmosphere_rect.color = tint
		atmosphere_rect.visible = tint.a > 0.005
		_night_glow.visible = world_stage != null and world_stage.has_night_glow()
		if _night_glow.visible: _night_glow.queue_redraw()
	if world_stage and world_stage.player:
		world_stage.player.touch_vector = touch_layer.joy_vector if touch_layer.visible else Vector2.ZERO
	hints.visible = not GameState.time_paused and not Underground.is_racing()
	if Underground.is_racing() != _racing_view:
		_racing_view = not _racing_view
		for b in _calm_pause_btns: b.visible = not _racing_view
		_abandon_btn.visible = _racing_view
	_update_calm(delta)
	_tick_update_progress()
	_update_title_intro_anim(delta)
	_story_tick(delta)
	if _test_drive_bar:
		var td_on: bool = GameState.is_test_driving()
		_test_drive_bar.visible = td_on
		if td_on:
			var rem: int = maxi(0, int(ceil(GameState.test_drive_timer)))
			var vname: String = str(GameState.test_drive_vehicle.get("name", ""))
			_test_drive_lbl.text = Loc.f("TEST SÜRÜŞÜ • %d:%02d • %s  (%s Bitir)", [rem / 60, rem % 60, vname, Binds.word("toggle_vehicle")])
	if speedo_widget and world_stage and world_stage.player:
		var av := GameState.get_active_vehicle()
		var driving: bool = not av.is_empty() and not world_stage.is_tow_active()
		speedo_widget.visible = driving and world_stage.race_session.drag == null and not story_scene.visible
		if speedo_widget.visible:
			speedo_widget.speed_kmh = world_stage.player.current_speed_kmh
			speedo_widget.rpm = world_stage.player.gearbox.rpm
			speedo_widget.set_gear(world_stage.player.gearbox.label())
			speedo_widget.nos_active = world_stage.player.nos_active
			speedo_widget.nos_level = world_stage.player.nitro_level
			speedo_widget.has_nos = Underground.has_nitro(av)
			speedo_widget.is_drifting = world_stage.player.is_drifting
			speedo_widget.drift_score = int(world_stage.player.drift_score_chain)
			speedo_widget.fuel = float(av.get("fuel", 0.0))
			speedo_widget.max_fuel = float(av.get("maxFuel", 50.0))
			speedo_widget.odometer_km = GameState.ensure_vehicle_odometer(av)
			speedo_widget.digital_odo = GameState.is_digital_odometer(av)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if _sleeping or _race_fading or (world_stage and world_stage.is_tow_active()): return
	if intro_player and intro_player.visible: return
	if title_overlay and title_overlay.visible:
		if modal_overlay.visible and event.is_action_pressed("ui_cancel"): _go_back()
		return
	if minigame and minigame.visible: return
	if dialogue_box and dialogue_box.visible: return
	if story_scene and story_scene.visible: return
	if pause_overlay and pause_overlay.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			_toggle_pause_menu(false)
		return
	if android_phone and android_phone.visible:
		if event.is_action_pressed("open_phone"): android_phone.close_phone()
		elif event.is_action_pressed("ui_cancel"): android_phone.go_back()
		return
	if Underground.is_racing():
		if event.is_action_pressed("pause"): _toggle_pause_menu(true)
		return
	if event.is_action_pressed("open_map"):
		if modal_overlay.visible: _close_modal()
		else: _nav.clear(); _open_world_map()
	elif event.is_action_pressed("open_phone"):
		if modal_overlay.visible: _close_modal()
		_open_phone_home()
	elif event.is_action_pressed("open_bag"):
		if modal_overlay.visible: _close_modal()
		else: _nav.clear(); _open_inventory_modal()
	elif modal_overlay.visible:
		if event.is_action_pressed("ui_cancel"): _go_back()
	elif event.is_action_pressed("pause"): _toggle_pause_menu(true)

func _window_open() -> bool:
	return _sleeping or _race_fading or modal_overlay.visible or title_overlay.visible or pause_overlay.visible or android_phone.visible or minigame.visible or dialogue_box.visible or story_scene.visible or (intro_player != null and intro_player.visible)

## Bayılmaya yakın gözler kararır, sonra yeniden açılır; süre azaldıkça sıklaşır.
func _faint_dark() -> float:
	if GameState.s.is_empty() or not Vitals.is_fainting() or GameState.time_paused or Underground.is_racing(): return 0.0
	var k: float = 1.0 - Vitals.left() / Vitals.GRACE
	return (0.12 + 0.42 * k) * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * lerpf(2.2, 5.5, k)))

func _update_vitals() -> void:
	if GameState.s.is_empty(): return
	var beat: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.007)
	for q in [[energy_bar, energy_val_label, Vitals.energy_pct()], [hunger_bar, hunger_val_label, Vitals.hunger_pct()]]:
		var low: bool = q[2] <= Vitals.LOW
		q[0].modulate = Color.WHITE.lerp(Color("#ff6a55"), beat) if low else Color.WHITE
		q[1].modulate = q[0].modulate
	var on: bool = Vitals.is_fainting() and not GameState.time_paused and not Underground.is_racing()
	_faint_bar.visible = on
	if on: _faint_lbl.text = Loc.f("Açlıktan bayılacaksın: %d sn içinde bir şey ye!" if Vitals.energy_pct() > 0.0 else "Gözlerin kararıyor: %d sn içinde ye, iç ya da uyu!", [int(ceilf(Vitals.left()))])

## Dinamik arayüz: 3 saniye hareketten sonra göstergeler çekilir, durunca hemen döner.
func _update_calm(delta: float) -> void:
	var pl: PlayerController = world_stage.player if world_stage else null
	var moving: bool = pl != null and not GameState.time_paused and (pl.is_moving or pl.velocity.length() > 12.0)
	_move_sec = _move_sec + delta if moving else 0.0
	var telling: bool = story_scene.visible
	var arranging: bool = world_stage != null and world_stage.arrange_mode
	var hide_now: bool = _racing_view or telling or arranging or (UiPrefs.dynamic and _move_sec > 3.0)
	_calm_alpha = move_toward(_calm_alpha, 0.0 if hide_now else 1.0, delta * (4.0 if hide_now else 6.0))
	if _racing_view or telling or arranging: _calm_alpha = 0.0
	for c in _calm_hud:
		c.modulate.a = _calm_alpha
		c.visible = _calm_alpha > 0.02
	quest_box.modulate.a = maxf(_calm_alpha, 1.0 if quest_box.is_new() and not _racing_view and not telling and not arranging else 0.0)
	quest_box.shown = quest_box.modulate.a > 0.02
	# Araç kullanırken harita yön bulmak için kalır; düzenleme modunda tamamen gizlenir
	var driving: bool = str(GameState.s.get("drivingVehicleUid", "")) != ""
	minimap.modulate.a = 1.0 if _racing_view or driving else _calm_alpha
	if story_scene.visible or arranging: minimap.modulate.a = 0.0
	minimap.visible = minimap.modulate.a > 0.02
	if hints: hints.visible = not arranging
	if _arrange_bar: _arrange_bar.visible = arranging
	if UiPrefs.is_touch():
		minimap.offset_top = _side.offset_top + _side.size.y + 8.0; minimap.offset_bottom = minimap.offset_top + 128.0
	_arrange_btn.visible = world_stage != null and world_stage.can_arrange() and not arranging
	_menu_btn.visible = UiPrefs.is_touch() and not arranging

func _should_freeze_world() -> bool:
	if pause_overlay != null and pause_overlay.visible: return true
	var title_live: bool = title_overlay != null and title_overlay.visible
	var story_live: bool = story_scene != null and story_scene.visible
	var pit_live: bool = world_stage != null and world_stage.race_session != null and world_stage.race_session.pit != null and world_stage.race_session.pit.busy()
	var tow_live: bool = world_stage != null and world_stage.is_tow_active()
	return GameState.time_paused and not title_live and not story_live and not pit_live and not tow_live

func _sync_world_pause() -> void:
	var freeze: bool = _should_freeze_world()
	if world_stage:
		world_stage.paused = freeze
	# ESC menüsündeyken motor seviyesinde de duraklat: hiçbir NPC, trafik, yaya veya yarışçı kımıldamaz
	var hard_pause: bool = (pause_overlay != null and pause_overlay.visible) or (freeze and not _sleeping and not _race_fading)
	if get_tree() and get_tree().paused != hard_pause:
		get_tree().paused = hard_pause

func _set_paused(p: bool) -> void:
	GameState.time_paused = p
	if world_stage and world_stage.player:
		world_stage.player.input_blocked = p
	_sync_world_pause()

## Arayüz boyutu: kök küçültülüp büyütülür, pencereler ekrana sığacak kadar kalır.
func _fit_root() -> void:
	var view := size_of_view()
	_root.scale = Vector2.ONE * UiPrefs.scale
	_root.size = view / UiPrefs.scale
	android_phone.fit_height(_root.size.y)
	modal_panel.custom_minimum_size = Vector2(minf(900.0, _root.size.x - 24.0), minf(640.0, _root.size.y - 20.0))

func _full_rect() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return c

func _build_ui() -> void:
	_back = _full_rect()
	add_child(_back)
	var root := Control.new()
	_root = root
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UiKit.big_text = bool(GameState.s.get("highContrastFont", false))
	root.theme = UiKit.theme()
	add_child(root)

	# Gün batımı ve gece renk örtüsü
	atmosphere_rect = ColorRect.new()
	atmosphere_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmosphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atmosphere_rect.color = Color(0, 0, 0, 0)
	atmosphere_rect.visible = false
	_back.add_child(atmosphere_rect)

	# Işıklar karanlık örtüsünün üstünde, arayüzün altında durur
	_night_glow = Control.new()
	_night_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_night_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow_mat := CanvasItemMaterial.new()
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_night_glow.material = glow_mat
	_night_glow.visible = false
	_night_glow.draw.connect(func() -> void: world_stage.draw_night_glow(_night_glow))
	_back.add_child(_night_glow)

	hints = WorldHints.new()
	hints.stage = world_stage
	_back.add_child(hints)
	touch_layer = TouchControls.new()
	touch_layer.hints = hints; touch_layer.stage = world_stage
	touch_layer.edit_finished.connect(func(): _root.visible = true; _open_settings_modal())
	_back.add_child(touch_layer)

	_build_status(root)

	minimap = CornerMinimap.new()
	minimap.map_clicked.connect(func(): if not GameState.time_paused and not Underground.is_racing(): _open_world_map())
	# Dokunmatikte sağ alt köşe başparmağındır; harita kısayolların altına çıkar
	var touch: bool = UiPrefs.is_touch()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT if touch else Control.PRESET_BOTTOM_RIGHT)
	minimap.offset_left = -204; minimap.offset_right = -14; minimap.offset_top = 262.0 if touch else -144.0; minimap.offset_bottom = minimap.offset_top + 130.0
	root.add_child(minimap)

	race_hud = RaceHud.new()
	if world_stage: race_hud.session = world_stage.race_session
	root.add_child(race_hud)

	speedo_widget = SpeedoWidget.new()
	speedo_widget.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if touch else Control.PRESET_BOTTOM_LEFT)
	speedo_widget.offset_left = -120.0 if touch else 14.0; speedo_widget.offset_right = speedo_widget.offset_left + 240.0; speedo_widget.offset_top = -128; speedo_widget.offset_bottom = -12
	speedo_widget.visible = false
	root.add_child(speedo_widget)
	speedo_panel = speedo_widget

	_faint_bar = UiKit.panel("toast_bad", [14, 8])
	var fb := UiKit.row(10)
	_faint_bar.add_child(fb)
	fb.add_child(UiKit.icon("alert", 32))
	_faint_lbl = UiKit.label("", UiKit.F, UiKit.CREAM)
	fb.add_child(_faint_lbl)
	_faint_bar.visible = false
	_strip(root, false, 118).add_child(_faint_bar)

	_test_drive_bar = UiKit.panel("hud_dark", [14, 6])
	var td_row := UiKit.row(10)
	_test_drive_bar.add_child(td_row)
	td_row.add_child(UiKit.icon("car", 24))
	_test_drive_lbl = UiKit.label("", UiKit.F, Color("#ffd98a"))
	td_row.add_child(_test_drive_lbl)

	_arrange_bar = UiKit.panel("hud_dark", [12, 6])
	var ar_row := UiKit.row(10)
	_arrange_bar.add_child(ar_row)
	ar_row.add_child(UiKit.icon("sofa", 22))
	ar_row.add_child(UiKit.label("Yerleştirme Modu", UiKit.F, Color("#ffd98a")))
	var ar_exit := UiKit.button("Bitir", "red", func(): if world_stage and world_stage.arrange_mode: world_stage.toggle_arrange_mode())
	ar_row.add_child(ar_exit)
	_arrange_bar.visible = false
	_strip(root, false, 14).add_child(_arrange_bar)
	var td_end := UiKit.button("Bitir", "red", func(): GameState.end_test_drive("manual"))
	td_row.add_child(td_end)
	_test_drive_bar.visible = false
	_strip(root, false, 64).add_child(_test_drive_bar)

	toast_panel = UiKit.panel("toast_info")
	var trow := UiKit.row(14)
	toast_panel.add_child(trow)
	_toast_icon = UiKit.icon("help")
	trow.add_child(_toast_icon)
	toast_label = UiKit.label("")
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	trow.add_child(toast_label)
	toast_panel.visible = false
	_strip(root, false, 14).add_child(toast_panel)

	_build_modal(root)

	android_phone = AndroidPhoneUI.new()
	android_phone.closed.connect(func(): _set_paused(false))
	android_phone.open_map_requested.connect(_go.bind(_phone_back.bind("home"), _open_world_map))
	android_phone.open_underground_requested.connect(_go.bind(_phone_back.bind("home"), _open_underground_hub.bind("crews")))
	android_phone.open_settings_requested.connect(_go.bind(_phone_back.bind("home"), _open_settings_modal))
	android_phone.open_league_requested.connect(_go.bind(_phone_back.bind("race"), _open_league_modal))
	android_phone.tow_requested.connect(func(uid: String) -> void:
		_set_paused(false)
		if world_stage: world_stage.start_tow_rescue(uid)
		_sync_world_pause()
	)
	android_phone.open_track_requested.connect(_go.bind(_phone_back.bind("race"), _open_underground_hub.bind("track")))
	root.add_child(android_phone)

	dialogue_box = StardewDialogueBox.new()
	dialogue_box.closed.connect(func(): _set_paused(false))
	dialogue_box.rematch_requested.connect(func(): world_stage.start_story_race(true))
	root.add_child(dialogue_box)

	story_scene = StoryScene.new()
	story_scene.finished.connect(_on_story_finished)
	story_scene.speaker_changed.connect(func(who: String): world_stage.story_speaker = who)
	root.add_child(story_scene)

	_build_pause_menu(root)

	minigame = RepairMinigame.new()
	minigame.finished.connect(func(q):
		var was_repair: bool = not minigame.pit and not minigame.shift and minigame.mode != "fish"
		var sc: float = minigame.scene.score if minigame.scene != null else 1.0
		_set_paused(false)
		var cb: Callable = _pending_minigame_cb
		_pending_minigame_cb = Callable()
		if cb.is_valid():
			cb.call(q)
		if was_repair:
			var sug: Dictionary = Difficulty.record_repair(sc)
			if not sug.is_empty():
				if modal_overlay.visible: _pending_diff_prompt = sug
				else: _open_difficulty_prompt(sug)
	)
	root.add_child(minigame)

	_build_title_screen(root)
	root.move_child(modal_overlay, -1) ## Ayarlar giriş ekranından da açılabilsin

	intro_player = IntroPlayer.new()
	intro_player.logo_reveal_started.connect(_start_title_logo_slide)
	intro_player.finished.connect(_finish_title_logo_slide)
	root.add_child(intro_player)

	pad_nav = PadNav.new()
	pad_nav.game = minigame
	var ts := TouchScroll.new()
	ts.root_node = root
	root.add_child(ts)
	pad_nav.windows = func() -> Array: return [minigame, dialogue_box, story_scene, android_phone, pause_overlay, modal_overlay, title_overlay] if not intro_player.visible else []
	root.add_child(pad_nav)

	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.visible = false
	root.add_child(fade_rect)
	_fit_root()

func size_of_view() -> Vector2:
	return get_viewport().get_visible_rect().size

func _strip(root: Control, bottom: bool, margin: float) -> CenterContainer:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE)
	if bottom: c.offset_top = -margin - 44.0; c.offset_bottom = -margin
	else: c.offset_top = margin; c.offset_bottom = margin + 48.0
	root.add_child(c)
	return c

func _build_status(root: Control) -> void:
	# Sol üst: bölge levhası, altında görev kutusu
	var tl := UiKit.col(6)
	tl.position = Vector2(14, 14)
	root.add_child(tl)
	_calm_hud.append(tl)
	var plate := UiKit.panel("plate")
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tl.add_child(plate)
	loc_label = UiKit.label("", UiKit.F, UiKit.CREAM)
	plate.add_child(loc_label)

	quest_box = QuestBox.new()
	quest_box.position = Vector2(14, 60)
	root.add_child(quest_box)

	# Sağ üst: tarih, para ve ihtiyaçlar
	var side := UiKit.col(8)
	_side = side
	side.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.offset_left = -278; side.offset_top = 14; side.offset_right = -14; side.offset_bottom = 60
	root.add_child(side)
	_calm_hud.append(side)
	var tr := UiKit.panel("hud")
	side.add_child(tr)
	_build_quick(side)
	var v := UiKit.col(0)
	tr.add_child(v)

	var dt := UiKit.row(6)
	v.add_child(dt)
	season_icon_rect = UiKit.icon("spring")
	dt.add_child(season_icon_rect)
	date_label = UiKit.label("")
	date_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dt.add_child(date_label)
	var clock_box := UiKit.panel("inset_dark")
	clock_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock_label = UiKit.label("", UiKit.F, Color("#ffd98a"))
	clock_box.add_child(clock_label)
	dt.add_child(clock_box)

	var mbox := UiKit.panel("inset", [6, 1])
	v.add_child(mbox)
	var mh2 := UiKit.row(6)
	mbox.add_child(mh2)
	mh2.add_child(UiKit.icon("coin"))
	money_label = UiKit.label("", UiKit.F_BIG, UiKit.MONEY)
	money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mh2.add_child(money_label)

	var lv := UiKit.row(6)
	v.add_child(lv)
	lv.add_child(UiKit.icon("star"))
	level_label = UiKit.label("")
	lv.add_child(level_label)
	xp_bar = UiKit.bar("blue", 14)
	lv.add_child(xp_bar)
	rep_label = UiKit.label("", UiKit.F, UiKit.SOFT)
	lv.add_child(rep_label)

	var en := _need_row(v, "energy", "green")
	energy_bar = en[0]; energy_val_label = en[1]
	var hu := _need_row(v, "hunger", "orange")
	hunger_bar = hu[0]; hunger_val_label = hu[1]
	fuel_row = null; fuel_bar = null; _fuel_val_label = null

func _need_row(parent: Control, icon_name: String, fill: String) -> Array:
	var h := UiKit.row(6)
	parent.add_child(h)
	h.add_child(UiKit.icon(icon_name))
	var b := UiKit.bar(fill)
	h.add_child(b)
	var l := UiKit.label("")
	l.custom_minimum_size.x = 66
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(l)
	return [b, l]

## Kısayollar: durum kartının altında küçük düğme sırası
func _build_quick(parent: Control) -> void:
	_quick_row = UiKit.row(6)
	_quick_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	parent.add_child(_quick_row)
	_arrange_btn = QuickButton.make("sofa", "Eşya düzenle", "arrange_mode", func(): if world_stage: world_stage.toggle_arrange_mode())
	_menu_btn = QuickButton.make("gear", "Menü", "", func(): _toggle_pause_menu(true))
	for b in [_arrange_btn, QuickButton.make("phone", "Telefon", "open_phone", _open_phone_home), QuickButton.make("map", "Harita", "open_map", _open_world_map), QuickButton.make("bag", "Çanta", "open_bag", _open_inventory_modal), _menu_btn]:
		_quick_row.add_child(b)

func _build_modal(root: Control) -> void:
	modal_overlay = ColorRect.new()
	modal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.05, 0.03, 0.02, 0.62)
	modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_overlay.visible = false
	root.add_child(modal_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_overlay.add_child(center)
	modal_panel = UiKit.panel("board")
	modal_panel.custom_minimum_size = Vector2(900, 640)
	center.add_child(modal_panel)
	var v := UiKit.col(10)
	modal_panel.add_child(v)

	_modal_head = UiKit.panel("header")
	v.add_child(_modal_head)
	var h := UiKit.row(8)
	_modal_head.add_child(h)
	_modal_icon = UiKit.icon("quest")
	h.add_child(_modal_icon)
	modal_title = UiKit.label("", UiKit.F_BIG, UiKit.CREAM)
	h.add_child(modal_title)
	_modal_sub = UiKit.label("", UiKit.F, Color("#ffd98a"))
	_modal_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_modal_sub.clip_text = true
	h.add_child(_modal_sub)
	var purse := UiKit.panel("inset_dark")
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_modal_money = UiKit.label("", UiKit.F, Color("#ffd98a"))
	purse.add_child(_modal_money)
	h.add_child(purse)
	_back_btn = UiKit.button("Geri", "cream", _go_back, "left")
	_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_back_btn)
	var x := UiKit.button("Kapat", "red", _close_modal)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(x)

	_modal_scroll = ScrollContainer.new()
	_modal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal_scroll.scroll_deadzone = 10
	v.add_child(_modal_scroll)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_right", 8)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modal_scroll.add_child(pad)
	modal_body = UiKit.col(8)
	modal_body.mouse_filter = Control.MOUSE_FILTER_PASS
	pad.add_child(modal_body)

func _build_pause_menu(root: Control) -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.05, 0.03, 0.02, 0.66)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.visible = false
	root.add_child(pause_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)
	var panel := UiKit.panel("board")
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)
	var v := UiKit.col(8)
	panel.add_child(v)
	var hdr := UiKit.panel("header")
	v.add_child(hdr)
	var hl := UiKit.label("MOLA", UiKit.F_BIG, UiKit.CREAM)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_child(hl)

	# kimlik, simge, yazı, renk, iş
	for it in [
		["resume", "car", "Oyuna Dön", "green", func(): _toggle_pause_menu(false)],
		["abandon", "flag", "Yarışı Bırak (sonuncu sayılırsın)", "red", func(): _toggle_pause_menu(false); if world_stage: world_stage.race_session.forfeit()],
		["save", "save", "Kaydet", "cream", func(): GameState.save_game("manual"); GameState.notify("Manuel kayıt alındı!", "good")],
		["load", "report", "Yükle", "cream", func(): _toggle_pause_menu(false); _go(_toggle_pause_menu.bind(true), _open_load_modal)],
		["settings", "gear", "Ayarlar", "cream", func(): _toggle_pause_menu(false); _go(_toggle_pause_menu.bind(true), _open_settings_modal)],
		["controls", "gamepad", "Kontroller", "cream", func(): _toggle_pause_menu(false); _go(_toggle_pause_menu.bind(true), _open_controls_modal)],
		["title", "home", "Ana Menü", "cream", func(): _toggle_pause_menu(false); _show_title()],
		["quit", "exit", "Kaydet ve Çık", "red", func(): GameState.save_game("manual"); get_tree().quit()]
	]:
		if it[0] == "quit" and OS.has_feature("web"): continue
		var b := UiKit.button(it[2], it[3], it[4], it[1])
		b.custom_minimum_size = Vector2(0, 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)
		if it[0] == "abandon":
			b.visible = false
			_abandon_btn = b
		elif it[0] not in ["resume", "controls"]: _calm_pause_btns.append(b)

func _show_title() -> void:
	title_overlay.visible = true
	_refresh_title()
	_set_paused(true)

func _toggle_pause_menu(show_menu: bool) -> void:
	if show_menu and not pause_overlay.visible:
		GameState.capture_viewport_snapshot()
	elif not show_menu:
		GameState.pending_thumb_image = null
	pause_overlay.visible = show_menu
	_set_paused(show_menu)
	RetroAudio.click()

func _open_controls_modal(tab: String = "") -> void:
	if tab == "": tab = "pad" if Binds.pad else "keys"
	_open_modal("Kontroller", "board", "gamepad")
	_add_tabs([["keys", "Klavye", "report"], ["pad", "Gamepad", "gamepad"]], tab, _open_controls_modal)
	modal_body.add_child(ControlsBoard.new().setup(tab))
	if tab == "pad":
		_add_choice("Tuş simgeleri", "tv", [["auto", "Kendin tanı"], ["xbox", "Xbox"], ["ps", "PlayStation"]], Binds.brand_pick, func(id): Binds.pick_brand(id); _open_controls_modal("pad"))
		_add_toggle("Titreşim", "Çarpışma, nitro ve viteste gamepad titrer.", "run", Binds.vibrate, func(): Binds.vibrate = not Binds.vibrate; UiPrefs.save(); _open_controls_modal("pad"))

func _build_title_screen(root: Control) -> void:
	title_overlay = ColorRect.new()
	title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_overlay.color = Color(0.06, 0.04, 0.03, 0.5)
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(title_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_overlay.add_child(center)
	var h := UiKit.row(56)
	center.add_child(h)

	var left := UiKit.col(8)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(left)
	_title_left = left
	left.add_child(UiKit.picture(Catalog.get_sprite("logo_kocvalley"), Vector2(256, 256)))
	var name_l := UiKit.label("KOÇVADİSİ", 72, UiKit.CREAM)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_color_override("font_shadow_color", Color("#23150e"))
	name_l.add_theme_constant_override("shadow_offset_x", 6); name_l.add_theme_constant_override("shadow_offset_y", 6)
	left.add_child(name_l)
	var tag_p := UiKit.panel("plate")
	tag_p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag_p.add_child(UiKit.label("KASABA HAYATI • GARAJ • SOKAK YARIŞI", UiKit.F, UiKit.CREAM))
	left.add_child(tag_p)
	var gh_row := UiKit.row(8)
	gh_row.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(gh_row)
	var gh_btn := UiKit.button(Loc.f("GitHub • v%s", [UpdateChecker.current_version()]), "cream", func():
		RetroAudio.click()
		OS.shell_open(UpdateChecker.REPO_URL), "github")
	gh_btn.tooltip_text = UpdateChecker.REPO_URL
	gh_btn.custom_minimum_size = Vector2(0, 40)
	gh_row.add_child(gh_btn)

	var board := UiKit.panel("board")
	board.custom_minimum_size = Vector2(440, 0)
	board.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(board)
	_title_board = board
	var v := UiKit.col(10)
	board.add_child(v)
	var hdr := UiKit.panel("header")
	v.add_child(hdr)
	var hl := UiKit.label("GARAJA HOŞ GELDİN", UiKit.F_BIG, UiKit.CREAM)
	hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_child(hl)

	var cont_btn := UiKit.button("Devam Et", "green", func():
		title_overlay.visible = false
		_set_paused(false)
		_show_toast(Loc.t("KoçVadisi’ne hoş geldin!"), "info"), "car")
	cont_btn.add_theme_font_size_override("font_size", UiKit.F_BIG)
	cont_btn.custom_minimum_size = Vector2(0, 60)
	v.add_child(cont_btn)
	_title_career = UiKit.flow(4)
	_title_career.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(_title_career)
	v.add_child(UiKit.rule())

	_title_update_btn = UiKit.button("Güncelle", "green", func():
		_from_title = true
		_open_settings_modal()
		_start_update_download()
		_scroll_modal_bottom(), "globe")
	_title_update_btn.custom_minimum_size = Vector2(0, 46)
	_title_update_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_update_btn.visible = false
	v.add_child(_title_update_btn)

	var load_btn := UiKit.button("Yükle", "cream", func(): _from_title = true; _open_load_modal(), "report")
	var new_btn := UiKit.button("Yeni Kariyer", "gold", func(): _from_title = true; _open_new_career(), "wrench")
	var set_btn := UiKit.button("Ayarlar", "cream", func(): _from_title = true; _open_settings_modal(), "gear")
	var ctrl_btn := UiKit.button("Kontroller", "cream", func(): _from_title = true; _open_controls_modal(), "gamepad")
	var intro_btn := UiKit.button("Jeneriği İzle", "cream", func(): if intro_player: _start_intro_playback(), "right")
	var quit_btn := UiKit.button("Çıkış", "red", func(): get_tree().quit(), "exit")
	if OS.has_feature("web"): quit_btn.visible = false
	for b in [load_btn, new_btn, set_btn, ctrl_btn, intro_btn, quit_btn]:
		b.custom_minimum_size = Vector2(0, 46)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)
	_refresh_title()

func _open_load_modal() -> void:
	_open_modal("Kayıt Yükle", "board", "report")
	_add_note("Son manuel kaydına veya son otomatik kaydına istediğin zaman dönebilirsin.")
	for pair in [["manual", "Son Manuel Kayıt", "save"], ["auto", "Son Otomatik Kayıt", "clock"]]:
		var kind: String = pair[0]
		var title_txt: String = pair[1]
		var icon_n: String = pair[2]
		var info: Dictionary = GameState.get_slot_info(kind)
		var card := UiKit.panel("card", [12, 10])
		modal_body.add_child(card)
		var row := UiKit.row(12)
		card.add_child(row)
		# Oyun ekran görüntüsü küçük önizleme (thumbnail)
		var thumb_box := UiKit.panel("inset_dark", [4, 4])
		thumb_box.custom_minimum_size = Vector2(200, 116)
		thumb_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(thumb_box)
		if bool(info.get("exists", false)) and info.get("thumb", null) != null:
			var pic := TextureRect.new()
			pic.texture = info["thumb"]
			pic.custom_minimum_size = Vector2(192, 108)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			thumb_box.add_child(pic)
		else:
			var cc := CenterContainer.new()
			cc.custom_minimum_size = Vector2(192, 108)
			thumb_box.add_child(cc)
			cc.add_child(UiKit.label("Önizleme yok" if bool(info.get("exists", false)) else "Kayıt yok", UiKit.F, UiKit.NIGHT_SOFT))
		var col := UiKit.col(5)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var head := UiKit.row(6)
		col.add_child(head)
		head.add_child(UiKit.icon(icon_n, 24))
		var tl := UiKit.label(title_txt, UiKit.F_BIG, UiKit.INK)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(tl)
		if not bool(info.get("exists", false)):
			col.add_child(UiKit.body("Henüz bu yuvada kayıtlı bir oyun bulunmuyor."))
		else:
			var dt_str: String = str(info.get("savedAt", ""))
			if dt_str != "":
				var tg := UiKit.tag(Loc.f("Kayıt: %s", [dt_str]), "gold")
				tg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				col.add_child(tg)
			var skey: String = str(info.get("season", "spring"))
			var sname: String = str(Catalog.SEASON_INFO.get(skey, {"name": skey})["name"])
			var g_time: String = GameState.format_time(float(info.get("timeMinutes", 420.0)))
			var loc_name: String = Catalog.get_district_name(str(info.get("scene", "home_interior")))
			col.add_child(UiKit.body(Loc.f("%s %d, Yıl %d • %s • %s", [sname, int(info.get("day", 1)), int(info.get("year", 1)), g_time, loc_name]), UiKit.INK))
			col.add_child(UiKit.body(Loc.f("Sv.%d • %s", [int(info.get("level", 1)), Loc.money(int(info.get("money", 0)))]), UiKit.MONEY))
			var btn := UiKit.button("Bu Kaydı Yükle", "green", func(): _load_saved_slot(kind), "car")
			btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			col.add_child(btn)

func _load_saved_slot(kind: String) -> void:
	if not GameState.load_slot(kind):
		GameState.notify("Kayıt yüklenemedi!", "bad")
		return
	_from_title = false
	_nav.clear()
	modal_overlay.visible = false
	pause_overlay.visible = false
	title_overlay.visible = false
	if world_stage:
		world_stage._tow.clear()
		world_stage.load_scene(str(GameState.s["currentScene"]), Vector2(float(GameState.s["playerX"]), float(GameState.s["playerY"])))
	_set_paused(false)
	_refresh_hud()
	RetroAudio.cash()
	GameState.notify("Manuel kayıt yüklendi!" if kind == "manual" else "Otomatik kayıt yüklendi!", "good")

## Jeneriği başlatır; jenerik sırasında menü gizli bekler, 14.58 sn'de logo ortaya vurup sola kayar ve menü gelir.
func _start_intro_playback() -> void:
	if not intro_player: return
	_title_anim_t = -1.0
	if _title_board: _title_board.modulate.a = 0.0
	if _title_left: _title_left.modulate.a = 0.0
	intro_player.play_intro()

func _start_title_logo_slide() -> void:
	title_overlay.visible = true
	_title_anim_t = 0.0
	if _title_left:
		_title_left.pivot_offset = _title_left.size * 0.5
		_title_left.modulate.a = 1.0
	if _title_board:
		_title_board.modulate.a = 0.0

func _finish_title_logo_slide() -> void:
	_title_anim_t = -1.0
	if _title_left:
		_title_left.modulate.a = 1.0
		_title_left.scale = Vector2.ONE
		var lp := _title_left.get_parent() as Container
		if lp: lp.queue_sort()
	if _title_board:
		_title_board.modulate.a = 1.0
		var bp := _title_board.get_parent() as Container
		if bp: bp.queue_sort()

func _update_title_intro_anim(delta: float) -> void:
	if _title_anim_t < 0.0 or not _title_left or not _title_board: return
	_title_anim_t += delta
	# Hedef pozisyonları konteyner düzeninden oku: merkez kayması = (_title_board.size.x + 56) * 0.5
	var center_dx: float = (_title_board.size.x + 56.0) * 0.5
	var parent_h := _title_left.get_parent() as HBoxContainer
	if parent_h == null: return
	if _title_anim_t < 1.15:
		# Aşama 1: Logo tam ekran ortasına vurur (scale 1.24 -> 1.0)
		var u: float = clampf(_title_anim_t / 0.32, 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 3.0)
		_title_left.pivot_offset = _title_left.size * 0.5
		_title_left.scale = Vector2.ONE * lerpf(1.24, 1.0, ease_u)
		_title_left.modulate.a = clampf(_title_anim_t / 0.16, 0.0, 1.0)
		_title_left.position.x = center_dx
		_title_board.modulate.a = 0.0
	elif _title_anim_t < 2.25:
		# Aşama 2: Logo sola kayar, menü panosu sağdan yumuşakça gelir!
		var u: float = clampf((_title_anim_t - 1.15) / 0.85, 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 3.0)
		_title_left.scale = Vector2.ONE
		_title_left.position.x = lerpf(center_dx, 0.0, ease_u)
		var base_bx: float = _title_left.size.x + 56.0
		_title_board.position.x = base_bx + lerpf(170.0, 0.0, ease_u)
		_title_board.modulate.a = clampf(u * 1.35, 0.0, 1.0)
	else:
		_finish_title_logo_slide()

## Yeni kariyer: önce ekonomi zorluğu seçilir.
func _open_new_career() -> void:
	_open_modal("Yeni Kariyer", "board", "wrench")
	_add_note("Şimdiki kariyerinin yerine yenisi başlar. Ekonomiyi sonra ayarlardan değiştirebilirsin.")
	for l in Economy.LEVELS:
		_add_row_card(Loc.f("Ekonomi: %s", [l["name"]]), l["desc"], "Başla", _start_career.bind(str(l["id"])), false, "", Callable(), UiKit.icon_tex(str(l["icon"])))

func _start_career(economy: String) -> void:
	_from_title = false
	_close_modal()
	GameState.start_new_career(economy)
	SceneRouter.go_to("home_yard", Vector2(11 * 32, 11 * 32), false)
	title_overlay.visible = false
	_set_paused(false)
	_open_look_modal("create")

func _refresh_title() -> void:
	UiKit.clear(_title_career)
	for t in [
		Loc.f("Yıl %d", [int(GameState.s.get("year", 1))]),
		Loc.f("%s %d", [Catalog.SEASON_INFO[GameState.s.get("season", "spring")]["name"], int(GameState.s.get("day", 1))]),
		Loc.f("Sv.%d", [int(GameState.s.get("level", 1))]),
		Loc.money(int(GameState.s.get("money", 3500))),
		Loc.f("Ekonomi: %s", [Economy.level()["name"]])
	]: _title_career.add_child(UiKit.chip(t))
	if _title_update_btn and is_instance_valid(_title_update_btn):
		var has_upd: bool = bool(_update_info.get("ok", false)) and bool(_update_info.get("has_update", false))
		_title_update_btn.visible = has_upd
		if has_upd:
			_title_update_btn.text = Loc.f("Güncelle (%s)", [str(_update_info.get("latest", ""))])

func _open_inventory_modal() -> void:
	_open_modal("Çanta", "board", "bag")
	_add_section("Yedek parçalar", "box")
	var n := 0
	for pid in GameState.s.get("parts", {}).keys():
		var cnt: int = int(GameState.s["parts"][pid])
		if cnt > 0 and Catalog.PART_MAP.has(pid):
			n += 1
			_add_row_card(Catalog.PART_MAP[pid]["name"], Loc.f("Adet: %d | Değer: %d TL", [cnt, int(Catalog.PART_MAP[pid]["basePrice"])]), "", Callable())
	for up in GameState.s.get("usedParts", []):
		n += 1
		_add_row_card(Loc.f("%s — Çıkma %%%d", [Catalog.PART_MAP[up["partId"]]["name"], int(up["condition"])]), "Rıza Hurda veya Tarık Yedek Parça’ya satabilirsin.", "", Callable())
	if n == 0: _add_note("Çantanda parça yok. Tarık Yedek Parça’dan veya telefondan alabilirsin.")
	_add_section("Kiler", "food")
	n = 0
	for fid in GameState.s.get("pantry", {}).keys():
		var cnt: int = int(GameState.s["pantry"][fid])
		if cnt > 0 and Catalog.FOOD_MAP.has(fid):
			n += 1
			var f: Dictionary = Catalog.FOOD_MAP[fid]
			var edible: bool = Sim.can_eat_directly(fid)
			var sub_txt: String = Loc.f("Adet: %d | +%d Enerji, +%d Tokluk", [cnt, int(f.get("energy", 0)), int(f.get("hunger", 0))]) if edible else Loc.f("Adet: %d | Evde mutfakta yemek yapımında kullanılır.", [cnt])
			var act_lbl: String = ("İç" if f.has("drink") else "Ye") if edible else ""
			var fid_c: String = str(fid)
			_add_row_card(f["name"], sub_txt, act_lbl, func(): if Sim.eat_from_pantry(fid_c): _open_inventory_modal())
	if n == 0: _add_note("Kiler boş. Bereket Market’ten alışveriş yap.")

func _refresh_hud() -> void:
	if not loc_label or GameState.s.is_empty(): return
	var s: Dictionary = GameState.s
	var season_key: String = str(s["season"])
	loc_label.text = Loc.t(Catalog.get_district_name(str(s["currentScene"])))
	date_label.text = Loc.f("%s %d, Yıl %d", [Catalog.SEASON_INFO[season_key]["name"], int(s["day"]), int(s["year"])])
	clock_label.text = GameState.format_time()
	season_icon_rect.texture = UiKit.icon_tex(season_key)
	money_label.text = Loc.money(int(s["money"]))
	_modal_money.text = money_label.text
	var next_xp: int = Catalog.xp_for_next_level(int(s["level"]))
	level_label.text = Loc.f("Sv.%d", [int(s["level"])])
	rep_label.text = Loc.f("Ün %d", [int(s["reputation"])])
	xp_bar.max_value = float(next_xp)
	xp_bar.value = float(s["xp"])
	energy_val_label.text = "%d/%d" % [int(s["energy"]), int(s["maxEnergy"])]
	energy_bar.max_value = float(s["maxEnergy"])
	energy_bar.value = float(s["energy"])
	hunger_val_label.text = Loc.f("%%%d", [int(s["hunger"])])
	hunger_bar.max_value = 100.0
	hunger_bar.value = float(s["hunger"])

	quest_box.refresh()

func _show_toast(text: String, kind: String = "info") -> void:
	# Aynı bildirim üst üste en çok 3 kez gösterilir
	if text == _last_toast_text:
		_toast_repeat_count += 1
		if _toast_repeat_count > 3:
			return
	else:
		_last_toast_text = text
		_toast_repeat_count = 1
	var k: String = {"success": "good", "error": "bad"}.get(kind, kind)
	if k not in ["good", "bad", "warn"]: k = "info"
	toast_panel.add_theme_stylebox_override("panel", UiKit.box("toast_" + k))
	_toast_icon.texture = UiKit.icon_tex({"good": "check", "bad": "cross", "warn": "alert", "info": "chat"}[k])
	toast_label.text = Loc.t(text)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	toast_label.custom_minimum_size.x = 0
	UiKit.fit(toast_label, 560.0)
	toast_panel.visible = true
	_toast_timer = 4.2

func _open_modal(title: String, look: String = "board", icon_name: String = "") -> void:
	var t: String = Loc.t(title)
	var parts := t.split(" — ", true, 1)
	var same: bool = modal_overlay.visible and modal_title.text == parts[0]
	var keep: int = _modal_scroll.scroll_vertical if same else 0
	UiKit.clear(modal_body)
	_dark = look == "dark"
	modal_panel.add_theme_stylebox_override("panel", UiKit.box("board_dark" if _dark else "board"))
	_modal_head.add_theme_stylebox_override("panel", UiKit.box("header_dark" if _dark else "header"))
	modal_title.text = parts[0]
	modal_title.add_theme_color_override("font_color", UiKit.CYAN if _dark else UiKit.CREAM)
	modal_title.add_theme_font_size_override("font_size", UiKit.F if PixelFont.width(parts[0]) * 3 > 440 else UiKit.F_BIG)
	_modal_sub.text = parts[1] if parts.size() > 1 else ""
	_modal_icon.visible = icon_name != ""
	if icon_name != "": _modal_icon.texture = UiKit.icon_tex(icon_name)
	modal_overlay.visible = true
	_back_btn.visible = not _nav.is_empty()
	_set_paused(true)
	if not same: RetroAudio.click()
	_restore_scroll(keep)

func _restore_scroll(y: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(_modal_scroll): _modal_scroll.scroll_vertical = y

func _close_modal() -> void:
	_nav.clear()
	modal_overlay.visible = false
	if _from_title:
		_from_title = false
		_show_title()
		return
	if not _pending_diff_prompt.is_empty():
		var sug := _pending_diff_prompt.duplicate(true)
		_pending_diff_prompt.clear()
		_open_difficulty_prompt(sug)
		return
	_set_paused(false)

func _open_difficulty_prompt(sug: Dictionary) -> void:
	_nav.clear()
	var dir_v: int = int(sug.get("dir", -1))
	var kind: String = str(sug.get("kind", "repair"))
	var cat: String = str(sug.get("cat", "street"))
	_open_modal(str(sug.get("title", "Zorluk Önerisi")), "board", "gamepad")
	var btn_yes: String = "Evet, zorluğu düşür" if dir_v < 0 else "Evet, zorluğu artır"
	_add_row_card(
		str(sug.get("title", "Zorluk Ayarı")),
		str(sug.get("text", "")),
		btn_yes,
		func():
			if kind == "repair":
				var nt: int = clampi(Difficulty.repair_tier() + dir_v, 0, 3)
				Difficulty.set_repair_tier(nt)
				GameState.notify(Loc.f("Tamir zorluğu '%s' olarak ayarlandı.", [Difficulty.REPAIR_TIERS[nt]]), "good")
			else:
				var nt: int = clampi(Difficulty.race_tier(cat) + dir_v, 0, 3)
				Difficulty.set_race_tier(cat, nt)
				GameState.notify(Loc.f("%s zorluğu '%s' olarak ayarlandı.", [Difficulty.race_cat_name(cat), Difficulty.RACE_TIERS[nt]]), "good")
			_close_modal(),
		false,
		"Hayır, böyle kalsın",
		_close_modal,
		UiKit.icon_tex("gamepad")
	)

func _add_section(title: String, icon_name: String = "") -> void:
	var h := UiKit.row(6)
	modal_body.add_child(h)
	if icon_name != "": h.add_child(UiKit.icon(icon_name))
	h.add_child(UiKit.label(title, UiKit.F, UiKit.PINK if _dark else Color("#8a3a1c")))
	var r := UiKit.rule()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _dark: r.modulate = Color(0.5, 0.5, 0.62)
	h.add_child(r)

func _add_note(text: String) -> void: modal_body.add_child(UiKit.body(text, UiKit.NIGHT_SOFT if _dark else UiKit.SOFT))

func _add_row_card(title: String, subtitle: String, btn_text: String, cb: Callable, btn_disabled: bool = false, btn2_text: String = "", cb2: Callable = Callable(), icon_tex: Texture2D = null, icon_tint: Color = Color.WHITE) -> void:
	title = Loc.t(title); subtitle = Loc.t(subtitle)
	var tags: Array[String] = []
	var rx := RegEx.create_from_string("\\[([^\\]]+)\\]")
	for m in rx.search_all(title): tags.append(m.get_string(1))
	title = rx.sub(title, "", true).strip_edges()
	var parts := title.split(" — ")

	var p := UiKit.panel("card_dark" if _dark else ("card_done" if not tags.is_empty() else "card"))
	modal_body.add_child(p)
	var h := UiKit.row(12)
	p.add_child(h)
	var room: float = 800.0
	if UiKit.is_portrait(icon_tex):
		h.add_child(UiKit.portrait(icon_tex, 1, _dark)); room -= 100.0
	elif icon_tex != null:
		var frame := UiKit.panel("inset_dark" if _dark else "inset", [4, 4])
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.add_child(UiKit.picture(icon_tex, Vector2(160, 72) if icon_tex.get_size() == Vector2(80, 36) else Vector2(76, 48), icon_tint))
		h.add_child(frame)
		room -= 96.0
	for bt in [btn_text, btn2_text]:
		if bt != "": room -= PixelFont.width(Loc.t(bt)) * 2.0 + 40.0
	var v := UiKit.col(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var head := UiKit.flow(8)
	v.add_child(head)
	head.add_child(UiKit.fit(UiKit.label(parts[0], UiKit.F, UiKit.CREAM if _dark else UiKit.INK), room))
	for i in range(1, parts.size()): head.add_child(UiKit.tag(parts[i], "pink" if _dark else "gold"))
	for t in tags: head.add_child(UiKit.tag(t, "green"))
	for line in subtitle.split("\n", false):
		var bits := line.split(" | ", false)
		var chips: HFlowContainer = null
		for bit in bits:
			var tx: String = bit.strip_edges()
			if tx == "": continue
			if bits.size() > 1 and tx.length() <= 46 or (": " in tx and tx.length() <= 40):
				if chips == null:
					chips = UiKit.flow(4)
					v.add_child(chips)
				chips.add_child(UiKit.chip(tx, _dark))
			else: v.add_child(UiKit.body(tx, (Color("#ff8a7a") if _dark else UiKit.RED) if tx.begins_with("!") else (UiKit.NIGHT_SOFT if _dark else UiKit.SOFT)))
	if btn_text != "":
		var b := UiKit.button(btn_text, "green", cb)
		b.disabled = btn_disabled
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	if btn2_text != "":
		var b2 := UiKit.button(btn2_text, "gold", cb2)
		b2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b2)

func _add_toggle(title: String, desc: String, icon_name: String, on: bool, cb: Callable) -> void:
	var p := UiKit.panel("card")
	modal_body.add_child(p)
	var h := UiKit.row(12)
	p.add_child(h)
	h.add_child(UiKit.icon(icon_name))
	var v := UiKit.col(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.label(title))
	if desc != "": v.add_child(UiKit.body(desc))
	h.add_child(UiKit.toggle(on, cb))

func _add_choice(title: String, icon_name: String, options: Array, current: String, cb: Callable) -> void:
	var p := UiKit.panel("card")
	modal_body.add_child(p)
	var h := UiKit.row(12)
	p.add_child(h)
	h.add_child(UiKit.icon(icon_name))
	var tl := UiKit.label(title)
	tl.custom_minimum_size.x = 170
	h.add_child(tl)
	var f := UiKit.flow(6)
	h.add_child(f)
	for o in options:
		var val: String = o[0]
		f.add_child(UiKit.button(o[1], "green" if val == current else "cream", func(): cb.call(val)))

func _add_tabs(tabs: Array, current: String, cb: Callable) -> void:
	var h := UiKit.row(4)
	modal_body.add_child(h)
	for t in tabs:
		var id: String = t[0]
		var on: bool = id == current
		var b := UiKit.button(t[1], ("tab_dark_on" if on else "tab_dark") if _dark else ("tab_on" if on else "tab"), func(): _modal_scroll.scroll_vertical = 0; cb.call(id), t[2] if t.size() > 2 else "")
		b.set_meta("tab", on)
		h.add_child(b)

func _add_vehicle_picker(vehicles: Array, current_uid: String, cb: Callable) -> void:
	if vehicles.size() < 2: return
	var f := UiKit.flow(6)
	modal_body.add_child(f)
	for veh in vehicles:
		var uid: String = str(veh["uid"])
		f.add_child(UiKit.button(str(veh["name"]), "green" if uid == current_uid else "cream", func(): cb.call(uid)))

func _on_interact_action(action: String, data: Dictionary) -> void:
	_nav.clear()
	match action:
		"open_map": _open_world_map()
		"read_plaque": play_story({"id": "plaque", "lines": [{"note": "“Koç Ali Usta ve Torunu. Vadinin Altın Anahtarı.”"}, {"note": "Altında küçük harflerle bir satır daha var: “Bir şeyi onarmak, onu saklamaktan daha cesurdur.”"}]})
		"track_desk": _open_track_modal()
		"kart_desk": _open_motor_modal("kart")
		"strip_desk": _open_motor_modal("prodrag")
		"strip_garage": _open_strip_garage()
		"sleep": _open_bed_modal()
		"tea_house": _open_food_shop("teahouse", "Çay Ocağı — Tavşan kanı")
		"cook", "fridge": _open_kitchen_modal()
		"heritage_car", "home_workbench": _open_heritage_modal()
		"home_garage_park": _open_garage_park_modal()
		"shop_workbay": _open_workbay_modal()
		"shop_desk": _open_pricing_modal()
		"trophy_shelf": _open_trophy_modal()
		"desert_desk": _open_mile_modal()
		"shop_customize": _open_shop_furniture_modal()
		"apprentice_board": _open_apprentice_modal()
		"used_car_market": _open_used_cars_modal()
		"market_shop": _open_food_shop("market", "Bereket Market")
		"gas_shop": _open_food_shop("market", "Vadi Petrol Marketi")
		"restaurant_menu": _open_food_shop("restaurant", "Ayşe’nin Tenceresi — Menü")
		"parts_store": _open_parts_modal("instant", "Tarık Yedek Parça — Anında Teslim")
		"fuel_pump": _open_fuel_pump_modal()
		"rival_prices_hasan": _open_rival_prices("hasan", "Hasan Usta — Fiyat Listesi")
		"rival_prices_simsek": _open_rival_prices("simsek", "Şimşek Servis — Fiyat Listesi")
		"barber_shop": _open_look_modal("barber")
		"clothes_shop": _open_look_modal("clothes")
		"shoes_shop": _open_look_modal("shoes")
		"race_wear_shop": _open_look_modal("race")
		"mirror": _open_look_modal("mirror")
		"wardrobe": _open_look_modal("wardrobe")
		"furniture_store", "appliances_store": _open_home_items_modal("store")
		"tuner_paint": _open_tuner_modal("paint", "Krom Boya — Boya & Kaplama")
		"vinyl_studio": _open_vinyl_studio_modal()
		"tuner_body": _open_tuner_modal("body", "Geniş Kasa — Bodykit")
		"tuner_neon": _open_tuner_modal("neon", "Morötesi — Neon & Ses")
		"tuner_engine": _open_tuner_modal("engine", "Turbo Kaan — Motor & Turbo")
		"dyno_bay": _open_underground_hub("dyno")
		"junk_dealer": _open_junk_dealer_modal()
		"business_slot": _open_business_modal(str(data.get("businessSlotId", "")))
		"salvage_scrap":
			if float(GameState.s["energy"]) < 10.0:
				GameState.notify("Hurda sökmek için en az 10 enerji gerekli! Yemek ye veya uyu.", "warn")
				return
			var node_id: String = str(data.get("id", ""))
			_play(MiniGames.pick("scrap"), "Hurdadan parça sök", func(_q): Sim.salvage_scrap_node(node_id))
		"fishing":
			if Sim.can_fish(): _play("fish", "Göl kenarında balık", func(_q): Sim.finish_fishing(int(minigame.scene.kind) if minigame.scene.score > 0.0 else 0))

## Mini oyunu açar; kapanınca cb(kalite) çağrılır.
func _play(game: String, title: String, cb: Callable, shift: bool = false) -> void:
	_pending_minigame_cb = cb
	_set_paused(true)
	minigame.launch(game, title, false, 0, shift)

## Oyuncu pit kutusuna girdi: ekibin işi mini oyunla yapılır, yarış arkada sürer.
func _on_pit_called(game: String, title: String) -> void:
	_pending_minigame_cb = func(_q): if world_stage.race_session.pit != null: world_stage.race_session.pit.done()
	_set_paused(true)
	minigame.launch(game, title, true)

func _restore_dogan(st: int, title: String) -> void:
	if not Sim.can_restore_heritage(): return
	modal_overlay.visible = false
	_play(MiniGames.pick("heritage_%d" % st), title, func(q):
		if Sim.restore_heritage_next_stage() and q >= 1.2: Sim.grant_xp(15)
		_open_heritage_modal())

func _open_world_map(tab: String = "local") -> void:
	var title: String = "Mahalle Haritası — " + Loc.t(Catalog.get_district_name(WorldMapView._district())) if tab == "local" else "Şehir Haritası — Gitmek istediğin bölgeyi seç"
	_open_modal(title, "board", "pin" if tab == "local" else "map")
	_add_tabs([["local", "Mahalle Haritası", "pin"], ["global", "Şehir Haritası", "map"]], tab, _open_world_map)
	if tab == "local":
		var lv := LocalMapView.new().setup()
		lv.race_info.connect(_go.bind(_open_world_map.bind("local"), _open_race_info_modal))
		modal_body.add_child(lv)
	else:
		var view := WorldMapView.new().setup()
		view.travel.connect(func(node: Dictionary):
			_from_title = false
			_close_modal()
			SceneRouter.go_to(str(node["scene"]), Vector2(float(node.get("spawnX", 14)), float(node.get("spawnY", 14))) * 32.0, str(GameState.s.get("drivingVehicleUid", "")) != "")
			GameState.notify(Loc.f("%s bölgesine gidildi.", [Loc.t(node["name"])]), "info"))
		view.race_info.connect(_go.bind(_open_world_map.bind("global"), _open_race_info_modal))
		modal_body.add_child(view)

## Pencereden pencereye geçiş: Geri düğmesi `back` ile önceki yere döner.
func _go(back: Callable, open: Callable) -> void:
	_nav.append(back); open.call()

func _go_back() -> void:
	if _nav.is_empty(): _close_modal(); return
	var cb: Callable = _nav.pop_back()
	modal_overlay.visible = false
	RetroAudio.click(); cb.call()

func _phone_back(app: String) -> void:
	_set_paused(true); android_phone.open_phone(app)

func _open_phone_home() -> void:
	_nav.clear()
	if modal_overlay.visible:
		modal_overlay.visible = false
	_set_paused(true)
	android_phone.open_phone("home")

## Listelerdeki araç resmi: yandan görünüş, kendi boyasıyla.
func _veh_thumb_tex(cat: String, model_id: String, stage: int = -1, hex: String = "") -> Texture2D:
	return PixelArt.paint(PixelArt.side_of(PixelArt.get_vehicle_sprite_name(cat, model_id, stage)), hex)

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
		"desk_basic": "i_desk", "desk_luxury": "i_desklux", "tool_cabinet": "i_cabinet", "pc_desktop": "i_pc", "laptop_pro": "i_laptop",
		"shop_heater": "i_heater", "coffee_corner": "i_coffee", "hydraulic_lift": "i_lift", "neon_sign": "i_neoncorner",
		"tire_balancer": "i_balancer", "welder": "i_gaswelder", "engine_crane": "i_crane", "gearbox_press": "i_press"
	}
	return Catalog.get_sprite(str(smap.get(fid, "i_cabinet")))

func _open_my_cars_modal() -> void:
	_open_modal("Araçlarım", "board", "car")
	for v in GameState.s["vehicles"]:
		var uid: String = v["uid"]
		var cond: int = int(v["condition"])
		var m: Dictionary = Catalog.CAR_MODEL_MAP.get(v["modelId"], {})
		var est_val: int = int(round(Economy.resale(m.get("baseUsedPrice", 12000)) * (0.55 + float(cond) / 140.0) * float(GameState.s["carDemand"].get(v["category"], 1.0))))
		var sub := Loc.f("Kondisyon: %%%d | Yakıt: %d/%d | Konum: %s | Tahmini Değer: %d TL", [cond, int(v["fuel"]), int(v["maxFuel"]), Catalog.get_district_name(v["parkedScene"]), est_val])
		var vtex: Texture2D = PixelArt.vehicle_tex(v, true)
		if v.has("pendingOffer"):
			var off: Dictionary = v["pendingOffer"]
			_add_row_card(Loc.f("%s — TEKLİF VAR: %d TL (%s)", [v["name"], int(off["amount"]), off["buyerName"]]), off["message"], "Teklifi Kabul Et!", func():
				if Sim.accept_car_offer(uid): _open_my_cars_modal()
			, false, "", Callable(), vtex)
		else:
			_add_row_card(
				Loc.f("%s %s", [v["name"], Loc.f("[İLANDA: %d TL]", [int(v["askingPrice"])]) if bool(v.get("forSale", false)) else ""]),
				sub,
				"Tamir Et" if cond < 99 else "Tam",
				func(): if Sim.repair_own_vehicle(uid): _open_my_cars_modal(),
				cond >= 99,
				"" if bool(v.get("isHeritage", false)) else ("İlandan Kaldır" if bool(v.get("forSale", false)) else Loc.f("İlana Koy (%d TL)", [est_val])),
				func(): Sim.toggle_car_for_sale(uid, est_val); _open_my_cars_modal(),
				vtex
			)

func _open_race_info_modal() -> void:
	var nr: Dictionary = GameState.s["nightRace"]
	var scene_id: String = str(nr["scene"])
	var live: bool = Underground.is_meetup_live(scene_id)
	var at_start: bool = live and world_stage != null and world_stage.nearby_race_start
	_open_modal(Loc.f("%s — %s", [StreetLeague.race_title(nr), nr["routeName"]]), "dark", "flag")
	var final: bool = str(nr["kind"]) == "final"
	var prizes: String = Loc.f("Ödül: %d TL", [int(nr["prizeMoney"])]) if final else Loc.f("Ödüller: %d / %d / %d TL", [int(nr["prizeMoney"]), int(float(nr["prizeMoney"]) * 0.45), int(float(nr["prizeMoney"]) * 0.15)])
	var status: String = "Rakibin start çizgisinde bekliyor." if final else "Yarışçılar yol kenarına dizilmiş bekliyor! Katılmak için organizatörle konuş."
	if bool(nr["completedTonight"]): status = "Bu geceki yarış bitti. Yarın yeni rota."
	elif not Underground.is_race_hour(): status = "21:00 - 01:15 arası toplanırlar."
	_add_row_card(
		StreetLeague.race_line(nr),
		Loc.f("Bölge: %s | Tur: %d | %s\n%s", [Catalog.get_district_name(scene_id), int(nr["laps"]), prizes, status]),
		Loc.f("YARIŞA GİR (%d TL)", [int(nr["entryFee"])]) if at_start else ("Bölgeye Git" if not bool(nr["completedTonight"]) else ""),
		func():
			if at_start:
				if world_stage.validate_street_race():
					_begin_race_transition(func(): return world_stage.start_street_race(true))
			else:
				_close_modal()
				SceneRouter.fast_travel(scene_id)
	, false, "Lig Tablosu", _open_league_modal, UiKit.icon_tex(str(StreetLeague.LEAGUES[int(nr["tier"])]["badge"])))
	if final: _add_note(Loc.f("%s: “%s”", [nr["rivals"][0]["name"], StreetLeague.LEAGUES[int(nr["tier"])]["boss"]["quote"]]))
	var mine: Dictionary = GameState.get_active_vehicle()
	if mine.is_empty(): mine = Underground.best_drivable_vehicle()
	var my_pace: float = Underground.pace(mine) if not mine.is_empty() else 0.0
	if not mine.is_empty():
		var st: Dictionary = Underground.drive_stats(mine)
		_add_row_card(Loc.f("SEN — %s", [mine["name"]]), Loc.f("Düz yolda son hız: %d km/s | İvme: %d | Yol tutuş: %.1f | Kondisyon: %%%d", [int(float(st["maxSpeed"]) * CarPhysics.KMH), int(st["accel"]), float(st["handling"]), int(mine["condition"])]), "", Callable(), false, "", Callable(), PixelArt.vehicle_tex(mine, true))
	for rv in nr["rivals"]:
		var rveh: Dictionary = Underground.rival_vehicle(rv)
		var rst: Dictionary = Underground.drive_stats(rveh)
		var diff: float = Underground.pace(rveh) * lerpf(0.90, 1.0, float(rv["skill"])) - my_pace
		var verdict: String = "Arabası seninkinden çok güçlü!" if diff > 45.0 else ("Seninkinden biraz güçlü." if diff > 12.0 else ("Denk rakip." if diff > -20.0 else "Araban daha güçlü."))
		_add_row_card(Loc.f("%s — %s", [rv["name"], Catalog.CAR_MODEL_MAP[str(rv["modelId"])]["name"]]), Loc.f("Düz yolda son hız: %d km/s | %s", [int(float(rst["maxSpeed"]) * CarPhysics.KMH), verdict if my_pace > 0.0 else ""]), "", Callable(), false, "", Callable(), _veh_thumb_tex(str(rveh["category"]), str(rv["modelId"]), -1, str(rv["color"])))

func _open_race_results(setup: Dictionary, result: Dictionary, reward: Dictionary) -> void:
	_nav.clear()
	minigame.cancel()
	var sug: Dictionary = Difficulty.record_race(setup, result)
	if not sug.is_empty():
		_pending_diff_prompt = sug
	if not reward.get("track", {}).is_empty():
		_open_track_results(setup, result, reward)
		return
	if not reward.get("mile", {}).is_empty():
		_open_mile_results(setup, result, reward)
		return
	if not reward.get("motor", {}).is_empty():
		_open_motor_results(setup, result, reward)
		return
	var place: int = int(result["place"])
	var title: String = "YARIŞI TAMAMLAYAMADIN" if bool(result["dnf"]) else ("KAZANDIN!" if place == 1 else Loc.f("%d. OLDUN", [place]))
	_open_modal(Loc.f("%s — %s", [title, setup["routeName"]]), "dark", "trophy" if place == 1 else "flag")
	var league: Dictionary = reward.get("league", {})
	var poster: Control = LeagueBoard.banner(league)
	if poster != null: modal_body.add_child(poster)
	var gains: Array[String] = []
	if int(league.get("points", 0)) > 0: gains.append(Loc.f("+%d Puan", [int(league["points"])]))
	if int(reward["money"]) > 0: gains.append(Loc.f("+%d TL", [int(reward["money"])]))
	if int(reward["respect"]) > 0: gains.append(Loc.f("+%d Saygı", [int(reward["respect"])]))
	if int(reward["xp"]) > 0: gains.append(Loc.f("+%d XP", [int(reward["xp"])]))
	_add_row_card(Loc.f("Kazancın: %s", [", ".join(gains) if not gains.is_empty() else "yok"]), str(reward["note"]) if str(reward["note"]) != "" else Loc.f("Giriş: %d TL | Saygınlığın: %d", [int(setup["entryFee"]), Underground.get_respect()]), "Devam", _close_modal, false, "Lig Tablosu" if not league.is_empty() else "", _open_league_modal.bind(league.get("table", [])))
	var rows: Array = result["rows"]
	var lead: float = float(rows[0]["time"])
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var t: float = float(r["time"])
		var line: String = "Bitiremedi" if t < 0.0 else RaceHud.fmt(t) + ("" if i == 0 else Loc.f("  (+%.2f sn)", [t - lead]))
		if float(r["best"]) > 0.0: line += Loc.f("  |  En iyi tur: %s", [RaceHud.fmt(float(r["best"]))])
		var tex: Texture2D = PixelArt.paint(PixelArt.side_of(str(r["sprite"])), str(r["paint"]))
		if not league.is_empty() and str(setup["kind"]) == "league":
			var pts: int = 0 if t < 0.0 else StreetLeague.POINTS[mini(i, 3)]
			line += Loc.f("  |  Lig puanı: %d", [pts])
		_add_row_card(Loc.f("%d.  %s — %s", [i + 1, r["name"], r["car"]]), line, "", Callable(), false, "", Callable(), tex)
	if place == 1: RetroAudio.level_up()

# --- Pist günü ---------------------------------------------------------------
var _track_uid: String = ""

func _track_cars() -> Array:
	return GameState.s.get("vehicles", []).filter(func(v: Dictionary) -> bool: return GameState.is_vehicle_drivable(v) and str(v["category"]) != "scooter")

## Etaba girecek araba: seçilen, yoksa altındaki, yoksa en iyisi.
func _track_vehicle() -> Dictionary:
	var cars := _track_cars()
	var pick: Dictionary = {}
	for v in cars:
		if str(v["uid"]) == _track_uid: return v
		if str(v["uid"]) == str(GameState.s.get("drivingVehicleUid", "")): pick = v
	if not pick.is_empty(): return pick
	for v in cars:
		if pick.is_empty() or Underground.pace(v) > Underground.pace(pick): pick = v
	return pick

func _open_track_modal() -> void:
	var d: Dictionary = TrackDay.day()
	var title: String = "KoçVadisi Pisti" if d.is_empty() else str(TrackDay.CUPS[int(d["tier"])]["name"])
	_open_modal(Loc.f("%s — %s", [title, "Pist günü" if TrackDay.is_race_day() else "Antrenman günü"]), "board", "track")
	_add_motor_tabs("day")
	if d.is_empty():
		_add_note(TrackBoard.date_line())
		for t in range(TrackDay.CUPS.size()):
			modal_body.add_child(TrackBoard.cup_card(t, func():
				if TrackDay.register(t): _open_track_modal()))
	elif TrackDay.is_over(d):
		_add_note(Loc.f("Bugünün programı bitti, günü %d. bitirdin. %s", [TrackDay.my_place(d), Loc.f("Sıradaki pist günü %d gün sonra.", [TrackDay.EVERY])]))
		modal_body.add_child(TrackBoard.table(TrackDay.standings(d), TrackDay.events_of(d).size()))
	else: _fill_track_day(d)
	_fill_practice()

func _fill_track_day(d: Dictionary) -> void:
	var evs: Array = TrackDay.events_of(d)
	var ev: Dictionary = evs[int(d["step"])]
	var split := UiKit.row(14)
	modal_body.add_child(split)
	var left := UiKit.col(6)
	left.custom_minimum_size.x = 440
	split.add_child(left)
	left.add_child(UiKit.label("Günün programı", UiKit.F, UiKit.INK))
	left.add_child(TrackBoard.program(d))
	var right := UiKit.col(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	right.add_child(UiKit.label("Puan durumu", UiKit.F, UiKit.INK))
	right.add_child(TrackBoard.table(TrackDay.standings(d), int(d["step"])))
	_add_note(TrackDay.event_hint(ev))
	var v := _track_vehicle()
	if v.is_empty():
		_add_note("Piste çıkacak bir araban yok. Doğan'ı topla ya da oto pazarından araba al.")
		return
	var late: bool = TrackDay.now() >= TrackDay.DUSK_MINUTE
	_add_row_card(Loc.f("%s — Etap %d/%d", [v["name"], int(d["step"]) + 1, evs.size()]),
		Loc.f("Kondisyon: %%%d | Yakıt: %d/%d\n%s", [int(v["condition"]), int(v["fuel"]), int(v["maxFuel"]), "Hava karardı, program bitti." if late else "Arabanı çekici grid'e getirir."]),
		"Etaba çık", _start_stage.bind(v), late, "", Callable(), PixelArt.vehicle_tex(v, true))
	var cost: int = TrackDay.service_cost(v)
	if cost > 0: _add_row_card("Pit servisi", "Depo dolar, hasar onarılır.", Loc.f("Hazırlat (%d TL)", [cost]), func():
		if TrackDay.service(v): _open_track_modal()
	, int(GameState.s["money"]) < cost, "", Callable(), UiKit.icon_tex("wrench"))
	_add_track_picker(v)

func _start_stage(v: Dictionary) -> void:
	_close_modal()
	if world_stage: world_stage.start_track_event(v)

func _add_track_picker(v: Dictionary) -> void:
	_add_vehicle_picker(_track_cars(), str(v["uid"]), func(uid: String):
		_track_uid = uid
		_open_track_modal())

## Antrenman her gün açıktır: rakip yok, yalnızca kronometre.
func _fill_practice() -> void:
	_add_section("Serbest antrenman", "clock")
	var v := _track_vehicle()
	var shut: bool = TrackDay.now() < TrackDay.OPEN_MINUTE or TrackDay.now() >= TrackDay.DUSK_MINUTE
	for id in ["pist_kisa", "pist_hizli", "pist_dogu", "pist_tam"]:
		var a: float = TrackDay.best_time(id, false)
		var b: float = TrackDay.best_time(id, true)
		_add_row_card(str(Underground.get_route(id)["routeName"]), Loc.f("En iyi tur: %s | Ters yönde: %s", [RaceHud.fmt(a if a > 0.0 else -1.0), RaceHud.fmt(b if b > 0.0 else -1.0)]),
			Loc.f("3 tur (%d TL)", [Economy.cost(TrackDay.PRACTICE_FEE)]), _start_practice.bind(id, false), shut or v.is_empty(), "Ters yönde", _start_practice.bind(id, true) if not shut and not v.is_empty() else func(): GameState.notify("Antrenman 09:00 - 22:00 arası yapılır." if shut else "Piste çıkacak bir araban yok.", "warn"), UiKit.icon_tex("clock"))
	if TrackDay.day().is_empty() and not v.is_empty(): _add_track_picker(v)
	if int(TrackDay.state().get("drift", 0)) > 0: _add_note(Loc.f("Drift rekorun: %d puan", [int(TrackDay.state()["drift"])]))

func _start_practice(route_id: String, reverse: bool) -> void:
	_close_modal()
	if world_stage: world_stage.start_track_practice(_track_vehicle(), route_id, reverse)

# --- Pist ligleri: rallikros, karting, drag -------------------------------------
func _add_motor_tabs(current: String) -> void:
	_add_tabs([["day", "Pist Günü", "track"], ["rally", "Rallikros", "rally"], ["kart", "Karting", "kart"], ["drag", "Drag", "xmas"]], current, func(id: String):
		if id == "day": _open_track_modal()
		else: _open_motor_modal(id))

func _open_motor_modal(id: String) -> void:
	var se: Dictionary = MotorLeague.SERIES[id]
	_open_modal(str(se["name"]), "board", str(se["icon"]))
	if id != "prodrag": _add_motor_tabs(id)
	modal_body.add_child(MotorBoard.banner(id))
	var v: Dictionary = {}
	var pic: Texture2D = null
	match str(se["ride"]):
		"own":
			v = _track_vehicle()
			if not v.is_empty(): pic = PixelArt.vehicle_tex(v, true)
		"kart": v = MotorGarage.my_kart()
		"prodrag": if MotorGarage.has_strip_car(): v = MotorGarage.my_strip()
	if pic == null and not v.is_empty(): pic = Catalog.get_sprite(PixelArt.side_of(str(v["sprite"])))
	var why: String = MotorLeague.problem(id)
	if why == "" and v.is_empty(): why = "Piste çıkacak bir araban yok. Doğan'ı topla ya da oto pazarından araba al."
	var running: bool = not MotorLeague.state(id)["event"].is_empty() and int(MotorLeague.state(id)["event"]["day"]) == TrackDay.today()
	_add_row_card(Loc.f("Ayak %d/%d — %s", [int(MotorLeague.state(id)["round"]) + 1, int(se["rounds"]), MotorLeague.round_line(id)]),
		why if why != "" else Loc.f("%s ile yarışacaksın. %s", [v["name"], MotorLeague.date_text(id)]),
		"Sıradaki düello" if running else Loc.f("Yarışa çık (%d TL)", [MotorLeague.entry(id)]), _start_motor.bind(id, v, false), why != "",
		"Atölye" if id == "prodrag" else "", _open_strip_garage, pic if pic != null else UiKit.icon_tex("racecar"))
	if str(se["ride"]) == "own" and not v.is_empty():
		_add_vehicle_picker(_track_cars(), str(v["uid"]), func(uid: String):
			_track_uid = uid
			_open_motor_modal(id))
	var split := UiKit.row(14)
	modal_body.add_child(split)
	var left := UiKit.col(6)
	left.custom_minimum_size.x = 430
	split.add_child(left)
	left.add_child(UiKit.label("Sezon takvimi", UiKit.F, UiKit.INK))
	left.add_child(MotorBoard.calendar(id))
	var right := UiKit.col(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	right.add_child(UiKit.label("Puan durumu", UiKit.F, UiKit.INK))
	right.add_child(TrackBoard.table(MotorLeague.standings(id), 0))
	if id == "kart": _fill_kart_garage()
	if id == "prodrag" and MotorGarage.has_strip_car(): _add_practice_card(id, v)

func _add_practice_card(id: String, v: Dictionary) -> void:
	var setup := MotorLeague.practice_setup(id)
	var t: float = MotorLeague.best(id, MotorLeague.best_key(setup))
	_add_row_card("Serbest antrenman", Loc.f("Rakipsiz, puansız. En iyi derecen: %s", [RaceHud.fmt(t if t > 0.0 else -1.0)]), Loc.f("Piste çık (%d TL)", [int(setup["entryFee"])]), _start_motor.bind(id, v, true), false, "", Callable(), UiKit.icon_tex("clock"))

func _start_motor(id: String, v: Dictionary, practice: bool) -> void:
	_close_modal()
	if world_stage: world_stage.start_motor_race(id, v, practice)

func _fill_kart_garage() -> void:
	_add_section("Kart garajı", "kart")
	var k := MotorGarage.kart()
	var mine: Dictionary = MotorGarage.my_kart()
	modal_body.add_child(MotorBoard.ride_card(mine, MotorBoard.ride_bars(mine)))
	_add_practice_card("kart", mine)
	if not bool(k["own"]):
		var price: int = Economy.cost(MotorGarage.KART_PRICE)
		_add_row_card("Kendi kartını al", "Kiralıktan çeviktir ve parça takılabilir. Rengini de sen seçersin.", Loc.f("Satın al (%d TL)", [price]), func(): if MotorGarage.buy_kart(): _open_motor_modal("kart")
			, int(GameState.s["money"]) < price, "", Callable(), UiKit.icon_tex("kart"))
		return
	var f := UiKit.flow(6)
	modal_body.add_child(f)
	for q in MotorGarage.KART_LOOKS:
		var look: String = q[0]
		f.add_child(UiKit.button(str(q[1]), "green" if look == str(k["look"]) else "cream", func():
			MotorGarage.paint_kart(look)
			_open_motor_modal("kart")))
	for part in MotorGarage.KART_PARTS:
		var pid: String = part
		modal_body.add_child(MotorBoard.part_card("kart", pid, func(): if MotorGarage.buy_part("kart", pid): _open_motor_modal("kart")))

## Pro drag atölyesi: gövde seç, dev lastik, kompresör ve şanzıman tak.
func _open_strip_garage() -> void:
	_open_modal("Drag Atölyesi", "board", "prodrag")
	var has: bool = MotorGarage.has_strip_car()
	if has:
		var mine: Dictionary = MotorGarage.my_strip()
		modal_body.add_child(MotorBoard.ride_card(mine, MotorBoard.ride_bars(mine)))
		_add_row_card("Pro Drag Ligi", MotorLeague.date_text("prodrag"), "Kayıt masası", _open_motor_modal.bind("prodrag"), false, "", Callable(), UiKit.icon_tex("xmas"))
		_add_section("Parçalar", "wrench")
		for part in MotorGarage.STRIP_PARTS:
			var pid: String = part
			modal_body.add_child(MotorBoard.part_card("strip", pid, func(): if MotorGarage.buy_part("strip", pid): _open_strip_garage()))
	else: _add_note("Önce bir gövde seç. Ustalar arkaya geniş slik, öne ince lastik takar, kaputu keser. Bu araba yola çıkmaz, yalnızca drag pistinde koşar.")
	_add_section("Gövdeler", "racecar")
	for b in MotorGarage.BODIES:
		var bid: String = b["id"]
		var on: bool = str(MotorGarage.strip()["body"]) == bid
		var price: int = MotorGarage.body_price(bid)
		_add_row_card(str(b["name"]), Loc.t(b["note"]) + ("\n" + Loc.t("Eski gövden yarı fiyatına sayılır, parçaların taşınır.") if has and not on else ""), "Senin araban" if on else Loc.f("Kur (%d TL)", [price]), func(): if MotorGarage.buy_body(bid): _open_strip_garage()
			, on or int(GameState.s["money"]) < price, "", Callable(), Catalog.get_sprite("vs_drag_" + bid))

func _open_motor_results(setup: Dictionary, result: Dictionary, reward: Dictionary) -> void:
	var m: Dictionary = reward["motor"]
	var id: String = m["series"]
	var practice: bool = str(m["event"]) == "practice"
	var drag: bool = str(setup["mode"]) == "drag"
	var place: int = int(result["place"])
	var won: bool = place == 1 and not bool(result["dnf"])
	var title: String = "ANTRENMAN BİTTİ" if practice else ("BİTİREMEDİN" if bool(result["dnf"]) else (("KAZANDIN!" if won else "ELENDİN") if drag else ("YARIŞ SENİN!" if won else Loc.f("%d. OLDUN", [place]))))
	_open_modal(Loc.f("%s — %s", [title, setup["routeName"]]), "board", "trophy" if won and not practice else str(MotorLeague.SERIES[id]["icon"]))
	if not practice:
		var top: Control = MotorBoard.result_banner(m, reward)
		if top != null: modal_body.add_child(top)
	var gains: Array[String] = []
	if int(m["points"]) > 0: gains.append(Loc.f("+%d Puan", [int(m["points"])]))
	if int(reward["money"]) > 0: gains.append(Loc.f("+%d TL", [int(reward["money"])]))
	if int(reward["respect"]) > 0: gains.append(Loc.f("+%d Saygı", [int(reward["respect"])]))
	if int(reward["xp"]) > 0: gains.append(Loc.f("+%d XP", [int(reward["xp"])]))
	var note: String
	if practice: note = "Yeni en iyi derecen! Kayıt defterine geçti." if bool(m["record"]) else "Rekorun duruyor."
	elif str(m["event"]) == "duel": note = "Ağaç yeniden kuruluyor, hazır olunca bas."
	elif drag: note = Loc.f("Bu ayağı %d. bitirdin.", [int(m["place"])])
	else: note = MotorLeague.CLASSES[int(m["tier"])]
	var next: bool = str(m["event"]) == "duel"
	_add_row_card(Loc.f("Kazancın: %s", [", ".join(gains) if not gains.is_empty() else "yok"]), note, "Sıradaki düello" if next else "Lig masası",
		_start_motor.bind(id, _track_vehicle(), false) if next else _open_motor_modal.bind(id), false, "Kapat", _close_modal, UiKit.icon_tex("trophy" if won and not practice else str(MotorLeague.SERIES[id]["icon"])))
	var split := UiKit.row(14)
	modal_body.add_child(split)
	var left := UiKit.col(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(left)
	left.add_child(UiKit.label("Dereceler" if drag else "Yarış sonucu", UiKit.F, UiKit.INK))
	var rows: Array = result["rows"]
	for i in range(rows.size()):
		left.add_child(_track_row(i, rows[i], rows[0], str(setup["mode"]), 0 if practice or drag else MotorLeague.POINTS[mini(i, 5)]))
		if drag and float(rows[i]["best"]) > 0.0: left.add_child(UiKit.body(Loc.f("Pist derecesi: %.2f sn | Bitiş hızı: %d km/s", [float(rows[i]["best"]), CarPhysics.kmh(float(rows[i]["trap"]), str(setup.get("strip", "drag")))]), UiKit.SOFT))
	if m.has("table"):
		var right := UiKit.col(4)
		right.custom_minimum_size.x = 410
		split.add_child(right)
		right.add_child(UiKit.label("Sezon puan durumu", UiKit.F, UiKit.INK))
		right.add_child(TrackBoard.table(m["table"], 0))
	if won and not practice: RetroAudio.level_up()

# --- Sarıkum Mili -------------------------------------------------------------
func _start_mile(v: Dictionary, practice: bool) -> void:
	_close_modal()
	if world_stage: world_stage.start_mile(v, practice)

func _open_mile_modal() -> void:
	_open_modal(Loc.f("Sarıkum Mili — %s", [DesertMile.when_text() if DesertMile.road_open() else Loc.t("Yol kapalı")]), "board", "desert")
	modal_body.add_child(MileBoard.banner())
	var v: Dictionary = _track_vehicle()
	var why: String = DesertMile.problem()
	if why == "" and v.is_empty(): why = "Çizgiye çıkacak bir araban yok."
	var live: bool = DesertMile.running()
	var evt: Dictionary = DesertMile.state()["event"]
	var pic: Texture2D = PixelArt.vehicle_tex(v, true) if not v.is_empty() else UiKit.icon_tex("racecar")
	_add_row_card(Loc.f("%s: rakibin %s", [DesertMile.STAGES[int(evt["stage"])], DesertMile.driver(DesertMile.foe(evt))["name"]]) if live else "Büyük eleme",
		why if why != "" else Loc.f("%s ile yarışacaksın. Kaybeden eve döner.", [v["name"]]),
		"Sıradaki düello" if live else Loc.f("Yarışa çık (%d TL)", [DesertMile.entry()]), _start_mile.bind(v, false), why != "", "", Callable(), pic)
	if not v.is_empty():
		_add_vehicle_picker(_track_cars(), str(v["uid"]), func(uid: String):
			_track_uid = uid
			_open_mile_modal())
		var cost: int = TrackDay.service_cost(v)
		if cost > 0: _add_row_card("Kamp ustaları", "Arabanı elden geçirir, deposunu doldururlar.", Loc.f("Bakım yaptır (%d TL)", [cost]), func(): if TrackDay.service(v): _open_mile_modal()
			, int(GameState.s["money"]) < cost, "", Callable(), UiKit.icon_tex("wrench"))
	var no_run: String = DesertMile.practice_problem()
	var best: float = float(DesertMile.state()["best"])
	_add_row_card("Deneme sürüşü", no_run if no_run != "" else Loc.f("Rakipsiz tam mil. En iyi derecen: %s", [RaceHud.fmt(best if best > 0.0 else -1.0)]), Loc.f("Yola çık (%d TL)", [Economy.cost(300)]), _start_mile.bind(v, true), no_run != "" or v.is_empty(), "", Callable(), UiKit.icon_tex("clock"))
	var split := UiKit.row(14)
	modal_body.add_child(split)
	var left := UiKit.col(6)
	left.custom_minimum_size.x = 430
	split.add_child(left)
	left.add_child(UiKit.label("Hazırlık", UiKit.F, UiKit.INK))
	left.add_child(MileBoard.checklist(v))
	left.add_child(UiKit.body("Nitro motoru ısıtır. Hararet kırmızıya girmeden bırak, soğuyunca yeniden bas.", UiKit.SOFT))
	var right := UiKit.col(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	right.add_child(UiKit.label("Eleme" if live else "Davetli sürücüler", UiKit.F, UiKit.INK))
	if live: right.add_child(MileBoard.bracket(evt))
	else:
		var f := UiKit.flow(4)
		right.add_child(f)
		for i in range(DesertMile.DRIVERS.size() - 1, -1, -1): f.add_child(UiKit.chip(str(DesertMile.DRIVERS[i]["name"])))

func _open_mile_results(setup: Dictionary, result: Dictionary, reward: Dictionary) -> void:
	var m: Dictionary = reward["mile"]
	var practice: bool = str(m["event"]) == "practice"
	var won: bool = int(result["place"]) == 1 and not bool(result["dnf"])
	_open_modal(Loc.f("%s — %s", ["DENEME BİTTİ" if practice else ("KAZANDIN!" if won else "ELENDİN"), setup["routeName"]]), "board", "trophy" if won and not practice else "desert")
	if not practice: modal_body.add_child(MileBoard.result_banner(m, reward))
	var gains: Array[String] = []
	if int(reward["money"]) > 0: gains.append(Loc.f("+%d TL", [int(reward["money"])]))
	if int(reward["respect"]) > 0: gains.append(Loc.f("+%d Saygı", [int(reward["respect"])]))
	if int(reward["xp"]) > 0: gains.append(Loc.f("+%d XP", [int(reward["xp"])]))
	var next: bool = str(m["event"]) == "duel"
	_add_row_card(Loc.f("Kazancın: %s", [", ".join(gains) if not gains.is_empty() else "yok"]), "Yeni en iyi derecen! Kayıt defterine geçti." if bool(m["record"]) else ("Ağaç yeniden kuruluyor, hazır olunca bas." if next else "Rekorun duruyor."),
		"Sıradaki düello" if next else "Kayıt çadırı", _start_mile.bind(_track_vehicle(), false) if next else _open_mile_modal, false, "Kapat", _close_modal, UiKit.icon_tex("trophy" if won and not practice else "desert"))
	var split := UiKit.row(14)
	modal_body.add_child(split)
	var left := UiKit.col(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(left)
	left.add_child(UiKit.label("Dereceler", UiKit.F, UiKit.INK))
	var rows: Array = result["rows"]
	for i in range(rows.size()):
		left.add_child(_track_row(i, rows[i], rows[0], "drag", 0))
		if float(rows[i]["best"]) > 0.0: left.add_child(UiKit.body(Loc.f("Pist derecesi: %.2f sn | Bitiş hızı: %d km/s", [float(rows[i]["best"]), CarPhysics.kmh(float(rows[i]["trap"]), "mile")]), UiKit.SOFT))
	if m.has("bracket"):
		var right := UiKit.col(4)
		right.custom_minimum_size.x = 430
		split.add_child(right)
		right.add_child(UiKit.label("Eleme", UiKit.F, UiKit.INK))
		right.add_child(MileBoard.bracket(m["bracket"]))
	if won and not practice: RetroAudio.level_up()

func _open_track_results(setup: Dictionary, result: Dictionary, reward: Dictionary) -> void:
	var tr: Dictionary = reward["track"]
	var practice: bool = str(setup["kind"]) == "practice"
	var place: int = int(result["place"])
	var title: String = "BİTİREMEDİN" if bool(result["dnf"]) else ("ANTRENMAN BİTTİ" if practice else ("ETAP SENİN!" if place == 1 else Loc.f("%d. OLDUN", [place])))
	_open_modal(Loc.f("%s — %s", [title, setup["routeName"]]), "board", "trophy" if place == 1 and not practice else "flag")
	if str(tr["event"]) == "day_over": modal_body.add_child(TrackBoard.banner(tr, reward))
	var gains: Array[String] = []
	if int(tr["points"]) > 0: gains.append(Loc.f("+%d Puan", [int(tr["points"])]))
	if int(reward["money"]) > 0: gains.append(Loc.f("+%d TL", [int(reward["money"])]))
	if int(reward["respect"]) > 0: gains.append(Loc.f("+%d Saygı", [int(reward["respect"])]))
	if int(reward["xp"]) > 0: gains.append(Loc.f("+%d XP", [int(reward["xp"])]))
	var note: String = "Yeni en iyi turun! Kayıt defterine geçti." if bool(tr["record"]) else ("Rekorun duruyor." if practice else TrackDay.setup_line(setup))
	_add_row_card(Loc.f("Kazancın: %s", [", ".join(gains) if not gains.is_empty() else "yok"]), note, "Pist masası", _open_track_modal, false, "Kapat", _close_modal, UiKit.icon_tex("trophy" if place == 1 and not practice else "track"))
	var split := UiKit.row(14)
	modal_body.add_child(split)
	var left := UiKit.col(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(left)
	left.add_child(UiKit.label("Etap sonucu" if not practice else "Turların", UiKit.F, UiKit.INK))
	var rows: Array = result["rows"]
	for i in range(rows.size()): left.add_child(_track_row(i, rows[i], rows[0], str(setup["mode"]), 0 if practice else TrackDay.points_for(i + 1, bool(tr.get("final", false)))))
	if practice: return
	var right := UiKit.col(4)
	right.custom_minimum_size.x = 410
	split.add_child(right)
	right.add_child(UiKit.label("Günün puan durumu", UiKit.F, UiKit.INK))
	right.add_child(TrackBoard.table(tr["table"], TrackDay.day()["places"].size() if not TrackDay.day().is_empty() else 0))
	if place == 1 and str(tr["event"]) != "day_over": RetroAudio.level_up()

func _track_row(i: int, r: Dictionary, lead: Dictionary, mode: String, pts: int) -> Control:
	var p := UiKit.panel("card_hot" if bool(r["is_player"]) else "card", [8, 4])
	var h := UiKit.row(8)
	p.add_child(h)
	h.add_child(TrackBoard._num(str(i + 1), 14, TrackBoard.MEDALS[i] if i < 3 else UiKit.INK))
	h.add_child(UiKit.car(PixelArt.paint(PixelArt.side_of(str(r["sprite"])), str(r["paint"]))))
	var v := UiKit.col(0)
	h.add_child(TrackBoard._grow(v))
	v.add_child(UiKit.fit(UiKit.label(str(r["name"]), UiKit.F, UiKit.INK), 200))
	var t: float = float(r["time"])
	var line: String = Loc.f("%d puan", [int(r["score"])]) if mode == "drift" else ("Bitiremedi" if t < 0.0 else RaceHud.fmt(t) + ("" if i == 0 else "  +%.2f" % (t - float(lead["time"]))))
	v.add_child(UiKit.label(line, UiKit.F, UiKit.SOFT))
	if pts > 0 and not (bool(r["is_player"]) and t < 0.0): h.add_child(TrackBoard._mid(UiKit.tag("+%d" % pts, "gold")))
	return p

## snapshot: sezon az önce bittiyse, sıfırlanmadan önceki son tablo.
func _open_league_modal(snapshot: Array = []) -> void:
	var st: Dictionary = StreetLeague.state()
	_open_modal(Loc.f("%s — Sezon %d", [StreetLeague.league_of(st)["name"], int(st["season"])]), "dark", str(StreetLeague.league_of(st)["badge"]))
	_fill_league(st, snapshot)

func _fill_league(st: Dictionary, snapshot: Array = []) -> void:
	var lg: Dictionary = StreetLeague.league_of(st)
	modal_body.add_child(LeagueBoard.ladder(st))
	var split := UiKit.row(14)
	modal_body.add_child(split)
	var left := UiKit.col(6)
	left.custom_minimum_size.x = 510
	split.add_child(left)
	var ended: bool = not snapshot.is_empty() and int(st["round"]) == 0
	left.add_child(UiKit.body("Biten sezonun son tablosu" if ended else LeagueBoard.status_line(st), UiKit.CREAM))
	left.add_child(LeagueBoard.table(snapshot if not snapshot.is_empty() else StreetLeague.standings(st), false, not bool(st["champion"])))
	left.add_child(UiKit.body(Loc.f("Puanlar: %d / %d / %d / %d. Yarışmadığın gece tablo ilerlemez.", StreetLeague.POINTS), UiKit.NIGHT_SOFT))
	var right := UiKit.col(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	right.add_child(UiKit.label("Sezon takvimi", UiKit.F, UiKit.PINK))
	right.add_child(LeagueBoard.calendar(st))
	right.add_child(UiKit.label("Ligin ağası", UiKit.F, UiKit.PINK))
	right.add_child(LeagueBoard.boss_card(st))
	right.add_child(UiKit.label("Sezon ödülleri", UiKit.F, UiKit.PINK))
	right.add_child(UiKit.body(Loc.f("%d / %d / %d TL", Economy.earn_all(lg["season_prizes"])), UiKit.CREAM))

func _open_cargo_modal() -> void:
	_open_modal("Kargolarım", "board", "box")
	for ord in GameState.s.get("pendingOrders", []):
		var via: String = "Çırak getiriyor" if str(ord.get("mode", "online")) == "apprentice" else "Kurye"
		_add_row_card(Loc.f("Yedek Parça: %dx %s", [int(ord["qty"]), Catalog.PART_MAP[ord["partId"]]["name"]]), Loc.f("%s • Varış: Gün %d, %s", [via, int(ord["arrivalDay"]), GameState.format_time(float(ord["arrivalMinute"]))]), "", Callable())
	for cb in GameState.s.get("cargoBoxes", []):
		if bool(cb["opened"]): continue
		var cid: String = cb["id"]
		var where_txt: String = "Ev bahçesi kapısında!" if str(cb.get("itemKind", "")) == "home" else "Dükkan girişinde! Tıklayıp açabilirsin."
		_add_row_card(Loc.f("Kargo Kutusu: %s", [cb["name"]]), Loc.f("Durum: %s", [where_txt if bool(cb["delivered"]) else Loc.f("Yolda (Gün %d)", [int(cb["arrivalDay"])])]), "Aç" if bool(cb["delivered"]) else "", func(): if Sim.open_cargo_box(cid): _open_cargo_modal())

func _open_quests_modal(tab: String = "story") -> void:
	_open_modal("Görev Defteri", "board", "quest")
	_add_tabs([["story", "Hikaye", "notebook"], ["side", "Yan hikayeler", "heart"], ["goals", "Hedefler", "quest"]], tab, _open_quests_modal)
	if tab != "goals": _fill_story_log(tab); return
	var flags: Dictionary = GameState.s.get("scenarioFlags", {})
	for m in Sim.MILESTONES:
		var done: bool = bool(flags.get("done_" + str(m["id"]), false))
		_add_row_card(Loc.t(m["title"]) + (" [%s]" % Loc.t("TAMAMLANDI") if done else ""), Loc.t(m["hint"]) + "\n" + Loc.f("Ödül: %d TL | Deneyim: +%d", [Economy.earn(m["rewardMoney"]), int(m["rewardXp"])]), "", Callable())

## Defterin hikaye sayfaları: biten bölümlerin özeti, sıradaki iş, kazanılan ayrıcalıklar.
func _fill_story_log(tab: String) -> void:
	var over: Array = []; var later: Array = []
	var no := 0
	for c in Story.data()["main" if tab == "story" else "side"]:
		no += 1
		var nx := Story.next_of(c)
		var face: Texture2D = PersonArt.portrait(PersonArt.look_of(Catalog.NPC_MAP[c["npc"]])) if c.has("npc") else null
		var title: String = Loc.f("Bölüm %d: %s", [no, c["title"]]) if tab == "story" else Loc.t(c["title"])
		if nx.is_empty(): over.push_front([title + " [%s]" % Loc.t("TAMAMLANDI"), c["summary"], face])
		elif nx == Story.main_beat() or (tab == "side" and Story.side_open(c)): _add_row_card(title + " — " + Loc.t(nx["title"]), Story.hint(nx), "", Callable(), false, "", Callable(), face)
		elif tab == "side": later.append([title, Loc.f("%s ile yakınlaştıkça açılır.", [Story.npc_name(c["npc"])]), face])
	if tab == "story" and not Story.state()["perks"].is_empty():
		_add_section("Kalıcı kazançların", "star")
		for id in Story.state()["perks"]: _add_row_card(Story.PERKS[id]["name"], Story.PERKS[id]["desc"], "", Callable(), false, "", Callable(), UiKit.icon_tex(Story.PERKS[id]["icon"]))
	if tab == "story" and not over.is_empty(): _add_section("Biten bölümler", "check")
	for q in later + over: _add_row_card(q[0], q[1], "", Callable(), false, "", Callable(), q[2])

func _open_settings_modal() -> void:
	_open_modal("Ayarlar", "board", "gear")
	_add_section("Dil", "globe")
	var langs: Array = []
	for l in Loc.languages(): langs.append([l["code"], l["name"]])
	_add_choice("Oyun dili", "chat", langs, Loc.language, change_language)
	_add_section("Ses", "sound")
	_add_toggle("Ses efektleri", "", "sound", not RetroAudio.muted, func():
		RetroAudio.muted = not RetroAudio.muted
		GameState.s["soundMuted"] = RetroAudio.muted
		_open_settings_modal())
	_add_toggle("Müzik", "", "music", not RetroAudio.music_muted, func():
		RetroAudio.music_muted = not RetroAudio.music_muted
		GameState.s["musicMuted"] = RetroAudio.music_muted
		_open_settings_modal())
	_add_section("Arayüz", "tv")
	_add_choice("Arayüz boyutu", "mag", UiPrefs.SCALES, _scale_key(), func(id):
		UiPrefs.scale = float(id); UiPrefs.save(); _rebuild_ui())
	_add_toggle("Dinamik arayüz", "Yürümeye başlayınca göstergeler gizlenir, durunca geri gelir.", "run", UiPrefs.dynamic, func():
		UiPrefs.dynamic = not UiPrefs.dynamic; UiPrefs.save(); _open_settings_modal())
	if UiPrefs.is_touch():
		_add_row_card("Dokunmatik düzeni", "Yön kolunun ve düğmelerin yerini, boyunu değiştir.", "Düzenle", _edit_touch, false, "", Callable(), UiKit.icon_tex("gamepad"))
	if not UiPrefs.has_touch_screen():
		_add_toggle("Dokunmatik kontroller", "Dokunmatik ekran yokken de yön kolu ve düğmeleri gösterir.", "gamepad", UiPrefs.force_touch, func():
			UiPrefs.force_touch = not UiPrefs.force_touch; UiPrefs.save(); _rebuild_ui())
	_add_section("Oynanış", "gamepad")
	_add_row_card("Kontroller", "Klavye tuşlarını ve gamepad düğmelerini gör, değiştir.", "Aç", _go.bind(_open_settings_modal, _open_controls_modal), false, "", Callable(), UiKit.icon_tex("gamepad"))
	_add_steer_slider()
	_add_toggle("Çarpma hasarı kondisyonu etkilesin", "Açıkken çarpışmalar aracın kondisyonunu düşürür ve düşük kondisyon hız/ivmeyi etkiler.", "wrench", UiPrefs.damage_affects_condition, func():
		UiPrefs.damage_affects_condition = not UiPrefs.damage_affects_condition; UiPrefs.save(); _open_settings_modal())
	_add_choice("Ekonomi", "coin", Economy.LEVELS.map(func(l): return [l["id"], l["name"]]), str(Economy.level()["id"]), func(id):
		Economy.set_level(id); _open_settings_modal())
	_add_note(str(Economy.level()["desc"]))
	var rep_opts: Array = []
	for i in range(Difficulty.REPAIR_TIERS.size()): rep_opts.append([str(i), Difficulty.REPAIR_TIERS[i]])
	_add_choice("Tamir zorluğu", "wrench", rep_opts, str(Difficulty.repair_tier()), func(id):
		Difficulty.set_repair_tier(int(id)); _open_settings_modal())
	_add_choice("CPU kaza sıklığı", "alert", Difficulty.CRASH_FREQS, Difficulty.crash_freq(), func(id):
		Difficulty.set_crash_freq(id); _open_settings_modal())
	var race_opts: Array = []
	for i in range(Difficulty.RACE_TIERS.size()): race_opts.append([str(i), Difficulty.RACE_TIERS[i]])
	for q in Difficulty.RACE_CATS:
		var rcat: String = str(q[0])
		_add_choice(str(q[1]), "flag", race_opts, str(Difficulty.race_tier(rcat)), func(id):
			Difficulty.set_race_tier(rcat, int(id)); _open_settings_modal())
	_add_setting("reducedShake", "Ekran sarsıntısını azalt", "Çarpışma ve drift anlarındaki sarsıntı.", "tv")
	_add_setting("highContrastFont", "Büyük yazı", "Uzun açıklamaları büyütür.", "report")
	_add_section("Telefon", "phone")
	_add_choice("Tema", "phone", [["blue", "Klasik"], ["amoled", "Siyah"], ["gold", "Altın"], ["tuner", "Neon"]], str(GameState.s.get("phoneTheme", "blue")), func(id): GameState.s["phoneTheme"] = id; _open_settings_modal())
	_add_choice("Duvar kağıdı", "paint", [["sunset", "Gün batımı"], ["neon", "Neon gece"], ["forest", "Orman"], ["cyber", "Buz mavisi"], ["wood", "Ahşap"], ["dark", "Koyu"]], str(GameState.s.get("phoneWallpaper", "sunset")), func(id): GameState.s["phoneWallpaper"] = id; _open_settings_modal())
	_add_section("Güncelleme", "globe")
	var cur_v: String = UpdateChecker.current_version()
	if OS.has_feature("web"):
		_add_row_card(
			Loc.f("KoçVadisi Web — v%s", [cur_v]),
			"Tarayıcı sürümü sayfa yenilendiğinde otomatik olarak en güncel sürüme geçer. Kayıtlar tarayıcıda saklanır.",
			"Kaydı İndir",
			func():
				GameState.save_game("manual")
				JavaScriptBridge.download_buffer(JSON.stringify(GameState.s).to_utf8_buffer(), "kocvalley_save.json", "application/json")
				GameState.notify("Kayıt dosyası indirildi!", "good"),
			false,
			"Güncelleme Notları",
			func(): UpdateChecker.open_release_notes(UpdateChecker.release_notes_url()),
			UiKit.icon_tex("globe")
		)
		return
	var u_sub: String = Loc.f("Mevcut sürüm: v%s • GitHub üzerinden yeni sürüm denetlenir.", [cur_v])
	var u_btn: String = "Güncellemeleri Denetle"
	var u_cb: Callable = _check_for_updates
	var u_dis: bool = _update_checking
	var u_btn2: String = ""
	var u_cb2: Callable = Callable()
	if _upd_req != null and is_instance_valid(_upd_req):
		u_sub = Loc.f("Güncelleniyor: %s — oyunu kapatma...", [str(_update_info.get("latest", ""))])
		u_btn = "Güncelleniyor..."
		u_dis = true
		u_btn2 = "İptal"
		u_cb2 = _cancel_update_download
	elif _update_checking:
		u_sub = Loc.f("Mevcut sürüm: v%s • GitHub kontrol ediliyor...", [cur_v])
		u_btn = "Denetleniyor..."
	elif not _update_info.is_empty():
		if not bool(_update_info.get("ok", false)):
			u_sub = Loc.f("Mevcut sürüm: v%s • %s", [cur_v, str(_update_info.get("error", "Hata"))])
		elif bool(_update_info.get("has_update", false)):
			var sz_mb: float = float(_update_info.get("apk_size", 0)) / 1048576.0
			u_sub = Loc.f("Yeni sürüm: %s (%.1f MB) — APK indirilir ve kurulum açılır.", [str(_update_info.get("latest", "")), sz_mb])
			u_btn = "Güncelle"
			u_cb = _start_update_download
			var apk_dl: String = str(_update_info.get("apk_url", ""))
			if apk_dl != "":
				u_btn2 = "Tarayıcıdan İndir"
				u_cb2 = func(): OS.shell_open(apk_dl)
			else:
				u_btn2 = "Tekrar Denetle"
				u_cb2 = _check_for_updates
		else:
			u_sub = Loc.f("Oyun güncel! (v%s — en son sürüm %s)", [cur_v, str(_update_info.get("latest", "v" + cur_v))])
	_add_row_card("Oyun Güncellemesi", u_sub, u_btn, u_cb, u_dis, u_btn2, u_cb2, UiKit.icon_tex("globe"))
	_upd_bar = null; _upd_lbl = null
	if (_upd_req != null and is_instance_valid(_upd_req)) or _upd_stage != "":
		var up_card := UiKit.panel("inset", [12, 8])
		modal_body.add_child(up_card)
		var up_v := UiKit.col(6)
		up_card.add_child(up_v)
		_upd_lbl = UiKit.label(_upd_stage if _upd_stage != "" else "Güncelleniyor...", UiKit.F, UiKit.INK)
		up_v.add_child(_upd_lbl)
		_upd_bar = UiKit.bar("green", 18)
		_upd_bar.min_value = 0.0; _upd_bar.max_value = 100.0
		_upd_bar.value = _upd_pct * 100.0
		up_v.add_child(_upd_bar)
	var notes_url: String = str(_update_info.get("release_url", "")) if bool(_update_info.get("ok", false)) else UpdateChecker.release_notes_url()
	_add_row_card("Güncelleme Notları", "GitHub üzerindeki ilgili sürüm sayfasını ve değişiklik notlarını açar.", "Güncelleme Notları", func(): UpdateChecker.open_release_notes(notes_url), false, "", Callable(), UiKit.icon_tex("report"))

func _auto_check_updates() -> void:
	if OS.has_feature("web"): return
	if _auto_update_checked or _update_checking or (_upd_req != null and is_instance_valid(_upd_req)): return
	_auto_update_checked = true
	_update_checking = true
	UpdateChecker.check_latest(self, func(info: Dictionary) -> void:
		_update_checking = false
		_update_info = info
		_refresh_title()
		if modal_overlay.visible and modal_title.text == Loc.t("Ayarlar"):
			_open_settings_modal()
		if bool(info.get("ok", false)) and bool(info.get("has_update", false)):
			GameState.notify(Loc.f("Yeni sürüm mevcut: %s", [str(info.get("latest", ""))]), "good")
	)

func _scroll_modal_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_modal_scroll):
		_modal_scroll.scroll_vertical = int(_modal_scroll.get_v_scroll_bar().max_value)

func _check_for_updates() -> void:
	if _update_checking or (_upd_req != null and is_instance_valid(_upd_req)): return
	_update_checking = true
	_upd_stage = ""
	_open_settings_modal()
	UpdateChecker.check_latest(self, func(info: Dictionary) -> void:
		_update_checking = false
		_update_info = info
		_refresh_title()
		if modal_overlay.visible and modal_title.text == Loc.t("Ayarlar"):
			_open_settings_modal()
		if bool(info.get("ok", false)) and bool(info.get("has_update", false)):
			GameState.notify(Loc.f("Yeni sürüm mevcut: %s", [str(info.get("latest", ""))]), "good")
	)

func _start_update_download() -> void:
	if _upd_req != null and is_instance_valid(_upd_req): return
	var is_pck: bool = str(_update_info.get("mode", "apk")) == "pck"
	_upd_expected = int(_update_info.get("pck_size", 0) if is_pck else _update_info.get("apk_size", 0))
	_upd_pct = 0.02
	_upd_stage = "Bağlantı kuruluyor..."
	_upd_req = UpdateChecker.start_download(self, _update_info, func(pct: float, txt: String) -> void:
		_upd_pct = pct
		_upd_stage = txt
		if _upd_bar and is_instance_valid(_upd_bar): _upd_bar.value = pct * 100.0
		if _upd_lbl and is_instance_valid(_upd_lbl): _upd_lbl.text = txt
	, func(res: Dictionary) -> void:
		_upd_req = null
		if not bool(res.get("ok", false)):
			_upd_stage = Loc.f("Hata: %s", [str(res.get("error", "Bilinmeyen hata"))])
			_upd_pct = 0.0
			GameState.notify(_upd_stage, "bad")
			if modal_overlay.visible and modal_title.text == Loc.t("Ayarlar"):
				_open_settings_modal()
			return
		var mode: String = str(res.get("mode", "apk"))
		if mode == "pck":
			GameState.save_game("manual")
			Catalog.reload_all()
			GameState.notify(Loc.f("KocValley v%s yüklendi! Yenileniyor...", [str(res.get("version", ""))]), "good")
			await get_tree().create_timer(0.75).timeout
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		else:
			GameState.notify("APK indirildi, kurulum penceresi açıldı.", "good")
			if modal_overlay.visible and modal_title.text == Loc.t("Ayarlar"):
				_open_settings_modal()
	)
	_open_settings_modal()

func _cancel_update_download() -> void:
	if _upd_req != null and is_instance_valid(_upd_req):
		_upd_req.cancel_request()
		_upd_req.queue_free()
		_upd_req = null
	_upd_stage = "Güncelleme iptal edildi."
	_upd_pct = 0.0
	if modal_overlay.visible and modal_title.text == Loc.t("Ayarlar"):
		_open_settings_modal()

func _tick_update_progress() -> void:
	if _upd_req == null or not is_instance_valid(_upd_req): return
	var got: int = _upd_req.get_downloaded_bytes()
	var total: int = _upd_req.get_body_size()
	if total <= 0: total = _upd_expected
	if got > 0 and total > 0:
		var ratio: float = clampf(float(got) / float(total), 0.0, 1.0)
		_upd_pct = 0.05 + ratio * 0.83
		_upd_stage = Loc.f("İndiriliyor... %%%d (%.1f / %.1f MB)", [int(round(ratio * 100.0)), float(got) / 1048576.0, float(total) / 1048576.0])
	elif got > 0:
		_upd_pct = minf(0.85, _upd_pct + 0.002)
		_upd_stage = Loc.f("İndiriliyor... (%.1f MB)", [float(got) / 1048576.0])
	if _upd_bar and is_instance_valid(_upd_bar): _upd_bar.value = _upd_pct * 100.0
	if _upd_lbl and is_instance_valid(_upd_lbl): _upd_lbl.text = _upd_stage

func _scale_key() -> String:
	for q in UiPrefs.SCALES: if is_equal_approx(float(q[0]), UiPrefs.scale): return q[0]
	return "1.0"

func _edit_touch() -> void:
	var paused_title: bool = title_overlay.visible
	_close_modal()
	if paused_title: _from_title = true
	_root.visible = false
	_set_paused(true)
	touch_layer.start_edit()

func _add_setting(key: String, title: String, desc: String, icon_name: String) -> void:
	_add_toggle(title, desc, icon_name, bool(GameState.s.get(key, false)), func():
		GameState.s[key] = not bool(GameState.s.get(key, false))
		UiKit.big_text = bool(GameState.s.get("highContrastFont", false))
		GameState.state_changed.emit()
		_open_settings_modal())

func _open_workbay_modal(tab: String = "customers", my_uid: String = "") -> void:
	var mom: int = int(Sim.get_shop_momentum())
	_open_modal(Loc.f("Koç Oto Tamir — Müşteri akışı %%%d", [mom]), "board", "wrench")
	_add_tabs([["customers", "Müşteri İşleri", "wrench"], ["my_car", "Aracım", "car"]], tab, func(t: String): _open_workbay_modal(t, my_uid))
	if tab == "my_car":
		_fill_workbay_my_car(my_uid)
		return
	var q: Array = GameState.s["shopQueue"]
	if q.is_empty():
		var hours_msg: String = "Dükkan mesai saatlerinde (09:00–18:00) açıkken ününe ve fiyatlarına göre Ekonomik / Standart / VIP müşteriler gelir." if Sim.is_shop_hours() else "Mesai saatleri dışındasın (09:00–18:00). Yeni müşteri gelmez, ancak içeride bekleyenler sabırları dolana kadar kalır."
		_add_row_card("Şu an bekleyen müşteri yok", hours_msg, "", Callable())
		WorkshopBoard.hint_card(modal_body, _open_shop_furniture_modal)
		return
	for i in range(q.size()):
		var job: Dictionary = q[i]
		var job_id: String = str(job.get("id", ""))
		var sv: Dictionary = Catalog.SERVICE_MAP[job["serviceId"]]
		var req_str := ""
		for pid in sv["parts"].keys():
			req_str += Loc.f("%s (%d/%d) ", [Catalog.PART_MAP[pid]["name"], int(GameState.s["parts"].get(pid, 0)), int(sv["parts"][pid])])
		var sid: String = str(job["serviceId"])
		var tier_lbl: String = str(job.get("tierLabel", "Standart"))
		var pat: int = int(job.get("patience", 100.0))
		var check: Dictionary = Sim.can_start_player_job(job_id)
		var can_do: bool = bool(check["ok"])
		var car_n: String = str(job.get("carName", ""))
		var j_spr: String = Sim.get_job_car_sprite(job)
		var c_tex: Texture2D = PixelArt.paint(PixelArt.side_of(j_spr), str(job.get("carColor", "")))
		_add_row_card(
			Loc.f("[%s] %s — %s (%s)", [tier_lbl, job["customerName"], sv["name"], car_n]),
			Loc.f("Ücret: %d TL | Sabır: %%%d | Süre: %d dk | Enerji: %d | Parça: %s%s", [int(job["quotedPrice"]), pat, int(sv["baseMinutes"]), int(sv["energyCost"]), req_str, ("" if can_do else ("\n " + str(check["reason"])))]),
			"Tamir Et!" if can_do else "Eksik Var",
			func():
				var chk2: Dictionary = Sim.can_start_player_job(job_id)
				if not bool(chk2["ok"]):
					GameState.notify(str(chk2["reason"]), "warn")
					return
				_close_modal()
				_play(MiniGames.pick(sid), sv["name"], func(qual): Sim.complete_player_job_by_id(job_id, qual)),
			not can_do, "", Callable(), c_tex
		)
	WorkshopBoard.hint_card(modal_body, _open_shop_furniture_modal)

func _fill_workbay_my_car(selected_uid: String = "") -> void:
	var vehicles: Array = GameState.s.get("vehicles", []).filter(func(x: Dictionary) -> bool: return GameState.is_vehicle_drivable(x))
	if vehicles.is_empty():
		_add_row_card("Sürülebilir aracın yok", "Kendi aracına bakım/tamir yapabilmek için önce sürülebilir bir araca sahip olmalısın.", "", Callable())
		return
	var v: Dictionary = {}
	if selected_uid != "":
		v = GameState.get_vehicle(selected_uid)
	if v.is_empty() or not GameState.is_vehicle_drivable(v):
		v = GameState.get_active_vehicle()
	if v.is_empty() or not GameState.is_vehicle_drivable(v):
		v = vehicles[0]
	var uid: String = str(v["uid"])
	_add_vehicle_picker(vehicles, uid, func(pick_uid: String): _open_workbay_modal("my_car", pick_uid))

	var cond: int = int(v.get("condition", 100))
	var drive_t: String = Catalog.drivetrain_of(v)
	var dyno: Dictionary = Underground.calc_dyno(v)
	var odo: int = int(round(GameState.ensure_vehicle_odometer(v)))
	_add_row_card(
		Loc.f("%s — Aktif Aracın", [v["name"]]),
		Loc.f("Kondisyon: %%%d | Yakıt: %d/%d L | Çekiş: %s | Güç: %d HP | Kilometre: %d km", [cond, int(v.get("fuel", 0)), int(v.get("maxFuel", 50)), drive_t, int(dyno.get("hp", 90)), odo]),
		"", Callable(), false, "", Callable(), PixelArt.vehicle_tex(v, true)
	)

	_add_section("Tamir & Periyodik Bakım", "wrench")
	var need_rep: bool = cond < 99
	_add_row_card(
		"Kendi Aracını Tamir Et",
		"Kendi dükkanında el emeğinle hasarı ve aşınmayı onarır. (10 Enerji, 30 dk)",
		"Tamir Et!" if need_rep else "Kondisyon Tam ✓",
		func():
			if float(GameState.s["energy"]) < 10.0:
				GameState.notify("Yeterli enerjin yok!", "warn"); return
			_close_modal()
			_play(MiniGames.pick("brake_job"), Loc.f("%s Tamiri", [v["name"]]), func(qual):
				Sim.service_own_vehicle(uid, "repair", qual)
				_open_workbay_modal("my_car", uid)),
		not need_rep, "", Callable(), UiKit.icon_tex("wrench")
	)
	var oil_have: int = int(GameState.s.get("parts", {}).get("motor_oil", 0))
	_add_row_card(
		Loc.f("Periyodik Yağ & Filtre Bakımı (Stok: %d)", [oil_have]),
		"1× Motor Yağı (4L) kullanır, motoru tazeler ve kondisyonu yükseltir. (8 Enerji, 25 dk)",
		"Bakım Yap" if oil_have > 0 else "Yağ Yok",
		func():
			if float(GameState.s["energy"]) < 8.0:
				GameState.notify("Yeterli enerjin yok!", "warn"); return
			_close_modal()
			_play(MiniGames.pick("oil_change"), Loc.f("%s Bakımı", [v["name"]]), func(qual):
				Sim.service_own_vehicle(uid, "maintenance", qual)
				_open_workbay_modal("my_car", uid)),
		oil_have <= 0, "", Callable(), UiKit.icon_tex("fuel")
	)

	_add_section("Stoktan Kendi Parçanı Tak", "box")
	var part_bonuses := {
		"brake_pad": "Yol tutuş +0.25",
		"tire_set": "Yol tutuş +0.35",
		"suspension_kit": "Yol tutuş +0.45",
		"clutch_kit": "İvme +22",
		"timing_kit": "Son hız +12, İvme +14",
		"engine_parts": "Son hız +20, İvme +28",
		"gearbox_parts": "Son hız +18, İvme +20",
		"tuning_kit": "Son hız +24, İvme +32, Tutuş +0.30",
		"body_kit_parts": "Kondisyon %100, Tutuş +0.15"
	}
	var installed: Array = v.get("mods", [])
	var shown := 0
	for pid in part_bonuses.keys():
		var have: int = int(GameState.s.get("parts", {}).get(pid, 0))
		var is_on: bool = installed.has(pid)
		if have <= 0 and not is_on: continue
		shown += 1
		var pinfo: Dictionary = Catalog.PART_MAP.get(pid, {"name": pid})
		var pid_c: String = str(pid)
		_add_row_card(
			Loc.f("%s — Stok: %d", [pinfo["name"], have]),
			Loc.f("Etki: %s • 20 dk sürer.", [part_bonuses[pid]]),
			"Takılı ✓" if is_on else "Araca Tak",
			func():
				if Sim.install_shop_part_on_own_car(uid, pid_c):
					_open_workbay_modal("my_car", uid),
			is_on or have <= 0, "", Callable(), UiKit.icon_tex("box")
		)
	if shown == 0:
		_add_note("Stokta takabileceğin yedek parça yok. Tarık Yedek Parça'dan veya telefondan parça alıp kendi aracına takabilirsin.")

func _open_garage_park_modal() -> void:
	_open_modal("Ev Garajı — Araç Parkı", "board", "home")
	var vehicles: Array = GameState.s.get("vehicles", [])
	var parked_in_garage: Array = []
	var can_park: Array = []
	for v in vehicles:
		if str(v.get("uid", "")) == "veh_dogan_heritage" and int(v.get("heritageStage", 0)) < 5:
			continue
		if not GameState.is_vehicle_drivable(v): continue
		if str(v.get("parkedScene", "")) == "home_garage":
			parked_in_garage.append(v)
		else:
			can_park.append(v)

	if not parked_in_garage.is_empty():
		_add_section("Garajdaki Aracın", "car")
		for gv in parked_in_garage:
			var guid: String = str(gv["uid"])
			_add_row_card(
				Loc.f("%s [GARAJDA]", [gv["name"]]),
				Loc.f("Kondisyon: %%%d | Yakıt: %d/%d L • Garajda güvende duruyor.", [int(gv.get("condition", 100)), int(gv.get("fuel", 0)), int(gv.get("maxFuel", 50))]),
				"Bahçeye Çıkar",
				func():
					if Sim.unpark_vehicle_from_garage(guid):
						_open_garage_park_modal(),
				false, "", Callable(), PixelArt.vehicle_tex(gv, true)
			)
	else:
		_add_note("Şu an garajda parklı sürülebilir bir aracın yok. Aşağıdan bir aracını garaja koyabilirsin.")

	if not can_park.is_empty():
		_add_section("Garaja Koyabileceğin Araçlar", "home")
		var active_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
		for cv in can_park:
			var cuid: String = str(cv["uid"])
			var where_lbl: String = "Şu an sürüyorsun" if cuid == active_uid else Catalog.get_district_name(str(cv.get("parkedScene", "home_yard")))
			_add_row_card(
				str(cv["name"]),
				Loc.f("Konum: %s | Kondisyon: %%%d | Yakıt: %d/%d L", [where_lbl, int(cv.get("condition", 100)), int(cv.get("fuel", 0)), int(cv.get("maxFuel", 50))]),
				"Garaja Koy",
				func():
					if Sim.park_vehicle_in_garage(cuid):
						_open_garage_park_modal(),
				false, "", Callable(), PixelArt.vehicle_tex(cv, true)
			)

func _open_fuel_pump_modal() -> void:
	var v: Dictionary = GameState.get_active_vehicle()
	if v.is_empty():
		GameState.notify("Yakıt doldurmak için aracın içinde olmalısın!", "warn")
		return
	if float(v.get("fuel", 0.0)) >= float(v.get("maxFuel", 50.0)) - 0.1:
		GameState.notify("Depo zaten dolu!", "info")
		return
	_open_modal("Vadi Petrol — Yakıt Pompası", "board", "fuel")
	var w := FuelPumpWidget.new().setup(v)
	w.closed.connect(_close_modal)
	modal_body.add_child(w)

func _open_pricing_modal() -> void:
	_open_modal("Fiyat Tahtası — Dükkan yönetimi", "board", "report")
	var is_open: bool = bool(GameState.s.get("shopOpen", true))
	_add_toggle("Dükkan açık", "Kapalıyken yeni müşteri sıraya girmez.", "shop", is_open, func():
		GameState.s["shopOpen"] = not is_open
		GameState.state_changed.emit()
		_open_pricing_modal()
	)
	for sv in Catalog.SERVICES:
		var sid: String = sv["id"]
		var cur: int = int(GameState.s["servicePrices"].get(sid, sv["marketPrice"]))
		var h_p: int = int(GameState.s["rivalPrices"]["hasan"].get(sid, sv["marketPrice"]))
		var s_p: int = int(GameState.s["rivalPrices"]["simsek"].get(sid, sv["marketPrice"]))
		if not Workshop.can_offer(sv):
			var why: String = Loc.f("Gereken alet: %s", [Workshop.names(Workshop.missing(sv))]) if Workshop.level_ok(sv) else Loc.f("Seviye %d olunca açılır.", [int(sv["minLevel"])])
			_add_row_card(Loc.f("%s — %s", [sv["name"], "Henüz yapamıyorsun"]), why, "Aletlere Bak" if Workshop.level_ok(sv) else "", _open_shop_furniture_modal)
			continue
		_add_row_card(
			Loc.f("%s — Fiyatın: %d TL", [sv["name"], cur]),
			Loc.f("Piyasa: %d TL | Hasan Usta: %d TL | Şimşek Servis: %d TL | Seviye: %d", [int(sv["marketPrice"]), h_p, s_p, int(sv["minLevel"])]),
			"-50 TL", func(): GameState.s["servicePrices"][sid] = maxi(100, cur - 50); _open_pricing_modal(), false,
			"+50 TL", func(): GameState.s["servicePrices"][sid] = cur + 50; _open_pricing_modal()
		)

func _open_parts_modal(mode: String, title: String) -> void:
	_open_modal(title, "board", "box")
	var has_app: bool = GameState.s.get("apprentices", []).size() > 0
	for p in Catalog.PARTS:
		var pid: String = p["id"]
		var have: int = int(GameState.s["parts"].get(pid, 0))
		_add_row_card(
			Loc.f("%s — Stok: %d", [p["name"], have]),
			Loc.f("Fiyat: %d TL | Tür: %s", [Sim.part_price(p["id"]), PART_KINDS.get(p["category"], p["category"])]),
			Loc.f("Al: %d TL", [Sim.part_price(p["id"])]),
			func(): if Sim.order_part(pid, 1, mode): _open_parts_modal(mode, title), false,
			"Çırak Gönder (15dk)" if (mode == "online" and has_app) else "",
			func(): if Sim.order_part(pid, 1, "apprentice"): _open_parts_modal(mode, title)
		)
	if mode == "instant" and not GameState.s.get("usedParts", []).is_empty():
		for up in GameState.s["usedParts"]:
			var uid: String = up["uid"]
			var pn: String = Catalog.PART_MAP[up["partId"]]["name"]
			_add_row_card(Loc.f("Çıkma Sat: %s (%%%d)", [pn, int(up["condition"])]), "Parçacı Tarık çıkma parçaları iyi fiyata alır!", "Sat", func(): if Sim.sell_used_part(uid, 0.50): _open_parts_modal(mode, title))

func _open_heritage_modal() -> void:
	var dogan: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
	var st: int = int(dogan.get("heritageStage", 0))
	_open_modal(Loc.f("Dede Mirası — Aşama %d/6", [st]), "board", "car")
	_add_row_card("Ev Garajı Araç Parkı", "Aktif aracını ev garajına koyabilir veya garajdaki aracını bahçeye çıkarabilirsin.", "Garaj Parkı", _go.bind(_open_heritage_modal, _open_garage_park_modal), false, "", Callable(), UiKit.icon_tex("home"))
	var dtex: Texture2D = _veh_thumb_tex("classic", "dogan_slx", st)
	_add_row_card("1994 Tofaş Doğan SLX — Güncel Durum", Loc.f("Restorasyon Aşaması: %d/6 | Kondisyon: %%%d | %s", [st, int(dogan.get("condition", 12)), "Sürülebilir!" if st >= 5 else "Aşama 5 tamamlanınca yola çıkar!"]), "", Callable(), false, "", Callable(), dtex)
	for hs in Catalog.HERITAGE_STAGES:
		var hst: int = int(hs["stage"])
		var done: bool = hst <= st
		var is_next: bool = hst == st + 1
		var req := ""
		for pid in hs["parts"].keys():
			req += Loc.f("%s (%d/%d) ", [Catalog.PART_MAP[pid]["name"], int(GameState.s["parts"].get(pid, 0)), int(hs["parts"][pid])])
		_add_row_card(Loc.f("%s %s", [hs["title"], "[TAMAMLANDI]" if done else ""]), Loc.f("Sv.%d | Enerji: %d | Parçalar: %s", [int(hs["minLevel"]), int(hs["energyCost"]), req]), "Restore Et!" if is_next else ("Bitti" if done else "Kilitli"), _restore_dogan.bind(st, str(hs["title"])), not is_next)

func _open_kitchen_modal() -> void:
	_open_modal("Ev Mutfağı", "board", "food")
	for f in Catalog.FOODS:
		if f["source"] != "recipe": continue
		var fid: String = f["id"]
		var ings := ""
		for iid in f["ingredients"].keys():
			ings += Loc.f("%s (%d/%d) ", [Catalog.FOOD_MAP[iid]["name"], int(GameState.s["pantry"].get(iid, 0)), int(f["ingredients"][iid])])
		_add_row_card(Loc.f("%s (+%d Enerji, +%d Tokluk)", [f["name"], int(f["energy"]), int(f["hunger"])]), Loc.f("Cihaz: %s | Malzemeler: %s", [APPLIANCES.get(f.get("appliance", "stove"), "Ocak"), ings]), "Pişir & Ye", func(): if Sim.cook_recipe(fid): _open_kitchen_modal())

func _open_food_shop(src: String, title: String) -> void:
	_open_modal(title, "board", "food")
	if src == "market":
		_add_note("Marketten aldığın ürünler çantana (Kiler) eklenir. Doğrudan yenebilenleri Çanta'dan yiyebilir, malzemeleri evde pişirebilirsin.")
	for f in Catalog.FOODS:
		if f["source"] != src: continue
		var fid: String = f["id"]
		var have_txt: String = Loc.f(" | Çantanda: %d", [int(GameState.s.get("pantry", {}).get(fid, 0))]) if src == "market" else ""
		var stat_txt: String = Loc.f(" (+%d Enerji, +%d Tokluk)", [int(f["energy"]), int(f["hunger"])]) if (int(f["energy"]) > 0 or int(f["hunger"]) > 0) else " (Evde pişirilir)"
		_add_row_card(Loc.f("%s — %d TL", [f["name"], int(f["price"])]), Loc.f("%s%s%s", [f["description"], stat_txt, have_txt]), "Satın Al", func(): if Sim.buy_food(fid) and src == "market": _open_food_shop(src, title))

## tab: "tools" alet ve makineler, "jobs" iş listesi, "comfort" mobilya
func _open_shop_furniture_modal(tab: String = "tools") -> void:
	_open_modal("Dükkan Ekipmanı", "board", "tools")
	_add_tabs([["tools", "Alet ve Makineler", "tools"], ["jobs", "İş Listesi", "wrench"], ["comfort", "Mobilya", "sofa"]], tab, _open_shop_furniture_modal)
	if tab != "comfort": modal_body.add_child(WorkshopBoard.progress())
	if tab == "jobs":
		for sv in WorkshopBoard.sorted_jobs(): modal_body.add_child(WorkshopBoard.job_row(sv, _furniture_thumb))
		return
	for fu in Catalog.FURNITURE:
		if Workshop.is_machine(fu) != (tab == "tools"): continue
		var fid: String = fu["id"]
		var owned: bool = Workshop.owns(fid)
		var coming: bool = GameState.s.get("cargoBoxes", []).any(func(cb: Dictionary) -> bool: return str(cb["itemId"]) == fid and not bool(cb["opened"]))
		var level_ok: bool = int(GameState.s["level"]) >= int(fu["minLevel"])
		var btn: String = "Kurulu" if owned else ("Kargoda" if coming else ("Satın Al" if level_ok else Loc.f("Seviye %d", [int(fu["minLevel"])])))
		var buy := func(): if Sim.buy_furniture(fid, "store"): _open_shop_furniture_modal(tab)
		var off: bool = owned or coming or not level_ok
		if tab == "tools": WorkshopBoard.tool_card(modal_body, fu, _furniture_thumb(fid), btn, buy, off)
		else: _add_row_card(Loc.f("%s — %d TL", [fu["name"], int(fu["price"])]), fu["description"], btn, buy, off, "", Callable(), _furniture_thumb(fid))

const HOME_TABS := [["salon", "Salon", "sofa"], ["yatak", "Yatak odası", "home"], ["mutfak", "Mutfak", "food"], ["eglence", "Eğlence", "tv"], ["duvar", "Duvar", "map"]]
func _open_home_items_modal(source: String = "store", tab: String = "salon") -> void:
	_open_modal(Loc.f("%s — %s", ["Ceviz Mobilya & Kutup Beyaz Eşya", "2 gün kargo" if source == "online" else "Mağazadan teslim"]), "board", "sofa")
	_add_tabs(HOME_TABS, tab, func(t: String) -> void: _open_home_items_modal(source, t))
	for hi in Catalog.HOME_ITEMS:
		if str(hi["room"]) != tab: continue
		var hid: String = hi["id"]
		var owned: bool = GameState.s["ownedHomeItems"].has(hid)
		_add_row_card(Loc.f("%s — %d TL", [hi["name"], int(hi["price"])]), hi["description"], "Sahipsin" if owned else "Satın Al", func(): if Sim.buy_home_item(hid, source): _open_home_items_modal(source, tab), owned, "", Callable(), Catalog.get_sprite(str(hi["sprite"])))

func _open_apprentice_talk_modal(app: Dictionary, reply_text: String = "") -> void:
	var aid: String = str(app.get("id", ""))
	var cur_app: Dictionary = app
	for a in GameState.s.get("apprentices", []):
		if str(a.get("id", "")) == aid:
			cur_app = a; break
	_open_modal(Loc.f("Çırak — %s", [str(cur_app.get("name", "Çırak"))]), "board", "worker")
	var card := UiKit.panel("card", [12, 10])
	modal_body.add_child(card)
	var h := UiKit.row(14)
	card.add_child(h)
	h.add_child(UiKit.portrait(PersonArt.portrait(PersonArt.look_of(cur_app)), 1, false))
	var v := UiKit.col(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var tags := UiKit.flow(6)
	v.add_child(tags)
	tags.add_child(UiKit.tag(Loc.f("Sv.%d", [int(cur_app.get("level", 1))]), "gold"))
	tags.add_child(UiKit.tag(Loc.f("Moral %%%d", [int(cur_app.get("morale", 90))]), "green"))
	tags.add_child(UiKit.tag(Loc.f("Hız %d", [int(cur_app.get("speed", 5))]), "gray"))
	var tea_ready: bool = bool(cur_app.get("teaReady", false))
	var tea_left: int = Sim.apprentice_tea_left(cur_app)
	var quote: String = reply_text
	if quote == "":
		if tea_ready: quote = "Usta, taze demlenmiş sıcak çayı getirdim! Soğumadan iç."
		elif tea_left > 0: quote = Loc.f("Çay ocağındayım usta, %d dk içinde dönüyorum.", [tea_left])
		else: quote = "Buyur usta, bir emrin var mı?"
	v.add_child(UiKit.body(Loc.f("“%s”", [Loc.t(quote)]), UiKit.INK))

	if tea_ready:
		_add_row_card(
			"Taze Çay Hazır!",
			"Çırağının getirdiği tavşan kanı çayı iç: +22 Enerji, +12 Tokluk.",
			"Çayı İç",
			func():
				Sim.collect_apprentice_tea(aid)
				_close_modal()
		, false, "", Callable(), UiKit.icon_tex("tea") if UiKit.icon_tex("tea") != null else UiKit.icon_tex("food"))
	else:
		_add_row_card(
			"Git çay getir",
			"Çırağı sanayi çay ocağına gönder. 15 dk sonra taze çayla döner (+22 Enerji, +12 Tokluk).",
			Loc.f("Yolda (%d dk)", [tea_left]) if tea_left > 0 else "Çay Getir (15 dk)",
			func():
				if Sim.send_apprentice_for_tea(aid):
					_close_modal()
		, tea_left > 0, "", Callable(), UiKit.icon_tex("tea") if UiKit.icon_tex("tea") != null else UiKit.icon_tex("food"))

	_add_row_card(
		"Sohbet Et",
		"Çırağınla dükkan işlerinden konuş, moralini yükselt.",
		"Konuş",
		func():
			var line: String = Sim.chat_with_apprentice(aid)
			_open_apprentice_talk_modal(cur_app, line)
	, false, "", Callable(), UiKit.icon_tex("worker"))

func _open_apprentice_modal() -> void:
	_open_modal("Çırak Panosu", "board", "worker")
	var hired: Array = GameState.s.get("apprentices", [])
	if not hired.is_empty():
		for ha in hired:
			var htex: Texture2D = PersonArt.portrait(PersonArt.look_of(ha))
			_add_row_card(Loc.f("[ÇALIŞIYOR] %s — Sv.%d", [ha["name"], int(ha.get("level", 1))]), Loc.f("Moral: %%%d | Günlük Ücret: %d TL | Zeka: %d | Zanaat: %d | Hız: %d", [int(ha.get("morale", 90)), int(ha["dailyWage"]), int(ha["intelligence"]), int(ha["craft"]), int(ha["speed"])]), "Ekipte", Callable(), true, "", Callable(), htex)
	for tpl in Story.hireable():
		var aid: String = tpl["id"]
		var already := false
		for ha in hired:
			if str(ha["id"]) == aid: already = true; break
		if already: continue
		var atex: Texture2D = PersonArt.portrait(PersonArt.look_of(tpl))
		_add_row_card(Loc.f("%s — %d TL", [tpl["name"], int(tpl["hireFee"])]), Loc.f("%s | Günlük: %d TL | Zeka: %d | Zanaat: %d | Hız: %d", [tpl["bio"], int(tpl["dailyWage"]), int(tpl["intelligence"]), int(tpl["craft"]), int(tpl["speed"])]), "İşe Al", func(): if Sim.hire_apprentice(aid): _open_apprentice_modal(), false, "", Callable(), atex)

func _open_otonet_modal() -> void:
	_open_modal("OtoNet — Sıfır araçlar", "board", "car")
	for m in Catalog.CAR_MODELS:
		var mid: String = m["id"]
		var cols: Array = m.get("colors", ["#ffffff"])
		var c0: String = str(cols[0]) if not cols.is_empty() else ""
		var vtex: Texture2D = _veh_thumb_tex(str(m["category"]), mid, -1, c0)
		_add_row_card(
			Loc.f("%s — %d TL", [m["name"], int(m["newPrice"])]),
			Loc.f("%s | Son hız: %d km/s | Kategori: %s", [m["description"], int(float(m["maxSpeed"]) * CarPhysics.KMH), m["category"]]),
			"Satın Al", func(): Sim.buy_car_new(mid, c0),
			false,
			"Test Sürüşü (2 dk)",
			func(): _close_modal(); GameState.start_test_drive(mid, c0, 100.0, str(m["name"])),
			vtex
		)

func _open_used_cars_modal() -> void:
	_open_modal("İkinci El Oto Pazarı", "board", "car")
	for l in GameState.s["usedMarket"]:
		var lid: String = l["id"]
		var mid: String = str(l["modelId"])
		var lcol: String = str(l.get("color", ""))
		var lcond: float = float(l.get("condition", 75.0))
		var lname: String = str(l.get("name", ""))
		var m: Dictionary = Catalog.CAR_MODEL_MAP.get(mid, {})
		var vtex: Texture2D = _veh_thumb_tex(str(m.get("category", "sedan")), mid, -1, lcol)
		_add_row_card(
			Loc.f("%s (%%%d Kondisyon) — %d TL", [lname, int(lcond), int(l["price"])]),
			Loc.f("%d km | %s", [int(l["km"]), l["sellerNote"]]),
			"Satın Al", func(): if Sim.buy_used_car(lid): _open_used_cars_modal(),
			false,
			"Test Sürüşü (2 dk)",
			func(): _close_modal(); GameState.start_test_drive(mid, lcol, lcond, lname),
			vtex
		)

func _open_market_demand_modal() -> void:
	_open_modal("Araç Piyasası — Bugünkü talep", "board", "chart")
	for cat in GameState.s["carDemand"].keys():
		var mult: float = float(GameState.s["carDemand"][cat])
		var lbl: String = str(Catalog.CAR_CATEGORY_LABELS.get(cat, cat))
		var status := "PATLAMA!" if mult >= 1.25 else ("Düşük" if mult <= 0.8 else "Normal")
		_add_row_card(Loc.f("%s: x%.2f (%s)", [lbl, mult, status]), "Talep katsayısı 2 günde bir ve mevsime göre değişir.", "", Callable())

func _open_business_modal(focus_slot_id: String) -> void:
	Business.ensure()
	var slot: Dictionary = Business.by_id(focus_slot_id)
	if slot.is_empty(): _open_business_list(); return
	var st: String = str(slot["status"])
	_open_modal(Loc.f("%s — %s", [Loc.t(slot["name"]), Catalog.get_district_name(slot["district"])]), "board", "shop")
	var again := _open_business_modal.bind(focus_slot_id)
	if st == "vacant":
		_add_row_card(Loc.f("%s — %s", [slot["name"], SLOT_STATES[st]]), Loc.f("Günlük Kira: %d TL | Satın Alma: %d TL", [int(slot["dailyRent"]), int(slot["buyPrice"])]), "", Callable(), false, "", Callable(), UiKit.icon_tex("shop"))
		BusinessBoard.vacant(modal_body, slot, {"rent": func(type: String, buy: bool): if Sim.rent_or_buy_business(focus_slot_id, type, buy): again.call()})
	elif Business.is_mine(slot):
		BusinessBoard.mine(modal_body, slot, {
			"shift": _work_shift.bind(focus_slot_id),
			"fix": _fix_business.bind(focus_slot_id),
			"pay_fix": func(): if Business.fix(slot, true): again.call(),
			"stock": func(): if Business.restock(slot): again.call(),
			"staff": func(): Business.toggle_staff(slot); again.call(),
			"close": func(): Business.close(slot); again.call()})
	else: _add_row_card(Loc.f("%s — %s", [str(slot.get("aiName", slot["name"])), SLOT_STATES.get(st, st)]), "Burayı başkası işletiyor. Boşalırsa tabelası değişir.", "", Callable(), false, "", Callable(), UiKit.icon_tex("shop"))

func _open_business_list() -> void:
	_open_modal("Kiralık ve Satılık Dükkanlar", "board", "shop")
	for slot in GameState.s["businesses"]:
		_add_row_card(Loc.f("%s (%s) — %s", [slot["name"], Catalog.get_district_name(slot["district"]), SLOT_STATES.get(slot["status"], slot["status"])]), Loc.f("Günlük Kira: %d TL | Satın Alma: %d TL", [int(slot["dailyRent"]), int(slot["buyPrice"])]), "Bak", _go.bind(_open_business_list, _open_business_modal.bind(str(slot["id"]))), false, "", Callable(), UiKit.icon_tex("shop"))

## Mesai: dükkanın mini oyunu oynanır, puan kasaya ve itibara yazılır.
func _work_shift(sid: String) -> void:
	var b := Business.by_id(sid)
	var why := Business.shift_block(b)
	if why != "": GameState.notify(why, "warn"); return
	modal_overlay.visible = false
	_play(MiniGames.pick_from("biz_" + str(b["businessType"]), Business.kind(b)["games"]), Business.kind(b)["work"], func(_q):
		Business.work(b, minigame.scene.score)
		_open_business_modal(sid), true)

func _fix_business(sid: String) -> void:
	var b := Business.by_id(sid)
	modal_overlay.visible = false
	_play(Business.kind(b)["fix"], Business.kind(b)["trouble"], func(_q):
		Business.fix(b, false)
		_open_business_modal(sid))

func _open_vinyl_studio_modal(veh_uid: String = "") -> void:
	var vehicles: Array = GameState.s.get("vehicles", [])
	if vehicles.is_empty():
		GameState.notify("Vinil tasarlamak için önce bir araca sahip olmalısın!", "warn")
		return
	var v: Dictionary = GameState.get_vehicle(veh_uid) if veh_uid != "" else GameState.get_active_vehicle()
	if v.is_empty(): v = vehicles[0]
	_open_modal(Loc.f("Vinil Stüdyosu — %s", [v["name"]]), "board", "paint")
	_add_vehicle_picker(vehicles, str(v["uid"]), _open_vinyl_studio_modal)
	var studio := VinylStudioWidget.new()
	studio.custom_minimum_size = Vector2(820, 500)
	modal_body.add_child(studio)
	studio.setup(v)

func _is_tuner_item_installed(v: Dictionary, kind: String, item: Dictionary) -> bool:
	var tm: Dictionary = v.get("tunerMods", {})
	match kind:
		"paint":
			var same_col: bool = str(tm.get("paintColor", v.get("color", ""))).to_lower() == str(item["color"]).to_lower()
			var want_st: String = str(item.get("stripe", "")) if item.get("stripe", null) != null else ""
			var cur_st: String = str(tm.get("stripeColor", "")) if tm.get("stripeColor", null) != null else ""
			return same_col and cur_st.to_lower() == want_st.to_lower()
		"neon", "body":
			return tm.has(item["key"]) and tm[item["key"]] == item["value"]
		"engine":
			return bool(tm.get(item["key"], false))
	return false

func _open_tuner_modal(kind: String, title: String, veh_uid: String = "", preview_id: String = "") -> void:
	var vehicles: Array = GameState.s.get("vehicles", [])
	if vehicles.is_empty(): return
	var v: Dictionary = GameState.get_vehicle(veh_uid) if veh_uid != "" else GameState.get_active_vehicle()
	if v.is_empty(): v = vehicles[0]
	_open_modal(Loc.t(title), "board", {"paint": "paint", "body": "car", "neon": "neon"}.get(kind, "turbo"))
	_add_vehicle_picker(vehicles, str(v["uid"]), func(uid): _open_tuner_modal(kind, title, uid))

	# Canlı satın alma öncesi araç önizleme ekranı (sabit üst panel: kaydırırken araç hep görünür!)
	var prev_btns: Dictionary = {}
	var preview_w := TunerPreviewWidget.new()
	modal_body.add_child(preview_w)
	var reset_btn_labels := func() -> void:
		for k in prev_btns.keys():
			var b: Button = prev_btns[k]
			if is_instance_valid(b):
				b.text = Loc.t("Önizle")
	preview_w.setup(v, kind, reset_btn_labels)

	# Alt katalog listesi: ayrı kaydırmalı alan sayesinde üstteki araç önizlemesi hiç kaybolmaz
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(0, 290)
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	modal_body.add_child(list_scroll)
	var list_box := UiKit.col(6)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(list_box)

	var saved_body: VBoxContainer = modal_body
	modal_body = list_box

	if kind == "paint":
		var vtex: Texture2D = PixelArt.vehicle_tex(v, true)
		_add_row_card(
			"Katmanlı Vinil & Özel Kaplama Stüdyosu",
			"Aracının üzerine katman katman şerit, alev, tribal, yıldız, karbon kaput tasarla (camlar korunur)!",
			"Vinil Stüdyosunu Aç!",
			_go.bind(_open_tuner_modal.bind(kind, title, str(v["uid"]), preview_id), _open_vinyl_studio_modal.bind(str(v["uid"]))),
			false, "", Callable(), vtex
		)

	var list: Array = Catalog.TUNER_PAINT_CATALOG if kind == "paint" else (Catalog.TUNER_BODY_CATALOG if kind == "body" else (Catalog.TUNER_NEON_CATALOG if kind == "neon" else Catalog.TUNER_ENGINE_CATALOG))
	for item in list:
		var iid: String = str(item.get("id", ""))
		var installed: bool = _is_tuner_item_installed(v, kind, item)
		var itex: Texture2D = null
		if kind == "paint":
			itex = _make_swatch_tex(str(item["color"]), str(item.get("stripe", "")) if item.get("stripe", null) != null else "")
		elif kind == "neon" and str(item.get("key", "")) == "underglow":
			itex = _make_swatch_tex(str(item["value"]))
		var buy_cb := func():
			if installed: return
			if int(GameState.s["money"]) < int(item["price"]): GameState.notify("Yetersiz bakiye!", "bad"); return
			GameState.s["money"] = int(GameState.s["money"]) - int(item["price"])
			GameState.record_stat("expenseParts", int(item["price"]))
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
			GameState.notify(Loc.f("%s aracına uygulandı!", [item["name"]]), "good")
			GameState.state_changed.emit()
			_open_tuner_modal(kind, title, str(v["uid"]), "")
		var prev_cb := func():
			preview_w.preview_item(item)
			reset_btn_labels.call()
			if prev_btns.has(iid) and is_instance_valid(prev_btns[iid]):
				(prev_btns[iid] as Button).text = Loc.t("Önizleniyor")
			RetroAudio.click()
		_add_row_card(
			Loc.f("%s — %d TL", [item["name"], int(item["price"])]),
			str(item["desc"]),
			"Takılı ✓" if installed else "Satın Al",
			buy_cb,
			installed,
			"Önizle",
			prev_cb,
			itex
		)
		# Satırın ikinci ("Önizle") düğmesini canlı metin güncellemesi için sakla
		var last_card: Node = list_box.get_child(list_box.get_child_count() - 1)
		if last_card.get_child_count() > 0:
			var row_n: Node = last_card.get_child(0)
			for ch in row_n.get_children():
				if ch is Button and (ch as Button).text == Loc.t("Önizle"):
					prev_btns[iid] = ch
					break

	modal_body = saved_body
	if preview_id != "":
		for pit in list:
			if str(pit.get("id", "")) == preview_id:
				preview_w.preview_item(pit)
				if prev_btns.has(preview_id) and is_instance_valid(prev_btns[preview_id]):
					(prev_btns[preview_id] as Button).text = Loc.t("Önizleniyor")
				break

func _open_trophy_modal() -> void:
	_open_modal("Kupa rafı — Dükkanın gururu", "board", "trophy")
	var v := TrophyShelfView.new()
	modal_body.add_child(v)
	v.setup()

## Görünüm ekranı: berber, giyim, ayakkabı, ayna ve kariyer başlangıcı.
func _open_look_modal(mode: String) -> void:
	_open_modal({"barber": "Ustura Salih — Saç ve sakal", "clothes": "Seda Moda — Kıyafetler", "shoes": "Taban Kundura — Ayakkabılar", "mirror": "Ayna — Görünümün", "wardrobe": "Gardırop — Kıyafetlerin", "race": "Pole Yarış Giyim — Pist kıyafetleri", "create": "Yeni kariyer — Sen nasıl birisin?"}[mode], "board", {"barber": "scissors", "shoes": "shoe", "wardrobe": "wardrobe", "race": "helmet", "mirror": "face"}.get(mode, "shirt"))
	var st := LookStudio.new()
	modal_body.add_child(st)
	st.setup(mode)
	st.bought.connect(func(msg: String): GameState.notify(msg, "good"))
	st.closed.connect(_close_modal)

func _open_junk_dealer_modal() -> void:
	_open_modal("Rıza Hurda — Çıkma parça alım satım", "board", "scrap")
	for up in GameState.s.get("usedParts", []):
		var uid: String = up["uid"]
		var pn: String = Catalog.PART_MAP[up["partId"]]["name"]
		_add_row_card(Loc.f("Çantandan Sat: %s (%%%d)", [pn, int(up["condition"])]), "Hurdacı Rıza nakit alır.", "Sat", func(): if Sim.sell_used_part(uid, 0.42): _open_junk_dealer_modal())
	for item in GameState.s.get("junkDealerStock", []):
		var p: Dictionary = Catalog.PART_MAP[item["partId"]]
		_add_row_card(Loc.f("Satın Al: %s (%%%d) — %d TL", [p["name"], int(item["condition"]), int(item["price"])]), "", "Al", func():
			if int(GameState.s["money"]) >= int(item["price"]):
				GameState.s["money"] = int(GameState.s["money"]) - int(item["price"])
				GameState.record_stat("expenseParts", int(item["price"]))
				GameState.s["parts"][item["partId"]] = int(GameState.s["parts"].get(item["partId"], 0)) + 1
				RetroAudio.cash(); GameState.notify(Loc.f("%s alındı!", [p["name"]]), "good"); GameState.state_changed.emit()
		)

func _open_rival_prices(key: String, title: String) -> void:
	_open_modal(title, "board", "report")
	var rp: Dictionary = GameState.s["rivalPrices"][key]
	for sv in Catalog.SERVICES:
		var sid: String = sv["id"]
		_add_row_card(Loc.f("%s: %d TL", [sv["name"], int(rp.get(sid, sv["marketPrice"]))]), Loc.f("Senin fiyatın: %d TL", [int(GameState.s["servicePrices"].get(sid, sv["marketPrice"]))]), "", Callable())

func _open_npc_modal(npc: Dictionary) -> void:
	_nav.clear()
	if modal_overlay.visible:
		modal_overlay.visible = false
	_set_paused(true)
	RetroAudio.click()
	var b := Story.for_npc(str(npc["id"]), str(GameState.s["currentScene"]))
	if not b.is_empty(): play_story(b); return
	dialogue_box.open_npc(npc, "chat")

# --- Hikaye ------------------------------------------------------------------
var _story_wait: float = 0.0
var _race_asked: String = ""   ## yarım kalan final bu ziyarette soruldu mu

func play_story(b: Dictionary) -> void:
	_set_paused(true)
	if world_stage: world_stage.paused = false
	world_stage.gather_cast(b)
	world_stage.player.scene_lift = 78.0   # kişiler konuşma kutusunun üstünde kalsın
	story_scene.play(b)

## Oyuncu serbestken bölgenin hikaye sahnesi varsa kendiliğinden başlar.
func _story_tick(delta: float) -> void:
	if world_stage == null or GameState.s.is_empty() or story_scene.visible: return
	var scene: String = str(GameState.s["currentScene"])
	if scene != Story.VALLEY: _race_asked = ""
	if GameState.time_paused or title_overlay.visible or modal_overlay.visible or android_phone.visible or Underground.is_racing() or world_stage.arrange_mode or Juice.fade_alpha > 0.05: _story_wait = 0.0; return
	_story_wait += delta
	if _story_wait < 0.7: return
	_story_wait = 0.4
	var b := Story.for_scene(scene)
	if not b.is_empty(): play_story(b); return
	if scene == Story.VALLEY and _race_asked == "" and Story.race_waiting() and Story.race_hour() and str(GameState.s["drivingVehicleUid"]) == Story.DOGAN: _ask_story_race()

func _ask_story_race() -> void:
	_race_asked = "asked"
	_open_modal("Büyük Gece Yarışı — Sisli Viraj", "dark", "flag")
	_add_row_card("Herkes çizgide seni bekliyor", Loc.f("%d tur | Rakipler: %s", [3, ", ".join(Story.GRID.map(func(r: Dictionary) -> String: return Loc.t(r["name"])))]), "Yarışı Başlat", func(): _close_modal(); world_stage.start_story_race())

func _on_story_finished(b: Dictionary) -> void:
	_set_paused(false)
	_story_wait = 0.0
	world_stage.story_cast.clear()
	world_stage.player.scene_lift = 0.0
	if b.get("race", false): world_stage.start_story_race()

func _open_underground_hub(tab: String = "dyno") -> void:
	var v: Dictionary = GameState.get_active_vehicle()
	if v.is_empty() and not GameState.s["vehicles"].is_empty():
		v = GameState.s["vehicles"][0]
	var stars: float = Underground.calc_visual_rating(v)
	var respect: int = Underground.get_respect()
	_open_modal(Loc.f("Yeraltı — %s", [v.get("name", "-")]), "dark", "flame")
	var stat := UiKit.row(6)
	modal_body.add_child(stat)
	stat.add_child(UiKit.tag(Loc.f("Saygı: %d", [respect]), "pink")); stat.add_child(UiKit.tag(Loc.f("Görünüm: %.1f★", [stars]), "blue"))

	_add_tabs([["dyno", "Motor & Dyno", "engine"], ["mag", "Görünüm & Dergi", "mag"], ["league", "Lig", "trophy"], ["track", "Pist", "track"], ["crews", "Ekipler", "flame"]], tab, _open_underground_hub)

	if tab == "dyno":
		var tun: Dictionary = Underground.ensure_tuning(v)
		var stats: Dictionary = Underground.calc_dyno(v)
		var graph := DynoGraphWidget.new()
		graph.custom_minimum_size = Vector2(720, 176)
		graph.peak_hp = float(stats["hp"])
		graph.peak_nm = float(stats["torque"])
		modal_body.add_child(graph)

		_add_row_card(
			Loc.f("Dyno — %d HP, %d Nm", [int(stats["hp"]), int(stats["torque"])]),
			Loc.f("0-100: %.1f sn | Son hız: %d km/s | Turbo: %.0f PSI | Beyin: ×%.2f | Dişli: %.2f", [float(stats["zeroTo100"]), int(stats["topKmh"]), float(tun["boostPsi"]), float(tun["ecuMap"]), float(tun["gearRatio"])]),
			"Dyno testi",
			func():
				var st2 := Underground.calc_dyno(v)
				graph.run_test(float(st2["hp"]), float(st2["torque"]))
				if world_stage: world_stage.trigger_dyno_animation()
		)
		_add_row_card(Loc.f("Turbo basıncı — %.0f PSI", [float(tun["boostPsi"])]), "Basınç arttıkça beygir artar.", "-2 PSI", func(): tun["boostPsi"] = maxf(0.0, float(tun["boostPsi"]) - 2.0); _open_underground_hub("dyno"), false, "+2 PSI", func(): tun["boostPsi"] = minf(24.0, float(tun["boostPsi"]) + 2.0); _open_underground_hub("dyno"))
		_add_row_card(Loc.f("Motor beyni — ×%.2f", [float(tun["ecuMap"])]), "Sert ayar gücü artırır.", "-0.05", func(): tun["ecuMap"] = maxf(0.90, float(tun["ecuMap"]) - 0.05); _open_underground_hub("dyno"), false, "+0.05", func(): tun["ecuMap"] = minf(1.25, float(tun["ecuMap"]) + 0.05); _open_underground_hub("dyno"))
		_add_row_card(Loc.f("Son dişli — %.2f", [float(tun["gearRatio"])]), "Düşük oran son hızı, yüksek oran kalkışı iyileştirir.", "Uzun (-0.05)", func(): tun["gearRatio"] = maxf(0.85, float(tun["gearRatio"]) - 0.05); _open_underground_hub("dyno"), false, "Kısa (+0.05)", func(): tun["gearRatio"] = minf(1.20, float(tun["gearRatio"]) + 0.05); _open_underground_hub("dyno"))

		for sp in Underground.SLRR_PARTS:
			var pid: String = sp["id"]
			var installed: bool = tun.get("parts", []).has(pid)
			_add_row_card(Loc.f("%s (+%d HP) — %d TL", [sp["name"], int(sp["hp"]), Economy.cost(sp["price"])]), sp["desc"], "Takılı" if installed else "Satın Al & Tak", func(): if Underground.install_slrr_part(v, pid): _open_underground_hub("dyno"), installed)

	elif tab == "mag":
		_add_row_card(Loc.f("Görünüm puanı — %.1f★ / 10★", [stars]), "Sanayideki boya, kaporta, neon ve motor atölyelerinden parça taktıkça puan yükselir.", "", Callable())
		var flags: Dictionary = GameState.s["scenarioFlags"]
		for mag in Underground.MAGAZINES:
			var mid: String = mag["id"]
			var done: bool = bool(flags.get("done_" + mid, false))
			_add_row_card(Loc.f("%s (Min %.1f★) %s", [mag["title"], float(mag["min_stars"]), "[ÇEKİLDİ]" if done else ""]), Loc.f("%s | Ödül: +%d TL, +%d Saygı", [mag["desc"], Economy.earn(mag["reward_money"]), int(mag["reward_respect"])]), "Çekildi" if done else "Kapak Çek!", func(): if Underground.shoot_magazine_cover(mid, v): _open_underground_hub("mag"), done)

	elif tab == "league": _fill_league(StreetLeague.state())
	elif tab == "track":
		_add_row_card("Sarıkum Mili", Loc.f("%s %s", [DesertMile.when_text() if DesertMile.road_open() else Loc.t(DesertMile.closed_text()), Loc.t("Davetlisin.") if DesertMile.invited() else Loc.t("Davetiye: Gece Ligi'nde ilk üç.")]), "Çöle git", func(): _close_modal(); SceneRouter.fast_travel(DesertMile.SCENE), not DesertMile.road_open(), "", Callable(), UiKit.icon_tex("desert"))
		_add_row_card("KoçVadisi Pisti", TrackBoard.date_line(), "Piste git", func(): _close_modal(); SceneRouter.fast_travel(TrackDay.SCENE), false, "", Callable(), UiKit.icon_tex("track"))
		for mid in MotorLeague.IDS:
			var there: String = MotorLeague.STRIP if mid == "prodrag" else TrackDay.SCENE
			_add_row_card(Loc.f("%s — %s", [MotorLeague.SERIES[mid]["name"], MotorLeague.CLASSES[MotorLeague.tier_of(mid)]]), Loc.f("Ayak %d/%d, sezonda %d. sıradasın. %s", [int(MotorLeague.state(mid)["round"]) + 1, int(MotorLeague.SERIES[mid]["rounds"]), MotorLeague.my_place(mid), MotorLeague.date_text(mid)]),
				"Piste git", func(): _close_modal(); SceneRouter.fast_travel(there), false, "", Callable(), UiKit.icon_tex(str(MotorLeague.SERIES[mid]["icon"])))
		for t in range(TrackDay.CUPS.size()):
			var cup: Dictionary = TrackDay.CUPS[t]
			_add_row_card(Loc.f("%s%s", [cup["name"], " [KAZANILDI]" if TrackDay.wins(t) > 0 else ""]), Loc.f("%s\nGiriş: %d TL | Birincilik: %d TL | Etap: %d", [cup["desc"], Economy.cost(cup["entry"]), Economy.earn(cup["prizes"][0]), cup["events"].size()]), "", Callable(), false, "", Callable(), UiKit.icon_tex(str(cup["badge"]) if TrackDay.is_open_tier(t) else "lock"))

	elif tab == "crews":
		_add_row_card(Loc.f("Sokak saygınlığın — %d", [respect]), "Ekipleri yenerek ve dergi kapağı çekerek saygı kazan. Yeterli saygıda ruhsatına yarış açılır.", "", Callable())
		for c in Underground.CREWS:
			var locked: bool = respect < int(c["min_respect"])
			var can_ps: bool = respect >= int(c["pink_slip_respect"])
			var bet: int = int(c["bet_min"])
			var blocked: String = Underground.crew_block_reason(c, false)
			var crew_ref: Dictionary = c
			var btex: Texture2D = _veh_thumb_tex("tuner", str(c["car_model"]), -1, str(c.get("color", "")))
			_add_row_card(
				Loc.f("%s — Patron: %s", [c["name"], c["boss"]]),
				Loc.f("%s | Gereken saygı: %d | Ruhsatına: %d%s", [c["desc"], int(c["min_respect"]), int(c["pink_slip_respect"]), "\n" + Loc.t(blocked) if blocked != "" else ""]),
				"Kilitli" if locked else Loc.f("Bahis (%d TL)", [bet]),
				func(): _close_modal(); if world_stage: world_stage.start_crew_race(crew_ref, bet, false),
				locked or blocked != "",
				"RUHSATINA YARIŞ!" if can_ps and Underground.crew_block_reason(c, true) == "" else "",
				func(): _close_modal(); if world_stage: world_stage.start_crew_race(crew_ref, 0, true),
				btex
			)

func _open_bed_modal() -> void:
	_open_modal(Loc.f("Yatak — Saat %s", [GameState.format_time()]), "board", "home")
	var early: bool = float(GameState.s["timeMinutes"]) < 1080.0
	_add_row_card("Uyu ve günü bitir", Loc.t("Sabah 07:00’de tam enerjiyle uyanırsın. Bugünün hesabı kapanır.") + ("\n!" + Loc.t("Gün daha yeni başladı sayılır, emin misin?") if early else ""), "Uyu", _begin_sleep_transition)
	_add_row_card("Biraz kestir", Loc.f("Süre: %d dk | Enerji: +%d", [int(Sim.NAP_MINUTES), int(Sim.NAP_ENERGY)]), "Kestir", func(): _close_modal(); Sim.nap())

func _begin_race_transition(start_cb: Callable) -> void:
	if _race_fading or _sleeping: return
	_race_fading = true
	_close_modal()
	_set_paused(true)
	if get_tree(): get_tree().paused = false
	var tw_out := create_tween()
	tw_out.tween_property(self, "_sleep_fade", 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw_out.finished
	var ok: bool = bool(start_cb.call())
	if world_stage:
		world_stage.paused = true
		if world_stage.player: world_stage.player.input_blocked = true
	await get_tree().create_timer(0.25).timeout
	var tw_in := create_tween()
	tw_in.tween_property(self, "_sleep_fade", 0.0, 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	_race_fading = false
	_set_paused(false)
	if not ok and world_stage:
		world_stage.paused = false

func _begin_tow_fade(mid_cb: Callable) -> void:
	if _sleeping or _race_fading: return
	_race_fading = true
	var tw_out := create_tween()
	tw_out.tween_property(self, "_sleep_fade", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw_out.finished
	mid_cb.call()
	await get_tree().create_timer(0.20).timeout
	var tw_in := create_tween()
	tw_in.tween_property(self, "_sleep_fade", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	_race_fading = false
	_set_paused(false)
	if world_stage and world_stage.player:
		world_stage.player.input_blocked = false

func _begin_sleep_transition() -> void:
	if _sleeping or _race_fading or (world_stage and world_stage.is_tow_active()): return
	_sleeping = true
	_sleep_pending_report.clear()
	_close_modal()
	_set_paused(true)
	if get_tree(): get_tree().paused = false
	var tw_out := create_tween()
	tw_out.tween_property(self, "_sleep_fade", 1.0, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw_out.finished
	Sim.sleep_and_advance_day(false)
	_set_paused(true)
	await get_tree().create_timer(0.45).timeout
	var tw_in := create_tween()
	tw_in.tween_property(self, "_sleep_fade", 0.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw_in.finished
	_sleeping = false
	# Her yeni gün başlangıcında aydınlık sabah görüntüsüyle otomatik kayıt al
	await get_tree().process_frame
	GameState.pending_thumb_image = null
	GameState.save_game("auto", true)
	if not _sleep_pending_report.is_empty():
		var rep := _sleep_pending_report.duplicate(true)
		_sleep_pending_report.clear()
		_open_daily_report(rep)
	else:
		_set_paused(false)

func _on_day_changed_autosave(_d: int, _s: String, _y: int) -> void:
	if _sleeping: return
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.pending_thumb_image = null
	GameState.save_game("auto", true)

func _on_daily_report_ready(rep: Dictionary) -> void:
	if _sleeping:
		_sleep_pending_report = rep
		return
	_open_daily_report(rep)

const END_REASON := {
	"dawn": ["Sabaha kadar ayaktaydın", "Hiç uyumadan sabahı ettin. Biraz yorgun başlıyorsun."],
	"faint_energy": ["Yorgunluktan sızdın", "Gece ayakta kalamadın, komşular seni eve taşıdı. Neyse ki dükkanlar zaten kapalıydı."],
	"faint_hunger": ["Açlıktan bayıldın", "Gece aç karnına yığıldın, komşular seni eve taşıdı. Neyse ki dükkanlar zaten kapalıydı."]
}

func _open_faint_report(rep: Dictionary) -> void:
	_nav.clear()
	_open_modal("Bayıldın!", "board", "alert")
	_add_note(Loc.t("Açlıktan gözün karardı, yere yığıldın. Mahalleli seni eve taşıdı." if rep["cause"] == "hunger" else "Yorgunluktan yere yığıldın. Mahalleli seni eve taşıdı."))
	_add_note(Loc.f("%s ile %s arasında baygındın.", [GameState.format_time(float(rep["from"])), GameState.format_time(float(rep["to"]))]))
	if rep["rows"].is_empty(): return
	_add_section("Sen yokken", "report")
	for r in rep["rows"]:
		var h := UiKit.row(8); modal_body.add_child(h)
		h.add_child(UiKit.icon(r[0])); h.add_child(UiKit.fit(UiKit.label(r[1]), 780.0))

func _open_daily_report(rep: Dictionary) -> void:
	_nav.clear()
	_open_modal(Loc.f("Gün Sonu — %s %d, Yıl %d", [Catalog.SEASON_INFO[rep["season"]]["name"], int(rep["day"]), int(rep["year"])]), "board", "report")
	RetroAudio.cash_register()
	if END_REASON.has(str(rep.get("reason", ""))):
		var why: Array = END_REASON[rep["reason"]]
		_add_section(why[0], "alert"); _add_note(why[1])
	var net := 0
	_add_section("Gelirler", "coin")
	var inc_rows: Array = [
		["wrench", Loc.f("Tamir (%d iş)", [int(rep.get("jobsCompleted", 0))]), int(rep.get("incomeJobs", 0))],
		["car", "Araç ve parça satışı", int(rep.get("incomeSales", 0))],
		["flag", "Yarış ödülleri", int(rep.get("incomeRaces", 0))],
		["shop", "İşletmeler", int(rep.get("incomeBusinesses", 0))],
	]
	if int(rep.get("incomeOther", 0)) > 0:
		inc_rows.append(["star", "Görev ve diğer ödüller", int(rep.get("incomeOther", 0))])
	for r in inc_rows:
		net += int(r[2]); _add_stat(r[0], r[1], int(r[2]))
		if r[0] == "shop" and rep.get("businessRows", []).size() > 0:
			var f := UiKit.flow(4); modal_body.add_child(f)
			for q in rep["businessRows"]: f.add_child(UiKit.tag(Loc.f("%s: %+d TL", [q[0], int(q[1])]), "green" if int(q[1]) >= 0 else "red"))
	_add_section("Giderler", "report")
	var exp_rows: Array = [
		["home", "Kira ve faturalar", int(rep.get("expenseRent", 0))],
		["worker", "Çırak ücreti", int(rep.get("expenseApprentices", 0))],
		["flag", "Yarış giriş ücretleri", int(rep.get("expenseRaces", 0))],
		["box", "Yedek parça ve modifiye", int(rep.get("expenseParts", 0))],
		["fuel", "Yemek ve yakıt", int(rep.get("expenseFoodFuel", 0))],
	]
	if int(rep.get("expenseVehicles", 0)) > 0:
		exp_rows.append(["car", "Araç alımı", int(rep.get("expenseVehicles", 0))])
	if int(rep.get("expenseShop", 0)) > 0:
		exp_rows.append(["shop", "Alışveriş ve dükkan kurulumu", int(rep.get("expenseShop", 0))])
	if int(rep.get("expenseHealth", 0)) > 0:
		exp_rows.append(["alert", "Sağlık ocağı masrafı", int(rep.get("expenseHealth", 0))])
	if int(rep.get("expenseTow", 0)) > 0:
		exp_rows.append(["fuel", "Çekici ücreti", int(rep.get("expenseTow", 0))])
	for r in exp_rows:
		net -= int(r[2]); _add_stat(r[0], r[1], -int(r[2]))
	modal_body.add_child(UiKit.rule())
	_add_stat("star", "Günün karı" if net >= 0 else "Günün zararı", net, true)

func _add_steer_slider() -> void:
	var card := UiKit.panel("card", [12, 8])
	modal_body.add_child(card)
	var v := UiKit.col(6)
	card.add_child(v)
	var top := UiKit.row(10)
	v.add_child(top)
	top.add_child(UiKit.icon("car", 28))
	var tl := UiKit.label("Araç sürüş hassasiyeti")
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	var val_lbl := UiKit.label(Loc.f("%%%d (%s)", [int(round(UiPrefs.steer_sens * 100.0)), UiPrefs.steer_tier()]), UiKit.F, UiKit.MONEY)
	top.add_child(val_lbl)
	var srow := UiKit.row(10)
	v.add_child(srow)
	srow.add_child(UiKit.label("Düşük", UiKit.F, UiKit.SOFT))
	var sl := UiKit.slider(0.30, 1.15, 0.05, UiPrefs.steer_sens)
	sl.value_changed.connect(func(nv: float) -> void:
		UiPrefs.steer_sens = snappedf(clampf(nv, 0.30, 1.15), 0.05)
		val_lbl.text = Loc.f("%%%d (%s)", [int(round(UiPrefs.steer_sens * 100.0)), UiPrefs.steer_tier()])
		UiPrefs.save()
	)
	srow.add_child(sl)
	srow.add_child(UiKit.label("Çok yüksek", UiKit.F, UiKit.SOFT))
	v.add_child(UiKit.body("Eski varsayılan %100 (Yüksek) seviyesindedir. Daha yumuşak ve dengeli direksiyon için çubuğu sola çek."))

func _add_stat(icon_name: String, text: String, amount: int, strong: bool = false) -> void:
	var p := UiKit.panel("card_hot" if strong else "card", [10, 2])
	modal_body.add_child(p)
	var h := UiKit.row(10)
	p.add_child(h)
	h.add_child(UiKit.icon(icon_name))
	var l := UiKit.label(text)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(UiKit.label(Loc.f("%+d TL", [amount]), UiKit.F_BIG if strong else UiKit.F, UiKit.MONEY if amount > 0 else (UiKit.RED if amount < 0 else UiKit.SOFT)))
