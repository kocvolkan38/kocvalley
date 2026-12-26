extends "res://tools/pixel_kit.gd"
## Kupalar (trophies.png: satır = tür, sütun = klas*3 + derece), üç boy kupa rafı (i_trophy1-3) ve boy aynası.
## Hücre 14×18. Sıra scripts/race/trophies.gd içindeki KINDS ile aynıdır.
## Çalıştır: godot --headless --path . -s tools/generate_trophies.gd

const CW := 14
const CH := 18
const METAL := [["#fff2a8", "#f2c230", "#b0701c"], ["#ffffff", "#c4ccd8", "#727c8c"], ["#f4c69a", "#c87a42", "#7a4020"]]
var a: Color
var b: Color
var c: Color

func _init() -> void:
	var atlas := Image.create(CW * 9, CH * 8, false, Image.FORMAT_RGBA8)
	for kind in range(8):
		for tier in range(3):
			for place in range(3):
				a = Color(METAL[place][0]); b = Color(METAL[place][1]); c = Color(METAL[place][2])
				new_im(CW, CH); _cup(kind, tier); _outline()
				atlas.blit_rect(im, Rect2i(0, 0, CW, CH), Vector2i((tier * 3 + place) * CW, kind * CH))
	atlas.save_png(DIR + "trophies.png")
	_shelves(); _mirror()
	print("KUPALAR TAMAM"); quit()

func _plinth(w: int, h: int, col: Color = Color("#5a3522")) -> int:
	var x: int = 7 - w / 2
	R(x, 17 - h, w, h, col); R(x, 17 - h, w, 1, up(col, 0.35)); R(x + 1, 16, w - 2, 1, dn(col, 0.3))
	if h > 2: R(x + 2, 17 - h + 1, w - 4, 1, b)
	return 17 - h

## Ortası parlak, sağı gölgeli yatay satır
func _bar(y: int, w: int) -> void:
	var x: int = 7 - w / 2
	R(x, y, w, 1, b); R(x, y, maxi(1, w / 4), 1, a); R(x + w - maxi(1, w / 4), y, maxi(1, w / 4), 1, c)

func _cup(kind: int, t: int) -> void:
	match kind:
		0: # sokak: kulplu kupa
			var y := _plinth([6, 8, 8][t], [2, 3, 4][t]); var h: int = [6, 7, 9][t]; var w: int = [6, 6, 8][t]
			_bar(y - 1, 4); _bar(y - 2, 2); _bar(y - 3, 2)
			for k in range(h - 2): _bar(y - 4 - k, w if k > 1 else w - 2)
			R(7 - w / 2, y - h - 1, w, 1, a)
			for s in [-1, 1]: var x: int = 7 - w / 2 - 2 if s < 0 else 7 + w / 2 + 1; R(x, y - h + 1, 1, 3, b if s < 0 else c); P(x - s, y - h, b); P(x - s, y - h + 4, c)
			P(7, y - h + 2, Color("#c8402f")); P(6, y - h + 2, Color("#c8402f"))
			if t == 2: P(6, y - h - 2, a); P(7, y - h - 2, b); P(6, y - h - 3, a)
		1: # pist: uzun kadeh, damalı bant
			var y := _plinth([6, 8, 8][t], 3, Color("#2a2c36")); var h: int = [8, 9, 11][t]
			for k in range(h): _bar(y - 1 - k, [4, 2, 2, 2, 4, 6, 6, 8, 8, 8, 8][k])
			for x in range(4, 10): P(x, y - h + 2, Color("#23252d") if x % 2 == 0 else Color("#f4f0e6")); P(x, y - h + 3, Color("#f4f0e6") if x % 2 == 0 else Color("#23252d"))
		2: # rallikros: taş üstünde metal dağ
			R(3, 13, 8, 4, Color("#7a6a58")); R(4, 12, 6, 1, Color("#9a8a74")); R(3, 16, 8, 1, Color("#54483c"))
			var h: int = [6, 8, 10][t]
			for k in range(h): var w: int = maxi(1, (k + 1) * 8 / h); R(7 - w / 2, 12 - h + k, w, 1, b); R(7 - w / 2, 12 - h + k, maxi(1, w / 3), 1, a); if w > 2: R(7 + w / 2 - w / 3, 12 - h + k, w / 3, 1, c)
			P(7, 12 - h, Color("#ffffff")); R(5, 14, 4, 1, b)
		3: # karting: sütun üstünde direksiyon
			var y := _plinth(6, [2, 3, 3][t], Color("#2f4a6e")); _bar(y - 1, 4); _bar(y - 2, 2); _bar(y - 3, 2)
			var r: float = [3.4, 3.9, 4.6][t]; var cy: float = y - 3.5 - r
			E(6.5, cy, r, r, b); E(6.5, cy, r - 1.4, r - 1.4, Color(0, 0, 0, 0)); _clear(6.5, cy, r - 1.4); R(int(7 - r) + 1, int(cy), int(r * 2) - 1, 1, c); R(6, int(cy), 1, int(r), c); P(6, int(cy), Color("#c8402f")); P(int(7 - r) + 1, int(cy) - 1, a)
		4: # drag: ışık ağacı
			var y := _plinth([6, 6, 8][t], 3, Color("#2a2c36")); var h: int = [8, 10, 12][t]
			R(5, y - h, 4, h, b); R(5, y - h, 1, h, a); R(8, y - h, 1, h, c)
			for k in range(h / 2 - 1): var col: Color = [Color("#f4f0e6"), Color("#f2a030"), Color("#f2a030"), Color("#f2a030"), Color("#58d068"), Color("#58d068")][mini(k, 5)] if k < h / 2 - 2 else Color("#58d068"); P(6, y - h + 1 + k * 2, col); P(7, y - h + 1 + k * 2, dn(col, 0.2))
		5: # pro drag: piston ve alev
			var y := _plinth([6, 8, 8][t], 3, Color("#2a2c36")); _bar(y - 1, 2); _bar(y - 2, 2); _bar(y - 3, 4)
			for k in range(4 + t): _bar(y - 4 - k, 6 if t < 2 else 8); if k % 2 == 1: R(7 - (3 if t < 2 else 4), y - 4 - k, 6 if t < 2 else 8, 1, c)
			var fy: int = y - 8 - t; R(5, fy, 4, 1, Color("#e0502a")); R(5, fy - 1, 3, 1, Color("#f2a030")); P(6, fy - 2, Color("#ffe08a")); if t > 0: P(8, fy - 1, Color("#e0502a")); P(6, fy - 3, Color("#f2a030"))
		6: # çöl: kanatlı güneş
			R(3, 14, 8, 3, Color("#7a2c22")); R(3, 14, 8, 1, Color("#b04a34")); R(5, 15, 4, 1, b); _bar(13, 6); _bar(12, 4)
			E(6.5, 6.5, 3.6, 3.6, b); E(6, 6, 2.2, 2.2, a); P(6, 6, Color("#e0402a")); P(7, 6, Color("#e0402a")); P(6, 7, Color("#a8281c")); P(7, 7, Color("#a8281c")); _bar(11, 2); _bar(10, 4)
			for k in range(4): R(1 + k / 2, 5 + k, 3, 1, a if k < 2 else b); R(10 - k / 2, 5 + k, 3, 1, b if k < 2 else c)
			for q in [[6, 1], [3, 2], [10, 2]]: P(q[0], q[1], a); P(q[0] + 1, q[1], b) if q[0] == 6 else P(q[0], q[1] + 1, b)
		_: # ilk zafer: yıldızlı plaket
			R(3, 6, 8, 11, Color("#6e4128")); R(3, 6, 8, 1, Color("#a06a40")); R(4, 14, 6, 1, b)
			for q in [[6, 8, 2], [4, 9, 6], [5, 10, 4], [5, 11, 1], [8, 11, 1], [6, 11, 2]]: R(q[0], q[1], q[2], 1, a if q[1] < 10 else b)

func _clear(cx: float, cy: float, r: float) -> void:
	for y in range(CH): for x in range(CW): if Vector2((x + 0.5 - cx - 0.5) / r, (y + 0.5 - cy - 0.5) / r).length() < 1.0: im.set_pixel(x, y, Color(0, 0, 0, 0))

func _shelves() -> void:
	# 1: dededen kalma küçük ahşap raf (4 göz)
	var w := Color("#8a5632")
	new_im(64, 34); R(1, 1, 62, 32, w); R(1, 1, 62, 2, up(w, 0.35)); R(3, 4, 58, 18, dn(w, 0.52)); R(3, 4, 58, 1, dn(w, 0.72)); R(3, 22, 58, 1, up(w, 0.4))
	for k in range(2): R(4 + k * 29, 25, 27, 6, up(w, 0.08)); R(4 + k * 29, 25, 27, 1, up(w, 0.3)); R(16 + k * 29, 27, 3, 1, Color("#e0b04a"))
	R(2, 32, 4, 2, dn(w, 0.4)); R(58, 32, 4, 2, dn(w, 0.4)); _outline(); im.save_png(DIR + "i_trophy1.png")
	# 2: cevizden camlı vitrin (10 göz)
	w = Color("#5e3626"); new_im(80, 54); R(1, 1, 78, 52, w); R(1, 1, 78, 1, up(w, 0.4)); R(3, 2, 74, 1, Color("#d8a840"))
	for r in range(2): var y: int = 4 + r * 21; R(4, y, 72, 18, Color("#2a1a1c")); R(4, y, 72, 1, Color("#17100f")); R(4, y + 18, 72, 2, up(w, 0.3)); R(4, y + 1, 72, 1, Color("#4a3426"))
	R(4, 47, 72, 5, up(w, 0.1)); for k in range(3): R(5 + k * 24, 48, 22, 3, dn(w, 0.14)); R(15 + k * 24, 49, 3, 1, Color("#e0b04a"))
	_outline(); im.save_png(DIR + "i_trophy2.png")
	# 3: ışıklı büyük vitrin (21 göz)
	w = Color("#2c303c"); new_im(108, 78); R(1, 1, 106, 76, w); R(1, 1, 106, 1, Color("#8a94a8")); R(3, 2, 102, 1, Color("#f2c230"))
	for r in range(3):
		var y: int = 4 + r * 22; R(4, y, 100, 19, Color("#171a24")); R(4, y, 100, 1, Color("#fff0b8")); R(4, y + 1, 100, 2, Color("#5c5540")); R(4, y + 3, 100, 2, Color("#2e2d2c")); R(4, y + 19, 100, 1, Color("#aab4c4")); R(4, y + 20, 100, 1, Color("#5a6272"))
	R(4, 71, 100, 5, Color("#1e222c")); for k in range(20): R(6 + k * 5, 72, 3, 3, Color("#f4f0e6") if k % 2 == 0 else Color("#3a4150"))
	_outline(); im.save_png(DIR + "i_trophy3.png")

func _mirror() -> void:
	new_im(18, 28); var w := Color("#8a5632"); R(2, 2, 14, 24, w); R(4, 1, 10, 1, up(w, 0.4)); R(2, 2, 14, 1, up(w, 0.35)); R(4, 4, 10, 20, Color("#a8d4e0")); R(4, 4, 10, 6, Color("#cfeaf2")); for k in range(9): P(5 + k, 14 - k, Color("#ffffff")); P(5 + k, 17 - k, Color("#e6f6fa")); R(4, 23, 10, 1, Color("#6fa8b8")); R(7, 1, 4, 1, Color("#e0b04a"))
	_outline(); im.save_png(DIR + "i_w_dressmirror.png")
