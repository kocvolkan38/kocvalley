@tool
extends SceneTree
## High-Craft Stardew Valley 3/4 Top-Down Building & Realistic Neon Underglow Generator
## Renders all 21 buildings on a crisp 160x140 native pixel-art canvas (upscaled 2x nearest -> 320x280)
## with textured tile/corrugated roofs, overhanging eave shadows, stone plinths, brick/stucco/timber walls,
## striped awnings, warm lit display windows with visible interiors, rooftop details, and exterior props.
## Also generates silky-smooth rounded-capsule neon underglow & car contact shadow textures!

const W := 160
const H := 140
const OUT := Color("#23150e")
const OUT_SOFT := Color("#3a2318")

func _init() -> void:
	_gen_neon_and_shadow_textures()
	_gen_all_21_buildings()
	_gen_visual_preview_sheet()
	print("ALL 21 RICH STARDEW BUILDINGS + SMOOTH NEON UNDERGLOW GENERATED!")
	quit()

# ============================================================================
# 1. REALISTIC ROUNDED-CAPSULE NEON UNDERGLOW & GROUND CONTACT SHADOW
# ============================================================================
func _gen_neon_and_shadow_textures() -> void:
	# A) Silky smooth rounded-stadium Gaussian neon spill (256x160)
	# Zero sharp corners, zero wireframe box — smooth luminous puddle hugging right under the car skirts!
	var nw := 256
	var nh := 160
	var nimg := Image.create(nw, nh, false, Image.FORMAT_RGBA8)
	var cx := nw * 0.5
	var cy := nh * 0.5
	# Inner car chassis footprint (rounded rectangle)
	var hx := 56.0
	var hy := 22.0
	var cr := 12.0
	for y in range(nh):
		for x in range(nw):
			var px: float = absf(float(x) - cx) - (hx - cr)
			var py: float = absf(float(y) - cy) - (hy - cr)
			var qx: float = maxf(px, 0.0)
			var qy: float = maxf(py, 0.0)
			# Signed distance from rounded car chassis skirt edge
			var sdf: float = sqrt(qx * qx + qy * qy) + minf(maxf(px, py), 0.0) - cr
			var glow: float = 0.0
			if sdf <= 0.0:
				# Smooth solid luminance directly beneath chassis (covered by car body on top)
				glow = 0.92
			else:
				# Smooth exponential-Gaussian asphalt light falloff (strong tight skirt core + soft wide ambient tail)
				var tight: float = exp(-pow(sdf / 14.0, 1.75)) * 0.82
				var wide: float = exp(-pow(sdf / 34.0, 1.90)) * 0.34
				glow = clampf(tight + wide, 0.0, 1.0)
				# Guarantee clean zero fade before image boundary
				var edge_fade: float = clampf(1.0 - maxf(absf(float(x) - cx) / (cx - 4.0), absf(float(y) - cy) / (cy - 4.0)), 0.0, 1.0)
				glow *= smoothstep(0.0, 0.22, edge_fade)
			nimg.set_pixel(x, y, Color(1.0, 1.0, 1.0, glow))
	nimg.save_png("res://assets/ui/neon_pool.png")

	# B) Tight inner bright tube-edge rim glow (256x160) — peaks right along side skirts & bumpers!
	var rimg := Image.create(nw, nh, false, Image.FORMAT_RGBA8)
	for y in range(nh):
		for x in range(nw):
			var px: float = absf(float(x) - cx) - (hx - cr)
			var py: float = absf(float(y) - cy) - (hy - cr)
			var qx: float = maxf(px, 0.0)
			var qy: float = maxf(py, 0.0)
			var sdf: float = sqrt(qx * qx + qy * qy) + minf(maxf(px, py), 0.0) - cr
			var ring: float = exp(-pow((sdf - 3.5) / 10.5, 2.0))
			if sdf < -8.0:
				ring *= clampf(1.0 + (sdf + 8.0) / 10.0, 0.0, 1.0)
			rimg.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(ring, 0.0, 1.0)))
	rimg.save_png("res://assets/ui/neon_rim.png")

	# C) Grounded soft car contact shadow (192x120) so cars never look like floating stickers!
	var sw := 192
	var sh := 120
	var simg := Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	var scx := sw * 0.5
	var scy := sh * 0.5
	for y in range(sh):
		for x in range(sw):
			var px: float = absf(float(x) - scx) - 46.0
			var py: float = absf(float(y) - scy) - 18.0
			var qx: float = maxf(px, 0.0)
			var qy: float = maxf(py, 0.0)
			var sdf: float = sqrt(qx * qx + qy * qy) + minf(maxf(px, py), 0.0) - 12.0
			var a: float = 0.72 if sdf <= 0.0 else 0.72 * exp(-pow(sdf / 11.0, 1.8))
			simg.set_pixel(x, y, Color(0.03, 0.02, 0.04, clampf(a, 0.0, 0.75)))
	simg.save_png("res://assets/ui/car_shadow.png")

# ============================================================================
# 2. PIXEL ART ARCHITECTURAL PRIMITIVES
# ============================================================================
func _h2(x: int, y: int, seed_v: int = 0) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_v * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height(): return
	if c.a >= 0.999:
		img.set_pixel(x, y, c)
	elif c.a > 0.002:
		var bg := img.get_pixel(x, y)
		img.set_pixel(x, y, bg.blend(c))

func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(maxi(0, y), mini(img.get_height(), y + h)):
		for xx in range(maxi(0, x), mini(img.get_width(), x + w)):
			_px(img, xx, yy, c)

func _frame(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	_rect(img, x, y, w, 1, c)
	_rect(img, x, y + h - 1, w, 1, c)
	_rect(img, x, y, 1, h, c)
	_rect(img, x + w - 1, y, 1, h, c)

func _box_outline(img: Image, x: int, y: int, w: int, h: int, fill: Color, border: Color = OUT) -> void:
	_rect(img, x, y, w, h, fill)
	_frame(img, x, y, w, h, border)

func _circle(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for yy in range(cy - r, cy + r + 1):
		for xx in range(cx - r, cx + r + 1):
			if (xx - cx) * (xx - cx) + (yy - cy) * (yy - cy) <= r * r:
				_px(img, xx, yy, c)

func _draw_ground_shadow(img: Image, x: int, y: int, w: int, h: int) -> void:
	# Soft Stardew ambient drop shadow under building base
	_rect(img, x - 2, y + h - 3, w + 6, 7, Color(0.06, 0.04, 0.03, 0.24))
	_rect(img, x, y + h - 1, w + 3, 4, Color(0.06, 0.04, 0.03, 0.34))

func _draw_stone_plinth(img: Image, x: int, y: int, w: int, h: int, base: Color = Color("#7c7469")) -> void:
	_rect(img, x, y, w, h, base)
	for yy in range(y, y + h):
		var row_i: int = (yy - y) / 4
		var shade: float = 0.06 if (yy - y) % 4 == 0 else (-0.12 if (yy - y) % 4 == 3 else 0.0)
		for xx in range(x, x + w):
			var off: int = 5 if (row_i % 2 == 1) else 0
			var bx: int = (xx - x + off) % 10
			var n: float = (_h2(xx / 10, row_i, 7) - 0.5) * 0.14
			var col: Color = base.lightened(maxf(0.0, shade + n)) if (shade + n) >= 0.0 else base.darkened(minf(0.5, -(shade + n)))
			if bx == 0 or (yy - y) % 4 == 3:
				col = base.darkened(0.28)
			# Occasional tiny green moss tuft near base
			if yy >= y + h - 3 and _h2(xx, yy, 99) > 0.90:
				col = Color("#4d7539")
			_px(img, xx, yy, col)
	_rect(img, x, y, w, 1, base.lightened(0.22))
	_frame(img, x, y, w, h, OUT)

func _draw_brick_wall(img: Image, x: int, y: int, w: int, h: int, base: Color, mortar: Color) -> void:
	for yy in range(y, y + h):
		var row: int = (yy - y) / 4
		var is_m_h: bool = ((yy - y) % 4 == 3)
		for xx in range(x, x + w):
			var off: int = 4 if (row % 2 == 1) else 0
			var is_m_v: bool = ((xx - x + off) % 8 == 0)
			if is_m_h or is_m_v:
				_px(img, xx, yy, mortar)
			else:
				var bid: float = _h2((xx - x + off) / 8, row, 17)
				var c: Color = base.lightened(0.08) if bid > 0.72 else (base.darkened(0.09) if bid < 0.25 else base)
				# Warm vertical gradient + left light / right shade
				var gx: float = float(xx - x) / maxf(1.0, float(w))
				if gx > 0.85: c = c.darkened(0.08)
				elif gx < 0.12: c = c.lightened(0.06)
				_px(img, xx, yy, c)
	_frame(img, x, y, w, h, OUT)

func _draw_stucco_wall(img: Image, x: int, y: int, w: int, h: int, base: Color, trim: Color = Color("#b59d7e")) -> void:
	for yy in range(y, y + h):
		var gy: float = float(yy - y) / maxf(1.0, float(h))
		for xx in range(x, x + w):
			var n: float = (_h2(xx / 2, yy / 2, 31) - 0.5) * 0.08
			var c: Color = base
			if gy > 0.78: c = c.darkened((gy - 0.78) * 0.45)
			elif gy < 0.12: c = c.lightened(0.06)
			if n > 0.0: c = c.lightened(n)
			else: c = c.darkened(-n)
			_px(img, xx, yy, c)
	# Corner quoins / vertical pilasters for architectural richness
	for qy in range(y + 2, y + h - 4, 8):
		_box_outline(img, x + 1, qy, 5, 5, trim, base.darkened(0.32))
		_box_outline(img, x + w - 6, qy, 5, 5, trim, base.darkened(0.32))
	_frame(img, x, y, w, h, OUT)

func _draw_wood_wall(img: Image, x: int, y: int, w: int, h: int, base: Color) -> void:
	for yy in range(y, y + h):
		var plank: int = (yy - y) / 5
		var edge: bool = ((yy - y) % 5 == 4)
		var hi: bool = ((yy - y) % 5 == 0)
		for xx in range(x, x + w):
			var n: float = (_h2(xx / 6, plank, 53) - 0.5) * 0.10
			var c: Color = base.darkened(0.24) if edge else (base.lightened(0.09) if hi else base)
			if n > 0.0: c = c.lightened(n)
			else: c = c.darkened(-n)
			_px(img, xx, yy, c)
	# Corner timber posts
	_box_outline(img, x, y, 5, h, base.darkened(0.28), OUT)
	_box_outline(img, x + w - 5, y, 5, h, base.darkened(0.28), OUT)
	_frame(img, x, y, w, h, OUT)

func _draw_tile_roof(img: Image, x: int, y: int, w: int, h: int, base: Color, trim: Color = Color("#59331d")) -> void:
	# Sloped pitched Stardew terracotta/slate shingle roof with scalloped tiles, ridge cap & cast eave shadow!
	for yy in range(y, y + h):
		var t: float = float(yy - y) / maxf(1.0, float(h))
		var inset: int = int((1.0 - t) * 7.0)
		var rx0: int = x + inset
		var rx1: int = x + w - inset
		var tile_row: int = (yy - y) / 6
		var in_row: int = (yy - y) % 6
		for xx in range(rx0, rx1):
			var off: int = 4 if (tile_row % 2 == 1) else 0
			var in_col: int = (xx - x + off) % 8
			var rnd: float = (_h2((xx - x + off) / 8, tile_row, 11) - 0.5) * 0.14
			var c: Color = base
			# Sunlit upper slope -> richer lower slope
			c = c.lightened(0.14 * (1.0 - t)) if t < 0.5 else c.darkened(0.14 * (t - 0.5))
			if rnd > 0.0: c = c.lightened(rnd)
			else: c = c.darkened(-rnd)
			# Scalloped tile highlight & bottom lip shadow
			if in_row == 0: c = c.lightened(0.15)
			elif in_row == 5: c = c.darkened(0.30)
			elif in_col == 0: c = c.darkened(0.20)
			elif in_col == 1 and in_row < 4: c = c.lightened(0.08)
			_px(img, xx, yy, c)
		_px(img, rx0, yy, OUT)
		_px(img, rx1 - 1, yy, OUT)
	# Ridge cap bar along top
	_box_outline(img, x + 6, y - 2, w - 12, 5, base.lightened(0.22), OUT)
	# Wooden overhanging eave fascia + deep shadow cast onto wall below!
	_box_outline(img, x - 2, y + h - 3, w + 4, 5, trim, OUT)
	_rect(img, x - 1, y + h - 2, w + 2, 1, trim.lightened(0.20))
	_rect(img, x + 1, y + h + 2, w - 2, 4, Color(0.08, 0.04, 0.02, 0.34))
	_rect(img, x + 1, y + h + 6, w - 2, 2, Color(0.08, 0.04, 0.02, 0.16))

func _draw_metal_roof(img: Image, x: int, y: int, w: int, h: int, base: Color, rusty: bool = true) -> void:
	# Standing-seam corrugated metal workshop roof with ribs, rivets, weathering & overhanging eave!
	for yy in range(y, y + h):
		var t: float = float(yy - y) / maxf(1.0, float(h))
		var inset: int = int((1.0 - t) * 5.0)
		var rx0: int = x + inset
		var rx1: int = x + w - inset
		for xx in range(rx0, rx1):
			var rib: int = (xx - x) % 6
			var c: Color = base.lightened(0.14) if rib == 1 else (base.darkened(0.24) if rib == 0 else (base.darkened(0.08) if rib == 5 else base))
			if t < 0.35: c = c.lightened((0.35 - t) * 0.25)
			elif t > 0.75: c = c.darkened((t - 0.75) * 0.35)
			# Subtle pixel weathering / rust flecks
			if rusty and _h2(xx / 2, yy / 2, 77) > 0.90:
				c = c.lerp(Color("#8c4a26"), 0.55)
			_px(img, xx, yy, c)
		_px(img, rx0, yy, OUT)
		_px(img, rx1 - 1, yy, OUT)
	# Ridge beam & gutter
	_box_outline(img, x + 4, y - 1, w - 8, 4, base.lightened(0.24), OUT)
	_box_outline(img, x - 2, y + h - 3, w + 4, 4, base.darkened(0.32), OUT)
	_rect(img, x, y + h + 1, w, 4, Color(0.06, 0.04, 0.03, 0.36))
	_rect(img, x, y + h + 5, w, 2, Color(0.06, 0.04, 0.03, 0.16))

func _draw_flat_modern_roof(img: Image, x: int, y: int, w: int, h: int, top_col: Color, fascia_col: Color, accent_col: Color) -> void:
	# Sleek commercial/tuner studio parapet roof with skylight/vent details & crisp fascia
	_box_outline(img, x, y, w, h, top_col, OUT)
	for yy in range(y + 2, y + h - 8):
		for xx in range(x + 2, x + w - 2):
			var n: float = (_h2(xx / 3, yy / 3, 21) - 0.5) * 0.08
			_px(img, xx, yy, top_col.lightened(n) if n > 0 else top_col.darkened(-n))
	# Rooftop AC vent box
	_box_outline(img, x + 12, y + 6, 20, 13, Color("#7e8896"), OUT)
	_rect(img, x + 14, y + 8, 16, 2, Color("#a8b2c0"))
	for gx in range(x + 15, x + 29, 3):
		_rect(img, gx, y + 11, 2, 6, Color("#3a414d"))
	# Bold front parapet fascia + bright accent stripe + cast shadow
	_box_outline(img, x - 2, y + h - 10, w + 4, 11, fascia_col, OUT)
	_rect(img, x - 1, y + h - 9, w + 2, 2, fascia_col.lightened(0.18))
	_rect(img, x - 1, y + h - 3, w + 2, 2, accent_col)
	_rect(img, x, y + h + 1, w, 4, Color(0.05, 0.03, 0.04, 0.36))

func _draw_awning(img: Image, x: int, y: int, w: int, h: int, c1: Color, c2: Color) -> void:
	# Classic Stardew scalloped striped fabric shop awning with cast shadow!
	var stripe_w := 6
	for xx in range(x, x + w):
		var col: Color = c1 if (((xx - x) / stripe_w) % 2 == 0) else c2
		for yy in range(y, y + h - 2):
			var t: float = float(yy - y) / float(h)
			var c: Color = col.lightened(0.12) if t < 0.25 else (col.darkened(0.18) if t > 0.72 else col)
			_px(img, xx, yy, c)
		# Scalloped bottom hem
		var sc: int = abs((xx - x) % stripe_w - stripe_w / 2)
		var drop: int = 2 if sc < 2 else 1
		for dy in range(drop):
			_px(img, xx, y + h - 2 + dy, col.darkened(0.28))
		_px(img, xx, y + h - 2 + drop, OUT)
	_rect(img, x, y, w, 1, OUT)
	_rect(img, x, y, 1, h, OUT)
	_rect(img, x + w - 1, y, 1, h, OUT)
	_rect(img, x + 2, y + h + 1, w - 4, 4, Color(0.06, 0.03, 0.02, 0.32))

func _draw_chimney(img: Image, x: int, y: int, w: int = 13, h: int = 22) -> void:
	_draw_brick_wall(img, x, y, w, h, Color("#9c4d3a"), Color("#613025"))
	_box_outline(img, x - 2, y - 3, w + 4, 4, Color("#6e655e"), OUT)
	_rect(img, x, y - 2, w, 1, Color("#9c938a"))

func _draw_window(img: Image, x: int, y: int, w: int, h: int, warm: bool = true, shutters: Color = Color.TRANSPARENT, flowerbox: bool = false) -> void:
	# Recessed frame + warm glowing interior glass + specular reflection + mullions
	if shutters.a > 0.1:
		_box_outline(img, x - 5, y, 5, h, shutters, OUT)
		_box_outline(img, x + w, y, 5, h, shutters, OUT)
		for sy in range(y + 3, y + h - 2, 3):
			_rect(img, x - 4, sy, 3, 1, shutters.darkened(0.28))
			_rect(img, x + w + 1, sy, 3, 1, shutters.darkened(0.28))
	_box_outline(img, x, y, w, h, Color("#5a3822"), OUT)
	var g_top: Color = Color("#ffe7a3") if warm else Color("#8ad0f0")
	var g_bot: Color = Color("#d99848") if warm else Color("#4a8bb5")
	for yy in range(y + 2, y + h - 2):
		var t: float = float(yy - y) / float(h)
		var c: Color = g_top.lerp(g_bot, t)
		for xx in range(x + 2, x + w - 2):
			# Subtle diagonal glass sheen
			if (xx - x) + (yy - y) in [5, 6, 11]:
				_px(img, xx, yy, c.lightened(0.32))
			else:
				_px(img, xx, yy, c)
	# Cross mullions
	_rect(img, x + w / 2, y + 2, 1, h - 4, Color("#4a2c1a"))
	_rect(img, x + 2, y + h / 2, w - 4, 1, Color("#4a2c1a"))
	# Stone sill
	_box_outline(img, x - 1, y + h - 1, w + 2, 3, Color("#c7bca8"), OUT)
	if flowerbox:
		_box_outline(img, x, y + h + 1, w, 5, Color("#7d4c2a"), OUT)
		for fx in range(x + 2, x + w - 2, 3):
			_rect(img, fx, y + h - 2, 3, 3, Color("#3a7a36"))
			_px(img, fx + 1, y + h - 3, Color("#ff5c77") if (fx % 2 == 0) else Color("#ffe066"))

func _draw_door(img: Image, x: int, y: int, w: int, h: int, col: Color = Color("#7a4626"), has_glass: bool = false) -> void:
	_box_outline(img, x - 1, y - 1, w + 2, h + 1, Color("#472a18"), OUT)
	_box_outline(img, x + 1, y + 1, w - 2, h - 1, col, OUT)
	if has_glass:
		_box_outline(img, x + 3, y + 3, w - 6, h / 2 - 2, Color("#ffe39c"), Color("#3b2314"))
		_rect(img, x + 4, y + 4, 2, h / 2 - 5, Color("#fff8dc"))
	else:
		_frame(img, x + 3, y + 4, w - 6, h / 2 - 4, col.darkened(0.24))
		_frame(img, x + 3, y + h / 2 + 2, w - 6, h / 2 - 5, col.darkened(0.24))
	# Brass doorknob
	_rect(img, x + w - 5, y + h / 2 + 1, 2, 2, Color("#f2c844"))
	# Warm porch lantern above door
	_box_outline(img, x + w / 2 - 2, y - 7, 5, 5, Color("#3a2820"), OUT)
	_rect(img, x + w / 2 - 1, y - 6, 3, 3, Color("#fff0a8"))
	# Stone threshold step
	_box_outline(img, x - 2, y + h, w + 4, 3, Color("#b0a696"), OUT)

func _draw_garage_bay(img: Image, x: int, y: int, w: int, h: int, half_open: bool = true, shutter_col: Color = Color("#8f99a6")) -> void:
	# Deep dark workshop bay with visible interior workbench/tools + half-raised corrugated shutter!
	_box_outline(img, x - 2, y - 2, w + 4, h + 2, Color("#473e38"), OUT)
	_rect(img, x, y, w, h, Color("#1e1a18"))
	# Subtle warm interior light & workshop details inside the dark garage
	_rect(img, x + 2, y + h - 8, w - 4, 8, Color("#3d3a36")) # Concrete bay floor
	if half_open:
		# Tool bench & red tool chest visible inside!
		_box_outline(img, x + 5, y + h - 16, 13, 11, Color("#b83227"), OUT)
		_rect(img, x + 7, y + h - 14, 9, 2, Color("#e05246"))
		_rect(img, x + 7, y + h - 10, 9, 2, Color("#8c2219"))
		_box_outline(img, x + 21, y + h - 15, w - 26, 9, Color("#7a502c"), OUT)
		# Hanging wrenches on back wall
		for wx in range(x + 24, x + w - 8, 5):
			_rect(img, wx, y + h - 22, 2, 5, Color("#98a4b3"))
	# Half-raised (or closed) ribbed roller door
	var sh_h: int = h / 2 if half_open else h
	_rect(img, x, y, w, sh_h, shutter_col)
	for sy in range(y + 2, y + sh_h, 3):
		_rect(img, x + 1, sy, w - 2, 1, shutter_col.darkened(0.28))
		_rect(img, x + 1, sy + 1, w - 2, 1, shutter_col.lightened(0.14))
	_rect(img, x, y + sh_h - 2, w, 2, Color("#2b2e36"))
	_rect(img, x, y + sh_h, w, 3, Color(0, 0, 0, 0.45)) # Cast shutter shadow into bay!
	_frame(img, x, y, w, h, OUT)

func _draw_tire_stack(img: Image, x: int, y: int) -> void:
	for i in range(3):
		var ty: int = y - i * 4
		_box_outline(img, x, ty, 11, 5, Color("#2a2d34"), OUT)
		_rect(img, x + 2, ty + 1, 7, 1, Color("#4e5461"))
		_rect(img, x + 3, ty + 2, 5, 1, Color("#17191f"))

func _draw_oil_drum(img: Image, x: int, y: int, col: Color = Color("#c4362b")) -> void:
	_box_outline(img, x, y, 10, 14, col, OUT)
	_rect(img, x + 2, y + 1, 2, 12, col.lightened(0.24))
	_rect(img, x + 1, y + 4, 8, 1, col.darkened(0.32))
	_rect(img, x + 1, y + 9, 8, 1, col.darkened(0.32))
	_rect(img, x + 1, y + 1, 8, 2, col.lightened(0.14))

func _draw_potted_plant(img: Image, x: int, y: int, flower_col: Color = Color("#ff5c77")) -> void:
	_box_outline(img, x + 2, y + 7, 8, 6, Color("#b55c34"), OUT)
	_rect(img, x + 1, y + 6, 10, 2, Color("#cc6e42"))
	_circle(img, x + 6, y + 4, 4, Color("#2f6e32"))
	_circle(img, x + 5, y + 3, 3, Color("#499642"))
	_px(img, x + 4, y + 2, flower_col)
	_px(img, x + 7, y + 4, flower_col)

func _draw_produce_crate(img: Image, x: int, y: int, fruit_col: Color) -> void:
	_box_outline(img, x, y + 3, 15, 9, Color("#9e6b3b"), OUT)
	_rect(img, x + 1, y + 6, 13, 1, Color("#6e4624"))
	_rect(img, x + 1, y + 9, 13, 1, Color("#6e4624"))
	for fx in range(x + 2, x + 12, 3):
		_circle(img, fx + 1, y + 3, 2, fruit_col)
		_px(img, fx + 1, y + 2, fruit_col.lightened(0.32))

func _draw_tr_flag(img: Image, x: int, y: int) -> void:
	_rect(img, x, y, 1, 14, Color("#d4c9b8"))
	_box_outline(img, x + 1, y + 1, 11, 8, Color("#d62228"), OUT)
	_circle(img, x + 5, y + 5, 2, Color.WHITE)
	_circle(img, x + 6, y + 5, 1, Color("#d62228"))
	_px(img, x + 8, y + 5, Color.WHITE)

func _save_building(name: String, img: Image) -> void:
	img.resize(W * 2, H * 2, Image.INTERPOLATE_NEAREST)
	img.save_png("res://assets/sprites/" + name + ".png")

# ============================================================================
# 3. ALL 21 BESPOKE STARDEW VALLEY 3/4 TOP-DOWN SHOPS & BUILDINGS
# ============================================================================
func _gen_all_21_buildings() -> void:
	# 1. KOÇ OTO TAMİR (Player Workshop — flagship iconic Turkish repair garage!)
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 56, 140, 76)
	_draw_brick_wall(im, 12, 56, 136, 68, Color("#e3c898"), Color("#b89a6e"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#7e7568"))
	_draw_metal_roof(im, 8, 12, 144, 46, Color("#3f73a8"), true)
	_draw_chimney(im, 118, 8, 14, 24)
	_draw_garage_bay(im, 50, 74, 62, 56, true, Color("#8894a3"))
	_draw_door(im, 18, 92, 20, 38, Color("#7d4a28"), true)
	_draw_window(im, 118, 80, 22, 20, true, Color.TRANSPARENT, false)
	# Nazar boncuğu & Turkish flag & exterior mechanic props!
	_circle(im, 81, 66, 4, Color("#1b4fc2")); _circle(im, 81, 66, 2, Color.WHITE); _px(im, 81, 66, Color("#121a30"))
	_draw_tr_flag(im, 39, 64)
	_draw_tire_stack(im, 116, 124)
	_draw_oil_drum(im, 131, 116, Color("#c9382c"))
	_draw_potted_plant(im, 4, 118, Color("#ff6b6b"))
	_save_building("b_shop_player", im)

	# 2. RAKİP TAMİRCİ (Hasan Oto / Şimşek Servis)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 56, 140, 76)
	_draw_stucco_wall(im, 12, 56, 136, 68, Color("#ebe4d6"), Color("#c4b7a3"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#6b6966"))
	_draw_metal_roof(im, 8, 12, 144, 46, Color("#b5372e"), true)
	_draw_garage_bay(im, 48, 74, 64, 56, true, Color("#9ba3ad"))
	_draw_window(im, 18, 82, 22, 22, true, Color.TRANSPARENT, false)
	_draw_window(im, 120, 82, 22, 22, true, Color.TRANSPARENT, false)
	# Hazard yellow-black bollards flanking bay
	for bx in [44, 113]:
		_box_outline(im, bx, 116, 4, 14, Color("#f0be28"), OUT)
		_rect(im, bx + 1, 119, 2, 2, Color("#1e1f24")); _rect(im, bx + 1, 124, 2, 2, Color("#1e1f24"))
	_draw_tire_stack(im, 18, 124)
	_draw_oil_drum(im, 128, 116, Color("#2c68b8"))
	_save_building("b_shop_rival", im)

	# 3. TUNER BOYA & VİNİL STÜDYOSU
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 54, 140, 78)
	_draw_stucco_wall(im, 12, 54, 136, 70, Color("#dde3eb"), Color("#9aa6b5"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#49505e"))
	_draw_flat_modern_roof(im, 10, 16, 140, 40, Color("#3a4454"), Color("#1e2636"), Color("#00f0ff"))
	# Vibrant 5-color racing paint stripes across upper studio wall!
	var pcols := [Color("#ff3246"), Color("#ff8a1f"), Color("#ffd426"), Color("#36e864"), Color("#2988ff"), Color("#c438ff")]
	for pi in range(pcols.size()):
		_rect(im, 14 + pi * 22, 58, 22, 7, pcols[pi])
	_rect(im, 13, 65, 134, 1, OUT)
	_draw_garage_bay(im, 18, 76, 58, 54, true, Color("#c2ccd9"))
	# Panoramic paint-studio glass window showing colorful spray cans!
	_box_outline(im, 82, 76, 58, 42, Color("#2c3442"), OUT)
	_rect(im, 84, 78, 54, 38, Color("#233247"))
	_rect(im, 84, 78, 54, 6, Color("#56d9ff")) # Booth LED bar
	for shelf_y in [92, 104]:
		_rect(im, 86, shelf_y + 6, 50, 2, Color("#8894a6"))
		for ci in range(6):
			_box_outline(im, 88 + ci * 8, shelf_y, 6, 7, pcols[(ci + shelf_y) % pcols.size()], OUT)
	_draw_oil_drum(im, 142, 116, Color("#ff38c8"))
	_save_building("b_tuner_paint", im)

	# 4. KAPORTA & BODYKIT ATÖLYESİ
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 54, 140, 78)
	_draw_stucco_wall(im, 12, 54, 136, 70, Color("#464d59"), Color("#2c323d"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#2e333c"))
	_draw_flat_modern_roof(im, 10, 16, 140, 40, Color("#2a303b"), Color("#1a1e26"), Color("#ff6e1f"))
	# Checkered racing stripe under parapet
	for cx in range(14, 146, 6):
		_rect(im, cx, 57, 3, 3, Color("#f2f4f8") if ((cx / 6) % 2 == 0) else Color("#181b21"))
		_rect(im, cx, 60, 3, 3, Color("#181b21") if ((cx / 6) % 2 == 0) else Color("#f2f4f8"))
	_draw_garage_bay(im, 18, 74, 62, 56, true, Color("#ff6e1f"))
	# Showroom window displaying carbon GT Wing & alloy rim!
	_box_outline(im, 86, 76, 54, 40, Color("#1f242e"), OUT)
	_rect(im, 88, 78, 50, 36, Color("#2b3648"))
	_rect(im, 94, 88, 38, 5, Color("#12151a")) # GT wing blade
	_rect(im, 102, 93, 3, 9, Color("#9aa4b2")); _rect(im, 121, 93, 3, 9, Color("#9aa4b2"))
	_circle(im, 113, 105, 6, Color("#d4dbe6")); _circle(im, 113, 105, 3, Color("#2b3648"))
	_draw_tire_stack(im, 86, 124)
	_save_building("b_tuner_body", im)

	# 5. NEON & SES SİSTEMİ STÜDYOSU
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 54, 140, 78)
	_draw_stucco_wall(im, 12, 54, 136, 70, Color("#1e1a36"), Color("#34285c"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#161326"))
	_draw_flat_modern_roof(im, 10, 16, 140, 40, Color("#18132b"), Color("#0f0b1f"), Color("#ff38e0"))
	# Glowing double neon tubes along roofline & awning!
	_rect(im, 12, 56, 136, 3, Color("#00f5ff"))
	_rect(im, 14, 60, 132, 2, Color("#ff38e0"))
	_draw_garage_bay(im, 20, 74, 56, 56, true, Color("#2f2654"))
	# Neon-framed sound showroom with glowing subwoofers & equalizer!
	_box_outline(im, 82, 74, 58, 44, Color("#00f5ff"), OUT)
	_rect(im, 84, 76, 54, 40, Color("#120d26"))
	_circle(im, 98, 96, 10, Color("#2b2447")); _circle(im, 98, 96, 7, Color("#ff38e0")); _circle(im, 98, 96, 3, Color("#00f5ff"))
	_circle(im, 124, 96, 10, Color("#2b2447")); _circle(im, 124, 96, 7, Color("#00f5ff")); _circle(im, 124, 96, 3, Color("#ff38e0"))
	# Rooftop equalizer bars
	var eq_h := [6, 11, 15, 9, 14, 12, 7, 13]
	for ei in range(eq_h.size()):
		_rect(im, 54 + ei * 7, 44 - eq_h[ei], 5, eq_h[ei], Color("#00f5ff") if ei % 2 == 0 else Color("#ff38e0"))
	_save_building("b_tuner_neon", im)

	# 6. MOTOR & DYNO ATÖLYESİ
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 54, 140, 78)
	_draw_brick_wall(im, 12, 54, 136, 70, Color("#5c443e"), Color("#3b2a26"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#3a393d"))
	_draw_metal_roof(im, 8, 12, 144, 44, Color("#343c4a"), true)
	# Twin chrome exhaust stacks on roof!
	_box_outline(im, 112, 6, 8, 22, Color("#96a2b2"), OUT); _rect(im, 114, 7, 2, 20, Color("#d8e2ef"))
	_box_outline(im, 124, 9, 8, 19, Color("#96a2b2"), OUT); _rect(im, 126, 10, 2, 17, Color("#d8e2ef"))
	_draw_garage_bay(im, 44, 72, 72, 58, true, Color("#c9382b"))
	# Glowing amber dyno beacon & engine block crate outside
	_box_outline(im, 16, 84, 22, 20, Color("#262b34"), OUT)
	_rect(im, 18, 86, 18, 16, Color("#ffb838")) # Warm Dyno monitor glow
	_rect(im, 20, 96, 14, 2, Color("#d9342b"))
	_box_outline(im, 122, 110, 18, 16, Color("#a8763e"), OUT)
	_rect(im, 125, 106, 12, 5, Color("#9aa4b2")) # Engine block sitting on crate
	_draw_oil_drum(im, 18, 114, Color("#e08a1e"))
	_save_building("b_tuner_engine", im)

	# 7. KOÇ MARKET & MANAV
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 56, 140, 76)
	_draw_stucco_wall(im, 12, 56, 136, 68, Color("#f5e5c4"), Color("#d4b98c"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#8a7e6e"))
	_draw_tile_roof(im, 8, 12, 144, 46, Color("#3e8749"), Color("#4f2f19"))
	_draw_awning(im, 14, 62, 132, 16, Color("#d93b32"), Color("#fff7e6"))
	_draw_door(im, 68, 90, 24, 40, Color("#6e4124"), true)
	# Wide grocery windows showing colorful stock!
	_draw_window(im, 18, 84, 42, 26, true)
	_draw_window(im, 100, 84, 42, 26, true)
	# Outdoor Turkish greengrocer crates (tomatoes, apples, lemons, watermelons!)
	_draw_produce_crate(im, 18, 116, Color("#e03c31"))
	_draw_produce_crate(im, 36, 116, Color("#56b847"))
	_draw_produce_crate(im, 102, 116, Color("#f5cc2e"))
	_draw_produce_crate(im, 120, 116, Color("#e87b25"))
	_save_building("b_market", im)

	# 8. AYŞE LOKANTASI
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 56, 140, 76)
	_draw_stucco_wall(im, 12, 56, 136, 68, Color("#f7dfc2"), Color("#c96b38"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#8f553b"))
	_draw_tile_roof(im, 8, 12, 144, 46, Color("#c75634"), Color("#522b18"))
	_draw_chimney(im, 24, 8, 14, 24)
	_draw_awning(im, 14, 62, 132, 15, Color("#2f7a44"), Color("#fff6e0"))
	_draw_door(im, 68, 90, 24, 40, Color("#7d3b22"), true)
	_draw_window(im, 18, 84, 42, 24, true, Color.TRANSPARENT, true)
	_draw_window(im, 100, 84, 42, 24, true, Color.TRANSPARENT, true)
	# Sidewalk chalkboard menu + potted flowering plants!
	_box_outline(im, 50, 114, 14, 16, Color("#262b26"), Color("#7d4c2a"))
	_rect(im, 53, 118, 8, 1, Color("#fff3d6")); _rect(im, 53, 121, 6, 1, Color("#ffe066")); _rect(im, 53, 124, 8, 1, Color("#fff3d6"))
	_draw_potted_plant(im, 94, 118, Color("#ff4757"))
	_draw_potted_plant(im, 138, 118, Color("#ffe066"))
	_save_building("b_restaurant", im)

	# 9. BERBER SALİH
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 14, 56, 132, 76)
	_draw_wood_wall(im, 16, 56, 128, 68, Color("#cde3d5"))
	_draw_stone_plinth(im, 15, 120, 130, 12, Color("#6e7a78"))
	_draw_tile_roof(im, 12, 14, 136, 44, Color("#3a6b8c"), Color("#2c475c"))
	_draw_awning(im, 18, 62, 124, 14, Color("#2c68b8"), Color("#f5f8fc"))
	_draw_door(im, 26, 90, 22, 40, Color("#2c5c7a"), true)
	_draw_window(im, 58, 82, 74, 30, true)
	# Iconic spinning red-white-blue barber pole!
	_box_outline(im, 14, 88, 8, 28, Color.WHITE, OUT)
	for py in range(90, 114, 6):
		_rect(im, 15, py, 6, 2, Color("#e03434"))
		_rect(im, 15, py + 3, 6, 2, Color("#2468d9"))
	_circle(im, 18, 87, 3, Color("#d4dbe6"))
	_draw_potted_plant(im, 136, 118, Color("#ff85a2"))
	_save_building("b_barber", im)

	# 10. KIYAFET BUTİĞİ (Modacı Seda)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 12, 56, 136, 76)
	_draw_stucco_wall(im, 14, 56, 132, 68, Color("#f5dbe0"), Color("#d69ead"))
	_draw_stone_plinth(im, 13, 120, 134, 12, Color("#85757a"))
	_draw_tile_roof(im, 10, 12, 140, 46, Color("#964266"), Color("#522238"))
	_draw_awning(im, 16, 62, 128, 15, Color("#d94c7a"), Color("#fff2f5"))
	_draw_door(im, 68, 90, 24, 40, Color("#803854"), true)
	_draw_window(im, 20, 84, 40, 28, true, Color.TRANSPARENT, true)
	_draw_window(im, 100, 84, 40, 28, true, Color.TRANSPARENT, true)
	# Colorful clothing mannequins visible inside display windows!
	_rect(im, 35, 93, 9, 14, Color("#c9382e")); _circle(im, 39, 90, 3, Color("#f2d0b6"))
	_rect(im, 115, 93, 9, 14, Color("#2c68b8")); _circle(im, 119, 90, 3, Color("#f2d0b6"))
	_save_building("b_clothes", im)

	# 11. AYAKKABI DÜKKANI
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 12, 56, 136, 76)
	_draw_stucco_wall(im, 14, 56, 132, 68, Color("#f0dec2"), Color("#c49a68"))
	_draw_stone_plinth(im, 13, 120, 134, 12, Color("#736455"))
	_draw_tile_roof(im, 10, 12, 140, 46, Color("#8c522d"), Color("#4d2a16"))
	_draw_awning(im, 16, 62, 128, 14, Color("#2e7d52"), Color("#f5ebd6"))
	_draw_door(im, 24, 90, 24, 40, Color("#6e4124"), true)
	_draw_window(im, 56, 84, 80, 28, true)
	# Rows of colorful sneakers displayed on glass shelves!
	for sx in range(62, 128, 14):
		_rect(im, sx, 94, 9, 4, Color("#e03c31") if (sx % 28 == 6) else Color("#34b4eb"))
		_rect(im, sx, 103, 9, 4, Color("#f0be28") if (sx % 28 == 6) else Color("#f2f4f8"))
	_draw_potted_plant(im, 138, 118, Color("#ffe066"))
	_save_building("b_shoes", im)

	# 12. MOBİLYA MAĞAZASI
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 56, 140, 76)
	_draw_wood_wall(im, 12, 56, 136, 68, Color("#b8824c"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#6e655c"))
	_draw_tile_roof(im, 8, 12, 144, 46, Color("#526b4a"), Color("#382315"))
	_draw_door(im, 20, 90, 24, 40, Color("#5e361c"), true)
	_box_outline(im, 52, 74, 88, 42, Color("#4a2d18"), OUT)
	_rect(im, 54, 76, 84, 38, Color("#ffe6b3"))
	# Cozy sofa & floor lamp visible inside showroom glass!
	_box_outline(im, 64, 94, 44, 16, Color("#a83c32"), OUT)
	_rect(im, 68, 97, 36, 7, Color("#c95448"))
	_rect(im, 120, 88, 3, 22, Color("#5c3a21")); _box_outline(im, 115, 81, 13, 8, Color("#fff0a8"), OUT)
	_save_building("b_furniture", im)

	# 13. BEYAZ EŞYA MAĞAZASI
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 54, 140, 78)
	_draw_stucco_wall(im, 12, 54, 136, 70, Color("#e8edf5"), Color("#8d9db5"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#495569"))
	_draw_flat_modern_roof(im, 10, 16, 140, 40, Color("#4a5c75"), Color("#263b5c"), Color("#42b8e8"))
	_draw_door(im, 20, 90, 24, 40, Color("#2c4c7a"), true)
	_box_outline(im, 52, 74, 88, 42, Color("#263b5c"), OUT)
	_rect(im, 54, 76, 84, 38, Color("#d4e9f7"))
	# Fridge & Oven silhouettes in showroom!
	_box_outline(im, 62, 82, 20, 30, Color("#f2f5fa"), OUT); _rect(im, 64, 94, 16, 1, Color("#8894a6"))
	_box_outline(im, 88, 92, 22, 20, Color("#3a414d"), OUT); _rect(im, 92, 97, 14, 10, Color("#f09838"))
	_box_outline(im, 116, 94, 16, 18, Color("#c9382c"), OUT)
	_save_building("b_appliances", im)

	# 14. PARÇACI TARIK (Yedek Parça)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 56, 140, 76)
	_draw_brick_wall(im, 12, 56, 136, 68, Color("#d6c2a5"), Color("#a38f74"))
	_draw_stone_plinth(im, 11, 120, 138, 12, Color("#5c5a57"))
	_draw_metal_roof(im, 8, 12, 144, 46, Color("#d96b1f"), true)
	_draw_awning(im, 14, 62, 132, 14, Color("#e07424"), Color("#243652"))
	_draw_door(im, 20, 90, 22, 40, Color("#2b4266"), true)
	_box_outline(im, 50, 82, 86, 30, Color("#243652"), OUT)
	_rect(im, 52, 84, 82, 26, Color("#ffe3a8"))
	# Neatly stocked yellow/red motor oil jugs inside!
	for ox in range(56, 128, 10):
		_box_outline(im, ox, 90, 6, 8, Color("#f0b829") if (ox % 20 == 6) else Color("#d9342b"), OUT)
		_box_outline(im, ox, 100, 6, 8, Color("#3db3d9") if (ox % 20 == 6) else Color("#4a5464"), OUT)
	_draw_oil_drum(im, 138, 116, Color("#e8a825"))
	_save_building("b_parts", im)

	# 15. KOÇPETROL BENZİNLİK
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 8, 56, 144, 76)
	_draw_stucco_wall(im, 14, 58, 132, 66, Color("#f2f4f8"), Color("#c4ccd9"))
	_draw_stone_plinth(im, 13, 120, 134, 12, Color("#565c66"))
	_draw_flat_modern_roof(im, 6, 14, 148, 44, Color("#d9342b"), Color("#b8241d"), Color("#ffd428"))
	_rect(im, 8, 48, 144, 4, Color("#ffffff"))
	_draw_door(im, 68, 90, 24, 40, Color("#2b589c"), true)
	_draw_window(im, 20, 84, 40, 26, true)
	_draw_window(im, 100, 84, 40, 26, true)
	_save_building("b_gas_station", im)

	# 16. MUHTARLIK (Stardew Civic Town Hall with Clock Gable!)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 8, 56, 144, 76)
	_draw_stucco_wall(im, 12, 56, 136, 68, Color("#f2e4c9"), Color("#c9b38c"))
	_draw_stone_plinth(im, 10, 120, 140, 12, Color("#857b6e"))
	_draw_tile_roof(im, 8, 14, 144, 44, Color("#9e4232"), Color("#4f2818"))
	# Central Wooden Clock Tower Gable!
	_box_outline(im, 58, 18, 44, 42, Color("#ede0c2"), OUT)
	_draw_tile_roof(im, 54, 4, 52, 20, Color("#8c3829"), Color("#4f2818"))
	_circle(im, 80, 39, 10, Color("#59331d")); _circle(im, 80, 39, 8, Color("#fff8e3"))
	_rect(im, 80, 33, 1, 6, OUT); _rect(im, 80, 39, 5, 1, OUT) # Clock hands!
	# Classical pillars + double arched oak entrance
	_box_outline(im, 56, 76, 7, 52, Color("#ebe3d3"), OUT)
	_box_outline(im, 97, 76, 7, 52, Color("#ebe3d3"), OUT)
	_draw_door(im, 66, 86, 28, 44, Color("#6b3c1f"), true)
	_draw_window(im, 20, 82, 26, 24, true, Color("#3f6e49"), true)
	_draw_window(im, 114, 82, 26, 24, true, Color("#3f6e49"), true)
	_draw_tr_flag(im, 112, 28)
	_save_building("b_townhall", im)

	# 17. OYUNCU EVİ (Cozy Stardew Valley Farmhouse!)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 10, 58, 140, 74)
	_draw_wood_wall(im, 14, 58, 132, 66, Color("#c9945e"))
	_draw_stone_plinth(im, 12, 120, 136, 12, Color("#7e7468"))
	_draw_tile_roof(im, 8, 12, 144, 48, Color("#bd5732"), Color("#4f2c18"))
	_draw_chimney(im, 116, 6, 15, 26)
	# Cozy wooden porch + shuttered windows with flower boxes!
	_draw_door(im, 68, 90, 24, 40, Color("#6e3d1e"), true)
	_box_outline(im, 58, 82, 44, 6, Color("#7d4c2a"), OUT) # Porch canopy
	_draw_window(im, 24, 82, 26, 22, true, Color("#3b7548"), true)
	_draw_window(im, 110, 82, 26, 22, true, Color("#3b7548"), true)
	_draw_potted_plant(im, 54, 118, Color("#ff6b81"))
	_draw_potted_plant(im, 96, 118, Color("#ffe066"))
	_save_building("b_home", im)

	# 18. EV GARAJI (Dede Mirası Doğan SLX Garajı)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 12, 58, 136, 74)
	_draw_brick_wall(im, 14, 58, 132, 66, Color("#c4a882"), Color("#917859"))
	_draw_stone_plinth(im, 13, 120, 134, 12, Color("#736b61"))
	_draw_tile_roof(im, 10, 14, 140, 46, Color("#a84b31"), Color("#4d2a16"))
	_draw_garage_bay(im, 42, 74, 76, 56, true, Color("#7a5534"))
	_draw_window(im, 18, 84, 18, 18, true)
	_draw_tire_stack(im, 124, 124)
	_save_building("b_garage", im)

	# 19. KASABA EVİ (Cottage)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 12, 58, 136, 74)
	_draw_stucco_wall(im, 14, 58, 132, 66, Color("#f2e6cf"), Color("#b89e78"))
	_draw_stone_plinth(im, 13, 120, 134, 12, Color("#7d7469"))
	_draw_tile_roof(im, 10, 14, 140, 46, Color("#567d5e"), Color("#364d3b"))
	_draw_chimney(im, 28, 10, 13, 22)
	_draw_door(im, 68, 90, 22, 40, Color("#754828"), false)
	_draw_window(im, 24, 82, 24, 22, true, Color("#b84b39"), true)
	_draw_window(im, 110, 82, 24, 22, true, Color("#b84b39"), true)
	_draw_potted_plant(im, 95, 118, Color("#ff85a2"))
	_save_building("b_cottage", im)

	# 20. HURDALIK KULÜBESİ (Hurdacı Rıza)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 14, 58, 132, 74)
	_draw_wood_wall(im, 16, 58, 128, 66, Color("#7d6247"))
	_draw_stone_plinth(im, 15, 120, 130, 12, Color("#544d46"))
	_draw_metal_roof(im, 12, 16, 136, 44, Color("#6e6860"), true)
	_box_outline(im, 116, 8, 6, 20, Color("#4a4540"), OUT) # Stovepipe
	_draw_door(im, 28, 90, 22, 40, Color("#543a24"), false)
	_draw_window(im, 62, 84, 24, 20, true)
	# Scrap hubcaps, tires & barrels stacked outside!
	_draw_tire_stack(im, 104, 124)
	_draw_oil_drum(im, 120, 116, Color("#7a5c36"))
	_circle(im, 96, 122, 5, Color("#9aa4b2")); _circle(im, 96, 122, 2, Color("#49505e"))
	_save_building("b_junk_shack", im)

	# 21. KİRALIK / SATILIK DÜKKAN (Vacant Commercial)
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_draw_ground_shadow(im, 12, 56, 136, 76)
	_draw_brick_wall(im, 14, 56, 132, 68, Color("#c99d7a"), Color("#997356"))
	_draw_stone_plinth(im, 13, 120, 134, 12, Color("#736b63"))
	_draw_tile_roof(im, 10, 14, 140, 44, Color("#6e7582"), Color("#3e434d"))
	_draw_awning(im, 16, 62, 128, 14, Color("#6a7485"), Color("#e8e4dc"))
	_draw_door(im, 68, 90, 24, 40, Color("#5e412c"), true)
	_draw_window(im, 20, 84, 40, 26, false)
	_draw_window(im, 100, 84, 40, 26, false)
	# Red "KİRALIK" paper sign inside left window!
	_box_outline(im, 28, 92, 24, 10, Color("#e03c31"), OUT)
	_rect(im, 31, 96, 18, 2, Color.WHITE)
	_save_building("b_vacant", im)

func _gen_visual_preview_sheet() -> void:
	# Render a quick composite PNG of the new neon underglow under R34 on dark asphalt
	# so we can visually verify zero box frames & smooth glow!
	var out := Image.create(420, 220, false, Image.FORMAT_RGBA8)
	out.fill(Color("#1e222b"))
	for y in range(220):
		for x in range(420):
			var n: float = (_h2(x, y, 5) - 0.5) * 0.04
			if n > 0: out.set_pixel(x, y, Color("#1e222b").lightened(n))
	var sh := Image.load_from_file("res://assets/ui/car_shadow.png")
	var np := Image.load_from_file("res://assets/ui/neon_pool.png")
	var nr := Image.load_from_file("res://assets/ui/neon_rim.png")
	var car := Image.load_from_file("res://assets/sprites/v_tuner_skyline.png")
	if sh and np and nr and car:
		# Left: Purple R34 (like user's reference photo!), Right: Cyan R34
		var pairs := [[110, 110, Color("#b838ff")], [310, 110, Color("#00f0ff")]]
		for pair in pairs:
			var px: int = pair[0]; var py: int = pair[1]; var col: Color = pair[2]
			# 1. Contact shadow
			var sh_s: Image = sh.duplicate(); sh_s.resize(138, 86, Image.INTERPOLATE_BILINEAR)
			out.blend_rect(sh_s, Rect2i(0, 0, 138, 86), Vector2i(px - 69, py - 43))
			# 2. Saturated alpha floor spill
			var np_s: Image = np.duplicate(); np_s.resize(176, 112, Image.INTERPOLATE_BILINEAR)
			for yy in range(112):
				for xx in range(176):
					var ga: float = np_s.get_pixel(xx, yy).a
					if ga > 0.005:
						var dst: Color = out.get_pixel(px - 88 + xx, py - 56 + yy)
						var c := Color(col.r, col.g, col.b, ga * 0.62)
						out.set_pixel(px - 88 + xx, py - 56 + yy, dst.blend(c))
			# 3. Tight additive inner tube rim bloom
			var nr_s: Image = nr.duplicate(); nr_s.resize(154, 96, Image.INTERPOLATE_BILINEAR)
			for yy in range(96):
				for xx in range(154):
					var ga: float = nr_s.get_pixel(xx, yy).a
					if ga > 0.005:
						var dst: Color = out.get_pixel(px - 77 + xx, py - 48 + yy)
						var boost := col.lightened(0.25)
						out.set_pixel(px - 77 + xx, py - 48 + yy, Color(minf(1.0, dst.r + boost.r * ga * 0.55), minf(1.0, dst.g + boost.g * ga * 0.55), minf(1.0, dst.b + boost.b * ga * 0.55), 1.0))
			# 4. Car sprite cleanly on top!
			var c_s: Image = car.duplicate(); c_s.resize(136, 80, Image.INTERPOLATE_NEAREST)
			out.blend_rect(c_s, Rect2i(0, 0, 136, 80), Vector2i(px - 68, py - 40))
	out.save_png("res://assets/ui/preview_neon_test.png")
