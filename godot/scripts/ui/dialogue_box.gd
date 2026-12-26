extends Control
class_name StardewDialogueBox
## Authentic Stardew Valley Bottom-Anchored Dialogue Box (~780x220px):
## - Framed NPC Portrait + Name/Role + 10 Visual Pixel Heart Icons (zero "Kalp: 0" text!)
## - Built-in Tabs: [Sohbet] | [Hediye Ver] | [Tezgah (for Sokakçı Memo)]
## - Leaves >70% of the game world visible above!

signal closed

const WOOD_DARK := Color("#2c180c")
const INK := Color("#2b1a0e")

var _npc: Dictionary = {}
var _active_tab: String = "chat"
var _panel: PanelContainer
var _portrait_rect: TextureRect
var _name_lbl: Label
var _role_lbl: Label
var _hearts_box: HBoxContainer
var _tab_row: HBoxContainer
var _chat_lbl: Label
var _gift_scroll: ScrollContainer
var _gift_grid: GridContainer
var _shop_scroll: ScrollContainer
var _shop_box: VBoxContainer
var _close_btn: Button

var _heart_full_tex: ImageTexture
var _heart_empty_tex: ImageTexture

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_make_heart_textures()
	_build_ui()

func _make_heart_textures() -> void:
	var pat := [
		"0011001100",
		"0111111110",
		"1111111111",
		"1111111111",
		"1111111111",
		"0111111110",
		"0011111100",
		"0001111000",
		"0000110000",
	]
	var full := Image.create(12, 11, false, Image.FORMAT_RGBA8)
	var empty := Image.create(12, 11, false, Image.FORMAT_RGBA8)
	full.fill(Color(0, 0, 0, 0)); empty.fill(Color(0, 0, 0, 0))
	for y in range(pat.size()):
		var row: String = pat[y]
		for x in range(row.length()):
			if row[x] == "1":
				var is_edge: bool = (y == 0 or y == pat.size() - 1 or x == 0 or x == row.length() - 1 or pat[y - 1][x] == "0" or pat[y + 1][x] == "0" or row[x - 1] == "0" or row[x + 1] == "0")
				if is_edge:
					full.set_pixel(x + 1, y + 1, Color("#4a1414"))
					empty.set_pixel(x + 1, y + 1, Color("#5e4636"))
				else:
					var hi: bool = (x <= 3 and y <= 3)
					full.set_pixel(x + 1, y + 1, Color("#ff7b8a") if hi else Color("#e63244"))
					empty.set_pixel(x + 1, y + 1, Color("#cbb89a"))
	_heart_full_tex = ImageTexture.create_from_image(full)
	_heart_empty_tex = ImageTexture.create_from_image(empty)

func _9slice(png: String, ph: int = 12, pv: int = 8) -> StyleBox:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = ph; sb.content_margin_right = ph
	sb.content_margin_top = pv; sb.content_margin_bottom = pv
	match png:
		"panel_parchment":
			sb.bg_color = Color("#f5e7c8"); sb.border_color = Color("#5a3218")
			sb.border_width_left = 3; sb.border_width_right = 3; sb.border_width_top = 3; sb.border_width_bottom = 4
			sb.set_corner_radius_all(9)
			sb.shadow_color = Color(0.08, 0.04, 0.02, 0.42); sb.shadow_size = 6; sb.shadow_offset = Vector2(0, 3)
		"panel_inset":
			sb.bg_color = Color("#fbf2dc"); sb.border_color = Color("#c4a06a")
			sb.set_border_width_all(2); sb.set_corner_radius_all(6)
		"btn_green":
			sb.bg_color = Color("#449450"); sb.border_color = Color("#225229")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
		"btn_red":
			sb.bg_color = Color("#c43f35"); sb.border_color = Color("#691c16")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
		"btn_hover":
			sb.bg_color = Color("#fff3d4"); sb.border_color = Color("#9c5f2d")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
		_:
			sb.bg_color = Color("#f7e8c6"); sb.border_color = Color("#754624")
			sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 3
			sb.set_corner_radius_all(6)
	return sb

func _build_ui() -> void:
	# Subtle bottom dim strip only (top 70% stays crystal clear!)
	var click_bg := ColorRect.new()
	click_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_bg.color = Color(0.03, 0.02, 0.01, 0.20)
	click_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	click_bg.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: close_box())
	add_child(click_bg)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -395
	_panel.offset_right = 395
	_panel.offset_top = -236
	_panel.offset_bottom = -16
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _9slice("panel_parchment", 16, 12))
	add_child(_panel)

	var main_hb := HBoxContainer.new()
	main_hb.add_theme_constant_override("separation", 14)
	_panel.add_child(main_hb)

	# LEFT COLUMN: Framed Stardew Portrait + Name + Role + 10 Visual Hearts!
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(162, 0)
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 4)
	main_hb.add_child(left_col)

	var p_frame := PanelContainer.new()
	p_frame.add_theme_stylebox_override("panel", _9slice("panel_inset", 6, 6))
	left_col.add_child(p_frame)
	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(118, 114)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_frame.add_child(_portrait_rect)

	_name_lbl = Label.new()
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_font_size_override("font_size", 14)
	_name_lbl.add_theme_color_override("font_color", INK)
	left_col.add_child(_name_lbl)

	_role_lbl = Label.new()
	_role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_role_lbl.add_theme_font_size_override("font_size", 11)
	_role_lbl.add_theme_color_override("font_color", Color("#6b4125"))
	left_col.add_child(_role_lbl)

	_hearts_box = HBoxContainer.new()
	_hearts_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hearts_box.add_theme_constant_override("separation", 2)
	left_col.add_child(_hearts_box)

	# RIGHT COLUMN: Tabs ([Sohbet] | [Hediye Ver] | [Tezgah]) + Content Area + Close
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)
	main_hb.add_child(right_col)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 6)
	right_col.add_child(top_bar)
	_tab_row = HBoxContainer.new()
	_tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_row.add_theme_constant_override("separation", 6)
	top_bar.add_child(_tab_row)

	_close_btn = Button.new()
	_close_btn.text = "Kapat [ESC]"
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.add_theme_stylebox_override("normal", _9slice("btn_red", 10, 4))
	_close_btn.add_theme_stylebox_override("hover", _9slice("btn_red", 10, 4))
	_close_btn.add_theme_color_override("font_color", Color.WHITE)
	_close_btn.add_theme_font_size_override("font_size", 11)
	_close_btn.pressed.connect(close_box)
	top_bar.add_child(_close_btn)

	# Chat content
	_chat_lbl = Label.new()
	_chat_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_lbl.add_theme_font_size_override("font_size", 15)
	_chat_lbl.add_theme_color_override("font_color", INK)
	right_col.add_child(_chat_lbl)

	# Gift tab content
	_gift_scroll = ScrollContainer.new()
	_gift_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gift_scroll.visible = false
	right_col.add_child(_gift_scroll)
	_gift_grid = GridContainer.new()
	_gift_grid.columns = 3
	_gift_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gift_grid.add_theme_constant_override("h_separation", 6)
	_gift_grid.add_theme_constant_override("v_separation", 6)
	_gift_scroll.add_child(_gift_grid)

	# Street vendor shop tab content (Sokakçı Memo)
	_shop_scroll = ScrollContainer.new()
	_shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_scroll.visible = false
	right_col.add_child(_shop_scroll)
	_shop_box = VBoxContainer.new()
	_shop_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_box.add_theme_constant_override("separation", 5)
	_shop_scroll.add_child(_shop_box)

func open_npc(npc: Dictionary, initial_tab: String = "chat") -> void:
	_npc = npc
	_active_tab = initial_tab
	visible = true
	_refresh()

func close_box() -> void:
	if not visible: return
	visible = false
	RetroAudio.click()
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close_box()
		get_viewport().set_input_as_handled()

func _refresh() -> void:
	if _npc.is_empty(): return
	var nid: String = str(_npc["id"])
	var hearts: int = clampi(int(GameState.s["npcFriendship"].get(nid, 0)), 0, 10)
	var ptex: Texture2D = Catalog.get_sprite("portrait_" + nid)
	if not ptex:
		ptex = PixelArt.get_character_texture({
			"shirt": str(_npc.get("shirtColor", "#4b86b4")),
			"pants": str(_npc.get("pantsColor", "#26303d")),
			"hair": str(_npc.get("hairColor", "#2b1e16")),
			"skin": str(_npc.get("skinColor", "#ecc39e")),
			"dir": "s", "frame": 0, "moving": false
		})
	_portrait_rect.texture = ptex
	_name_lbl.text = str(_npc["name"])
	_role_lbl.text = str(_npc["role"])

	# Render 10 Crisp Visual Pixel Hearts (zero "Kalp: 0" text!)
	for ch in _hearts_box.get_children(): ch.queue_free()
	for i in range(10):
		var ht := TextureRect.new()
		ht.texture = _heart_full_tex if i < hearts else _heart_empty_tex
		ht.custom_minimum_size = Vector2(13, 12)
		ht.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ht.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hearts_box.add_child(ht)

	# Build tabs
	for ch in _tab_row.get_children(): ch.queue_free()
	var tabs := [["chat", "Sohbet"], ["gift", "Hediye Ver"]]
	if nid == "memo_satici":
		tabs.append(["shop", "Tezgah Menüsü"])
	for t in tabs:
		var b := Button.new()
		b.text = t[1]
		b.focus_mode = Control.FOCUS_NONE
		var tid: String = t[0]
		if tid == _active_tab:
			b.add_theme_stylebox_override("normal", _9slice("btn_green", 12, 5))
			b.add_theme_stylebox_override("hover", _9slice("btn_green", 12, 5))
			b.add_theme_color_override("font_color", Color.WHITE)
		else:
			b.add_theme_stylebox_override("normal", _9slice("btn_normal", 12, 5))
			b.add_theme_color_override("font_color", INK)
		b.pressed.connect(func(): RetroAudio.click(); _active_tab = tid; _refresh())
		_tab_row.add_child(b)

	_chat_lbl.visible = (_active_tab == "chat")
	_gift_scroll.visible = (_active_tab == "gift")
	_shop_scroll.visible = (_active_tab == "shop")

	if _active_tab == "chat":
		var pending_sc: Dictionary = Sim.get_pending_scenario_for_npc(nid)
		if not pending_sc.is_empty():
			var txt := "[GÖREV: %s]\n" % pending_sc["title"]
			for line in pending_sc["dialogueLines"]: txt += str(line) + " "
			_chat_lbl.text = txt
			Sim.complete_scenario(pending_sc)
		else:
			var hr: float = float(GameState.s["timeMinutes"]) / 60.0
			var slot := "morning" if hr < 11.5 else ("day" if hr < 17.5 else ("evening" if hr < 20.5 else "night"))
			var lines: Array = _npc["dialogues"].get(slot, ["Merhaba!"])
			_chat_lbl.text = "“" + str(lines[randi() % lines.size()]) + "”"
	elif _active_tab == "gift":
		for ch in _gift_grid.get_children(): ch.queue_free()
		if bool(GameState.s["npcGiftedToday"].get(nid, false)):
			var done_l := Label.new()
			done_l.text = "Bugün %s için zaten hediye verdin! Yarın tekrar hediye verebilirsin." % _npc["name"]
			done_l.add_theme_color_override("font_color", Color("#6b4125"))
			_gift_grid.add_child(done_l)
		else:
			var any_g := false
			for g in Catalog.GIFT_CATALOG:
				var gid: String = g["id"]
				var cnt: int = int(GameState.s["parts"].get(gid, 0)) if g["source"] == "part" else int(GameState.s["pantry"].get(gid, 0))
				if cnt > 0:
					any_g = true
					var gb := Button.new()
					gb.text = "%s (x%d)" % [g["name"], cnt]
					gb.focus_mode = Control.FOCUS_NONE
					gb.custom_minimum_size = Vector2(178, 36)
					gb.add_theme_stylebox_override("normal", _9slice("btn_hover", 8, 5))
					gb.add_theme_color_override("font_color", INK)
					gb.pressed.connect(func():
						if Sim.give_gift_to_npc(_npc, gid):
							_active_tab = "chat"
							_refresh()
					)
					_gift_grid.add_child(gb)
			if not any_g:
				var emp := Label.new()
				emp.text = "Çantanda hediye edilebilecek parça veya yiyecek yok. Market veya Parçacı'dan alabilirsin!"
				emp.add_theme_color_override("font_color", Color("#6b4125"))
				_gift_grid.add_child(emp)
	elif _active_tab == "shop":
		for ch in _shop_box.get_children(): ch.queue_free()
		var v_src := "street_morning" if float(GameState.s["timeMinutes"]) < 16 * 60 else "street_night"
		for f in Catalog.FOODS:
			if f["source"] == v_src:
				var fid: String = f["id"]
				var hb := HBoxContainer.new()
				var fl := Label.new()
				fl.text = "%s — %d TL (+%d Enerji, +%d Tokluk)" % [f["name"], int(f["price"]), int(f["energy"]), int(f["hunger"])]
				fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				fl.add_theme_color_override("font_color", INK)
				hb.add_child(fl)
				var bb := Button.new()
				bb.text = "Al & Ye"
				bb.focus_mode = Control.FOCUS_NONE
				bb.add_theme_stylebox_override("normal", _9slice("btn_green", 10, 4))
				bb.add_theme_color_override("font_color", Color.WHITE)
				bb.pressed.connect(func(): Sim.buy_food(fid))
				hb.add_child(bb)
				_shop_box.add_child(hb)
