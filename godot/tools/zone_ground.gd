extends SceneTree
## Bölge zemini pişirici: her bölgenin ground_*.gd dosyası bunu genişletir.
## Çıktılar (assets/sprites, 1 sanat pikseli = 2 dünya pikseli, karo = 16 px):
##   <ad>_veg_<mevsim>.png  en altta: çimen, otlar, çiçekler
##   <ad>_ground.png        yol, taş, toprak, işaretler, gölgeler (çimen ve su saydam)
##   <ad>_over_<mevsim>.png en üstte: sonbahar yaprağı, kış karı
## Gölgeler data/scenes.json yerleşiminden gelir: yerleşim değişince yeniden çalıştır.

const PixelText := preload("res://tools/pixel_text.gd")
const U := 16
enum { GRASS, ROAD, PAVE, YARD, DIRT, LOT, COBBLE, GRAVEL, SOIL, SAND, PLANK, WATER }

# --- Bölge dosyasının dolduracağı ayarlar (karo biriminde) ---
var zone := ""                 # scenes.json anahtarı
var out_name := ""             # dosya öneki
var roads: Array = []          # [x0, y0, x1, y1]
var corners: Array = []        # [köşe x, y, kaldırım yönü x, y, yarıçap]
var areas: Array = []          # [malzeme, şekil, kenar oynaklığı]; ilk tutan kazanır
var base_mat := GRASS
var band_px := 22.0            # yolun çevresindeki bandın genişliği
var band_mat := PAVE
var curb := true
var plaza: Array = []          # [merkez x, y, yarıçap]: halkalı taş döşeme
var crack_count := 120
var litter_count := 420
var weed_count := 900
var flower_count := 0
var grass_wobble := 1.0

var W := 0
var H := 0
var im: Image
var mat := PackedByteArray()
var veg := PackedByteArray()          # 0 yok, 1-5 çimen tonu, 6-10 çiçek, 11 ot dibi
var d_road := PackedFloat32Array()
var d_in := PackedFloat32Array()
var d_water := PackedFloat32Array()   # kara tarafında suya uzaklık
var n1 := FastNoiseLite.new()
var n2 := FastNoiseLite.new()
var n3 := FastNoiseLite.new()
var scene: Dictionary

const VEG := {
	"spring": ["#46813a", "#589b45", "#64a94c", "#70b455", "#8fcb6a", "#ff8fb1", "#fff6da", "#ffd84f", "#b48cf0", "#ff6b5e", "#3a6e33"],
	"summer": ["#3d7232", "#518d3c", "#5c9942", "#68a54a", "#86bb5c", "#e8b83c", "#f6efd2", "#ffcf40", "#9fbf5a", "#e8654e", "#356429"],
	"autumn": ["#6f5f2c", "#8d7a3a", "#998540", "#a69048", "#c6ad5a", "#b5622c", "#c98a3a", "#d9a441", "#8c6d34", "#a34e2a", "#5f5128"],
	"winter": ["#a9bfce", "#cddce5", "#dbe7ee", "#e6eff4", "#f7fbfd", "#dbe7ee", "#eaf2f6", "#c3d5e0", "#eaf2f6", "#dbe7ee", "#93abbc"]
}

func _setup() -> void: pass
func _decals() -> void: pass
func _late() -> void: pass

func _init() -> void:
	_setup()
	scene = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes.json"))["scenes"][zone]
	W = int(scene["width"]) * U; H = int(scene["height"]) * U
	n1.seed = 11; n1.frequency = 0.018; n1.fractal_octaves = 3
	n2.seed = 23; n2.frequency = 0.075; n2.fractal_octaves = 2
	n3.seed = 37; n3.frequency = 0.22; n3.fractal_octaves = 1
	im = Image.create(W, H, false, Image.FORMAT_RGBA8)
	veg.resize(W * H)
	_materials(); _paint(); _edges(); _decals(); _cracks(); _litter(); _late(); _weeds(); _cut_holes(); _shadows()
	im.save_png("res://assets/sprites/%s_ground.png" % out_name); save_ground_signs()
	for se in VEG: _save_veg(se)
	_save_over()
	print(zone, " ZEMINI TAMAM"); quit()

# --- Küçük araçlar ----------------------------------------------------------
func hsh(x: int, y: int, s: int = 0) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func P(x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= W or y >= H: return
	var b := im.get_pixel(x, y)
	im.set_pixel(x, y, c if b.a < 0.02 else b.blend(c))
func R(x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w): P(xx, yy, c)
func m_at(x: int, y: int) -> int: return mat[clampi(y, 0, H - 1) * W + clampi(x, 0, W - 1)]
func V(x: int, y: int, idx: int) -> void:
	if x >= 0 and y >= 0 and x < W and y < H and m_at(x, y) != WATER: veg[y * W + x] = idx

func worn(x: int, y: int, c: Color, wear: float = 0.30) -> void:
	if x < 0 or y < 0 or x >= W or y >= H: return
	var k: float = hsh(x, y, 5) * 0.55 + (n2.get_noise_2d(x * 1.6, y * 1.6) * 0.5 + 0.5) * 0.45
	if k > wear: P(x, y, Color(c.r, c.g, c.b, c.a * (0.78 if k < wear + 0.12 else 1.0)))
func worn_r(x: int, y: int, w: int, h: int, c: Color, wear: float = 0.30) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w): worn(xx, yy, c, wear)

func blot(cx: float, cy: float, rx: float, ry: float, c: Color, s: int) -> void:
	for y in range(int(cy - ry * 1.4), int(cy + ry * 1.4)):
		for x in range(int(cx - rx * 1.4), int(cx + rx * 1.4)):
			var d: float = pow((x - cx) / rx, 2) + pow((y - cy) / ry, 2) + n2.get_noise_2d(x * 2.2 + s * 91, y * 2.2) * 0.9
			if d < 1.0: P(x, y, Color(c.r, c.g, c.b, c.a * (1.0 if d < 0.6 else 0.55)))

# --- Şekiller: [x0,y0,x1,y1] dikdörtgen, [cx,cy,r] daire, ["yol", genişlik, x,y, x,y ...] patika ---
func _sd(px: float, py: float, s: Array) -> float:
	if s[0] is String:
		var best := 1e9
		for i in range(2, s.size() - 3, 2):
			var a := Vector2(s[i], s[i + 1]) * U; var b := Vector2(s[i + 2], s[i + 3]) * U
			var p := Vector2(px, py); var ab := b - a
			best = minf(best, p.distance_to(a + ab * clampf((p - a).dot(ab) / maxf(1.0, ab.length_squared()), 0.0, 1.0)))
		return best - float(s[1]) * U * 0.5
	if s.size() == 3: return Vector2(px - s[0] * U, py - s[1] * U).length() - s[2] * U
	var rr: float = (float(s[4]) if s.size() > 4 else 0.0) * U
	var dx: float = maxf(s[0] * U + rr - px, px - s[2] * U + rr); var dy: float = maxf(s[1] * U + rr - py, py - s[3] * U + rr)
	if dx > 0.0 and dy > 0.0: return sqrt(dx * dx + dy * dy) - rr
	return maxf(dx, dy) - rr

func _bounds(s: Array) -> Rect2:
	if s[0] is String:
		var r := Rect2(Vector2(s[2], s[3]) * U, Vector2.ZERO)
		for i in range(4, s.size(), 2): r = r.expand(Vector2(s[i], s[i + 1]) * U)
		return r.grow(float(s[1]) * U + 20.0)
	if s.size() == 3: return Rect2(Vector2(s[0] - s[2], s[1] - s[2]) * U, Vector2.ONE * s[2] * 2 * U).grow(20.0)
	return Rect2(Vector2(s[0], s[1]) * U, Vector2(s[2] - s[0], s[3] - s[1]) * U).grow(20.0)

func _is_road(px: float, py: float) -> bool:
	for r in roads:
		if px >= r[0] * U and px < r[2] * U and py >= r[1] * U and py < r[3] * U: return true
	for c in corners:
		var rr: float = c[4] * U
		var ox: float = (px - c[0] * U) * c[2]; var oy: float = (py - c[1] * U) * c[3]
		if ox >= 0.0 and oy >= 0.0 and ox < rr and oy < rr and Vector2(rr - ox, rr - oy).length() > rr: return true
	return false

## Her pikselin "inside == target" kümesine yaklaşık uzaklığı
func _chamfer(inside: PackedByteArray, target: int) -> PackedFloat32Array:
	var d := PackedFloat32Array(); d.resize(W * H)
	for i in range(W * H): d[i] = 0.0 if inside[i] == target else 9999.0
	for y in range(H):
		for x in range(W):
			var i: int = y * W + x; var v: float = d[i]
			if v == 0.0: continue
			if x > 0: v = minf(v, d[i - 1] + 1.0)
			if y > 0:
				v = minf(v, d[i - W] + 1.0)
				if x > 0: v = minf(v, d[i - W - 1] + 1.414)
				if x < W - 1: v = minf(v, d[i - W + 1] + 1.414)
			d[i] = v
	for y in range(H - 1, -1, -1):
		for x in range(W - 1, -1, -1):
			var i: int = y * W + x; var v: float = d[i]
			if v == 0.0: continue
			if x < W - 1: v = minf(v, d[i + 1] + 1.0)
			if y < H - 1:
				v = minf(v, d[i + W] + 1.0)
				if x > 0: v = minf(v, d[i + W - 1] + 1.414)
				if x < W - 1: v = minf(v, d[i + W + 1] + 1.414)
			d[i] = v
	return d

## Su: karo sınırından içeri çekilmiş, köşeleri yuvarlanmış, kıyısı oynak
func _water_mask() -> PackedByteArray:
	var w := PackedByteArray(); w.resize(W * H)
	var any := false
	for y in range(H):
		var row: Array = scene["tiles"][y / U]
		for x in range(W):
			if row[x / U] == "water": w[y * W + x] = 1; any = true
	if not any: return PackedByteArray()
	var inside := _chamfer(w, 0)
	for i in range(W * H):
		var edge: bool = i % W < 14 or i % W > W - 15
		w[i] = 1 if inside[i] > 13.0 or (edge and w[i] == 1 and inside[i] > 13.0) else 0
	var back := _chamfer(w, 1)
	for y in range(H):
		for x in range(W):
			var i: int = y * W + x
			w[i] = 1 if inside[i] > 0.0 and back[i] < 8.5 + n2.get_noise_2d(x * 0.7, y * 0.7) * 6.0 else 0
	return w

func _materials() -> void:
	mat.resize(W * H)
	var road := PackedByteArray(); road.resize(W * H)
	for y in range(H):
		for x in range(W): road[y * W + x] = 1 if _is_road(x + 0.5, y + 0.5) else 0
	d_road = _chamfer(road, 1); d_in = _chamfer(road, 0)
	var water := _water_mask()
	if not water.is_empty(): d_water = _chamfer(water, 1)
	var bounds: Array = []
	for a in areas: bounds.append(_bounds(a[1]))
	for y in range(H):
		for x in range(W):
			var i: int = y * W + x
			if road[i] == 1: mat[i] = ROAD; continue
			var n: float = n2.get_noise_2d(x, y) * 13.0 + n3.get_noise_2d(x, y) * 4.0
			var m: int = -1
			for k in range(areas.size()):
				var a: Array = areas[k]
				if a.size() > 3 and (bounds[k] as Rect2).has_point(Vector2(x, y)) and _sd(x, y, a[1]) < 0.0: m = a[0]; break # dördüncü değer: bandın da üstüne yazılır
			if m < 0 and not water.is_empty():
				if water[i] == 1: m = WATER
				elif d_water[i] < 5.0 + n * 0.25 and d_road[i] > 3.0: m = SAND
			if m < 0 and d_road[i] < band_px + (n * 0.35 if not curb else 0.0): m = band_mat
			if m < 0:
				for k in range(areas.size()):
					var a: Array = areas[k]
					if (bounds[k] as Rect2).has_point(Vector2(x, y)) and _sd(x, y, a[1]) + n * float(a[2]) < 0.0: m = a[0]; break
			mat[i] = m if m >= 0 else base_mat

func _paint() -> void:
	var pal := {ROAD: Color("#48464d"), PAVE: Color("#aca290"), YARD: Color("#928c80"), DIRT: Color("#94795a"), LOT: Color("#a08070"), COBBLE: Color("#b59f7e"), GRAVEL: Color("#a39886"), SOIL: Color("#6b4a33"), SAND: Color("#cbb488"), PLANK: Color("#a3764a")}
	var dark := Color("#221d26"); var warm := Color("#fff0d0")
	for y in range(H):
		for x in range(W):
			var i: int = y * W + x; var m: int = mat[i]
			if m == WATER:
				var w: float = d_water_in(x, y)
				if w < 9.0: im.set_pixel(x, y, Color(0.72, 0.93, 0.95, 0.55) if w < 2.2 and hsh(x / 2, y, 6) > 0.35 else Color(0.36, 0.72, 0.78, 0.30 if w < 5.0 else 0.15))
				continue
			var big: float = n1.get_noise_2d(x, y); var mid: float = n2.get_noise_2d(x, y); var h: float = hsh(x, y)
			if m == GRASS:
				var g: float = big * 1.15 + mid * 0.55 + (h - 0.5) * 0.10
				veg[i] = 4 if g > 0.30 else (2 if g < -0.30 else 3)
				continue
			var c: Color = pal[m]; var t: float = big * 0.10 + mid * 0.05
			match m:
				ROAD:
					t = big * 0.13 + mid * 0.06
					if h > 0.955: t += 0.13
					elif h < 0.05: t -= 0.13
					var e: float = d_in[i]
					if e < 9.0: t -= (9.0 - e) * 0.014
					if e < 2.0: t -= 0.10
				PAVE:
					var e: float = d_road[i]
					if curb and e <= 4.0:
						var along: int = x if absf(d_road[clampi(i + 1, 0, W * H - 1)] - d_road[maxi(i - 1, 0)]) < 0.6 else y
						t = 0.36 if e > 1.5 else -0.26
						if along % 14 == 0: t -= 0.30
						if e > 3.0: t = -0.20
						t += (hsh(along / 14, 3) - 0.5) * 0.12
					else:
						var row: int = y / 4; var off: int = 4 if row % 2 == 1 else 0
						var bx: int = (x + off) / 8
						t += (hsh(bx, row, 7) - 0.5) * 0.17
						if y % 4 == 3 or (x + off) % 8 == 7: t -= 0.20
						elif y % 4 == 0: t += 0.05
				YARD:
					t += (hsh(x / 40, y / 40, 13) - 0.5) * 0.09
					if x % 40 == 0 or y % 40 == 0: t -= 0.26
					elif x % 40 == 1 or y % 40 == 1: t += 0.09
					if h > 0.975: t -= 0.12
					elif h < 0.02: t += 0.10
				DIRT, GRAVEL:
					t = big * 0.18 + mid * 0.16
					if m == DIRT and mid > 0.18: c = c.lerp(Color("#a8957a"), 0.55)
					var g: float = hsh(x / 2, y / 2, 21)
					if g > (0.955 if m == DIRT else 0.80): t += 0.22 if y % 2 == 0 else -0.12
					elif h > 0.94: t -= 0.13
					elif h < 0.05: t += 0.10
				LOT:
					var row: int = y / 3; var off: int = 3 if row % 2 == 1 else 0
					var bx: int = (x + off) / 6; var bh: float = hsh(bx, row, 9)
					if bh > 0.72: c = Color("#8f8a86")
					t += (bh - 0.5) * 0.12
					if y % 3 == 2 or (x + off) % 6 == 5: t -= 0.17
				COBBLE:
					var q := _cobble(x, y); c = q
				SOIL:
					t = mid * 0.10 + [-0.30, -0.12, 0.10, 0.20, 0.08, -0.14][y % 6]
					if h > 0.93: t += 0.16
				SAND:
					t = mid * 0.12
					if not d_water.is_empty() and d_water[i] < 2.0: t = -0.28
					elif h > 0.95: t -= 0.16
					elif h < 0.04: t += 0.22
				PLANK:
					t += (hsh(x / 5, 0, 15) - 0.5) * 0.16
					if x % 5 == 4: t -= 0.34
					elif hsh(x, y / 5, 16) > 0.8: t -= 0.09
			im.set_pixel(x, y, c.lerp(warm, clampf(t, 0.0, 0.6)) if t >= 0.0 else c.lerp(dark, clampf(-t, 0.0, 0.7)))

var _dw_in := PackedFloat32Array()
func d_water_in(x: int, y: int) -> float:
	if _dw_in.is_empty():
		var w := PackedByteArray(); w.resize(W * H)
		for i in range(W * H): w[i] = 1 if mat[i] == WATER else 0
		_dw_in = _chamfer(w, 0)
	return _dw_in[y * W + x]

## Arnavut kaldırımı; meydan verilmişse merkezinden halka halka döşenir
func _cobble(x: int, y: int) -> Color:
	var id := Vector2i.ZERO; var joint := false; var lit := false; var ring := 0
	var in_plaza := false
	if not plaza.is_empty():
		var v := Vector2(x + 0.5 - plaza[0] * U, (y + 0.5 - plaza[1] * U) * 1.12)
		var r: float = v.length()
		if r < plaza[2] * U:
			in_plaza = true; ring = int(r / 6.0)
			var circ: float = TAU * (ring * 6.0 + 3.0); var n: int = maxi(6, int(circ / 8.0))
			var a: float = fposmod(v.angle() / TAU + ring * 0.13, 1.0) * n
			id = Vector2i(ring, int(a)); joint = fmod(r, 6.0) < 1.0 or (a - floor(a)) * circ / n < 1.0; lit = fmod(r, 6.0) > 4.8
	if not in_plaza:
		var row: int = y / 6; var off: int = 4 if row % 2 == 1 else 0; var wv: int = int(hsh(row, 1, 17) * 3.0)
		id = Vector2i((x + off + wv) / 8, row + 500); var fx: int = (x + off + wv) % 8; var fy: int = y % 6
		joint = fy == 5 or fx == 7 or (fy == 0 and fx == 0) or (fy == 4 and fx == 6 and hsh(id.x, id.y) > 0.5); lit = fy == 0
	var k: float = hsh(id.x, id.y, 18)
	var tones := [Color("#b8a584"), Color("#a8967a"), Color("#c4b08c"), Color("#b39a7c"), Color("#a59a8a")]
	var c: Color = tones[int(k * 4.99)]
	if in_plaza and ring % 6 == 5: c = Color("#9a6a56").lerp(Color("#b07a62"), k)
	elif in_plaza and ring % 6 == 2: c = Color("#8d8a88").lerp(Color("#a19d99"), k)
	c = c.lerp(Color("#5d4c3f"), clampf(-n1.get_noise_2d(x, y) * 0.35, 0.0, 0.3))
	if joint: return c.lerp(Color("#4c3f38"), 0.55)
	return c.lerp(Color("#fff0d0"), 0.20) if lit else (c.darkened(0.08) if hsh(x, y, 19) > 0.88 else c)

## Malzeme sınırları: beton kırığı, serpinti toprak, çimen saçağı
func _edges() -> void:
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var m: int = mat[y * W + x]
			if m == WATER or m == ROAD: continue
			if m == GRASS:
				var soft := false
				for q in [m_at(x, y + 1), m_at(x + 1, y), m_at(x - 1, y)]:
					if q != GRASS: soft = true
				if soft: V(x, y, 1)
				elif m_at(x, y - 1) != GRASS: V(x, y, 5)
				continue
			if m in [YARD, PAVE, LOT, COBBLE]:
				for d in [1, 2, 3]:
					var hit := false
					for q in [m_at(x + d, y), m_at(x - d, y), m_at(x, y + d), m_at(x, y - d)]:
						if q == DIRT or q == GRAVEL or q == SOIL: hit = true
					if hit:
						if d == 1: P(x, y, Color(0.20, 0.15, 0.13, 0.42))
						elif hsh(x, y, 31) > 0.55: P(x, y, Color(0.58, 0.46, 0.33, 0.5))
						break
			if m in [LOT, COBBLE] and (_other(x + 2, y, m) or _other(x - 2, y, m) or _other(x, y + 2, m) or _other(x, y - 2, m)):
				P(x, y, Color("#c9bfae") if (x + y) % 9 != 0 else Color("#8d8476"))
			for d in [1, 2, 3, 4]: # çimen saçağı
				if GRASS in [m_at(x, y + d), m_at(x + d, y), m_at(x - d, y), m_at(x, y - d)]:
					if hsh(x, y / 2, 35) > d * (0.24 if m in [DIRT, SAND, GRAVEL, SOIL] else 0.30): V(x, y, 1 + int(hsh(x, y, 36) * 3.9))
					break
func _other(x: int, y: int, m: int) -> bool:
	var q := m_at(x, y); return q != m and q != ROAD

# --- Yol işaretleri ---------------------------------------------------------
const WHITE := Color("#e9e2cf")
const YEL := Color("#eab93c")

func lane_h(y: float, x0: float, x1: float, c: Color = YEL) -> void:
	for x in range(int(x0 * U), int(x1 * U) - 10, 24): worn_r(x, int(y * U) - 1, 13, 2, c, 0.24)
func lane_v(x: float, y0: float, y1: float, c: Color = YEL) -> void:
	for y in range(int(y0 * U), int(y1 * U) - 10, 24): worn_r(int(x * U) - 1, y, 2, 13, c, 0.24)
## Kenar çizgisi yolun kıvrımını izler; harita kenarında çizilmez
func edge_line(wear: float = 0.44) -> void:
	for y in range(8, H - 8):
		for x in range(W):
			var d: float = d_in[y * W + x]
			if d >= 5.0 and d < 6.0: worn(x, y, WHITE, wear)
func zebra_h(x: float, y0: float, y1: float) -> void: # yatay yolu geçen
	for k in range(int((y1 - y0) * U / 8.0)): worn_r(int(x * U) - 16, int(y0 * U) + 3 + k * 8, 32, 5, WHITE, 0.26)
func zebra_v(y: float, x0: float, x1: float) -> void:
	for k in range(int((x1 - x0) * U / 8.0)): worn_r(int(x0 * U) + 3 + k * 8, int(y * U) - 14, 5, 28, WHITE, 0.28)
func arrow(x: float, y: float, dir: int) -> void:
	var ax: int = int(x * U); var ay: int = int(y * U)
	worn_r(ax - 9, ay - 1, 14, 3, WHITE, 0.3) if dir > 0 else worn_r(ax - 5, ay - 1, 14, 3, WHITE, 0.3)
	for k in range(6): worn_r(ax + dir * (6 + k), ay - (5 - k), 1, (5 - k) * 2 + 1, WHITE, 0.3)
func patch(x: float, y: float, w: float, h: float) -> void:
	var x0 := int(x * U); var y0 := int(y * U); var pw := int(w * U); var ph := int(h * U)
	for yy in range(y0, y0 + ph):
		for xx in range(x0, x0 + pw):
			var e: bool = xx == x0 or yy == y0 or xx == x0 + pw - 1 or yy == y0 + ph - 1
			P(xx, yy, Color(0.09, 0.08, 0.10, 0.75) if e else Color(0.17, 0.16, 0.19, 0.55 + hsh(xx, yy, 41) * 0.12))
## Araçların durduğu cepler: scenes.json parkSpot + 2,5 karo aralık
func bays(n: int, x: float, y: float, rows: int = 1, dy: float = 1.45, c: Color = WHITE) -> void:
	for r in range(rows):
		for k in range(n + 1): worn_r(int((x - 1.25 + k * 2.5) * U), int((y - 0.68 + r * dy) * U), 2, 22, c, 0.2)
		for k in range(n): PixelText.draw(im, "P", int((x + k * 2.5) * U) - 4, int((y - 0.28 + r * dy) * U), Color(c.r, c.g, c.b, 0.40), 2)
	worn_r(int((x - 1.25) * U), int((y - 0.70 + rows * dy - (dy - 1.36)) * U), int(n * 2.5 * U) + 2, 2, c, 0.2)
func manhole(x: float, y: float) -> void:
	var cx := int(x * U); var cy := int(y * U)
	for yy in range(-7, 8):
		for xx in range(-7, 8):
			var d: float = sqrt(xx * xx + yy * yy)
			if d <= 7.2: P(cx + xx, cy + yy, Color("#26242b") if d > 6.0 else (Color("#6f6b70") if (xx + yy) % 3 != 0 else Color("#4f4b52")))
			if d > 4.0 and d < 5.0: P(cx + xx, cy + yy, Color("#8a8588"))
func drain(x: float, y_px: int) -> void:
	var x0 := int(x * U)
	R(x0, y_px, 15, 5, Color("#1f1d24"))
	for k in range(1, 14, 2): R(x0 + k, y_px + 1, 1, 3, Color("#77737a"))
func skid(x: float, y: float, r0: float, a0: float, a1: float, sy: float = 0.8) -> void:
	for o in [0, 7]:
		var r: float = r0 + o; var n: int = int(r * absf(a1 - a0))
		for k in range(n):
			var an: float = lerpf(a0, a1, float(k) / n); var fade: float = sin(float(k) / n * PI)
			for w in range(2):
				var px := int(x * U + cos(an) * (r + w)); var py := int(y * U + sin(an) * (r + w) * sy)
				if hsh(px, py, 65) > 0.25: P(px, py, Color(0.07, 0.06, 0.08, 0.34 * fade))
func oil(x: float, y: float, r: float, s: int) -> void:
	blot(x * U, y * U, r, r * 0.6, Color(0.10, 0.09, 0.13, 0.42), s)
	if s % 4 == 0: blot(x * U + 2, y * U - 1, r * 0.4, r * 0.22, Color(0.45, 0.42, 0.62, 0.30), s + 50)
## Toprakta iki tekerlek izi
func ruts(pts: Array) -> void:
	for i in range(0, pts.size() - 3, 2):
		var a := Vector2(pts[i], pts[i + 1]) * U; var b := Vector2(pts[i + 2], pts[i + 3]) * U
		var n := (b - a).normalized().orthogonal(); var k_n: int = int(a.distance_to(b))
		for k in range(k_n):
			var p: Vector2 = a.lerp(b, float(k) / k_n) + n * sin(k * 0.06) * 1.6
			for s in [-9.0, -8.0, -7.0, 7.0, 8.0, 9.0]:
				var q: Vector2 = p + n * s
				if m_at(int(q.x), int(q.y)) in [DIRT, GRAVEL, YARD] and hsh(int(q.x), int(q.y), 66) > 0.25: P(int(q.x), int(q.y), Color(0.20, 0.13, 0.09, 0.26))
## Virajların iç kenarında kırmızı-beyaz bordür
func race_kerbs(r_list: Array) -> void:
	for y in range(H):
		for x in range(W):
			var d: float = d_road[y * W + x]
			if d <= 0.0 or d > 5.0: continue
			for r in r_list:
				var v := Vector2(x - r[0] * U, y - r[1] * U)
				if v.length() < r[2] * U:
					var red: bool = int(floor((x + y * (1 if r[3] > 0 else -1)) / 7.0)) % 2 == 0
					var c: Color = Color("#c43c30") if red else Color("#efe8d8")
					im.set_pixel(x, y, c if d < 4.0 else Color("#4a4048")); veg[y * W + x] = 0
					break
## Korkuluklu köprü kenarı: yol karosunun suyla buluştuğu yer
func bridge(x0: float, y0: float, x1: float, y1: float) -> void:
	var ax := int(x0 * U); var bx := int(x1 * U)
	for y in range(int(y0 * U), int(y1 * U)):
		for k in range(5):
			var c := [Color("#4a4048"), Color("#b9ae9b"), Color("#d9cfba"), Color("#a2978a"), Color("#6d645c")][k] as Color
			if y % 14 == 0: c = c.darkened(0.3)
			im.set_pixel(clampi(ax - 5 + k, 0, W - 1), y, c); im.set_pixel(clampi(bx + 4 - k, 0, W - 1), y, c)
		if y % 14 in [0, 1, 2, 3]:
			for k in [-6, 5]: P((ax if k < 0 else bx) + k, y, Color("#8d8378"))
func wood_bridge(x0: float, y0: float, x1: float, y1: float) -> void:
	for y in range(int(y0 * U), int(y1 * U)):
		for x in range(int(x0 * U), int(x1 * U)):
			var c := Color("#a3764a").lerp(Color("#6f4a2b"), 0.55 if y % 5 == 4 else hsh(0, y / 5, 71) * 0.3)
			if hsh(x / 3, y, 72) > 0.88: c = c.darkened(0.12)
			im.set_pixel(x, y, c); mat[y * W + x] = PLANK; veg[y * W + x] = 0
		for x in [int(x0 * U), int(x1 * U) - 3]:
			for k in range(3): im.set_pixel(x + k, y, [Color("#c4925c"), Color("#8a5a35"), Color("#4a2e1a")][k] if y % 16 > 3 else Color("#d9a86e"))

# --- Bitki yardımcıları -----------------------------------------------------
func tuft(x: int, y: int, s: int) -> void:
	for k in range(3 + s % 3):
		var bx: int = x + k * 2 - 2; var h: int = 2 + int(hsh(s, k, 91) * 4.0)
		for j in range(h): V(bx + (1 if j > 2 and k % 2 == 0 else 0), y - j, 1 + (k + s + j / 2) % 4)
	for k in [-2, 0, 2]: V(x + k, y + 1, 11)
func flower(x: int, y: int, idx: int) -> void:
	for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]: V(x + q.x, y + q.y, 6 + idx % 5)
	V(x, y + 2, 1); V(x + 1, y + 2, 1)
## Budanmış çit: üstü aydınlık, önü koyu, yapraklı
func hedge(x0: float, y0: float, x1: float, y1: float) -> void:
	for y in range(int(y0 * U), int(y1 * U)):
		for x in range(int(x0 * U), int(x1 * U)):
			var front: bool = y > int(y1 * U) - 7
			var h: float = hsh(x / 2, y / 2, 95)
			V(x, y, 11 if front and h < 0.75 else (1 if front or h < 0.45 else (2 if h < 0.8 else 4)))
	for x in range(int(x0 * U), int(x1 * U)): V(x, int(y0 * U), 5 if hsh(x / 2, 1, 96) > 0.3 else 4); V(x, int(y1 * U) - 1, 11)
	for y in range(int(y0 * U), int(y1 * U)): V(int(x0 * U), y, 1); V(int(x1 * U) - 1, y, 11)
## Ekin/lavanta sırası: idx1 gövde, idx2 başak ya da çiçek
func crop_rows(r: Array, step: int, idx1: int, idx2: int) -> void:
	for y in range(int(r[1] * U), int(r[3] * U), step):
		for x in range(int(r[0] * U), int(r[2] * U)):
			if m_at(x, y) == ROAD or d_road[y * W + x] < band_px + 3.0: continue
			var h: int = 3 + int(hsh(x / 2, y, 97) * 4.0)
			for j in range(h): V(x, y - j, idx2 if j >= h - 3 and hsh(x, y - j, 98) > 0.28 else idx1)
			V(x, y + 1, 11)
## Ahşap çit (kışın da görünür, zemine çizilir)
func wood_fence(x0: float, x1: float, y: float, c: Color = Color("#a3764a")) -> void:
	var yy := int(y * U)
	for x in range(int(x0 * U), int(x1 * U)):
		for k in [0, 5]: for j in range(3): _solid(x, yy - 10 + k + j, c.lerp(Color("#fff0d0"), 0.2) if j == 0 else (c if j == 1 else c.darkened(0.35)))
		if x % 16 < 4: for j in range(16): _solid(x, yy - 14 + j, Color("#23150e") if j == 0 or j == 15 else (c.darkened(0.12) if x % 16 < 3 else c.darkened(0.4)))
		P(x, yy + 2, Color(0.07, 0.05, 0.10, 0.30)); P(x, yy + 3, Color(0.07, 0.05, 0.10, 0.18))
func _solid(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H: im.set_pixel(x, y, c); veg[y * W + x] = 0
## Yere/duvara boyanmış yazı resme basılmaz; çevrilebilsin diye data/sign_texts.json'a gider (bkz. SignPainter).
var ground_signs: Array = []
func ground_text(s: String, x: float, y: float, c: Color, sc: int = 1, shadow: bool = false) -> void:
	ground_signs.append({"t": s, "x": int(x * U), "y": int(y * U), "c": "#" + c.to_html(), "scale": sc, "shadow": shadow})
func save_ground_signs() -> void:
	if ground_signs.is_empty(): return
	var path := "res://data/sign_texts.json"
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	var d: Dictionary = all.get("ground", {})
	d[zone] = ground_signs; all["ground"] = d
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(all, "  ", true))

## Dükkan kapılarının önündeki paspaslar; bazı binaların kapısı solda
const DOOR_LEFT := ["b_barber", "b_shoes", "b_furniture", "b_appliances", "b_junk_shack"]
func door_mats(skip: Array = []) -> void:
	for b in scene["buildings"]:
		if b["sprite"] in skip: continue
		var cx: float = b["x"] + b["w"] * (0.24 if b["sprite"] in DOOR_LEFT else 0.5); var y0: int = int((b["y"] + b["h"]) * U) + 2
		for k in range(20):
			for j in range(6): P(int(cx * U) - 10 + k, y0 + j, Color("#5e3229") if j in [0, 5] or k in [0, 19] else (Color("#8f5444") if (k + j) % 3 else Color("#a96a55")))

func _cracks() -> void:
	for i in range(crack_count):
		var x: float = hsh(i, 1, 71) * W; var y: float = hsh(i, 2, 71) * H
		var m0: int = m_at(int(x), int(y))
		if m0 != ROAD and m0 != YARD: continue
		var a: float = hsh(i, 3, 71) * TAU; var tar: bool = m0 == ROAD and i % 3 == 0
		for k in range(14 + int(hsh(i, 4, 71) * 30.0)):
			a += (hsh(i, k, 72) - 0.5) * 1.1; x += cos(a); y += sin(a) * 0.8
			if m_at(int(x), int(y)) != m0: break
			P(int(x), int(y), Color(0.07, 0.06, 0.09, 0.75 if tar else 0.50))
			if tar: P(int(x) + 1, int(y), Color(0.07, 0.06, 0.09, 0.6))
			else: P(int(x), int(y) + 1, Color(1.0, 0.94, 0.82, 0.12))

func _litter() -> void:
	for i in range(litter_count):
		var x := int(hsh(i, 1, 81) * W); var y := int(hsh(i, 2, 81) * H); var m := m_at(x, y)
		if m in [GRASS, WATER] or (m == ROAD and d_in[y * W + x] > 8.0): continue
		var c: Color = [Color("#b98a4a"), Color("#8a6a3a"), Color("#d8cfb8"), Color("#a5583a"), Color("#6c7a86")][i % 5]
		P(x, y, c); P(x + 1, y, c.darkened(0.2)); if i % 3 == 0: P(x, y + 1, c.darkened(0.3))

func _weeds() -> void:
	for i in range(W * H / 95): # çimen dokusu: küçük tutamlar
		var x := int(hsh(i, 1, 101) * W); var y := int(hsh(i, 2, 101) * H)
		if m_at(x, y) != GRASS or m_at(x + 3, y) != GRASS or veg[y * W + x] > 5: continue
		var t: int = 1 if hsh(i, 3, 101) > 0.45 else 2
		V(x, y, t); V(x + 1, y - 1, 5); V(x + 2, y, t); if i % 3 == 0: V(x + 3, y - 1, 4)
	for i in range(weed_count):
		var x := int(hsh(i, 1, 92) * W); var y := int(hsh(i, 2, 92) * H); var m: int = m_at(x, y)
		if veg[y * W + x] > 5: continue
		if m == YARD and i % 2 == 0:
			if i % 4 == 0: x = x / 40 * 40
			else: y = y / 40 * 40
			if m_at(x, y) == YARD and n1.get_noise_2d(x, y) > -0.05: tuft(x, y, i)
		elif m == GRASS and n2.get_noise_2d(x * 0.6, y * 0.6) > 0.0: tuft(x, y, i)
		elif m == DIRT and n2.get_noise_2d(x * 0.6, y * 0.6) > -0.12: tuft(x, y, i)
		elif m == SAND and i % 3 == 0: tuft(x, y, i)
	for i in range(flower_count): # kümeler halinde kır çiçeği
		var cx: float = hsh(i / 6, 1, 103) * W; var cy: float = hsh(i / 6, 2, 103) * H
		var x := int(cx + (hsh(i, 3, 103) - 0.5) * 38.0); var y := int(cy + (hsh(i, 4, 103) - 0.5) * 24.0)
		if m_at(x, y) == GRASS and m_at(x + 1, y + 2) == GRASS: flower(x, y, int(hsh(i / 6, 5, 103) * 5.0))

## Ot ve çimen en alttaki katmanda durur; üstlerindeki zemin pikselleri açılır
func _cut_holes() -> void:
	for y in range(H):
		for x in range(W):
			if veg[y * W + x] > 0 and mat[y * W + x] != GRASS: im.set_pixel(x, y, Color(0, 0, 0, 0))

# --- Gölgeler ---------------------------------------------------------------
const THIN := ["ind_gate", "ind_lotsign", "ind_pennant", "ind_billboard", "ind_pole", "ind_direction", "z_clothesline", "z_totem", "z_swing", "z_scarecrow", "z_banner", "z_crane", "z_sign_town", "z_sign_home", "z_sign_valley", "z_sign_junk"]
const NONE := ["ind_weeds", "ind_fence", "z_reeds", "z_pier", "z_boat", "z_ducks", "z_picket", "z_guardrail", "z_tomato", "z_cabbage", "z_sunflower"]
func _shadows() -> void:
	for p in scene["props"]:
		var n: String = p["sprite"]
		var cx: float = (float(p["x"]) * 32.0 + float(p["w"]) * 0.5) * 0.5; var by: float = float(p.get("sortY", float(p["y"]) * 32.0 + float(p["h"]))) * 0.5
		var w: float = float(p["w"]) * 0.5
		if n in NONE or p.has("only"): continue # yalnızca şenlikte duranların gölgesini oyun çizer
		if n in THIN: _soft(cx, by - 1, w * 0.42, 3.0, 0.20); continue
		if n in ["ind_truck"] or n.begins_with("v_"): # kuş bakışı araçlar
			R(int(cx - w * 0.5) + 2, int(by - float(p["h"]) * 0.5) + 6, int(w) - 1, int(float(p["h"]) * 0.5) - 5, Color(0.07, 0.05, 0.10, 0.34)); continue
		_soft(cx + 2.0, by - 2.0, w * 0.56, clampf(w * 0.16, 4.0, 9.0), 0.40)
	for t in scene["trees"]: _soft(float(t["x"]) * U + 9.0, float(t["y"]) * U + 14.0, 22.0, 9.0, 0.30)
	for l in scene["lamps"]: _soft(float(l["x"]) * U + 9.0, float(l["y"]) * U + 14.0, 6.0, 2.5, 0.35)
	for b in scene["buildings"]:
		var x0 := int(float(b["x"]) * U) - 3; var w := int(float(b["w"]) * U) + 10; var yb := int((float(b["y"]) + float(b["h"])) * U) + 1
		for k in range(6): R(x0 + k / 2, yb + k, w, 1, Color(0.07, 0.05, 0.10, 0.36 - k * 0.055))
func _soft(cx: float, cy: float, rx: float, ry: float, a: float) -> void:
	for y in range(int(cy - ry), int(cy + ry) + 1):
		for x in range(int(cx - rx), int(cx + rx) + 1):
			var d: float = pow((x + 0.5 - cx) / rx, 2) + pow((y + 0.5 - cy) / ry, 2)
			if d < 1.0: P(x, y, Color(0.07, 0.05, 0.10, a if d < 0.6 else a * 0.55))

# --- Kayıt ------------------------------------------------------------------
func _save_veg(se: String) -> void:
	var lut := PackedByteArray(); lut.append_array([0, 0, 0, 0])
	for c in VEG[se]: var q := Color(c); lut.append_array([q.r8, q.g8, q.b8, 255])
	var buf := PackedByteArray(); buf.resize(W * H * 4)
	for i in range(W * H):
		var v: int = veg[i] * 4
		if v == 0: continue
		buf[i * 4] = lut[v]; buf[i * 4 + 1] = lut[v + 1]; buf[i * 4 + 2] = lut[v + 2]; buf[i * 4 + 3] = 255
	Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, buf).save_png("res://assets/sprites/%s_veg_%s.png" % [out_name, se])

func _save_over() -> void:
	var a := Image.create(W, H, false, Image.FORMAT_RGBA8) # sonbahar yaprakları: ağaç diplerinde yoğun
	var cols := [Color("#c8642a"), Color("#d99a34"), Color("#a8442a"), Color("#b8813a")]
	var spots: Array = []
	for i in range(W * H / 900): spots.append(Vector2(hsh(i, 1, 111) * W, hsh(i, 2, 111) * H))
	for t in scene["trees"]:
		for k in range(70):
			var an: float = hsh(k, int(t["x"] * 7), 112) * TAU; var r: float = sqrt(hsh(k, int(t["y"] * 7), 113)) * 34.0
			spots.append(Vector2(t["x"] * U + 8 + cos(an) * r, t["y"] * U + 14 + sin(an) * r * 0.6))
	for i in range(spots.size()):
		var x := int(spots[i].x); var y := int(spots[i].y)
		if x < 1 or y < 1 or x >= W - 2 or y >= H - 2 or m_at(x, y) == WATER: continue
		var c: Color = cols[i % 4]; a.set_pixel(x, y, c); a.set_pixel(x + 1, y, c.darkened(0.12)); if i % 2 == 0: a.set_pixel(x, y + 1, c.darkened(0.25))
	a.save_png("res://assets/sprites/%s_over_autumn.png" % out_name)
	var s := Image.create(W, H, false, Image.FORMAT_RGBA8) # kar: yolda yalnızca kenarda, kaldırım ve toprakta öbek öbek
	for y in range(H):
		for x in range(W):
			var i: int = y * W + x; var m: int = mat[i]
			if m == GRASS or m == WATER: continue
			var k: float = n1.get_noise_2d(x + 900, y) * 1.1 + n2.get_noise_2d(x, y + 900) * 0.7
			if m == ROAD: k -= 0.30 + minf(d_in[i], 30.0) * 0.035 - 0.25
			elif m == PLANK: k -= 0.1
			if k > 0.12: s.set_pixel(x, y, Color(0.93, 0.96, 0.98, 0.94) if k > 0.20 else Color(0.80, 0.88, 0.94, 0.90))
			elif k > 0.06 and hsh(x, y, 115) > 0.5: s.set_pixel(x, y, Color(0.88, 0.93, 0.97, 0.7))
	s.save_png("res://assets/sprites/%s_over_winter.png" % out_name)
