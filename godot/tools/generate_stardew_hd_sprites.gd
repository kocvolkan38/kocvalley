@tool
extends SceneTree
## Generates a 100% cohesive Stardew Valley 3/4 Top-Down HD Pixel-Art sprite suite:
## - 21 Stardew 3/4 front-facing buildings (224x192)
## - 20 True Top-Down recognizable 90s/2000s cars (160x96, facing +X for smooth 360° driving + paint tint!)
## - 35 Stardew 3/4 top-down outdoor props (80x80)
## - 30 Stardew 3/4 top-down interior & home furniture sprites (96x96)
## - Smooth Gaussian Additive Neon Underglow Texture (160x104 -> res://assets/ui/neon_pool.png)
## (Preserves Nano Banana 256x256 ground tiles & Nano Banana 4 seasonal trees + fountain + food cart!)

const OUT := "res://assets/sprites/"
const UI_OUT := "res://assets/ui/"
const OL := Color("#231712")

func _init() -> void:
	print("[StardewHD] Generating cohesive Stardew 3/4 top-down buildings, cars, props, interiors & neon pool...")
	_gen_neon_pool()
	_gen_all_buildings()
	_gen_all_cars()
	_gen_all_props()
	_gen_all_interiors()
	print("[StardewHD] Complete!")
	quit()

func _img(w: int, h: int) -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	return im

func _px(im: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height(): return
	if c.a >= 0.99: im.set_pixel(x, y, c)
	elif c.a > 0.01:
		var bg: Color = im.get_pixel(x, y)
		var oa: float = c.a + bg.a * (1.0 - c.a)
		if oa > 0.001:
			im.set_pixel(x, y, Color((c.r * c.a + bg.r * bg.a * (1.0 - c.a)) / oa, (c.g * c.a + bg.g * bg.a * (1.0 - c.a)) / oa, (c.b * c.a + bg.b * bg.a * (1.0 - c.a)) / oa, oa))

func _h2(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ (x * 1274126177)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xFF) / 255.0

func _rect(im: Image, x: int, y: int, w: int, h: int, c: Color, tex: String = "flat", border: Color = Color(0, 0, 0, 0)) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			var cc: Color = c
			match tex:
				"brick":
					var row: int = yy / 5
					if yy % 5 == 0 or ((xx + (row % 2) * 5) % 10) == 0: cc = c.darkened(0.20)
					else: cc = c.lightened((_h2(xx / 10, row) - 0.5) * 0.12)
				"shingle":
					var row2: int = yy / 6
					if yy % 6 == 0: cc = c.darkened(0.24)
					elif ((xx + (row2 % 2) * 4) % 8) == 0: cc = c.darkened(0.12)
					else: cc = c.lightened((_h2(xx / 8, row2) - 0.45) * 0.14)
				"corrugated":
					var st: int = xx % 6
					if st < 2: cc = c.lightened(0.12)
					elif st == 4: cc = c.darkened(0.18)
					elif _h2(xx, yy) > 0.96: cc = Color("#7a4a2a").lerp(c, 0.5)
				"wood":
					if yy % 5 == 0: cc = c.darkened(0.22)
					else: cc = c.lightened((_h2(xx / 8, yy / 5) - 0.5) * 0.12)
				"shutter":
					if yy % 4 == 0: cc = c.darkened(0.26)
					elif yy % 4 == 1: cc = c.lightened(0.10)
				"glass":
					var dg: int = (xx + yy) % 12
					if dg <= 2: cc = c.lightened(0.32)
					elif yy < y + h / 2: cc = c.lightened(0.08)
				"awning":
					if ((xx / 8) % 2) == 0: cc = Color("#f6efe2")
				"stone":
					if xx % 7 == 0 or yy % 5 == 0: cc = c.darkened(0.18)
					else: cc = c.lightened((_h2(xx / 7, yy / 5) - 0.5) * 0.14)
				"plaster":
					cc = c.lightened((_h2(xx, yy) - 0.5) * 0.06)
			_px(im, xx, yy, cc)
	if border.a > 0.01:
		for xx in range(x, x + w):
			_px(im, xx, y, border); _px(im, xx, y + 1, border)
			_px(im, xx, y + h - 1, border); _px(im, xx, y + h - 2, border)
		for yy in range(y, y + h):
			_px(im, x, yy, border); _px(im, x + 1, yy, border)
			_px(im, x + w - 1, yy, border); _px(im, x + w - 2, yy, border)

func _rrect(im: Image, x: float, y: float, w: float, h: float, r: float, c: Color, ol: bool = true) -> void:
	var x0: int = int(floor(x)); var y0: int = int(floor(y))
	var x1: int = int(ceil(x + w)); var y1: int = int(ceil(y + h))
	for yy in range(y0, y1):
		for xx in range(x0, x1):
			var dx: float = maxf(0.0, maxf(x + r - float(xx), float(xx) - (x + w - r)))
			var dy: float = maxf(0.0, maxf(y + r - float(yy), float(yy) - (y + h - r)))
			var d: float = sqrt(dx * dx + dy * dy)
			if d <= r:
				if ol and d > r - 1.6: _px(im, xx, yy, OL)
				else: _px(im, xx, yy, c)

func _ellipse(im: Image, cx: float, cy: float, rx: float, ry: float, c: Color, ol: bool = false) -> void:
	for yy in range(int(floor(cy - ry - 1)), int(ceil(cy + ry + 1)) + 1):
		for xx in range(int(floor(cx - rx - 1)), int(ceil(cx + rx + 1)) + 1):
			var d: float = pow((float(xx) - cx) / maxf(0.5, rx), 2.0) + pow((float(yy) - cy) / maxf(0.5, ry), 2.0)
			if d <= 1.0:
				_px(im, xx, yy, OL if (ol and d > 0.78) else c)

# ---------------------------------------------------------------------------
# 1. REALISTIC FLAT LINEAR UNDERCARRIAGE NEON POOL (for GPU BLEND_MODE_ADD!)
# ---------------------------------------------------------------------------
func _gen_neon_pool() -> void:
	# Smooth white luminance map (tinted by neon_color + drawn with BLEND_MODE_ADD!)
	# Straight glowing tubes hugging a rectangular chassis (96x48 inside 192x128 canvas)
	# with realistic smooth inverse-square light falloff spilling flat onto asphalt!
	var w: int = 192; var h: int = 128
	var im := _img(w, h)
	var cx: float = float(w) * 0.5; var cy: float = float(h) * 0.5
	var rx: float = 48.0; var ry: float = 24.0 # Car chassis half-extents
	for y in range(h):
		for x in range(w):
			var px: float = absf(float(x) - cx)
			var py: float = absf(float(y) - cy)
			# Signed distance to the straight rectangular skirt perimeter!
			var dx: float = maxf(0.0, px - rx)
			var dy: float = maxf(0.0, py - ry)
			var out_dist: float = sqrt(dx * dx + dy * dy)
			# Also compute distance to the nearest skirt edge for bright under-skirt core!
			var edge_dist: float = minf(absf(px - rx), absf(py - ry)) if (px <= rx + 4.0 and py <= ry + 4.0) else out_dist
			var glow: float = 0.0
			if px <= rx and py <= ry:
				# Underneath the chassis: bright near skirts, softer in deep center
				var inner: float = minf(rx - px, ry - py)
				glow = lerpf(0.95, 0.38, clampf(inner / 16.0, 0.0, 1.0))
			else:
				# Smooth asphalt spill fading out cleanly over 34px!
				var t: float = clampf(1.0 - out_dist / 36.0, 0.0, 1.0)
				glow = t * t * t * 0.92
			# Extra crisp linear tube intensity right along the straight side skirts & bumpers
			var tube: float = exp(-edge_dist * edge_dist / 10.0) * (1.0 if (px <= rx + 6.0 and py <= ry + 6.0) else 0.0)
			var lum: float = clampf(glow + tube * 0.45, 0.0, 1.0)
			if lum > 0.004:
				# White-hot center core + colored outer spill via alpha/value
				im.set_pixel(x, y, Color(1.0, 1.0, 1.0, lum))
	im.save_png(UI_OUT + "neon_pool.png")

# ---------------------------------------------------------------------------
# 2. ALL 21 STARDEW 3/4 TOP-DOWN BUILDINGS (224x192)
# ---------------------------------------------------------------------------
func _gen_all_buildings() -> void:
	var specs := [
		{"id": "b_shop_player", "wall": "#ecd6ae", "roof": "#3a6ea5", "rtex": "corrugated", "wtex": "brick", "type": "garage", "acc": "#d4382c", "awn": ""},
		{"id": "b_shop_rival", "wall": "#ece7df", "roof": "#b8362e", "rtex": "corrugated", "wtex": "plaster", "type": "garage", "acc": "#e0a234", "awn": ""},
		{"id": "b_home", "wall": "#f2e0c0", "roof": "#c45434", "rtex": "shingle", "wtex": "plaster", "type": "house", "acc": "#6a4228", "awn": ""},
		{"id": "b_garage", "wall": "#e2cda8", "roof": "#a6432e", "rtex": "corrugated", "wtex": "brick", "type": "garage", "acc": "#545e6a", "awn": ""},
		{"id": "b_cottage", "wall": "#e8cf9a", "roof": "#cc6633", "rtex": "shingle", "wtex": "stone", "type": "house", "acc": "#4a7a3a", "awn": ""},
		{"id": "b_townhall", "wall": "#f2e8d4", "roof": "#9e342b", "rtex": "shingle", "wtex": "stone", "type": "townhall", "acc": "#d42424", "awn": ""},
		{"id": "b_parts", "wall": "#e0cca8", "roof": "#2c7a72", "rtex": "corrugated", "wtex": "brick", "type": "shop", "acc": "#2d9c8e", "awn": "#2c8278"},
		{"id": "b_gas_station", "wall": "#f2ede2", "roof": "#d43b2c", "rtex": "corrugated", "wtex": "plaster", "type": "gas", "acc": "#f0b429", "awn": ""},
		{"id": "b_junk_shack", "wall": "#9c7e62", "roof": "#785842", "rtex": "corrugated", "wtex": "wood", "type": "shack", "acc": "#b85c2a", "awn": ""},
		{"id": "b_market", "wall": "#efe2c8", "roof": "#3a7d44", "rtex": "shingle", "wtex": "plaster", "type": "market", "acc": "#489950", "awn": "#348844"},
		{"id": "b_restaurant", "wall": "#e8c4a0", "roof": "#8f2c2c", "rtex": "shingle", "wtex": "brick", "type": "restaurant", "acc": "#a63028", "awn": "#9c2828"},
		{"id": "b_barber", "wall": "#dcece6", "roof": "#2f6b88", "rtex": "shingle", "wtex": "plaster", "type": "barber", "acc": "#d63b3b", "awn": "#2e7094"},
		{"id": "b_clothes", "wall": "#eadce8", "roof": "#8a3c6a", "rtex": "shingle", "wtex": "plaster", "type": "shop", "acc": "#b8528a", "awn": "#993d72"},
		{"id": "b_shoes", "wall": "#e4ccb0", "roof": "#b86228", "rtex": "shingle", "wtex": "brick", "type": "shop", "acc": "#cc6e28", "awn": "#c46824"},
		{"id": "b_furniture", "wall": "#e8d6b8", "roof": "#49627a", "rtex": "shingle", "wtex": "wood", "type": "shop", "acc": "#6a482c", "awn": "#4c6882"},
		{"id": "b_appliances", "wall": "#e2ecf4", "roof": "#2d6ea8", "rtex": "corrugated", "wtex": "plaster", "type": "shop", "acc": "#3888cc", "awn": "#2b78b8"},
		{"id": "b_vacant", "wall": "#cfc5b4", "roof": "#666b72", "rtex": "corrugated", "wtex": "plaster", "type": "vacant", "acc": "#c83830", "awn": ""},
		{"id": "b_tuner_paint", "wall": "#ebe6f0", "roof": "#9c2e8a", "rtex": "corrugated", "wtex": "plaster", "type": "tuner_paint", "acc": "#ff4da6", "awn": ""},
		{"id": "b_tuner_body", "wall": "#3c424c", "roof": "#d46a1e", "rtex": "corrugated", "wtex": "corrugated", "type": "tuner_body", "acc": "#ff7a1a", "awn": ""},
		{"id": "b_tuner_neon", "wall": "#221e36", "roof": "#18142a", "rtex": "corrugated", "wtex": "plaster", "type": "tuner_neon", "acc": "#00f0ff", "awn": ""},
		{"id": "b_tuner_engine", "wall": "#e0d2c0", "roof": "#b82424", "rtex": "corrugated", "wtex": "brick", "type": "tuner_engine", "acc": "#ff3828", "awn": ""},
	]
	for sp in specs:
		var im := _img(224, 192)
		var wc := Color(sp["wall"]); var rc := Color(sp["roof"]); var ac := Color(sp["acc"])
		var tp: String = sp["type"]

		# Ground shadow + stone foundation plinth
		_rect(im, 8, 174, 208, 14, Color(0.08, 0.05, 0.04, 0.28))
		_rect(im, 14, 162, 196, 18, Color("#7e7464"), "stone", OL)

		if tp == "gas":
			# Back market booth
			_rect(im, 26, 26, 172, 66, wc, "plaster", OL)
			_rect(im, 38, 42, 66, 36, Color("#7ec8e8"), "glass", OL)
			_rect(im, 120, 42, 42, 48, Color("#548cb0"), "glass", OL)
			# Red/yellow KoçPetrol canopy roof!
			_rect(im, 10, 68, 204, 34, rc, "flat", OL)
			_rect(im, 12, 92, 200, 8, ac, "flat")
			# Pillars + 2 vintage fuel pumps
			_rect(im, 26, 102, 10, 68, Color("#e4ded2"), "flat", OL)
			_rect(im, 188, 102, 10, 68, Color("#e4ded2"), "flat", OL)
			for px in [68, 134]:
				_rect(im, px, 122, 24, 46, Color("#d43a2c"), "flat", OL)
				_rect(im, px + 4, 128, 16, 14, Color("#24303a"), "glass", OL)
			im.save_png(OUT + sp["id"] + ".png")
			continue

		# Main front wall facade
		_rect(im, 16, 76, 192, 90, wc, sp["wtex"], OL)
		# Roof overhang shadow on wall
		_rect(im, 18, 76, 188, 8, Color(0.08, 0.05, 0.04, 0.28))
		# Pitched Stardew 3/4 Top-Down Roof!
		_rect(im, 8, 16, 208, 64, rc, sp["rtex"], OL)
		# Roof ridge highlight + eave trim
		_rect(im, 10, 18, 204, 6, rc.lightened(0.18))
		_rect(im, 10, 74, 204, 5, rc.darkened(0.24))
		# Brick chimney
		if tp in ["house", "garage", "restaurant", "shack"]:
			_rect(im, 168, 4, 22, 26, Color("#a6543c"), "brick", OL)
			_rect(im, 165, 2, 28, 6, Color("#5a4a42"), "flat", OL)

		if tp in ["garage", "tuner_paint", "tuner_body", "tuner_neon", "tuner_engine"]:
			# Wide rolling garage shutter bay!
			_rect(im, 64, 96, 96, 72, Color("#788088"), "shutter", OL)
			if sp["id"] == "b_shop_player":
				# Open warm interior peek + Turkish flag + evil eye charm!
				_rect(im, 68, 132, 88, 34, Color("#2a2622"), "flat")
				_rect(im, 108, 80, 10, 10, Color("#2268d8"), "flat", OL)
				_px(im, 113, 85, Color("#ffffff"))
				_rect(im, 42, 84, 16, 22, Color("#d42222"), "flat", OL)
			# Flanking workshop windows
			_rect(im, 24, 104, 30, 32, Color("#14e8f8") if tp == "tuner_neon" else Color("#7ec4e8"), "glass", OL)
			_rect(im, 170, 104, 30, 32, Color("#14e8f8") if tp == "tuner_neon" else Color("#7ec4e8"), "glass", OL)
			# Workshop props outside
			_ellipse(im, 34, 160, 12, 7, Color("#242830"), true)
			_rect(im, 174, 144, 22, 24, Color("#d4382c"), "flat", OL)
			if tp == "tuner_paint":
				var cols := [Color("#ff3b3b"), Color("#ffbe28"), Color("#28d868"), Color("#2c9aff"), Color("#b844ff")]
				for i in range(5):
					_rect(im, 20 + i * 36, 82, 34, 8, cols[i])
			elif tp == "tuner_neon":
				_rect(im, 10, 74, 204, 4, Color("#00f6ff"))
				_rect(im, 10, 78, 204, 3, Color("#ff38d6"))
			elif tp == "tuner_body":
				_rect(im, 10, 73, 204, 6, Color("#ff7a1a"))
		elif tp == "vacant":
			_rect(im, 64, 98, 96, 70, Color("#6c727a"), "shutter", OL)
			_rect(im, 24, 106, 30, 32, Color("#5c6872"), "glass", OL)
			_rect(im, 30, 114, 18, 16, Color("#d43228"), "flat", OL)
		else:
			# Front wooden entrance door + warm lit shop/house windows
			_rect(im, 94, 110, 36, 58, Color("#7a4a24"), "wood", OL)
			_rect(im, 100, 116, 24, 20, Color("#ffe8a0"), "glass", OL)
			_rect(im, 26, 104, 54, 40, Color("#88d0f2"), "glass", OL)
			_rect(im, 144, 104, 54, 40, Color("#88d0f2"), "glass", OL)
			if sp["awn"] != "":
				_rect(im, 20, 86, 184, 22, Color(sp["awn"]), "awning", OL)
			if tp == "barber":
				_rect(im, 82, 112, 8, 34, Color("#d43232"), "awning", OL)
			elif tp == "market":
				_rect(im, 24, 148, 38, 18, Color("#e04a34"), "flat", OL)
				_rect(im, 162, 148, 38, 18, Color("#4ea83c"), "flat", OL)
			elif tp == "townhall":
				_rect(im, 18, 86, 4, 80, Color("#d8d4c8"))
				_rect(im, 22, 88, 24, 16, Color("#d42222"), "flat", OL)
		im.save_png(OUT + sp["id"] + ".png")

# ---------------------------------------------------------------------------
# 3. ALL 20 TRUE-TO-LIFE TOP-DOWN CARS (160x96, facing +X right, paintable!)
# ---------------------------------------------------------------------------
func _gen_all_cars() -> void:
	var cars := [
		{"id": "v_scooter", "type": "scooter", "body": "#d94634", "acc": "#f2e8d4", "wing": ""},
		{"id": "v_dogan_scrap", "type": "dogan_scrap", "body": "#8c4a38", "acc": "#685848", "wing": ""},
		{"id": "v_dogan_mid", "type": "dogan_mid", "body": "#9e302c", "acc": "#b8b4aa", "wing": ""},
		{"id": "v_dogan_mint", "type": "dogan", "body": "#a81e24", "acc": "#e8ecf0", "wing": "lip"},
		{"id": "v_peugeot_206", "type": "peugeot206", "body": "#2466c4", "acc": "#1e222a", "wing": "hatch"},
		{"id": "v_tuner_skyline", "type": "skyline", "body": "#cfd6e0", "acc": "#2058d8", "wing": "gt"},
		{"id": "v_tuner_supra", "type": "supra", "body": "#f05c18", "acc": "#1c2028", "wing": "hoop"},
		{"id": "v_tuner_rx7", "type": "rx7", "body": "#f0c21a", "acc": "#1c2028", "wing": "low"},
		{"id": "v_tuner_civic", "type": "civic", "body": "#f4f0e8", "acc": "#cc2424", "wing": "hatch"},
		{"id": "v_tuner_evo", "type": "evo", "body": "#d8dee6", "acc": "#242830", "wing": "gt"},
		{"id": "v_tuner_e36", "type": "e36", "body": "#ecc024", "acc": "#1c2028", "wing": "lip"},
		{"id": "v_tuner_s15", "type": "s15", "body": "#688cb0", "acc": "#1c2028", "wing": "gt"},
		{"id": "v_hatchback", "type": "hatch", "body": "#487eb0", "acc": "#282c34", "wing": ""},
		{"id": "v_sedan", "type": "sedan", "body": "#b4bcc6", "acc": "#282c34", "wing": ""},
		{"id": "v_suv", "type": "suv", "body": "#2d5a42", "acc": "#24282e", "wing": ""},
		{"id": "v_sport", "type": "sport", "body": "#dc2828", "acc": "#1e222a", "wing": "low"},
		{"id": "v_pickup", "type": "pickup", "body": "#2c5488", "acc": "#3c342e", "wing": ""},
		{"id": "v_van", "type": "van", "body": "#f2efe6", "acc": "#3464a4", "wing": ""},
		{"id": "v_classic_coupe", "type": "classic", "body": "#248272", "acc": "#e8ecee", "wing": ""},
		{"id": "v_taxi", "type": "taxi", "body": "#f4c418", "acc": "#1c2026", "wing": ""},
	]
	for sp in cars:
		var im := _img(160, 96)
		var bc := Color(sp["body"]); var ac := Color(sp["acc"])
		var tp: String = sp["type"]

		if tp == "scooter":
			_rrect(im, 42, 34, 76, 28, 12, Color(0.08, 0.05, 0.04, 0.30), false)
			# Tires
			_rrect(im, 44, 42, 18, 12, 4, Color("#20242a"), true)
			_rrect(im, 98, 42, 18, 12, 4, Color("#20242a"), true)
			# Body fairing + tan seat + handlebar + headlight
			_rrect(im, 50, 35, 62, 26, 11, bc, true)
			_rrect(im, 56, 39, 32, 18, 6, Color("#965e32"), true)
			_rect(im, 98, 28, 6, 40, Color("#d4d8de"), "flat", OL)
			_rrect(im, 108, 42, 7, 12, 3, Color("#fff6b0"), true)
			im.save_png(OUT + sp["id"] + ".png")
			continue

		# Distinct real-model top-down dimensions!
		var x0: float = 16.0; var w: float = 128.0; var y0: float = 17.0; var h: float = 62.0; var rad: float = 12.0
		var cab_x: float = 44.0; var cab_w: float = 62.0
		match tp:
			"peugeot206", "civic", "hatch":
				x0 = 24.0; w = 112.0; y0 = 19.0; h = 58.0; rad = 16.0 if tp == "peugeot206" else 10.0
				cab_x = 32.0; cab_w = 68.0
			"dogan", "dogan_mid", "dogan_scrap":
				x0 = 16.0; w = 128.0; y0 = 19.0; h = 58.0; rad = 6.0 # Iconic boxy 1994 Tofaş silhouette!
				cab_x = 46.0; cab_w = 56.0
			"skyline", "evo", "e36":
				x0 = 15.0; w = 130.0; y0 = 17.0; h = 62.0; rad = 9.0
				cab_x = 46.0; cab_w = 56.0
			"supra", "rx7", "sport", "s15":
				x0 = 15.0; w = 130.0; y0 = 16.0; h = 64.0; rad = 17.0 # Curvy sleek JDM coupe!
				cab_x = 40.0; cab_w = 54.0
			"suv":
				x0 = 14.0; w = 132.0; y0 = 15.0; h = 66.0; rad = 7.0
				cab_x = 22.0; cab_w = 88.0
			"van":
				x0 = 12.0; w = 136.0; y0 = 15.0; h = 66.0; rad = 8.0
				cab_x = 18.0; cab_w = 108.0
			"pickup":
				x0 = 14.0; w = 132.0; y0 = 16.0; h = 64.0; rad = 7.0
				cab_x = 64.0; cab_w = 40.0

		# Contact shadow + 4 slight protruding tires
		_rrect(im, x0 + 3, y0 + 5, w, h, rad, Color(0.08, 0.05, 0.04, 0.34), false)
		for tx in [x0 + 18, x0 + w - 36]:
			_rrect(im, tx, y0 - 3, 20, 7, 2, Color("#1c2026"), true)
			_rrect(im, tx, y0 + h - 4, 20, 7, 2, Color("#1c2026"), true)

		# Main car body with realistic top specular shading + side shoulder contours!
		_rrect(im, x0, y0, w, h, rad, bc, true)
		_rrect(im, x0 + 5, y0 + 6, w - 10, h - 12, maxf(4.0, rad - 4.0), bc.lightened(0.10), false)
		# Dark side body crease / fender flare highlight
		_rect(im, int(x0 + 10), int(y0 + 5), int(w - 20), 2, bc.darkened(0.22))
		_rect(im, int(x0 + 10), int(y0 + h - 7), int(w - 20), 2, bc.darkened(0.22))

		# Model-specific iconic hood & body signatures!
		if tp == "skyline":
			# Iconic 2F2F Silver/Blue twin racing stripes + hood vent!
			_rect(im, int(x0 + 4), int(y0 + 18), int(w - 8), 8, ac)
			_rect(im, int(x0 + 4), int(y0 + h - 26), int(w - 8), 8, ac)
			_rect(im, int(x0 + w - 26), int(y0 + 22), 10, 18, Color("#242830"))
		elif tp == "peugeot206":
			# Unmistakable Peugeot 206 asymmetric hood intake vents + cat-eye swept headlights!
			_rect(im, int(x0 + w - 28), int(y0 + 12), 10, 8, Color("#1e2228"))
			_rect(im, int(x0 + w - 28), int(y0 + h - 20), 10, 8, Color("#1e2228"))
			_rrect(im, x0 + w - 14, y0 + 5, 11, 14, 4, Color("#f2f6ff"), true)
			_rrect(im, x0 + w - 14, y0 + h - 19, 11, 14, 4, Color("#f2f6ff"), true)
		elif tp == "dogan_scrap":
			# Primer gray hood + rust patches!
			_rect(im, int(x0 + w - 38), int(y0 + 6), 30, int(h - 12), Color("#8c8880"))
			_rect(im, int(x0 + 20), int(y0 + 10), 18, 12, Color("#6e381e"))
		elif tp == "dogan_mid":
			_rect(im, int(x0 + w - 38), int(y0 + 6), 30, int(h - 12), Color("#b4b0a6"))
		elif tp == "pickup":
			# Open rear wooden/dark cargo bed
			_rect(im, int(x0 + 6), int(y0 + 8), 52, int(h - 16), Color("#38322c"), "wood", OL)
		elif tp == "evo":
			# Large Evo VI hood vents!
			_rect(im, int(x0 + w - 32), int(y0 + 18), 14, 26, Color("#282c34"), "shutter", OL)
		elif tp == "e36":
			# BMW twin kidney front grille + black side trim
			_rect(im, int(x0 + w - 6), int(y0 + 22), 5, 8, Color("#14181e"), "flat", Color("#e4e8ee"))
			_rect(im, int(x0 + w - 6), int(y0 + 32), 5, 8, Color("#14181e"), "flat", Color("#e4e8ee"))
		elif tp == "taxi":
			_rect(im, int(x0 + 12), int(y0 + 3), int(w - 24), 4, Color("#1c2026"))
			_rect(im, int(x0 + 12), int(y0 + h - 7), int(w - 24), 4, Color("#1c2026"))

		# Windshield + Rear glass + Roof cabin (true top-down 3/4 depth!)
		_rrect(im, cab_x, y0 + 8, cab_w, h - 16, 7, Color("#2a4a64"), true)
		# Sloped front windshield highlight (right side of cabin)
		_rrect(im, cab_x + cab_w - 19, y0 + 10, 17, h - 20, 4, Color("#5ea0cc"), false)
		# Rear window (left side of cabin)
		_rrect(im, cab_x + 3, y0 + 11, 12, h - 22, 3, Color("#3a6a8c"), false)
		# Painted roof panel
		var roof_w: float = maxf(16.0, cab_w - 32.0)
		_rrect(im, cab_x + 15, y0 + 12, roof_w, h - 24, 5, bc.lightened(0.16), true)
		if tp == "taxi":
			_rect(im, int(cab_x + 24), int(y0 + 22), 10, 18, Color("#fff280"), "flat", OL)
		elif tp == "suv":
			# Roof rack bars
			_rect(im, int(cab_x + 18), int(y0 + 16), int(roof_w - 6), 3, Color("#242830"))
			_rect(im, int(cab_x + 18), int(y0 + h - 19), int(roof_w - 6), 3, Color("#242830"))

		# Side mirrors!
		_rrect(im, cab_x + cab_w - 10, y0 - 4, 8, 6, 2, bc, true)
		_rrect(im, cab_x + cab_w - 10, y0 + h - 2, 8, 6, 2, bc, true)

		# Headlights (front +X) & Taillights (rear -X)
		if tp != "peugeot206":
			_rect(im, int(x0 + w - 7), int(y0 + 6), 6, 12, Color("#fff6b0"), "flat", OL)
			_rect(im, int(x0 + w - 7), int(y0 + h - 18), 6, 12, Color("#fff6b0"), "flat", OL)
		if tp == "skyline":
			# Iconic Quad Round R34 Taillights!
			for ly in [y0 + 10, y0 + 20, y0 + h - 20, y0 + h - 10]:
				_ellipse(im, x0 + 3, ly, 3.2, 3.2, Color("#ff2424"), true)
		else:
			_rect(im, int(x0 + 1), int(y0 + 6), 5, 13, Color("#e82424"), "flat", OL)
			_rect(im, int(x0 + 1), int(y0 + h - 19), 5, 13, Color("#e82424"), "flat", OL)

		# Rear Spoilers / Wings!
		var wng: String = sp["wing"]
		if wng == "gt":
			_rect(im, int(x0 - 3), int(y0 + 3), 9, int(h - 6), Color("#1e222a"), "flat", OL)
		elif wng == "hoop":
			_rrect(im, x0 + 1, y0 + 4, 11, h - 8, 5, bc.darkened(0.06), true)
		elif wng == "hatch":
			_rect(im, int(cab_x - 3), int(y0 + 10), 7, int(h - 20), bc.darkened(0.10), "flat", OL)
		elif wng == "lip" or wng == "low":
			_rect(im, int(x0 + 2), int(y0 + 7), 6, int(h - 14), bc.darkened(0.12), "flat", OL)

		im.save_png(OUT + sp["id"] + ".png")

# ---------------------------------------------------------------------------
# 4. ALL 35 STARDEW 3/4 TOP-DOWN PROPS (80x80)
# ---------------------------------------------------------------------------
func _gen_all_props() -> void:
	var props := [
		"prop_atm", "prop_barrels", "prop_bench", "prop_bike", "prop_bus_stop",
		"prop_bush", "prop_cafe_table", "prop_car_jack", "prop_cargo_box", "prop_compressor",
		"prop_cone", "prop_dumpster", "prop_engine_pallet", "prop_flowerbed", "prop_fuel_island",
		"prop_hydrant", "prop_kiosk", "prop_lamp", "prop_mailbox", "prop_notice_board",
		"prop_pier", "prop_planter_tree", "prop_reeds", "prop_rock", "prop_scrap_pile",
		"prop_scrap_stack", "prop_signpost", "prop_tea_stools", "prop_tires", "prop_toolbox_cart",
		"prop_totem", "prop_trash_bin", "prop_veggie_patch", "prop_well", "prop_woodpile"
	]
	for id in props:
		var im := _img(80, 80)
		match id:
			"prop_lamp":
				_ellipse(im, 40, 72, 12, 5, Color(0.08, 0.05, 0.04, 0.30))
				_rect(im, 34, 62, 12, 10, Color("#3a404a"), "flat", OL)
				_rect(im, 37, 22, 6, 42, Color("#4c545e"), "flat", OL)
				_rect(im, 31, 8, 18, 16, Color("#fff0a8"), "glass", OL)
				_rect(im, 28, 6, 24, 5, Color("#2c323a"), "flat", OL)
			"prop_bench":
				_rect(im, 10, 36, 60, 14, Color("#a86e3c"), "wood", OL)
				_rect(im, 10, 50, 60, 14, Color("#965e30"), "wood", OL)
				_rect(im, 14, 64, 6, 10, Color("#30363e"), "flat", OL)
				_rect(im, 60, 64, 6, 10, Color("#30363e"), "flat", OL)
			"prop_trash_bin":
				_rect(im, 24, 28, 32, 42, Color("#4a5e6c"), "corrugated", OL)
				_rect(im, 20, 22, 40, 8, Color("#627886"), "flat", OL)
			"prop_bus_stop":
				_rect(im, 6, 18, 68, 16, Color("#2d6ea8"), "flat", OL)
				_rect(im, 10, 34, 60, 36, Color("#88cce8"), "glass", OL)
				_rect(im, 16, 54, 48, 10, Color("#a86e3c"), "wood", OL)
			"prop_kiosk":
				_rect(im, 12, 24, 56, 48, Color("#e8d8bc"), "wood", OL)
				_rect(im, 18, 34, 44, 22, Color("#82c8e8"), "glass", OL)
				_rect(im, 8, 12, 64, 16, Color("#c8382c"), "awning", OL)
			"prop_atm":
				_rect(im, 20, 16, 40, 56, Color("#245c9e"), "flat", OL)
				_rect(im, 26, 24, 28, 18, Color("#6cf0e8"), "glass", OL)
			"prop_hydrant":
				_rect(im, 30, 32, 20, 36, Color("#d43228"), "flat", OL)
				_rect(im, 24, 42, 32, 10, Color("#e04434"), "flat", OL)
			"prop_mailbox":
				_rect(im, 36, 42, 8, 30, Color("#6e4a2c"), "wood", OL)
				_rect(im, 22, 22, 36, 24, Color("#e0b828"), "flat", OL)
			"prop_signpost":
				_rect(im, 36, 26, 8, 46, Color("#7a5230"), "wood", OL)
				_rect(im, 14, 18, 52, 18, Color("#ebd6a4"), "wood", OL)
			"prop_tires":
				for y in [54, 42, 30]:
					_ellipse(im, 32, y, 16, 9, Color("#262a32"), true)
					_ellipse(im, 32, y - 1, 7, 4, Color("#565e68"), false)
				_ellipse(im, 54, 58, 14, 8, Color("#262a32"), true)
			"prop_barrels":
				_rect(im, 10, 30, 22, 36, Color("#2c6ea8"), "corrugated", OL)
				_rect(im, 34, 34, 22, 36, Color("#c83c2c"), "corrugated", OL)
				_rect(im, 48, 22, 22, 36, Color("#38884c"), "corrugated", OL)
			"prop_toolbox_cart":
				_rect(im, 16, 26, 48, 40, Color("#d43428"), "shutter", OL)
				_rect(im, 14, 22, 52, 6, Color("#e84838"), "flat", OL)
			"prop_compressor":
				_rrect(im, 14, 38, 52, 26, 10, Color("#d43c2c"), true)
				_rect(im, 28, 22, 24, 18, Color("#545c68"), "flat", OL)
			"prop_car_jack":
				_rect(im, 14, 48, 46, 14, Color("#d4382c"), "flat", OL)
				_rect(im, 56, 20, 6, 36, Color("#c8ced6"), "flat", OL)
			"prop_engine_pallet":
				_rect(im, 10, 52, 60, 18, Color("#a87842"), "wood", OL)
				_rect(im, 20, 24, 40, 32, Color("#8a94a0"), "shutter", OL)
			"prop_cone":
				_rect(im, 24, 60, 32, 10, Color("#e8621c"), "flat", OL)
				_rect(im, 30, 34, 20, 28, Color("#f26c1e"), "flat", OL)
				_rect(im, 32, 44, 16, 6, Color("#ffffff"))
			"prop_dumpster":
				_rect(im, 8, 26, 64, 42, Color("#346e48"), "corrugated", OL)
				_rect(im, 6, 18, 68, 10, Color("#242a30"), "flat", OL)
			"prop_notice_board":
				_rect(im, 14, 48, 8, 24, Color("#6e4624"), "wood", OL)
				_rect(im, 58, 48, 8, 24, Color("#6e4624"), "wood", OL)
				_rect(im, 10, 14, 60, 38, Color("#b8864c"), "wood", OL)
				_rect(im, 16, 20, 18, 16, Color("#fff8e0"), "flat", OL)
				_rect(im, 40, 22, 22, 18, Color("#ffe48c"), "flat", OL)
			"prop_scrap_pile", "prop_scrap_stack":
				_rect(im, 8, 38, 64, 30, Color("#885436"), "corrugated", OL)
				_rect(im, 18, 20, 44, 24, Color("#5c7282"), "corrugated", OL)
			"prop_fuel_island":
				_rect(im, 10, 56, 60, 14, Color("#b8b2a6"), "stone", OL)
				_rect(im, 24, 22, 32, 38, Color("#d43a2c"), "flat", OL)
				_rect(im, 30, 28, 20, 14, Color("#263440"), "glass", OL)
			"prop_totem":
				_rect(im, 22, 6, 36, 68, Color("#e8e4dc"), "flat", OL)
				_rect(im, 24, 10, 32, 18, Color("#d43a2c"), "flat")
				_rect(im, 26, 34, 28, 22, Color("#1e262e"), "flat")
			"prop_cargo_box":
				_rect(im, 16, 22, 48, 46, Color("#d4a464"), "wood", OL)
				_rect(im, 36, 22, 8, 46, Color("#f2e4c4"))
			"prop_bike":
				_ellipse(im, 22, 54, 11, 11, Color("#242830"), true)
				_ellipse(im, 58, 54, 11, 11, Color("#242830"), true)
				_rect(im, 22, 40, 36, 6, Color("#d44234"), "flat", OL)
			"prop_cafe_table":
				_ellipse(im, 40, 28, 28, 16, Color("#c83c32"), true)
				_rect(im, 37, 40, 6, 28, Color("#6e4a2a"), "flat", OL)
				_ellipse(im, 40, 54, 18, 9, Color("#f2e6d0"), true)
			"prop_tea_stools":
				_rect(im, 10, 48, 18, 18, Color("#b88248"), "wood", OL)
				_rect(im, 52, 48, 18, 18, Color("#b88248"), "wood", OL)
				_rect(im, 30, 34, 20, 22, Color("#c89254"), "wood", OL)
			"prop_pier":
				_rect(im, 4, 18, 72, 46, Color("#a67444"), "wood", OL)
			"prop_bush":
				_ellipse(im, 40, 50, 26, 18, Color("#3a8634"), true)
				_ellipse(im, 34, 42, 18, 13, Color("#58b046"), false)
			"prop_flowerbed":
				_rect(im, 8, 30, 64, 34, Color("#6b4a2e"), "wood", OL)
				for i in range(10):
					_ellipse(im, 16 + (i % 5) * 12, 40 + (i / 5) * 14, 4.5, 4.5, [Color("#ff5268"), Color("#ffd238"), Color("#ff8c38"), Color("#c068ff")][i % 4], false)
			"prop_planter_tree":
				_rect(im, 22, 46, 36, 24, Color("#c47044"), "brick", OL)
				_ellipse(im, 40, 28, 22, 18, Color("#46983e"), true)
			"prop_reeds":
				for i in range(6):
					_rect(im, 14 + i * 10, 22 + (i % 2) * 8, 4, 48, Color("#4c8a38"))
					_rect(im, 13 + i * 10, 18 + (i % 2) * 8, 6, 10, Color("#6e4424"))
			"prop_rock":
				_ellipse(im, 40, 52, 24, 16, Color("#8a929a"), true)
				_ellipse(im, 34, 46, 14, 9, Color("#a4acb4"), false)
			"prop_veggie_patch":
				_rect(im, 6, 18, 68, 48, Color("#6e4c2e"), "wood", OL)
				for r in [30, 50]:
					for c in [20, 40, 60]:
						_ellipse(im, c, r, 7, 6, Color("#4ea83e"), true)
			"prop_well":
				_rect(im, 16, 44, 48, 26, Color("#a8a296"), "stone", OL)
				_rect(im, 10, 14, 60, 22, Color("#b84c2c"), "shingle", OL)
			"prop_woodpile":
				_rect(im, 12, 34, 56, 32, Color("#966236"), "wood", OL)
		im.save_png(OUT + id + ".png")

# ---------------------------------------------------------------------------
# 5. ALL 30 STARDEW 3/4 TOP-DOWN INTERIOR & HOME FURNITURE SPRITES (96x96)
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
		var im := _img(96, 96)
		match id:
			"f_bed":
				_rect(im, 16, 10, 64, 78, Color("#8a5a32"), "wood", OL)
				_rect(im, 20, 18, 56, 64, Color("#f4eee2"), "flat", OL)
				_rect(im, 20, 40, 56, 42, Color("#c84234"), "plaster", OL)
				_rect(im, 26, 20, 44, 16, Color("#ffffff"), "flat", OL)
			"f_cabinet":
				_rect(im, 18, 16, 60, 66, Color("#d43428"), "shutter", OL)
			"f_lift":
				_rect(im, 10, 8, 14, 80, Color("#2468b4"), "flat", OL)
				_rect(im, 72, 8, 14, 80, Color("#2468b4"), "flat", OL)
				_rect(im, 10, 8, 76, 10, Color("#e8b824"), "flat", OL)
				_rect(im, 22, 26, 52, 10, Color("#e8b824"), "flat", OL)
				_rect(im, 22, 62, 52, 10, Color("#e8b824"), "flat", OL)
			"in_sofa", "home_luxury_sofa":
				var sc := Color("#4c7498") if id == "in_sofa" else Color("#7c2e3e")
				_rect(im, 8, 24, 80, 46, sc, "plaster", OL)
				_rect(im, 14, 34, 68, 30, sc.lightened(0.14), "flat", OL)
			"in_tv", "home_big_tv":
				_rect(im, 14, 54, 68, 26, Color("#7a4e2a"), "wood", OL)
				_rect(im, 12, 16, 72, 42, Color("#20242c"), "flat", OL)
				_rect(im, 18, 22, 60, 30, Color("#4ea8dc"), "glass", OL)
			"in_fridge":
				_rect(im, 22, 10, 52, 78, Color("#eef2f6"), "flat", OL)
				_rect(im, 24, 38, 48, 3, Color("#9aa4ae"))
			"in_kitchen":
				_rect(im, 6, 24, 84, 52, Color("#b88652"), "wood", OL)
				_rect(im, 8, 26, 80, 24, Color("#e4dcd0"), "stone", OL)
				_rect(im, 14, 30, 26, 16, Color("#2a2e34"), "flat", OL)
				_rect(im, 56, 30, 24, 16, Color("#8c9aa6"), "flat", OL)
			"in_dining_table", "in_lokanta_table":
				var tc := Color("#a8723e") if id == "in_dining_table" else Color("#d84438")
				_rect(im, 12, 22, 72, 52, tc, "wood" if id == "in_dining_table" else "awning", OL)
			"in_workbench":
				_rect(im, 8, 26, 80, 44, Color("#b88048"), "wood", OL)
				_rect(im, 64, 32, 16, 14, Color("#3470b4"), "flat", OL)
			"in_pegboard":
				_rect(im, 8, 18, 80, 54, Color("#c4965e"), "shutter", OL)
			"in_tire_rack":
				_rect(im, 10, 20, 76, 56, Color("#4c545e"), "flat", OL)
				for x in [24, 48, 72]:
					_ellipse(im, x, 48, 10, 18, Color("#20242a"), true)
			"in_parts_rack", "in_market_shelf":
				var sc := Color("#4c6478") if id == "in_parts_rack" else Color("#9e6e3e")
				_rect(im, 10, 14, 76, 68, sc, "shutter", OL)
				for i in range(4):
					_rect(im, 16 + i * 16, 24, 12, 16, [Color("#d84434"), Color("#3c94c8"), Color("#e8b82c"), Color("#48a448")][i])
					_rect(im, 16 + i * 16, 50, 12, 16, [Color("#48a448"), Color("#d84434"), Color("#3c94c8"), Color("#e8b82c")][i])
			"in_extinguisher":
				_rect(im, 34, 20, 28, 56, Color("#d42c20"), "flat", OL)
			"in_cooler":
				_rect(im, 16, 12, 64, 72, Color("#d8e4ee"), "flat", OL)
				_rect(im, 22, 20, 52, 48, Color("#78d4f4"), "glass", OL)
			"in_checkout":
				_rect(im, 8, 28, 80, 44, Color("#96683c"), "wood", OL)
				_rect(im, 32, 18, 30, 24, Color("#363e48"), "flat", OL)
			"in_benmari":
				_rect(im, 8, 22, 80, 52, Color("#c4ccd4"), "flat", OL)
				for i in range(3):
					_rect(im, 14 + i * 24, 28, 18, 22, Color("#d46a2c"), "flat", OL)
			"in_doner_grill":
				_rect(im, 24, 12, 48, 72, Color("#b8c0c8"), "flat", OL)
				_ellipse(im, 48, 44, 14, 22, Color("#964c24"), true)
			"in_kilim_rug":
				_rect(im, 6, 14, 84, 68, Color("#b8342c"), "awning", OL)
				_rect(im, 18, 26, 60, 44, Color("#e6b848"), "flat", OL)
				_rect(im, 28, 34, 40, 28, Color("#2c5488"), "flat", OL)
			"in_plant":
				_rect(im, 28, 54, 40, 28, Color("#c4683c"), "brick", OL)
				_ellipse(im, 48, 34, 24, 22, Color("#3e9442"), true)
			"in_poster":
				_rect(im, 18, 16, 60, 58, Color("#d43c32"), "awning", OL)
			"in_window":
				_rect(im, 14, 16, 68, 56, Color("#88d0f2"), "glass", OL)
				_rect(im, 46, 16, 4, 56, Color("#6e4624"))
				_rect(im, 14, 42, 68, 4, Color("#6e4624"))
			"home_aquarium":
				_rect(im, 10, 50, 76, 30, Color("#6e4828"), "wood", OL)
				_rect(im, 12, 16, 72, 36, Color("#3ca8d8"), "glass", OL)
			"home_bookshelf":
				_rect(im, 16, 10, 64, 76, Color("#784c28"), "wood", OL)
				for r in [20, 42, 64]:
					for i in range(4):
						_rect(im, 22 + i * 13, r, 10, 16, [Color("#c83830"), Color("#3878b8"), Color("#489c44"), Color("#d8a42c")][(i + r) % 4])
			"home_espresso":
				_rect(im, 24, 22, 48, 52, Color("#a8b2bc"), "flat", OL)
				_rect(im, 32, 40, 32, 24, Color("#24282e"), "flat")
			"home_oven":
				_rect(im, 18, 18, 60, 62, Color("#d8e0e8"), "flat", OL)
				_rect(im, 26, 32, 44, 34, Color("#282422"), "glass", OL)
			"home_toaster":
				_rect(im, 22, 34, 52, 34, Color("#c83c32"), "flat", OL)
		im.save_png(OUT + id + ".png")
