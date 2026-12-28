class_name LocalMapView
extends VBoxContainer
## Mahalle Haritası: oyuncunun bulunduğu dış bölgenin ayrıntılı yerel haritası.
## İşletmeleri, dükkanları, aktif etkinlikleri, görev noktalarını, yol çıkışlarını,
## parklı araçları ve oyuncunun canlı konumunu portreli küçük konum işaretiyle gösterir.

signal race_info

const OUT := Color("#23150e")
const CREAM := Color("#fff3d6")
const GOLD := Color("#f2b83a")
const PIN_RED := Color("#d3422f")

static var _pin_face_src: Texture2D = null
static var _pin_face_tex: ImageTexture = null

## Oyuncunun portresini yuvarlak kesimli, kompakt bir konum işareti (teardrop pin) içine çizer.
static func draw_player_pin(ci: CanvasItem, tip: Vector2, portrait: Texture2D, t: float = 0.0) -> void:
	var bob: float = roundf(sin(t * 4.5) * 1.5)
	var head := Vector2(roundf(tip.x), roundf(tip.y - 23.0 + bob))
	var tip_p := Vector2(roundf(tip.x), roundf(tip.y + bob * 0.4))
	# Gölge
	ci.draw_circle(Vector2(tip.x, tip.y + 1.0), 6.0, Color(0.08, 0.04, 0.02, 0.40))
	# Dış koyu çerçeveli damla uç (üçgen)
	var tri_out := PackedVector2Array([tip_p, head + Vector2(-12.5, 5.0), head + Vector2(12.5, 5.0)])
	ci.draw_colored_polygon(tri_out, OUT)
	# Dış halka (#23150e), kırmızı gövde, altın şerit, krem iç zemin
	ci.draw_circle(head, 16.5, OUT)
	var tri_in := PackedVector2Array([tip_p + Vector2(0, -3.5), head + Vector2(-9.5, 4.0), head + Vector2(9.5, 4.0)])
	ci.draw_colored_polygon(tri_in, PIN_RED)
	ci.draw_circle(head, 14.5, PIN_RED)
	ci.draw_circle(head, 12.5, GOLD)
	ci.draw_circle(head, 11.0, Color("#f4e6c4"))
	# Yuvarlak kırpılmış oyuncu yüz portresi
	var face := _round_face_tex(portrait)
	if face != null:
		ci.draw_texture_rect(face, Rect2(head - Vector2(11.0, 11.0), Vector2(22.0, 22.0)), false)

static func _round_face_tex(src: Texture2D) -> ImageTexture:
	if src == null: return null
	if _pin_face_src == src and _pin_face_tex != null: return _pin_face_tex
	var im: Image = src.get_image()
	if im == null: return null
	if im.is_compressed(): im.decompress()
	# 64x58 portrede yüz/baş kısmı üst-ortadadır (yaklaşık x=14..50, y=2..38)
	var cw: int = mini(36, im.get_width())
	var ch: int = mini(36, im.get_height())
	var cx0: int = clampi((im.get_width() - cw) / 2, 0, maxi(0, im.get_width() - cw))
	var cy0: int = clampi(2, 0, maxi(0, im.get_height() - ch))
	var crop := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	crop.blit_rect(im, Rect2i(cx0, cy0, cw, ch), Vector2i.ZERO)
	crop.resize(22, 22, Image.INTERPOLATE_NEAREST)
	var rad_sq := 10.5 * 10.5
	for y in range(22):
		for x in range(22):
			var dx := (float(x) + 0.5) - 11.0
			var dy := (float(y) + 0.5) - 11.0
			if dx * dx + dy * dy > rad_sq:
				crop.set_pixel(x, y, Color(0, 0, 0, 0))
	_pin_face_src = src
	_pin_face_tex = ImageTexture.create_from_image(crop)
	return _pin_face_tex

var _scene_id: String = ""
var _sc: Dictionary = {}
var _map_tex: ImageTexture = null
var _pic: Control
var _card: HBoxContainer
var _markers: Array[Dictionary] = []
var _sel_idx: int = -1
var _hover_idx: int = -1
var _t: float = 0.0
var _map_size := Vector2(780.0, 390.0)

func setup() -> LocalMapView:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scene_id = WorldMapView._district()
	_sc = Catalog.get_scene(_scene_id)
	var mw: float = maxf(1.0, float(_sc.get("width", 40)))
	var mh: float = maxf(1.0, float(_sc.get("height", 30)))
	var max_w := 780.0
	var max_h := 386.0
	var sc_ratio: float = minf(max_w / mw, max_h / mh)
	_map_size = Vector2(roundf(mw * sc_ratio), roundf(mh * sc_ratio))

	_build_map_texture()
	_collect_markers()

	var fr := UiKit.panel("inset", [4, 4])
	fr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(fr)

	_pic = Control.new()
	_pic.custom_minimum_size = _map_size
	_pic.clip_contents = true
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pic.mouse_filter = Control.MOUSE_FILTER_STOP
	_pic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pic.draw.connect(_paint)
	_pic.gui_input.connect(_on_pic_input)
	fr.add_child(_pic)

	var card := UiKit.panel("card")
	card.custom_minimum_size.y = 92
	add_child(card)
	_card = UiKit.row(12)
	card.add_child(_card)
	_show_card(-1)
	return self

func _world_to_map(tile_pos: Vector2) -> Vector2:
	var mw: float = maxf(1.0, float(_sc.get("width", 40)))
	var mh: float = maxf(1.0, float(_sc.get("height", 30)))
	return Vector2(clampf(tile_pos.x / mw, 0.02, 0.98) * _map_size.x, clampf(tile_pos.y / mh, 0.02, 0.98) * _map_size.y)

func _build_map_texture() -> void:
	if _sc.is_empty(): return
	var season: String = str(GameState.s.get("season", "spring"))
	var mw: int = maxi(1, int(_sc.get("width", 40)))
	var mh: int = maxi(1, int(_sc.get("height", 30)))
	var iw: int = maxi(160, int(round(_map_size.x * 0.5)))
	var ih: int = maxi(100, int(round(_map_size.y * 0.5)))
	var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)

	var tiles: Array = _sc.get("tiles", [])
	var th_n: int = tiles.size()
	var tw_n: int = tiles[0].size() if th_n > 0 else 0
	var used_ground := false
	var gname: String = str(_sc.get("groundArt", ""))
	if gname != "":
		var gtex: Texture2D = Catalog.get_sprite(gname)
		if gtex != null:
			var gim: Image = gtex.get_image()
			if gim != null:
				if gim.is_compressed(): gim.decompress()
				var gw: int = gim.get_width()
				var gh: int = gim.get_height()
				var is_desert: bool = str(_sc.get("climate", "")) == "desert"
				var base_bg := Color("#dcb26c") if is_desert else (Color("#d2dee8") if season == "winter" else (Color("#b58948") if season == "autumn" else (Color("#6c9c4c") if season == "summer" else Color("#79a857"))))
				for y in range(ih):
					var sy_i: int = clampi(int((float(y) + 0.5) / float(ih) * float(gh)), 0, gh - 1)
					var ty_i: int = clampi(int((float(y) + 0.5) / float(ih) * float(th_n)), 0, maxi(0, th_n - 1))
					for x in range(iw):
						var sx_i: int = clampi(int((float(x) + 0.5) / float(iw) * float(gw)), 0, gw - 1)
						var tx_i: int = clampi(int((float(x) + 0.5) / float(iw) * float(tw_n)), 0, maxi(0, tw_n - 1))
						var tile_t: String = str(tiles[ty_i][tx_i]) if (th_n > 0 and tw_n > 0) else ""
						var c: Color = gim.get_pixel(sx_i, sy_i)
						if tile_t == "water":
							var mid_band: bool = ((x + y) % 8 == 0) or ((x % 11 == 3) and (y % 5 == 1))
							var wc := Color("#5aaad4") if mid_band else Color("#3584b5")
							c = wc.lerp(c, c.a) if c.a > 0.05 else wc
						else:
							var bg := base_bg
							if ((x * 7 + y * 13) % 19) == 0: bg = bg.darkened(0.04)
							if c.a < 0.05: c = bg
							elif c.a < 0.99: c = bg.lerp(c, c.a)
							elif not is_desert and c.g > c.r * 1.08 and c.g > c.b * 1.10:
								if season == "autumn": c = c.lerp(Color("#c47c38"), 0.55)
								elif season == "winter": c = c.lerp(Color("#d9e4ec"), 0.72)
								elif season == "summer": c = c.darkened(0.06)
						c.a = 1.0
						img.set_pixel(x, y, c)
				used_ground = true

	if not used_ground:
		var bg_col := Color("#dcb26c") if str(_sc.get("climate", "")) == "desert" else (Color("#d2dee8") if season == "winter" else (Color("#b58948") if season == "autumn" else Color("#79a857")))
		img.fill(bg_col)
		var sx: float = float(iw) / float(mw)
		var sy: float = float(ih) / float(mh)
		for y in range(th_n):
			var row: Array = tiles[y]
			var py0: int = int(floor(float(y) * sy))
			var py1: int = mini(ih, int(ceil(float(y + 1) * sy)))
			for x in range(row.size()):
				var t: String = str(row[x])
				var c := Color(0, 0, 0, 0)
				if t in ["road", "road_h", "road_v"]: c = Color("#48464d")
				elif t == "sidewalk": c = Color("#aca290")
				elif t == "water": c = Color("#3584b5")
				elif t == "dirt": c = Color("#94795a")
				else: continue
				var px0: int = int(floor(float(x) * sx))
				var px1: int = mini(iw, int(ceil(float(x + 1) * sx)))
				for yy in range(py0, py1):
					for xx in range(px0, px1):
						img.set_pixel(xx, yy, Color("#5aaad4") if (t == "water" and (xx + yy) % 8 == 0) else c)

	# Binaları net çatılı piksel bloklar olarak işle
	var bsx: float = float(iw) / float(mw)
	var bsy: float = float(ih) / float(mh)
	for b in _sc.get("buildings", []):
		var x0: int = clampi(int(floor(float(b["x"]) * bsx)), 1, iw - 4)
		var y0: int = clampi(int(floor(float(b["y"]) * bsy)), 1, ih - 4)
		var x1: int = clampi(int(ceil((float(b["x"]) + float(b["w"])) * bsx)), x0 + 4, iw - 1)
		var y1: int = clampi(int(ceil((float(b["y"]) + float(b["h"])) * bsy)), y0 + 4, ih - 1)
		var lbl: String = str(b.get("label", "")).to_lower()
		var roof := Color("#c96b38")
		if bool(b.get("isPlayerShop", false)): roof = Color("#3a72b8")
		elif "tuner" in lbl or "neon" in lbl or "boya" in lbl or "dyno" in lbl or "motor" in lbl or "kaporta" in lbl or "geniş" in lbl or "krom" in lbl or "morötesi" in lbl or "turbo" in lbl: roof = Color("#6b44a8")
		elif "ev" in lbl or "garaj" in lbl: roof = Color("#b84b32")
		elif "market" in lbl or "lokanta" in lbl or "tencere" in lbl or "çay" in lbl: roof = Color("#3e8749")
		elif "kiralık" in lbl or "dükkan" in lbl: roof = Color("#4a8899")
		var roof_hi: Color = roof.lerp(Color("#fff0cf"), 0.30)
		var roof_lo: Color = roof.lerp(Color("#1d1420"), 0.25)
		for yy in range(y0, y1):
			for xx in range(x0, x1):
				var is_edge: bool = (xx == x0 or xx == x1 - 1 or yy == y0 or yy == y1 - 1)
				if is_edge: img.set_pixel(xx, yy, OUT)
				elif yy == y0 + 1: img.set_pixel(xx, yy, roof_hi)
				elif yy == y1 - 2: img.set_pixel(xx, yy, roof_lo)
				else: img.set_pixel(xx, yy, roof)

	_map_tex = ImageTexture.create_from_image(img)

func _building_icon(lbl: String, is_player_shop: bool) -> String:
	if is_player_shop: return "wrench"
	var lo := lbl.to_lower()
	if "boya" in lo or "krom" in lo: return "paint"
	if "neon" in lo or "morötesi" in lo: return "neon"
	if "turbo" in lo or "dyno" in lo or "motor" in lo: return "turbo"
	if "garaj" in lo or "ev" in lo: return "home"
	if "market" in lo or "lokanta" in lo or "tencere" in lo or "çay" in lo: return "food"
	if "berber" in lo or "ustura" in lo: return "scissors"
	if "moda" in lo or "kundura" in lo: return "shirt"
	if "mobilya" in lo or "kutup" in lo: return "sofa"
	if "petrol" in lo: return "fuel"
	if "hurda" in lo: return "scrap"
	if "parça" in lo or "tarık" in lo: return "box"
	if "pazar" in lo or "galeri" in lo or "kasa" in lo or "oto" in lo: return "car"
	if "pist" in lo or "drag" in lo or "kart" in lo: return "track"
	return "shop"

func _collect_markers() -> void:
	_markers.clear()
	if _sc.is_empty(): return
	Business.ensure()
	var late: bool = ShopHours.is_late() and _scene_id in ["town_center", "industrial_zone"]

	# 1. İşletme slotları (Kiralık / Kiracılı / Senin işletmen)
	var biz_positions: Array[Vector2] = []
	for it in _sc.get("interactables", []):
		if str(it.get("action", "")) != "business_slot": continue
		var slot_id: String = str(it.get("businessSlotId", ""))
		var slot: Dictionary = Business.by_id(slot_id)
		var tp := Vector2(float(it["x"]) + float(it.get("w", 2)) * 0.5, float(it["y"]) + float(it.get("h", 2)) * 0.5)
		biz_positions.append(tp)
		var st: String = str(slot.get("status", "vacant"))
		var bname: String = str(slot.get("name", it.get("label", "İşletme")))
		var tags: Array[String] = []
		var col := Color("#3e8749")
		var desc := ""
		if Business.is_mine(slot):
			var binfo: Dictionary = Business.info(slot)
			bname = str(binfo.get("name", bname))
			tags.append("Senin işletmen")
			col = Color("#f2b83a")
			desc = Loc.f("İtibar: %%%d | Stok: %d | %s", [int(slot.get("rep", 50)), int(slot.get("stock", 0)), "Arıza var!" if bool(slot.get("broken", false)) else "Çalışıyor"])
			if bool(slot.get("broken", false)): tags.append("Arıza!")
		elif st == "vacant":
			tags.append("Kiralık / Satılık")
			col = Color("#46a2c4")
			desc = Loc.f("Günlük kira: %d TL | Satın alma: %d TL", [int(slot.get("dailyRent", 0)), int(slot.get("buyPrice", 0))])
		else:
			bname = str(slot.get("aiName", bname))
			tags.append("Kiracılı")
			col = Color("#8f7a62")
			desc = "Başka bir esnaf işletiyor."
		_markers.append({
			"kind": "business", "pos": _world_to_map(tp), "title": bname, "desc": desc,
			"icon": "shop", "color": col, "tags": tags, "alert": Business.is_mine(slot) and bool(slot.get("broken", false))
		})

	# 2. Binalar ve Dükkanlar
	for b in _sc.get("buildings", []):
		var tp := Vector2(float(b["x"]) + float(b["w"]) * 0.5, float(b["y"]) + float(b["h"]) * 0.5)
		var near_biz := false
		for bp in biz_positions:
			if bp.distance_to(tp) < 3.6: near_biz = true; break
		if near_biz: continue
		var lbl: String = str(b.get("label", ""))
		if lbl == "": continue
		var is_ps: bool = bool(b.get("isPlayerShop", false))
		var ic: String = _building_icon(lbl, is_ps)
		var tags: Array[String] = []
		var desc := "Mahalledeki dükkan ve tesis."
		if is_ps:
			tags.append("Senin dükkanın")
			desc = Loc.f("Mesai 09:00–18:00 • Müşteri sırası: %d", [GameState.s.get("shopQueue", []).size()])
		elif "ev" in lbl.to_lower():
			tags.append("Ev")
			desc = "Dinlen, yemek pişir ve yeni güne uyan."
		elif "garaj" in lbl.to_lower():
			tags.append("Ev Garajı")
			desc = "Aracını park edebilir veya Dede Mirası Doğan SLX'i restore edebilirsin."
		elif late and ic not in ["home", "fuel"]:
			tags.append("Kapalı")
			desc = "Gece saatlerinde kapalı. Sabah 08:00'de açılır."
		else:
			tags.append("Açık")
		_markers.append({
			"kind": "building", "pos": _world_to_map(tp), "title": lbl, "desc": desc,
			"icon": ic, "color": Color("#3a72b8") if is_ps else Color("#c96b38"), "tags": tags
		})

	# 3. Önemli açık alan etkileşimleri (Yakıt pompası, balık iskelesi, pist/drag kayıt, hurdalık)
	for it in _sc.get("interactables", []):
		var act: String = str(it.get("action", ""))
		if act not in ["fuel_pump", "fishing", "track_desk", "kart_desk", "strip_desk", "strip_garage", "desert_desk", "junk_dealer", "used_car_market", "apprentice_board"]:
			continue
		var tp := Vector2(float(it["x"]) + float(it.get("w", 2)) * 0.5, float(it["y"]) + float(it.get("h", 2)) * 0.5)
		var ic: String = str({"fuel_pump": "fuel", "fishing": "fish", "track_desk": "track", "kart_desk": "kart", "strip_desk": "xmas", "strip_garage": "wrench", "desert_desk": "desert", "junk_dealer": "scrap", "used_car_market": "car", "apprentice_board": "worker"}.get(act, "pin"))
		var desc: String = str({
			"fuel_pump": "Basılı tutarak istediğin kadar yakıt doldurabilirsin.",
			"fishing": "Göl kıyısında balık tut, lokantaya sat.",
			"track_desk": "Pist Günü (09:00–21:00) ve serbest antrenman kayıt masası.",
			"kart_desk": "Karting ligi ve kiralık/kişisel kart garajı.",
			"strip_desk": "Pro Drag yarışı kayıt noktası.",
			"strip_garage": "Drag aracı gövde ve parça atölyesi.",
			"desert_desk": "Sarıkum Mili eleme ve hız denemesi çadırı.",
			"junk_dealer": "Çıkma parça alım satım noktası.",
			"used_car_market": "İkinci el araç alım ve 2 dakikalık test sürüşü.",
			"apprentice_board": "Dükkanın için çırak işe al."
		}.get(act, ""))
		_markers.append({
			"kind": "poi", "pos": _world_to_map(tp), "title": str(it.get("label", act)), "desc": desc,
			"icon": ic, "color": Color("#e0982e"), "tags": ["Nokta"]
		})

	# 4. Etkinlikler (Gece Yarışı, Pist Günü / Lig, Hikaye Görevleri)
	var nr: Dictionary = GameState.s.get("nightRace", {})
	if not nr.is_empty() and str(nr.get("scene", "")) == _scene_id and not bool(nr.get("completedTonight", false)):
		var live: bool = Underground.is_meetup_live(_scene_id)
		var tp := Vector2(float(nr.get("startX", 20)), float(nr.get("startY", 14)))
		_markers.append({
			"kind": "event", "pos": _world_to_map(tp), "title": Loc.f("Gece Yarışı: %s", [Loc.t(str(nr.get("routeName", "")))]),
			"desc": "Yarışçılar şu an toplanmış durumda! Organizatörle konuşarak yarışa gir." if live else "Bu gece 21:00'de burada yarış buluşması var.",
			"icon": "flag", "color": Color("#36e0ee") if live else Color("#b86ce0"),
			"tags": ["CANLI ETKİNLİK" if live else "21:00 Etkinliği"], "race_info": true, "pulse": live
		})

	if _scene_id == TrackDay.SCENE:
		var ev_title: String = "Pist Günü (09:00–21:00)" if TrackDay.is_race_day() else ("Rallikros Günü (09:00–20:00)" if MotorLeague.is_open_day("rally") else "Drag Günü (09:00–20:00)")
		_markers.append({
			"kind": "event", "pos": _world_to_map(Vector2(28, 7)), "title": ev_title,
			"desc": TrackBoard.date_line(), "icon": "trophy", "color": GOLD, "tags": ["Bugünün Etkinliği"], "pulse": true
		})

	# Açık hikaye görevleri
	for b in Story.open_beats():
		var at_sc: String = str(b.get("at", {}).get("scene", ""))
		if at_sc == "": continue
		var target_pos := Vector2(-1, -1)
		if at_sc == _scene_id:
			var bid_x: float = float(b.get("at", {}).get("x", float(_sc.get("width", 40)) * 0.5))
			var bid_y: float = float(b.get("at", {}).get("y", float(_sc.get("height", 30)) * 0.5))
			target_pos = Vector2(bid_x, bid_y)
		else:
			for p in _sc.get("portals", []):
				if str(p.get("targetScene", "")) == at_sc:
					target_pos = Vector2(float(p["x"]) + float(p.get("w", 2)) * 0.5, float(p["y"]) + float(p.get("h", 2)) * 0.5)
					break
		if target_pos.x >= 0.0:
			_markers.append({
				"kind": "quest", "pos": _world_to_map(target_pos), "title": Loc.f("Görev: %s", [Loc.t(str(b.get("title", "")))]),
				"desc": Story.hint(b), "icon": "alert", "color": PIN_RED, "tags": ["Aktif Görev"], "pulse": true
			})

	# 5. Parklı oyuncu araçları
	var driving_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	var park: Dictionary = _sc.get("parkSpot", {"x": 8, "y": 7})
	var vidx := 0
	for v in GameState.s.get("vehicles", []):
		if str(v.get("uid", "")) == driving_uid: continue
		var psc: String = str(v.get("parkedScene", ""))
		if psc != _scene_id: continue
		var tp := Vector2(float(park["x"]) + vidx * 2.5, float(park["y"]))
		vidx += 1
		_markers.append({
			"kind": "car", "pos": _world_to_map(tp), "title": str(v.get("name", "Aracın")),
			"desc": Loc.f("Kondisyon: %%%d | Yakıt: %d/%d L", [int(v.get("condition", 100)), int(v.get("fuel", 0)), int(v.get("maxFuel", 50))]),
			"icon": "car", "color": GOLD, "tags": ["Parklı Aracın"]
		})

	# 6. Yol çıkışları (autoTrigger portalları)
	for p in _sc.get("portals", []):
		if not bool(p.get("autoTrigger", false)): continue
		var tp := Vector2(float(p["x"]) + float(p.get("w", 2)) * 0.5, float(p["y"]) + float(p.get("h", 2)) * 0.5)
		var lbl: String = str(p.get("label", Catalog.get_district_name(str(p.get("targetScene", "")))))
		_markers.append({
			"kind": "exit", "pos": _world_to_map(tp), "title": lbl,
			"desc": Loc.f("Sürerek veya yürüyerek %s bölgesine geçiş yolu.", [Catalog.get_district_name(str(p.get("targetScene", "")))]),
			"icon": "right", "color": Color("#8fd86a"), "tags": ["Yol Geçişi"]
		})

func _player_map_pos() -> Vector2:
	var cur: String = str(GameState.s.get("currentScene", ""))
	if cur == _scene_id:
		return _world_to_map(Vector2(float(GameState.s.get("playerX", 0.0)), float(GameState.s.get("playerY", 0.0))) / 32.0)
	# Oyuncu bu mahalledeki bir iç mekandaysa, o iç mekana açılan kapının üstünde göster
	for p in _sc.get("portals", []):
		if str(p.get("targetScene", "")) == cur:
			return _world_to_map(Vector2(float(p["x"]) + float(p.get("w", 2)) * 0.5, float(p["y"]) + float(p.get("h", 2)) * 0.5))
	return _map_size * 0.5

func _on_pic_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var best := _hit_marker(event.position)
		if best != _hover_idx:
			_hover_idx = best
			_pic.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _hit_marker(event.position)
		if hit != -1:
			RetroAudio.click()
			_sel_idx = hit
			_show_card(hit)
			_pic.queue_redraw()

func _hit_marker(pos: Vector2) -> int:
	var best_i := -1
	var best_d := 24.0
	for i in range(_markers.size() - 1, -1, -1):
		var d: float = pos.distance_to(_markers[i]["pos"])
		if d < best_d:
			best_d = d
			best_i = i
	return best_i

func _show_card(idx: int) -> void:
	UiKit.clear(_card)
	if idx < 0 or idx >= _markers.size():
		var ic := UiKit.panel("inset", [8, 8])
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.add_child(UiKit.icon("pin", 48))
		_card.add_child(ic)
		var v := UiKit.col(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_card.add_child(v)
		v.add_child(UiKit.label(Loc.f("Mahalle Haritası — %s", [Catalog.get_district_name(_scene_id)]), UiKit.F_BIG))
		v.add_child(UiKit.body("Haritadaki dükkan, işletme, etkinlik veya yol simgelerine dokunarak ayrıntıları görebilirsin."))
		return
	var m: Dictionary = _markers[idx]
	var ic := UiKit.panel("inset", [8, 8])
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.add_child(UiKit.icon(str(m.get("icon", "pin")), 48))
	_card.add_child(ic)
	var v := UiKit.col(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_card.add_child(v)
	v.add_child(UiKit.label(str(m["title"]), UiKit.F_BIG))
	v.add_child(UiKit.body(str(m["desc"])))
	var tags: Array = m.get("tags", [])
	if not tags.is_empty():
		var f := UiKit.flow(6)
		v.add_child(f)
		for tg in tags:
			var t_str: String = str(tg)
			var tk := "gold" if ("Senin" in t_str or "Etkin" in t_str or "CANLI" in t_str) else ("red" if ("Görev" in t_str or "Arıza" in t_str or "Kapalı" in t_str) else "green")
			f.add_child(UiKit.tag(t_str, tk))
	if bool(m.get("race_info", false)):
		var b := UiKit.button("Yarış bilgisi", "gold", func(): race_info.emit(), "flag")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_card.add_child(b)

func _process(delta: float) -> void:
	_t += delta
	if _pic: _pic.queue_redraw()

func _paint() -> void:
	if _map_tex != null:
		var night: bool = GameState.is_night()
		var tint := Color(0.74, 0.78, 0.94, 1.0) if night else Color.WHITE
		_pic.draw_texture_rect(_map_tex, Rect2(Vector2.ZERO, _map_size), false, tint)

	# İşaretçileri çiz
	for i in range(_markers.size()):
		var m: Dictionary = _markers[i]
		var p: Vector2 = m["pos"]
		var is_sel: bool = (i == _sel_idx)
		var is_hov: bool = (i == _hover_idx)
		var col: Color = m["color"]
		var kind: String = str(m["kind"])
		if bool(m.get("pulse", false)):
			var pr: float = 15.0 + sin(_t * 5.0) * 3.0
			_pic.draw_arc(p, pr, 0.0, TAU, 16, col, 2.5)
		if kind == "exit":
			var txt: String = Loc.t(str(m["title"]))
			var tw: float = maxf(64.0, PixelFont.width(txt) * 1.5 + 14.0)
			var rx: float = clampf(p.x - tw * 0.5, 4.0, _map_size.x - tw - 4.0)
			var ry: float = clampf(p.y - 11.0, 4.0, _map_size.y - 24.0)
			var br := Rect2(rx, ry, tw, 22.0)
			_pic.draw_rect(br.grow(2), OUT)
			_pic.draw_rect(br, Color("#2f4a28") if not (is_sel or is_hov) else Color("#4a7838"))
			UiKit.draw_text(_pic, Vector2(br.position.x, br.position.y + 16.0), txt, 12, CREAM, HORIZONTAL_ALIGNMENT_CENTER, br.size.x)
			continue
		var r: float = 13.0 if (is_sel or is_hov) else 11.0
		_pic.draw_circle(p + Vector2(0, 2), r + 1.0, Color(0, 0, 0, 0.30))
		_pic.draw_circle(p, r + 2.0, GOLD if is_sel else OUT)
		_pic.draw_circle(p, r, col)
		var itex := UiKit.icon_tex(str(m.get("icon", "pin")))
		if itex != null:
			_pic.draw_texture_rect(itex, Rect2(p - Vector2(8, 8), Vector2(16, 16)), false)
		if bool(m.get("alert", false)):
			_pic.draw_circle(p + Vector2(9, -9), 5.0, OUT)
			_pic.draw_circle(p + Vector2(9, -9), 3.5, PIN_RED)
		# Seçili veya üzerine gelinen noktanın kısa adı
		if is_sel or is_hov or kind == "event":
			var lbl: String = Loc.t(str(m["title"]))
			var lw: float = PixelFont.width(lbl) * 1.5 + 12.0
			var lx: float = clampf(p.x - lw * 0.5, 4.0, _map_size.x - lw - 4.0)
			var ly: float = clampf(p.y + r + 4.0, 4.0, _map_size.y - 22.0)
			_pic.draw_rect(Rect2(lx - 1, ly - 1, lw + 2, 20), OUT)
			_pic.draw_rect(Rect2(lx, ly, lw, 18), Color("#23150e", 0.90))
			UiKit.draw_text(_pic, Vector2(lx, ly + 14.0), lbl, 12, GOLD if is_sel else CREAM, HORIZONTAL_ALIGNMENT_CENTER, lw)

	# Oyuncunun canlı konumu: portreli kompakt konum işareti
	var pp: Vector2 = _player_map_pos()
	var face: Texture2D = PersonArt.portrait(PersonArt.from_appearance(GameState.s["appearance"]))
	draw_player_pin(_pic, pp, face, _t)

	# Sağ üstte küçük pusula
	var cc := Vector2(_map_size.x - 20.0, 20.0)
	_pic.draw_circle(cc, 12.0, OUT)
	_pic.draw_circle(cc, 10.5, Color("#f3e2bd"))
	_pic.draw_colored_polygon(PackedVector2Array([cc + Vector2(0, -8), cc + Vector2(-4, 0), cc + Vector2(4, 0)]), PIN_RED)
	_pic.draw_colored_polygon(PackedVector2Array([cc + Vector2(0, 8), cc + Vector2(-4, 0), cc + Vector2(4, 0)]), Color("#7a6852"))
	_pic.draw_circle(cc, 2.0, CREAM)
