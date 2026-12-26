class_name PersonArt
extends RefCounted
## Bütün insanlar tek yerden çizilir: oyuncu, kasabalılar, yayalar, kalabalık ve konuşma portreleri.
## Dünya karesi 20×30 sanat pikselidir ve 40×60 basılır (1 sanat pikseli = 2 dünya pikseli).
## Görünüm sözlüğü (look): skin, hair, style, beard, hat, hatc, glasses, top, shirt, accent, coat, coatc, bottom, pants, shoe, gloves, glovec, neck, neckc, fem.
## coat üstün üstüne giyilir: altındaki parçanın rengi yakada görünür. Kasabalılarda mont doğrudan top alanına da yazılabilir.

const SIZE := Vector2i(20, 30)
const DRAW := Vector2(40, 60)
const FOOT := Vector2(20, 54)      ## Çizim köşesinden ayak noktasına
const PORTRAIT := Vector2i(64, 58)
const INK := Color("#23150e")

const STYLES := ["short", "fade", "side", "spiky", "messy", "curly", "mullet", "long", "bun", "pony", "bob", "bald"]
const TOPS := ["tshirt", "ringer", "racetee", "teamtee", "longsleeve", "shirt", "plain", "pitshirt", "hoodie", "jacket", "leather", "racing", "parka", "overall", "racesuit", "vest", "apron", "suit"]
const HATS := ["none", "cap", "cap_back", "beanie", "bandana", "kasket", "scarf", "headphones", "helmet", "openhelmet"]
const COVER := ["cap", "cap_back", "beanie", "bandana", "kasket", "scarf", "helmet", "openhelmet"]   ## saçın tepesini örtenler

## Kasabalıların görünümü. Yazılmayan alan sıradan görünümden gelir.
const LOOKS := {
	"hasan_usta": {"skin": "#dba982", "hair": "#c2c0ba", "style": "short", "beard": "mustache", "hat": "kasket", "hatc": "#5a5348", "top": "overall", "shirt": "#e6ddc8", "accent": "#415a77", "pants": "#415a77", "shoe": "#3f2a1c"},
	"simsek_usta": {"skin": "#deb08a", "hair": "#29221d", "style": "side", "beard": "goatee", "top": "racing", "shirt": "#b53a32", "accent": "#f2c230", "pants": "#22242a", "shoe": "#1c1c22"},
	"ayse_abla": {"skin": "#f0c8a8", "hair": "#6a3a24", "style": "bun", "fem": true, "hat": "scarf", "hatc": "#d8576a", "top": "apron", "shirt": "#d97b54", "accent": "#f6efdf", "bottom": "skirt", "pants": "#6a3f5a", "shoe": "#5a3626"},
	"bakkal_ahmet": {"skin": "#e6ba94", "hair": "#5c4b3b", "style": "bald", "beard": "mustache", "glasses": "clear", "top": "apron", "shirt": "#e8e2d2", "accent": "#4a8552", "pants": "#363b42", "shoe": "#3f2a1c"},
	"memo_satici": {"skin": "#cf9a70", "hair": "#26201c", "style": "curly", "beard": "stubble", "hat": "bandana", "hatc": "#c8402f", "top": "vest", "shirt": "#f0e6d0", "accent": "#d9a438", "pants": "#333640", "shoe": "#6a4326"},
	"galerici_selim": {"skin": "#e5b792", "hair": "#2a2320", "style": "side", "beard": "none", "glasses": "shades", "top": "suit", "shirt": "#6d4c8c", "accent": "#f2c230", "pants": "#4a3462", "shoe": "#1b1a20"},
	"yarisci_emre": {"skin": "#e0b490", "hair": "#b8342c", "style": "spiky", "beard": "stubble", "top": "leather", "shirt": "#22262e", "accent": "#e8e4da", "pants": "#2c3a58", "shoe": "#e8e4da"},
	"muhtar_kemal": {"skin": "#e3b896", "hair": "#d6d3cc", "style": "side", "beard": "mustache", "hat": "kasket", "hatc": "#6b533b", "glasses": "clear", "top": "suit", "shirt": "#6b533b", "accent": "#a83a34", "pants": "#3a342d", "shoe": "#2a1d15"},
	"hurdaci_riza": {"skin": "#c8936a", "hair": "#8c857d", "style": "messy", "beard": "full_beard", "hat": "beanie", "hatc": "#8a4f2c", "top": "vest", "shirt": "#8f8468", "accent": "#5a4630", "pants": "#3a3a34", "shoe": "#33241a"},
	"berber_salih": {"skin": "#edc19c", "hair": "#1f1a18", "style": "fade", "beard": "goatee", "top": "shirt", "shirt": "#f0f4f8", "accent": "#3f8fb0", "pants": "#293241", "shoe": "#7a3a28"},
	"terzi_seda": {"skin": "#f5ccb0", "hair": "#4a2b1f", "style": "bob", "fem": true, "glasses": "clear", "top": "longsleeve", "shirt": "#c94c76", "accent": "#f6d9a0", "bottom": "skirt", "pants": "#2c3040", "shoe": "#c94c76"},
	"parcaci_tarik": {"skin": "#d9a47c", "hair": "#221d1a", "style": "short", "beard": "full_beard", "hat": "cap", "hatc": "#d97724", "top": "vest", "shirt": "#e2dccd", "accent": "#d97724", "pants": "#252b36", "shoe": "#5a3a24"},
	"driftci_berk": {"skin": "#edc29c", "hair": "#e0b848", "style": "mullet", "hat": "headphones", "hatc": "#3bb8d8", "top": "hoodie", "shirt": "#283655", "accent": "#3bb8d8", "pants": "#4a4f5c", "shoe": "#e8e4da"},
	"turbo_kaan": {"skin": "#d49c72", "hair": "#1e1b18", "style": "fade", "beard": "stubble", "hat": "cap_back", "hatc": "#1f232b", "top": "overall", "shirt": "#f0e8d8", "accent": "#a82924", "pants": "#a82924", "shoe": "#1f232b"},
	"lehimci_zeynep": {"skin": "#ecc39e", "hair": "#2e2017", "style": "pony", "fem": true, "hat": "headphones", "hatc": "#f0a030", "top": "overall", "shirt": "#f4ead6", "accent": "#2f8f9a", "pants": "#2f8f9a", "shoe": "#3a2a22"},
	"cemil_usta": {"skin": "#dba982", "hair": "#d2cec6", "style": "messy", "beard": "mustache", "hat": "cap_back", "hatc": "#7a2230", "top": "apron", "shirt": "#c9c2b0", "accent": "#e8dcc4", "pants": "#5a4630", "shoe": "#3f2a1c"},
	"cirak_arda": {"skin": "#ecc39e", "hair": "#5a3a24", "style": "messy", "beard": "none", "top": "apron", "shirt": "#4a9a68", "accent": "#f0e8d8", "pants": "#33405c", "shoe": "#e8e4da"},
	"app_arda": {"skin": "#ecc39e", "hair": "#5a3a24", "style": "messy", "beard": "none", "top": "overall", "shirt": "#e8e2d2", "accent": "#4a9a68", "pants": "#4a9a68", "shoe": "#e8e4da"},
	"nuri_amca": {"skin": "#e3b896", "hair": "#d6d3cc", "style": "short", "beard": "mustache", "hat": "kasket", "hatc": "#2c3e58", "top": "jacket", "shirt": "#33506e", "accent": "#e8e2d2", "pants": "#2c3040", "shoe": "#1c1c22"},
	"ali_usta": {"skin": "#d8a57c", "hair": "#e4e0d8", "style": "side", "beard": "mustache", "hat": "kasket", "hatc": "#7a2a26", "top": "overall", "shirt": "#f0e6d0", "accent": "#7a2a26", "pants": "#7a2a26", "shoe": "#3f2a1c"},
	"stranger": {"skin": "#4a4450", "hair": "#1c1a24", "style": "short", "beard": "none", "hat": "cap", "hatc": "#23212c", "glasses": "shades", "top": "jacket", "shirt": "#262430", "accent": "#3a3644", "pants": "#1c1a24", "shoe": "#1c1a24"},
	"app_ali": {"style": "short", "top": "overall", "shirt": "#e8e2d2", "accent": "#3b6ea5", "pants": "#3b6ea5", "hair": "#2d241e", "hat": "cap", "hatc": "#3b6ea5"},
	"app_mert": {"style": "messy", "glasses": "clear", "top": "hoodie", "shirt": "#4e8f58", "accent": "#e8e2d2", "pants": "#2f3a52", "hair": "#4a3525", "shoe": "#e8e4da"},
	"app_burak": {"style": "side", "beard": "full_beard", "top": "apron", "shirt": "#a65437", "accent": "#4a3a2c", "pants": "#26303d", "hair": "#1f1c1a"},
	"app_elif": {"style": "pony", "fem": true, "top": "overall", "shirt": "#f0d8e8", "accent": "#84469c", "pants": "#84469c", "hair": "#3b241c", "shoe": "#e8e4da"}
}

const _SKINS := ["#f2cba8", "#ecc39e", "#dba982", "#c8936a", "#a8744e"]
const _HAIRS := ["#2e2017", "#17171c", "#5a3a24", "#8a5a30", "#c49645", "#a84228", "#b8b4ac"]
const _CLOTH := ["#c8402f", "#2f7bbd", "#3f8f5a", "#e0a030", "#7a4c9c", "#e8e2d2", "#2c3040", "#d8637a", "#3aa8a8", "#c87a3a"]
const _PANTS := ["#2c3a58", "#26303d", "#4a4f5c", "#5a4630", "#3a342d", "#6a7080"]

## Sokaktaki ve çöldeki yayalar: aynı sayı hep aynı kişiyi verir.
static var _crowd: Dictionary = {}
static func passerby(n: int) -> Dictionary:
	if _crowd.has(n): return _crowd[n]
	var r := RandomNumberGenerator.new(); r.seed = 7919 * (n + 3)
	var pick := func(a: Array): return a[r.randi() % a.size()]
	var fem: bool = r.randf() < 0.46
	var l := {"fem": fem, "skin": pick.call(_SKINS), "hair": pick.call(_HAIRS), "shirt": pick.call(_CLOTH), "accent": pick.call(_CLOTH), "pants": pick.call(_PANTS), "hatc": pick.call(_CLOTH),
		"style": pick.call(["long", "pony", "bun", "bob", "curly", "long"] if fem else ["short", "fade", "side", "spiky", "messy", "curly", "mullet", "bald"]),
		"beard": "none" if fem else pick.call(["none", "none", "stubble", "mustache", "full_beard", "goatee"]),
		"top": pick.call(["tshirt", "longsleeve", "hoodie", "jacket", "shirt"] if fem else ["tshirt", "tshirt", "hoodie", "jacket", "leather", "shirt", "racing", "vest"]),
		"bottom": pick.call(["pants", "skirt", "shorts"] if fem else ["pants", "pants", "pants", "shorts"]),
		"shoe": pick.call(["#e8e4da", "#3f2a1c", "#23252d", "#c8402f"]), "hat": pick.call(["none", "none", "none", "cap", "cap_back", "beanie", "bandana"]), "glasses": pick.call(["none", "none", "none", "shades", "clear"])}
	_crowd[n] = l
	return l

## Eski renk alanlarından (npc, çırak) görünüm: tanınan kişide kendi görünümü, tanınmayanda renkleri kullanılır.
static func look_of(d: Dictionary) -> Dictionary:
	var id := str(d.get("id", d.get("tplId", "")))
	if LOOKS.has(id): return LOOKS[id]
	var l := {}
	for q in [["skin", "skinColor"], ["hair", "hairColor"], ["shirt", "shirtColor"], ["pants", "pantsColor"]]:
		if str(d.get(q[1], "")) != "": l[q[0]] = str(d[q[1]])
	return l

## Oyuncunun kayıttaki görünümü.
static func player_look() -> Dictionary:
	return from_appearance(GameState.s.get("appearance", {}))

static func from_appearance(a: Dictionary) -> Dictionary:
	var hat := str(a.get("hatStyle", "cap_red"))
	var hatc := str(a.get("hatColor", "#cc392b"))
	if hat == "cap_red": hat = "cap"; hatc = "#cc392b"
	elif hat == "cap_black": hat = "cap"; hatc = "#262933"
	return {"skin": str(a.get("skinColor", "#ecc39e")), "hair": str(a.get("hairColor", "#2e2017")), "style": str(a.get("hairStyle", "short")), "beard": str(a.get("beardStyle", "none")), "fem": bool(a.get("fem", false)),
		"hat": hat, "hatc": hatc, "glasses": str(a.get("glasses", "none")), "top": str(a.get("topStyle", "overall")), "shirt": str(a.get("shirtColor", "#e8e2d2")), "accent": str(a.get("accentColor", "#2c6da8")),
		"bottom": str(a.get("bottomStyle", "pants")), "pants": str(a.get("pantsColor", "#2c6da8")), "shoe": str(a.get("shoeColor", "#693d22")),
		"coat": str(a.get("coatStyle", "none")), "coatc": str(a.get("coatColor", "#33506e")), "gloves": str(a.get("gloveStyle", "none")), "glovec": str(a.get("gloveColor", "#22262e")), "neck": str(a.get("neckStyle", "none")), "neckc": str(a.get("neckColor", "#c8402f"))}

## Mont giyilmişse gövde olarak o çizilir; içindeki parçanın rengi yakadan görünür. Tulumun bacağı da kendi rengindedir.
static func _dressed(l: Dictionary) -> Dictionary:
	var coat := str(l.get("coat", "none")); var suit: bool = str(l.get("top", "")) == "racesuit"
	if coat == "none" and not suit: return l
	var o := l.duplicate()
	if suit: o["pants"] = l["shirt"]; o["bottom"] = "suit"; o["stripe"] = l["accent"]
	if coat == "vest": o["top"] = "vest"; o["accent"] = l["coatc"]
	elif coat != "none": o["top"] = coat; o["accent"] = l["shirt"]; o["shirt"] = l["coatc"]
	return o

# ---------------------------------------------------------------------------
# Çizim araçları
# ---------------------------------------------------------------------------
static var im: Image
static var _W: int = 20
static var _H: int = 30
static var _oy: int = 0            ## Dünya karesinde şapka payı: çizim 2 satır aşağıdan başlar

static func _up(c: Color, t: float) -> Color: return c.lerp(Color("#fff0cf"), t)
static func _dn(c: Color, t: float) -> Color: return c.lerp(Color("#1d1420"), t)

static func _p(x: int, y: int, c: Color) -> void:
	y += _oy
	if x >= 0 and y >= 0 and x < _W and y < _H: im.set_pixel(x, y, c)

static func _r(x: int, y: int, w: int, h: int, c: Color) -> void:
	im.fill_rect(Rect2i(x, y + _oy, w, h).intersection(Rect2i(0, 0, _W, _H)), c)

static func _outline() -> void:
	var src: Image = im.duplicate()
	for y in range(_H):
		for x in range(_W):
			if src.get_pixel(x, y).a > 0.1: continue
			if (x > 0 and src.get_pixel(x - 1, y).a > 0.5) or (x < _W - 1 and src.get_pixel(x + 1, y).a > 0.5) or (y > 0 and src.get_pixel(x, y - 1).a > 0.5) or (y < _H - 1 and src.get_pixel(x, y + 1).a > 0.5):
				im.set_pixel(x, y, INK)

# ---------------------------------------------------------------------------
# Dünya karesi
# ---------------------------------------------------------------------------
static var _cache: Dictionary = {}
const _DIRS := {"s": 0, "se": 1, "e": 2, "ne": 3, "n": 4, "nw": 5, "w": 6, "sw": 7, "down": 0, "right": 2, "up": 4, "left": 6}

## frame: yürürken 0..7, dururken 0..3 (2 nefes, 3 göz kırpma)
static func tex(look: Dictionary, dir: String = "s", frame: int = 0, moving: bool = false) -> Texture2D:
	var d: int = _DIRS.get(dir, 0)
	var f: int = posmod(frame, 8) if moving else posmod(frame, 4)
	var key: int = hash([look.hash(), d, f, moving])
	if _cache.has(key): return _cache[key]
	if _cache.size() > 6000: _cache.clear()
	look = _dressed(look)
	_W = SIZE.x; _H = SIZE.y; _oy = 2
	im = Image.create(_W, _H, false, Image.FORMAT_RGBA8)
	_figure(look, d, f, moving)
	if d > 4: im.flip_x()
	var out := Image.create(_W, _H, false, Image.FORMAT_RGBA8)
	out.fill_rect(Rect2i(5, 27, 10, 2), Color(0.08, 0.05, 0.06, 0.28)); out.fill_rect(Rect2i(4, 27, 12, 1), Color(0.08, 0.05, 0.06, 0.28))
	out.blend_rect(im, Rect2i(0, 0, _W, _H), Vector2i.ZERO)
	_cache[key] = ImageTexture.create_from_image(out)
	return _cache[key]

## Ayak noktası verilen kişiyi basar.
static func draw(ci: CanvasItem, look: Dictionary, at: Vector2, dir: String = "s", frame: int = 0, moving: bool = false) -> void:
	ci.draw_texture_rect(tex(look, dir, frame, moving), Rect2((at - FOOT).round(), DRAW), false)

static func _figure(l: Dictionary, d: int, f: int, moving: bool) -> void:
	var v: int = [0, 1, 2, 3, 4, 3, 2, 1][d]     # 0 ön, 1 ön çapraz, 2 yan, 3 arka çapraz, 4 arka
	var st: int = [0, 1, 2, 1, 0, -1, -2, -1][f] if moving else 0
	var by: int = (-1 if absi(st) == 2 else 0) if moving else (1 if f == 2 else 0)
	var pants := Color(str(l.get("pants", "#26303d"))); var shoe := Color(str(l.get("shoe", "#693d22")))
	var bottom := str(l.get("bottom", "pants"))
	if v == 2: _legs_side(st, f, moving, pants, shoe, bottom, Color(str(l.get("skin", "#ecc39e"))))
	else: _legs_front(st, pants, shoe, bottom, Color(str(l.get("skin", "#ecc39e"))))
	_torso(l, v, by, st)
	_outline()
	_head(l, v, by, not moving and f == 3)

static func _legs_front(st: int, pants: Color, shoe: Color, bottom: String, skin: Color) -> void:
	for side in range(2):
		var x: int = 6 if side == 0 else 11
		var lift: int = maxi(0, st if side == 0 else -st)
		var c: Color = pants if side == 0 else _dn(pants, 0.12)
		var bot: int = 24 - lift
		_r(x, 18, 3, bot - 18, c if bottom != "skirt" else skin)
		if bottom == "shorts": _r(x, 21, 3, maxi(0, bot - 21), skin)
		if bottom in ["pants", "cargo", "race", "suit"]: _r(x + (0 if side == 0 else 2), 19, 1, bot - 19, _up(c, 0.16) if side == 0 else _dn(c, 0.22))
		if bottom == "cargo": _r(x + (0 if side == 0 else 1), 20, 2, 2, _dn(c, 0.34)); _p(x + (0 if side == 0 else 1), 20, _up(c, 0.3))
		if bottom in ["race", "suit"]: _r(x + (0 if side == 0 else 2), 18, 1, bot - 18, Color("#f4f0e6")); _r(x, 21, 3, 1, _dn(c, 0.34))
		_r(x, bot, 3, 2, shoe); _r(x, bot, 3, 1, _up(shoe, 0.22)); _p(x + 1, bot + 1, _dn(shoe, 0.25))
	_r(9, 18, 2, 2, _dn(pants, 0.35))
	if bottom == "skirt":
		for y in range(18, 23): _r(6 - (1 if y > 20 else 0), y, 8 + (2 if y > 20 else 0), 1, pants if y < 22 else _dn(pants, 0.22))
		_r(8, 19, 1, 4, _dn(pants, 0.25)); _r(11, 19, 1, 4, _up(pants, 0.2))

static func _legs_side(st: int, f: int, moving: bool, pants: Color, shoe: Color, bottom: String, skin: Color) -> void:
	for k in range(2):
		var s: int = -st if k == 0 else st
		# Öne gelen ayak yerden kalkar
		var lift: int = 1 if moving and ((k == 1 and f in [7, 0, 1]) or (k == 0 and f in [3, 4, 5])) else 0
		var c: Color = _dn(pants, 0.26) if k == 0 else pants
		var sh: Color = _dn(shoe, 0.2) if k == 0 else shoe
		for y in range(18, 24 - lift):
			var dx: int = roundi(float(s) * 1.3 * float(y - 17) / 6.0)
			var cc: Color = c
			if bottom == "skirt" or (bottom == "shorts" and y > 20): cc = _dn(skin, 0.18) if k == 0 else skin
			_r(8 + dx, y, 4, 1, cc)
			if k == 1 and bottom in ["pants", "cargo"]: _p(11 + dx, y, _up(cc, 0.16))
			if k == 1 and bottom == "cargo" and y in [20, 21]: _r(9 + dx, y, 2, 1, _dn(cc, 0.34))
			if k == 1 and bottom in ["race", "suit"]: _p(9 + dx, y, Color("#f4f0e6"))
		var fx: int = roundi(float(s) * 1.3)
		_r(8 + fx, 24 - lift, 5, 2, sh); _r(8 + fx, 24 - lift, 4, 1, _up(sh, 0.22))
	if bottom == "skirt":
		for y in range(18, 23): _r(7, y, 6 + (1 if y > 20 else 0), 1, pants if y < 22 else _dn(pants, 0.22))
		_r(9, 19, 1, 4, _dn(pants, 0.25))

static var _cuff := Color.TRANSPARENT   ## eldivenin bileği: örgüde açık ton, yarış eldiveninde beyaz bant
static func _arm(x: int, y0: int, len_: int, sleeve: Color, skin: Color, bare: int, dx: float = 0.0, glove: Color = Color.TRANSPARENT) -> void:
	for k in range(len_):
		var ox: int = roundi(dx * float(k) / float(len_))
		_r(x + ox, y0 + k, 2, 1, (glove if k == len_ - 1 or _cuff.a == 0.0 else _cuff) if glove.a > 0.0 and k >= len_ - 2 else (skin if k >= len_ - bare else sleeve))

static func _torso(l: Dictionary, v: int, by: int, st: int) -> void:
	var top := str(l.get("top", "tshirt"))
	var c := Color(str(l.get("shirt", "#2c6da8"))); var a := Color(str(l.get("accent", "#f0e6d0"))); var skin := Color(str(l.get("skin", "#ecc39e")))
	var x0: int = 7 if v == 2 else 6
	var w: int = 6 if v == 2 else 8
	var y0: int = 12 + by
	var h: int = 7 - by
	var bare: int = {"tshirt": 4, "vest": 4, "ringer": 4, "racetee": 4, "teamtee": 4, "apron": 3, "shirt": 1}.get(top, 1)
	if top == "overall": bare = 3
	var sleeve: Color = c if top != "vest" else c
	if top == "racing": sleeve = c
	var back: bool = v >= 3
	var len_: int = 7
	var gl := Color(str(l.get("glovec", "#22262e"))) if str(l.get("gloves", "none")) != "none" else Color.TRANSPARENT
	var gd: Color = _dn(gl, 0.25) if gl.a > 0.0 else gl
	_cuff = {"knit": _up(gl, 0.45), "race": Color("#f4f0e6")}.get(str(l.get("gloves", "none")), Color.TRANSPARENT)
	# Uzak kol
	if v == 2: _arm(9, y0 + 1, len_, _dn(sleeve, 0.35), _dn(skin, 0.3), bare, -float(st) * 1.6, gd)
	elif v == 0 or v == 4:
		_arm(4, y0 + 1 - maxi(0, -st) / 2, len_ - absi(mini(0, st)) / 2, _up(sleeve, 0.1), skin, bare, 0.0, gl)
		_arm(14, y0 + 1 - maxi(0, st) / 2, len_ - absi(maxi(0, st)) / 2, _dn(sleeve, 0.2), _dn(skin, 0.12), bare, 0.0, gd)
	else:
		_arm(14, y0 + 1 - maxi(0, st) / 2, len_ - 1, _dn(sleeve, 0.28), _dn(skin, 0.2), bare, float(st) * 0.5, gd)
		_arm(4, y0 + 1 - maxi(0, -st) / 2, len_, _up(sleeve, 0.06), skin, bare, -float(st) * 0.5, gl)
	# Gövde
	_r(x0, y0, w, h, c); _r(x0, y0, w, 1, _up(c, 0.24)); _r(x0 + w - 1, y0 + 1, 1, h - 1, _dn(c, 0.2)); _r(x0, y0 + h - 1, w, 1, _dn(c, 0.24))
	var m: int = [9, 10, 12, 8, 9][v]             # gövde ortası (bakılan yöne kayar)
	match top:
		"tshirt":
			if not back: _r(m - 1, y0, 3, 1, skin); if v != 2: _r(m - 1, y0 + 3, 4, 1, a); _r(m, y0 + 4, 2, 1, a)
		"ringer":
			if not back: _r(m - 1, y0, 3, 1, skin); _p(m - 2, y0, a); _p(m + 2, y0, a)
			_r(x0, y0 + h - 1, w, 1, a)
		"racetee": # göğüste damalı şerit
			if not back: _r(m - 1, y0, 3, 1, skin)
			for k in range(w): _p(x0 + k, y0 + 3 + k % 2, a); _p(x0 + k, y0 + 4 - k % 2, _dn(c, 0.12))
		"teamtee": # omuzdan inen iki renk ve sırtta numara
			_r(x0, y0, w / 2, h - 1, a); _r(x0, y0, w / 2, 1, _up(a, 0.24))
			if not back: _r(m - 1, y0, 3, 1, skin); _r(x0 + w - 3, y0 + 2, 2, 1, Color("#f4f0e6"))
			else: _r(9, y0 + 2, 2, 3, Color("#f4f0e6"))
		"plain":
			if not back: _r(m, y0, 1, h, _dn(c, 0.25)); _p(m - 1, y0, _up(c, 0.5)); _p(m + 1, y0, _up(c, 0.5)); _p(m, y0 + 2, _up(c, 0.6)); _p(m, y0 + 4, _up(c, 0.6))
		"pitshirt":
			_r(x0, y0, 2 if v != 2 else 1, h, a); _r(x0 + w - 2, y0, 2 if v != 2 else 1, h, _dn(a, 0.15))
			if not back: _r(m, y0, 1, h, _dn(c, 0.3)); _r(m - 1, y0, 3, 1, Color("#f4f0e6")); _p(m + 2, y0 + 2, Color("#f2c230"))
			else: _r(8, y0 + 2, 4, 2, Color("#f4f0e6"))
		"parka":
			_r(x0, y0, w, 2, Color("#e8dcc4")); _r(x0, y0 + 1, w, 1, Color("#c9b894")); _r(x0, y0 + 4, w, 1, _dn(c, 0.3))
			if not back: _r(m, y0 + 2, 1, h - 2, _dn(c, 0.45)); _p(m - 2, y0 + 5, _up(c, 0.35)); _p(m + 2, y0 + 5, _up(c, 0.35))
		"racesuit":
			_r(x0, y0 + 2, w, 1, Color("#f4f0e6")); _r(x0, y0 + 3, w, 1, a)
			if not back: _r(m, y0, 1, h, _dn(c, 0.4)); _p(m - 1, y0, Color("#f4f0e6")); _p(m + 1, y0, Color("#f4f0e6")); _p(x0 + w - 2, y0 + 1, Color("#f2c230"))
			else: _r(8, y0 + 4, 4, 2, Color("#f4f0e6"))
			_r(x0, y0 + h - 1, w, 1, _dn(c, 0.4))
		"longsleeve":
			if not back: _r(m - 1, y0, 3, 1, skin)
			_r(x0, y0 + 3, w, 1, a)
		"shirt":
			for k in range(1, h, 2): _r(x0, y0 + k, w, 1, c.lerp(a, 0.45))
			for k in range(1, w, 3): _r(x0 + k, y0, 1, h, c.lerp(a, 0.6))
			if not back: _r(m, y0, 1, h, _up(c, 0.35)); _p(m - 1, y0, Color("#f6efdf")); _p(m + 1, y0, Color("#f6efdf"))
		"hoodie":
			if back: _r(7, y0, 6, 2, _dn(c, 0.18)); _r(8, y0 + 2, 4, 1, _dn(c, 0.3))
			else: _r(x0 + 1, y0, w - 2, 1, _dn(c, 0.3)); _p(m - 1, y0 + 1, a); _p(m + 1, y0 + 1, a); _p(m - 1, y0 + 2, a); _r(m - 1, y0 + 4, 4 if v != 2 else 2, 2, _dn(c, 0.2))
		"jacket":
			if not back: _r(m, y0, 2 if v != 2 else 1, h, a); _r(m, y0, 1, h, _dn(a, 0.15))
			_r(x0, y0 + h - 1, w, 1, a.lerp(c, 0.4))
		"leather":
			if not back: _r(m, y0, 2 if v != 2 else 1, h, a); _p(m - 1, y0, _up(c, 0.4)); _p(m + (2 if v != 2 else 1), y0, _up(c, 0.4))
			_p(x0 + 1, y0 + 2, _up(c, 0.45)); _r(x0, y0 + h - 1, w, 1, Color("#6a6f7c"))
		"racing":
			_r(x0, y0 + 2, w, 1, a); _r(x0, y0 + 3, w, 1, Color("#f4f0e6"))
			if not back: _r(m, y0, 1, h, _dn(c, 0.4)); _p(m, y0, Color("#f4f0e6"))
			else: _r(8, y0 + 4, 4, 2, Color("#f4f0e6"))
		"overall":
			_r(x0, y0 + 3, w, h - 3, a); _r(x0, y0 + 3, w, 1, _up(a, 0.25)); _r(x0 + w - 1, y0 + 3, 1, h - 3, _dn(a, 0.2))
			if v == 2: _r(x0 + 2, y0, 1, 3, a)
			else: _r(x0 + 1, y0, 1, 3, a); _r(x0 + w - 2, y0, 1, 3, a)
			if not back: _r(m - 1, y0 + 4, 3, 2, _dn(a, 0.2)); _p(m, y0 + 4, Color("#f0be3c"))
		"vest":
			if back: _r(x0, y0, w, h, a); _r(x0, y0, w, 1, _up(a, 0.25))
			elif v == 2: _r(x0, y0, 4, h, a)
			else: _r(x0, y0, 3, h, a); _r(x0 + w - 2, y0, 2, h, _dn(a, 0.15)); _p(x0 + 1, y0 + 3, _up(a, 0.4))
		"apron":
			if back: _r(8, y0 + 3, 4, 1, a); _p(9, y0 + 4, a); _p(10, y0 + 5, a)
			else: _r(m - 2, y0 + 1, 5 if v != 2 else 3, h - 1, a); _p(m - 2, y0, a); _p(m + (2 if v != 2 else 0), y0, a); _r(m - 1, y0 + 4, 3 if v != 2 else 2, 1, _dn(a, 0.22))
			if not back: _r(m - 2, y0 + h, 5 if v != 2 else 3, 2, _dn(a, 0.08))
		"suit":
			if not back: _r(m - 1, y0, 3, 2, Color("#f4f0e6")); _r(m, y0, 1, 4, a); _r(m - 1, y0 + 2, 1, 1, Color("#f4f0e6")); _p(m, y0 + 5, _up(c, 0.4)); _p(x0 + 1, y0 + 2, a)
	if top not in ["overall", "apron", "hoodie", "racing", "racesuit", "parka", "ringer"]: _r(x0, y0 + h - 1, w, 1, Color("#3d2415")); if not back: _p(m, y0 + h - 1, Color("#f0be3c"))
	# Yakın kol (yan görünüş)
	if v == 2:
		var dx: float = float(st) * 1.7
		for k in range(len_):
			var ox: int = roundi(dx * float(k) / float(len_))
			var ac: Color = (_cuff if _cuff.a > 0.0 and k == len_ - 2 else gl) if gl.a > 0.0 and k >= len_ - 2 else (skin if k >= len_ - bare else sleeve)
			_r(8 + ox, y0 + 1 + k, 3, 1, ac); _p(8 + ox, y0 + 1 + k, _dn(ac, 0.35))
		_r(9, y0 + 1, 2, 1, _up(sleeve, 0.2))
	_scarf(str(l.get("neck", "none")), v, y0, x0, w, m, Color(str(l.get("neckc", "#c8402f"))))

## Boyundaki atkı ya da fular; ucu önde sallanır, arkadan yalnızca sargısı görünür.
static func _scarf(n: String, v: int, y0: int, x0: int, w: int, m: int, c: Color) -> void:
	if n == "none": return
	var alt: Color = Color("#f4f0e6") if n == "stripe" else _dn(c, 0.18)
	if n == "fular":
		_r(x0 + 1, y0, w - 2, 1, c)
		if v < 3: _r(m - 1, y0 + 1, 3, 1, c); _p(m, y0 + 2, _dn(c, 0.25)); _p(m - 1, y0, _up(c, 0.4))
		return
	_r(x0, y0 - 1, w, 2, c); _r(x0, y0 - 1, w, 1, _up(c, 0.25))
	for k in range(1, w, 3): _r(x0 + k, y0 - 1, 1, 2, alt)
	if v >= 3: return
	for k in range(5): _r(m + 1, y0 + 1 + k, 2, 1, alt if k % 2 == 1 else c)
	_p(m + 1, y0 + 6, c)

static func _head(l: Dictionary, v: int, by: int, blink: bool) -> void:
	var skin := Color(str(l.get("skin", "#ecc39e"))); var hair := Color(str(l.get("hair", "#2e2017")))
	var body: Image = im
	im = Image.create(_W, _H, false, Image.FORMAT_RGBA8)
	var y: int = 2 + by          # başın üst satırı
	var lo := _dn(skin, 0.16); var hi := _up(skin, 0.3); var dark := Color("#2a1a16")
	# Kafa
	_r(6, y, 8, 1, skin); _r(5, y + 1, 10, 8, skin); _r(6, y + 9, 8, 1, lo)
	_r(5, y + 8, 10, 1, lo)
	if v <= 1:
		var o: int = v
		for ex in [7 + o, 12 + o]:
			if blink: _p(ex, y + 6, dark)
			else: _r(ex, y + 5, 1, 2, dark); _p(ex + (-1 if ex > 10 else 1), y + 5, Color("#fbf6ea"))
			_r(ex - (1 if ex < 10 else 0), y + 4, 2, 1, _dn(hair, 0.1) if not bool(l.get("fem", false)) else dark)
		_p(6 + o, y + 7, skin.lerp(Color("#e0604a"), 0.34)); _p(mini(14, 13 + o), y + 7, skin.lerp(Color("#e0604a"), 0.34))
		_p(9 + o, y + 6, lo); _p(10 + o, y + 6, hi)
		_r(9 + o, y + 8, 2, 1, Color("#c04a4a") if bool(l.get("fem", false)) else _dn(skin, 0.42))
	elif v == 2:
		if blink: _p(12, y + 6, dark)
		else: _r(12, y + 5, 1, 2, dark); _p(13, y + 5, Color("#fbf6ea"))
		_r(12, y + 4, 2, 1, _dn(hair, 0.1)); _p(15, y + 6, skin); _p(15, y + 7, lo)
		_p(12, y + 7, skin.lerp(Color("#e0604a"), 0.34)); _r(13, y + 8, 2, 1, Color("#c04a4a") if bool(l.get("fem", false)) else _dn(skin, 0.42))
	_beard(str(l.get("beard", "none")), v, y, hair, skin)
	var hat := str(l.get("hat", "none"))
	_hair(str(l.get("style", "short")), v, y, hair, skin, hat in COVER)
	_glasses(str(l.get("glasses", "none")), v, y)
	_hat(hat, v, y, Color(str(l.get("hatc", "#cc392b"))))
	_outline()
	var head: Image = im
	im = body
	im.blend_rect(head, Rect2i(0, 0, _W, _H), Vector2i.ZERO)

static func _beard(b: String, v: int, y: int, h: Color, skin: Color) -> void:
	if b == "none" or v >= 3: return
	var o: int = v if v < 2 else 0
	var s := skin.lerp(h, 0.34)
	match b:
		"stubble":
			if v == 2: _r(10, y + 8, 3, 1, s); _r(10, y + 9, 4, 1, s)
			else: _r(6 + o, y + 9, 7, 1, s); _p(6 + o, y + 8, s); _p(13, y + 8, s)
		"mustache":
			if v == 2: _r(13, y + 7, 3, 1, h)
			else: _r(8 + o, y + 7, 4, 1, h); _p(7 + o, y + 8, h); _p(mini(14, 12 + o), y + 8, h)
		"goatee":
			if v == 2: _r(12, y + 9, 2, 1, h); _p(14, y + 7, h)
			else: _r(8 + o, y + 9, 4, 1, h); _r(8 + o, y + 7, 4, 1, s)
		"full_beard":
			if v == 2:
				_r(9, y + 7, 3, 1, h); _r(9, y + 8, 4, 1, h); _r(9, y + 9, 6, 2, h); _r(13, y + 7, 2, 1, h); _p(10, y + 9, _up(h, 0.2))
			else:
				_r(5, y + 7, 2, 2, h); _r(13, y + 7, 2, 2, h); _r(6, y + 9, 8, 1, h); _r(7, y + 10, 6, 1, _dn(h, 0.15)); _r(8 + o, y + 7, 4, 1, h); _p(7 + o, y + 8, h); _p(mini(14, 12 + o), y + 8, h)

static func _hair(s: String, v: int, y: int, h: Color, skin: Color, covered: bool) -> void:
	var hi := _up(h, 0.26); var lo := _dn(h, 0.24)
	var back: bool = v >= 3
	if s == "bald":
		if not covered: _r(7, y + 1, 3, 1, _up(skin, 0.45))
		if back: _r(6, y + 6, 8, 1, skin.lerp(h, 0.25))
		return
	var side: Color = skin.lerp(h, 0.55) if s == "fade" else h
	# Uzun saç gövdenin arkasına ve yanına iner
	if s in ["long", "mullet"]:
		var n: int = 12 if s == "long" else 11
		if back: _r(5, y + 1, 10, n - 1, h); _r(6, y + n, 8, 1, lo); _r(8, y + 3, 1, n - 4, lo); _r(11, y + 2, 1, n - 4, hi)
		elif v == 2: _r(4, y + 2, 4, n - 2, h); _r(4, y + n - 1, 3, 1, lo); _r(5, y + 4, 1, n - 6, hi)
		elif s == "long": _r(4, y + 2, 2, n - 2, h); _r(14, y + 2, 2, n - 2, lo); _p(4, y + 5, hi)
		else: _r(4, y + 7, 1, 4, h); _r(15, y + 7, 1, 4, lo)
	if s == "bob":
		if back: _r(4, y + 1, 12, 8, h); _r(5, y + 9, 10, 1, lo)
		elif v == 2: _r(4, y + 1, 6, 8, h); _r(5, y + 9, 4, 1, lo)
		else: _r(4, y + 2, 2, 7, h); _r(14, y + 2, 2, 7, lo)
	if s == "pony":
		if back: _r(8, y + 4, 4, 9, lo); _r(9, y + 5, 2, 8, h); _r(8, y + 3, 4, 1, Color("#e0504a"))
		elif v == 2: _r(2, y + 3, 3, 3, h); _r(1, y + 5, 3, 6, h); _r(2, y + 11, 1, 1, lo); _p(4, y + 3, Color("#e0504a")); _r(2, y + 5, 1, 4, hi)
		else: _r(15, y + 3, 2, 6, lo)
	# Tepe
	if back:
		_r(6, y - 1, 8, 1, h); _r(5, y, 10, 6, h); _r(5, y + 6, 10, 2, side); _r(6, y + 8, 8, 1, side if s != "fade" else skin)
		_r(7, y, 5, 1, hi); _r(6, y + 1, 1, 4, hi); _r(13, y + 1, 1, 6, lo); _r(8, y + 5, 4, 1, lo)
	elif v == 2:
		_r(6, y - 1, 8, 1, h); _r(5, y, 10, 3, h); _r(5, y + 3, 5, 2, h); _r(5, y + 5, 4, 3, side); _p(5, y + 8, side); _p(9, y + 6, skin); _p(8, y + 6, _dn(skin, 0.25)); _r(8, y - 1, 4, 1, hi); _r(7, y, 5, 1, hi); _r(13, y + 3, 2, 1, h)
	else:
		_r(6, y - 1, 8, 1, h); _r(5, y, 10, 3, h); _r(5, y + 3, 1, 4, side); _r(14, y + 3, 1, 4, _dn(side, 0.2)); _r(7, y, 4, 1, hi); _r(8, y - 1, 3, 1, hi)
		if v == 1: _r(5, y + 3, 2, 4, side)
		match s:
			"short": _r(6, y + 3, 4, 1, h); _p(12, y + 3, h)
			"side", "bob": _r(6, y + 3, 6, 1, h); _r(6, y + 4, 2, 1, h); _p(11, y + 1, lo); _p(12, y, lo)
			"long", "pony", "bun": _r(6, y + 3, 3, 1, h); _r(11, y + 3, 3, 1, h); _p(6, y + 4, h); _p(13, y + 4, h); _r(9, y, 1, 2, lo)
			"messy", "mullet": for x in [6, 7, 9, 12]: _p(x, y + 3, h); if s == "messy": _p(9, y + 4, h); _p(6, y + 4, h)
	if covered: return
	match s:
		"spiky":
			for q in [[5, 2], [7, 3], [9, 2], [11, 3], [13, 2]]: _r(q[0], y - q[1], 1, q[1] + 1, h); _p(q[0] + 1, y - q[1] + 1, h); _p(q[0], y - q[1], hi)
		"messy": for x in [5, 8, 10, 13]: _p(x, y - 2, h); _p(4, y + 1, h); _p(15, y + 2, h)
		"curly":
			_r(5, y - 2, 10, 2, h); _r(4, y, 12, 4, h) if back else _r(4, y, 12, 2, h); _r(4, y, 1, 6, h); _r(15, y, 1, 6 if v != 2 else 2, h)
			for q in [[6, -1], [9, -2], [12, -1], [5, 1], [8, 0], [11, 1], [14, 0]]: _p(q[0], y + q[1], hi); _p(q[0] + 1, y + q[1] + 1, lo)
		"side": _r(8, y - 2, 6, 1, h); _r(9, y - 2, 3, 1, hi)
		"bun": var bx: int = 8 if v != 2 else 4; _r(bx, y - 3 if v != 2 else y - 1, 4, 3, h); _p(bx + 1, y - 3 if v != 2 else y - 1, hi)

static func _glasses(g: String, v: int, y: int) -> void:
	if g == "none" or v >= 3: return
	var fr := Color("#1b1a20")
	if g == "race": # geniş camlı yarış gözlüğü, lastiği başı sarar
		if v == 2: _r(5, y + 5, 7, 1, Color("#22262e")); _r(11, y + 4, 4, 3, Color("#d3392d")); _r(12, y + 4, 3, 2, Color("#ffb84a")); _p(13, y + 4, Color("#fff0b8"))
		else: _r(5, y + 4, 10, 1, Color("#22262e")); _r(6 + v, y + 4, 8, 3, Color("#d3392d")); _r(7 + v, y + 4, 6, 2, Color("#ffb84a")); _r(7 + v, y + 4, 2, 1, Color("#fff0b8")); _p(9 + v, y + 6, Color("#ffb84a"))
		return
	var lens := Color("#23252f") if g == "shades" else Color(0.72, 0.9, 0.96, 0.55)
	if v == 2:
		if g == "clear": _r(9, y + 5, 3, 1, Color("#6a6f7c")); _p(14, y + 5, Color("#cfeaf2")); _p(14, y + 6, Color("#cfeaf2")); _r(12, y + 7, 3, 1, Color("#6a6f7c"))
		else: _r(9, y + 5, 3, 1, fr); _r(12, y + 5, 3, 2, lens); _r(12, y + 4, 3, 1, fr); _p(13, y + 5, Color("#7f8aa8"))
		return
	for ex in [6 + v, 11 + v]:
		if g == "shades": _r(ex, y + 5, 3, 2, lens); _p(ex, y + 5, Color("#7f8aa8"))
		else:
			var gx: int = ex if ex < 9 else mini(14, ex + 2)
			_r(gx, y + 5, 1, 2, Color("#cfeaf2")); _r(ex, y + 7, 3 if ex + 2 < 15 else 2, 1, Color("#6a6f7c"))
	_r(6 + v if g == "shades" else 9 + v, y + 4 if g == "shades" else y + 5, 8 if g == "shades" else 2, 1, fr if g == "shades" else Color("#6a6f7c"))

static func _hat(h: String, v: int, y: int, c: Color) -> void:
	var hi := _up(c, 0.3); var lo := _dn(c, 0.28)
	var back: bool = v >= 3
	match h:
		"cap", "cap_back":
			_r(6, y - 2, 8, 1, c); _r(5, y - 1, 10, 4, c); _r(7, y - 2, 5, 1, hi); _r(6, y - 1, 3, 1, hi); _r(5, y + 2, 10, 1, lo)
			var front: bool = (h == "cap") != back
			if v == 2:
				if h == "cap": _r(12, y + 2, 6, 1, lo); _r(13, y + 3, 5, 1, _dn(c, 0.5))
				else: _r(2, y + 2, 5, 1, lo); _r(2, y + 3, 4, 1, _dn(c, 0.5))
			elif front: _r(5 + (v if v == 1 else 0), y + 3, 10, 1, lo); _r(6 + (v if v == 1 else 0), y + 4, 8, 1, _dn(c, 0.5)); if h == "cap": _r(8 + v, y, 4, 2, Color("#f4f0e6")); _r(9 + v, y, 2, 1, lo)
			elif h == "cap_back" and not back: _r(8 + v, y + 1, 4, 1, _dn(c, 0.5))
		"beanie":
			_r(6, y - 3, 8, 1, c); _r(5, y - 2, 10, 5, c); _r(5, y + 1, 10, 2, lo); for x in range(5, 15, 2): _r(x, y + 1, 1, 2, _dn(c, 0.12))
			_r(7, y - 2, 3, 1, hi); _r(6, y - 1, 1, 2, hi)
		"bandana":
			_r(5, y, 10, 3, c); _r(6, y - 1, 8, 1, c); for x in [6, 9, 12]: _p(x, y + 1, Color("#f4f0e6"))
			_r(5, y + 2, 10, 1, lo)
			if back: _r(8, y + 3, 1, 3, c); _r(11, y + 3, 1, 4, lo)
			elif v == 2: _r(3, y + 2, 2, 1, c); _r(2, y + 3, 2, 2, lo)
		"kasket":
			_r(5, y - 1, 10, 3, c); _r(6, y - 2, 8, 1, hi); _r(4, y + 1, 12, 1, c); _r(5, y + 2, 10, 1, lo); for x in range(6, 14, 3): _r(x, y - 1, 1, 2, _dn(c, 0.12))
			if v == 2: _r(11, y + 2, 6, 1, _dn(c, 0.42))
			elif not back: _r(6 + v, y + 3, 8, 1, _dn(c, 0.42))
		"scarf":
			_r(6, y - 2, 8, 1, c); _r(5, y - 1, 10, 3, c); _r(4, y + 1, 1, 5, c); if v != 2: _r(15, y + 1, 1, 5, lo)
			for q in [[6, 0], [9, -1], [12, 0], [14, 1]]: _p(q[0], y + q[1], Color("#f6e0b0"))
			if back: _r(5, y + 2, 10, 6, c); _r(6, y + 8, 8, 2, lo); _r(8, y + 10, 4, 1, lo)
			elif v == 2: _r(4, y + 2, 5, 7, c); _r(4, y + 8, 4, 1, lo)
			else: _r(5, y + 2, 10, 1, lo)
		"headphones":
			_r(5, y - 2, 10, 1, Color("#2a2c36")); _p(4, y - 1, Color("#2a2c36")); _p(15, y - 1, Color("#2a2c36"))
			if v == 2: _r(7, y - 2, 2, 7, Color("#2a2c36")); _r(6, y + 4, 4, 4, c); _r(7, y + 5, 2, 2, hi)
			else: _r(4, y, 1, 4, Color("#2a2c36")); _r(15, y, 1, 4, Color("#2a2c36")); _r(3, y + 4, 2, 4, c); _r(15, y + 4, 2, 4, lo); _p(3, y + 4, hi)
		"openhelmet": # yüzü açık kask: şerit, kulaklık ve çene kayışı
			_r(6, y - 2, 8, 1, c); _r(4, y - 1, 12, 5, c); _r(6, y - 2, 4, 1, hi); _r(5, y - 1, 3, 2, hi); _r(4, y + 3, 12, 1, lo)
			if v == 2: _r(4, y + 4, 6, 5, c); _r(5, y + 9, 5, 1, lo); _r(6, y + 5, 2, 2, Color("#8d95a1")); _r(12, y + 3, 5, 1, _dn(c, 0.45))
			elif back: _r(4, y + 4, 12, 5, c); _r(5, y + 9, 10, 1, lo); _r(9, y - 2, 2, 11, Color("#f4f0e6"))
			else: _r(4, y + 4, 1 + v, 5, c); _r(15, y + 4, 1, 5, lo); _r(5 + v, y + 4, 9 - v, 1, _dn(c, 0.45)); _r(9 + v, y - 2, 2, 5, Color("#f4f0e6"))
		"helmet":
			_r(6, y - 2, 8, 1, c); _r(4, y - 1, 12, 11, c); _r(5, y + 10, 10, 1, lo); _r(6, y - 2, 4, 1, hi); _r(5, y - 1, 3, 2, hi); _r(4, y + 1, 12, 1, Color("#f4f0e6"))
			if v == 2: _r(11, y + 3, 5, 4, Color("#25465f")); _r(12, y + 3, 3, 1, Color("#8fd0e4"))
			elif not back: _r(6 + v, y + 3, 9 - v, 4, Color("#25465f")); _r(7 + v, y + 3, 4, 1, Color("#8fd0e4"))

# ---------------------------------------------------------------------------
# Konuşma portresi: 64×58, göğüs hizası, hafif yandan ışık
# ---------------------------------------------------------------------------
static func _e(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(maxi(0, int(cy - ry)), mini(_H, int(cy + ry) + 2)):
		for x in range(maxi(0, int(cx - rx)), mini(_W, int(cx + rx) + 2)):
			var q := Vector2((float(x) + 0.5 - cx) / rx, (float(y) + 0.5 - cy) / ry)
			if q.length_squared() <= 1.0: im.set_pixel(x, y, c)

## Yüz ifadesi: calm, smile, laugh, stern, sad, wow. bare: gözlüğünü çıkarmış hali.
static func portrait_mood(l: Dictionary, mood: String = "calm", bare: bool = false) -> Texture2D:
	if mood == "calm" and not bare: return portrait(l)
	var q := l.duplicate(); q["mood"] = mood
	if bare: q["glasses"] = "none"
	return portrait(q)

static func portrait(l: Dictionary) -> Texture2D:
	var key: int = hash([l.hash(), "portre"])
	if _cache.has(key): return _cache[key]
	_W = PORTRAIT.x; _H = PORTRAIT.y; _oy = 0
	im = Image.create(_W, _H, false, Image.FORMAT_RGBA8)
	_bust(l)
	var fg: Image = im
	var out := Image.create(_W, _H, false, Image.FORMAT_RGBA8)
	var bg := Color(str(l.get("accent", "#8fb8c8"))).lerp(Color("#d9c39a"), 0.62)
	for y in range(_H): out.fill_rect(Rect2i(0, y, _W, 1), bg.lerp(Color("#5a4a4a"), 0.10 + 0.05 * float(y / 8)))
	for k in range(0, 64, 8): out.fill_rect(Rect2i(k, 0, 1, 58), bg.lerp(Color("#5a4a4a"), 0.22))
	out.blend_rect(fg, Rect2i(0, 0, _W, _H), Vector2i.ZERO)
	_W = SIZE.x; _H = SIZE.y
	_cache[key] = ImageTexture.create_from_image(out)
	return _cache[key]

static func _bust(l: Dictionary) -> void:
	l = _dressed(l)
	var skin := Color(str(l.get("skin", "#ecc39e"))); var h := Color(str(l.get("hair", "#2e2017"))); var c := Color(str(l.get("shirt", "#2c6da8"))); var a := Color(str(l.get("accent", "#f0e6d0")))
	var fem: bool = bool(l.get("fem", false)); var s := str(l.get("style", "short")); var hat := str(l.get("hat", "none")); var top := str(l.get("top", "tshirt")); var beard := str(l.get("beard", "none"))
	var lo := _dn(skin, 0.18); var hi := _up(skin, 0.28); var hh := _up(h, 0.24); var hl := _dn(h, 0.24)
	var covered: bool = hat in COVER
	# Arkadaki saç
	if s in ["long", "mullet", "bob"]:
		var n: float = {"long": 26.0, "mullet": 21.0, "bob": 18.0}[s]
		_e(32, 22, 17, 17, hl); _r(15, 22, 34, int(n), hl); _r(16, 22, 3, int(n) - 2, h); _r(45, 22, 2, int(n) - 3, _dn(h, 0.4))
	if s == "pony": _e(49, 24, 6, 5, h); _e(51, 34, 4, 10, hl); _r(46, 22, 3, 5, Color("#e0504a"))
	# Omuz ve boyun
	var sh: int = 17 if fem else 20
	_e(32, 62, float(sh) + 4.0, 18, c); _r(32 - sh, 52, sh * 2, 6, c)
	for x in range(32 - sh, 32 + sh): for y in range(43, 58): if im.get_pixel(x, y).is_equal_approx(c) and x > 40 + (y - 43) / 3: im.set_pixel(x, y, _dn(c, 0.18))
	_r(27, 36, 11, 11, lo); _r(27, 36, 11, 5, _dn(skin, 0.32)); _e(32.5, 47, 6, 3, lo)
	match top:
		"tshirt", "longsleeve": for k in range(9): var q: int = absi(k - 4); _r(24 + k * 2, 49 - q, 2, 1, a)
		"shirt":
			for k in range(20, 46, 5): _r(k, 48, 1, 10, c.lerp(a, 0.55))
			_r(18, 53, 29, 1, c.lerp(a, 0.55)); _r(32, 47, 1, 11, _dn(c, 0.3)); for k in range(6): _r(25 + k, 44 + k, 3, 1, Color("#f6efdf")); _r(37 - k, 44 + k, 3, 1, Color("#e6dcc8"))
		"ringer": _e(32, 47, 9, 4.6, a); _e(32.5, 46, 7, 4, lo)
		"racetee":
			for x in range(32 - sh, 32 + sh): for y in range(51, 57): if im.get_pixel(x, y).a > 0.5: im.set_pixel(x, y, a if (x / 3 + y / 3) % 2 == 0 else _dn(c, 0.12))
		"teamtee":
			for x in range(32 - sh, 31): for y in range(43, 58): if im.get_pixel(x, y).is_equal_approx(c): im.set_pixel(x, y, a)
			_r(31, 50, 1, 8, Color("#f4f0e6")); _r(39, 51, 6, 3, Color("#f4f0e6")); _r(40, 52, 4, 1, _dn(c, 0.3))
		"plain", "pitshirt":
			if top == "pitshirt": _r(32 - sh, 50, 7, 8, a); _r(32 + sh - 7, 50, 7, 8, _dn(a, 0.15)); _r(40, 51, 5, 3, Color("#f2c230")); _r(41, 52, 3, 1, _dn(c, 0.4))
			_r(32, 47, 1, 11, _dn(c, 0.3)); for k in range(6): _r(25 + k, 44 + k, 3, 1, _up(c, 0.5)); _r(37 - k, 44 + k, 3, 1, _up(c, 0.25))
			_p(33, 51, _up(c, 0.7)); _p(33, 55, _up(c, 0.7))
		"parka":
			_e(32, 48, 17, 7, Color("#e8dcc4")); _e(32, 49, 13, 5, Color("#c9b894")); _e(32, 47, 9, 4, a); _e(32.5, 46, 6, 3, lo); for x in range(17, 48, 4): _p(x, 46, Color("#c9b894"))
			_r(32, 54, 1, 4, _dn(c, 0.45)); _r(24, 54, 2, 2, _up(c, 0.4)); _r(38, 54, 2, 2, _up(c, 0.4))
		"racesuit": _r(14, 51, 37, 2, Color("#f4f0e6")); _r(14, 53, 37, 2, a); _r(32, 48, 1, 10, _dn(c, 0.45)); _r(26, 45, 13, 3, _up(c, 0.25)); _r(27, 44, 11, 1, Color("#f4f0e6")); _r(40, 48, 5, 2, Color("#f2c230"))
		"hoodie": _e(32, 47, 12, 4, _dn(c, 0.25)); _e(32, 46, 8, 3, lo); _r(28, 49, 1, 7, a); _r(36, 49, 1, 7, a)
		"jacket", "leather", "vest", "suit":
			var inner: Color = Color("#f4f0e6") if top == "suit" else (c if top == "vest" else a)
			var outer: Color = a if top == "vest" else c
			for y in range(45, 58):
				if top == "vest":
					for x in range(32 - sh, 32 + sh):
						if im.get_pixel(x, y).a > 0.5 and absi(x - 32) > 4 + (57 - y) / 3 and y > 47: im.set_pixel(x, y, outer if x < 32 else _dn(outer, 0.15))
				var w: int = maxi(1, (58 - y) / 2)
				if y > 47: _r(32 - w, y, w * 2 + 1, 1, inner)
			if top == "suit": _r(31, 49, 3, 9, a); _r(30, 48, 5, 2, _dn(a, 0.15)); _r(18, 53, 4, 2, a)
			for k in range(9): _r(24 + k, 46 + k, 3, 1, _up(outer, 0.28)); _r(38 - k, 46 + k, 3, 1, _dn(outer, 0.3))
			if top == "leather": _r(17, 52, 4, 1, _up(c, 0.5)); _r(43, 52, 4, 1, Color("#8a90a0"))
		"racing": _r(14, 51, 37, 2, a); _r(14, 53, 37, 2, Color("#f4f0e6")); _r(32, 48, 1, 10, _dn(c, 0.45)); _r(26, 46, 13, 2, Color("#f4f0e6"))
		"overall": _r(21, 48, 4, 10, a); _r(40, 48, 4, 10, _dn(a, 0.15)); _r(21, 54, 23, 4, a); _r(22, 54, 2, 2, Color("#f0be3c")); _r(41, 54, 2, 2, Color("#f0be3c"))
		"apron": _r(25, 46, 2, 6, a); _r(38, 46, 2, 6, a); _r(24, 51, 17, 7, a); _r(24, 51, 17, 1, _up(a, 0.3))
	# Atkı ya da fular
	var nk := str(l.get("neck", "none")); var nc := Color(str(l.get("neckc", "#c8402f")))
	if nk == "fular": _e(32, 46, 11, 4, nc); _r(24, 44, 8, 1, _up(nc, 0.35)); _r(29, 48, 7, 5, nc); _r(31, 53, 3, 2, _dn(nc, 0.25)); _r(29, 49, 7, 1, _dn(nc, 0.3)); for q in [[25, 46], [38, 46], [32, 51]]: _r(q[0], q[1], 2, 1, Color("#f4f0e6"))
	elif nk != "none":
		_e(32, 46, 15, 5.4, nc); _r(20, 43, 14, 1, _up(nc, 0.35)); _e(32, 49, 12, 2, _dn(nc, 0.28)); _r(37, 48, 7, 10, nc); _r(43, 48, 1, 10, _dn(nc, 0.3))
		if nk == "stripe": for x in range(19, 46, 6): _r(x, 43, 3, 6, Color("#f4f0e6"))
		if nk == "stripe": _r(37, 52, 7, 2, Color("#f4f0e6")); _r(37, 56, 7, 2, Color("#f4f0e6"))
		else: for x in range(19, 46, 3): _r(x, 44, 1, 4, _dn(nc, 0.2))
	# Kafa ve kulaklar
	_e(17.5, 25, 3, 4, lo); _e(46.5, 25, 3, 4, lo)
	_e(32, 23, 14.2, 15.5, skin); _e(32, 30, 11.0, 10.0 if fem else 10.6, skin)
	for y in range(14, 41):
		for x in range(38, 47): if im.get_pixel(x, y).is_equal_approx(skin) and float(x) > 43.5 - absf(float(y) - 24.0) * 0.30: im.set_pixel(x, y, lo)
	_r(23, 17, 8, 1, hi)
	_e(23.5, 30, 3, 2, skin.lerp(Color("#e0604a"), 0.24)); _e(40.5, 30, 3, 2, skin.lerp(Color("#d0503e"), 0.28))
	# Gözler, kaşlar, burun, ağız
	var mood := str(l.get("mood", "calm"))
	var brow := _dn(h, 0.12)
	for ex in [23, 37]:
		var left: bool = ex < 30
		if mood == "laugh": # kısık, gülen gözler
			_r(ex + 1, 24, 3, 1, INK); _r(ex, 25, 1, 2, INK); _r(ex + 4, 25, 1, 2, INK); _p(ex + 1, 25, INK); _p(ex + 3, 25, INK)
		else:
			_r(ex, 23, 5, 5, Color("#fbf6ea")); _r(ex, 22, 5, 1, INK); _r(ex + 1, 23, 3, 5, Color("#4a2e1e")); _r(ex + 2, 24, 1, 3, INK); _p(ex + 1, 23, Color("#ffffff")); _r(ex, 28, 5, 1, lo)
			if mood == "wow": _r(ex, 21, 5, 2, Color("#fbf6ea")); _r(ex, 20, 5, 1, INK); _r(ex + 1, 23, 3, 1, Color("#fbf6ea")); _r(ex + 1, 27, 3, 1, Color("#fbf6ea")); _p(ex + 2, 24, Color("#ffffff"))
			if mood == "sad": _r(ex, 23, 5, 1, lo); _r(ex, 24, 5, 1, INK)
			if mood == "stern": _r(ex, 27, 5, 1, lo); _r(ex if left else ex + 3, 23, 2, 1, Color("#fbf6ea")); _r(ex + 3 if left else ex, 23, 2, 1, INK)
		if fem and mood != "laugh": _p(ex - 1 if left else ex + 5, 21, INK); _p(ex - 1 if left else ex + 5, 22, INK)
		var bx: int = ex - (1 if left else 0); var bh: int = 1 if fem else 2
		match mood:
			"wow": _r(bx, 16, 6, bh, brow)
			"laugh": _r(bx + 1, 18, 4, 1, brow); _r(bx, 19, 6, bh, brow)
			"stern": for k in range(3): _r(bx + k * 2, 18 + k if left else 20 - k, 2, bh, brow)
			"sad": for k in range(3): _r(bx + k * 2, 20 - k if left else 18 + k, 2, bh, brow)
			_: _r(bx, 19, 6, bh, brow)
	_r(32, 26, 2, 4, lo); _r(30, 30, 4, 1, _dn(skin, 0.3)); _p(31, 29, hi)
	_mouth(mood, skin, fem, 34)
	# Sakal
	match beard:
		"stubble": for y in range(30, 41): for x in range(18, 47): if im.get_pixel(x, y).a > 0.5 and (y > 35 or x < 24 or x > 41) and (x + y) % 2 == 0 and Vector2((x - 32.0) / 14.0, (y - 27.0) / 14.0).length() < 1.0: im.set_pixel(x, y, im.get_pixel(x, y).lerp(h, 0.42))
		"mustache": _r(26, 31, 12, 2, h); _r(24, 32, 4, 2, h); _r(36, 32, 4, 2, hl); _r(28, 31, 5, 1, hh)
		"goatee": _r(27, 31, 10, 1, h); _r(28, 36, 8, 4, h); _r(29, 40, 6, 1, hl); _r(27, 32, 1, 5, h); _r(36, 32, 1, 5, h)
		"full_beard":
			for y in range(26, 45): for x in range(17, 48):
				var q := Vector2((x - 32.0) / 13.6, (y - 29.0) / 14.5)
				if q.length() < 1.0 and (y > 35 or absf(x - 32.0) > 9.5 - maxf(0.0, y - 30.0) * 0.3): im.set_pixel(x, y, h if x < 40 else hl)
			_r(26, 31, 12, 2, h); _r(25, 32, 2, 4, h); _r(37, 32, 2, 4, h); _mouth(mood if mood != "calm" else "", skin, true, 34); for q in [[24, 38], [29, 41], [34, 39]]: _r(q[0], q[1], 3, 1, hh)
	# Ön saç
	if s != "bald":
		var sc: Color = skin.lerp(h, 0.55) if s == "fade" else h
		for y in range(5, 27):
			for x in range(14, 51):
				var q := Vector2((x + 0.5 - 32.0) / 16.2, (y + 0.5 - 22.0) / 16.6)
				var face := Vector2((x + 0.5 - 32.0) / 13.2, (y + 0.5 - 27.0) / 12.6)
				if q.length() < 1.0 and face.length() > 1.0: im.set_pixel(x, y, (sc if y > 15 else h) if x < 41 else _dn(sc if y > 15 else h, 0.22))
		for k in range(3): _r(23 + k * 3, 8 + k % 2, 5, 1, hh)
		match s:
			"short", "fade": _r(22, 14, 9, 2, h); _r(36, 14, 5, 1, h)
			"side", "bob": _r(20, 13, 18, 3, h); _r(20, 16, 6, 2, h); _r(24, 12, 9, 1, hh); if s == "bob": _r(15, 16, 4, 18, h); _r(46, 16, 3, 18, hl); _r(16, 18, 1, 12, hh)
			"long", "pony", "bun": for k in range(7): _r(18 + k, 20 - k, 3, 2, h); _r(44 - k, 20 - k, 3, 2, hl); if s == "long": _r(15, 18, 4, 26, h); _r(46, 18, 3, 26, hl); _r(16, 20, 1, 18, hh)
			"messy", "mullet": for k in range(5): _r(20 + k * 5, 14, 3, 2 + k % 2 * 2, h); if s == "messy": for q in [[18, 5], [26, 3], [35, 4], [43, 7]]: _r(q[0], q[1], 3, 4, h)
			"spiky": if not covered: for k in range(7): for j in range(7 + k % 2 * 2): _r(17 + k * 4 + j / 4, 10 - j, maxi(1, 4 - j / 2), 1, h if j < 5 else hh)
			"curly": if not covered: for q in [[18, 13], [22, 8], [28, 5], [35, 5], [41, 8], [46, 13], [16, 20], [48, 20]]: _e(q[0], q[1], 5, 5, h); _r(q[0] - 2, q[1] - 2, 3, 1, hh); _r(q[0] + 1, q[1] + 2, 3, 1, hl)
		if s == "bun" and not covered: _e(32, 4, 7, 5, h); _r(28, 2, 5, 1, hh)
	else: _r(24, 11, 8, 2, _up(skin, 0.5))
	# Gözlük
	var g := str(l.get("glasses", "none"))
	if g == "race":
		_r(16, 23, 33, 3, Color("#22262e")); _r(20, 20, 25, 9, Color("#d3392d")); _r(20, 20, 25, 1, Color("#ff8a6a")); _r(22, 22, 21, 5, Color("#ffb84a")); _r(22, 22, 21, 2, Color("#ffe08a")); _r(24, 22, 5, 1, Color("#ffffff")); _r(31, 26, 4, 3, _dn(skin, 0.1))
	elif g != "none":
		for ex in [21, 35]:
			if g == "shades": _r(ex, 21, 9, 7, Color("#1f212b")); _r(ex + 1, 22, 3, 1, Color("#7f8aa8")); _r(ex + 1, 23, 1, 2, Color("#7f8aa8"))
			else: _r(ex, 21, 9, 1, INK); _r(ex, 28, 9, 1, INK); _r(ex, 21, 1, 8, INK); _r(ex + 8, 21, 1, 8, INK); _r(ex + 6, 22, 1, 3, Color("#cfeaf2"))
		_r(30, 23, 5, 1, INK); _r(17, 22, 4, 1, INK); _r(44, 22, 4, 1, INK)
	# Şapka
	var k2 := Color(str(l.get("hatc", "#cc392b"))); var kh := _up(k2, 0.28); var kl := _dn(k2, 0.28)
	match hat:
		"cap", "cap_back", "kasket", "beanie", "scarf", "bandana", "helmet", "openhelmet":
			var ry: float = {"beanie": 17.0, "bandana": 14.6, "kasket": 13.6, "scarf": 16.4, "helmet": 18.0, "openhelmet": 18.0}.get(hat, 15.6)
			for y in range(0, 17 if hat != "helmet" else 40):
				for x in range(12, 53):
					var q := Vector2((x + 0.5 - 32.0) / (17.4 if hat != "helmet" else 18.6), (y + 0.5 - 18.0) / (ry if y < 18 else 22.0))
					if q.length() < 1.0 and not (hat == "helmet" and y > 18 and y < 31 and absi(x - 32) < 14): im.set_pixel(x, y, k2 if x < 41 else kl)
			_r(23, 5, 9, 1, kh); _r(20, 7, 6, 1, kh)
			match hat:
				"cap": _r(15, 14, 35, 2, kl); _e(32, 17, 19, 3.4, _dn(k2, 0.4)); _r(20, 15, 24, 1, kh); _r(27, 7, 10, 6, Color("#f4f0e6")); _r(29, 9, 6, 2, kl)
				"cap_back": _r(15, 14, 35, 3, kl); _e(32, 14, 6, 4, h); _r(26, 14, 12, 2, _dn(k2, 0.45))
				"kasket": _r(13, 11, 39, 4, k2); _r(13, 11, 39, 1, kh); _e(32, 16, 16, 2.6, _dn(k2, 0.45)); for x in range(18, 48, 6): _r(x, 7, 1, 7, _dn(k2, 0.14))
				"beanie": _r(14, 11, 37, 6, kl); for x in range(14, 51, 3): _r(x, 11, 1, 6, _dn(k2, 0.45))
				"bandana": _r(15, 14, 35, 2, kl); for q in [[20, 11], [27, 8], [34, 11], [41, 9], [29, 13]]: _r(q[0], q[1], 2, 2, Color("#f4f0e6")); _r(48, 14, 6, 3, k2); _r(51, 17, 4, 5, kl)
				"scarf": _r(14, 14, 4, 16, k2); _r(47, 14, 4, 16, kl); _r(16, 15, 33, 2, kl); for q in [[21, 10], [29, 6], [37, 10], [44, 12], [15, 20]]: _r(q[0], q[1], 2, 2, Color("#f6e0b0"))
				"openhelmet":
					_r(29, 1, 7, 13, Color("#f4f0e6")); _r(14, 13, 37, 2, kl); _e(32, 17, 17, 3, _dn(k2, 0.45))
					_r(13, 15, 5, 17, k2); _r(47, 15, 5, 17, kl); _r(13, 15, 1, 16, kh); _r(14, 24, 3, 4, Color("#8d95a1")); _r(48, 24, 3, 4, Color("#6f7683")); for k in range(7): _r(18 + k, 34 + k, 2, 1, Color("#22262e")); _r(45 - k, 34 + k, 2, 1, Color("#22262e"))
				"helmet": _r(18, 19, 29, 11, Color("#25465f")); _r(20, 20, 12, 2, Color("#8fd0e4")); _r(14, 13, 37, 3, Color("#f4f0e6"))
		"headphones": _band(); _e(15, 26, 4, 7, k2); _e(50, 26, 4, 7, kl); _r(13, 21, 2, 5, kh)
	_outline()

static func _mouth(mood: String, skin: Color, fem: bool, y: int) -> void:
	var ln: Color = Color("#a8323a") if fem else _dn(skin, 0.5); var soft := _dn(skin, 0.4); var dark := Color("#5a1f22")
	match mood:
		"": _r(28, y, 8, 1, Color("#a85048"))
		"smile": _r(27, y - 1, 10, 1, soft); _r(28, y - 1, 8, 1, ln); _r(28, y, 8, 1, Color("#f6efe0")); _r(29, y + 1, 6, 1, ln); _p(26, y - 2, soft); _p(37, y - 2, soft)
		"laugh": _r(27, y - 1, 10, 1, ln); _r(27, y, 10, 1, Color("#f6efe0")); _r(28, y + 1, 8, 2, dark); _r(30, y + 2, 4, 1, Color("#d0605a")); _r(29, y + 3, 6, 1, ln); _p(26, y - 2, soft); _p(37, y - 2, soft)
		"stern": _r(28, y + 1, 8, 1, ln); _p(27, y + 2, soft); _p(36, y + 2, soft)
		"sad": _r(29, y, 6, 1, ln); _p(28, y + 1, ln); _p(35, y + 1, ln); _p(27, y + 2, soft); _p(36, y + 2, soft)
		"wow": _r(30, y - 1, 4, 5, ln); _r(29, y, 6, 3, ln); _r(30, y, 4, 3, dark)
		_: _r(28, y, 8, 1, ln); _p(27, y - 1, soft); _p(36, y - 1, soft); _r(29, y + 1, 6, 1, Color("#d0605a") if fem else _dn(skin, 0.2))

static func _band() -> void:
	for y in range(0, 22):
		for x in range(12, 53):
			var r := Vector2((x + 0.5 - 32.0) / 18.0, (y + 0.5 - 21.0) / 18.4).length()
			if r < 1.06 and r > 0.93: im.set_pixel(x, y, Color("#2a2c36") if r < 1.0 else Color("#4a4d5a"))
