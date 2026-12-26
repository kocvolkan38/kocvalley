extends Node
## 1:1 Port of src/art/pixelArt.ts — Stardew-Valley 16x16 pixel-art tiles, auto-road details,
## 24x28 customizable characters, 20x18 village pets, buildings, vehicles, and shop furniture.

const TILE: int = 32

var _tile_cache: Dictionary = {}
var _char_cache: Dictionary = {}
var _pet_cache: Dictionary = {}

func _px(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	for yy in range(maxi(0, y), mini(ih, y + h)):
		for xx in range(maxi(0, x), mini(iw, x + w)):
			img.set_pixel(xx, yy, col)

func hue_shift(hex: String, lum_delta: float) -> Color:
	var c := Color(hex)
	var r: float = clampf(c.r + (lum_delta * (1.06 if lum_delta > 0.0 else 1.12)) / 255.0, 0.0, 1.0)
	var g: float = clampf(c.g + (lum_delta * 1.0) / 255.0, 0.0, 1.0)
	var b: float = clampf(c.b + (lum_delta * 0.72) / 255.0, 0.0, 1.0)
	return Color(r, g, b, c.a)

func get_tile_texture(tile_type: String, season: String, variant: int = 0) -> Texture2D:
	# Prefer high-res Nano Banana 64x64 Stardew pixel-art tiles where available!
	var nb_map := {
		"grass": "nb_tile_grass_" + season,
		"dirt": "nb_tile_dirt",
		"road": "nb_tile_asphalt",
		"road_h": "nb_tile_asphalt",
		"road_v": "nb_tile_asphalt",
		"sidewalk": "nb_tile_cobble",
		"wood_floor": "nb_tile_wood_floor",
		"shop_floor": "nb_tile_shop_floor",
		"concrete": "nb_tile_shop_floor"
	}
	if nb_map.has(tile_type):
		var nb_tex: Texture2D = Catalog.get_sprite(str(nb_map[tile_type]))
		if nb_tex:
			return nb_tex

	var v: int = posmod(variant, 8)
	var key := "%s_%s_%d" % [tile_type, season, v]
	if _tile_cache.has(key):
		return _tile_cache[key]

	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var s_info: Dictionary = Catalog.SEASON_INFO.get(season, Catalog.SEASON_INFO.get("spring", {}))
	var ground_hex: String = str(s_info.get("groundColor", "#6ca651"))

	match tile_type:
		"grass":
			var base := Color(ground_hex)
			var dark := hue_shift(ground_hex, -16)
			var deep := hue_shift(ground_hex, -28)
			var hi := hue_shift(ground_hex, 16)
			_px(img, 0, 0, 16, 16, base)
			if v % 2 == 0:
				_px(img, 1, 2, 5, 3, hi)
				_px(img, 9, 10, 5, 3, dark)
			else:
				_px(img, 8, 2, 6, 3, hi)
				_px(img, 2, 11, 5, 3, dark)
			var draw_blade := func(bx: int, by: int):
				_px(img, bx, by, 1, 2, deep)
				_px(img, bx + 1, by + 1, 1, 1, dark)
				_px(img, bx + 2, by, 1, 2, dark)
				_px(img, bx + 1, by - 1, 1, 1, hi)
			if v == 0:
				draw_blade.call(2, 4); draw_blade.call(10, 11)
			elif v == 1:
				draw_blade.call(11, 3); draw_blade.call(4, 12)
			elif v == 2:
				draw_blade.call(6, 7)
				if season == "spring":
					_px(img, 2, 11, 3, 1, Color("#fff8e0"))
					_px(img, 3, 10, 1, 3, Color("#fff8e0"))
					_px(img, 3, 11, 1, 1, Color("#f0be3c"))
					_px(img, 12, 4, 2, 2, Color("#ffb5d1"))
				elif season == "summer":
					_px(img, 3, 10, 2, 2, Color("#ffe052"))
					_px(img, 11, 5, 2, 1, Color("#fff399"))
				elif season == "autumn":
					_px(img, 3, 11, 2, 1, Color("#d65a24"))
					_px(img, 4, 12, 1, 1, Color("#f0a22e"))
					_px(img, 11, 4, 2, 1, Color("#b83227"))
				else:
					_px(img, 2, 9, 4, 2, Color("#eef7fc"))
					_px(img, 3, 11, 3, 1, Color("#a9c4d6"))
					_px(img, 11, 3, 2, 1, Color("#ffffff"))
			elif v == 3:
				draw_blade.call(3, 3); draw_blade.call(11, 12)
				if season == "spring":
					_px(img, 10, 5, 2, 2, Color("#a3d9ff"))
					_px(img, 11, 5, 1, 1, Color("#ffffff"))
				elif season == "autumn":
					_px(img, 9, 5, 2, 2, Color("#e8932c"))
			elif v == 4:
				draw_blade.call(8, 5)
			elif v == 5:
				draw_blade.call(4, 9); draw_blade.call(12, 6)
			elif v == 6 and season == "winter":
				_px(img, 4, 5, 5, 2, Color("#ffffff"))
				_px(img, 5, 7, 4, 1, Color("#b3cde0"))
			else:
				draw_blade.call(7, 11)
		"dirt":
			_px(img, 0, 0, 16, 16, Color("#cc9d62"))
			_px(img, 1, 2, 4, 2, Color("#dba96b"))
			_px(img, 10, 9, 4, 2, Color("#b5844a"))
			_px(img, 3 + (v % 5), 11, 2, 2, Color("#996d3c"))
			_px(img, 3 + (v % 5), 11, 1, 1, Color("#e3ba82"))
			_px(img, 11 - (v % 4), 3, 2, 1, Color("#a87944"))
			if season == "winter":
				_px(img, 0, 0, 16, 2, Color("#e1eef5"))
				_px(img, 2, 2, 5, 1, Color("#cde0eb"))
		"road", "road_h", "road_v":
			_px(img, 0, 0, 16, 16, Color("#464b57"))
			_px(img, (v * 3) % 13, (v * 5) % 13, 2, 1, Color("#3b404b"))
			_px(img, (v * 7 + 4) % 14, (v * 3 + 6) % 14, 1, 1, Color("#585e6e"))
			_px(img, (v * 5 + 9) % 14, (v * 7 + 2) % 14, 1, 1, Color("#353944"))
			if v == 3:
				_px(img, 5, 4, 3, 1, Color("#333742"))
				_px(img, 7, 5, 2, 1, Color("#333742"))
		"sidewalk":
			_px(img, 0, 0, 16, 16, Color("#877968"))
			var stones := [
				[1, 1, 6, 6, "#d4c6b0"],
				[8, 1, 7, 6, "#c7b8a1"],
				[1, 8, 4, 7, "#c2b29b"],
				[6, 8, 5, 7, "#d9cbb6"],
				[12, 8, 3, 7, "#c9b9a3"]
			]
			for st in stones:
				_px(img, st[0], st[1], st[2], st[3], Color(st[4]))
				_px(img, st[0], st[1], st[2], 1, hue_shift(st[4], 16))
				_px(img, st[0], st[1] + st[3] - 1, st[2], 1, hue_shift(st[4], -16))
		"concrete":
			_px(img, 0, 0, 16, 16, Color("#8e949e"))
			_px(img, 0, 0, 16, 1, Color("#a7adb8"))
			_px(img, 0, 15, 16, 1, Color("#717782"))
			_px(img, 15, 0, 1, 16, Color("#717782"))
			_px(img, 3 + (v % 4), 5, 2, 1, Color("#7d838d"))
			_px(img, 10, 10 + (v % 3), 2, 1, Color("#a4aab5"))
		"wood_floor":
			_px(img, 0, 0, 16, 16, Color("#bd7f42"))
			for row in range(4):
				var y := row * 4
				var tone := "#c48647" if row % 2 == 0 else "#b5763a"
				_px(img, 0, y, 16, 3, Color(tone))
				_px(img, 0, y, 16, 1, hue_shift(tone, 14))
				_px(img, 0, y + 3, 16, 1, Color("#7a4a21"))
				var joint := (row * 6 + 3) % 14
				_px(img, joint, y, 1, 4, Color("#7a4a21"))
				_px(img, (joint + 4) % 14, y + 1, 3, 1, Color("#d69958"))
		"shop_floor":
			_px(img, 0, 0, 16, 16, Color("#6e7580"))
			_px(img, 0, 0, 16, 1, Color("#848c99"))
			_px(img, 0, 0, 1, 16, Color("#808894"))
			_px(img, 0, 15, 16, 1, Color("#525863"))
			_px(img, 15, 0, 1, 16, Color("#525863"))
			if v == 2:
				_px(img, 5, 6, 4, 3, Color("#4e545e"))
				_px(img, 6, 7, 2, 1, Color("#41464f"))
		"tile_checker":
			_px(img, 0, 0, 8, 8, Color("#f0e2c6"))
			_px(img, 8, 8, 8, 8, Color("#f0e2c6"))
			_px(img, 8, 0, 8, 8, Color("#c75946"))
			_px(img, 0, 8, 8, 8, Color("#c75946"))
			_px(img, 0, 0, 8, 1, Color("#fff5e0"))
			_px(img, 8, 8, 8, 1, Color("#fff5e0"))
			_px(img, 8, 0, 8, 1, Color("#de715d"))
			_px(img, 0, 8, 8, 1, Color("#de715d"))
		"tile_market":
			_px(img, 0, 0, 16, 16, Color("#e8ddc6"))
			_px(img, 0, 0, 8, 8, Color("#f2e8d3"))
			_px(img, 8, 8, 8, 8, Color("#f2e8d3"))
			_px(img, 0, 15, 16, 1, Color("#c4b69b"))
			_px(img, 15, 0, 1, 16, Color("#c4b69b"))
		"wall_wood":
			_px(img, 0, 0, 16, 16, Color("#754726"))
			_px(img, 0, 0, 16, 2, Color("#472814"))
			_px(img, 0, 2, 16, 9, Color("#8c5832"))
			for x in range(0, 16, 4):
				_px(img, x, 2, 1, 9, Color("#6e4223"))
			_px(img, 0, 11, 16, 2, Color("#b87f49"))
			_px(img, 0, 13, 16, 3, Color("#523018"))
		"wall_brick":
			_px(img, 0, 0, 16, 16, Color("#9c4e3b"))
			for row in range(4):
				var y := row * 4
				_px(img, 0, y + 3, 16, 1, Color("#5e2c22"))
				var off := (row % 2) * 4
				_px(img, off, y, 1, 3, Color("#5e2c22"))
				_px(img, (off + 8) % 16, y, 1, 3, Color("#5e2c22"))
				_px(img, (off + 2) % 14, y, 4, 1, Color("#b5634e"))
			_px(img, 0, 14, 16, 2, Color("#3d1d17"))
		"wall_garage":
			_px(img, 0, 0, 16, 16, Color("#647080"))
			_px(img, 0, 0, 16, 2, Color("#3d4652"))
			for y in range(3, 12, 3):
				_px(img, 0, y, 16, 1, Color("#7c899c"))
				_px(img, 0, y + 1, 16, 1, Color("#525d6b"))
			_px(img, 0, 12, 16, 2, Color("#e6b83c"))
			_px(img, 0, 14, 16, 2, Color("#343c47"))
		"water":
			var frame := v % 3
			_px(img, 0, 0, 16, 16, Color("#3384b8"))
			_px(img, 0, 0, 16, 4, Color("#2b73a3"))
			var shift := frame * 3
			_px(img, (2 + shift) % 12, 4, 4, 1, Color("#85d4f7"))
			_px(img, (3 + shift) % 12, 4, 2, 1, Color("#d9f6ff"))
			_px(img, (9 - shift + 12) % 12, 10, 5, 1, Color("#6cc3eb"))
			_px(img, (4 + shift) % 12, 13, 3, 1, Color("#85d4f7"))
		"fence":
			var base_tex: Texture2D = get_tile_texture("grass", season, v)
			img = base_tex.get_image().duplicate()
			_px(img, 1, 2, 4, 13, Color("#3b2314"))
			_px(img, 2, 3, 2, 11, Color("#9e653a"))
			_px(img, 2, 3, 2, 2, Color("#c48652"))
			_px(img, 10, 2, 4, 13, Color("#3b2314"))
			_px(img, 11, 3, 2, 11, Color("#9e653a"))
			_px(img, 11, 3, 2, 2, Color("#c48652"))
			_px(img, 0, 5, 16, 3, Color("#3b2314"))
			_px(img, 0, 6, 16, 1, Color("#b57745"))
			_px(img, 0, 10, 16, 3, Color("#3b2314"))
			_px(img, 0, 11, 16, 1, Color("#a66b3c"))
		"door_mat":
			_px(img, 0, 0, 16, 16, Color("#6e4526"))
			_px(img, 1, 1, 14, 14, Color("#c78c4c"))
			_px(img, 2, 2, 12, 12, Color("#a86b36"))
			_px(img, 4, 4, 8, 8, Color("#d9a45c"))
			_px(img, 5, 5, 6, 6, Color("#9c5a33"))
		_:
			_px(img, 0, 0, 16, 16, Color("#555555"))

	var tex := ImageTexture.create_from_image(img)
	_tile_cache[key] = tex
	return tex

func draw_auto_road_details(ci: CanvasItem, tiles: Array, x: int, y: int) -> void:
	var h: int = tiles.size()
	var w: int = tiles[0].size() if h > 0 else 0
	var is_r := func(tx: int, ty: int) -> bool:
		if tx < 0 or ty < 0 or tx >= w or ty >= h:
			return true
		var t: String = str(tiles[ty][tx])
		return t == "road" or t == "road_h" or t == "road_v"

	var n: bool = is_r.call(x, y - 1)
	var s: bool = is_r.call(x, y + 1)
	var l: bool = is_r.call(x - 1, y)
	var r: bool = is_r.call(x + 1, y)
	var px0: float = float(x * TILE)
	var py0: float = float(y * TILE)

	if not n:
		ci.draw_rect(Rect2(px0, py0, TILE, 2), Color("#c4cbd6"))
		ci.draw_rect(Rect2(px0, py0 + 2, TILE, 3), Color("#9aa2b0"))
		ci.draw_rect(Rect2(px0, py0 + 5, TILE, 2), Color("#2d313b"))
		ci.draw_rect(Rect2(px0, py0 + 8, TILE, 2), Color(0.925, 0.941, 0.961, 0.58))
	if not s:
		ci.draw_rect(Rect2(px0, py0 + TILE - 5, TILE, 2), Color("#a8b0bd"))
		ci.draw_rect(Rect2(px0, py0 + TILE - 3, TILE, 3), Color("#787f8c"))
		ci.draw_rect(Rect2(px0, py0 + TILE - 6, TILE, 1), Color("#2d313b"))
		ci.draw_rect(Rect2(px0, py0 + TILE - 10, TILE, 2), Color(0.925, 0.941, 0.961, 0.58))
	if not l:
		ci.draw_rect(Rect2(px0, py0, 2, TILE), Color("#c4cbd6"))
		ci.draw_rect(Rect2(px0 + 2, py0, 3, TILE), Color("#9aa2b0"))
		ci.draw_rect(Rect2(px0 + 5, py0, 2, TILE), Color("#2d313b"))
		ci.draw_rect(Rect2(px0 + 8, py0, 2, TILE), Color(0.925, 0.941, 0.961, 0.58))
	if not r:
		ci.draw_rect(Rect2(px0 + TILE - 5, py0, 2, TILE), Color("#a8b0bd"))
		ci.draw_rect(Rect2(px0 + TILE - 3, py0, 3, TILE), Color("#787f8c"))
		ci.draw_rect(Rect2(px0 + TILE - 6, py0, 1, TILE), Color("#2d313b"))
		ci.draw_rect(Rect2(px0 + TILE - 10, py0, 2, TILE), Color(0.925, 0.941, 0.961, 0.58))

	# Horizontal yellow dashed centerline
	if l and r and n and s:
		var up_edge: bool = not bool(is_r.call(x, y - 2))
		var dn_edge: bool = not bool(is_r.call(x, y + 2))
		if up_edge and dn_edge and (x % 2 == 0):
			ci.draw_rect(Rect2(px0 + 6, py0 + 14, 20, 4), Color("#f0be3c"))
		var lf_edge: bool = not bool(is_r.call(x - 2, y))
		var rt_edge: bool = not bool(is_r.call(x + 2, y))
		if lf_edge and rt_edge and (y % 2 == 0):
			ci.draw_rect(Rect2(px0 + 14, py0 + 6, 4, 20), Color("#f0be3c"))
	elif l and r and not n and s and not bool(is_r.call(x, y + 2)) and (x % 2 == 0):
		ci.draw_rect(Rect2(px0 + 6, py0 + TILE - 2, 20, 3), Color("#f0be3c"))
	elif n and s and not l and r and not bool(is_r.call(x + 2, y)) and (y % 2 == 0):
		ci.draw_rect(Rect2(px0 + TILE - 2, py0 + 6, 3, 20), Color("#f0be3c"))

func get_building_sprite_name(label: String) -> String:
	var lbl := label.to_upper()
	if lbl.contains("KİRALIK") or lbl.contains("BOŞ DÜKKAN"): return "b_vacant"
	if lbl.contains("BERBER"): return "b_barber"
	if lbl.contains("KIYAFET") or lbl.contains("BUTİK") or lbl.contains("MODA"): return "b_clothes"
	if lbl.contains("AYAKKABI") or lbl.contains("KUNDU"): return "b_shoes"
	if lbl.contains("MOBİLYA"): return "b_furniture"
	if lbl.contains("BEYAZ EŞYA") or lbl.contains("MUTFAK"): return "b_appliances"
	if lbl.contains("PARÇA") or lbl.contains("YEDEK"): return "b_parts"
	if lbl.contains("BOYA"): return "b_tuner_paint"
	if lbl.contains("KAPORTA") or lbl.contains("BODY"): return "b_tuner_body"
	if lbl.contains("NEON") or lbl.contains("SES"): return "b_tuner_neon"
	if lbl.contains("MOTOR") or lbl.contains("TURBO"): return "b_tuner_engine"
	if lbl.contains("HURDA"): return "b_junk_shack"
	if lbl.contains("EVİM"): return "b_home"
	if lbl.contains("GARAJ"): return "b_garage"
	if lbl.contains("KOÇ OTO"): return "b_shop_player"
	if lbl.contains("HASAN") or lbl.contains("ŞİMŞEK"): return "b_shop_rival"
	if lbl.contains("MARKET") or lbl.contains("BÜFE"): return "b_market"
	if lbl.contains("LOKANTA") or lbl.contains("KAFE"): return "b_restaurant"
	if lbl.contains("MUHTAR"): return "b_townhall"
	if lbl.contains("PETROL"): return "b_gas_station"
	if lbl.contains("EV") or lbl.contains("KONUT") or lbl.contains("LOJMAN"): return "b_cottage"
	if lbl.contains("YIKAMA") or lbl.contains("ELEKTRİK") or lbl.contains("GALERİ") or lbl.contains("LASTİK"): return "b_shop_rival"
	return "b_cottage"

func get_vehicle_sprite_name(category: String, model_id: String = "", heritage_stage: int = -1, variant: String = "") -> String:
	if model_id == "peugeot_206":
		return "v_peugeot_206"
	if model_id == "dogan_slx" or heritage_stage >= 0:
		if heritage_stage >= 0 and heritage_stage <= 1: return "v_dogan_scrap"
		if heritage_stage >= 2 and heritage_stage <= 4: return "v_dogan_mid"
		return "v_dogan_mint"
	if model_id.begins_with("tuner_"):
		return "v_" + model_id
	if category == "scooter" or model_id == "scooter_50": return "v_scooter"
	if variant == "taxi": return "v_taxi"
	if variant == "pickup" or model_id == "anadolu_pikap": return "v_pickup"
	if variant == "van" or model_id == "kargo_van" or category == "commercial": return "v_van"
	if variant == "classic_coupe" or model_id == "yildiz_78": return "v_classic_coupe"
	if variant == "hatchback" or category == "economy": return "v_hatchback"
	if category == "sport": return "v_sport"
	if category == "suv": return "v_suv"
	return "v_sedan"

func dir8_from_vec(v: Vector2) -> String:
	if v.length_squared() < 0.0001:
		return "s"
	var idx: int = posmod(int(round(v.angle() / (PI * 0.25))), 8)
	const NAMES := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
	return NAMES[idx]

func _normalize_dir8(d: String) -> String:
	match d:
		"right": return "e"
		"left": return "w"
		"up": return "n"
		"down": return "s"
		"e", "se", "s", "sw", "w", "nw", "n", "ne": return d
		_: return "s"

func get_character_texture(opts: Dictionary) -> Texture2D:
	var shirt_hex: String = str(opts.get("shirt", "#2c6da8"))
	var pants_hex: String = str(opts.get("pants", "#1f2d3d"))
	var hair_hex: String = str(opts.get("hair", "#2e2017"))
	var skin_hex: String = str(opts.get("skin", "#ecc39e"))
	var shoe_hex: String = str(opts.get("shoe", "#693d22"))
	var dir: String = _normalize_dir8(str(opts.get("dir", "s")))
	var is_moving: bool = bool(opts.get("moving", false))
	var frame: int = (int(opts.get("frame", 0)) % 8) if is_moving else (int(opts.get("idle_frame", 0)) % 4)
	var is_player: bool = bool(opts.get("is_player", false))
	var hat_style: String = str(opts.get("hat", "cap_red" if is_player else "none"))
	var hair_style: String = str(opts.get("hair_style", "short"))
	var beard_style: String = str(opts.get("beard", "none"))

	var key := "%s|%s|%s|%s|%s|%s|%d|%d|%s|%s|%s" % [shirt_hex, pants_hex, hair_hex, skin_hex, shoe_hex, dir, frame, 1 if is_moving else 0, hat_style, hair_style, beard_style]
	if _char_cache.has(key):
		return _char_cache[key]

	var img := Image.create(28, 36, false, Image.FORMAT_RGBA8)
	var outline := Color("#231712")
	var shirt := Color(shirt_hex)
	var shirt_hi := hue_shift(shirt_hex, 24)
	var shirt_dark := hue_shift(shirt_hex, -22)
	var pants := Color(pants_hex)
	var pants_dark := hue_shift(pants_hex, -18)
	var hair := Color(hair_hex)
	var hair_hi := hue_shift(hair_hex, 22)
	var hair_dark := hue_shift(hair_hex, -20)
	var skin := Color(skin_hex)
	var skin_hi := hue_shift(skin_hex, 14)
	var skin_dark := hue_shift(skin_hex, -18)
	var shoe := Color(shoe_hex)

	# Fluid 8-frame stride & idle breathing + subtle blink!
	var stride_cycle := [0, 1, 2, 1, 0, -1, -2, -1]
	var bob_cycle := [0, -1, -2, -1, 0, -1, -2, -1]
	var stride: int = stride_cycle[frame] if is_moving else 0
	var bob: int = bob_cycle[frame] if is_moving else (-1 if frame == 2 else 0)
	var blinking: bool = (not is_moving and frame == 3)

	var is_back: bool = dir in ["n", "ne", "nw"]
	var is_side: bool = dir in ["e", "w"]
	var is_diag: bool = dir in ["se", "sw", "ne", "nw"]
	var face_x: int = 0
	if dir in ["e", "se", "ne"]: face_x = 2 if is_side else 1
	elif dir in ["w", "sw", "nw"]: face_x = -2 if is_side else -1

	# Soft isometric oval ground shadow
	_px(img, 7, 32, 14, 3, Color(0.08, 0.05, 0.04, 0.28))

	# Legs & boots (distinct side/diagonal stride separation!)
	var leg_sep: int = 2 if is_side else (3 if is_diag else 4)
	var l_off_x: int = (-stride if (is_side or is_diag) else 0)
	var r_off_x: int = (stride if (is_side or is_diag) else 0)
	var l_off_y: int = (0 if is_side else stride)
	var r_off_y: int = (0 if is_side else -stride)

	# Left leg
	_px(img, 14 - leg_sep - 2 + l_off_x, 25 + l_off_y, 5, 7, outline)
	_px(img, 14 - leg_sep - 1 + l_off_x, 25 + l_off_y, 3, 5, pants)
	_px(img, 14 - leg_sep - 1 + l_off_x, 29 + l_off_y, 3, 2, shoe)
	# Right leg
	_px(img, 14 + leg_sep - 3 + r_off_x, 25 + r_off_y, 5, 7, outline)
	_px(img, 14 + leg_sep - 2 + r_off_x, 25 + r_off_y, 3, 5, pants_dark)
	_px(img, 14 + leg_sep - 2 + r_off_x, 29 + r_off_y, 3, 2, shoe)

	# Back arm (drawn behind torso for side/3/4 views)
	var arm_sw: int = stride
	if is_side:
		_px(img, 11 - arm_sw, 17 + bob, 4, 8, outline)
		_px(img, 12 - arm_sw, 18 + bob, 2, 4, shirt_dark)
		_px(img, 12 - arm_sw, 22 + bob, 2, 2, skin_dark)
	else:
		# Left arm
		_px(img, 5, 16 + bob + arm_sw, 4, 8, outline)
		_px(img, 6, 17 + bob + arm_sw, 2, 4, shirt_dark)
		_px(img, 6, 21 + bob + arm_sw, 2, 2, skin)

	# Torso (narrower in side profile for authentic 8-dir silhouette!)
	var tw: int = 10 if is_side else (12 if is_diag else 14)
	var tx: int = 14 - (tw / 2)
	_px(img, tx, 15 + bob, tw, 11, outline)
	_px(img, tx + 1, 16 + bob, tw - 2, 9, shirt)
	_px(img, tx + 1, 16 + bob, tw - 2, 3, shirt_hi)
	_px(img, tx + 1, 22 + bob, tw - 2, 3, shirt_dark)
	if is_player and not is_back:
		# Mechanic overalls straps & pocket detail!
		var sx_o: int = clampi(face_x, -1, 1)
		_px(img, 11 + sx_o, 16 + bob, 6, 3, Color("#f5ebd8"))
		_px(img, 10 + sx_o, 16 + bob, 2, 6, Color("#3b7ec2"))
		_px(img, 16 + sx_o, 16 + bob, 2, 6, Color("#3b7ec2"))
	# Leather belt & brass buckle
	_px(img, tx + 1, 24 + bob, tw - 2, 1, Color("#3d2415"))
	if not is_back:
		_px(img, 13 + clampi(face_x, -2, 2), 24 + bob, 2, 1, Color("#f0be3c"))

	# Front arm
	if is_side:
		_px(img, 13 + arm_sw, 17 + bob, 4, 8, outline)
		_px(img, 14 + arm_sw, 18 + bob, 2, 4, shirt_hi)
		_px(img, 14 + arm_sw, 22 + bob, 2, 2, skin)
	else:
		_px(img, 19, 16 + bob - arm_sw, 4, 8, outline)
		_px(img, 20, 17 + bob - arm_sw, 2, 4, shirt_hi)
		_px(img, 20, 21 + bob - arm_sw, 2, 2, skin)

	# Head
	_px(img, 8, 3 + bob, 12, 12, outline)
	_px(img, 9, 4 + bob, 10, 10, skin)
	_px(img, 10, 4 + bob, 7, 5, skin_hi)
	_px(img, 9, 13 + bob, 10, 1, skin_dark)

	# Hair / Hat rendered across all 8 angles
	if hat_style == "cap_red" or hat_style == "cap_black":
		var cap_col := Color("#262933") if hat_style == "cap_black" else Color("#cc392b")
		var cap_hi := Color("#464d5e") if hat_style == "cap_black" else Color("#f06354")
		var cap_brim := Color("#14171f") if hat_style == "cap_black" else Color("#8f2218")
		_px(img, 8, 2 + bob, 12, 5, outline)
		_px(img, 9, 3 + bob, 10, 4, cap_col)
		_px(img, 10, 3 + bob, 6, 2, cap_hi)
		# Visor points accurately in all 8 directions!
		if dir == "w" or dir == "sw" or dir == "nw":
			_px(img, 5, 6 + bob, 6, 2, cap_brim)
		elif dir == "e" or dir == "se" or dir == "ne":
			_px(img, 17, 6 + bob, 6, 2, cap_brim)
		elif dir == "s":
			_px(img, 9, 6 + bob, 10, 2, cap_brim)
		else:
			_px(img, 10, 5 + bob, 8, 1, cap_brim)
	elif hat_style == "beanie":
		_px(img, 8, 1 + bob, 12, 6, outline)
		_px(img, 9, 2 + bob, 10, 4, Color("#2d6b5e"))
		_px(img, 10, 2 + bob, 7, 2, Color("#47a38e"))
	elif hair_style != "bald":
		_px(img, 8, 2 + bob, 12, 5, outline)
		_px(img, 9, 3 + bob, 10, 4, hair)
		_px(img, 10, 3 + bob, 7, 2, hair_hi)
		if hair_style == "spiky":
			_px(img, 9, 1 + bob, 2, 2, hair)
			_px(img, 13, 1 + bob, 2, 2, hair_hi)
			_px(img, 17, 1 + bob, 2, 2, hair)
		elif hair_style == "long":
			_px(img, 8, 5 + bob, 2, 9, hair_dark)
			_px(img, 18, 5 + bob, 2, 9, hair_dark)

	# Face features across all 8 angles
	if is_back:
		if hair_style != "bald":
			_px(img, 9, 6 + bob, 10, 8 if hair_style == "long" else 6, hair)
			_px(img, 10, 6 + bob, 7, 3, hair_hi)
		if dir == "nw": _px(img, 9, 8 + bob, 2, 2, skin_dark) # Left ear hint
		elif dir == "ne": _px(img, 17, 8 + bob, 2, 2, skin_dark) # Right ear hint
	elif is_side:
		var eye_x: int = 16 if dir == "e" else 10
		if hair_style != "bald":
			_px(img, 9 if dir == "e" else 13, 6 + bob, 6, 6, hair)
		if not blinking:
			_px(img, eye_x, 8 + bob, 2, 3, Color("#241712"))
			_px(img, eye_x + (1 if dir == "e" else 0), 8 + bob, 1, 1, Color("#ffffff"))
		else:
			_px(img, eye_x, 10 + bob, 2, 1, Color("#241712"))
		_px(img, 15 if dir == "e" else 11, 11 + bob, 2, 1, Color("#eb8686"))
	else:
		# Front (s) and Isometric 3/4 Front (se / sw) with shifted eye perspective!
		var ex_l: int = 10 + face_x
		var ex_r: int = 15 + face_x
		if dir == "se" and hair_style != "bald": _px(img, 9, 6 + bob, 3, 5, hair)
		elif dir == "sw" and hair_style != "bald": _px(img, 16, 6 + bob, 3, 5, hair)
		if not blinking:
			_px(img, ex_l, 8 + bob, 2, 3, Color("#241712"))
			_px(img, ex_r, 8 + bob, 2, 3, Color("#241712"))
			_px(img, ex_l, 8 + bob, 1, 1, Color("#ffffff"))
			_px(img, ex_r, 8 + bob, 1, 1, Color("#ffffff"))
		else:
			_px(img, ex_l, 10 + bob, 2, 1, Color("#241712"))
			_px(img, ex_r, 10 + bob, 2, 1, Color("#241712"))
		if beard_style == "mustache": _px(img, 11 + face_x, 11 + bob, 6, 1, hair_dark)
		elif beard_style == "stubble": _px(img, 10 + face_x, 12 + bob, 8, 2, hair_dark)
		elif beard_style == "full_beard":
			_px(img, 10 + face_x, 11 + bob, 8, 3, hair_dark)
			_px(img, 11 + face_x, 12 + bob, 6, 2, hair)

	var tex := ImageTexture.create_from_image(img)
	_char_cache[key] = tex
	return tex

func get_pet_texture(kind: String, coat_hex: String, dir: String, frame: int, sitting: bool) -> Texture2D:
	var f: int = frame % (2 if sitting else 4)
	var key := "%s_%s_%s_%d_%d" % [kind, coat_hex, dir, f, 1 if sitting else 0]
	if _pet_cache.has(key):
		return _pet_cache[key]
	var img := Image.create(20, 18, false, Image.FORMAT_RGBA8)
	var outline := Color("#2b1912")
	var coat := Color(coat_hex)
	var hi := hue_shift(coat_hex, 24)
	var tail_wag: int = -1 if (f == 1 or f == 3) else 0
	var paw: int = 0 if sitting else (1 if f == 1 else (-1 if f == 3 else 0))

	_px(img, 4, 15, 12, 2, Color(0.09, 0.07, 0.12, 0.28))
	if kind == "cat":
		_px(img, 2, 6 + tail_wag, 3, 5, outline)
		_px(img, 3, 7 + tail_wag, 1, 4, hi)
		_px(img, 4, 9, 10, 6, outline)
		_px(img, 5, 10, 8, 4, coat)
		if not sitting:
			_px(img, 5 + paw, 14, 2, 3, outline)
			_px(img, 11 - paw, 14, 2, 3, outline)
		_px(img, 11, 5, 7, 6, outline)
		_px(img, 12, 6, 5, 4, coat)
		_px(img, 12, 4, 2, 2, outline)
		_px(img, 15, 4, 2, 2, outline)
		_px(img, 15, 7, 1, 1, Color("#1b1b1b"))
	else:
		_px(img, 2, 7 + tail_wag, 3, 3, outline)
		_px(img, 4, 8, 11, 7, outline)
		_px(img, 5, 9, 9, 5, coat)
		if not sitting:
			_px(img, 5 + paw, 14, 2, 3, outline)
			_px(img, 12 - paw, 14, 2, 3, outline)
		_px(img, 12, 4, 7, 7, outline)
		_px(img, 13, 5, 5, 5, coat)
		_px(img, 16, 6, 1, 1, Color("#1b1b1b"))
		_px(img, 18, 7, 1, 1, Color("#1b1b1b"))

	if dir == "left":
		img.flip_x()
	var tex := ImageTexture.create_from_image(img)
	_pet_cache[key] = tex
	return tex
