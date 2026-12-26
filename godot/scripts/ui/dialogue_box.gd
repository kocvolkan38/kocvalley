extends Control
class_name StardewDialogueBox
## Ekranın altında konuşma penceresi: portre, isim, kalpler ve Sohbet / Hediye / Tezgah sekmeleri.

signal closed
signal rematch_requested

var _npc: Dictionary = {}
var _active_tab: String = "chat"
var _portrait_rect: TextureRect
var _name_lbl: Label
var _role_lbl: Label
var _hearts_on: Label
var _hearts_off: Label
var _tab_row: HBoxContainer
var _chat_lbl: Label
var _list_scroll: ScrollContainer
var _list: VBoxContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()

func _build_ui() -> void:
	var click_bg := ColorRect.new()
	click_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_bg.color = Color(0.03, 0.02, 0.01, 0.20)
	click_bg.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: close_box())
	add_child(click_bg)

	var panel := UiKit.panel("board")
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -430; panel.offset_right = 430; panel.offset_top = -276; panel.offset_bottom = -14
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var h := UiKit.row(16)
	panel.add_child(h)

	var left := UiKit.col(4)
	left.custom_minimum_size = Vector2(170, 0)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(left)
	var frame := UiKit.panel("inset", [6, 6])
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(frame)
	_portrait_rect = UiKit.picture(null, Vector2(128, 116))
	frame.add_child(_portrait_rect)
	_name_lbl = UiKit.label("")
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_name_lbl)
	_role_lbl = UiKit.body("")
	_role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_role_lbl)
	var hearts := UiKit.row(2)
	hearts.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(hearts)
	_hearts_on = UiKit.label("", UiKit.F, Color("#d9334a"))
	_hearts_off = UiKit.label("", UiKit.F, Color("#cbb48c"))
	hearts.add_child(_hearts_on); hearts.add_child(_hearts_off)

	var right := UiKit.col(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	var top := UiKit.row(6)
	right.add_child(top)
	_tab_row = UiKit.row(4)
	_tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_tab_row)
	var shut := UiKit.button("Kapat", "red", close_box)
	shut.set_meta("start", true)   # gamepadde A sohbeti kapatır
	top.add_child(shut)

	_chat_lbl = UiKit.body("", UiKit.INK)
	_chat_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_lbl.add_theme_font_size_override("font_size", 18)
	right.add_child(_chat_lbl)
	_list_scroll = ScrollContainer.new()
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_list_scroll)
	_list = UiKit.col(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_scroll.add_child(_list)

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
	_portrait_rect.texture = PersonArt.portrait(PersonArt.look_of(_npc))
	_name_lbl.text = Loc.t(_npc["name"])
	_role_lbl.text = Loc.t(_npc["role"])
	_hearts_on.text = "♥".repeat(hearts); _hearts_on.visible = hearts > 0
	_hearts_off.text = "♥".repeat(10 - hearts); _hearts_off.visible = hearts < 10

	UiKit.clear(_tab_row)
	var tabs := [["chat", "Sohbet", "chat"], ["gift", "Hediye ver", "gift"]]
	if nid == "memo_satici": tabs.append(["shop", "Tezgah", "food"])
	if nid == "simsek_usta" and str(GameState.s["currentScene"]) == Story.VALLEY and Story.can_rematch(): tabs.append(["race", "Rövanş", "flag"])
	for t in tabs:
		var tid: String = t[0]
		_tab_row.add_child(UiKit.button(t[1], "tab_on" if tid == _active_tab else "tab", func():
			if tid == "race": close_box(); rematch_requested.emit(); return
			_active_tab = tid; _refresh(), t[2]))

	_chat_lbl.visible = _active_tab == "chat"
	_list_scroll.visible = _active_tab != "chat"
	UiKit.clear(_list)
	match _active_tab:
		"chat": _show_chat(nid)
		"gift": _show_gifts(nid)
		"shop": _show_stall()

func _show_chat(nid: String) -> void:
	var warm: Dictionary = Story.new_heart_line(nid)   # kalp eşiği yeni geçildiyse özel söz
	var known: Array = Story.known_heart_lines(nid)
	if warm.is_empty() and not known.is_empty() and randf() < 0.3: warm = known[randi() % known.size()]
	_portrait_rect.texture = PersonArt.portrait_mood(PersonArt.look_of(_npc), str(warm.get("mood", "calm")))
	if not warm.is_empty(): _chat_lbl.text = "“" + Loc.t(warm["say"]) + "”"
	else:
		var hr: float = float(GameState.s["timeMinutes"]) / 60.0
		var slot := "morning" if hr < 11.5 else ("day" if hr < 17.5 else ("evening" if hr < 20.5 else "night"))
		var lines: Array = _npc["dialogues"].get(slot, ["Merhaba!"])
		_chat_lbl.text = "“" + Loc.t(lines[randi() % lines.size()]) + "”"
	_chat_lbl.visible_ratio = 0.0
	create_tween().tween_property(_chat_lbl, "visible_ratio", 1.0, 0.012 * _chat_lbl.text.length())

func _show_gifts(nid: String) -> void:
	if bool(GameState.s["npcGiftedToday"].get(nid, false)):
		_list.add_child(UiKit.body(Loc.f("Bugün %s için zaten hediye verdin. Yarın yine verebilirsin.", [_npc["name"]])))
		return
	var f := UiKit.flow(6)
	_list.add_child(f)
	for g in Catalog.GIFT_CATALOG:
		var gid: String = g["id"]
		var cnt: int = int(GameState.s["parts"].get(gid, 0)) if g["source"] == "part" else int(GameState.s["pantry"].get(gid, 0))
		if cnt <= 0: continue
		f.add_child(UiKit.button(Loc.f("%s ×%d", [g["name"], cnt]), "cream", func():
			if Sim.give_gift_to_npc(_npc, gid):
				_active_tab = "chat"
				_refresh()))
	if f.get_child_count() == 0:
		_list.add_child(UiKit.body("Çantanda hediye edilecek bir şey yok. Bereket Market veya Tarık Yedek Parça’dan alabilirsin."))

func _show_stall() -> void:
	var src := "street_morning" if float(GameState.s["timeMinutes"]) < 16 * 60 else "street_night"
	for fo in Catalog.FOODS:
		if fo["source"] != src: continue
		var fid: String = fo["id"]
		var h := UiKit.row(8)
		_list.add_child(h)
		var f := UiKit.flow(6)
		h.add_child(f)
		f.add_child(UiKit.label(fo["name"]))
		f.add_child(UiKit.chip(Loc.f("Enerji: +%d", [int(fo["energy"])])))
		f.add_child(UiKit.chip(Loc.f("Tokluk: +%d", [int(fo["hunger"])])))
		h.add_child(UiKit.button(Loc.f("Al: %d TL", [int(fo["price"])]), "green", func(): Sim.buy_food(fid)))
