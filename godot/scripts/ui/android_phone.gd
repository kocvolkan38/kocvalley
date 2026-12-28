extends ColorRect
class_name AndroidPhoneUI
## Oyuncunun telefonu: ana ekran, uygulamalar, 4 kasa rengi ve 6 duvar kağıdı.

signal closed
signal open_map_requested
signal open_underground_requested
signal open_settings_requested
signal open_league_requested
signal open_track_requested
signal tow_requested(veh_uid: String)

var current_app: String = "home"
var _bezel: PanelContainer
var _status_time: Label
var _app_bg: ColorRect
var _wp_rect: TextureRect
var _head: VBoxContainer
var _scroll: ScrollContainer
var _screen_vbox: VBoxContainer
var _night: bool = false
var _shown_app: String = ""

const WP_GRADIENTS: Dictionary = {
	"sunset": [Color("#1f3d5c"), Color("#2f5c6b"), Color("#8a5636")],
	"neon": [Color("#12092b"), Color("#45156b"), Color("#d9269d")],
	"forest": [Color("#143627"), Color("#276944"), Color("#68a347")],
	"cyber": [Color("#071929"), Color("#0e4a6b"), Color("#19c3d6")],
	"wood": [Color("#3b2314"), Color("#6b4125"), Color("#b57a45")],
	"dark": [Color("#0d0f14"), Color("#1c212b"), Color("#2a3140")]
}

const THEME_BEZELS: Dictionary = {"blue": Color("#9fc4e8"), "amoled": Color("#6c6f7a"), "gold": Color("#ffd46b"), "tuner": Color("#ff8fe0")}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.05, 0.04, 0.03, 0.62)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_shell()

func _make_wallpaper(cols: Array) -> ImageTexture:
	var im := Image.create(86, 150, false, Image.FORMAT_RGB8)
	var bayer := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	var ramp: Array[Color] = []
	for i in range(7): ramp.append(cols[0].lerp(cols[1], i / 3.0) if i <= 3 else cols[1].lerp(cols[2], (i - 3) / 3.0))
	for y in range(150):
		for x in range(86):
			var t: float = (y / 149.0) * 6.0
			im.set_pixel(x, y, ramp[mini(6, int(t) + (1 if fmod(t, 1.0) > (bayer[(y % 4) * 4 + x % 4] + 0.5) / 16.0 else 0))])
	# Vadi silueti
	for x in range(86):
		var h1: int = int(24 + sin(x * 0.09) * 9 + sin(x * 0.21 + 1.0) * 4); var h2: int = int(12 + sin(x * 0.13 + 2.0) * 6)
		for y in range(150 - h1, 150): im.set_pixel(x, y, cols[0].darkened(0.15) if y >= 150 - h2 else cols[0].lerp(cols[1], 0.35).darkened(0.1))
	return ImageTexture.create_from_image(im)

func _build_shell() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_bezel = UiKit.panel("phone", [12, 12])
	_bezel.custom_minimum_size = Vector2(380, 664)
	center.add_child(_bezel)
	var v := UiKit.col(0)
	_bezel.add_child(v)

	var st := UiKit.panel("inset_dark", [10, 3])
	v.add_child(st)
	var sh := UiKit.row(6)
	st.add_child(sh)
	_status_time = UiKit.label("07:00", UiKit.F, Color.WHITE)
	_status_time.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(_status_time)
	sh.add_child(UiKit.label("Vadicell 5G", UiKit.F, UiKit.NIGHT_SOFT))
	var bat := UiKit.bar("green", 12)
	bat.custom_minimum_size.x = 30; bat.size_flags_horizontal = Control.SIZE_SHRINK_END; bat.value = 80.0
	sh.add_child(bat)

	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.clip_contents = true
	v.add_child(stack)
	_app_bg = ColorRect.new()
	_app_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(_app_bg)
	_wp_rect = UiKit.picture(null, Vector2.ZERO)
	_wp_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wp_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	stack.add_child(_wp_rect)
	var main := UiKit.col(0)
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(main)
	_head = UiKit.col(0)
	main.add_child(_head)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 10
	main.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m in ["left", "right", "top", "bottom"]: pad.add_theme_constant_override("margin_" + m, 10)
	_scroll.add_child(pad)
	_screen_vbox = UiKit.col(8)
	pad.add_child(_screen_vbox)

	var nav_p := UiKit.panel("inset_dark", [10, 5])
	v.add_child(nav_p)
	var nav := UiKit.row(20)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_p.add_child(nav)
	for pair in [["left", _on_nav_back], ["home", func(): current_app = "home"; refresh()], ["cross", close_phone]]:
		var b := UiKit.button("", "dark", pair[1], pair[0])
		b.custom_minimum_size = Vector2(84, 40)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if pair[0] == "left": b.add_theme_color_override("icon_normal_color", Color(6, 6, 6)); b.add_theme_color_override("icon_hover_color", Color(7, 7, 7))
		nav.add_child(b)

func open_phone(app: String = "home") -> void:
	current_app = app
	visible = true
	RetroAudio.click()
	refresh()

func close_phone() -> void:
	visible = false
	closed.emit()

func go_back() -> void: _on_nav_back()

func _on_nav_back() -> void:
	RetroAudio.click()
	if current_app != "home":
		current_app = "home"
		refresh()
	else:
		close_phone()

func refresh() -> void:
	if GameState.s.is_empty(): return
	var s: Dictionary = GameState.s
	var theme_id: String = str(s.get("phoneTheme", "blue"))
	_bezel.add_theme_stylebox_override("panel", UiKit.box("phone", [12, 12], THEME_BEZELS.get(theme_id, Color.WHITE)))
	_status_time.text = GameState.format_time()
	_night = theme_id in ["amoled", "tuner"]
	_app_bg.color = Color("#1b1b23") if _night else Color("#e6d9bb")
	_wp_rect.visible = current_app == "home"
	var keep: int = _scroll.scroll_vertical if current_app == _shown_app else 0
	_shown_app = current_app
	UiKit.clear(_screen_vbox); UiKit.clear(_head)
	if current_app == "home":
		_wp_rect.texture = _make_wallpaper(WP_GRADIENTS.get(str(s.get("phoneWallpaper", "sunset")), WP_GRADIENTS["sunset"]))
		_render_home(s)
	else: _render_app(s)
	await get_tree().process_frame
	if is_instance_valid(_scroll): _scroll.scroll_vertical = keep

func _render_home(s: Dictionary) -> void:
	var clk := UiKit.label(GameState.format_time(), 64, Color.WHITE)
	clk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clk.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	clk.add_theme_constant_override("shadow_offset_x", 4); clk.add_theme_constant_override("shadow_offset_y", 4)
	_screen_vbox.add_child(clk)
	var sub := UiKit.flow(6)
	sub.alignment = FlowContainer.ALIGNMENT_CENTER
	_screen_vbox.add_child(sub)
	sub.add_child(UiKit.tag(Loc.f("%s %d, Yıl %d", [Catalog.SEASON_INFO[s["season"]]["name"], int(s["day"]), int(s["year"])]), "gray"))
	sub.add_child(UiKit.tag(Loc.money(int(s["money"])), "green"))
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	_screen_vbox.add_child(gap)

	var offers := 0
	for v in s.get("vehicles", []):
		if v.has("pendingOffer"): offers += 1
	var cargo := 0
	for cb in s.get("cargoBoxes", []):
		if not bool(cb["opened"]): cargo += 1
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4); grid.add_theme_constant_override("v_separation", 10)
	_screen_vbox.add_child(grid)
	var stranded_badge := 0
	var lf_v: Dictionary = GameState.low_fuel_vehicle()
	if not lf_v.is_empty() and float(lf_v.get("fuel", 0.0)) <= 0.05:
		stranded_badge = 1
	for ap in [
		["parts", "box", "ParçaSepeti", Color("#f0a44e"), s.get("pendingOrders", []).size()], ["otonet", "car", "OtoNet", Color("#8fc6ef"), offers], ["evmoda", "sofa", "EvModa", Color("#8fd6a0"), 0],
		["demand", "chart", "Piyasa", Color("#d9c0ee"), 0], ["race", "flag", "Sokak Ligi", Color("#ef8a7c"), 1 if Underground.is_meetup_live() else 0], ["crews", "flame", "Ekipler", Color("#4a3a63"), 0],
		["apprentices", "worker", "Çıraklar", Color("#7fcfc0"), 0], ["businesses", "shop", "Emlak", Color("#f2cf7a"), 0], ["cargo", "mail", "Kargolarım", Color("#c99a6a"), cargo],
		["tow", "fuel", "Çekici", Color("#e89a3c"), stranded_badge], ["map", "map", "Harita", Color("#a8d58a"), 0], ["quests", "quest", "Görevler", Color("#7d96b5"), 0], ["settings", "gear", "Ayarlar", Color("#c6ccd6"), 0]
	]:
		var cell := UiKit.col(2)
		cell.custom_minimum_size.x = 109
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(64, 64)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var c: Color = ap[3]
		for st in [["normal", c], ["hover", c.lightened(0.25)], ["pressed", c.darkened(0.2)]]: b.add_theme_stylebox_override(st[0], UiKit.box("tile", [4, 4], st[1]))
		b.icon = UiKit.icon_tex(ap[1])
		b.add_theme_constant_override("icon_max_width", 48)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var id: String = ap[0]
		b.pressed.connect(func():
			RetroAudio.click()
			_launch(id))
		cell.add_child(b)
		if int(ap[4]) > 0:
			var badge := UiKit.tag(str(ap[4]), "red")
			b.add_child(badge)
			badge.position = Vector2(46, -8)
		var l := UiKit.fit(UiKit.label(ap[2], UiKit.F, Color.WHITE), 109)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6)); l.add_theme_constant_override("shadow_offset_x", 2); l.add_theme_constant_override("shadow_offset_y", 2)
		cell.add_child(l)
		grid.add_child(cell)

func _launch(id: String) -> void:
	var out: Dictionary = {"map": open_map_requested, "crews": open_underground_requested, "settings": open_settings_requested}
	if out.has(id):
		close_phone()
		out[id].emit()
		return
	current_app = id
	refresh()

func _add_app_header(title: String, icon_name: String, col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box("tile", [10, 4], col))
	_head.add_child(p)
	var h := UiKit.row(8)
	p.add_child(h)
	h.add_child(UiKit.icon(icon_name))
	var t := UiKit.label(title)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.clip_text = true
	h.add_child(t)
	h.add_child(UiKit.tag(Loc.money(int(GameState.s["money"])), "green"))

func _add_card(title: String, sub: String, btn_txt: String, cb: Callable, disabled: bool = false, btn2_txt: String = "", cb2: Callable = Callable(), icon_tex: Texture2D = null, icon_tint: Color = Color.WHITE) -> void:
	var p := UiKit.panel("card_dark" if _night else "card")
	_screen_vbox.add_child(p)
	var h := UiKit.row(8)
	p.add_child(h)
	if UiKit.is_portrait(icon_tex): h.add_child(UiKit.portrait(icon_tex, 1, _night))
	elif icon_tex != null: h.add_child(UiKit.picture(icon_tex, Vector2(80, 48) if icon_tex.get_width() == 80 else Vector2(64, 48), icon_tint))
	var v := UiKit.col(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var parts := Loc.t(title).split(" — ")
	var l := UiKit.label(parts[0], UiKit.F, UiKit.CREAM if _night else UiKit.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if parts.size() > 1:
		var tg := UiKit.tag(parts[1], "gold")
		tg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(tg)
	if sub != "": v.add_child(UiKit.body(Loc.t(sub).replace(" | ", "  •  "), UiKit.NIGHT_SOFT if _night else UiKit.SOFT))
	if btn_txt != "" or btn2_txt != "":
		var r := UiKit.flow(6)
		v.add_child(r)
		if btn_txt != "":
			var b := UiKit.button(btn_txt, "green", cb)
			b.disabled = disabled
			r.add_child(b)
		if btn2_txt != "": r.add_child(UiKit.button(btn2_txt, "gold", cb2))

func _render_app(s: Dictionary) -> void:
	match current_app:
		"parts":
			_add_app_header("ParçaSepeti", "box", Color("#f0a44e"))
			var has_app: bool = s.get("apprentices", []).size() > 0
			for p in Catalog.PARTS:
				var pid: String = p["id"]
				_add_card(Loc.f("%s — Stok: %d", [p["name"], int(s["parts"].get(pid, 0))]), "Kurye yaklaşık 50 dakikada getirir.", Loc.f("Al: %d TL", [Sim.part_price(pid)]), func(): if Sim.order_part(pid, 1, "online"): refresh(), false, "Çırak (15dk)" if has_app else "", func(): if Sim.order_part(pid, 1, "apprentice"): refresh())
		"otonet":
			_add_app_header("OtoNet", "car", Color("#8fc6ef"))
			for v in s.get("vehicles", []):
				var uid: String = v["uid"]
				var cond: int = int(v["condition"])
				var m: Dictionary = Catalog.CAR_MODEL_MAP.get(v["modelId"], {})
				var est: int = int(round(Economy.resale(m.get("baseUsedPrice", 12000)) * (0.55 + float(cond) / 140.0) * float(s["carDemand"].get(v["category"], 1.0))))
				var vtex: Texture2D = PixelArt.vehicle_tex(v, true)
				if v.has("pendingOffer"):
					var off: Dictionary = v["pendingOffer"]
					_add_card(Loc.f("%s — Teklif: %d TL", [v["name"], int(off["amount"])]), Loc.f("%s: %s", [off["buyerName"], off["message"]]), Loc.f("Sat: %d TL", [int(off["amount"])]), func(): if Sim.accept_car_offer(uid): refresh(), false, "", Callable(), vtex)
				elif not bool(v.get("isHeritage", false)):
					_add_card(Loc.f("%s — Garajında, %%%d", [v["name"], cond]), Loc.f("Değer: ~%d TL", [est]), "İlandan Kaldır" if bool(v.get("forSale", false)) else "İlana Koy", func(): Sim.toggle_car_for_sale(uid, est); refresh(), false, "", Callable(), vtex)
			for m in Catalog.CAR_MODELS:
				if m["category"] == "scooter": continue
				var mid: String = m["id"]
				var cols: Array = m.get("colors", [])
				var c0: String = str(cols[0]) if not cols.is_empty() else ""
				var vtex: Texture2D = PixelArt.paint(PixelArt.side_of(PixelArt.get_vehicle_sprite_name(str(m["category"]), mid, -1)), c0)
				_add_card(Loc.f("%s — %d TL", [m["name"], int(m["newPrice"])]), Loc.f("%s | Son hız: %d km/s", [m["description"], int(float(m["maxSpeed"]) * CarPhysics.KMH)]), "Sipariş Ver", func(): if Sim.buy_car_new(mid): refresh(), false, "Test (2 dk)", func(): close_phone(); GameState.start_test_drive(mid, c0, 100.0, str(m["name"])), vtex)
		"evmoda":
			_add_app_header("EvModa", "sofa", Color("#8fd6a0"))
			for hi in Catalog.HOME_ITEMS:
				var hid: String = hi["id"]
				var owned: bool = s["ownedHomeItems"].has(hid)
				_add_card(Loc.f("%s — %d TL", [hi["name"], int(hi["price"])]), hi["description"], "Kurulu" if owned else "Satın Al", func(): if Sim.buy_home_item(hid, "online"): refresh(), owned, "", Callable(), Catalog.get_sprite(str(hi["sprite"])))
		"demand":
			_add_app_header("Piyasa", "chart", Color("#d9c0ee"))
			_add_card("Güncel Akaryakıt", Loc.f("Vadi Petrol: %d TL / Litre", [int(s.get("fuelPricePerLiter", 44))]), "", Callable())
			for cat in s["carDemand"].keys():
				var mult: float = float(s["carDemand"][cat])
				_add_card(Loc.f("%s: x%.2f", [str(Catalog.CAR_CATEGORY_LABELS.get(cat, cat)), mult]), "PATLAMA!" if mult >= 1.25 else ("Düşük" if mult <= 0.8 else "Normal"), "", Callable())
		"race":
			_add_app_header("Sokak Ligi", "flag", Color("#ef8a7c"))
			var nr: Dictionary = s["nightRace"]
			var st: Dictionary = StreetLeague.state()
			var race_done: bool = bool(nr["completedTonight"])
			_add_card(StreetLeague.race_line(nr), Loc.f("%s\n%s, %d tur\nGiriş: %d TL | Ödül: %d TL%s", [nr["routeName"], Catalog.get_district_name(str(nr["scene"])), int(nr["laps"]), int(nr["entryFee"]), int(nr["prizeMoney"]), "\nBu gece tamamlandı." if race_done else ""]), "" if race_done else "Bölgeye Git", func(): close_phone(); SceneRouter.fast_travel(str(nr["scene"])), false, "", Callable(), UiKit.icon_tex(str(StreetLeague.league_of(st)["badge"])))
			_add_card("KoçVadisi Pisti", TrackBoard.date_line(), "Pist Kupaları", func(): close_phone(); open_track_requested.emit(), false, "", Callable(), UiKit.icon_tex("track"))
			_add_card("Puan durumu", LeagueBoard.status_line(st), "Tam Tablo", func(): close_phone(); open_league_requested.emit())
			var box := UiKit.panel("inset_dark", [6, 6])
			_screen_vbox.add_child(box)
			box.add_child(LeagueBoard.table(StreetLeague.standings(st), true, not bool(st["champion"])))
			for rv in nr["rivals"]:
				_add_card(Loc.f("Bu geceki rakip: %s", [rv["name"]]), str(Catalog.CAR_MODEL_MAP[str(rv["modelId"])]["name"]), "", Callable())
		"apprentices":
			_add_app_header("Çıraklar", "worker", Color("#7fcfc0"))
			var hired: Array = s.get("apprentices", [])
			for ha in hired:
				var htex: Texture2D = PersonArt.portrait(PersonArt.look_of(ha))
				_add_card(Loc.f("%s — Ekipte", [ha["name"]]), Loc.f("Sv.%d | Moral: %%%d | Günlük: %d TL", [int(ha.get("level", 1)), int(ha.get("morale", 90)), int(ha["dailyWage"])]), "Ekipte", Callable(), true, "", Callable(), htex)
			for tpl in Story.hireable():
				var aid: String = tpl["id"]
				var already := false
				for ha in hired:
					if str(ha["id"]) == aid: already = true; break
				if already: continue
				var atex: Texture2D = PersonArt.portrait(PersonArt.look_of(tpl))
				_add_card(Loc.f("%s — %d TL", [tpl["name"], int(tpl["hireFee"])]), Loc.f("%s | Günlük: %d TL", [tpl["bio"], int(tpl["dailyWage"])]), "İşe Al", func(): if Sim.hire_apprentice(aid): refresh(), false, "", Callable(), atex)
		"businesses":
			_add_app_header("Emlak", "shop", Color("#f2cf7a"))
			for slot in s.get("businesses", []):
				var sid: String = slot["id"]
				if Business.is_mine(slot):
					Business.ensure()
					var need: Array = Business.need(slot)
					var full: bool = int(slot["stock"]) >= Business.MAX_STOCK
					_add_card(Loc.f("%s — %s", [Business.info(slot)["name"], GameHUD.SLOT_STATES[slot["status"]]]), (Loc.t(need[1]) + " | " if not need.is_empty() else "") + Loc.f("İtibar: %%%d | Malzeme: %d/%d | Dün: %+d TL", [int(slot["rep"]), int(slot["stock"]), Business.MAX_STOCK, int(slot.get("lastDailyProfit", 0))]) + ("" if full else " | " + Loc.f("Kargo ücreti: %d TL", [Business.restock_cost(slot, true)])), "" if full else "Kargoyla doldur", func(): if Business.restock(slot, true): refresh(), false, "Eleman çıkar" if slot["staff"] else "Eleman al", func(): Business.toggle_staff(slot); refresh())
					continue
				_add_card(Loc.f("%s — %s", [slot["name"], GameHUD.SLOT_STATES.get(slot["status"], slot["status"])]), Loc.f("Kira: %d TL/gün | Satın Alma: %d TL", [int(slot["dailyRent"]), int(slot["buyPrice"])]), "Kafe Aç" if slot["status"] == "vacant" else "", func(): if Sim.rent_or_buy_business(sid, "kafe_tost", false): refresh())
		"cargo":
			_add_app_header("Kargolarım", "mail", Color("#c99a6a"))
			for cb in s.get("cargoBoxes", []):
				if bool(cb["opened"]): continue
				var cid: String = cb["id"]
				_add_card(str(cb["name"]), "Kapıda!" if bool(cb["delivered"]) else Loc.f("Yolda (Gün %d)", [int(cb["arrivalDay"])]), "Aç" if bool(cb["delivered"]) else "", func(): if Sim.open_cargo_box(cid): refresh())
		"tow":
			_add_app_header("Yol Yardım / Çekici", "fuel", Color("#e89a3c"))
			var fee: int = Sim.tow_fee()
			var money_now: int = int(s.get("money", 0))
			var has_money: bool = money_now >= fee
			var cur_sc: Dictionary = Catalog.get_scene(str(s.get("currentScene", "")))
			var is_ext: bool = bool(cur_sc.get("isExterior", false))
			var in_race: bool = Underground.session != null and Underground.session.is_running()
			_add_card(Loc.f("Vadi Çekici — %d TL", [fee]), "Bulunduğun yerden aracını çekiciye yükleyip Vadi Petrol benzinliğine götürür.", "", Callable())
			if not has_money:
				var warn_p := UiKit.panel("inset_dark" if _night else "card_hot", [10, 8])
				_screen_vbox.add_child(warn_p)
				var wv := UiKit.col(4)
				warn_p.add_child(wv)
				wv.add_child(UiKit.label("Yeterli bakiyeniz bulunmamaktadır.", UiKit.F, UiKit.RED))
				wv.add_child(UiKit.body(Loc.f("Çekici ücreti %d TL, mevcut bakiyeniz %d TL.", [fee, money_now]), UiKit.NIGHT_SOFT if _night else UiKit.SOFT))
			if in_race:
				_add_card("Yarış esnasında çağrılamaz", "Önce yarışı bitirmen gerekir.", "", Callable())
			elif not is_ext:
				_add_card("Yalnızca açık alanda çağrılır", "Çekiciyi çağırmak için dışarıdaki aracının yanında olmalısın.", "", Callable())
			else:
				var cands: Array = []
				var drv_uid: String = str(s.get("drivingVehicleUid", ""))
				if drv_uid != "":
					var av := GameState.get_active_vehicle()
					if not av.is_empty() and not bool(av.get("isTestDrive", false)) and not av.has("guest"):
						cands.append(av)
				for v in s.get("vehicles", []):
					var uid: String = str(v.get("uid", ""))
					if uid == drv_uid: continue
					if str(v.get("parkedScene", "")) != str(s.get("currentScene", "")): continue
					if bool(v.get("isHeritage", false)) and int(v.get("heritageStage", 0)) < 5: continue
					cands.append(v)
				if cands.is_empty():
					_add_card("Bu bölgede aracın yok", "Çekici çağırmak için aracının bulunduğu bölgede olmalısın.", "", Callable())
				else:
					for v in cands:
						var uid: String = str(v["uid"])
						var fl: float = float(v.get("fuel", 0.0))
						var mf: float = float(v.get("maxFuel", 50.0))
						var odo: float = GameState.ensure_vehicle_odometer(v)
						var vtex: Texture2D = PixelArt.vehicle_tex(v, true)
						var sub_txt := Loc.f("Yakıt: %d/%d L%s | %.1f km", [int(ceil(fl)), int(mf), " (BOŞ!)" if fl <= 0.05 else "", odo])
						_add_card(str(v["name"]), sub_txt, Loc.f("Çekici Çağır (%d TL)", [fee]), func():
							if int(GameState.s.get("money", 0)) < Sim.tow_fee():
								GameState.notify("Yeterli bakiyeniz bulunmamaktadır.", "bad")
								refresh()
								return
							close_phone()
							tow_requested.emit(uid)
						, not has_money, "", Callable(), vtex)
		"quests":
			_add_app_header("Görevler", "quest", Color("#9db4d0"))
			var sb := Story.main_beat()
			if not sb.is_empty(): _add_card(Loc.f("Bölüm %d: %s", [Story.data()["main"].find(Story.chapter_of(sb)) + 1, Story.chapter_of(sb)["title"]]), Story.hint(sb), "", Callable(), false, "", Callable(), UiKit.icon_tex("notebook"))
			for q in Story.quests():
				if q["id"] != "story_" + str(sb.get("id", "")): _add_card(q["title"], q["hint"], "", Callable(), false, "", Callable(), UiKit.icon_tex(q["icon"]))
			var flags: Dictionary = s.get("scenarioFlags", {})
			for m in Sim.MILESTONES:
				var done: bool = bool(flags.get("done_" + str(m["id"]), false))
				_add_card(Loc.f("%s %s", [m["title"], "✓" if done else ""]), m["hint"], "", Callable())

## Büyük arayüz boyutunda telefon ekrana sığacak kadar kısalır.
func fit_height(h: float) -> void: _bezel.custom_minimum_size.y = minf(664.0, h - 16.0)
