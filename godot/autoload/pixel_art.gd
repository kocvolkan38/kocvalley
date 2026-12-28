extends Node
## 1:1 Port of src/art/pixelArt.ts — Stardew-Valley 16x16 pixel-art tiles, auto-road details,
## 24x28 customizable characters, 20x18 village pets, buildings, vehicles, and shop furniture.

const TILE: int = 32

var _tile_cache: Dictionary = {}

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

func get_vehicle_sprite_name(category: String, model_id: String = "", heritage_stage: int = -1, variant: String = "") -> String:
	if model_id == "peugeot_206":
		return "v_peugeot_206"
	if model_id == "tofas_sahin": return "v_sahin"
	if model_id == "tofas_kartal": return "v_kartal"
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

## Boyalı araç görseli: v_*_m / vs_*_m maskesindeki pikselleri istenen renge çevirir, gölgeler korunur.
var _paint_cache: Dictionary = {}
func paint(sprite: String, hex: String = "") -> Texture2D:
	var tex: Texture2D = Catalog.get_sprite(sprite)
	if hex == "" or tex == null or not Color.html_is_valid(hex): return tex
	var key := sprite + "|" + hex
	if _paint_cache.has(key): return _paint_cache[key]
	var mask: Texture2D = Catalog.get_sprite(sprite + "_m")
	var im: Image = tex.get_image().duplicate() if mask != null else null
	var mk: Image = mask.get_image() if mask != null else null
	if im == null or mk == null: return tex
	if im.is_compressed(): im.decompress()
	if mk.is_compressed(): mk.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var c := Color(hex); var hi := Color("#fff0cf"); var lo := Color("#1d1420")
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			var m := mk.get_pixel(x, y)
			if m.a < 0.5: continue
			var s: float = m.r * 2.0 - 1.0
			im.set_pixel(x, y, c.lerp(hi, s) if s > 0.0 else c.lerp(lo, -s))
	_paint_cache[key] = ImageTexture.create_from_image(im)
	return _paint_cache[key]

## Yandan görünüşün adı; yandan çizimi olmayan araçta (kart) üstten görünüş kalır.
func side_of(sprite: String) -> String:
	var n := "vs_" + sprite.substr(2)
	return n if sprite.begins_with("v_") and Catalog.get_sprite(n) != null else sprite

## Aracın boyası: elden geçmişse o renk, değilse alındığı renk. Dede mirası kendi boyasıyla durur.
func vehicle_hex(v: Dictionary) -> String:
	var mods: Dictionary = v.get("tunerMods", {})
	if str(mods.get("paintColor", "")) not in ["", "<null>"]: return str(mods["paintColor"])
	return "" if bool(v.get("isHeritage", false)) or v.has("guest") or v.get("color", "") == null else str(v.get("color", ""))

var _custom_tex_cache: Dictionary = {}

func vehicle_tex(v: Dictionary, side: bool = false) -> Texture2D:
	var n: String = str(v["sprite"]) if (v.has("guest") and v.has("sprite")) else get_vehicle_sprite_name(str(v.get("category", "sedan")), str(v.get("modelId", "")), int(v.get("heritageStage", -1)))
	var spr: String = side_of(n) if side else n
	var hex: String = vehicle_hex(v)
	var base_tex: Texture2D = paint(spr, hex)
	if base_tex == null: return null
	var mods: Dictionary = v.get("tunerMods", {})
	var stripe_str: String = str(mods.get("stripeColor", "")) if mods.get("stripeColor", null) != null else ""
	if stripe_str == "<null>": stripe_str = ""
	var carbon_hood: bool = bool(mods.get("carbonHood", false))
	var vlayers: Array = mods.get("vinylLayers", [])
	var has_vis_vinyl := false
	for ly in vlayers:
		if bool(ly.get("visible", true)):
			has_vis_vinyl = true; break
	if stripe_str == "" and not carbon_hood and not has_vis_vinyl:
		return base_tex
	var mask_tex: Texture2D = Catalog.get_sprite(spr + "_m")
	if mask_tex == null:
		return base_tex
	var key := spr + "|" + hex + "|" + stripe_str + "|" + ("1" if carbon_hood else "0") + "|" + (JSON.stringify(vlayers) if has_vis_vinyl else "")
	if _custom_tex_cache.has(key):
		return _custom_tex_cache[key]
	var im: Image = base_tex.get_image().duplicate()
	var mk: Image = mask_tex.get_image()
	if im.is_compressed(): im.decompress()
	if mk.is_compressed(): mk.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var iw: int = im.get_width(); var ih: int = im.get_height()
	var hi := Color("#fff0cf"); var lo := Color("#1d1420")
	# 1. Karbon fiber kaput (yalnızca boya maskesi içinde ve kaput bölgesinde — camlara taşmaz!)
	if carbon_hood:
		var hood_x0: int = int(float(iw) * 0.63)
		for y in range(ih):
			for x in range(hood_x0, iw - 2):
				var m: Color = mk.get_pixel(x, y)
				if m.a < 0.5: continue
				if side and y > int(float(ih) * 0.56): continue
				var s: float = m.r * 2.0 - 1.0
				var weave: Color = Color("#242832") if ((x + y) % 2 == 0) else Color("#343946")
				im.set_pixel(x, y, weave.lerp(hi, s * 0.45) if s > 0.0 else weave.lerp(lo, -s * 0.75))
	# 2. Yarış şeridi (yalnızca boyalı gövdede — ön/arka camı asla boyamaz!)
	if stripe_str != "" and Color.html_is_valid(stripe_str):
		var sc := Color(stripe_str)
		var cy: int = ih / 2
		for y in range(ih):
			var on_stripe: bool = (absi(y - cy) >= 2 and absi(y - cy) <= 4) if not side else (y >= int(float(ih) * 0.56) and y <= int(float(ih) * 0.64))
			if not on_stripe: continue
			for x in range(iw):
				var m: Color = mk.get_pixel(x, y)
				if m.a < 0.5: continue
				var s: float = m.r * 2.0 - 1.0
				im.set_pixel(x, y, sc.lerp(hi, s * 0.70) if s > 0.0 else sc.lerp(lo, -s * 0.85))
	# 3. Katmanlı viniller (tamamen gövde maskesi içinde — camlar, lastikler ve farlar %100 korunur!)
	if has_vis_vinyl:
		VinylStudioWidget.bake_vinyls_masked(im, mk, vlayers, side)
	if _custom_tex_cache.size() >= 96:
		_custom_tex_cache.clear()
	var out_tex := ImageTexture.create_from_image(im)
	_custom_tex_cache[key] = out_tex
	return out_tex

## Gövde kitleri (bodykit, spoyler/GT kanat, spor egzoz, coilover) hem dünyada hem modifiye önizlemesinde aynı çizilir.
func draw_body_mods(ci: CanvasItem, v: Dictionary, center: Vector2, w: float, h: float, side: bool = false) -> void:
	var tm: Dictionary = v.get("tunerMods", {})
	if tm.is_empty(): return
	var bk: String = str(tm.get("bodykit", ""))
	var wing: String = str(tm.get("wing", "none"))
	var exh: bool = bool(tm.get("exhaust", false))
	var sx: float = w / 80.0
	var sy: float = h / (36.0 if side else 48.0)
	var ink := Color("#23150e")
	var dark_trim := Color("#262933")
	var body_c := Color(vehicle_hex(v)) if Color.html_is_valid(vehicle_hex(v)) else Color("#5a6678")
	if side:
		var x0: float = center.x - w * 0.5
		var y0: float = center.y - h * 0.5
		# Street lip & marşpiyel / Widebody agresif ön dil, yan etek ve çamurluk kavisleri
		if bk == "street" or bk == "widebody":
			var skirt_c: Color = dark_trim if bk == "street" else body_c.darkened(0.18)
			# Yan marşpiyel (iki teker arası alt etek)
			ci.draw_rect(Rect2(x0 + 24.0 * sx, y0 + 28.0 * sy, 31.0 * sx, 2.6 * sy), ink)
			ci.draw_rect(Rect2(x0 + 25.0 * sx, y0 + 28.3 * sy, 29.0 * sx, 1.8 * sy), skirt_c)
			# Ön tampon altı splitter/lip
			ci.draw_rect(Rect2(x0 + 68.0 * sx, y0 + 27.5 * sy, 10.0 * sx, 2.5 * sy), ink)
			ci.draw_rect(Rect2(x0 + 69.0 * sx, y0 + 27.8 * sy, 8.0 * sx, 1.6 * sy), dark_trim)
			# Arka difüzör dili
			ci.draw_rect(Rect2(x0 + 3.0 * sx, y0 + 27.5 * sy, 9.0 * sx, 2.5 * sy), ink)
			ci.draw_rect(Rect2(x0 + 4.0 * sx, y0 + 27.8 * sy, 7.0 * sx, 1.6 * sy), dark_trim)
		if bk == "widebody":
			# Geniş çamurluk (overfender) kavisleri + perçin noktaları
			for wx in [18.0, 62.0]:
				ci.draw_arc(Vector2(x0 + wx * sx, y0 + 28.2 * sy), 7.6 * sx, PI, TAU, 12, ink, maxf(2.0, 2.0 * sx))
				ci.draw_arc(Vector2(x0 + wx * sx, y0 + 28.2 * sy), 7.0 * sx, PI + 0.15, TAU - 0.15, 10, body_c.lightened(0.14), maxf(1.5, 1.3 * sx))
		# Ducktail lip veya yüksek Karbon GT Yarış Kanadı
		if wing == "lip":
			ci.draw_rect(Rect2(x0 + 4.0 * sx, y0 + 13.5 * sy, 7.5 * sx, 3.0 * sy), ink)
			ci.draw_rect(Rect2(x0 + 4.8 * sx, y0 + 14.2 * sy, 5.8 * sx, 1.6 * sy), dark_trim)
		elif wing == "gt_wing":
			# İki dikme ayağı + yüksek geniş karbon kanat + yan kanatçık
			ci.draw_rect(Rect2(x0 + 7.5 * sx, y0 + 9.0 * sy, 2.2 * sx, 7.5 * sy), ink)
			ci.draw_rect(Rect2(x0 + 11.5 * sx, y0 + 9.0 * sy, 2.0 * sx, 7.5 * sy), ink)
			ci.draw_rect(Rect2(x0 + 1.5 * sx, y0 + 6.5 * sy, 14.5 * sx, 3.6 * sy), ink)
			ci.draw_rect(Rect2(x0 + 2.5 * sx, y0 + 7.3 * sy, 12.5 * sx, 1.8 * sy), Color("#363b48"))
			ci.draw_rect(Rect2(x0 + 1.5 * sx, y0 + 5.8 * sy, 3.2 * sx, 5.2 * sy), Color("#23150e"))
			ci.draw_rect(Rect2(x0 + 2.2 * sx, y0 + 6.5 * sy, 1.8 * sx, 3.8 * sy), Color("#d8302a"))
		# Titanyum spor egzoz ucu (arka tampon altında mavi-yanık titanyum uç)
		if exh:
			ci.draw_rect(Rect2(x0 + 0.5 * sx, y0 + 26.8 * sy, 5.5 * sx, 3.2 * sy), ink)
			ci.draw_rect(Rect2(x0 + 1.2 * sx, y0 + 27.4 * sy, 4.0 * sx, 2.0 * sy), Color("#9ba6b8"))
			ci.draw_rect(Rect2(x0 + 1.2 * sx, y0 + 27.4 * sy, 1.8 * sx, 2.0 * sy), Color("#46a8e8"))
		# Ön tampon intercooler (turbo takılıysa)
		if bool(tm.get("turbo", false)):
			ci.draw_rect(Rect2(x0 + 71.5 * sx, y0 + 24.5 * sy, 4.5 * sx, 3.8 * sy), ink)
			ci.draw_rect(Rect2(x0 + 72.2 * sx, y0 + 25.1 * sy, 3.2 * sx, 2.5 * sy), Color("#b4c0d0"))
	else:
		# Üstten görünüş (center etrafında, burun +X yönünde)
		if bk == "street" or bk == "widebody":
			var pad_y: float = 16.0 * sy if bk == "widebody" else 14.8 * sy
			var sk_h: float = 2.6 * sy if bk == "widebody" else 1.8 * sy
			var sk_c: Color = body_c.darkened(0.15) if bk == "widebody" else dark_trim
			for sd in [-1.0, 1.0]:
				ci.draw_rect(Rect2(center.x - 22.0 * sx, center.y + sd * pad_y - sk_h * 0.5, 44.0 * sx, sk_h), sk_c)
			# Ön splitter
			ci.draw_rect(Rect2(center.x + 34.5 * sx, center.y - 13.0 * sy, 3.0 * sx, 26.0 * sy), dark_trim)
		if wing == "gt_wing":
			ci.draw_rect(Rect2(center.x - 38.5 * sx, center.y - 17.5 * sy, 6.2 * sx, 35.0 * sy), ink)
			ci.draw_rect(Rect2(center.x - 37.5 * sx, center.y - 16.5 * sy, 4.2 * sx, 33.0 * sy), Color("#363b48"))
			ci.draw_rect(Rect2(center.x - 38.5 * sx, center.y - 17.5 * sy, 6.2 * sx, 2.5 * sy), Color("#d8302a"))
			ci.draw_rect(Rect2(center.x - 38.5 * sx, center.y + 15.0 * sy, 6.2 * sx, 2.5 * sy), Color("#d8302a"))
		elif wing == "lip":
			ci.draw_rect(Rect2(center.x - 36.8 * sx, center.y - 14.0 * sy, 3.8 * sx, 28.0 * sy), ink)
			ci.draw_rect(Rect2(center.x - 36.0 * sx, center.y - 13.0 * sy, 2.2 * sx, 26.0 * sy), dark_trim)
		if exh:
			ci.draw_rect(Rect2(center.x - 39.5 * sx, center.y + 6.5 * sy, 4.0 * sx, 3.2 * sy), Color("#46a8e8"))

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
