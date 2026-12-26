class_name PetArt
extends RefCounted
## Sokak ve bahçe hayvanları: kedi, köpek, güvercin, martı ve tavuk. Sanat pikseli insanlarla aynıdır (1 = 2 dünya pikseli).
## Kare 24×18, 48×36 basılır; ayaklar 17. satırdadır.

const DRAW := Vector2(48, 36)
const FOOT := Vector2(24, 34)
const INK := Color("#23150e")

## Bölgelerde gezen hayvanlar: tür, ad, postu, deseni ve evi (karo). Hepsi çimde ya da toprakta yaşar, asfalta inmez (GROUND).
const HOMES := {
	"home_yard": [["cat", "Pamuk", "#f0e6d6", "calico", 14.0, 17.6], ["dog", "Karabaş", "#d9b078", "kangal", 23.6, 21.4], ["hen", "", "#f0e6d6", "", 22.1, 23.6], ["hen", "", "#a85a34", "", 23.4, 25.4], ["hen", "", "#3a2c26", "", 26.9, 23.2]],
	"town_center": [["cat", "Tekir", "#a08a6a", "tabby", 5.0, 28.6], ["cat", "Duman", "#8a90a0", "", 42.0, 27.5], ["dog", "Pati", "#c99a5b", "patch", 22.0, 27.5], ["dog", "Boncuk", "#8a6a4a", "patch", 12.0, 37.3]],
	"industrial_zone": [["cat", "Gres", "#23252d", "tuxedo", 12.0, 41.8], ["dog", "Kontak", "#6a4a34", "patch", 52.0, 41.8]],
	"valley_highway": [["cat", "Zeytin", "#3a3a40", "tuxedo", 19.0, 27.0], ["dog", "Çakıl", "#a89a88", "kangal", 39.0, 27.0]],
	"hurdalik": [["dog", "Pas", "#a8623a", "kangal", 12.0, 22.0], ["cat", "Somun", "#d8823c", "tabby", 32.0, 21.0]]
}
## Başıboş hayvanın basabildiği karolar; kuşlar kaldırıma ve betona da konar.
const GROUND: Array[String] = ["grass", "dirt", "sand"]
const PERCH: Array[String] = ["grass", "dirt", "sand", "sidewalk", "concrete"]
## Kaldırımda tasmalı köpek gezdirenler: bölge -> yürüyüş yolunun sırası, köpeğin postu ve deseni.
const WALKERS := {
	"town_center": [[0, "#d9b078", "patch"], [3, "#3a2c26", "patch"], [4, "#e8dcc8", "kangal"]], "home_yard": [[0, "#a8623a", "patch"]], "industrial_zone": [[2, "#8a6a4a", "kangal"]]
}

## Tasma: elden boyuna sarkan ince ip.
static func draw_leash(ci: CanvasItem, hand: Vector2, neck: Vector2) -> void:
	var pts := PackedVector2Array(); var sag: float = clampf(44.0 - hand.distance_to(neck), 2.0, 7.0)
	for i in range(7):
		var t: float = i / 6.0
		pts.append((hand.lerp(neck, t) + Vector2(0, sin(t * PI) * sag)).round())
	ci.draw_polyline(pts, INK, 4.0); ci.draw_polyline(pts, Color("#c8402f"), 2.0)

static func _up(c: Color, t: float) -> Color: return c.lerp(Color("#fff0cf"), t)
static func _dn(c: Color, t: float) -> Color: return c.lerp(Color("#1d1420"), t)
static var im: Image
static func _p(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < 24 and y < 18: im.set_pixel(x, y, c)
static func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	im.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(0, 0, 24, 18)), c)

static var _cache: Dictionary = {}

## pose: walk (4 kare), sit (2 kare), sleep (2 kare)
static func tex(kind: String, coat: String, mark: String, left: bool, frame: int, pose: String) -> Texture2D:
	var f: int = posmod(frame, 4 if pose == "walk" else 2)
	var key := "%s%s%s%s%d%s" % [kind, coat, mark, left, f, pose]
	if _cache.has(key): return _cache[key]
	im = Image.create(24, 18, false, Image.FORMAT_RGBA8)
	var c := Color(coat)
	match kind:
		"cat": _cat(c, mark, f, pose)
		"dog": _dog(c, mark, f, pose)
		"hen": _hen(c, f, pose)
		_: _bird(c, kind, f, pose)
	var src: Image = im.duplicate()
	for y in range(18):
		for x in range(24):
			if src.get_pixel(x, y).a > 0.1: continue
			if (x > 0 and src.get_pixel(x - 1, y).a > 0.5) or (x < 23 and src.get_pixel(x + 1, y).a > 0.5) or (y > 0 and src.get_pixel(x, y - 1).a > 0.5) or (y < 17 and src.get_pixel(x, y + 1).a > 0.5): im.set_pixel(x, y, INK)
	if left: im.flip_x()
	var out := Image.create(24, 18, false, Image.FORMAT_RGBA8)
	var w: int = 7 if kind in ["pigeon", "gull", "hen"] else 15
	out.fill_rect(Rect2i(12 - w / 2, 16, w, 2), Color(0.08, 0.05, 0.06, 0.26))
	out.blend_rect(im, Rect2i(0, 0, 24, 18), Vector2i.ZERO)
	_cache[key] = ImageTexture.create_from_image(out)
	return _cache[key]

static func draw(ci: CanvasItem, pet: Dictionary) -> void:
	var pose: String = "walk"
	if str(pet.get("pose", "")) != "": pose = str(pet["pose"])
	elif float(pet["sit"]) > 0.0: pose = "sit"
	var at := Vector2(float(pet["x"]), float(pet["y"]) - float(pet.get("z", 0.0)))
	ci.draw_texture_rect(tex(str(pet["kind"]), str(pet["coat"]), str(pet.get("mark", "")), str(pet["dir"]) == "left", int(pet["phase"]), pose), Rect2((at - FOOT).round(), DRAW), false)

static func _legs(xs: Array, y: int, h: int, c: Color, f: int, sock: Color) -> void:
	var sw: Array = [[0, 0, 0, 0], [1, -1, -1, 1], [0, 0, 0, 0], [-1, 1, 1, -1]][f]
	for k in range(4):
		var cc: Color = c if k % 2 == 0 else _dn(c, 0.26)
		var lift: int = 1 if (f == 1 and k in [1, 2]) or (f == 3 and k in [0, 3]) else 0
		_r(int(xs[k]) + int(sw[k]), y, 2, h - lift, cc); _r(int(xs[k]) + int(sw[k]), y + h - lift - 1, 2, 1, sock if k % 2 == 0 else _dn(sock, 0.2))

static func _cat(c: Color, m: String, f: int, pose: String) -> void:
	var hi := _up(c, 0.28); var lo := _dn(c, 0.22); var belly: Color = Color("#f4ece0") if m in ["tuxedo", "calico", "tabby"] else hi
	if pose == "sleep":
		_r(6, 11, 12, 5, c); _r(7, 10, 9, 1, hi); _r(5, 13, 1, 3, c); _r(6, 15, 12, 1, lo); _r(14, 10, 5, 5, c); _p(14, 9, c); _p(18, 9, c); _r(15, 13, 1, 1, INK); _r(17, 13, 1, 1, INK); _r(7, 15, 8, 1, hi)
		if m == "tabby": for x in [8, 10, 12]: _r(x, 10 + f, 1, 3, lo)
		if m == "calico": _r(8, 11, 4, 3, Color("#d8823c")); _r(12, 10, 2, 2, Color("#3a2c26"))
		return
	if pose == "sit":
		_r(9, 9, 6, 7, c); _r(8, 12, 7, 4, c); _r(9, 9, 1, 6, lo); _r(12, 10, 2, 5, belly); _r(11, 15, 5, 1, belly)
		_r(4, 15 - f, 4, 1, lo); _r(4, 13 - f, 1, 2, lo) if f == 1 else _r(4, 14, 1, 1, lo)
		_cat_head(12, 3, c, hi, lo, belly, m)
	else:
		_legs([7, 9, 14, 16], 12, 4, c, f, belly if m == "tuxedo" else lo)
		_r(6, 8, 12, 5, c); _r(7, 8, 9, 1, hi); _r(7, 12, 10, 1, belly)
		_r(3, 3 + (f % 2), 2, 5, c); _r(4, 7, 3, 2, c); _p(3, 2 + (f % 2), hi)
		_cat_head(16, 4, c, hi, lo, belly, m)
		if m == "tabby": for x in [8, 10, 12, 14]: _r(x, 8, 1, 3, lo)
		if m == "calico": _r(8, 8, 4, 3, Color("#d8823c")); _r(13, 9, 3, 2, Color("#3a2c26"))

static func _cat_head(x: int, y: int, c: Color, hi: Color, lo: Color, belly: Color, m: String) -> void:
	_r(x, y + 1, 7, 5, c); _p(x, y, c); _p(x + 1, y, c); _p(x + 5, y, c); _p(x + 6, y, c); _p(x, y - 1, c); _p(x + 6, y - 1, lo); _p(x + 1, y, Color("#e8a0a0"))
	_r(x + 1, y + 1, 4, 1, hi); _p(x + 2, y + 3, Color("#7fb04a")); _p(x + 5, y + 3, Color("#7fb04a")); _p(x + 2, y + 4, INK); _p(x + 5, y + 4, INK)
	_r(x + 3, y + 5, 3, 1, belly); _p(x + 4, y + 4, Color("#e08080"))
	if m == "tabby": _p(x + 2, y + 1, lo); _p(x + 4, y + 1, lo)
	if m == "calico": _r(x, y, 3, 3, Color("#d8823c")); _p(x + 2, y + 3, Color("#7fb04a"))

static func _dog(c: Color, m: String, f: int, pose: String) -> void:
	var hi := _up(c, 0.26); var lo := _dn(c, 0.22); var mask: Color = Color("#3a2a24") if m == "kangal" else lo; var white := Color("#f4ece0")
	if pose == "sleep":
		_r(4, 11, 15, 5, c); _r(5, 10, 10, 1, hi); _r(4, 15, 15, 1, lo); _r(16, 11, 6, 4, c); _r(20, 13, 3, 2, mask); _r(16, 10, 2, 4, mask); _p(19, 12, INK); _r(2, 14, 3, 1, c)
		return
	if pose == "sit":
		_r(8, 8, 7, 8, c); _r(6, 12, 8, 4, c); _r(8, 8, 1, 7, lo); _r(13, 9, 2, 7, white if m == "patch" else hi); _r(12, 15, 5, 1, hi); _r(3, 14 - f, 3, 2, c); _r(2, 13 - f * 2, 2, 2, hi)
		_dog_head(12, 1, c, hi, mask, white, m)
	else:
		_legs([6, 8, 14, 16], 11, 5, c, f, white if m == "patch" else lo)
		_r(5, 7, 13, 5, c); _r(6, 7, 10, 1, hi); _r(6, 11, 11, 1, lo); _r(15, 5, 4, 5, c)
		if m == "kangal": _r(2, 3, 3, 2, c); _r(2, 5, 2, 2, c); _r(4, 6, 2, 2, c); _p(4, 4, hi)
		else: _r(2, 4 + f % 2, 2, 3, c); _r(3, 6, 3, 2, c)
		if m == "patch": _r(8, 7, 4, 3, white); _r(16, 8, 2, 3, white)
		_dog_head(16, 1, c, hi, mask, white, m)
	_r(14 if pose == "sit" else 16, 8, 4, 1, Color("#c8402f"))

static func _dog_head(x: int, y: int, c: Color, hi: Color, mask: Color, white: Color, m: String) -> void:
	_r(x, y + 1, 6, 6, c); _r(x + 1, y + 1, 4, 1, hi); _r(x + 5, y + 4, 3, 3, mask if m == "kangal" else (white if m == "patch" else hi)); _p(x + 7, y + 4, INK); _r(x + 5, y + 6, 2, 1, Color("#e07070"))
	_r(x - 1, y + 2, 2, 4, mask); _p(x, y + 1, mask); _p(x + 4, y + 3, INK); _p(x + 4, y + 2, hi)

static func _hen(c: Color, f: int, pose: String) -> void:
	var peck: bool = pose != "walk" and f == 1
	_r(8, 9, 8, 5, c); _r(9, 14, 5, 1, _dn(c, 0.2)); _r(6, 6, 3, 5, _dn(c, 0.15)); _r(7, 5, 2, 2, c); _r(10, 10, 4, 3, _dn(c, 0.18)); _r(9, 9, 5, 1, _up(c, 0.3))
	var hy: int = 10 if peck else 4
	_r(14, hy + (2 if not peck else 0), 3, 5 if not peck else 3, c); _r(14, hy, 4, 3, c); _r(14, hy - 1, 3, 1, Color("#d8302a")); _p(18, hy + 1, Color("#f0a030")); _p(16, hy + 1, INK); _r(17, hy + 2, 1, 2, Color("#d8302a"))
	var s: int = [0, 1, 0, -1][f] if pose == "walk" else 0
	_r(10 + s, 15, 1, 2, Color("#f0a030")); _r(13 - s, 15, 1, 2, Color("#f0a030"))

static func _bird(c: Color, kind: String, f: int, pose: String) -> void:
	var lo := _dn(c, 0.22); var hi := _up(c, 0.3)
	if pose == "fly":
		_r(8, 9, 7, 3, c); _r(15, 8, 3, 3, c); _p(18, 9, Color("#f0a030")); _p(16, 8, INK); _r(6, 10, 2, 1, lo)
		if f % 2 == 0: _r(9, 3, 4, 6, hi); _r(8, 2, 3, 2, lo)
		else: _r(8, 12, 4, 4, lo)
		return
	var peck: bool = pose != "walk" and f == 1
	_r(8, 11, 7, 4, c); _r(6, 12, 3, 2, lo); _r(9, 11, 4, 1, hi); _r(9, 13, 4, 1, lo)
	var hy: int = 12 if peck else 8
	_r(14, hy, 3, 3, c if kind != "gull" else Color("#f6f4ee")); if not peck: _r(14, 10, 2, 2, Color("#5a9a7a") if kind == "pigeon" else c)
	_p(17, hy + 1, Color("#f0a030")); _p(15, hy, INK)
	_r(10, 15, 1, 2, Color("#e07a50")); _r(12, 15, 1, 2, Color("#e07a50"))
