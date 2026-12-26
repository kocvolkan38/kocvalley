class_name SignPainter
extends RefCounted
## Dünyadaki bütün yazıları seçili dilde basar:
##  - dükkan tabelaları (scenes.json "sign", catalog.json BUSINESS_TYPE_INFO "sign")
##  - eşyaların üstündeki yazılar ve yer yazıları (data/sign_texts.json; tools/generate_*_props.gd üretir)
## Kaynak metin Türkçedir, çeviride msgctxt "sign" kullanılır. Uzun çeviri önce küçük yüze, sonra iki satıra iner.

const BG := "res://assets/ui/signs/%s.png"
const EDGE := 6        ## zemin resminde sabit kalan kenar
const CREAM := Color("#fff3d6")
const INK := Color("#2f1c10")
const VACANT := {"trade": "rent", "text": "KİRALIK", "sub": "VEYA SATILIK"}

static var _cache: Dictionary = {}
static var _data: Dictionary = {}

static func clear() -> void: _cache.clear()

static func data() -> Dictionary:
	if _data.is_empty(): _data = JSON.parse_string(FileAccess.get_file_as_string("res://data/sign_texts.json"))
	return _data

static func say(text: String) -> String: return Loc.t(text, "sign")

# --- Dükkan tabelaları ------------------------------------------------------
## Her iş kolunun levhası: [yazının solu, sağdaki süs payı, yazı rengi, gölge rengi]
const TRADES := {
	"market": [28, 5, "#fff3d6", "#174a22"], "barber": [32, 9, "#1c4a7c", "#c9dcec"], "clothes": [27, 9, "#fff3f8", "#7a1f46"], "racewear": [29, 13, "#ffe08a", "#7a1a14"], "shoes": [30, 5, "#ffe9bd", "#4a2b1a"],
	"restaurant": [29, 9, "#ffe9bd", "#5c1f14"], "cafe": [30, 11, "#fff3d6", "#154a32"], "furniture": [29, 5, "#ffd98a", "#3b2012"], "appliances": [26, 4, "#ffffff", "#164a78"],
	"workshop": [30, 12, "#ffe08a", "#0e2a46"], "rival": [29, 4, "#fff3d6", "#2f1c10"], "bolt": [30, 11, "#fff3d6", "#6a130f"], "parts": [27, 11, "#ffd98a", "#0c1c30"],
	"electric": [31, 4, "#ffe08a", "#0a3834"], "paint": [32, 4, "#6a2a98", "#e4cdf0"], "body": [31, 5, "#ffb070", "#17141e"], "neon": [28, 16, "#ff8ae0", "#5a1450"],
	"turbo": [31, 17, "#ffb04a", "#5a1410"], "fuel": [30, 4, "#ffffff", "#6a130f"], "scrap": [28, 5, "#ffe9bd", "#3b1f10"], "wash": [26, 6, "#ffffff", "#125a80"],
	"battery": [28, 4, "#2a2832", "#ffe08a"], "toast": [28, 4, "#ffe08a", "#40200e"], "kiosk": [30, 4, "#fff3d6", "#6a130f"], "vinyl": [28, 10, "#8af6ff", "#10405a"], "gallery": [30, 4, "#ffe08a", "#0e2a46"]
}
## Gece ışıldayan tabelalar ve ışık renkleri
const LIT := {"market": "#7be07b", "clothes": "#ff79b0", "racewear": "#ff6a4a", "appliances": "#7cc8ff", "bolt": "#ff6a4a", "electric": "#ffd24d", "paint": "#c88aff", "neon": "#ff3cc8", "turbo": "#ff4b3e", "fuel": "#ff6a4a", "wash": "#7cd8ff", "vinyl": "#36f5ff", "kiosk": "#ff8a5a"}
const LEFT := 32        ## görselin simgeli sol parçası; orta 8, sağ 16 piksel
const MID := 8
const RIGHT := 16

## sign: {trade, text, sub, glow}; max_w: sanat pikseli olarak en geniş ölçü. Tabelası olmayan bina için boş sözlük.
static func building(sign: Dictionary, max_w: int) -> Texture2D:
	var key := "b|%d|%s|%s|%s|%s" % [max_w, sign.get("trade"), sign["text"], sign.get("sub", ""), sign.get("glow", "")]
	if not _cache.has(key): _cache[key] = ImageTexture.create_from_image(_paint_rent(sign) if sign["trade"] == "rent" else _paint(sign, max_w))
	return _cache[key]

static func _paint(sign: Dictionary, max_w: int) -> Image:
	var spec: Array = TRADES[sign["trade"]]
	var text := say(sign["text"]); var sub: String = say(sign["sub"]) if sign.has("sub") else ""
	var room: int = max_w - int(spec[0]) - int(spec[1]) - 2
	# Önce büyük harf tek satır, sonra iki satır logo, sonra küçük harf
	var one: Array = [[text, "main"]]
	if sub != "": one.append([sub, "small"])
	var lines: Array = one
	if _wide(one) > room:
		var small: Array = [[text, "small"]]
		if sub != "": small.append([sub, "small"])
		var two: Array = _split(text, "main"); var tiny: Array = _split(text, "small")
		if two.size() == 2 and _wide(two) <= room: lines = two
		elif _wide(small) <= room: lines = small
		else:
			lines = tiny
			for l in lines: l[0] = _cut(l[0], l[1], room)
	var tw: int = _wide(lines)
	var src := _rgba(load(BG % ("t_" + str(sign["trade"])))); var sh := src.get_height()
	var w: int = maxi(src.get_width(), int(spec[0]) + tw + int(spec[1]) + 2)
	var im := Image.create(w, sh, false, Image.FORMAT_RGBA8)
	im.blit_rect(src, Rect2i(0, 0, LEFT, sh), Vector2i.ZERO)
	for x in range(LEFT, w - RIGHT, MID): im.blit_rect(src, Rect2i(LEFT, 0, MID, sh), Vector2i(x, 0))
	im.blit_rect(src, Rect2i(LEFT + MID, 0, RIGHT, sh), Vector2i(w - RIGHT, 0))
	var h: int = -2
	for l in lines: h += PixelFont.cap_height(l[1]) + 2
	var y: int = 17 - h / 2
	var left: int = int(spec[0]); var span: int = w - left - int(spec[1])
	for l in lines:
		_letters(im, l[0], left + (span - PixelFont.width(l[0], l[1])) / 2, y, l[1], Color(spec[2]), Color(spec[3]))
		y += PixelFont.cap_height(l[1]) + 2
	if sign.has("glow"): _halo(im, Color(str(sign["glow"])))
	return im

## Kabartma harf: alt ve sağda koyu kenar, üstte ışık.
static func _letters(im: Image, t: String, x: int, y: int, face: String, fg: Color, shade: Color) -> void:
	for o in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]: PixelFont.blit(im, t, x + o.x, y + o.y, shade, face)
	PixelFont.blit(im, t, x, y, fg, face)

## Neon çerçeve alan dükkanın tabelası dıştan ışıldar.
static func _halo(im: Image, c: Color) -> void:
	var src: Image = im.duplicate()
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			if src.get_pixel(x, y).a > 0.3: continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x >= 0 and q.y >= 0 and q.x < im.get_width() and q.y < im.get_height() and src.get_pixelv(q).a > 0.5: im.set_pixel(x, y, c); break

static func _paint_rent(sign: Dictionary) -> Image:
	var lines: Array = [[say(sign["text"]), "main"], [say(sign["sub"]), "small"]]
	var im := _board("rent", _wide(lines) + 12, 26)
	var y: int = 6
	for l in lines:
		PixelFont.blit(im, l[0], (im.get_width() - PixelFont.width(l[0], l[1])) / 2, y, INK, l[1])
		y += PixelFont.cap_height(l[1]) + 2
	return im

static func _wide(lines: Array) -> int:
	var w := 0
	for l in lines: w = maxi(w, PixelFont.width(l[0], l[1]))
	return w

## Ortaya en yakın boşluktan ikiye böler.
static func _split(t: String, face: String) -> Array:
	var best := -1
	for i in range(t.length()):
		if t[i] == " " and (best < 0 or absi(i * 2 - t.length()) < absi(best * 2 - t.length())): best = i
	return [[t, face]] if best < 0 else [[t.left(best), face], [t.substr(best + 1), face]]

static func _cut(t: String, face: String, room: int) -> String:
	if PixelFont.width(t, face) <= room: return t
	while t.length() > 1 and PixelFont.width(t + ".", face) > room: t = t.left(-1).strip_edges()
	return t + "."

static func _rgba(tex: Texture2D) -> Image:
	var im := tex.get_image()
	if im == null: return null
	if im.is_compressed(): im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	return im

## Zemini istenen ölçüye büyütür.
static func _board(style: String, w: int, h: int) -> Image:
	var src := _rgba(load(BG % style)); var sw := src.get_width(); var sh := src.get_height()
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w): im.set_pixel(x, y, src.get_pixel(_map(x, w, sw), _map(y, h, sh)))
	return im

static func _map(i: int, n: int, s: int) -> int:
	var e: int = mini(EDGE, (s - 1) / 2)
	if i < e: return i
	if i >= n - e: return s - (n - i)
	return e + (i - e) % (s - e * 2)

# --- Eşya üstü yazılar ------------------------------------------------------
## Boş çizilmiş levhanın üstüne yazıyı basar. Yazısı olmayan görsel aynen döner.
static func localize(sprite: String, tex: Texture2D) -> Texture2D:
	var all: Dictionary = data().get("sprites", {})
	var key := sprite
	for se in ["_spring", "_summer", "_autumn", "_winter"]: key = key.trim_suffix(se)
	if not all.has(key): return tex
	var im := _rgba(tex)
	if im == null: return tex
	for q in all[key]:
		var x0 := int(q["x0"]); var x1 := int(q["x1"])
		var t := _cut(say(q["t"]), "small", x1 - x0)
		var w: int = PixelFont.width(t, "small")
		PixelFont.blit(im, t, clampi(int(q["cx"]) - w / 2, x0, maxi(x0, x1 - w)), int(q["y"]), Color(str(q["c"])), "small")
	return ImageTexture.create_from_image(im)

## Yere ya da duvara boyanmış yazı (2 kat çizilir).
static func paint(text: String, scale: int, shadow: bool) -> Texture2D:
	var t := say(text); var key := "p|%s|%d|%s" % [text, scale, shadow]
	if not _cache.has(key):
		var im := Image.create(PixelFont.width(t, "small") * scale + 2, 10 * scale, false, Image.FORMAT_RGBA8)
		if shadow: PixelFont.blit(im, t, 1, 2 * scale + 1, Color(0.1, 0.07, 0.12, 0.8), "small", scale)
		PixelFont.blit(im, t, 0, 2 * scale, Color.WHITE, "small", scale)
		_cache[key] = ImageTexture.create_from_image(im)
	return _cache[key]

static func draw_ground_texts(ci: CanvasItem, scene_id: String) -> void:
	for g in data().get("ground", {}).get(scene_id, []):
		var tex := paint(g["t"], int(g["scale"]), bool(g["shadow"]))
		ci.draw_texture_rect(tex, Rect2(Vector2(float(g["x"]), float(g["y"]) - 2.0 * float(g["scale"])) * 2.0, tex.get_size() * 2.0), false, Color(str(g["c"])))
