@tool
extends SceneTree
## Generates a 100% cohesive 2:1 Isometric 16-bit Pixel Art sprite suite for KocValley
## using the Lospec warm Stardew palette, pixel brick/shingle/wood/metal dithering,
## top-left directional sunlight, warm dark outlines, and matching 2:1 diamond bases.
## Run via: Godot --headless --script godot/tools/generate_iso_sprites.gd

const OUT_DIR := "res://assets/sprites/"
const OUTLINE := Color("#231712")
const SHADOW_COL := Color(0.08, 0.05, 0.04, 0.34)

func _init() -> void:
	print("[IsoGen] Generating cohesive 2:1 isometric pixel art suite...")
	_gen_all_buildings()
	_gen_all_vehicles()
	_gen_trees_and_landmarks()
	_gen_all_props()
	_gen_all_interiors()
	print("[IsoGen] Done! All isometric sprites generated cleanly.")
	quit()

# ---------------------------------------------------------------------------
# CORE PIXEL & 2:1 ISOMETRIC DRAWING PRIMITIVES
# ---------------------------------------------------------------------------
func _new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

func _save(img: Image, name: String) -> void:
	img.save_png(OUT_DIR + name + ".png")

func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if c.a >= 0.99:
		img.set_pixel(x, y, c)
	elif c.a > 0.01:
		var bg: Color = img.get_pixel(x, y)
		var out_a: float = c.a + bg.a * (1.0 - c.a)
		if out_a > 0.001:
			var r: float = (c.r * c.a + bg.r * bg.a * (1.0 - c.a)) / out_a
			var g: float = (c.g * c.a + bg.g * bg.a * (1.0 - c.a)) / out_a
			var b: float = (c.b * c.a + bg.b * bg.a * (1.0 - c.a)) / out_a
			img.set_pixel(x, y, Color(r, g, b, out_a))

func _hash2(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ (x * 1274126177)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xFF) / 255.0

## True 2:1 isometric projection: u -> down-right (+x,+y/2), v -> down-left (-x,+y/2), z -> up (-y)
func _iso(cx: float, cy: float, u: float, v: float, z: float) -> Vector2:
	return Vector2(cx + (u - v), cy + (u + v) * 0.5 - z)

func _line(img: Image, p0: Vector2, p1: Vector2, c: Color) -> void:
	var x0: int = int(round(p0.x))
	var y0: int = int(round(p0.y))
	var x1: int = int(round(p1.x))
	var y1: int = int(round(p1.y))
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		_px(img, x0, y0, c)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy

func _fill_poly(img: Image, pts: Array[Vector2], base_col: Color, tex: String = "flat", outline_col: Color = Color(0, 0, 0, 0)) -> void:
	var min_y: int = 99999
	var max_y: int = -99999
	for p in pts:
		min_y = mini(min_y, int(floor(p.y)))
		max_y = maxi(max_y, int(ceil(p.y)))
	min_y = maxi(0, min_y)
	max_y = mini(img.get_height() - 1, max_y)
	var n: int = pts.size()
	for y in range(min_y, max_y + 1):
		var xs: Array[float] = []
		var fy: float = float(y) + 0.5
		for i in range(n):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			if (a.y <= fy and b.y > fy) or (b.y <= fy and a.y > fy):
				var t: float = (fy - a.y) / (b.y - a.y)
				xs.append(a.x + t * (b.x - a.x))
		xs.sort()
		var idx: int = 0
		while idx + 1 < xs.size():
			var x_start: int = maxi(0, int(ceil(xs[idx] - 0.5)))
			var x_end: int = mini(img.get_width() - 1, int(floor(xs[idx + 1] - 0.5)))
			for x in range(x_start, x_end + 1):
				var col: Color = _shade_tex(base_col, x, y, tex)
				_px(img, x, y, col)
			idx += 2
	if outline_col.a > 0.01:
		for i in range(n):
			_line(img, pts[i], pts[(i + 1) % n], outline_col)

func _shade_tex(c: Color, x: int, y: int, tex: String) -> Color:
	var h: float = _hash2(x, y)
	match tex:
		"brick":
			var row: int = y / 4
			var bx: int = (x + (row % 2) * 4) % 8
			if y % 4 == 0 or bx == 0:
				return c.darkened(0.18)
			var bh: float = _hash2(x / 8, row)
			return c.lightened((bh - 0.5) * 0.12)
		"shingle":
			var row2: int = y / 4
			var sx: int = (x + (row2 % 2) * 3) % 6
			if y % 4 == 0:
				return c.darkened(0.22)
			if sx == 0:
				return c.darkened(0.11)
			return c.lightened((_hash2(x / 6, row2) - 0.45) * 0.14)
		"corrugated":
			var stripe: int = (x + y * 2) % 6
			if stripe < 2:
				return c.lightened(0.12)
			if stripe == 4:
				return c.darkened(0.16)
			if h > 0.96:
				return Color("#7a4a2a").lerp(c, 0.45)
			return c
		"wood":
			if y % 4 == 0:
				return c.darkened(0.2)
			return c.lightened((_hash2(x / 6, y / 4) - 0.5) * 0.12)
		"plaster":
			return c.lightened((h - 0.5) * 0.07)
		"shutter":
			if y % 3 == 0:
				return c.darkened(0.24)
			if y % 3 == 1:
				return c.lightened(0.08)
			return c
		"glass":
			var diag: int = (x + y) % 9
			if diag == 0 or diag == 1:
				return c.lightened(0.32)
			return c.lightened((h - 0.5) * 0.05)
		"awning_stripe":
			if ((x / 5) % 2) == 0:
				return Color("#f7f0e2")
			return c
		"foliage":
			var cl: float = _hash2(x / 3, y / 3)
			if cl > 0.72:
				return c.lightened(0.20)
			if cl < 0.25:
				return c.darkened(0.22)
			return c
		"stone":
			var bh2: float = _hash2(x / 5, y / 4)
			if x % 5 == 0 or y % 4 == 0:
				return c.darkened(0.14)
			return c.lightened((bh2 - 0.5) * 0.14)
		"metal":
			if ((x - y) % 11) == 0:
				return c.lightened(0.22)
			return c.lightened((h - 0.5) * 0.06)
		_:
			return c

func _fill_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color, tex: String = "flat", outline: bool = false) -> void:
	var x0: int = maxi(0, int(floor(cx - rx - 1)))
	var x1: int = mini(img.get_width() - 1, int(ceil(cx + rx + 1)))
	var y0: int = maxi(0, int(floor(cy - ry - 1)))
	var y1: int = mini(img.get_height() - 1, int(ceil(cy + ry + 1)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx: float = (float(x) - cx) / maxf(0.5, rx)
			var dy: float = (float(y) - cy) / maxf(0.5, ry)
			var d: float = dx * dx + dy * dy
			if d <= 1.0:
				if outline and d > 0.76:
					_px(img, x, y, OUTLINE)
				else:
					_px(img, x, y, _shade_tex(c, x, y, tex))

## Draw a 3D isometric box from (u0..u1, v0..v1, z0..z1) with automatic top-left lighting!
func _iso_box(img: Image, cx: float, cy: float, u0: float, u1: float, v0: float, v1: float, z0: float, z1: float,
		col_top: Color, col_left: Color, col_right: Color,
		tex_top: String = "flat", tex_left: String = "flat", tex_right: String = "flat",
		with_outline: bool = true) -> void:
	var p_top_n: Vector2 = _iso(cx, cy, u0, v0, z1)
	var p_top_e: Vector2 = _iso(cx, cy, u1, v0, z1)
	var p_top_s: Vector2 = _iso(cx, cy, u1, v1, z1)
	var p_top_w: Vector2 = _iso(cx, cy, u0, v1, z1)
	var p_bot_e: Vector2 = _iso(cx, cy, u1, v0, z0)
	var p_bot_s: Vector2 = _iso(cx, cy, u1, v1, z0)
	var p_bot_w: Vector2 = _iso(cx, cy, u0, v1, z0)

	var oc: Color = OUTLINE if with_outline else Color(0, 0, 0, 0)
	# Front-left face (v = v1, u goes u0..u1)
	_fill_poly(img, [p_top_w, p_top_s, p_bot_s, p_bot_w], col_left, tex_left, oc)
	# Front-right face (u = u1, v goes v0..v1)
	_fill_poly(img, [p_top_s, p_top_e, p_bot_e, p_bot_s], col_right, tex_right, oc)
	# Top face (z = z1)
	_fill_poly(img, [p_top_n, p_top_e, p_top_s, p_top_w], col_top, tex_top, oc)

## Draw a pitched isometric gable roof (ridge along u-axis or v-axis)
func _iso_gable_roof(img: Image, cx: float, cy: float, u0: float, u1: float, v0: float, v1: float,
		z_eave: float, z_peak: float, col_roof: Color, col_gable: Color, tex_roof: String = "shingle", ridge_u: bool = true) -> void:
	if ridge_u:
		var vm: float = (v0 + v1) * 0.5
		var r0: Vector2 = _iso(cx, cy, u0, vm, z_peak)
		var r1: Vector2 = _iso(cx, cy, u1, vm, z_peak)
		var e_nw: Vector2 = _iso(cx, cy, u0, v0, z_eave)
		var e_ne: Vector2 = _iso(cx, cy, u1, v0, z_eave)
		var e_se: Vector2 = _iso(cx, cy, u1, v1, z_eave)
		var e_sw: Vector2 = _iso(cx, cy, u0, v1, z_eave)
		# Back slope (upper-right)
		_fill_poly(img, [r0, r1, e_ne, e_nw], col_roof.lightened(0.08), tex_roof, OUTLINE)
		# Front-left slope (facing camera-left)
		_fill_poly(img, [r0, r1, e_se, e_sw], col_roof.darkened(0.06), tex_roof, OUTLINE)
		# Gable triangle on front-right face (u = u1)
		_fill_poly(img, [r1, e_ne, e_se], col_gable, "plaster", OUTLINE)
		# Ridge highlight
		_line(img, r0, r1, col_roof.lightened(0.28))
	else:
		var um: float = (u0 + u1) * 0.5
		var r0: Vector2 = _iso(cx, cy, um, v0, z_peak)
		var r1: Vector2 = _iso(cx, cy, um, v1, z_peak)
		var e_nw: Vector2 = _iso(cx, cy, u0, v0, z_eave)
		var e_ne: Vector2 = _iso(cx, cy, u1, v0, z_eave)
		var e_se: Vector2 = _iso(cx, cy, u1, v1, z_eave)
		var e_sw: Vector2 = _iso(cx, cy, u0, v1, z_eave)
		# Left slope
		_fill_poly(img, [r0, r1, e_sw, e_nw], col_roof.lightened(0.10), tex_roof, OUTLINE)
		# Right slope
		_fill_poly(img, [r0, r1, e_se, e_ne], col_roof.darkened(0.12), tex_roof, OUTLINE)
		# Gable triangle on front-left face (v = v1)
		_fill_poly(img, [r1, e_sw, e_se], col_gable, "plaster", OUTLINE)
		_line(img, r0, r1, col_roof.lightened(0.26))

## Draw a door or window flush on front-left face (v = v_face)
func _iso_rect_left(img: Image, cx: float, cy: float, u0: float, u1: float, v_face: float, z0: float, z1: float, col: Color, tex: String = "flat", border: Color = OUTLINE) -> void:
	var pts: Array[Vector2] = [
		_iso(cx, cy, u0, v_face, z1),
		_iso(cx, cy, u1, v_face, z1),
		_iso(cx, cy, u1, v_face, z0),
		_iso(cx, cy, u0, v_face, z0),
	]
	_fill_poly(img, pts, col, tex, border)

## Draw a door or window flush on front-right face (u = u_face)
func _iso_rect_right(img: Image, cx: float, cy: float, u_face: float, v0: float, v1: float, z0: float, z1: float, col: Color, tex: String = "flat", border: Color = OUTLINE) -> void:
	var pts: Array[Vector2] = [
		_iso(cx, cy, u_face, v1, z1),
		_iso(cx, cy, u_face, v0, z1),
		_iso(cx, cy, u_face, v0, z0),
		_iso(cx, cy, u_face, v1, z0),
	]
	_fill_poly(img, pts, col, tex, border)

## Clean 1px pixel-art outer outline pass (only around non-transparent pixels)
func _add_crisp_outline(img: Image, col: Color = OUTLINE) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var copy: Image = img.duplicate()
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if copy.get_pixel(x, y).a < 0.2:
				if copy.get_pixel(x - 1, y).a > 0.7 or copy.get_pixel(x + 1, y).a > 0.7 or copy.get_pixel(x, y - 1).a > 0.7 or copy.get_pixel(x, y + 1).a > 0.7:
					img.set_pixel(x, y, col)

# ---------------------------------------------------------------------------
# 1. ALL 21 ISOMETRIC BUILDINGS (224x224)
# ---------------------------------------------------------------------------
func _gen_all_buildings() -> void:
	var specs := [
		{"id": "b_shop_player", "wall": "#e8d2ab", "roof": "#3a6ea5", "roof_tex": "corrugated", "wall_tex": "brick", "style": "garage_shop", "accent": "#c84434", "awning": ""},
		{"id": "b_shop_rival", "wall": "#ece7df", "roof": "#b8362e", "roof_tex": "corrugated", "wall_tex": "plaster", "style": "garage_shop", "accent": "#d9a23b", "awning": ""},
		{"id": "b_home", "wall": "#f0dfc0", "roof": "#c45434", "roof_tex": "shingle", "wall_tex": "plaster", "style": "house", "accent": "#6a4228", "awning": ""},
		{"id": "b_garage", "wall": "#e0cca8", "roof": "#a6432e", "roof_tex": "corrugated", "wall_tex": "brick", "style": "small_garage", "accent": "#4a535e", "awning": ""},
		{"id": "b_cottage", "wall": "#e8cf9a", "roof": "#cc6633", "roof_tex": "shingle", "wall_tex": "stone", "style": "cottage", "accent": "#4a7a3a", "awning": ""},
		{"id": "b_townhall", "wall": "#f2e8d4", "roof": "#9e342b", "roof_tex": "shingle", "wall_tex": "stone", "style": "townhall", "accent": "#d42b2b", "awning": ""},
		{"id": "b_parts", "wall": "#dfcba8", "roof": "#2c7a72", "roof_tex": "corrugated", "wall_tex": "brick", "style": "store", "accent": "#2d9c8e", "awning": "#2c8278"},
		{"id": "b_gas_station", "wall": "#f0ebe0", "roof": "#d43b2c", "roof_tex": "metal", "wall_tex": "plaster", "style": "gas_station", "accent": "#f0b429", "awning": ""},
		{"id": "b_junk_shack", "wall": "#9c7e62", "roof": "#785842", "roof_tex": "corrugated", "wall_tex": "wood", "style": "shack", "accent": "#b85c2a", "awning": ""},
		{"id": "b_market", "wall": "#efe2c8", "roof": "#3a7d44", "roof_tex": "shingle", "wall_tex": "plaster", "style": "market", "accent": "#489950", "awning": "#348844"},
		{"id": "b_restaurant", "wall": "#e8c4a0", "roof": "#8f2c2c", "roof_tex": "shingle", "wall_tex": "brick", "style": "restaurant", "accent": "#a63028", "awning": "#9c2828"},
		{"id": "b_barber", "wall": "#dcece6", "roof": "#2f6b88", "roof_tex": "shingle", "wall_tex": "plaster", "style": "barber", "accent": "#d63b3b", "awning": "#2e7094"},
		{"id": "b_clothes", "wall": "#eadce8", "roof": "#8a3c6a", "roof_tex": "shingle", "wall_tex": "plaster", "style": "store", "accent": "#b8528a", "awning": "#993d72"},
		{"id": "b_shoes", "wall": "#e4ccb0", "roof": "#b86228", "roof_tex": "shingle", "wall_tex": "brick", "style": "store", "accent": "#cc6e28", "awning": "#c46824"},
		{"id": "b_furniture", "wall": "#e8d6b8", "roof": "#49627a", "roof_tex": "shingle", "wall_tex": "wood", "style": "store", "accent": "#6a482c", "awning": "#4c6882"},
		{"id": "b_appliances", "wall": "#e2ecf4", "roof": "#2d6ea8", "roof_tex": "metal", "wall_tex": "plaster", "style": "store", "accent": "#3888cc", "awning": "#2b78b8"},
		{"id": "b_vacant", "wall": "#cfc5b4", "roof": "#666b72", "roof_tex": "corrugated", "wall_tex": "plaster", "style": "vacant", "accent": "#c83830", "awning": ""},
		{"id": "b_tuner_paint", "wall": "#e6e0ec", "roof": "#9c2e8a", "roof_tex": "corrugated", "wall_tex": "plaster", "style": "tuner_paint", "accent": "#ff4da6", "awning": ""},
		{"id": "b_tuner_body", "wall": "#d4d8de", "roof": "#d46a1e", "roof_tex": "corrugated", "wall_tex": "metal", "style": "tuner_body", "accent": "#ff7a1a", "awning": ""},
		{"id": "b_tuner_neon", "wall": "#242238", "roof": "#18162c", "roof_tex": "metal", "wall_tex": "plaster", "style": "tuner_neon", "accent": "#00f0ff", "awning": ""},
		{"id": "b_tuner_engine", "wall": "#d8d0c6", "roof": "#b82424", "roof_tex": "corrugated", "wall_tex": "brick", "style": "tuner_engine", "accent": "#ff3828", "awning": ""},
	]
	for sp in specs:
		var img: Image = _draw_iso_building(sp)
		_save(img, sp["id"])

func _draw_iso_building(sp: Dictionary) -> Image:
	var img := _new_img(224, 224)
	var cx: float = 112.0
	var cy: float = 138.0
	var wall_c := Color(sp["wall"])
	var roof_c := Color(sp["roof"])
	var acc_c := Color(sp["accent"])
	var style: String = sp["style"]
	var wtex: String = sp["wall_tex"]
	var rtex: String = sp["roof_tex"]

	# Sidewalk / concrete plinth pad (true 2:1 isometric diamond)
	var pad_u: float = 48.0
	var pad_v: float = 42.0
	if style == "small_garage" or style == "shack":
		pad_u = 40.0
		pad_v = 36.0
	elif style == "gas_station":
		pad_u = 52.0
		pad_v = 44.0

	_iso_box(img, cx, cy, -pad_u, pad_u, -pad_v, pad_v, -4.0, 2.0,
		Color("#c4bca8"), Color("#a69e8a"), Color("#88806e"), "stone", "stone", "stone", true)

	if style == "gas_station":
		# Back convenience booth
		_iso_box(img, cx, cy, -38.0, 26.0, -34.0, -8.0, 2.0, 38.0,
			Color("#d8d2c6"), wall_c, wall_c.darkened(0.18), "flat", wtex, wtex, true)
		_iso_rect_left(img, cx, cy, -28.0, -6.0, -8.0, 10.0, 30.0, Color("#7ec4e8"), "glass")
		_iso_rect_left(img, cx, cy, 4.0, 18.0, -8.0, 4.0, 28.0, Color("#5690b2"), "glass")
		# Two red/white fuel pumps in foreground
		for pu in [-20.0, 12.0]:
			_iso_box(img, cx, cy, pu - 5.0, pu + 5.0, 10.0, 20.0, 2.0, 22.0,
				Color("#e8e4da"), Color("#d43b2c"), Color("#9e241a"), "flat", "metal", "metal", true)
			_iso_rect_left(img, cx, cy, pu - 3.0, pu + 3.0, 20.0, 12.0, 18.0, Color("#24303a"), "glass")
		# Canopy pillars
		for pu in [-36.0, 34.0]:
			for pv in [-2.0, 28.0]:
				_iso_box(img, cx, cy, pu - 2.5, pu + 2.5, pv - 2.5, pv + 2.5, 2.0, 44.0,
					Color("#eae6dc"), Color("#d4cec0"), Color("#a8a294"), "flat", "flat", "flat", true)
		# Big iconic KoçPetrol red & yellow canopy roof
		_iso_box(img, cx, cy, -44.0, 44.0, -10.0, 34.0, 44.0, 56.0,
			Color("#e8e4dc"), roof_c, roof_c.darkened(0.20), "metal", "flat", "flat", true)
		_iso_rect_left(img, cx, cy, -42.0, 42.0, 34.0, 46.0, 50.0, acc_c, "flat", Color(0, 0, 0, 0))
		_iso_rect_right(img, cx, cy, 44.0, -8.0, 32.0, 46.0, 50.0, acc_c.darkened(0.12), "flat", Color(0, 0, 0, 0))
		return img

	# Standard building body dimensions
	var bu: float = pad_u - 8.0
	var bv: float = pad_v - 8.0
	var bh: float = 42.0
	if style == "house" or style == "townhall":
		bh = 52.0
	elif style == "small_garage" or style == "shack":
		bh = 34.0

	# Stone foundation course
	_iso_box(img, cx, cy, -bu, bu, -bv, bv, 2.0, 10.0,
		wall_c, Color("#8b7d6a"), Color("#6d6050"), "stone", "stone", "stone", true)
	# Main walls
	_iso_box(img, cx, cy, -bu, bu, -bv, bv, 10.0, bh,
		wall_c.lightened(0.08), wall_c, wall_c.darkened(0.20), "flat", wtex, wtex, true)

	# Roof style
	if style == "tuner_neon" or style == "tuner_body" or style == "vacant":
		# Modern flat parapet roof
		_iso_box(img, cx, cy, -bu - 2.0, bu + 2.0, -bv - 2.0, bv + 2.0, bh, bh + 7.0,
			roof_c.lightened(0.10), roof_c, roof_c.darkened(0.18), rtex, "flat", "flat", true)
		# Roof AC unit
		_iso_box(img, cx, cy, -bu + 8.0, -bu + 20.0, -bv + 8.0, -bv + 18.0, bh + 7.0, bh + 15.0,
			Color("#c4c8cc"), Color("#9aa0a8"), Color("#787e86"), "flat", "shutter", "flat", true)
	else:
		# Classic pitched gable roof (like Stardew & our Nano Banana reference!)
		var peak: float = bh + (26.0 if style != "small_garage" else 18.0)
		_iso_gable_roof(img, cx, cy, -bu - 4.0, bu + 4.0, -bv - 4.0, bv + 4.0,
			bh - 1.0, peak, roof_c, wall_c.darkened(0.14), rtex, true)
		# Brick chimney on houses/shops
		if style in ["house", "cottage", "garage_shop", "restaurant", "shack"]:
			_iso_box(img, cx, cy, -bu + 6.0, -bu + 14.0, -6.0, 2.0, bh + 12.0, peak + 10.0,
				Color("#64564e"), Color("#a65840"), Color("#7d3e2c"), "flat", "brick", "brick", true)

	# Doors, Rolling Shutters, Windows & Distinct Character Details!
	if style in ["garage_shop", "small_garage", "tuner_paint", "tuner_body", "tuner_neon", "tuner_engine"]:
		# Wide rolling shutter garage bay on front-right facade (matching Nano Banana reference!)
		var bay_top: float = minf(bh - 8.0, 32.0)
		_iso_rect_right(img, cx, cy, bu, -bv + 7.0, bv - 7.0, 2.0, bay_top, Color("#788088"), "shutter")
		# Open dark garage interior peek at bottom for player shop
		if sp["id"] == "b_shop_player":
			_iso_rect_right(img, cx, cy, bu, -bv + 9.0, bv - 9.0, 2.0, 14.0, Color("#2c2a2e"), "flat")
			# Signboard & Turkish flag + evil eye accent
			_iso_rect_right(img, cx, cy, bu, -bv + 8.0, bv - 8.0, bay_top + 2.0, bh - 2.0, Color("#f2e4c4"), "wood")
			_iso_rect_right(img, cx, cy, bu, bv - 6.0, bv - 1.0, bay_top + 2.0, bh - 3.0, Color("#d42424"), "flat")
		else:
			# Colored shop signboard above bay
			_iso_rect_right(img, cx, cy, bu, -bv + 5.0, bv - 5.0, bay_top + 2.0, bh - 2.0, acc_c, "flat")

		# Side wooden door & barred workshop window on front-left facade
		_iso_rect_left(img, cx, cy, -bu + 6.0, -bu + 18.0, bv, 2.0, 24.0, Color("#6e4426"), "wood")
		_iso_rect_left(img, cx, cy, -bu + 24.0, bu - 10.0, bv, 14.0, 28.0, Color("#6ca8cc"), "glass")

		# Stack of tires + red toolbox on sidewalk (classic sanayi touch!)
		if style == "garage_shop" or style == "tuner_engine":
			for tz in [2.0, 6.0, 10.0]:
				var tp: Vector2 = _iso(cx, cy, -bu + 24.0, bv + 5.0, tz)
				_fill_ellipse(img, tp.x, tp.y, 7.0, 3.8, Color("#2c2f36"), "flat", true)
				_fill_ellipse(img, tp.x, tp.y - 0.5, 3.2, 1.8, Color("#565c66"), "flat", false)
			_iso_box(img, cx, cy, bu - 18.0, bu - 6.0, bv + 1.0, bv + 8.0, 2.0, 15.0,
				Color("#e04434"), Color("#c43024"), Color("#942018"), "metal", "metal", "metal", true)

		# Bespoke 4 Tuner Shop signatures!
		if style == "tuner_neon":
			# Glowing cyan/magenta neon strip around roof edge & windows!
			var n0: Vector2 = _iso(cx, cy, -bu - 2.0, bv + 2.0, bh + 3.0)
			var n1: Vector2 = _iso(cx, cy, bu + 2.0, bv + 2.0, bh + 3.0)
			var n2: Vector2 = _iso(cx, cy, bu + 2.0, -bv - 2.0, bh + 3.0)
			_line(img, n0, n1, Color("#00f6ff"))
			_line(img, n0 + Vector2(0, 1), n1 + Vector2(0, 1), Color("#ff38d6"))
			_line(img, n1, n2, Color("#00f6ff"))
			_line(img, n1 + Vector2(0, 1), n2 + Vector2(0, 1), Color("#ff38d6"))
			_iso_rect_left(img, cx, cy, -bu + 24.0, bu - 10.0, bv, 14.0, 28.0, Color("#14e8f8"), "glass")
		elif style == "tuner_paint":
			# Rainbow paint accent stripes on left wall
			var pcols := [Color("#ff3b3b"), Color("#ffbe28"), Color("#28d868"), Color("#2c9aff"), Color("#b844ff")]
			for idx in range(pcols.size()):
				var u_s: float = -bu + 6.0 + float(idx) * 11.0
				_iso_rect_left(img, cx, cy, u_s, u_s + 9.0, bv, bh - 10.0, bh - 3.0, pcols[idx], "flat", Color(0, 0, 0, 0))
		elif style == "tuner_body":
			# Carbon fiber accent hood stripe & orange trim
			_iso_rect_left(img, cx, cy, -bu + 2.0, bu - 2.0, bv, bh - 7.0, bh - 2.0, Color("#ff7a1a"), "flat", Color(0, 0, 0, 0))
		elif style == "tuner_engine":
			# Metallic twin exhaust stacks on side
			_iso_box(img, cx, cy, -bu - 5.0, -bu, -10.0, -4.0, 10.0, bh + 18.0,
				Color("#c8ced6"), Color("#9aa2ac"), Color("#707882"), "metal", "metal", "metal", true)

	elif style == "vacant":
		_iso_rect_right(img, cx, cy, bu, -bv + 8.0, bv - 8.0, 2.0, 28.0, Color("#70757c"), "shutter")
		_iso_rect_left(img, cx, cy, -bu + 10.0, bu - 10.0, bv, 12.0, 28.0, Color("#606d76"), "glass")
		# Red FOR RENT sign in window
		_iso_rect_left(img, cx, cy, -8.0, 10.0, bv, 16.0, 24.0, Color("#d43228"), "flat")

	elif style == "shack":
		_iso_rect_left(img, cx, cy, -10.0, 6.0, bv, 2.0, 24.0, Color("#5c3a22"), "wood")
		_iso_rect_right(img, cx, cy, bu, -10.0, 8.0, 12.0, 24.0, Color("#f2ba58"), "glass")
		# Scrap pile beside shack
		_iso_box(img, cx, cy, bu + 1.0, bu + 8.0, -14.0, 10.0, 2.0, 12.0,
			Color("#8a5838"), Color("#6e442a"), Color("#52321e"), "corrugated", "corrugated", "corrugated", true)

	else:
		# Town buildings: house, cottage, townhall, market, restaurant, barber, store
		# Front-left entrance door + big shop window
		_iso_rect_left(img, cx, cy, -bu + 8.0, -bu + 22.0, bv, 2.0, 26.0, Color("#6e4424"), "wood")
		_iso_rect_left(img, cx, cy, -bu + 28.0, bu - 8.0, bv, 10.0, 28.0, Color("#88cce8"), "glass")
		# Second floor windows on tall buildings
		if bh >= 48.0:
			_iso_rect_left(img, cx, cy, -bu + 10.0, -bu + 24.0, bv, 32.0, 44.0, Color("#a0d6f0"), "glass")
			_iso_rect_left(img, cx, cy, bu - 24.0, bu - 10.0, bv, 32.0, 44.0, Color("#a0d6f0"), "glass")
		# Front-right side windows
		_iso_rect_right(img, cx, cy, bu, -bv + 10.0, bv - 10.0, 12.0, 28.0, Color("#76b4d2"), "glass")

		# Striped awning if store
		if sp["awning"] != "":
			var aw_c := Color(sp["awning"])
			var a0: Vector2 = _iso(cx, cy, -bu + 4.0, bv, 31.0)
			var a1: Vector2 = _iso(cx, cy, bu - 4.0, bv, 31.0)
			var a2: Vector2 = _iso(cx, cy, bu - 4.0, bv + 10.0, 24.0)
			var a3: Vector2 = _iso(cx, cy, -bu + 4.0, bv + 10.0, 24.0)
			_fill_poly(img, [a0, a1, a2, a3], aw_c, "awning_stripe", OUTLINE)

		# Signature touches per town building
		if style == "townhall":
			# Turkish flag pole & notice board
			var fp0: Vector2 = _iso(cx, cy, 0.0, bv + 4.0, 2.0)
			var fp1: Vector2 = _iso(cx, cy, 0.0, bv + 4.0, 46.0)
			_line(img, fp0, fp1, Color("#d8d4c8"))
			_fill_poly(img, [fp1, fp1 + Vector2(14, 4), fp1 + Vector2(14, 13), fp1 + Vector2(0, 9)], Color("#d62222"), "flat", OUTLINE)
		elif style == "market":
			# Fruit & veggie crates out front
			_iso_box(img, cx, cy, 6.0, 18.0, bv + 1.0, bv + 8.0, 2.0, 10.0, Color("#e24a38"), Color("#9a6838"), Color("#784c24"), "foliage", "wood", "wood", true)
			_iso_box(img, cx, cy, 20.0, 32.0, bv + 1.0, bv + 8.0, 2.0, 10.0, Color("#54a838"), Color("#9a6838"), Color("#784c24"), "foliage", "wood", "wood", true)
		elif style == "barber":
			# Classic spinning red-white-blue barber pole
			_iso_box(img, cx, cy, -bu + 2.0, -bu + 6.0, bv + 1.0, bv + 5.0, 8.0, 26.0, Color("#d8dce0"), Color("#d63232"), Color("#2c68c8"), "flat", "awning_stripe", "awning_stripe", true)
		elif style == "restaurant":
			# Outdoor lokanta table with checkered cloth
			_iso_box(img, cx, cy, bu - 16.0, bu - 4.0, bv + 2.0, bv + 10.0, 8.0, 12.0, Color("#f4e8d8"), Color("#c83434"), Color("#9e2424"), "awning_stripe", "flat", "flat", true)
		elif style == "house" or style == "cottage":
			# Potted green bushes flanking the door
			var b1: Vector2 = _iso(cx, cy, -bu + 4.0, bv + 5.0, 8.0)
			var b2: Vector2 = _iso(cx, cy, bu - 4.0, bv + 5.0, 8.0)
			_fill_ellipse(img, b1.x, b1.y, 7.0, 6.0, Color("#4a8c3a"), "foliage", true)
			_fill_ellipse(img, b2.x, b2.y, 7.0, 6.0, Color("#4a8c3a"), "foliage", true)

	return img

# ---------------------------------------------------------------------------
# 2. ALL 20 ISOMETRIC VEHICLES (128x96 — 100% UNIFIED 2:1 ISOMETRIC 3/4 VIEW!)
# ---------------------------------------------------------------------------
func _gen_all_vehicles() -> void:
	var vehicles := [
		{"id": "v_scooter", "type": "scooter", "body": "#d94634", "accent": "#f2e8d4", "wing": false, "hood": ""},
		{"id": "v_dogan_scrap", "type": "dogan_scrap", "body": "#8c4a38", "accent": "#6a4c3a", "wing": false, "hood": "#7a523c"},
		{"id": "v_dogan_mid", "type": "dogan", "body": "#9e302c", "accent": "#c8c2b8", "wing": false, "hood": "#b0a89c"},
		{"id": "v_dogan_mint", "type": "dogan", "body": "#a81e24", "accent": "#e4e8ec", "wing": true, "hood": ""},
		{"id": "v_peugeot_206", "type": "peugeot206", "body": "#2466c4", "accent": "#1e222a", "wing": true, "hood": ""},
		{"id": "v_tuner_skyline", "type": "skyline", "body": "#1b58d8", "accent": "#1c2028", "wing": true, "hood": ""},
		{"id": "v_tuner_supra", "type": "supra", "body": "#e85418", "accent": "#1c2028", "wing": true, "hood": ""},
		{"id": "v_tuner_rx7", "type": "rx7", "body": "#e8ba1c", "accent": "#1c2028", "wing": true, "hood": "#2a2d34"},
		{"id": "v_tuner_civic", "type": "hatch_tuner", "body": "#f0ece4", "accent": "#cc2424", "wing": true, "hood": "#282c32"},
		{"id": "v_tuner_evo", "type": "evo", "body": "#d8dce2", "accent": "#cc2828", "wing": true, "hood": ""},
		{"id": "v_tuner_e36", "type": "e36", "body": "#e6b822", "accent": "#1c2028", "wing": true, "hood": ""},
		{"id": "v_tuner_s15", "type": "s15", "body": "#4c94d8", "accent": "#1c2028", "wing": true, "hood": "#2a2e36"},
		{"id": "v_hatchback", "type": "hatch", "body": "#4c88c4", "accent": "#2c3038", "wing": false, "hood": ""},
		{"id": "v_sedan", "type": "sedan", "body": "#8c96a4", "accent": "#2c3038", "wing": false, "hood": ""},
		{"id": "v_suv", "type": "suv", "body": "#2d5a42", "accent": "#282c30", "wing": false, "hood": ""},
		{"id": "v_sport", "type": "supra", "body": "#d82c2c", "accent": "#20242c", "wing": true, "hood": ""},
		{"id": "v_pickup", "type": "pickup", "body": "#3c6896", "accent": "#4a3e34", "wing": false, "hood": ""},
		{"id": "v_van", "type": "van", "body": "#ece8dc", "accent": "#3c6ca8", "wing": false, "hood": ""},
		{"id": "v_classic_coupe", "type": "e36", "body": "#2e7868", "accent": "#e4d8c0", "wing": false, "hood": ""},
		{"id": "v_taxi", "type": "taxi", "body": "#f0c21a", "accent": "#1e2228", "wing": false, "hood": ""},
	]
	for sp in vehicles:
		var img: Image = _draw_iso_vehicle(sp)
		_save(img, sp["id"])

func _draw_iso_vehicle(sp: Dictionary) -> Image:
	var img := _new_img(128, 96)
	var cx: float = 64.0
	var cy: float = 62.0
	var body_c := Color(sp["body"])
	var acc_c := Color(sp["accent"])
	var vtype: String = sp["type"]

	# Grounded isometric drop shadow
	var sh_u: float = 28.0 if vtype != "scooter" else 14.0
	var sh_v: float = 15.0 if vtype != "scooter" else 7.0
	_fill_poly(img, [
		_iso(cx, cy, -sh_u, -sh_v, -2.0),
		_iso(cx, cy, sh_u, -sh_v, -2.0),
		_iso(cx, cy, sh_u, sh_v, -2.0),
		_iso(cx, cy, -sh_u, sh_v, -2.0),
	], SHADOW_COL)

	if vtype == "scooter":
		# Wheels
		for wu in [-9.0, 9.0]:
			var wp: Vector2 = _iso(cx, cy, wu, 2.0, 3.0)
			_fill_ellipse(img, wp.x, wp.y, 4.5, 4.5, Color("#24262c"), "flat", true)
			_fill_ellipse(img, wp.x, wp.y, 2.0, 2.0, Color("#aeb4bc"), "flat", false)
		# Body fairing & deck
		_iso_box(img, cx, cy, -11.0, 11.0, -4.0, 4.0, 4.0, 12.0, body_c.lightened(0.10), body_c, body_c.darkened(0.20), "metal", "metal", "metal", true)
		# Tan leather seat
		_iso_box(img, cx, cy, -10.0, 1.0, -3.5, 3.5, 12.0, 16.0, Color("#9c6638"), Color("#7c4c24"), Color("#5c3618"), "flat", "flat", "flat", true)
		# Front steering column & headlight
		_iso_box(img, cx, cy, 7.0, 12.0, -3.5, 3.5, 12.0, 22.0, body_c.lightened(0.14), body_c, body_c.darkened(0.18), "metal", "metal", "metal", true)
		_iso_rect_right(img, cx, cy, 12.0, -2.0, 2.0, 15.0, 20.0, Color("#fff4b8"), "glass")
		# Handlebar
		_line(img, _iso(cx, cy, 9.0, -7.0, 22.0), _iso(cx, cy, 9.0, 7.0, 22.0), Color("#d4d8dc"))
		return img

	# Standard car footprint (front points +u = down-right!)
	var len_u: float = 25.0
	var wid_v: float = 13.0
	var lower_h: float = 12.0
	var cabin_u0: float = -13.0
	var cabin_u1: float = 8.0
	var cabin_h: float = 22.0

	match vtype:
		"peugeot206", "hatch_tuner", "hatch":
			len_u = 22.0; wid_v = 12.5; lower_h = 12.0; cabin_u0 = -20.0; cabin_u1 = 6.0; cabin_h = 22.0
		"suv":
			len_u = 26.0; wid_v = 14.0; lower_h = 15.0; cabin_u0 = -23.0; cabin_u1 = 7.0; cabin_h = 27.0
		"van":
			len_u = 28.0; wid_v = 14.0; lower_h = 15.0; cabin_u0 = -26.0; cabin_u1 = 18.0; cabin_h = 29.0
		"pickup":
			len_u = 27.0; wid_v = 13.5; lower_h = 13.0; cabin_u0 = -4.0; cabin_u1 = 10.0; cabin_h = 25.0
		"supra", "rx7", "s15":
			len_u = 26.0; wid_v = 13.5; lower_h = 10.5; cabin_u0 = -15.0; cabin_u1 = 4.0; cabin_h = 19.5
		"skyline", "evo", "e36":
			len_u = 26.0; wid_v = 13.5; lower_h = 11.5; cabin_u0 = -14.0; cabin_u1 = 6.0; cabin_h = 21.0
		"dogan", "dogan_scrap", "taxi", "sedan":
			len_u = 25.0; wid_v = 13.0; lower_h = 11.5; cabin_u0 = -14.0; cabin_u1 = 7.0; cabin_h = 21.5

	# Wheels (visible on front-left side v = +wid_v)
	for wu in [-len_u + 8.0, len_u - 8.0]:
		var wp: Vector2 = _iso(cx, cy, wu, wid_v + 0.5, 4.0)
		_fill_ellipse(img, wp.x, wp.y, 5.5, 5.5, Color("#1f2228"), "flat", true)
		var rim_c: Color = Color("#d8dde4") if vtype != "dogan_scrap" else Color("#786454")
		_fill_ellipse(img, wp.x, wp.y, 2.7, 2.7, rim_c, "metal", false)

	# Lower chassis body
	var top_c: Color = body_c.lightened(0.14)
	var left_c: Color = body_c
	var right_c: Color = body_c.darkened(0.18)
	_iso_box(img, cx, cy, -len_u, len_u, -wid_v, wid_v, 3.0, lower_h, top_c, left_c, right_c, "metal", "metal", "metal", true)

	# Pickup open truck bed
	if vtype == "pickup":
		_iso_box(img, cx, cy, -len_u + 2.0, -5.0, -wid_v + 2.0, wid_v - 2.0, lower_h - 3.0, lower_h + 0.5,
			Color("#3c3632"), Color("#2c2622"), Color("#24201c"), "wood", "flat", "flat", false)

	# Custom carbon/primed hood patch if specified
	if sp["hood"] != "":
		var hc := Color(sp["hood"])
		_fill_poly(img, [
			_iso(cx, cy, cabin_u1 + 1.0, -wid_v + 2.0, lower_h),
			_iso(cx, cy, len_u - 1.0, -wid_v + 2.0, lower_h),
			_iso(cx, cy, len_u - 1.0, wid_v - 2.0, lower_h),
			_iso(cx, cy, cabin_u1 + 1.0, wid_v - 2.0, lower_h),
		], hc, "metal", OUTLINE)

	# Sloped isometric cabin & windshield
	var cw_v: float = wid_v - 2.2
	var r_nw: Vector2 = _iso(cx, cy, cabin_u0 + 2.0, -cw_v, cabin_h)
	var r_ne: Vector2 = _iso(cx, cy, cabin_u1 - 3.0, -cw_v, cabin_h)
	var r_se: Vector2 = _iso(cx, cy, cabin_u1 - 3.0, cw_v, cabin_h)
	var r_sw: Vector2 = _iso(cx, cy, cabin_u0 + 2.0, cw_v, cabin_h)

	var b_nw: Vector2 = _iso(cx, cy, cabin_u0 - 1.0, -wid_v + 0.5, lower_h)
	var b_ne: Vector2 = _iso(cx, cy, cabin_u1 + 3.0, -wid_v + 0.5, lower_h)
	var b_se: Vector2 = _iso(cx, cy, cabin_u1 + 3.0, wid_v - 0.5, lower_h)
	var b_sw: Vector2 = _iso(cx, cy, cabin_u0 - 1.0, wid_v - 0.5, lower_h)

	var glass_c := Color("#4e84a8") if vtype != "dogan_scrap" else Color("#5c686e")
	# Side windows (front-left)
	_fill_poly(img, [r_sw, r_se, b_se, b_sw], glass_c, "glass", OUTLINE)
	# Pillar divider on side window
	var mid_top: Vector2 = r_sw.lerp(r_se, 0.5)
	var mid_bot: Vector2 = b_sw.lerp(b_se, 0.5)
	_line(img, mid_top, mid_bot, body_c.darkened(0.25))
	# Sloped front windshield (front-right)
	_fill_poly(img, [r_se, r_ne, b_ne, b_se], glass_c.lightened(0.14), "glass", OUTLINE)
	# Roof panel
	_fill_poly(img, [r_nw, r_ne, r_se, r_sw], top_c.lightened(0.06), "metal", OUTLINE)

	# Front grille & iconic headlights (on u = +len_u face!)
	_iso_rect_right(img, cx, cy, len_u, -wid_v + 2.0, wid_v - 2.0, 4.0, lower_h - 3.0, acc_c, "flat")
	var hl_col := Color("#fff2b0")
	if vtype == "peugeot206":
		# Unmistakable Peugeot 206 swept-back cat-eye headlights + black bumper grille
		_iso_rect_right(img, cx, cy, len_u, -wid_v + 1.0, -wid_v + 6.5, 6.0, lower_h - 1.0, hl_col, "glass")
		_iso_rect_right(img, cx, cy, len_u, wid_v - 6.5, wid_v - 1.0, 6.0, lower_h - 1.0, hl_col, "glass")
		_iso_rect_left(img, cx, cy, -len_u + 3.0, len_u - 4.0, wid_v, 6.0, 8.0, Color("#20242c"), "flat", Color(0, 0, 0, 0))
	elif vtype == "e36":
		# Signature BMW twin kidney grille
		_iso_rect_right(img, cx, cy, len_u, -4.0, -0.5, 5.5, lower_h - 2.0, Color("#181c22"), "flat", Color("#d8dde4"))
		_iso_rect_right(img, cx, cy, len_u, 0.5, 4.0, 5.5, lower_h - 2.0, Color("#181c22"), "flat", Color("#d8dde4"))
		_iso_rect_right(img, cx, cy, len_u, -wid_v + 1.0, -5.0, 6.0, lower_h - 2.0, hl_col, "glass")
		_iso_rect_right(img, cx, cy, len_u, 5.0, wid_v - 1.0, 6.0, lower_h - 2.0, hl_col, "glass")
	elif vtype == "skyline" or vtype == "evo":
		# Big silver front intercooler + aggressive headlights
		_iso_rect_right(img, cx, cy, len_u, -6.5, 6.5, 4.0, 8.0, Color("#c4ccd6"), "shutter")
		_iso_rect_right(img, cx, cy, len_u, -wid_v + 1.0, -6.0, 7.5, lower_h - 1.5, hl_col, "glass")
		_iso_rect_right(img, cx, cy, len_u, 6.0, wid_v - 1.0, 7.5, lower_h - 1.5, hl_col, "glass")
	else:
		_iso_rect_right(img, cx, cy, len_u, -wid_v + 1.5, -wid_v + 6.0, 6.0, lower_h - 2.0, hl_col, "glass")
		_iso_rect_right(img, cx, cy, len_u, wid_v - 6.0, wid_v - 1.5, 6.0, lower_h - 2.0, hl_col, "glass")

	# Side body trim / racing stripe / taxi checker
	if vtype == "taxi":
		_iso_rect_left(img, cx, cy, -len_u + 3.0, len_u - 3.0, wid_v, 6.5, 9.0, Color("#1c2026"), "awning_stripe", Color(0, 0, 0, 0))
		# Roof TAKSİ sign
		_iso_box(img, cx, cy, -4.0, 4.0, -4.0, 4.0, cabin_h, cabin_h + 4.0, Color("#fff4a0"), Color("#f0c420"), Color("#c89814"), "flat", "flat", "flat", true)
	elif vtype == "van":
		_iso_rect_left(img, cx, cy, -len_u + 4.0, len_u - 4.0, wid_v, 7.0, 10.5, acc_c, "flat", Color(0, 0, 0, 0))
	elif vtype == "dogan":
		# Classic Tofaş chrome beltline trim
		_line(img, _iso(cx, cy, -len_u + 1.0, wid_v, 8.5), _iso(cx, cy, len_u - 1.0, wid_v, 8.5), Color("#e6eaee"))

	# Rear spoiler / GT Wing for tuners & mint Doğan
	if bool(sp["wing"]):
		if vtype in ["peugeot206", "hatch_tuner"]:
			# Sleek roof-edge hatchback lip spoiler (Peugeot 206 GTI / Civic EK9)
			_iso_box(img, cx, cy, cabin_u0 - 1.0, cabin_u0 + 4.5, -cw_v - 0.5, cw_v + 0.5, cabin_h - 0.5, cabin_h + 2.0,
				body_c.lightened(0.10), body_c, body_c.darkened(0.18), "metal", "flat", "flat", true)
		else:
			var wing_z: float = lower_h + 6.0
			var wing_c: Color = Color("#242830") if vtype in ["skyline", "rx7", "s15"] else body_c.darkened(0.08)
			_line(img, _iso(cx, cy, -len_u + 2.0, -wid_v + 3.0, lower_h), _iso(cx, cy, -len_u + 2.0, -wid_v + 3.0, wing_z), OUTLINE)
			_line(img, _iso(cx, cy, -len_u + 2.0, wid_v - 3.0, lower_h), _iso(cx, cy, -len_u + 2.0, wid_v - 3.0, wing_z), OUTLINE)
			_iso_box(img, cx, cy, -len_u - 1.0, -len_u + 4.0, -wid_v + 1.0, wid_v - 1.0, wing_z, wing_z + 2.5,
				wing_c.lightened(0.14), wing_c, wing_c.darkened(0.18), "metal", "flat", "flat", true)

	return img

# ---------------------------------------------------------------------------
# 3. TREES (4 SEASONS — TRUNK IN BOTTOM 36%, CANOPY TOP 64%), FOUNTAIN, FOOD CART
# ---------------------------------------------------------------------------
func _gen_trees_and_landmarks() -> void:
	var seasons := [
		{"id": "p_tree_spring", "c1": "#58a846", "c2": "#78c85a", "c3": "#3d7a32", "blossom": "#f7a8c4"},
		{"id": "p_tree_summer", "c1": "#3c8e38", "c2": "#5cb248", "c3": "#276428", "blossom": ""},
		{"id": "p_tree_autumn", "c1": "#d46a28", "c2": "#ec9a34", "c3": "#9c3c1c", "blossom": "#f2c844"},
		{"id": "p_tree_winter", "c1": "#7ea0b4", "c2": "#dceef8", "c3": "#4c6a7e", "blossom": "#ffffff"},
	]
	for s in seasons:
		var img := _new_img(112, 136)
		var cx: float = 56.0
		# Ground shadow oval
		_fill_ellipse(img, cx, 122.0, 26.0, 11.0, SHADOW_COL)
		# Sturdy root flare & textured wooden trunk (strictly within y=88..126 -> bottom 36%!)
		_fill_poly(img, [
			Vector2(cx - 10, 122), Vector2(cx - 6, 86), Vector2(cx + 6, 86), Vector2(cx + 11, 122)
		], Color("#7a4e2c"), "wood", OUTLINE)
		_fill_poly(img, [
			Vector2(cx + 1, 122), Vector2(cx + 1, 86), Vector2(cx + 6, 86), Vector2(cx + 11, 122)
		], Color("#5a361c"), "wood", Color(0, 0, 0, 0))
		# Lush layered Stardew-style pixel foliage puffs (y=12..86 -> top 64%!)
		var c1 := Color(s["c1"])
		var c2 := Color(s["c2"])
		var c3 := Color(s["c3"])
		_fill_ellipse(img, cx, 66.0, 38.0, 22.0, c3, "foliage", false)
		_fill_ellipse(img, cx - 19.0, 56.0, 23.0, 17.0, c1, "foliage", false)
		_fill_ellipse(img, cx + 19.0, 58.0, 23.0, 16.0, c3.lerp(c1, 0.55), "foliage", false)
		_fill_ellipse(img, cx, 46.0, 30.0, 21.0, c1, "foliage", false)
		_fill_ellipse(img, cx - 10.0, 34.0, 21.0, 15.0, c2, "foliage", false)
		_fill_ellipse(img, cx + 9.0, 39.0, 16.0, 12.0, c2.darkened(0.06), "foliage", false)
		if s["blossom"] != "":
			var bc := Color(s["blossom"])
			for i in range(18):
				var bx: int = int(cx - 26.0 + _hash2(i, 11) * 52.0)
				var by: int = int(26.0 + _hash2(i, 29) * 44.0)
				_px(img, bx, by, bc)
				_px(img, bx + 1, by, bc)
				_px(img, bx, by + 1, bc.lightened(0.15))
		_add_crisp_outline(img, OUTLINE)
		_save(img, s["id"])

	# Isometric Town Fountain (p_fountain)
	var fimg := _new_img(144, 120)
	var fcx: float = 72.0; var fcy: float = 74.0
	_fill_ellipse(fimg, fcx, fcy + 16.0, 54.0, 27.0, SHADOW_COL)
	_fill_ellipse(fimg, fcx, fcy + 12.0, 50.0, 25.0, Color("#989082"), "stone", true)
	_fill_ellipse(fimg, fcx, fcy + 4.0, 48.0, 23.0, Color("#c4bcb0"), "stone", true)
	_fill_ellipse(fimg, fcx, fcy + 4.0, 40.0, 18.0, Color("#3a98c8"), "glass", true)
	# Center tiered stone pedestal
	_iso_box(fimg, fcx, fcy + 2.0, -7.0, 7.0, -7.0, 7.0, 2.0, 24.0, Color("#d4ccc0"), Color("#b8b0a2"), Color("#948c7e"), "stone", "stone", "stone", true)
	_fill_ellipse(fimg, fcx, fcy - 22.0, 18.0, 9.0, Color("#ccc4b6"), "stone", true)
	_fill_ellipse(fimg, fcx, fcy - 23.0, 13.0, 6.0, Color("#56b8e4"), "glass", false)
	# Water spout arc
	_line(fimg, Vector2(fcx, fcy - 24), Vector2(fcx, fcy - 38), Color("#d8f4ff"))
	_line(fimg, Vector2(fcx, fcy - 38), Vector2(fcx - 10, fcy - 22), Color("#a8e4fc"))
	_line(fimg, Vector2(fcx, fcy - 38), Vector2(fcx + 10, fcy - 22), Color("#a8e4fc"))
	_save(fimg, "p_fountain")

	# Isometric Street Food Cart (p_food_cart — Sokakçı Memo!)
	var cimg := _new_img(112, 112)
	var ccx: float = 56.0; var ccy: float = 78.0
	_iso_box(cimg, ccx, ccy, -20.0, 20.0, -12.0, 12.0, 6.0, 26.0, Color("#e8d4b0"), Color("#b8442c"), Color("#8e2e1c"), "wood", "wood", "wood", true)
	# Wheels
	for wu in [-12.0, 12.0]:
		var wp: Vector2 = _iso(ccx, ccy, wu, 12.0, 5.0)
		_fill_ellipse(cimg, wp.x, wp.y, 5.5, 5.5, Color("#2a2624"), "flat", true)
		_fill_ellipse(cimg, wp.x, wp.y, 2.5, 2.5, Color("#d8c8a8"), "flat", false)
	# Glass simit showcase & grill glow
	_iso_box(cimg, ccx, ccy, -16.0, 2.0, -9.0, 9.0, 26.0, 38.0, Color("#a8dcf2"), Color("#82c4e4"), Color("#64a6c8"), "glass", "glass", "glass", true)
	_iso_box(cimg, ccx, ccy, 4.0, 17.0, -8.0, 8.0, 26.0, 32.0, Color("#f4882c"), Color("#42464c"), Color("#2c3036"), "foliage", "metal", "metal", true)
	# Canopy poles + red-white striped canopy
	for pu in [-18.0, 18.0]:
		for pv in [-10.0, 10.0]:
			_line(cimg, _iso(ccx, ccy, pu, pv, 26.0), _iso(ccx, ccy, pu, pv, 50.0), Color("#4a3a2c"))
	_iso_gable_roof(cimg, ccx, ccy, -22.0, 22.0, -14.0, 14.0, 48.0, 58.0, Color("#d4382c"), Color("#f4ece0"), "awning_stripe", true)
	_save(cimg, "p_food_cart")

# ---------------------------------------------------------------------------
# 4. ALL 35 OUTDOOR ISOMETRIC PROPS (96x96)
# ---------------------------------------------------------------------------
func _gen_all_props() -> void:
	var list := [
		"prop_atm", "prop_barrels", "prop_bench", "prop_bike", "prop_bus_stop",
		"prop_bush", "prop_cafe_table", "prop_car_jack", "prop_cargo_box", "prop_compressor",
		"prop_cone", "prop_dumpster", "prop_engine_pallet", "prop_flowerbed", "prop_fuel_island",
		"prop_hydrant", "prop_kiosk", "prop_lamp", "prop_mailbox", "prop_notice_board",
		"prop_pier", "prop_planter_tree", "prop_reeds", "prop_rock", "prop_scrap_pile",
		"prop_scrap_stack", "prop_signpost", "prop_tea_stools", "prop_tires", "prop_toolbox_cart",
		"prop_totem", "prop_trash_bin", "prop_veggie_patch", "prop_well", "prop_woodpile"
	]
	for id in list:
		_save(_draw_iso_prop(id), id)

func _draw_iso_prop(id: String) -> Image:
	var img := _new_img(96, 96)
	var cx: float = 48.0; var cy: float = 68.0
	match id:
		"prop_lamp":
			_fill_ellipse(img, cx, cy + 4.0, 10.0, 5.0, SHADOW_COL)
			_iso_box(img, cx, cy, -4.0, 4.0, -4.0, 4.0, 0.0, 8.0, Color("#4c545e"), Color("#383e46"), Color("#282c34"), "metal", "metal", "metal", true)
			_iso_box(img, cx, cy, -2.0, 2.0, -2.0, 2.0, 8.0, 46.0, Color("#4c545e"), Color("#383e46"), Color("#282c34"), "metal", "metal", "metal", true)
			_iso_box(img, cx, cy, -5.0, 5.0, -5.0, 5.0, 46.0, 56.0, Color("#3a404a"), Color("#fff0a8"), Color("#f2d474"), "metal", "glass", "glass", true)
		"prop_bench":
			_iso_box(img, cx, cy, -18.0, 18.0, -7.0, 7.0, 6.0, 10.0, Color("#a86e3c"), Color("#86542a"), Color("#683e1c"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -18.0, 18.0, -8.0, -5.0, 10.0, 20.0, Color("#a86e3c"), Color("#86542a"), Color("#683e1c"), "wood", "wood", "wood", true)
			for u in [-14.0, 14.0]:
				_iso_box(img, cx, cy, u - 2.0, u + 2.0, -6.0, 6.0, 0.0, 6.0, Color("#3c424a"), Color("#2c3038"), Color("#20242a"), "metal", "metal", "metal", true)
		"prop_trash_bin":
			_iso_box(img, cx, cy, -7.0, 7.0, -7.0, 7.0, 0.0, 18.0, Color("#5a6c78"), Color("#445662"), Color("#30404a"), "metal", "metal", "metal", true)
			_iso_box(img, cx, cy, -8.0, 8.0, -8.0, 8.0, 18.0, 21.0, Color("#6e808c"), Color("#4c5e6a"), Color("#384852"), "metal", "flat", "flat", true)
		"prop_bus_stop":
			_iso_box(img, cx, cy, -24.0, 24.0, -12.0, 12.0, 0.0, 3.0, Color("#b8b2a4"), Color("#948e80"), Color("#787266"), "stone", "flat", "flat", true)
			_iso_box(img, cx, cy, -22.0, 22.0, -11.0, -9.0, 3.0, 32.0, Color("#42688a"), Color("#7ab4d8"), Color("#548cb0"), "metal", "glass", "glass", true)
			_iso_box(img, cx, cy, -16.0, 16.0, -6.0, 2.0, 3.0, 11.0, Color("#a8703c"), Color("#845428"), Color("#663e1c"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -24.0, 24.0, -13.0, 11.0, 32.0, 37.0, Color("#3a6a9c"), Color("#2a507a"), Color("#1e3c5c"), "metal", "metal", "metal", true)
		"prop_kiosk":
			_iso_box(img, cx, cy, -16.0, 16.0, -14.0, 14.0, 0.0, 30.0, Color("#d43c32"), Color("#e8dcc4"), Color("#c4b69e"), "flat", "wood", "wood", true)
			_iso_rect_left(img, cx, cy, -12.0, 12.0, 14.0, 12.0, 26.0, Color("#80c4e6"), "glass")
			_iso_gable_roof(img, cx, cy, -18.0, 18.0, -16.0, 16.0, 29.0, 38.0, Color("#c8382c"), Color("#e8dcc4"), "awning_stripe", true)
		"prop_atm":
			_iso_box(img, cx, cy, -9.0, 9.0, -8.0, 8.0, 0.0, 30.0, Color("#2c6cb0"), Color("#245894"), Color("#1a4272"), "metal", "metal", "metal", true)
			_iso_rect_left(img, cx, cy, -6.0, 6.0, 8.0, 16.0, 25.0, Color("#6cf0e8"), "glass")
		"prop_hydrant":
			_iso_box(img, cx, cy, -4.0, 4.0, -4.0, 4.0, 0.0, 15.0, Color("#e23b2c"), Color("#c42a1e"), Color("#941c14"), "metal", "metal", "metal", true)
			_iso_box(img, cx, cy, -6.0, 6.0, -2.5, 2.5, 8.0, 12.0, Color("#e23b2c"), Color("#c42a1e"), Color("#941c14"), "metal", "flat", "flat", true)
		"prop_mailbox":
			_iso_box(img, cx, cy, -2.0, 2.0, -2.0, 2.0, 0.0, 16.0, Color("#6e4c30"), Color("#583a22"), Color("#422a18"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -7.0, 7.0, -4.0, 4.0, 16.0, 24.0, Color("#d6b42c"), Color("#b8941c"), Color("#8e7012"), "metal", "metal", "metal", true)
		"prop_signpost":
			_iso_box(img, cx, cy, -2.0, 2.0, -2.0, 2.0, 0.0, 32.0, Color("#8a623c"), Color("#6e4c2a"), Color("#52361c"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -12.0, 12.0, -3.0, 3.0, 24.0, 31.0, Color("#e8d4a4"), Color("#c8b07c"), Color("#a48c5c"), "wood", "wood", "wood", true)
		"prop_tires":
			for tz in [0.0, 5.0, 10.0]:
				var tp: Vector2 = _iso(cx, cy, -4.0, 0.0, tz)
				_fill_ellipse(img, tp.x, tp.y, 11.0, 6.0, Color("#2a2d34"), "flat", true)
				_fill_ellipse(img, tp.x, tp.y - 1.0, 5.0, 2.6, Color("#565c66"), "flat", false)
			var tp2: Vector2 = _iso(cx, cy, 10.0, 6.0, 2.0)
			_fill_ellipse(img, tp2.x, tp2.y, 10.0, 5.5, Color("#2a2d34"), "flat", true)
			_fill_ellipse(img, tp2.x, tp2.y - 1.0, 4.5, 2.4, Color("#565c66"), "flat", false)
		"prop_barrels":
			for b in [[-8.0, -4.0, "#2c6ea8"], [8.0, -2.0, "#c83c2c"], [0.0, 8.0, "#38884c"]]:
				var bc := Color(b[2])
				_iso_box(img, cx, cy, b[0] - 5.5, b[0] + 5.5, b[1] - 5.5, b[1] + 5.5, 0.0, 18.0, bc.lightened(0.14), bc, bc.darkened(0.22), "metal", "metal", "metal", true)
		"prop_toolbox_cart":
			_iso_box(img, cx, cy, -12.0, 12.0, -8.0, 8.0, 3.0, 22.0, Color("#e24434"), Color("#c42e22"), Color("#941e16"), "metal", "shutter", "metal", true)
		"prop_compressor":
			_iso_box(img, cx, cy, -12.0, 12.0, -7.0, 7.0, 3.0, 15.0, Color("#d8442c"), Color("#b8301e"), Color("#8e2012"), "metal", "metal", "metal", true)
			_iso_box(img, cx, cy, -5.0, 5.0, -4.0, 4.0, 15.0, 23.0, Color("#606872"), Color("#444c54"), Color("#30363e"), "metal", "metal", "metal", true)
		"prop_car_jack":
			_iso_box(img, cx, cy, -11.0, 11.0, -5.0, 5.0, 1.0, 7.0, Color("#d83c2c"), Color("#b2281c"), Color("#861c12"), "metal", "metal", "metal", true)
			_line(img, _iso(cx, cy, -11.0, 0.0, 5.0), _iso(cx, cy, -22.0, 0.0, 22.0), Color("#c8ced6"))
		"prop_engine_pallet":
			_iso_box(img, cx, cy, -14.0, 14.0, -11.0, 11.0, 0.0, 4.0, Color("#b0824c"), Color("#8c6234"), Color("#6a4822"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -9.0, 9.0, -7.0, 7.0, 4.0, 18.0, Color("#969ea8"), Color("#727a84"), Color("#545c66"), "metal", "shutter", "metal", true)
		"prop_cone":
			_iso_box(img, cx, cy, -6.0, 6.0, -6.0, 6.0, 0.0, 2.0, Color("#e8621c"), Color("#c44a12"), Color("#94340a"), "flat", "flat", "flat", true)
			var top: Vector2 = _iso(cx, cy, 0.0, 0.0, 18.0)
			_fill_poly(img, [top, _iso(cx, cy, 4.5, 4.5, 2.0), _iso(cx, cy, -4.5, 4.5, 2.0)], Color("#f26c1e"), "flat", OUTLINE)
			_fill_poly(img, [top, _iso(cx, cy, 4.5, -4.5, 2.0), _iso(cx, cy, 4.5, 4.5, 2.0)], Color("#cc5012"), "flat", OUTLINE)
			_line(img, _iso(cx, cy, -2.5, 2.5, 9.0), _iso(cx, cy, 2.5, 2.5, 9.0), Color("#ffffff"))
		"prop_dumpster":
			_iso_box(img, cx, cy, -18.0, 18.0, -11.0, 11.0, 2.0, 22.0, Color("#24302c"), Color("#346e48"), Color("#245234"), "metal", "corrugated", "corrugated", true)
			_iso_box(img, cx, cy, -19.0, 19.0, -12.0, 12.0, 22.0, 25.0, Color("#2a3238"), Color("#20262c"), Color("#181c22"), "metal", "flat", "flat", true)
		"prop_notice_board":
			for u in [-13.0, 13.0]:
				_iso_box(img, cx, cy, u - 2.0, u + 2.0, -2.0, 2.0, 0.0, 28.0, Color("#8a5c34"), Color("#6c4424"), Color("#4e3018"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -16.0, 16.0, -3.0, 3.0, 14.0, 34.0, Color("#a47242"), Color("#c89c62"), Color("#8e6438"), "wood", "plaster", "wood", true)
			_iso_rect_left(img, cx, cy, -11.0, -3.0, 3.0, 22.0, 30.0, Color("#f6eed8"), "flat")
			_iso_rect_left(img, cx, cy, 1.0, 10.0, 3.0, 18.0, 28.0, Color("#ffe48c"), "flat")
		"prop_scrap_pile", "prop_scrap_stack":
			var h_add: float = 10.0 if id == "prop_scrap_stack" else 0.0
			_iso_box(img, cx, cy, -22.0, 22.0, -14.0, 14.0, 0.0, 12.0 + h_add * 0.4, Color("#8c5838"), Color("#724228"), Color("#56301c"), "corrugated", "corrugated", "corrugated", true)
			_iso_box(img, cx, cy, -16.0, 14.0, -10.0, 10.0, 12.0 + h_add * 0.4, 22.0 + h_add, Color("#607484"), Color("#485c6c"), Color("#344452"), "metal", "corrugated", "metal", true)
		"prop_fuel_island":
			_iso_box(img, cx, cy, -16.0, 16.0, -8.0, 8.0, 0.0, 4.0, Color("#c0b8aa"), Color("#9a9284"), Color("#7a7266"), "stone", "flat", "flat", true)
			_iso_box(img, cx, cy, -8.0, 8.0, -5.0, 5.0, 4.0, 24.0, Color("#e8e4dc"), Color("#d43a2c"), Color("#9c2218"), "metal", "metal", "metal", true)
			_iso_rect_left(img, cx, cy, -5.0, 5.0, 5.0, 14.0, 21.0, Color("#2a3640"), "glass")
		"prop_totem":
			_iso_box(img, cx, cy, -6.0, 6.0, -4.0, 4.0, 0.0, 48.0, Color("#d43a2c"), Color("#e8e4dc"), Color("#b8b2a6"), "metal", "flat", "flat", true)
			_iso_rect_left(img, cx, cy, -5.0, 5.0, 4.0, 34.0, 46.0, Color("#d43a2c"), "flat")
			_iso_rect_left(img, cx, cy, -4.0, 4.0, 4.0, 18.0, 30.0, Color("#1e262e"), "flat")
		"prop_cargo_box":
			_iso_box(img, cx, cy, -12.0, 12.0, -10.0, 10.0, 0.0, 18.0, Color("#d4a464"), Color("#b88648"), Color("#926632"), "wood", "wood", "wood", true)
			_line(img, _iso(cx, cy, -12.0, 0.0, 18.0), _iso(cx, cy, 12.0, 0.0, 18.0), Color("#f2e4c4"))
		"prop_bike":
			for u in [-9.0, 9.0]:
				var wp: Vector2 = _iso(cx, cy, u, 0.0, 5.0)
				_fill_ellipse(img, wp.x, wp.y, 5.5, 5.5, Color("#242830"), "flat", true)
				_fill_ellipse(img, wp.x, wp.y, 3.0, 3.0, Color(0, 0, 0, 0), "flat", false)
			_line(img, _iso(cx, cy, -9.0, 0.0, 5.0), _iso(cx, cy, 0.0, 0.0, 13.0), Color("#d44234"))
			_line(img, _iso(cx, cy, 0.0, 0.0, 13.0), _iso(cx, cy, 9.0, 0.0, 5.0), Color("#d44234"))
			_line(img, _iso(cx, cy, 9.0, 0.0, 5.0), _iso(cx, cy, 7.0, 0.0, 17.0), Color("#d44234"))
		"prop_cafe_table":
			_iso_box(img, cx, cy, -2.0, 2.0, -2.0, 2.0, 0.0, 14.0, Color("#4a3e36"), Color("#382e28"), Color("#28201c"), "metal", "flat", "flat", true)
			_fill_ellipse(img, cx, cy - 14.0, 15.0, 8.0, Color("#f2e6d0"), "wood", true)
			# Umbrella
			_line(img, _iso(cx, cy, 0.0, 0.0, 14.0), _iso(cx, cy, 0.0, 0.0, 38.0), Color("#6e4a2a"))
			_fill_ellipse(img, cx, cy - 36.0, 22.0, 11.0, Color("#c83c32"), "awning_stripe", true)
		"prop_tea_stools":
			for pos in [[-10.0, 0.0], [10.0, 0.0], [0.0, 10.0]]:
				_iso_box(img, cx, cy, pos[0] - 4.0, pos[0] + 4.0, pos[1] - 4.0, pos[1] + 4.0, 0.0, 8.0, Color("#b88248"), Color("#926230"), Color("#6e4820"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -5.0, 5.0, -8.0, 2.0, 0.0, 12.0, Color("#c89254"), Color("#9c6a34"), Color("#784e22"), "wood", "wood", "wood", true)
		"prop_pier":
			_iso_box(img, cx, cy, -26.0, 26.0, -14.0, 14.0, 2.0, 7.0, Color("#a67444"), Color("#80542c"), Color("#5e3c1e"), "wood", "wood", "wood", true)
			for u in [-22.0, 22.0]:
				for v in [-12.0, 12.0]:
					_iso_box(img, cx, cy, u - 2.0, u + 2.0, v - 2.0, v + 2.0, -6.0, 11.0, Color("#784e2a"), Color("#5e3c1e"), Color("#462c14"), "wood", "wood", "wood", true)
		"prop_bush":
			_fill_ellipse(img, cx, cy + 4.0, 18.0, 9.0, SHADOW_COL)
			_fill_ellipse(img, cx, cy - 3.0, 18.0, 12.0, Color("#3e8836"), "foliage", true)
			_fill_ellipse(img, cx - 5.0, cy - 7.0, 11.0, 8.0, Color("#5cb048"), "foliage", false)
		"prop_flowerbed":
			_iso_box(img, cx, cy, -20.0, 20.0, -10.0, 10.0, 0.0, 6.0, Color("#6b4a2e"), Color("#9a7248"), Color("#785634"), "foliage", "wood", "wood", true)
			var fcols := [Color("#ff5268"), Color("#ffd238"), Color("#ff8c38"), Color("#b868ff")]
			for i in range(14):
				var fp: Vector2 = _iso(cx, cy, -16.0 + _hash2(i, 3) * 32.0, -7.0 + _hash2(i, 7) * 14.0, 8.0)
				_fill_ellipse(img, fp.x, fp.y, 2.5, 2.5, fcols[i % fcols.size()], "flat", false)
		"prop_planter_tree":
			_iso_box(img, cx, cy, -10.0, 10.0, -10.0, 10.0, 0.0, 12.0, Color("#785236"), Color("#c47044"), Color("#96502e"), "flat", "brick", "brick", true)
			_iso_box(img, cx, cy, -2.0, 2.0, -2.0, 2.0, 12.0, 24.0, Color("#7a4e2c"), Color("#623c20"), Color("#4c2c16"), "wood", "wood", "wood", true)
			_fill_ellipse(img, cx, cy - 32.0, 16.0, 13.0, Color("#46983e"), "foliage", true)
		"prop_reeds":
			for i in range(-4, 5):
				var rx: float = cx + float(i) * 4.5
				var rh: float = 18.0 + _hash2(i, 5) * 14.0
				_line(img, Vector2(rx, cy + 4), Vector2(rx + sin(float(i)) * 3.0, cy + 4 - rh), Color("#4c8a38"))
				if i % 2 == 0:
					_fill_ellipse(img, rx + sin(float(i)) * 3.0, cy + 4 - rh, 2.0, 4.0, Color("#6e4424"), "flat", false)
		"prop_rock":
			_fill_ellipse(img, cx, cy + 4.0, 16.0, 8.0, SHADOW_COL)
			_fill_poly(img, [Vector2(cx - 14, cy + 2), Vector2(cx - 8, cy - 10), Vector2(cx + 6, cy - 12), Vector2(cx + 15, cy - 2), Vector2(cx + 10, cy + 6), Vector2(cx - 8, cy + 6)], Color("#8c9298"), "stone", OUTLINE)
		"prop_veggie_patch":
			_iso_box(img, cx, cy, -22.0, 22.0, -14.0, 14.0, 0.0, 4.0, Color("#724e30"), Color("#8e643c"), Color("#6e4c2c"), "wood", "wood", "wood", true)
			for u in [-14.0, 0.0, 14.0]:
				for v in [-7.0, 7.0]:
					var vp: Vector2 = _iso(cx, cy, u, v, 6.0)
					_fill_ellipse(img, vp.x, vp.y, 6.0, 4.5, Color("#4ca43e"), "foliage", true)
		"prop_well":
			_fill_ellipse(img, cx, cy + 2.0, 16.0, 9.0, Color("#8e887c"), "stone", true)
			_fill_ellipse(img, cx, cy - 8.0, 16.0, 9.0, Color("#b2aca0"), "stone", true)
			_fill_ellipse(img, cx, cy - 9.0, 11.0, 6.0, Color("#245276"), "glass", true)
			for u in [-11.0, 11.0]:
				_iso_box(img, cx, cy, u - 1.5, u + 1.5, -1.5, 1.5, 8.0, 32.0, Color("#7a4e2c"), Color("#643e20"), Color("#4c2e16"), "wood", "wood", "wood", true)
			_iso_gable_roof(img, cx, cy, -16.0, 16.0, -12.0, 12.0, 30.0, 42.0, Color("#b84c2c"), Color("#8a5832"), "shingle", true)
		"prop_woodpile":
			for row in range(3):
				for col in range(3 - row):
					var u: float = -10.0 + float(col) * 8.0 + float(row) * 4.0
					_iso_box(img, cx, cy, u - 3.5, u + 3.5, -10.0, 10.0, float(row) * 6.0, float(row + 1) * 6.0, Color("#966236"), Color("#d6b280"), Color("#6e4422"), "wood", "flat", "wood", true)
	return img

# ---------------------------------------------------------------------------
# 5. ALL 30 INTERIOR & HOME FURNITURE SPRITES (112x112)
# ---------------------------------------------------------------------------
func _gen_all_interiors() -> void:
	var list := [
		"f_bed", "f_cabinet", "f_lift",
		"home_aquarium", "home_big_tv", "home_bookshelf", "home_espresso", "home_luxury_sofa", "home_oven", "home_toaster",
		"in_benmari", "in_checkout", "in_cooler", "in_dining_table", "in_doner_grill",
		"in_extinguisher", "in_fridge", "in_kilim_rug", "in_kitchen", "in_lokanta_table",
		"in_market_shelf", "in_parts_rack", "in_pegboard", "in_plant", "in_poster",
		"in_sofa", "in_tire_rack", "in_tv", "in_window", "in_workbench"
	]
	for id in list:
		_save(_draw_iso_interior(id), id)

func _draw_iso_interior(id: String) -> Image:
	var img := _new_img(112, 112)
	var cx: float = 56.0; var cy: float = 76.0
	match id:
		"f_bed":
			_iso_box(img, cx, cy, -20.0, 20.0, -14.0, 14.0, 2.0, 10.0, Color("#966238"), Color("#784c28"), Color("#5c381c"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -18.0, 18.0, -12.0, 12.0, 10.0, 15.0, Color("#f2ece0"), Color("#d8d0c2"), Color("#bab2a4"), "flat", "flat", "flat", true)
			_iso_box(img, cx, cy, -6.0, 18.0, -12.0, 12.0, 15.0, 17.5, Color("#c84438"), Color("#a43228"), Color("#7e221a"), "plaster", "flat", "flat", true)
			_iso_box(img, cx, cy, -17.0, -8.0, -9.0, 9.0, 15.0, 19.0, Color("#fffaf0"), Color("#e2d8c8"), Color("#c8beae"), "flat", "flat", "flat", true)
			_iso_box(img, cx, cy, -21.0, -17.0, -14.0, 14.0, 10.0, 28.0, Color("#966238"), Color("#784c28"), Color("#5c381c"), "wood", "wood", "wood", true)
		"f_cabinet":
			_iso_box(img, cx, cy, -16.0, 16.0, -10.0, 10.0, 0.0, 28.0, Color("#dc3c2c"), Color("#bc2a1e"), Color("#901c14"), "metal", "shutter", "metal", true)
		"f_lift":
			# Hydraulic 2-post automotive lift!
			_iso_box(img, cx, cy, -24.0, 24.0, -18.0, 18.0, 0.0, 2.0, Color("#565e68"), Color("#444c54"), Color("#343a42"), "metal", "flat", "flat", true)
			# Back post (v = -16..-11)
			_iso_box(img, cx, cy, -4.0, 4.0, -17.0, -11.0, 2.0, 54.0, Color("#2c78c8"), Color("#205c9e"), Color("#164478"), "metal", "metal", "metal", true)
			# Lifting steel ramps
			_iso_box(img, cx, cy, -20.0, 20.0, -11.0, -5.0, 5.0, 8.0, Color("#e8b824"), Color("#c49618"), Color("#9a7210"), "metal", "flat", "flat", true)
			_iso_box(img, cx, cy, -20.0, 20.0, 5.0, 11.0, 5.0, 8.0, Color("#e8b824"), Color("#c49618"), Color("#9a7210"), "metal", "flat", "flat", true)
			# Front post (v = 11..17)
			_iso_box(img, cx, cy, -4.0, 4.0, 11.0, 17.0, 2.0, 54.0, Color("#2c78c8"), Color("#205c9e"), Color("#164478"), "metal", "metal", "metal", true)
			# Slim overhead hydraulic crossbeam
			_iso_box(img, cx, cy, -3.0, 3.0, -17.0, 17.0, 52.0, 56.0, Color("#e8b824"), Color("#c49618"), Color("#9a7210"), "metal", "flat", "flat", true)
		"in_sofa", "home_luxury_sofa":
			var sc := Color("#4c7498") if id == "in_sofa" else Color("#7c2e3e")
			_iso_box(img, cx, cy, -22.0, 22.0, -11.0, 11.0, 2.0, 12.0, sc.lightened(0.12), sc, sc.darkened(0.20), "plaster", "plaster", "plaster", true)
			_iso_box(img, cx, cy, -22.0, 22.0, -11.0, -5.0, 12.0, 25.0, sc.lightened(0.14), sc, sc.darkened(0.18), "plaster", "plaster", "plaster", true)
			for u in [-22.0, 17.0]:
				_iso_box(img, cx, cy, u, u + 5.0, -11.0, 11.0, 12.0, 18.0, sc.lightened(0.08), sc.darkened(0.06), sc.darkened(0.24), "plaster", "flat", "flat", true)
		"in_tv", "home_big_tv":
			var tw: float = 16.0 if id == "in_tv" else 24.0
			_iso_box(img, cx, cy, -tw, tw, -8.0, 8.0, 0.0, 12.0, Color("#8a5c34"), Color("#6e4624"), Color("#523218"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -tw + 2.0, tw - 2.0, -3.0, 3.0, 12.0, 30.0 if id == "in_tv" else 36.0, Color("#242830"), Color("#1a1e26"), Color("#12161c"), "metal", "flat", "flat", true)
			_iso_rect_left(img, cx, cy, -tw + 4.0, tw - 4.0, 3.0, 14.0, 28.0 if id == "in_tv" else 34.0, Color("#4ea4d8"), "glass")
		"in_fridge":
			_iso_box(img, cx, cy, -11.0, 11.0, -10.0, 10.0, 0.0, 40.0, Color("#f2f4f6"), Color("#dce2e8"), Color("#b8c2cc"), "metal", "metal", "metal", true)
			_line(img, _iso(cx, cy, -11.0, 10.0, 26.0), _iso(cx, cy, 11.0, 10.0, 26.0), Color("#7a848e"))
		"in_kitchen":
			_iso_box(img, cx, cy, -24.0, 24.0, -11.0, 11.0, 0.0, 22.0, Color("#e4dcd0"), Color("#b88652"), Color("#92663a"), "stone", "wood", "wood", true)
			# Stove burners & sink on top
			_iso_box(img, cx, cy, -18.0, -4.0, -7.0, 7.0, 22.0, 24.0, Color("#2a2e34"), Color("#20242a"), Color("#181c20"), "metal", "flat", "flat", true)
			_iso_box(img, cx, cy, 6.0, 20.0, -6.0, 6.0, 22.0, 23.0, Color("#96a4b0"), Color("#788692"), Color("#606c78"), "metal", "flat", "flat", true)
		"in_dining_table", "in_lokanta_table":
			var tc := Color("#a8723e") if id == "in_dining_table" else Color("#d84438")
			var tt := "wood" if id == "in_dining_table" else "awning_stripe"
			for u in [-14.0, 14.0]:
				for v in [-8.0, 8.0]:
					_iso_box(img, cx, cy, u - 2.0, u + 2.0, v - 2.0, v + 2.0, 0.0, 14.0, Color("#784c28"), Color("#5e3a1c"), Color("#462a14"), "wood", "flat", "flat", true)
			_iso_box(img, cx, cy, -18.0, 18.0, -11.0, 11.0, 14.0, 18.0, tc, tc.darkened(0.14), tc.darkened(0.28), tt, "flat", "flat", true)
		"in_workbench":
			_iso_box(img, cx, cy, -22.0, 22.0, -11.0, 11.0, 0.0, 18.0, Color("#b88048"), Color("#525c68"), Color("#3c444e"), "wood", "metal", "metal", true)
			_iso_box(img, cx, cy, 8.0, 16.0, -4.0, 4.0, 18.0, 24.0, Color("#3470b4"), Color("#26568c"), Color("#1a3e68"), "metal", "metal", "metal", true)
		"in_pegboard":
			_iso_box(img, cx, cy, -20.0, 20.0, -3.0, 3.0, 8.0, 36.0, Color("#785234"), Color("#c4965e"), Color("#9a7242"), "wood", "shutter", "wood", true)
		"in_tire_rack":
			_iso_box(img, cx, cy, -18.0, 18.0, -8.0, 8.0, 0.0, 36.0, Color("#565e68"), Color("#424852"), Color("#30363e"), "metal", "flat", "flat", true)
			for z in [8.0, 22.0]:
				for u in [-10.0, 0.0, 10.0]:
					var tp: Vector2 = _iso(cx, cy, u, 4.0, z)
					_fill_ellipse(img, tp.x, tp.y, 6.0, 6.0, Color("#24282e"), "flat", true)
		"in_parts_rack", "in_market_shelf":
			var sc := Color("#4c6478") if id == "in_parts_rack" else Color("#9e6e3e")
			_iso_box(img, cx, cy, -20.0, 20.0, -9.0, 9.0, 0.0, 38.0, sc.lightened(0.12), sc, sc.darkened(0.20), "wood", "shutter", "wood", true)
			var bcols := [Color("#d84434"), Color("#3c94c8"), Color("#e8b82c"), Color("#48a448")]
			for idx in range(4):
				var u: float = -15.0 + float(idx) * 9.0
				_iso_rect_left(img, cx, cy, u, u + 7.0, 9.0, 22.0, 32.0, bcols[idx], "flat")
				_iso_rect_left(img, cx, cy, u, u + 7.0, 9.0, 8.0, 18.0, bcols[(idx + 2) % 4], "flat")
		"in_extinguisher":
			_iso_box(img, cx, cy, -4.0, 4.0, -4.0, 4.0, 0.0, 18.0, Color("#e23424"), Color("#c42418"), Color("#941810"), "metal", "metal", "metal", true)
		"in_cooler":
			_iso_box(img, cx, cy, -14.0, 14.0, -10.0, 10.0, 0.0, 38.0, Color("#e4ecf2"), Color("#c8d8e6"), Color("#a0b4c6"), "metal", "metal", "metal", true)
			_iso_rect_left(img, cx, cy, -11.0, 11.0, 10.0, 10.0, 34.0, Color("#78d4f4"), "glass")
		"in_checkout":
			_iso_box(img, cx, cy, -20.0, 20.0, -10.0, 10.0, 0.0, 20.0, Color("#d8c4a4"), Color("#8e6238"), Color("#6c4828"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -6.0, 6.0, -5.0, 5.0, 20.0, 28.0, Color("#404852"), Color("#2c323a"), Color("#20242a"), "metal", "metal", "metal", true)
		"in_benmari":
			_iso_box(img, cx, cy, -22.0, 22.0, -10.0, 10.0, 0.0, 22.0, Color("#cfd6dc"), Color("#aeb6be"), Color("#8a929a"), "metal", "metal", "metal", true)
			for u in [-14.0, -2.0, 10.0]:
				_iso_box(img, cx, cy, u, u + 8.0, -6.0, 6.0, 22.0, 24.0, Color("#d46a2c"), Color("#9a4a1c"), Color("#783612"), "foliage", "flat", "flat", true)
		"in_doner_grill":
			_iso_box(img, cx, cy, -10.0, 10.0, -9.0, 9.0, 0.0, 34.0, Color("#c8ced4"), Color("#9aa2aa"), Color("#788088"), "metal", "metal", "metal", true)
			_fill_ellipse(img, cx, cy - 20.0, 7.0, 12.0, Color("#964c24"), "wood", true)
		"in_kilim_rug":
			_fill_poly(img, [
				_iso(cx, cy, -26.0, -16.0, 0.0), _iso(cx, cy, 26.0, -16.0, 0.0),
				_iso(cx, cy, 26.0, 16.0, 0.0), _iso(cx, cy, -26.0, 16.0, 0.0)
			], Color("#b8342c"), "awning_stripe", OUTLINE)
			_fill_poly(img, [
				_iso(cx, cy, -18.0, -10.0, 0.0), _iso(cx, cy, 18.0, -10.0, 0.0),
				_iso(cx, cy, 18.0, 10.0, 0.0), _iso(cx, cy, -18.0, 10.0, 0.0)
			], Color("#e6b848"), "flat", Color("#2a1a12"))
		"in_plant":
			_iso_box(img, cx, cy, -7.0, 7.0, -7.0, 7.0, 0.0, 12.0, Color("#724a2e"), Color("#c4683c"), Color("#984c28"), "flat", "brick", "brick", true)
			_fill_ellipse(img, cx, cy - 20.0, 13.0, 11.0, Color("#3e9442"), "foliage", true)
		"in_poster":
			_iso_box(img, cx, cy, -12.0, 12.0, -2.0, 2.0, 12.0, 36.0, Color("#3c3e46"), Color("#d43c32"), Color("#2c2e34"), "flat", "awning_stripe", "flat", true)
		"in_window":
			_iso_box(img, cx, cy, -14.0, 14.0, -2.0, 2.0, 14.0, 36.0, Color("#8a5c34"), Color("#88d0f2"), Color("#6e4624"), "wood", "glass", "wood", true)
		"home_aquarium":
			_iso_box(img, cx, cy, -18.0, 18.0, -9.0, 9.0, 0.0, 14.0, Color("#6e4828"), Color("#56361c"), Color("#3e2612"), "wood", "wood", "wood", true)
			_iso_box(img, cx, cy, -17.0, 17.0, -8.0, 8.0, 14.0, 32.0, Color("#88e4fc"), Color("#3ca8d8"), Color("#2882b0"), "glass", "glass", "glass", true)
		"home_bookshelf":
			_iso_box(img, cx, cy, -16.0, 16.0, -7.0, 7.0, 0.0, 42.0, Color("#966238"), Color("#784c28"), Color("#5a361c"), "wood", "shutter", "wood", true)
			var cols := [Color("#c83830"), Color("#3878b8"), Color("#489c44"), Color("#d8a42c")]
			for r in [10.0, 22.0, 32.0]:
				for i in range(4):
					_iso_rect_left(img, cx, cy, -12.0 + float(i) * 6.0, -7.0 + float(i) * 6.0, 7.0, r, r + 7.0, cols[(i + int(r)) % 4], "flat")
		"home_espresso":
			_iso_box(img, cx, cy, -10.0, 10.0, -8.0, 8.0, 0.0, 18.0, Color("#c8ced6"), Color("#9aa2ac"), Color("#78808a"), "metal", "metal", "metal", true)
			_iso_rect_left(img, cx, cy, -6.0, 6.0, 8.0, 4.0, 12.0, Color("#24282e"), "flat")
		"home_oven":
			_iso_box(img, cx, cy, -12.0, 12.0, -10.0, 10.0, 0.0, 24.0, Color("#dce2e8"), Color("#c4ccd4"), Color("#9ca4ac"), "metal", "metal", "metal", true)
			_iso_rect_left(img, cx, cy, -8.0, 8.0, 10.0, 6.0, 18.0, Color("#2a2624"), "glass")
		"home_toaster":
			_iso_box(img, cx, cy, -8.0, 8.0, -6.0, 6.0, 0.0, 12.0, Color("#d8dce2"), Color("#c83c32"), Color("#9c2820"), "metal", "metal", "metal", true)
	return img
