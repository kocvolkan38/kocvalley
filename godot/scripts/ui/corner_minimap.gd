extends Control
class_name CornerMinimap
## Oyunun piksel sanat tasarımına uyumlu köşe haritası:
## - Dış bölgelerin gerçek pişmiş groundArt zemininden net piksel harita üretir
## - Çatılı ve #23150e dış çizgili bina simgeleri, pusula gülü, yönlü oyuncu oku ve parklı araç işareti çizer
## - Yarış sırasında koyu asfalt (hud_dark) görünümüne geçer; tıklayınca Dünya Haritasını açar.

signal map_clicked

const OUT := Color("#23150e")
const PARCHMENT_EDGE := Color("#d9bf8d")
const PARCHMENT_TRIM := Color("#8f6a3c")
const CREAM := Color("#fff3d6")

var _cached_scene: String = ""
var _cached_season: String = ""
var _cached_tex: ImageTexture
var _accum: float = 0.0
var _pulse: float = 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		RetroAudio.click()
		map_clicked.emit()
		accept_event()

func _process(delta: float) -> void:
	_pulse += delta * 4.5
	_accum += delta
	if _accum >= 0.08:
		_accum = 0.0
		queue_redraw()

func _rebuild_cache(sc: Dictionary, season: String) -> void:
	var sid: String = str(sc.get("id", ""))
	_cached_scene = sid
	_cached_season = season
	var mw: int = maxi(1, int(sc.get("width", 40)))
	var mh: int = maxi(1, int(sc.get("height", 30)))
	var iw: int = 168
	var ih: int = 104
	var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)

	var used_ground := false
	var tiles: Array = sc.get("tiles", [])
	var th_n: int = tiles.size()
	var tw_n: int = tiles[0].size() if th_n > 0 else 0
	var gname: String = str(sc.get("groundArt", ""))
	if gname != "":
		var gtex: Texture2D = Catalog.get_sprite(gname)
		if gtex != null:
			var gim: Image = gtex.get_image()
			if gim != null:
				if gim.is_compressed(): gim.decompress()
				var gw: int = gim.get_width()
				var gh: int = gim.get_height()
				var is_desert: bool = str(sc.get("climate", "")) == "desert"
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
							# Statik, net nehir/su çizimi (siyah boşluk yok; ortası açık mavi akıntı şeritli)
							var mid_band: bool = ((x + y) % 7 == 0) or ((x % 9 == 3) and (y % 4 == 1))
							var wc := Color("#5aaad4") if mid_band else Color("#3584b5")
							c = wc.lerp(c, c.a) if c.a > 0.05 else wc
						else:
							var bg := base_bg
							if ((x * 7 + y * 13) % 19) == 0:
								bg = bg.darkened(0.05)
							if c.a < 0.05:
								c = bg
							elif c.a < 0.99:
								c = bg.lerp(c, c.a)
							elif not is_desert and c.g > c.r * 1.08 and c.g > c.b * 1.10:
								if season == "autumn": c = c.lerp(Color("#c47c38"), 0.55)
								elif season == "winter": c = c.lerp(Color("#d9e4ec"), 0.72)
								elif season == "summer": c = c.darkened(0.06)
						c.a = 1.0
						img.set_pixel(x, y, c)
				used_ground = true

	if not used_ground:
		var bg_col := Color("#dcb26c") if str(sc.get("climate", "")) == "desert" else (Color("#d2dee8") if season == "winter" else (Color("#b58948") if season == "autumn" else Color("#79a857")))
		img.fill(bg_col)
		var sx: float = float(iw) / float(mw)
		var sy: float = float(ih) / float(mh)
		for y in range(tiles.size()):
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
						img.set_pixel(xx, yy, Color("#5aaad4") if (t == "water" and (xx + yy) % 7 == 0) else c)

	# Binaları #23150e dış çizgili ve üst kenarı parlak çatılı minyatür bloklar olarak bas
	var bsx: float = float(iw) / float(mw)
	var bsy: float = float(ih) / float(mh)
	for b in sc.get("buildings", []):
		var x0: int = clampi(int(floor(float(b["x"]) * bsx)), 1, iw - 3)
		var y0: int = clampi(int(floor(float(b["y"]) * bsy)), 1, ih - 3)
		var x1: int = clampi(int(ceil((float(b["x"]) + float(b["w"])) * bsx)), x0 + 3, iw - 1)
		var y1: int = clampi(int(ceil((float(b["y"]) + float(b["h"])) * bsy)), y0 + 3, ih - 1)
		var lbl: String = str(b.get("label", "")).to_lower()
		var roof := Color("#c96b38")
		if bool(b.get("isPlayerShop", false)): roof = Color("#3a72b8")
		elif "tuner" in lbl or "neon" in lbl or "boya" in lbl or "dyno" in lbl or "motor" in lbl or "kaporta" in lbl: roof = Color("#6b44a8")
		elif "ev" in lbl or "garaj" in lbl: roof = Color("#b84b32")
		elif "market" in lbl or "lokanta" in lbl: roof = Color("#3e8749")
		var roof_hi: Color = roof.lerp(Color("#fff0cf"), 0.30)
		var roof_lo: Color = roof.lerp(Color("#1d1420"), 0.25)
		for yy in range(y0, y1):
			for xx in range(x0, x1):
				var is_edge: bool = (xx == x0 or xx == x1 - 1 or yy == y0 or yy == y1 - 1)
				if is_edge: img.set_pixel(xx, yy, OUT)
				elif yy == y0 + 1: img.set_pixel(xx, yy, roof_hi)
				elif yy == y1 - 2: img.set_pixel(xx, yy, roof_lo)
				else: img.set_pixel(xx, yy, roof)

	# İnce eskitilmiş harita kenar çerçevesi (world_map.png tarzı)
	for x in range(iw):
		img.set_pixel(x, 0, PARCHMENT_TRIM); img.set_pixel(x, ih - 1, PARCHMENT_TRIM)
		img.set_pixel(x, 1, PARCHMENT_EDGE); img.set_pixel(x, ih - 2, PARCHMENT_EDGE)
	for y in range(ih):
		img.set_pixel(0, y, PARCHMENT_TRIM); img.set_pixel(iw - 1, y, PARCHMENT_TRIM)
		img.set_pixel(1, y, PARCHMENT_EDGE); img.set_pixel(iw - 2, y, PARCHMENT_EDGE)

	_cached_tex = ImageTexture.create_from_image(img)

func _draw() -> void:
	if GameState.s.is_empty(): return
	var sid: String = str(GameState.s["currentScene"])
	var sc: Dictionary = Catalog.get_scene(sid)
	if sc.is_empty() or not bool(sc.get("isExterior", false)):
		return
	var season: String = str(GameState.s.get("season", "spring"))
	if _cached_scene != sid or _cached_season != season or _cached_tex == null:
		_rebuild_cache(sc, season)

	var sz: Vector2 = size
	var ses: RaceSession = Underground.session
	var racing: bool = ses != null and ses.is_running()
	var night: bool = GameState.is_night()

	# Dış çerçeve: gündüz/kasabada ahşap-kağıt (hud), yarışta koyu asfalt (hud_dark)
	draw_style_box(UiKit.box("hud_dark" if racing else "hud"), Rect2(Vector2.ZERO, sz))
	var inner := Rect2(10, 10, sz.x - 20, sz.y - 20)
	draw_rect(inner.grow(2), Color("#17181d") if racing else OUT)
	if _cached_tex:
		var tint := Color(0.76, 0.80, 0.94, 1.0) if (night and not racing) else Color.WHITE
		draw_texture_rect(_cached_tex, inner, false, tint)

	var mw: float = maxf(1.0, float(sc.get("width", 40)))
	var mh: float = maxf(1.0, float(sc.get("height", 30)))
	var to_map := func(p: Vector2) -> Vector2:
		return inner.position + Vector2(clampf(p.x / 32.0 / mw, 0.02, 0.98) * inner.size.x, clampf(p.y / 32.0 / mh, 0.02, 0.98) * inner.size.y)

	# Park halindeki oyuncu araçları (küçük altın işaret)
	var driving_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	if not racing:
		var park: Dictionary = sc.get("parkSpot", {"x": 8, "y": 7})
		var vidx := 0
		for v in GameState.s.get("vehicles", []):
			if str(v["uid"]) == driving_uid or str(v.get("parkedScene", "")) != sid: continue
			var vp: Vector2 = to_map.call(Vector2((float(park["x"]) + vidx * 2.5) * 32.0, float(park["y"]) * 32.0))
			vidx += 1
			_dot(vp, 3, OUT)
			_dot(vp, 2, Color("#f2b83a"))

	# Yarış: ideal rota çizgisi, damalı start noktası ve rakipler
	if racing:
		var line := PackedVector2Array()
		for i in range(0, ses.path.pts.size(), 6): line.append(to_map.call(ses.path.pts[i]))
		if not ses.path.open and not line.is_empty(): line.append(line[0])
		if line.size() >= 2:
			draw_polyline(line, OUT, 4.0)
			draw_polyline(line, Color("#f2b83a"), 2.0)
		var st_p: Vector2 = to_map.call(ses.path.point_at(ses.start_s))
		_dot(st_p, 4, OUT); _dot(st_p, 2, CREAM)
		for c in ses.cars:
			if c.is_player: continue
			var cp: Vector2 = to_map.call(c.pos)
			_dot(cp, 4, OUT)
			_dot(cp, 2, c.neon)
	elif Underground.is_meetup_live(sid):
		var nr: Dictionary = GameState.s["nightRace"]
		var np: Vector2 = to_map.call(Vector2(float(nr["startX"]), float(nr["startY"])) * 32.0)
		var pr: float = 4.0 + sin(_pulse) * 2.0
		draw_arc(np, pr + 2.0, 0.0, TAU, 12, Color("#36e0ee"), 1.5)
		_dot(np, 3, OUT); _dot(np, 2, Color("#36e0ee"))

	# Yönlü oyuncu oku (arabadayken araç açısı, yürürken bakış yönü)
	var ppos: Vector2 = to_map.call(Vector2(float(GameState.s["playerX"]), float(GameState.s["playerY"])))
	var ang: float = _player_angle(driving_uid != "")
	_draw_arrow(ppos, ang)

	# Sağ üstte minik pusula gülü (world_map.png uyumlu)
	var cc := Vector2(inner.end.x - 13.0, inner.position.y + 13.0)
	draw_circle(cc, 9.0, OUT)
	draw_circle(cc, 8.0, Color("#26262f") if racing else Color("#f3e2bd"))
	draw_colored_polygon(PackedVector2Array([cc + Vector2(0, -6), cc + Vector2(-3, 0), cc + Vector2(3, 0)]), Color("#c23b2e"))
	draw_colored_polygon(PackedVector2Array([cc + Vector2(0, 6), cc + Vector2(-3, 0), cc + Vector2(3, 0)]), Color("#7a6852") if not racing else Color("#8d95a1"))
	draw_circle(cc, 1.5, CREAM)

func _player_angle(driving: bool) -> float:
	if driving:
		return float(GameState.s.get("vehicleAngle", 0.0))
	match str(GameState.s.get("playerDir", "s")):
		"e", "right": return 0.0
		"se": return PI * 0.25
		"s", "down": return PI * 0.5
		"sw": return PI * 0.75
		"w", "left": return PI
		"nw": return -PI * 0.75
		"n", "up": return -PI * 0.5
		"ne": return -PI * 0.25
	return PI * 0.5

func _draw_arrow(p: Vector2, ang: float) -> void:
	var f := Vector2.RIGHT.rotated(ang)
	var r := Vector2(-f.y, f.x)
	var tip: Vector2 = p + f * 6.5
	var left: Vector2 = p - f * 4.5 - r * 4.5
	var back: Vector2 = p - f * 2.2
	var right: Vector2 = p - f * 4.5 + r * 4.5
	# Dış çizgi (#23150e) + parlak kırmızı-krem iç dolgu
	var o_pts := PackedVector2Array([p + f * 8.2, p - f * 5.8 - r * 5.8, p - f * 3.0, p - f * 5.8 + r * 5.8])
	draw_colored_polygon(o_pts, OUT)
	var i_pts := PackedVector2Array([tip, left, back, right])
	draw_colored_polygon(i_pts, Color("#e83b2e"))
	draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(2, 2)), CREAM)

func _dot(p: Vector2, r: int, col: Color) -> void:
	draw_rect(Rect2(p.round() - Vector2(r, r), Vector2(r, r) * 2.0), col)
