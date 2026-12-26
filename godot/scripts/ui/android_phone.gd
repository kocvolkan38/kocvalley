extends ColorRect
class_name AndroidPhoneUI
## 1:1 Port of renderAndroidPhone from src/ui/uiManager.ts + styles.css
## Exact smartphone bezel, punch-hole camera, 6 gradient wallpapers, 4 themes (incl. AMOLED dark apps),
## big clock widget, 58x58 colorful rounded app icon tiles with red badges, and dark #0f1116 Android nav bar.

signal closed
signal open_map_requested
signal open_underground_requested

var current_app: String = "home"

var _bezel: PanelContainer
var _status_time: Label
var _screen_clip: PanelContainer
var _wp_rect: TextureRect
var _screen_vbox: VBoxContainer

const WP_GRADIENTS: Dictionary = {
	"sunset": [Color("#1f3d5c"), Color("#2f5c6b"), Color("#8a5636")],
	"neon": [Color("#12092b"), Color("#45156b"), Color("#d9269d")],
	"forest": [Color("#143627"), Color("#276944"), Color("#68a347")],
	"cyber": [Color("#071929"), Color("#0e4a6b"), Color("#19c3d6")],
	"wood": [Color("#3b2314"), Color("#6b4125"), Color("#b57a45")],
	"dark": [Color("#0d0f14"), Color("#1c212b"), Color("#2a3140")]
}

const THEME_BEZELS: Dictionary = {
	"blue": Color("#14171f"),
	"amoled": Color("#050608"),
	"gold": Color("#2a200e"),
	"tuner": Color("#180a29")
}

const THEME_BORDERS: Dictionary = {
	"blue": Color("#384254"),
	"amoled": Color("#1f232e"),
	"gold": Color("#f2cf66"),
	"tuner": Color("#36f5ff")
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color(0.05, 0.04, 0.03, 0.68)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_shell()

func _style(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 10, pad: int = 8, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw if border != Color.TRANSPARENT else 0)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

func _make_grad_tex(cols: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([cols[0], cols[1], cols[2]])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.1, 0.0)
	tex.fill_to = Vector2(0.9, 1.0)
	tex.width = 64
	tex.height = 128
	return tex

func _build_shell() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(center)

	_bezel = PanelContainer.new()
	_bezel.custom_minimum_size = Vector2(368, 636)
	center.add_child(_bezel)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 0)
	_bezel.add_child(main_v)

	# Android top status bar
	var st_wrap := PanelContainer.new()
	st_wrap.add_theme_stylebox_override("panel", _style(Color("#0f1116"), Color.TRANSPARENT, 0, 6, 0))
	main_v.add_child(st_wrap)
	var st_bar := HBoxContainer.new()
	st_wrap.add_child(st_bar)
	_status_time = Label.new()
	_status_time.text = "07:00"
	_status_time.add_theme_font_size_override("font_size", 12)
	_status_time.add_theme_color_override("font_color", Color.WHITE)
	st_bar.add_child(_status_time)

	var cam := Label.new()
	cam.text = "●"
	cam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cam.add_theme_color_override("font_color", Color("#2c3340"))
	st_bar.add_child(cam)

	var sig := Label.new()
	sig.text = "5G 📶 🔋88%"
	sig.add_theme_font_size_override("font_size", 11)
	sig.add_theme_color_override("font_color", Color("#cfd6e3"))
	st_bar.add_child(sig)

	# Screen area with wallpaper background (use clip_contents, NOT CLIP_CHILDREN_AND_DRAW!)
	_screen_clip = PanelContainer.new()
	_screen_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_screen_clip.clip_contents = true
	main_v.add_child(_screen_clip)

	var scr_stack := Control.new()
	scr_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scr_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_clip.add_child(scr_stack)

	_wp_rect = TextureRect.new()
	_wp_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wp_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wp_rect.stretch_mode = TextureRect.STRETCH_SCALE
	scr_stack.add_child(_wp_rect)

	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scr_stack.add_child(sc)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	sc.add_child(pad)

	_screen_vbox = VBoxContainer.new()
	_screen_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_vbox.add_theme_constant_override("separation", 8)
	pad.add_child(_screen_vbox)

	# Dark #0f1116 Android Navigation Bar (Back / Home / Close)
	var nav_wrap := PanelContainer.new()
	nav_wrap.add_theme_stylebox_override("panel", _style(Color("#0f1116"), Color("#262b36"), 0, 6, 1))
	main_v.add_child(nav_wrap)
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 44)
	nav_wrap.add_child(nav)

	for pair in [["◁", _on_nav_back], ["○", func(): RetroAudio.click(); current_app = "home"; refresh()], ["✕", close_phone]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(54, 30)
		b.add_theme_stylebox_override("normal", _style(Color.TRANSPARENT, Color.TRANSPARENT, 8, 2, 0))
		b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.12), Color.TRANSPARENT, 8, 2, 0))
		b.add_theme_color_override("font_color", Color("#cfd6e3"))
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(pair[1])
		nav.add_child(b)

func open_phone(app: String = "home") -> void:
	current_app = app
	visible = true
	RetroAudio.click()
	refresh()

func close_phone() -> void:
	visible = false
	closed.emit()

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
	var wp_id: String = str(s.get("phoneWallpaper", "sunset"))
	_bezel.add_theme_stylebox_override("panel", _style(THEME_BEZELS.get(theme_id, Color("#14171f")), THEME_BORDERS.get(theme_id, Color("#384254")), 26, 8, 3))
	_status_time.text = GameState.format_time()

	var is_amoled: bool = (theme_id == "amoled")
	if current_app == "home":
		_wp_rect.visible = true
		_wp_rect.texture = _make_grad_tex(WP_GRADIENTS.get(wp_id, WP_GRADIENTS["sunset"]))
		_screen_clip.add_theme_stylebox_override("panel", _style(Color("#1f3d5c"), Color.TRANSPARENT, 0, 0, 0))
	else:
		_wp_rect.visible = false
		_screen_clip.add_theme_stylebox_override("panel", _style(Color("#14171f") if is_amoled else Color("#f2f4f8"), Color.TRANSPARENT, 0, 0, 0))

	for ch in _screen_vbox.get_children():
		ch.queue_free()

	if current_app == "home":
		_render_home(s)
	else:
		_render_app(s, is_amoled)

func _render_home(s: Dictionary) -> void:
	var clk := Label.new()
	clk.text = GameState.format_time()
	clk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clk.add_theme_font_size_override("font_size", 42)
	clk.add_theme_color_override("font_color", Color.WHITE)
	clk.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	_screen_vbox.add_child(clk)

	var sub := Label.new()
	sub.text = "Yıl %d • %s %d • %d TL" % [int(s["year"]), Catalog.SEASON_INFO[s["season"]]["name"], int(s["day"]), int(s["money"])]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	_screen_vbox.add_child(sub)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 8)
	_screen_vbox.add_child(sp)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	_screen_vbox.add_child(grid)

	var offers_cnt := 0
	for v in s.get("vehicles", []):
		if v.has("pendingOffer"): offers_cnt += 1
	var cargo_cnt := 0
	for cb in s.get("cargoBoxes", []):
		if not bool(cb["opened"]): cargo_cnt += 1
	var race_live: bool = float(s["timeMinutes"]) >= 21 * 60 and not bool(s.get("nightRace", {}).get("completedTonight", false))

	var apps := [
		["parts", "📦", "ParçaSepeti", Color("#e67e22"), s.get("pendingOrders", []).size()],
		["otonet", "🚘", "OtoNet", Color("#2980b9"), offers_cnt],
		["evmoda", "🛋", "EvModa", Color("#27ae60"), 0],
		["demand", "📈", "Piyasa", Color("#8e44ad"), 0],
		["race", "🏁", "GeceYarışı", Color("#e74c3c"), 1 if race_live else 0],
		["crews", "🔥", "Çeteler/Dergi", Color("#d81b60"), 0],
		["apprentices", "👷", "Sanayiİlan", Color("#16a085"), 0],
		["businesses", "🏢", "İşletmeler", Color("#c0392b"), 0],
		["cargo", "📬", "Kargolarım", Color("#d68910"), cargo_cnt],
		["map", "🗺", "Haritalar", Color("#f39c12"), 0],
		["quests", "📜", "Görevler", Color("#34495e"), 0],
		["settings", "⚙", "Ayarlar", Color("#607d8b"), 0]
	]

	for ap in apps:
		var cell := VBoxContainer.new()
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		var cnt: int = int(ap[4])
		btn.text = str(ap[1]) + ((" %d" % cnt) if cnt > 0 else "")
		btn.custom_minimum_size = Vector2(60, 58)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var col: Color = ap[3]
		btn.add_theme_stylebox_override("normal", _style(col, Color(1, 1, 1, 0.28), 16, 4, 2))
		btn.add_theme_stylebox_override("hover", _style(col.lightened(0.12), Color.WHITE, 16, 4, 2))
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_font_size_override("font_size", 22)
		var app_id: String = ap[0]
		btn.pressed.connect(func():
			RetroAudio.click()
			if app_id == "map":
				close_phone()
				open_map_requested.emit()
			elif app_id == "crews":
				close_phone()
				open_underground_requested.emit()
			else:
				current_app = app_id
				refresh()
		)
		cell.add_child(btn)
		var lbl := Label.new()
		lbl.text = str(ap[2])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		cell.add_child(lbl)
		grid.add_child(cell)

func _add_app_header(title: String, col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(col, Color.TRANSPARENT, 8, 8, 0))
	_screen_vbox.add_child(p)
	var h := HBoxContainer.new()
	p.add_child(h)
	var back := Button.new()
	back.text = "◀"
	back.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0.22), Color.TRANSPARENT, 6, 4, 0))
	back.add_theme_color_override("font_color", Color.WHITE)
	back.pressed.connect(_on_nav_back)
	h.add_child(back)
	var t := Label.new()
	t.text = " " + title
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_color_override("font_color", Color.WHITE)
	t.add_theme_font_size_override("font_size", 13)
	h.add_child(t)
	var m := Label.new()
	m.text = "%d₺" % int(GameState.s["money"])
	m.add_theme_color_override("font_color", Color("#ffe082"))
	m.add_theme_font_size_override("font_size", 12)
	h.add_child(m)

func _add_card(title: String, sub: String, btn_txt: String, cb: Callable, is_amoled: bool, disabled: bool = false, btn2_txt: String = "", cb2: Callable = Callable(), icon_tex: Texture2D = null, icon_tint: Color = Color.WHITE) -> void:
	var p := PanelContainer.new()
	var card_bg := Color("#1e2330") if is_amoled else Color.WHITE
	var card_brd := Color("#323a4d") if is_amoled else Color("#dce2ec")
	p.add_theme_stylebox_override("panel", _style(card_bg, card_brd, 10, 10, 1))
	_screen_vbox.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	if icon_tex != null:
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.modulate = icon_tint
		tr.custom_minimum_size = Vector2(52, 42)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.add_child(tr)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var l1 := Label.new()
	l1.text = title
	l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l1.add_theme_font_size_override("font_size", 13)
	l1.add_theme_color_override("font_color", Color("#eef2fa") if is_amoled else Color("#1f242e"))
	v.add_child(l1)
	if sub != "":
		var l2 := Label.new()
		l2.text = sub
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", Color("#b7c2d6") if is_amoled else Color("#586375"))
		v.add_child(l2)
	if btn_txt != "" or btn2_txt != "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		if btn_txt != "":
			var b := Button.new()
			b.text = btn_txt
			b.disabled = disabled
			b.add_theme_stylebox_override("normal", _style(Color("#4c9c56") if not disabled else Color("#7f8c8d"), Color("#1f4d25"), 6, 5, 1))
			b.add_theme_stylebox_override("hover", _style(Color("#5cb567"), Color("#1f4d25"), 6, 5, 1))
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
			b.pressed.connect(cb)
			row.add_child(b)
		if btn2_txt != "":
			var b2 := Button.new()
			b2.text = btn2_txt
			b2.add_theme_stylebox_override("normal", _style(Color("#2980b9"), Color("#1b4f72"), 6, 5, 1))
			b2.add_theme_stylebox_override("hover", _style(Color("#3498db"), Color("#1b4f72"), 6, 5, 1))
			b2.add_theme_color_override("font_color", Color.WHITE)
			b2.add_theme_color_override("font_hover_color", Color.WHITE)
			b2.pressed.connect(cb2)
			row.add_child(b2)

func _render_app(s: Dictionary, am: bool) -> void:
	match current_app:
		"parts":
			_add_app_header("ParçaSepeti — Yedek Parça", Color("#d35400"))
			var has_app: bool = s.get("apprentices", []).size() > 0
			for p in Catalog.PARTS:
				var pid: String = p["id"]
				_add_card("%s (Stok: %d)" % [p["name"], int(s["parts"].get(pid, 0))], "%d TL | Kurye ~50dk" % int(p["basePrice"]), "Sipariş (%d₺)" % int(p["basePrice"]), func(): if Sim.order_part(pid, 1, "online"): refresh(), am, false, "Çırak (15dk)" if has_app else "", func(): if Sim.order_part(pid, 1, "apprentice"): refresh())
		"otonet":
			_add_app_header("OtoNet — Sıfır & 90s Tuner", Color("#1b4f72"))
			for v in s.get("vehicles", []):
				var uid: String = v["uid"]
				var cond: int = int(v["condition"])
				var m: Dictionary = Catalog.CAR_MODEL_MAP.get(v["modelId"], {})
				var est: int = int(round(float(m.get("baseUsedPrice", 12000)) * (0.55 + float(cond) / 140.0) * float(s["carDemand"].get(v["category"], 1.0))))
				var vtex: Texture2D = Catalog.get_sprite(PixelArt.get_vehicle_sprite_name(str(v["category"]), str(v["modelId"]), int(v.get("heritageStage", -1))))
				var pcol: String = str(v.get("tunerMods", {}).get("paintColor", v.get("color", "")))
				var vtint: Color = Color.WHITE if pcol == "" else Color.WHITE.lerp(Color(pcol), 0.5)
				if v.has("pendingOffer"):
					var off: Dictionary = v["pendingOffer"]
					_add_card("TEKLİF: %s -> %d TL" % [v["name"], int(off["amount"])], "%s: %s" % [off["buyerName"], off["message"]], "Sat (%d₺)" % int(off["amount"]), func(): if Sim.accept_car_offer(uid): refresh(), am, false, "", Callable(), vtex, vtint)
				elif not bool(v.get("isHeritage", false)):
					_add_card("Garajım: %s (%%%d)" % [v["name"], cond], "Değer: ~%d TL" % est, "İlandan Kaldır" if bool(v.get("forSale", false)) else "İlana Koy", func(): Sim.toggle_car_for_sale(uid, est); refresh(), am, false, "", Callable(), vtex, vtint)
			for m in Catalog.CAR_MODELS:
				if m["category"] == "scooter": continue
				var mid: String = m["id"]
				var cols: Array = m.get("colors", [])
				var c0: String = str(cols[0]) if not cols.is_empty() else ""
				var vtex: Texture2D = Catalog.get_sprite(PixelArt.get_vehicle_sprite_name(str(m["category"]), mid, -1))
				var vtint: Color = Color.WHITE if c0 == "" else Color.WHITE.lerp(Color(c0), 0.5)
				_add_card("%s — %d TL" % [m["name"], int(m["newPrice"])], "%s | Hız: %d" % [m["description"], int(m["maxSpeed"])], "Sipariş Ver", func(): if Sim.buy_car_new(mid): refresh(), am, false, "", Callable(), vtex, vtint)
		"evmoda":
			_add_app_header("EvModa — Online (2 Gün Kargo)", Color("#1e8449"))
			for hi in Catalog.HOME_ITEMS:
				var hid: String = hi["id"]
				var owned: bool = s["ownedHomeItems"].has(hid)
				_add_card("%s — %d TL" % [hi["name"], int(hi["price"])], hi["description"], "Kurulu" if owned else "Satın Al", func(): if Sim.buy_home_item(hid, "online"): refresh(), am, owned, "", Callable(), Catalog.get_sprite(hid))
		"demand":
			_add_app_header("KoçPiyasa — Canlı Talep", Color("#5b2c6f"))
			_add_card("Güncel Akaryakıt", "KoçPetrol: %d TL / Litre" % int(s.get("fuelPricePerLiter", 44)), "", Callable(), am)
			for cat in s["carDemand"].keys():
				var mult: float = float(s["carDemand"][cat])
				_add_card("%s: x%.2f" % [str(Catalog.CAR_CATEGORY_LABELS.get(cat, cat)), mult], "PATLAMA!" if mult >= 1.25 else ("Düşük" if mult <= 0.8 else "Normal"), "", Callable(), am)
		"race":
			_add_app_header("GeceYarışı (21:00–02:00)", Color("#922b21"))
			var nr: Dictionary = s.get("nightRace", {})
			_add_card(str(nr.get("routeName", "Gece Yarışı")), "Bölge: %s | Giriş: %d TL | Ödül: %d TL" % [Catalog.get_district_name(nr.get("scene", "")), int(nr.get("entryFee", 0)), int(nr.get("prizeMoney", 0))], "Bölgeye Git", func(): close_phone(); SceneRouter.fast_travel(nr["scene"]), am)
		"apprentices":
			_add_app_header("Sanayiİlan — Çırak Ekibi", Color("#117864"))
			var hired: Array = s.get("apprentices", [])
			for ha in hired:
				var htex: Texture2D = PixelArt.get_character_texture({"shirt": str(ha.get("shirtColor", "#3b6ea5")), "hair": str(ha.get("hairColor", "#2d241e")), "pants": "#26303d", "skin": "#ecc39e", "dir": "s", "frame": 0, "moving": false})
				_add_card("[ÇALIŞIYOR] %s" % ha["name"], "Sv.%d | Moral: %%%d | Günlük: %d₺" % [int(ha.get("level", 1)), int(ha.get("morale", 90)), int(ha["dailyWage"])], "Ekipte", Callable(), am, true, "", Callable(), htex)
			for tpl in Catalog.APPRENTICE_POOL:
				var aid: String = tpl["id"]
				var already := false
				for ha in hired:
					if str(ha["id"]) == aid: already = true; break
				if already: continue
				var atex: Texture2D = PixelArt.get_character_texture({"shirt": str(tpl.get("shirtColor", "#3b6ea5")), "hair": str(tpl.get("hairColor", "#2d241e")), "pants": "#26303d", "skin": "#ecc39e", "dir": "s", "frame": 0, "moving": false})
				_add_card("%s (%d₺)" % [tpl["name"], int(tpl["hireFee"])], "%s | Günlük: %d₺" % [tpl["bio"], int(tpl["dailyWage"])], "İşe Al", func(): if Sim.hire_apprentice(aid): refresh(), am, false, "", Callable(), atex)
		"businesses":
			_add_app_header("KoçEmlak — İşletmeler", Color("#78281f"))
			for slot in s.get("businesses", []):
				var sid: String = slot["id"]
				_add_card("%s (%s)" % [slot["name"], slot["status"]], "Kira: %d₺/gün | Satın Alma: %d₺" % [int(slot["dailyRent"]), int(slot["buyPrice"])], "Kafe Aç" if slot["status"] == "vacant" else "", func(): if Sim.rent_or_buy_business(sid, "kafe_tost", false): refresh(), am)
		"cargo":
			_add_app_header("Kargolarım", Color("#935116"))
			for cb in s.get("cargoBoxes", []):
				if bool(cb["opened"]): continue
				var cid: String = cb["id"]
				_add_card(str(cb["name"]), "Kapıda!" if bool(cb["delivered"]) else "Yolda (Gün %d)" % int(cb["arrivalDay"]), "Aç" if bool(cb["delivered"]) else "", func(): if Sim.open_cargo_box(cid): refresh(), am)
		"quests":
			_add_app_header("Görev Defteri", Color("#2c3e50"))
			var flags: Dictionary = s.get("scenarioFlags", {})
			for m in Sim.MILESTONES:
				var done: bool = bool(flags.get("done_" + str(m["id"]), false))
				_add_card("%s %s" % [m["title"], "✓" if done else ""], m["hint"], "", Callable(), am)
		"settings":
			_add_app_header("Ayarlar, Tema & Duvar Kağıdı", Color("#4d5656"))
			_add_card("Ses & Müzik", "SFX: %s | Müzik: %s" % ["Kapalı" if RetroAudio.muted else "Açık", "Kapalı" if RetroAudio.music_muted else "Açık"], "SFX Aç/Kapat", func(): RetroAudio.muted = not RetroAudio.muted; refresh(), am, false, "Müzik Aç/Kapat", func(): RetroAudio.music_muted = not RetroAudio.music_muted; refresh())
			_add_card("Erişilebilirlik & Kontroller", "Ekran Sarsıntısı: %s" % ("Azaltılmış" if Juice.reduce_motion else "Normal"), "Sarsıntı Azalt", func(): Juice.reduce_motion = not Juice.reduce_motion; refresh(), am, false, "Dokunmatik Aç/Kapat", func(): s["forceTouchControls"] = not bool(s.get("forceTouchControls", false)); GameState.state_changed.emit(); refresh())
			_add_card("Kayıt Yönetimi", "Mevcut kaydı sakla veya sıfırla.", "Şimdi Kaydet", func(): GameState.save_game(); GameState.notify("Kaydedildi!", "good"), am, false, "Kaydı Sıfırla", func(): GameState.reset_new_game(); GameState.save_game(); close_phone(); SceneRouter.go_to("home_yard", Vector2(11 * 32, 11 * 32), false))
			for th in [["blue", "Klasik Mavi"], ["amoled", "AMOLED Siyah"], ["gold", "Altın"], ["tuner", "90s Tuner"]]:
				var tid: String = th[0]
				_add_card("Tema: " + th[1], "", "Uygula", func(): s["phoneTheme"] = tid; refresh(), am)
			for wp in [["sunset", "Gün Batımı"], ["neon", "Neon Gece"], ["forest", "Orman"], ["cyber", "Siber Mavi"], ["wood", "Ahşap"], ["dark", "Koyu"]]:
				var wid: String = wp[0]
				_add_card("Duvar Kağıdı: " + wp[1], "", "Uygula", func(): s["phoneWallpaper"] = wid; refresh(), am)
