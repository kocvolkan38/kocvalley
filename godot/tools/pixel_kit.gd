extends SceneTree
## Piksel çizim takımı: bölge eşyalarını üreten araçların ortak temeli.
## 1 sanat pikseli = 2 dünya pikseli; dış çizgi binalarla aynı koyu kahverengi.

const OUT := Color("#23150e")
const DIR := "res://assets/sprites/"
const PixelText := preload("res://tools/pixel_text.gd")

var im: Image
var signs: Array = []        ## o an çizilen görselin yazıları
var sign_log: Dictionary = {}  ## görsel adı -> yazılar

## Adı "s_" ile başlayan her çizim fonksiyonunu önek + ad olarak kaydeder.
func render_all(prefix: String, no_outline: Array = [], seasonal: Array = []) -> void:
	for m in get_method_list():
		var n: String = m["name"]
		if not n.begins_with("s_"): continue
		signs = []
		call(n)
		if not signs.is_empty(): sign_log[prefix + n.substr(2)] = signs.map(_measure)
		if not n.substr(2) in no_outline: _outline()
		var path: String = DIR + prefix + n.substr(2)
		if n.substr(2) in seasonal:
			for se in ["spring", "summer", "autumn", "winter"]: season_variant(im, se).save_png(path + "_" + se + ".png")
		else: im.save_png(path + ".png")
	save_signs("sprites", prefix)

## Yeşilleri mevsime çevirir; kışın üst kenarlara kar oturtur.
func season_variant(src: Image, se: String) -> Image:
	var o: Image = src.duplicate()
	if se == "spring": return o
	for y in range(o.get_height()):
		for x in range(o.get_width()):
			var c := src.get_pixel(x, y)
			if c.a < 0.5: continue
			var plant: bool = c.h > 0.16 and c.h < 0.45 and c.s > 0.22
			var petal: bool = c.s > 0.45 and c.v > 0.75 and not plant
			match se:
				"summer":
					if plant: c = Color.from_hsv(c.h, minf(1.0, c.s * 1.08), c.v * 0.92, c.a)
				"autumn":
					if plant: c = Color.from_hsv(lerpf(0.07, 0.14, hsh(x / 2, y / 2, 77)), minf(1.0, c.s * 1.1), minf(1.0, c.v * 1.12), c.a)
					elif petal: c = c.lerp(Color("#a8622e"), 0.55)
				"winter":
					if plant: c = Color.from_hsv(0.30, c.s * 0.35, c.v * 0.85, c.a)
					elif petal: c = c.lerp(Color("#8d8f86"), 0.75)
					var top := 9
					for k in range(1, 4):
						if y - k < 0 or src.get_pixel(x, y - k).a < 0.5: top = k; break
					if top <= 3 and y < o.get_height() * 0.8 and (plant or petal or top == 2) and top > 1: c = Color("#f2f7fb") if top == 2 else Color("#cfdfea")
			o.set_pixel(x, y, c)
	return o

# --- Temel çizim ------------------------------------------------------------
func new_im(w: int, h: int) -> void: im = Image.create(w, h, false, Image.FORMAT_RGBA8)

func P(x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height(): return
	im.set_pixel(x, y, c if c.a >= 0.999 else im.get_pixel(x, y).blend(c))

func R(x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w): P(xx, yy, c)

func L(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var n: int = maxi(1, maxi(absi(x1 - x0), absi(y1 - y0)))
	for i in range(n + 1): P(roundi(lerpf(x0, x1, float(i) / n)), roundi(lerpf(y0, y1, float(i) / n)), c)

func E(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			if pow((x - cx) / rx, 2) + pow((y - cy) / ry, 2) <= 1.0: P(x, y, c)

func up(c: Color, a: float = 0.16) -> Color: return c.lerp(Color("#fff0cf"), a)
func dn(c: Color, a: float = 0.22) -> Color: return c.lerp(Color("#1d1420"), a)
func hsh(x: int, y: int, s: int = 0) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

## Çevrilecek yazı resme basılmaz: yeri ve sığacağı genişlik data/sign_texts.json'a yazılır, oyunda SignPainter basar.
## Rakamlar ve "P" her dilde aynıdır; onlar resimde kalır.
func text(s: String, x: int, y: int, c: Color, room: int = 0) -> void:
	if s == "P" or RegEx.create_from_string("\\p{L}").search(s) == null: PixelText.draw(im, s, x, y, c)
	else:
		var q := {"t": s, "cx": x + PixelText.width(s) / 2, "w": PixelText.width(s), "y": y, "c": c.to_html(c.a < 0.999), "room": room}
		if not signs.has(q): signs.append(q)
## room: levha desenliyse yazının sığacağı genişlik elle verilir
func text_c(s: String, cx: int, y: int, c: Color, room: int = 0) -> void: text(s, cx - PixelText.width(s) / 2, y, c, room)

## Yazının iki yanındaki düz levha alanını ölçer.
func _measure(q: Dictionary) -> Dictionary:
	var x0: int = int(q["cx"]) - int(q["w"]) / 2; var x1: int = x0 + int(q["w"]); var y: int = q["y"]
	if q["room"] > 0: return {"t": q["t"], "cx": q["cx"], "y": y, "x0": int(q["cx"]) - int(q["room"]) / 2, "x1": int(q["cx"]) + int(q["room"]) / 2, "c": "#" + q["c"]}
	var bg := Vector3.ZERO; var n := 0
	for x in range(x0, x1):
		for yy in range(y, y + 5):
			var c := im.get_pixel(clampi(x, 0, im.get_width() - 1), yy); bg += Vector3(c.r, c.g, c.b); n += 1
	bg /= n
	var flat := func(x: int) -> bool:
		if x < 0 or x >= im.get_width(): return false
		var bad := 0
		for yy in range(y, y + 5):
			var c := im.get_pixel(x, yy)
			if c.a < 0.5 or Vector3(c.r, c.g, c.b).distance_to(bg) > 0.30: bad += 1
		return bad < 2
	while flat.call(x0 - 2): x0 -= 1
	while flat.call(x1 + 1): x1 += 1
	return {"t": q["t"], "cx": q["cx"], "y": y, "x0": x0, "x1": x1, "c": "#" + q["c"]}

func save_signs(part: String, prefix: String) -> void:
	var path := "res://data/sign_texts.json"
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	var d: Dictionary = all.get(part, {})
	for k in d.keys():
		if k.begins_with(prefix): d.erase(k)
	for k in sign_log: d[k] = sign_log[k]
	all[part] = d
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(all, "  ", true))

## Üstü ve önü görünen kutu (3/4 bakış)
func box(x: int, y: int, w: int, top: int, front: int, c: Color) -> void:
	R(x, y, w, top, up(c, 0.24)); R(x, y, w, 1, up(c, 0.42))
	R(x, y + top, w, front, c); R(x, y + top, w, 1, dn(c, 0.40))
	R(x, y + top + 1, 1, front - 1, up(c, 0.14)); R(x + w - 1, y + top + 1, 1, front - 1, dn(c, 0.2))
	R(x, y + top + front - 2, w, 2, dn(c, 0.24))

func drum(x: int, y: int, w: int, h: int, c: Color) -> void:
	for xx in range(w):
		var t: float = float(xx) / (w - 1)
		var s: Color = up(c, 0.30) if t > 0.16 and t < 0.34 else (dn(c, 0.34) if t > 0.8 else (dn(c, 0.12) if t > 0.6 or t < 0.08 else c))
		var bow: int = 1 if xx == 0 or xx == w - 1 else 0
		R(x + xx, y + 2, 1, h - 2 - bow, s)
	for ry in [h / 3 + 2, h * 2 / 3 + 1]:
		R(x, y + ry, w, 1, dn(c, 0.42)); R(x + 1, y + ry - 1, w - 3, 1, up(c, 0.2))
	E(x + (w - 1) * 0.5, y + 2, w * 0.5, 2.3, dn(c, 0.42)); E(x + (w - 1) * 0.5, y + 2, w * 0.5 - 1, 1.5, up(c, 0.24))
	P(x + w - 4, y + 2, dn(c, 0.5))

## Yatık lastik yığını (alt kenar yb)
func stack(x: int, yb: int, w: int, n: int) -> void:
	var c := Color("#33323a")
	for i in range(n):
		var y: int = yb - 5 * (i + 1); var o: int = int(hsh(x, i, 4) * 3.0) - 1
		R(x + o + 1, y, w - 2, 5, c); R(x + o, y + 1, w, 3, c)
		R(x + o + 2, y + 1, w - 5, 1, Color("#565560")); R(x + o + 1, y + 4, w - 2, 1, Color("#17161b"))
		for k in range(x + o + 1, x + o + w - 1, 3): P(k, y + 3, Color("#1f1e24"))
		if i == n - 1:
			var cx: float = x + o + (w - 1) * 0.5
			E(cx, y, w * 0.5, 3.6, Color("#45444d")); E(cx, y, w * 0.5 - 1.5, 2.5, Color("#33323a")); E(cx, y + 0.3, w * 0.25, 1.4, Color("#121116"))
			L(int(cx) - w / 3, y - 2, int(cx), y - 3, Color("#6c6b76"))

func wheel(cx: int, cy: int, r: float, rim: Color = Color("#a9afb8")) -> void:
	E(cx, cy, r, r, Color("#2b2a31")); E(cx, cy, r - 1.2, r - 1.2, Color("#3d3c45")); E(cx, cy, r * 0.58, r * 0.58, rim)
	E(cx, cy, r * 0.32, r * 0.32, dn(rim, 0.4)); P(cx, cy, up(rim, 0.4)); P(cx - int(r * 0.6), cy - int(r * 0.6), Color("#66656f"))

func plank(x: int, y: int, w: int, h: int, c: Color) -> void:
	R(x, y, w, h, c); R(x, y, w, 1, up(c, 0.2)); R(x, y + h - 1, w, 1, dn(c, 0.28))
	for k in range(int(w / 6.0)): P(x + 1 + int(hsh(k, y, x) * (w - 2)), y + h / 2, dn(c, 0.18))

func pallet(x: int, y: int, w: int, c: Color = Color("#b58a55")) -> void:
	for k in range(0, w - 3, 5): R(x + k, y, 4, 3, up(c, 0.14 if k % 10 == 0 else 0.04)); R(x + k + 4, y, 1, 3, dn(c, 0.5))
	R(x, y + 3, w, 1, c); R(x, y + 4, w, 2, Color("#3a2416"))
	for k in [x, x + w / 2 - 2, x + w - 4]: R(k, y + 4, 4, 2, dn(c, 0.16))

func post(x: int, y: int, h: int, c: Color = Color("#6e7480"), w: int = 2) -> void:
	R(x, y, w, h, c); R(x, y, 1, h, up(c, 0.3)); R(x - 1, y + h - 2, w + 2, 2, dn(c, 0.3))

func rust(x: int, y: int, w: int, h: int, amt: float, s: int) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if hsh(xx / 2, yy / 2, s) < amt and im.get_pixel(clampi(xx, 0, im.get_width() - 1), clampi(yy, 0, im.get_height() - 1)).a > 0.9:
				P(xx, yy, Color(0.52, 0.27, 0.13, 0.62))

func _outline() -> void:
	var w := im.get_width(); var h := im.get_height()
	var src: Image = im.duplicate()
	for y in range(h):
		for x in range(w):
			if src.get_pixel(x, y).a > 0.5: continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixel(q.x, q.y).a > 0.9:
					im.set_pixel(x, y, OUT); break

func roof(x: int, y: int, w: int, h: int, c: Color) -> void:
	R(x, y, w, h, c); R(x, y, w, 1, up(c, 0.4))
	for k in range(x + 3, x + w, 5): R(k, y + 1, 1, h - 1, dn(c, 0.22)); R(k + 1, y + 1, 1, h - 1, up(c, 0.14))
	R(x - 1, y + h, w + 2, 2, dn(c, 0.45))

func window(x: int, y: int, w: int, h: int) -> void:
	R(x - 1, y - 1, w + 2, h + 2, Color("#4a2e1a")); R(x, y, w, h, Color("#f2b84f")); R(x, y, w, h / 2, Color("#ffd98a")); R(x + w / 2, y, 1, h, Color("#4a2e1a"))
	R(x - 2, y + h + 1, w + 4, 1, Color("#8a5a35"))

func awning(x: int, y: int, w: int, h: int, a: Color, b: Color) -> void:
	for k in range(w):
		var c: Color = a if (k / 5) % 2 == 0 else b
		R(x + k, y, 1, h, c); P(x + k, y, up(c, 0.3)); P(x + k, y + h - 1, dn(c, 0.2))
		if k % 5 in [1, 2, 3]: P(x + k, y + h, dn(c, 0.12))

func sign_board(x: int, y: int, s: String, bg: Color, fg: Color) -> void:
	var w: int = PixelText.width(s) + 8
	R(x - w / 2, y, w, 13, OUT); R(x - w / 2 + 1, y + 1, w - 2, 11, bg); R(x - w / 2 + 1, y + 1, w - 2, 1, up(bg, 0.3)); text_c(s, x, y + 4, fg)

# --- Yaprak kümeleri ----------------------------------------------------------
const GREEN := ["#1f4a2c", "#2f6b35", "#4a9140", "#79bd4f", "#b4de6c"]

## Tepe: blobs = [[cx, cy, rx, ry], …] birleşimi. Küçük yaprak topları arkadan öne dizilir, ışık sol üsttendir.
func foliage(blobs: Array, pal: Array, s: int, puff: float = 4.2, dense: float = 1.0) -> void:
	var x0 := 999.0; var y0 := 999.0; var x1 := -999.0; var y1 := -999.0
	for b in blobs: x0 = minf(x0, b[0] - b[2]); y0 = minf(y0, b[1] - b[3]); x1 = maxf(x1, b[0] + b[2]); y1 = maxf(y1, b[1] + b[3])
	var c: Array = pal.map(func(q: Variant) -> Color: return Color(q))
	var inside := func(x: float, y: float, g: float) -> bool:
		for b in blobs: if Vector2((x - b[0]) / (b[2] + g), (y - b[1]) / (b[3] + g)).length_squared() <= 1.0: return true
		return false
	if dense >= 1.0:
		for y in range(int(y0), int(y1) + 1): for x in range(int(x0), int(x1) + 1): if inside.call(x + 0.5, y + 0.5, -puff * 0.45): P(x, y, c[0])
	var pts: Array = []
	var step: float = puff * 0.92
	var iy := 0
	var y: float = y0
	while y <= y1 + 1.0:
		var x: float = x0 + (step * 0.5 if iy % 2 == 1 else 0.0)
		var ix := 0
		while x <= x1 + 1.0:
			var px: float = x + (hsh(ix, iy, s) - 0.5) * step * 0.9; var py: float = y + (hsh(ix, iy, s + 5) - 0.5) * step * 0.7
			if inside.call(px, py, -puff * 0.55) and hsh(ix, iy, s + 9) < dense: pts.append([px, py, puff * (0.78 + hsh(ix, iy, s + 3) * 0.42)])
			x += step; ix += 1
		y += step * 0.8; iy += 1
	pts.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	var mid := Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5); var half := Vector2(maxf(1.0, (x1 - x0) * 0.5), maxf(1.0, (y1 - y0) * 0.5))
	for q in pts:
		var l: float = (mid.x - q[0]) / half.x * 0.45 + (mid.y - q[1]) / half.y * 0.75 + (hsh(int(q[0]), int(q[1]), s + 11) - 0.5) * 0.4
		var k: int = 2 if l > 0.28 else (1 if l > -0.34 else 0)
		for yy in range(int(q[1] - q[2]) - 1, int(q[1] + q[2]) + 2):
			for xx in range(int(q[0] - q[2]) - 1, int(q[0] + q[2]) + 2):
				var d := Vector2((xx + 0.5 - q[0]) / q[2], (yy + 0.5 - q[1]) / (q[2] * 0.86))
				if d.length() > 0.86 + hsh(xx, yy, s + 13) * 0.26: continue
				var lit: float = -d.x * 0.5 - d.y * 0.8 + (hsh(xx, yy, s + 17) - 0.5) * 0.34
				P(xx, yy, c[k + 2] if lit > 0.42 else (c[k + 1] if lit > -0.3 else c[k]))

## Yaprak aralarına serpilen çiçek ya da meyve: 2×2, sol üstü parlak.
func dots(blobs: Array, colors: Array, n: int, s: int, big: bool = true) -> void:
	var got := 0
	for i in range(n * 12):
		if got >= n: return
		var b: Array = blobs[int(hsh(i, 1, s) * blobs.size()) % blobs.size()]
		var a: float = hsh(i, 2, s) * TAU; var r: float = sqrt(hsh(i, 3, s)) * 0.86
		var x := int(b[0] + cos(a) * r * b[2]); var y := int(b[1] + sin(a) * r * b[3])
		if x < 1 or y < 1 or x > im.get_width() - 3 or y > im.get_height() - 3 or im.get_pixel(x, y).a < 0.5: continue
		var c := Color(colors[i % colors.size()])
		P(x, y, up(c, 0.4)); if big: P(x + 1, y, c); P(x, y + 1, c); P(x + 1, y + 1, dn(c, 0.22))
		got += 1
