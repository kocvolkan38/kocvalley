@tool
extends SceneTree
## Generates:
## 1) True 8-Direction 3D Isometric Vehicle Spritesheets (1024x96 = 8 frames of 128x96)
##    for ALL 20 KocValley vehicles (dir 0..7 = E, SE, S, SW, W, NW, N, NE in world angles!)
## 2) Hand-crafted 16-bit Pixel-Art 9-Slice UI Panels + 20 Crisp Pixel Icons in res://assets/ui/
## Run: Godot --headless --path ./godot --script res://tools/generate_iso_8dir_and_ui.gd

const SPR_DIR := "res://assets/sprites/"
const UI_DIR := "res://assets/ui/"
const OUTLINE := Color("#231712")
const SHADOW_COL := Color(0.08, 0.05, 0.04, 0.34)

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(UI_DIR))
	print("[Iso8Dir+UI] Generating 8-direction isometric vehicles (20 x 8 angles = 160 views)...")
	_gen_all_8dir_vehicles()
	print("[Iso8Dir+UI] Generating hand-crafted 9-slice UI panels & 20 crisp pixel icons...")
	_gen_ui_panels()
	_gen_ui_icons()
	print("[Iso8Dir+UI] All done!")
	quit()

# ---------------------------------------------------------------------------
# PIXEL & 3D-ROTATED ISOMETRIC RENDERING PRIMITIVES
# ---------------------------------------------------------------------------
func _new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height(): return
	if c.a >= 0.99:
		img.set_pixel(x, y, c)
	elif c.a > 0.01:
		var bg: Color = img.get_pixel(x, y)
		var out_a: float = c.a + bg.a * (1.0 - c.a)
		if out_a > 0.001:
			img.set_pixel(x, y, Color(
				(c.r * c.a + bg.r * bg.a * (1.0 - c.a)) / out_a,
				(c.g * c.a + bg.g * bg.a * (1.0 - c.a)) / out_a,
				(c.b * c.a + bg.b * bg.a * (1.0 - c.a)) / out_a,
				out_a
			))

func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_px(img, xx, yy, c)

func _line(img: Image, p0: Vector2, p1: Vector2, c: Color) -> void:
	var x0: int = int(round(p0.x)); var y0: int = int(round(p0.y))
	var x1: int = int(round(p1.x)); var y1: int = int(round(p1.y))
	var dx: int = absi(x1 - x0); var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1; var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		_px(img, x0, y0, c)
		if x0 == x1 and y0 == y1: break
		var e2: int = 2 * err
		if e2 >= dy: err += dy; x0 += sx
		if e2 <= dx: err += dx; y0 += sy

func _fill_poly(img: Image, pts: Array, col: Color, tex: String = "flat", oc: Color = Color(0, 0, 0, 0)) -> void:
	var min_y: int = 99999; var max_y: int = -99999
	for p in pts:
		min_y = mini(min_y, int(floor(p.y)))
		max_y = maxi(max_y, int(ceil(p.y)))
	min_y = maxi(0, min_y); max_y = mini(img.get_height() - 1, max_y)
	var n: int = pts.size()
	for y in range(min_y, max_y + 1):
		var xs: Array[float] = []
		var fy: float = float(y) + 0.5
		for i in range(n):
			var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % n]
			if (a.y <= fy and b.y > fy) or (b.y <= fy and a.y > fy):
				xs.append(a.x + ((fy - a.y) / (b.y - a.y)) * (b.x - a.x))
		xs.sort()
		var idx: int = 0
		while idx + 1 < xs.size():
			var x0: int = maxi(0, int(ceil(xs[idx] - 0.5)))
			var x1: int = mini(img.get_width() - 1, int(floor(xs[idx + 1] - 0.5)))
			for x in range(x0, x1 + 1):
				var cc: Color = col
				if tex == "glass" and ((x + y) % 8 <= 1):
					cc = col.lightened(0.30)
				elif tex == "metal" and ((x - y) % 10 == 0):
					cc = col.lightened(0.14)
				elif tex == "checker" and (((x / 3) + (y / 3)) % 2 == 0):
					cc = Color("#181c22")
				_px(img, x, y, cc)
			idx += 2
	if oc.a > 0.01:
		for i in range(n):
			_line(img, pts[i], pts[(i + 1) % n], oc)

func _fill_circle(img: Image, cx: float, cy: float, r: float, col: Color, outline: bool = false) -> void:
	for y in range(int(floor(cy - r - 1)), int(ceil(cy + r + 1)) + 1):
		for x in range(int(floor(cx - r - 1)), int(ceil(cx + r + 1)) + 1):
			var d: float = Vector2(float(x) - cx, float(y) - cy).length()
			if d <= r:
				_px(img, x, y, OUTLINE if (outline and d > r - 1.2) else col)

# 3D Local -> World Rotated -> 2:1 Isometric Screen projection!
func _rot3(lx: float, ly: float, lz: float, yaw: float) -> Vector3:
	var c: float = cos(yaw); var s: float = sin(yaw)
	return Vector3(lx * c - ly * s, lx * s + ly * c, lz)

func _proj3(p: Vector3, cx: float, cy: float) -> Vector2:
	return Vector2(cx + (p.x - p.y), cy + (p.x + p.y) * 0.5 - p.z)

## Queue a 3D quad face (with backface culling via isometric camera ray (-1,-1,+0.85) and painter depth)
func _push_quad(faces: Array, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, base_col: Color, tex: String, cx: float, cy: float, z_bias: float = 0.0, force_draw: bool = false, oc: Color = OUTLINE) -> void:
	var n: Vector3 = (p1 - p0).cross(p2 - p0).normalized()
	var view_dir := Vector3(1.0, 1.0, 0.95).normalized()
	var facing: float = n.dot(view_dir)
	if not force_draw and facing <= 0.01:
		return
	var light_dir := Vector3(-0.35, 0.45, 0.85).normalized()
	var ndl: float = n.dot(light_dir)
	var shaded: Color = base_col.lightened(ndl * 0.24) if ndl > 0.0 else base_col.darkened(-ndl * 0.26)
	var center: Vector3 = (p0 + p1 + p2 + p3) * 0.25
	var depth: float = (center.x + center.y) * 0.5 + center.z * 0.45 + z_bias
	faces.append({
		"depth": depth,
		"pts": [_proj3(p0, cx, cy), _proj3(p1, cx, cy), _proj3(p2, cx, cy), _proj3(p3, cx, cy)],
		"col": shaded, "tex": tex, "oc": oc
	})

func _push_box(faces: Array, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, yaw: float, col: Color, tex: String, cx: float, cy: float, z_bias: float = 0.0) -> void:
	var b00 := _rot3(x0, y0, z0, yaw); var b10 := _rot3(x1, y0, z0, yaw)
	var b11 := _rot3(x1, y1, z0, yaw); var b01 := _rot3(x0, y1, z0, yaw)
	var t00 := _rot3(x0, y0, z1, yaw); var t10 := _rot3(x1, y0, z1, yaw)
	var t11 := _rot3(x1, y1, z1, yaw); var t01 := _rot3(x0, y1, z1, yaw)
	# All 5 faces strictly outward CCW normals (+Z, +X, -X, +Y, -Y)!
	_push_quad(faces, t00, t10, t11, t01, col.lightened(0.08), tex, cx, cy, z_bias)
	_push_quad(faces, t10, b10, b11, t11, col, tex, cx, cy, z_bias)
	_push_quad(faces, t01, b01, b00, t00, col.darkened(0.05), tex, cx, cy, z_bias)
	_push_quad(faces, t11, b11, b01, t01, col, tex, cx, cy, z_bias)
	_push_quad(faces, t00, b00, b10, t10, col, tex, cx, cy, z_bias)

# ---------------------------------------------------------------------------
# 1. ALL 20 VEHICLES x 8 TRUE 3D ISOMETRIC ANGLES (1024x96 SPRITESHEETS)
# ---------------------------------------------------------------------------
func _gen_all_8dir_vehicles() -> void:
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
		var sheet := _new_img(128 * 8, 96)
		for dir_idx in range(8):
			var yaw: float = float(dir_idx) * (PI * 0.25)
			var frame := _render_car_angle(sp, yaw)
			sheet.blit_rect(frame, Rect2i(0, 0, 128, 96), Vector2i(dir_idx * 128, 0))
		sheet.save_png(SPR_DIR + str(sp["id"]) + ".png")

func _render_car_angle(sp: Dictionary, yaw: float) -> Image:
	var img := _new_img(128, 96)
	var cx: float = 64.0; var cy: float = 60.0
	var body_c := Color(sp["body"])
	var acc_c := Color(sp["accent"])
	var vtype: String = sp["type"]

	# Grounded rotated shadow
	var sh_l: float = 14.0 if vtype == "scooter" else 27.0
	var sh_w: float = 6.5 if vtype == "scooter" else 14.0
	_fill_poly(img, [
		_proj3(_rot3(-sh_l, -sh_w, 0.0, yaw), cx, cy),
		_proj3(_rot3(sh_l, -sh_w, 0.0, yaw), cx, cy),
		_proj3(_rot3(sh_l, sh_w, 0.0, yaw), cx, cy),
		_proj3(_rot3(-sh_l, sh_w, 0.0, yaw), cx, cy),
	], SHADOW_COL)

	var faces: Array = []

	if vtype == "scooter":
		# Wheels
		for wx in [-9.0, 9.0]:
			var wp: Vector3 = _rot3(wx, 0.0, 4.5, yaw)
			faces.append({"depth": (wp.x + wp.y) * 0.5 - 2.0, "type": "wheel", "pos": _proj3(wp, cx, cy), "r": 5.0, "rim": Color("#c8ced6")})
		_push_box(faces, -11.0, 11.0, -4.0, 4.0, 4.0, 11.5, yaw, body_c, "metal", cx, cy)
		_push_box(faces, -10.0, 1.0, -3.5, 3.5, 11.5, 15.5, yaw, Color("#8a562c"), "flat", cx, cy, 2.0)
		_push_box(faces, 6.5, 11.5, -3.5, 3.5, 11.5, 22.0, yaw, body_c, "metal", cx, cy, 3.0)
		# Headlight (+X) & Taillight (-X)
		_push_quad(faces, _rot3(11.7, -2.2, 20.0, yaw), _rot3(11.7, -2.2, 15.5, yaw), _rot3(11.7, 2.2, 15.5, yaw), _rot3(11.7, 2.2, 20.0, yaw), Color("#fff6b0"), "glass", cx, cy, 4.0)
		_push_quad(faces, _rot3(-11.2, 2.2, 11.0, yaw), _rot3(-11.2, 2.2, 8.0, yaw), _rot3(-11.2, -2.2, 8.0, yaw), _rot3(-11.2, -2.2, 11.0, yaw), Color("#ff2828"), "flat", cx, cy, 4.0)
		_draw_sorted_faces(img, faces)
		return img

	# Vehicle proportions
	var len_x: float = 24.0; var wid_y: float = 12.0; var low_z: float = 11.5
	var cab_x0: float = -13.0; var cab_x1: float = 7.0; var cab_z: float = 21.0
	match vtype:
		"peugeot206", "hatch_tuner", "hatch":
			len_x = 21.5; wid_y = 11.8; low_z = 11.5; cab_x0 = -19.5; cab_x1 = 5.5; cab_z = 21.5
		"suv":
			len_x = 25.0; wid_y = 13.0; low_z = 14.0; cab_x0 = -22.5; cab_x1 = 7.0; cab_z = 26.5
		"van":
			len_x = 26.5; wid_y = 13.0; low_z = 14.5; cab_x0 = -25.0; cab_x1 = 17.5; cab_z = 28.5
		"pickup":
			len_x = 26.0; wid_y = 12.5; low_z = 12.5; cab_x0 = -4.0; cab_x1 = 9.5; cab_z = 24.5
		"supra", "rx7", "s15":
			len_x = 25.0; wid_y = 12.5; low_z = 10.0; cab_x0 = -14.5; cab_x1 = 4.0; cab_z = 19.0
		"skyline", "evo", "e36":
			len_x = 25.0; wid_y = 12.5; low_z = 11.0; cab_x0 = -13.5; cab_x1 = 6.0; cab_z = 20.5

	# 4 Wheels
	var rim_c: Color = Color("#d8dde4") if vtype != "dogan_scrap" else Color("#7a6250")
	for wx in [-len_x + 7.5, len_x - 7.5]:
		for wy in [-wid_y - 0.5, wid_y + 0.5]:
			var wp: Vector3 = _rot3(wx, wy, 4.2, yaw)
			faces.append({"depth": (wp.x + wp.y) * 0.5 - 1.0, "type": "wheel", "pos": _proj3(wp, cx, cy), "r": 5.2, "rim": rim_c})

	# Main chassis lower body
	_push_box(faces, -len_x, len_x, -wid_y, wid_y, 3.0, low_z, yaw, body_c, "metal", cx, cy, 0.0)

	# Pickup open bed
	if vtype == "pickup":
		_push_quad(faces, _rot3(-len_x + 2, -wid_y + 2, low_z + 0.3, yaw), _rot3(-4.5, -wid_y + 2, low_z + 0.3, yaw),
			_rot3(-4.5, wid_y - 2, low_z + 0.3, yaw), _rot3(-len_x + 2, wid_y - 2, low_z + 0.3, yaw), Color("#38322e"), "flat", cx, cy, 2.0)

	# Optional carbon/primed hood
	if sp["hood"] != "":
		var hc := Color(sp["hood"])
		_push_quad(faces, _rot3(cab_x1 + 1.5, -wid_y + 1.8, low_z + 0.3, yaw), _rot3(len_x - 1.5, -wid_y + 1.8, low_z + 0.3, yaw),
			_rot3(len_x - 1.5, wid_y - 1.8, low_z + 0.3, yaw), _rot3(cab_x1 + 1.5, wid_y - 1.8, low_z + 0.3, yaw), hc, "metal", cx, cy, 2.0)

	# Tapered 3D Cabin (Windshield + Side Windows + Rear Glass + Roof!)
	var tw: float = wid_y - 2.4
	var b00 := _rot3(cab_x0 - 1.0, -wid_y + 0.8, low_z, yaw)
	var b10 := _rot3(cab_x1 + 3.0, -wid_y + 0.8, low_z, yaw)
	var b11 := _rot3(cab_x1 + 3.0, wid_y - 0.8, low_z, yaw)
	var b01 := _rot3(cab_x0 - 1.0, wid_y - 0.8, low_z, yaw)
	var r00 := _rot3(cab_x0 + 2.0, -tw, cab_z, yaw)
	var r10 := _rot3(cab_x1 - 2.5, -tw, cab_z, yaw)
	var r11 := _rot3(cab_x1 - 2.5, tw, cab_z, yaw)
	var r01 := _rot3(cab_x0 + 2.0, tw, cab_z, yaw)
	var glass_c := Color("#4e88b0") if vtype != "dogan_scrap" else Color("#5e6a70")

	_push_quad(faces, r10, b10, b11, r11, glass_c.lightened(0.12), "glass", cx, cy, 5.0) # Front windshield (+X)
	_push_quad(faces, r01, b01, b00, r00, glass_c.darkened(0.12), "glass", cx, cy, 5.0)  # Rear window (-X)
	_push_quad(faces, r11, b11, b01, r01, glass_c, "glass", cx, cy, 5.0)                 # Right side window (+Y)
	_push_quad(faces, r00, b00, b10, r10, glass_c, "glass", cx, cy, 5.0)                 # Left side window (-Y)
	_push_quad(faces, r00, r10, r11, r01, body_c.lightened(0.14), "metal", cx, cy, 6.0)  # Roof (+Z)

	# Taxi roof sign + side checkers
	if vtype == "taxi":
		_push_box(faces, -3.5, 3.5, -4.0, 4.0, cab_z, cab_z + 3.8, yaw, Color("#ffe868"), "flat", cx, cy, 8.0)
		_push_quad(faces, _rot3(len_x - 3, wid_y + 0.3, 8.8, yaw), _rot3(len_x - 3, wid_y + 0.3, 6.2, yaw), _rot3(-len_x + 3, wid_y + 0.3, 6.2, yaw), _rot3(-len_x + 3, wid_y + 0.3, 8.8, yaw), Color("#f2c828"), "checker", cx, cy, 2.5, false, Color(0, 0, 0, 0))
		_push_quad(faces, _rot3(-len_x + 3, -wid_y - 0.3, 8.8, yaw), _rot3(-len_x + 3, -wid_y - 0.3, 6.2, yaw), _rot3(len_x - 3, -wid_y - 0.3, 6.2, yaw), _rot3(len_x - 3, -wid_y - 0.3, 8.8, yaw), Color("#f2c828"), "checker", cx, cy, 2.5, false, Color(0, 0, 0, 0))

	# Front Grille & Headlights (+X face)
	var fx: float = len_x + 0.35
	_push_quad(faces, _rot3(fx, -wid_y + 2.0, low_z - 2.5, yaw), _rot3(fx, -wid_y + 2.0, 4.2, yaw), _rot3(fx, wid_y - 2.0, 4.2, yaw), _rot3(fx, wid_y - 2.0, low_z - 2.5, yaw), acc_c, "flat", cx, cy, 2.5, false, Color(0, 0, 0, 0))
	if vtype == "skyline" or vtype == "evo":
		_push_quad(faces, _rot3(fx + 0.1, -6.0, 7.2, yaw), _rot3(fx + 0.1, -6.0, 4.2, yaw), _rot3(fx + 0.1, 6.0, 4.2, yaw), _rot3(fx + 0.1, 6.0, 7.2, yaw), Color("#cdd6e0"), "flat", cx, cy, 3.0)
	elif vtype == "e36":
		_push_quad(faces, _rot3(fx + 0.1, -4.0, 9.0, yaw), _rot3(fx + 0.1, -4.0, 5.5, yaw), _rot3(fx + 0.1, -0.5, 5.5, yaw), _rot3(fx + 0.1, -0.5, 9.0, yaw), Color("#181c22"), "flat", cx, cy, 3.0, false, Color("#e4e8ee"))
		_push_quad(faces, _rot3(fx + 0.1, 0.5, 9.0, yaw), _rot3(fx + 0.1, 0.5, 5.5, yaw), _rot3(fx + 0.1, 4.0, 5.5, yaw), _rot3(fx + 0.1, 4.0, 9.0, yaw), Color("#181c22"), "flat", cx, cy, 3.0, false, Color("#e4e8ee"))
	# Left & Right Headlights (+X)
	_push_quad(faces, _rot3(fx + 0.2, -wid_y + 1.2, low_z - 1.2, yaw), _rot3(fx + 0.2, -wid_y + 1.2, 6.2, yaw), _rot3(fx + 0.2, -wid_y + 5.6, 6.2, yaw), _rot3(fx + 0.2, -wid_y + 5.6, low_z - 1.2, yaw), Color("#fff6b0"), "glass", cx, cy, 3.2)
	_push_quad(faces, _rot3(fx + 0.2, wid_y - 5.6, low_z - 1.2, yaw), _rot3(fx + 0.2, wid_y - 5.6, 6.2, yaw), _rot3(fx + 0.2, wid_y - 1.2, 6.2, yaw), _rot3(fx + 0.2, wid_y - 1.2, low_z - 1.2, yaw), Color("#fff6b0"), "glass", cx, cy, 3.2)

	# Rear Taillights & License Plate (-X face)
	var rx: float = -len_x - 0.35
	_push_quad(faces, _rot3(rx, 4.2, 7.6, yaw), _rot3(rx, 4.2, 4.6, yaw), _rot3(rx, -4.2, 4.6, yaw), _rot3(rx, -4.2, 7.6, yaw), Color("#f2efe6"), "flat", cx, cy, 2.8)
	_push_quad(faces, _rot3(rx - 0.1, wid_y - 1.2, low_z - 1.5, yaw), _rot3(rx - 0.1, wid_y - 1.2, 6.4, yaw), _rot3(rx - 0.1, wid_y - 5.8, 6.4, yaw), _rot3(rx - 0.1, wid_y - 5.8, low_z - 1.5, yaw), Color("#e82424"), "flat", cx, cy, 3.2)
	_push_quad(faces, _rot3(rx - 0.1, -wid_y + 5.8, low_z - 1.5, yaw), _rot3(rx - 0.1, -wid_y + 5.8, 6.4, yaw), _rot3(rx - 0.1, -wid_y + 1.2, 6.4, yaw), _rot3(rx - 0.1, -wid_y + 1.2, low_z - 1.5, yaw), Color("#e82424"), "flat", cx, cy, 3.2)

	# Rear Spoiler / Lip Wing
	if bool(sp["wing"]):
		if vtype in ["peugeot206", "hatch_tuner"]:
			_push_box(faces, cab_x0 - 1.0, cab_x0 + 3.8, -tw - 0.5, tw + 0.5, cab_z - 0.4, cab_z + 1.8, yaw, body_c, "metal", cx, cy, 5.5)
		else:
			var wc: Color = Color("#242830") if vtype in ["skyline", "rx7", "s15"] else body_c
			_push_box(faces, -len_x - 0.8, -len_x + 3.5, -wid_y + 1.0, wid_y - 1.0, low_z + 4.5, low_z + 6.8, yaw, wc, "metal", cx, cy, 6.0)

	_draw_sorted_faces(img, faces)
	return img

func _draw_sorted_faces(img: Image, faces: Array) -> void:
	faces.sort_custom(func(a, b): return float(a["depth"]) < float(b["depth"]))
	for f in faces:
		if f.get("type", "") == "wheel":
			var wp: Vector2 = f["pos"]
			_fill_circle(img, wp.x, wp.y, float(f["r"]), Color("#1d2026"), true)
			_fill_circle(img, wp.x, wp.y, float(f["r"]) * 0.48, f["rim"], false)
		else:
			_fill_poly(img, f["pts"], f["col"], f["tex"], f["oc"])

# ---------------------------------------------------------------------------
# 2. HAND-CRAFTED 9-SLICE PIXEL-ART UI PANELS (48x48, 12px border margin)
# ---------------------------------------------------------------------------
func _make_9slice(bg: Color, border_dark: Color, border_mid: Color, border_hi: Color, rivets: Color, inner_bevel: bool = true) -> Image:
	var img := _new_img(48, 48)
	# Outer warm dark outline (rounded 2px corners)
	_rect(img, 2, 0, 44, 48, border_dark)
	_rect(img, 0, 2, 48, 44, border_dark)
	_rect(img, 1, 1, 46, 46, border_dark)
	# Wood / metallic mid frame
	_rect(img, 2, 2, 44, 44, border_mid)
	# Top & left frame highlight bevel
	_rect(img, 3, 2, 42, 2, border_hi)
	_rect(img, 2, 3, 2, 42, border_hi)
	# Bottom & right frame shadow bevel
	_rect(img, 3, 44, 42, 2, border_mid.darkened(0.28))
	_rect(img, 44, 3, 2, 42, border_mid.darkened(0.28))
	# Inner border line
	_rect(img, 6, 6, 36, 36, border_dark)
	# Inner fill
	_rect(img, 7, 7, 34, 34, bg)
	if inner_bevel:
		_rect(img, 7, 7, 34, 2, bg.lightened(0.10))
		_rect(img, 7, 7, 2, 34, bg.lightened(0.08))
		_rect(img, 7, 39, 34, 2, bg.darkened(0.10))
		_rect(img, 39, 7, 2, 34, bg.darkened(0.08))
	# Subtle pixel grain on parchment/panel
	for y in range(8, 40, 4):
		for x in range(8, 40, 6):
			if ((x + y) % 10) == 0:
				_px(img, x, y, bg.darkened(0.05))
	# Decorative brass corner rivets!
	if rivets.a > 0.05:
		for rc in [Vector2i(4, 4), Vector2i(42, 4), Vector2i(4, 42), Vector2i(42, 42)]:
			_rect(img, rc.x, rc.y, 2, 2, rivets)
			_px(img, rc.x, rc.y, rivets.lightened(0.35))
	return img

func _gen_ui_panels() -> void:
	# Warm Stardew Parchment in Carved Oak Wood Frame (gold rivets)
	_make_9slice(Color("#f6e7c9"), Color("#2c180c"), Color("#8c552b"), Color("#b87b46"), Color("#f2c852")).save_png(UI_DIR + "panel_parchment.png")
	# Warm Card / Recessed Parchment Inset
	_make_9slice(Color("#ebd7b0"), Color("#4a2c16"), Color("#a67140"), Color("#c8935c"), Color(0, 0, 0, 0)).save_png(UI_DIR + "panel_inset.png")
	# Dark Carved Oak Header Banner
	_make_9slice(Color("#5c331a"), Color("#241208"), Color("#8a542c"), Color("#b87a46"), Color("#f5cf60")).save_png(UI_DIR + "panel_header.png")
	# Midnight Underground Tuner Panel (Dark Slate + Cyan Neon Bevel!)
	_make_9slice(Color("#121724"), Color("#080a10"), Color("#26354d"), Color("#38d8f0"), Color("#38f4ff")).save_png(UI_DIR + "panel_tuner.png")
	# Wooden Hotbar Dock
	_make_9slice(Color("#472916"), Color("#1f1008"), Color("#7d4c27"), Color("#ad7240"), Color("#f2c852")).save_png(UI_DIR + "panel_dock.png")
	# Buttons: Warm Wood, Hover Gold, Pressed Deep, Green Primary, Red Danger
	_make_9slice(Color("#e8c88c"), Color("#2c180c"), Color("#9a6234"), Color("#c88d52"), Color(0, 0, 0, 0)).save_png(UI_DIR + "btn_normal.png")
	_make_9slice(Color("#f7dd9e"), Color("#381e0e"), Color("#ba7b3c"), Color("#e8ae62"), Color("#fff0a8")).save_png(UI_DIR + "btn_hover.png")
	_make_9slice(Color("#c49d5e"), Color("#2c180c"), Color("#6e4320"), Color("#8a582e"), Color(0, 0, 0, 0)).save_png(UI_DIR + "btn_pressed.png")
	_make_9slice(Color("#3d9448"), Color("#163b1c"), Color("#2d7536"), Color("#62c46c"), Color("#d4f7b8")).save_png(UI_DIR + "btn_green.png")
	_make_9slice(Color("#c83e32"), Color("#4a120e"), Color("#982a20"), Color("#e86658"), Color("#ffd4c8")).save_png(UI_DIR + "btn_red.png")

# ---------------------------------------------------------------------------
# 3. 20 CRISP 24x24 PIXEL-ART UI ICONS (ZERO BLURRY OS EMOJIS!)
# ---------------------------------------------------------------------------
func _gen_ui_icons() -> void:
	# Coin (TL)
	var ic := _new_img(24, 24)
	_fill_circle(ic, 12, 12, 9.5, Color("#f2be32"), true)
	_fill_circle(ic, 12, 12, 6.5, Color("#ffe066"), false)
	_rect(ic, 10, 8, 4, 8, Color("#c48814"))
	_rect(ic, 9, 10, 6, 2, Color("#c48814"))
	ic.save_png(UI_DIR + "ic_coin.png")

	# Clock
	ic = _new_img(24, 24)
	_fill_circle(ic, 12, 12, 9.5, Color("#d4a45a"), true)
	_fill_circle(ic, 12, 12, 7.2, Color("#fff8e6"), false)
	_line(ic, Vector2(12, 12), Vector2(12, 7), OUTLINE)
	_line(ic, Vector2(12, 12), Vector2(16, 12), Color("#c43428"))
	ic.save_png(UI_DIR + "ic_clock.png")

	# Star (Level)
	ic = _new_img(24, 24)
	_fill_poly(ic, [Vector2(12, 2), Vector2(15, 9), Vector2(22, 9), Vector2(16, 14), Vector2(18, 21), Vector2(12, 17), Vector2(6, 21), Vector2(8, 14), Vector2(2, 9), Vector2(9, 9)], Color("#ffd438"), "flat", OUTLINE)
	ic.save_png(UI_DIR + "ic_star.png")

	# Energy Bolt
	ic = _new_img(24, 24)
	_fill_poly(ic, [Vector2(14, 2), Vector2(5, 13), Vector2(11, 13), Vector2(9, 22), Vector2(19, 10), Vector2(13, 10)], Color("#4ae064"), "flat", OUTLINE)
	ic.save_png(UI_DIR + "ic_energy.png")

	# Hunger (Warm Soup / Apple)
	ic = _new_img(24, 24)
	_fill_circle(ic, 12, 14, 7.5, Color("#e86c2c"), true)
	_fill_circle(ic, 9.5, 11.5, 2.2, Color("#ffa868"), false)
	_rect(ic, 11, 4, 2, 4, Color("#6e4422"))
	_rect(ic, 13, 4, 4, 2, Color("#4ea83c"))
	ic.save_png(UI_DIR + "ic_hunger.png")

	# Fuel Can
	ic = _new_img(24, 24)
	_rect(ic, 5, 6, 14, 15, Color("#d43428"))
	_rect(ic, 4, 6, 1, 15, OUTLINE); _rect(ic, 19, 6, 1, 15, OUTLINE); _rect(ic, 5, 5, 14, 1, OUTLINE); _rect(ic, 5, 21, 14, 1, OUTLINE)
	_rect(ic, 8, 3, 6, 3, Color("#d43428"))
	_rect(ic, 8, 10, 8, 6, Color("#ffd438"))
	ic.save_png(UI_DIR + "ic_fuel.png")

	# Location Pin
	ic = _new_img(24, 24)
	_fill_poly(ic, [Vector2(12, 22), Vector2(5, 11), Vector2(7, 4), Vector2(17, 4), Vector2(19, 11)], Color("#e03c32"), "flat", OUTLINE)
	_fill_circle(ic, 12, 10, 3.2, Color("#fff5e6"), false)
	ic.save_png(UI_DIR + "ic_pin.png")

	# Smartphone
	ic = _new_img(24, 24)
	_rect(ic, 6, 2, 12, 20, OUTLINE)
	_rect(ic, 7, 3, 10, 18, Color("#3a4252"))
	_rect(ic, 8, 5, 8, 13, Color("#48c6f4"))
	_rect(ic, 10, 19, 4, 1, Color("#c8d0dc"))
	ic.save_png(UI_DIR + "ic_phone.png")

	# World Map
	ic = _new_img(24, 24)
	_fill_poly(ic, [Vector2(2, 5), Vector2(8, 3), Vector2(16, 6), Vector2(22, 4), Vector2(22, 19), Vector2(16, 21), Vector2(8, 18), Vector2(2, 20)], Color("#f2dfa8"), "flat", OUTLINE)
	_line(ic, Vector2(8, 4), Vector2(8, 18), Color("#a8864c"))
	_line(ic, Vector2(16, 6), Vector2(16, 20), Color("#a8864c"))
	_fill_circle(ic, 12, 11, 2.5, Color("#d43428"), false)
	ic.save_png(UI_DIR + "ic_map.png")

	# Backpack / Bag
	ic = _new_img(24, 24)
	_rect(ic, 5, 6, 14, 15, Color("#9c5a2c"))
	_rect(ic, 4, 7, 16, 13, OUTLINE)
	_rect(ic, 5, 7, 14, 13, Color("#a86434"))
	_rect(ic, 7, 4, 10, 3, Color("#78421c"))
	_rect(ic, 7, 12, 10, 6, Color("#7e4620"))
	_rect(ic, 11, 11, 2, 3, Color("#f2c844"))
	ic.save_png(UI_DIR + "ic_bag.png")

	# Car Key / Vehicle
	ic = _new_img(24, 24)
	_fill_poly(ic, [Vector2(3, 14), Vector2(6, 9), Vector2(16, 9), Vector2(21, 13), Vector2(21, 17), Vector2(3, 17)], Color("#3478d8"), "flat", OUTLINE)
	_fill_circle(ic, 7, 17, 2.8, Color("#242830"), true)
	_fill_circle(ic, 17, 17, 2.8, Color("#242830"), true)
	_rect(ic, 8, 10, 6, 3, Color("#9ee0fc"))
	ic.save_png(UI_DIR + "ic_car.png")

	# Wrench (Arrange Mode)
	ic = _new_img(24, 24)
	_line(ic, Vector2(5, 19), Vector2(16, 8), OUTLINE)
	_line(ic, Vector2(6, 18), Vector2(16, 8), Color("#c4ccd6"))
	_line(ic, Vector2(7, 19), Vector2(17, 9), Color("#9aa2ac"))
	_fill_circle(ic, 17, 7, 4.2, Color("#c4ccd6"), true)
	_fill_circle(ic, 18.5, 5.5, 2.0, Color(0, 0, 0, 0), false)
	ic.save_png(UI_DIR + "ic_wrench.png")

	# Gamepad (Touch Controls)
	ic = _new_img(24, 24)
	_rect(ic, 3, 8, 18, 10, OUTLINE)
	_rect(ic, 4, 9, 16, 8, Color("#4a5464"))
	_rect(ic, 6, 12, 4, 2, Color("#e8eef4")); _rect(ic, 7, 11, 2, 4, Color("#e8eef4"))
	_fill_circle(ic, 16, 12, 1.5, Color("#ff5252"), false)
	_fill_circle(ic, 18, 14, 1.5, Color("#4ae064"), false)
	ic.save_png(UI_DIR + "ic_gamepad.png")

	# Quest Target
	ic = _new_img(24, 24)
	_fill_circle(ic, 12, 12, 9.0, Color("#e03c32"), true)
	_fill_circle(ic, 12, 12, 5.5, Color("#fff8e8"), false)
	_fill_circle(ic, 12, 12, 2.5, Color("#e03c32"), false)
	ic.save_png(UI_DIR + "ic_quest.png")

	# Seasons (Spring, Summer, Autumn, Winter)
	for s_info in [["ic_spring", "#ff9ec4", "#ffe45e"], ["ic_summer", "#ffbe2c", "#fff080"], ["ic_autumn", "#e06224", "#f2a834"], ["ic_winter", "#88d8fc", "#ffffff"]]:
		ic = _new_img(24, 24)
		_fill_circle(ic, 12, 12, 7.5, Color(s_info[1]), true)
		_fill_circle(ic, 12, 12, 3.5, Color(s_info[2]), false)
		ic.save_png(UI_DIR + s_info[0] + ".png")
