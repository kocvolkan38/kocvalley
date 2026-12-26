extends "res://tools/pixel_kit.gd"
## Dünya haritası: karlı dağlar, orman öbekleri, tarlalar, nehir, çöl ve sekiz bölgenin küçük maketi. Dört mevsim ayrı çizilir;
## pencere ışıkları ayrı bir resme yazılır, oyunda hava kararınca üstüne biner. Harita iğneleri de buradan çıkar.
## Çalıştırma: godot --headless --path . -s tools/generate_world_map.gd

const D := preload("res://scripts/ui/world_map_data.gd")
const SE := {
	"spring": {"g": ["#7db35a", "#8cc066", "#9ccb74"], "t": ["#2f6b3d", "#4f9a4c", "#86c25e"], "pine": ["#28573f", "#3d7a50"], "w": ["#2f7fb4", "#4a9fcc", "#a5dcec"], "bloom": "#f3b6cf", "field": ["#a8b85a", "#7f9a45"]},
	"summer": {"g": ["#74a850", "#84b55a", "#95c067"], "t": ["#2a6236", "#458b41", "#77b250"], "pine": ["#255239", "#387249"], "w": ["#2b7bb0", "#449ac9", "#a5dcec"], "bloom": "", "field": ["#e0bb55", "#c1983e"]},
	"autumn": {"g": ["#a39a4e", "#b3a758", "#c2b464"], "t": ["#8a3f22", "#c66a2c", "#eda341"], "pine": ["#2f5a3c", "#46774c"], "w": ["#33749f", "#4a92b8", "#a9d2de"], "bloom": "", "field": ["#a87b46", "#86603a"]},
	"winter": {"g": ["#d3dfe6", "#e2ebf0", "#f0f5f8"], "t": ["#6b7d80", "#a9bcc2", "#eef4f7"], "pine": ["#33584c", "#dfe9ee"], "w": ["#5f97b5", "#86b6cc", "#d8edf4"], "bloom": "", "field": ["#e6edf0", "#cbd7dd"]}
}
var W: int = D.SIZE.x
var H: int = D.SIZE.y
var pal: Dictionary = {}
var snow := false
var lights: Image
var busy := {}            ## ağaç dikilmeyecek yerler

func _initialize() -> void:
	for se in SE:
		pal = SE[se]; snow = se == "winter"; busy.clear()
		new_im(W, H); lights = Image.create(W, H, false, Image.FORMAT_RGBA8)
		_ground(); _mountains(); _fields(); _desert(); _river(); _roads(); _places(); _forest(); _title_corner(); _edge()
		im.save_png("res://assets/sprites/world_map_%s.png" % se)
	lights.save_png("res://assets/sprites/world_map_lights.png")
	_pins()
	print("HARITA TAMAM"); quit()

func C(k: String, i: int) -> Color: return Color(pal[k][i])
func hold(x: float, y: float, rx: float, ry: float) -> void:
	for yy in range(int(y - ry), int(y + ry) + 1):
		for xx in range(int(x - rx), int(x + rx) + 1): if pow((xx - x) / rx, 2) + pow((yy - y) / ry, 2) <= 1.0: busy[Vector2i(xx, yy)] = true
func land(x: int, y: int) -> float: return sin(x * 0.043 + sin(y * 0.06) * 1.8) * 0.5 + sin(y * 0.083 + x * 0.018) * 0.35 + sin((x + y) * 0.031) * 0.35

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
func _ground() -> void:
	for y in range(H):
		for x in range(W):
			var n: float = clampf(land(x, y) * 1.1 + 1.0, 0.0, 1.99); var c := C("g", int(n) + (1 if fmod(n, 1.0) > (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0 else 0))
			im.set_pixel(x, y, c)
	for k in range(420):
		var x: int = int(hsh(k, 3) * W); var y: int = int(hsh(k, 7) * H)
		P(x, y, dn(C("g", 0), 0.16)); P(x + 1, y - 1, dn(C("g", 0), 0.16)); P(x + 2, y, dn(C("g", 0), 0.1))
	if pal["bloom"] != "":
		for k in range(260): P(int(hsh(k, 13) * W), int(hsh(k, 17) * H), [Color(pal["bloom"]), Color("#fff6d8"), Color("#f2d24a")][k % 3])

func peak(x: int, base: int, h: int, w: int, rock: Color, cap: int, s: int) -> void:
	for yy in range(h):
		var half: float = w * 0.5 * float(yy + 1) / h; var jag: int = int(hsh(yy / 2, s, 3) * 3.0) - 1
		var ridge: int = x + int(sin(yy * 0.55 + s) * 1.6) + jag / 2
		for xx in range(int(x - half) + jag, int(x + half) + jag + 1):
			var lit: bool = xx < ridge; var c: Color = up(rock, 0.24) if lit else dn(rock, 0.26)
			var fold: float = sin((xx - x) * 0.9 + yy * (0.7 if lit else -0.7) + s)
			if fold > 0.72: c = dn(c, 0.14)
			elif fold < -0.85: c = up(c, 0.12)
			if yy < cap + int(hsh(xx, s, 5) * 5.0): c = Color("#fbfdff") if lit else Color("#b9cbdb")
			P(xx, base - h + yy, c)
		P(int(x - half) + jag - 1, base - h + yy, dn(rock, 0.62)); P(int(x + half) + jag + 1, base - h + yy, dn(rock, 0.62))
	P(x, base - h - 1, dn(rock, 0.62))

func _mountains() -> void:
	for x in range(W): # uzak sırtın sisi
		R(x, 0, 1, 20 + int(sin(x * 0.05) * 4), Color("#a9c3cf") if not snow else Color("#c3d3dd"))
	for k in range(15): peak(8 + k * 28 + int(hsh(k, 2) * 10), 30 + int(hsh(k, 4) * 4), 18 + int(hsh(k, 6) * 8), 34, Color("#8ea3b3"), 7, k)
	for q in [[24, 46, 34, 46], [66, 40, 30, 40], [108, 44, 36, 48], [152, 38, 28, 38], [196, 42, 34, 44], [282, 42, 34, 46], [322, 40, 30, 40], [360, 48, 38, 50], [396, 44, 32, 40]]:
		peak(q[0], q[1], q[2], q[3], Color("#7d766f"), 11 if not snow else 20, q[0]); hold(q[0], q[1] - 10, q[3] * 0.45, 14)
	for k in range(90): # etekteki çalı ve kayalar
		var x: int = int(hsh(k, 21) * W); var y: int = 40 + int(hsh(k, 23) * 10); E(x, y, 3.4, 2.0, dn(C("g", 0), 0.12))
		if k % 6 == 0: R(x, y - 1, 3, 2, Color("#8c857c")); P(x, y - 1, Color("#b8b0a4"))

func _fields() -> void: ## ekili tarlalar, çitli
	for q in [[16, 108, 22, 14], [30, 126, 20, 11], [104, 98, 24, 12], [132, 104, 18, 11], [262, 142, 24, 13], [262, 158, 20, 10], [150, 132, 18, 11], [22, 78, 16, 9]]:
		R(q[0] - 1, q[1] - 1, q[2] + 2, q[3] + 2, dn(C("field", 1), 0.45))
		for y in range(q[3]):
			for x in range(q[2]): P(q[0] + x, q[1] + y, up(C("field", 0), 0.18) if (x + y / 3) % 4 == 0 else (C("field", 0) if (x + y / 3) % 4 < 2 else C("field", 1)))
		hold(q[0] + q[2] / 2, q[1] + q[3] / 2, q[2] * 0.75, q[3] * 0.85)

func _desert() -> void:
	for y in range(118, H):
		for x in range(256, W):
			var d: float = (x - 300) * 0.9 + (y - 152) * 1.5 + sin(x * 0.12) * 8.0 + sin(y * 0.2 + x * 0.05) * 6.0
			if d < 0.0: continue
			if d < 9.0 and (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0 > d / 9.0: continue
			var w: float = sin(y * 0.42 + sin(x * 0.07) * 2.2 + x * 0.02); var c := Color("#e2bd74")
			if w > 0.86: c = Color("#f6dda0")
			elif w > 0.55: c = Color("#ecca86")
			elif w < -0.8: c = Color("#c99b55")
			if snow and w > 0.2: c = c.lerp(Color("#f3f3ee"), 0.55)
			im.set_pixel(x, y, c); busy[Vector2i(x, y)] = true
	for q in [[386, 142], [300, 192], [392, 176], [372, 156]]: ## kaktüs
		R(q[0], q[1] - 8, 2, 8, Color("#3f7a4a")); R(q[0] - 3, q[1] - 6, 1, 3, Color("#3f7a4a")); R(q[0] - 2, q[1] - 4, 2, 1, Color("#3f7a4a")); R(q[0] + 4, q[1] - 7, 1, 3, Color("#2f6240")); R(q[0] + 2, q[1] - 5, 2, 1, Color("#2f6240")); R(q[0] - 1, q[1], 5, 1, Color("#b98a48"))
	for q in [[388, 196], [312, 176]]: E(q[0], q[1], 4, 2.6, Color("#9c6a3e")); E(q[0] - 1, q[1] - 1, 2.6, 1.6, Color("#c48e58"))

func stroke(pts: PackedVector2Array, r: float, c: Color) -> void: for q in pts: E(q.x, q.y, r, r, c)
func _river() -> void:
	var pts := D.curve(D.RIVER)
	E(256, 34, 21, 8, dn(C("g", 0), 0.25)); E(256, 34, 20, 7, Color("#d9c68c")); E(256, 34, 18.5, 5.8, C("w", 0)); E(255, 33, 14, 4, C("w", 1)) # göl
	stroke(pts, 7.2, dn(C("g", 0), 0.28)); stroke(pts, 6.2, Color("#d9c68c") if not snow else Color("#eef3f4")); stroke(pts, 5.0, C("w", 0)); stroke(pts, 2.8, C("w", 1))
	for i in range(4, pts.size() - 4, 9):
		var o: int = int(hsh(i, 3) * 5.0) - 2; R(int(pts[i].x) + o, int(pts[i].y) + o / 2, 3, 1, C("w", 2))
	for k in range(6): R(246 + k * 4, 31 + (k * 5) % 6, 3, 1, C("w", 2))
	for q in pts: hold(q.x, q.y, 9, 8)
	hold(256, 34, 24, 11)
	R(268, 33, 5, 2, OUT); R(269, 32, 3, 1, Color("#c8502f")); L(270, 26, 270, 31, OUT); R(271, 27, 3, 4, Color("#fff6e0")) # yelkenli

func _roads() -> void:
	var all: Array = D.ROADS.map(func(p: Array) -> PackedVector2Array: return D.curve(p))
	for p in all: stroke(p, 4.2, Color("#43372c"))
	for p in all: stroke(p, 3.2, Color("#c7b58e"))
	for p in all: stroke(p, 2.4, Color("#65636d"))
	for p in all:
		for i in range(3, p.size() - 3, 8): L(int(p[i].x), int(p[i].y), int(p[i + 3].x), int(p[i + 3].y), Color("#f3d566"))
		for q in p: hold(q.x, q.y, 7, 6)
	var rv := D.curve(D.RIVER)
	for p in all: # köprüler: yolun suyu geçtiği yer
		var at := -1
		for i in range(p.size()):
			for q in rv: if q.distance_squared_to(p[i]) < 2.5: at = i; break
			if at >= 0: break
		if at < 0: continue
		for i in range(maxi(0, at - 8), mini(p.size(), at + 9)):
			var n: Vector2 = (p[mini(p.size() - 1, i + 1)] - p[maxi(0, i - 1)]).orthogonal().normalized()
			for k in range(-3, 4): P(roundi(p[i].x + n.x * k), roundi(p[i].y + n.y * k), Color("#b98550") if i % 3 != 0 else Color("#8a5c34"))
			for k in [-4, 4]: P(roundi(p[i].x + n.x * k), roundi(p[i].y + n.y * k), Color("#4a2b1a")); P(roundi(p[i].x + n.x * k), roundi(p[i].y + n.y * k) - 1, Color("#e3c08a") if i % 4 == 0 else Color("#7a4a2b"))

# --- Küçük parçalar ------------------------------------------------------------------
func tree(x: int, y: int, pine: bool) -> void:
	E(x + 1, y + 1, 4.6, 1.7, Color(0.08, 0.14, 0.10, 0.34)); R(x, y - 2, 1, 3, Color("#4f3220"))
	if pine:
		for k in range(5): R(x - (k + 1) / 2 - 1, y - 12 + k * 2, (k + 1) / 2 * 2 + 3, 2, OUT)
		for k in range(5): R(x - (k + 1) / 2, y - 12 + k * 2, (k + 1) / 2 * 2 + 1, 2, C("pine", 0) if k % 2 == 1 else C("pine", 1))
	else:
		E(x, y - 6, 4.7, 4.4, OUT); E(x, y - 6, 3.8, 3.5, C("t", 0)); E(x - 0.5, y - 6.6, 3.0, 2.6, C("t", 1)); E(x - 1.3, y - 7.6, 1.6, 1.3, C("t", 2))
		if pal["bloom"] != "" and hsh(x, y) > 0.8: P(x - 2, y - 7, Color(pal["bloom"])); P(x + 1, y - 5, Color(pal["bloom"])); P(x, y - 9, Color(pal["bloom"]))
func _forest() -> void: ## öbek öbek: gürültü yüksekse sık
	for y in range(48, H - 6, 5):
		for k in range(74):
			var x: int = 6 + int(hsh(k, y) * (W - 12)); var yy: int = y + int(hsh(y, k) * 5)
			var m: float = sin(x * 0.07 + 1.3) + sin(yy * 0.11 + x * 0.02) + (0.7 if yy < 62 else 0.0)
			if hsh(k * 3, y) > 0.30 + m * 0.26: continue
			if busy.has(Vector2i(x, yy)) or busy.has(Vector2i(x, yy - 6)) or busy.has(Vector2i(x - 4, yy)) or busy.has(Vector2i(x + 4, yy)): continue
			tree(x, yy, hsh(k, y * 2) > (0.35 if yy < 66 else 0.68))

func lit(x: int, y: int, w: int, h: int, c: Color = Color("#ffd873")) -> void:
	R(x, y, w, h, Color("#8fc4d6")); P(x, y, Color("#d8f0f6"))
	for yy in range(h): for xx in range(w): if x + xx < W and y + yy < H: lights.set_pixel(x + xx, y + yy, c)
func house(x: int, y: int, w: int, h: int, roof: Color, wall: Color, chim: bool = false) -> void: ## y: taban
	E(x + w * 0.5 + 3, y, w * 0.62, 2.6, Color(0.08, 0.1, 0.08, 0.34))
	var rh: int = maxi(6, int(w * 0.5))
	if chim: R(x + w - 5, y - h - rh - 2, 4, 6, OUT); R(x + w - 4, y - h - rh - 1, 2, 5, Color("#a4553a"))
	R(x - 1, y - h, w + 2, h + 1, OUT); R(x, y - h, w, h, wall); R(x, y - h, w, 1, dn(wall, 0.3)); R(x + w - 2, y - h, 2, h, dn(wall, 0.18)); R(x, y - 1, w, 1, dn(wall, 0.34))
	R(x - 3, y - h - rh, w + 6, rh + 1, OUT); R(x - 2, y - h - rh + 1, w + 4, rh - 1, roof); R(x - 2, y - h - rh + 1, w + 4, 1, up(roof, 0.5))
	for k in range(3, rh - 1, 2): R(x - 2, y - h - rh + k, w + 4, 1, dn(roof, 0.2))
	R(x - 2, y - h - 1, w + 4, 1, dn(roof, 0.42)); R(x - 2, y - h - rh + 1, 1, rh - 1, up(roof, 0.25))
	if snow: R(x - 2, y - h - rh + 1, w + 4, rh / 2, Color("#f4f8fb")); for k in range(0, w + 4, 3): R(x - 2 + k, y - h - rh + 1 + rh / 2, 2, 1, Color("#d6e3ec"))
	R(x + w / 2 - 1, y - 5, 3, 5, dn(roof, 0.55)); lit(x + 2, y - 5, 2, 3); if w > 11: lit(x + w - 5, y - 5, 2, 3)
func shop(x: int, y: int, w: int, c: Color) -> void: ## düz çatılı, tenteli dükkan
	house(x, y, w, 9, c, Color("#f0dfbd"))
	for k in range(w): R(x + k, y - 8, 1, 3, Color("#fff3d6") if (k / 2) % 2 == 0 else c)
	R(x, y - 5, w, 1, OUT); lit(x + 2, y - 4, 4, 3); lit(x + w - 6, y - 4, 4, 3)
func hall(x: int, y: int, w: int, h: int, c: Color) -> void: ## sanayi holü: testere çatı, kepenk
	E(x + w * 0.5 + 4, y, w * 0.6, 3, Color(0.08, 0.1, 0.08, 0.34)); R(x - 1, y - h, w + 2, h + 1, OUT); R(x, y - h, w, h, Color("#b7b0a4")); R(x, y - 1, w, 1, Color("#7d776d"))
	for k in range(0, w, 7):
		for q in range(6): R(x + k, y - h - q, mini(7 - q, w - k), 1, c if not snow or q < 3 else Color("#f4f8fb"))
		L(x + k, y - h - 6, x + k, y - h, OUT); L(x + k, y - h - 6, x + k + 6, y - h - 1, OUT)
	R(x + 3, y - h + 3, w / 2 - 2, h - 3, OUT); for k in range(h - 4): R(x + 4, y - h + 4 + k, w / 2 - 4, 1, Color("#dfe3e6") if k % 2 == 0 else Color("#a2a9b0"))
	lit(x + w / 2 + 4, y - h + 3, 5, 3, Color("#ffe9a6")); R(x, y - h, w, 2, dn(c, 0.2))
func car(x: int, y: int, c: Color) -> void:
	E(x + 5, y + 3, 6, 1.6, Color(0.08, 0.1, 0.08, 0.4)); R(x, y, 10, 4, OUT); R(x + 1, y, 8, 3, c); R(x + 1, y, 8, 1, up(c, 0.4)); R(x + 2, y - 3, 6, 3, OUT); R(x + 3, y - 2, 4, 2, Color("#bfe6f2")); R(x + 1, y + 3, 2, 1, Color("#8d95a1")); R(x + 7, y + 3, 2, 1, Color("#8d95a1"))
func pad(x: int, y: int, rx: float, ry: float, c: Color) -> void:
	E(x, y + 1, rx + 1, ry + 1, dn(c, 0.5)); E(x, y, rx, ry, dn(c, 0.12)); E(x, y - 1, rx - 1.5, ry - 1.5, c); hold(x, y - 4, rx + 6, ry + 10)
	for k in range(int(rx)): P(x - int(rx) + 3 + int(hsh(k, x) * (rx * 2 - 6)), y - int(ry * 0.5) + int(hsh(x, k) * ry), dn(c, 0.16))

func _places() -> void:
	var s: Vector2i = D.SPOTS["home_yard"]; var x: int = s.x; var y: int = s.y
	pad(x, y + 4, 34, 13, Color("#c3ab74") if not snow else Color("#dfe6e6"))
	house(x - 24, y + 4, 18, 9, Color("#c8502f"), Color("#f6e6c4"), true); house(x + 4, y + 2, 17, 8, Color("#7a5236"), Color("#cbb48c"))
	R(x + 7, y - 4, 10, 6, OUT); for k in range(5): R(x + 8, y - 3 + k, 8, 1, Color("#c9ced4") if k % 2 == 0 else Color("#8d95a1"))
	for r in range(2): for k in range(6): R(x - 25 + k * 4, y + 8 + r * 4, 3, 2, Color("#6b4427")); P(x - 24 + k * 4, y + 7 + r * 4, Color("#5fae4b") if not snow else Color("#f4f8fb"))
	car(x + 9, y + 9, Color("#e3c93c")); tree(x + 28, y + 3, false); tree(x - 31, y + 3, false)
	s = D.SPOTS["town_center"]; x = s.x; y = s.y
	pad(x, y + 6, 44, 18, Color("#d3c09a") if not snow else Color("#e3e6e4"))
	for q in [[-38, -2, 13, "#3a8a48"], [-20, -7, 13, "#2c6da8"], [14, -7, 13, "#b83c66"], [31, -1, 12, "#e09a30"]]: shop(x + q[0], y + q[1], q[2], Color(q[3]))
	R(x - 4, y - 28, 11, 26, OUT); R(x - 3, y - 27, 9, 25, Color("#ead9b4")); R(x + 4, y - 27, 2, 25, Color("#c9b487")) # saat kulesi
	for k in range(6): R(x - 4 + k / 2 - 1, y - 28 - k, 13 - k / 2 * 2, 1, Color("#8f3a2c") if k > 0 else OUT)
	P(x + 1, y - 35, Color("#f2b83a")); E(x + 1, y - 21, 3.2, 3.2, OUT); E(x + 1, y - 21, 2.4, 2.4, Color("#fff6e0")); P(x + 1, y - 22, OUT); P(x + 1, y - 21, OUT); P(x + 2, y - 21, OUT); lit(x, y - 13, 3, 4); R(x, y - 6, 3, 4, Color("#6b4025"))
	E(x + 1, y + 7, 8, 4, Color("#8d8577")); E(x + 1, y + 6.4, 7, 3.2, Color("#e9dfc8")); E(x + 1, y + 6.6, 5.4, 2.2, C("w", 1)); R(x + 1, y + 1, 1, 5, Color("#f4ecd8")); P(x, y + 2, C("w", 2)); P(x + 2, y + 2, C("w", 2)) # havuz
	for q in [[-34, 15], [22, 15]]: shop(x + q[0], y + q[1] + 1, 14, Color("#c8502f") if q[0] < 0 else Color("#5d7f8c"))
	tree(x - 14, y + 13, false); tree(x + 16, y + 11, false); car(x - 9, y + 17, Color("#d3422f"))
	s = D.SPOTS["industrial_zone"]; x = s.x; y = s.y
	pad(x, y + 6, 46, 18, Color("#a59c90") if not snow else Color("#d3d7d8"))
	hall(x - 42, y - 1, 22, 11, Color("#3a6ea8")); hall(x - 14, y - 4, 22, 11, Color("#c23a30")); hall(x + 15, y - 1, 20, 10, Color("#e07a28"))
	for q in [[38, 26], [44, 20]]: ## bacalar
		R(x + q[0] - 1, y - q[1] - 1, 6, q[1] + 2, OUT); R(x + q[0], y - q[1], 4, q[1], Color("#b5563c")); R(x + q[0] + 3, y - q[1], 1, q[1], Color("#8a3c2a")); R(x + q[0], y - q[1] + 3, 4, 2, Color("#f4ecd8")); R(x + q[0], y - q[1] + 8, 4, 2, Color("#f4ecd8"))
	hall(x - 34, y + 19, 22, 9, Color("#5a3a8c")); hall(x + 12, y + 20, 22, 9, Color("#2f8a86")); R(x + 1, y + 6, 8, 5, OUT); R(x + 2, y + 7, 6, 3, Color("#d8a23a")); car(x - 9, y + 13, Color("#36c5d8")); car(x + 2, y + 18, Color("#d3422f"))
	s = D.SPOTS["valley_highway"]; x = s.x; y = s.y
	pad(x, y + 6, 36, 14, Color("#98928a") if not snow else Color("#d0d5d6"))
	E(x - 6, y + 8, 18, 3, Color(0.1, 0.1, 0.1, 0.35)); for k in [-22, -8, 6]: R(x + k, y - 12, 2, 18, Color("#c2c8cf")); R(x + k + 1, y - 12, 1, 18, Color("#8d95a1"))
	R(x - 27, y - 19, 39, 9, OUT); R(x - 26, y - 18, 37, 7, Color("#d3322a")); R(x - 26, y - 18, 37, 1, Color("#f08a70") if not snow else Color("#ffffff")); R(x - 26, y - 14, 37, 2, Color("#ffd24d"))
	for k in range(4): lit(x - 23 + k * 9, y - 12, 5, 1, Color("#fff1b8"))
	for k in range(2): R(x - 17 + k * 14, y - 4, 6, 9, OUT); R(x - 16 + k * 14, y - 3, 4, 7, Color("#f0c040")); R(x - 16 + k * 14, y - 2, 4, 2, Color("#2f3a48"))
	house(x + 17, y + 5, 15, 9, Color("#d3322a"), Color("#f4f4f4")); car(x - 9, y + 10, Color("#36c5d8")); car(x + 12, y + 13, Color("#f0b932"))
	R(x - 34, y - 18, 7, 8, OUT); R(x - 33, y - 17, 5, 6, Color("#fff3d6")); R(x - 32, y - 16, 3, 3, Color("#d3322a")); R(x - 31, y - 10, 1, 15, Color("#6e7480"))
	s = D.SPOTS["hurdalik"]; x = s.x; y = s.y
	pad(x, y + 4, 35, 13, Color("#a07b52")); house(x - 28, y + 3, 14, 8, Color("#6b665e"), Color("#8c6d4a"))
	for q in [[-8, 6, "#6f7a8a"], [3, 9, "#a85a34"], [-5, 1, "#c79a2e"], [6, 3, "#3f6f96"], [0, -3, "#8a4a3a"], [14, 8, "#7d8a5a"]]: car(x + q[0], y + q[1], Color(q[2]))
	for k in range(3): E(x + 27, y + 9 - k * 3, 4, 2, Color("#2b2a31")); E(x + 27, y + 8.6 - k * 3, 1.6, 0.8, Color("#55545e"))
	for k in range(24): R(x + 21, y + 6 - k, 3, 1, Color("#e8ab35") if k % 4 != 0 else Color("#7a5418")) # vinç
	R(x + 20, y + 5, 5, 2, OUT); for k in range(20): P(x + 21 - k, y - 18 - k / 4, Color("#e8ab35")); P(x + 21 - k, y - 17 - k / 4, Color("#7a5418"))
	L(x + 3, y - 22, x + 3, y - 13, OUT); E(x + 3, y - 12, 3.6, 1.6, OUT); E(x + 3, y - 12.4, 2.6, 0.9, Color("#8d95a1"))
	s = D.SPOTS["koc_pist"]; x = s.x; y = s.y
	hold(x, y, 40, 24); E(x, y + 5, 36, 16, dn(C("g", 0), 0.25)); E(x, y + 4, 35, 15, C("g", 2))
	for q in [[31.0, 12.5, "#fff3d6"], [30.0, 11.5, "#4f4d57"], [21.0, 5.6, "#fff3d6"], [20.0, 4.8, "#7fae55"]]: E(x, y + 5, q[0], q[1], Color(q[2]) if q[2] != "#7fae55" else C("g", 1))
	for k in range(0, 360, 12): if (k / 12) % 2 == 0: R(x + int(cos(deg_to_rad(k)) * 30.5), y + 5 + int(sin(deg_to_rad(k)) * 12.0), 2, 2, Color("#d3392d"))
	for a in range(6): for b in range(2): P(x - 3 + b, y + 10 + a, Color("#f4f0e6") if (a + b) % 2 == 0 else OUT)
	R(x - 20, y - 22, 40, 13, OUT); R(x - 19, y - 21, 38, 4, Color("#2f6aa8") if not snow else Color("#f4f8fb")); R(x - 19, y - 17, 38, 7, Color("#8d8a94"))
	for r in range(3): for k in range(19): P(x - 18 + k * 2, y - 16 + r * 2, [Color("#d94a38"), Color("#e3b33b"), Color("#f4f0e6"), Color("#3c80ba")][(k * 7 + r * 5) % 4])
	for k in [-23, 22]: R(x + k, y - 26, 2, 20, Color("#6e7480")); R(x + k - 2, y - 28, 6, 3, OUT); lit(x + k - 1, y - 27, 4, 1, Color("#fff8dc"))
	car(x + 12, y + 11, Color("#f0b932")); car(x - 22, y + 9, Color("#d3422f")); car(x - 6, y - 5, Color("#36c5d8"))
	s = D.SPOTS["drag_strip"]; x = s.x; y = s.y
	hold(x, y, 44, 22); R(x - 40, y - 1, 82, 14, dn(C("g", 0), 0.3)); R(x - 39, y, 80, 12, Color("#55525c")); R(x - 39, y, 80, 1, Color("#e9e2cf")); R(x - 39, y + 11, 80, 1, Color("#e9e2cf"))
	for k in range(9): R(x - 34 + k * 8, y + 6, 5, 1, Color("#f3d566"))
	for a in range(3): for b in range(10): P(x + 34 + a, y + 1 + b, Color("#f4f0e6") if (a + b) % 2 == 0 else OUT)
	for q in [[-36, "#7f8b98"], [-12, "#a5785a"]]: ## hangarlar
		E(x + q[0] + 10, y - 7, 11, 8, OUT); E(x + q[0] + 10, y - 7, 10, 7, Color(q[1]) if not snow else Color("#eef3f6")); R(x + q[0] - 1, y - 7, 23, 7, OUT); R(x + q[0], y - 7, 20, 6, dn(Color(q[1]), 0.2)); R(x + q[0] + 3, y - 7, 14, 6, Color("#2b2f3a")); lit(x + q[0] + 5, y - 5, 10, 1, Color("#ffe9a6"))
	R(x + 15, y - 5, 18, 4, OUT); R(x + 16, y - 4, 16, 2, Color("#f4f0e6")); R(x + 21, y - 10, 5, 14, OUT); R(x + 22, y - 9, 3, 12, Color("#d3392d")); R(x + 14, y - 8, 3, 4, Color("#d3392d")); P(x + 33, y - 3, OUT) # uçak
	car(x - 26, y + 7, Color("#8a5ac2")); car(x - 26, y + 2, Color("#36c5d8"))
	s = D.SPOTS["sarikum"]; x = s.x; y = s.y
	for k in range(-40, 52): R(x + k, y + 4 - k / 7, 1, 7, Color("#5a5560")); P(x + k, y + 4 - k / 7, Color("#fff3d6")); P(x + k, y + 10 - k / 7, Color("#fff3d6")); if posmod(k, 9) < 5: P(x + k, y + 7 - k / 7, Color("#f3d566"))
	for q in [[-26, -4, "#d3422f"], [-12, -8, "#2f6aa8"], [2, -11, "#e0a92f"]]: ## çadırlar
		for k in range(9): R(x + q[0] - k, y + q[1] - 9 + k, k * 2 + 1, 1, OUT if k == 8 else (Color(q[2]) if k % 3 != 1 else Color("#fff3d6")))
		R(x + q[0] - 1, y + q[1] - 4, 3, 4, OUT); lit(x + q[0], y + q[1] - 3, 1, 3)
	R(x + 22, y - 18, 2, 14, Color("#6b4427")); R(x + 14, y - 22, 18, 7, OUT); R(x + 15, y - 21, 16, 5, Color("#c8862a")); for k in range(4): R(x + 17 + k * 4, y - 20, 2, 3, Color("#fff3d6"))

func _title_corner() -> void: ## pusula gülü
	var x := 378; var y := 66
	E(x, y + 1, 15, 15, Color(0.1, 0.08, 0.05, 0.35)); E(x, y, 14.5, 14.5, OUT); E(x, y, 13.5, 13.5, Color("#c8862a")); E(x, y, 12, 12, Color("#f6e6c0"))
	for k in range(11): var w: int = k / 3; R(x - w, y - 11 + k, w + 1, 1, Color("#d8452f")); R(x + 1, y - 11 + k, w, 1, Color("#8f2a1c")); R(x - w, y + 11 - k, w + 1, 1, Color("#8a7355")); R(x + 1, y + 11 - k, w, 1, Color("#5a4632")); R(x - 11 + k, y - w, 1, w + 1, Color("#a68d68")); R(x + 11 - k, y - w, 1, w * 2 + 1, Color("#7a6248"))
	E(x, y, 1.8, 1.8, Color("#f2b83a"))

func _edge() -> void: ## eskitilmiş kağıt kenarı
	for y in range(H):
		for x in range(W):
			var d: float = minf(minf(x, W - 1 - x), minf(y, H - 1 - y)); var k: float = 4.6 + sin(x * 0.21) * 1.1 + sin(y * 0.27) * 1.1 + (hsh(x / 2, y / 2, 9) - 0.5) * 1.6
			if d < k:
				im.set_pixel(x, y, Color("#ecd9ab") if d < k - 2.2 else (Color("#c79f63") if d < k - 1.0 else Color("#7c5630"))); lights.set_pixel(x, y, Color.TRANSPARENT)
			elif d < k + 3.0 and (x + y) % 2 == 0: P(x, y, Color(0.30, 0.18, 0.08, 0.30))

# --- İğneler (2 kat kaydedilir) ---------------------------------------------------------
func _pins() -> void:
	for q in [["map_pin", "#8a5530", "#fbf1d6"], ["map_pin_on", "#e09a26", "#fff6d8"], ["map_pin_here", "#c23a2c", "#fff1e4"], ["map_pin_off", "#7d7568", "#d8cdb8"]]:
		new_im(24, 30); var c := Color(q[1])
		for k in range(7): R(8 + k / 2, 21 + k, 8 - k / 2 * 2, 1, c if k < 6 else OUT)
		E(11.5, 11.5, 10.8, 10.8, c); E(11, 10.6, 9.6, 9.4, up(c, 0.22)); E(11.5, 11.5, 9.2, 9.2, dn(c, 0.35)); E(11.5, 11.7, 8.6, 8.4, Color(q[2])); E(11.5, 12.6, 7.8, 7.2, dn(Color(q[2]), 0.05))
		_outline(); im.resize(48, 60, Image.INTERPOLATE_NEAREST); im.save_png("res://assets/ui/kit/%s.png" % q[0])
