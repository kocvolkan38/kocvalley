extends "res://tools/pixel_kit.gd"
## Ağaçlar: tree_<tür>_<mevsim>.png, 48×64 sanat pikseli, gövde dibi (24, 61).
## Türler scripts/world/world_stage.gd içindeki TREES listesinde bölgelere dağılır.
## Çalıştır: godot --headless --path . -s tools/generate_trees.gd

const BARK := Color("#6e4a30")
const SPRING := ["#2a5c30", "#3f8138", "#62a844", "#94cf58", "#c8ea86"]
const SUMMER := ["#1c4a2c", "#2a6636", "#3f8a40", "#66ae4c", "#9fd062"]
const GOLD := ["#7a3a1c", "#b0581f", "#dc8a2a", "#f2b944", "#ffe07c"]
const RED := ["#5e1c1e", "#93292a", "#c8452e", "#ea7440", "#ffab68"]
const YELLOW := ["#7a5a1e", "#b08a28", "#dcb83a", "#f2da62", "#fff3a4"]
const PINE := ["#14382e", "#1d5040", "#2c6e4c", "#46905a", "#74b470"]
const BLOOM := ["#a8527a", "#d47aa0", "#f2a4c0", "#ffcadb", "#fff0f4"]
const SNOW := ["#7f9cb4", "#a9c4d6", "#d4e6f0", "#f0f8fc", "#ffffff"]
const SEASONS := ["spring", "summer", "autumn", "winter"]

func _init() -> void:
	for sp in ["plane", "poplar", "pine", "fruit", "birch", "willow", "maple"]:
		for se in SEASONS:
			new_im(48, 64); call("_" + sp, se); _outline(); im.save_png(DIR + "tree_%s_%s.png" % [sp, se])
	print("AGACLAR TAMAM"); quit()

func _pal(se: String, autumn: Array) -> Array: return {"spring": SPRING, "summer": SUMMER, "autumn": autumn}.get(se, SNOW)

## Dibi genişleyen, kabuklu gövde
func _trunk(x: float, y0: int, y1: int, w: float, c: Color = BARK) -> void:
	for y in range(y0, y1):
		var t: float = float(y - y0) / float(y1 - y0); var h: float = w * (0.36 + 0.14 * t + 0.34 * pow(t, 6.0))
		var a := roundi(x - h); var b := roundi(x + h)
		R(a, y, maxi(2, b - a), 1, c); P(a, y, up(c, 0.24)); P(maxi(a + 1, b - 1), y, dn(c, 0.32))
		if hsh(y / 2, 3, int(x)) > 0.6: P(a + 1 + int(hsh(y / 2, 5, 2) * maxf(1.0, b - a - 2)), y, dn(c, 0.26))

func _branch(x0: int, y0: int, x1: int, y1: int, c: Color, snow: bool) -> void:
	L(x0, y0, x1, y1, c); L(x0 + 1, y0, x1 + 1, y1, dn(c, 0.2))
	if snow: L(x0, y0 - 1, x1, y1 - 1, Color("#eef6fb"))

## Kışın çıplak dallar
func _bare(x: int, top: int, base: int, spread: int, c: Color = BARK) -> void:
	_trunk(x, top + 14, 61, 6.0, c); _trunk(x, top + 4, top + 16, 3.0, c)
	for q in [[-1, 0, 1.0], [1, 4, 0.95], [-1, 9, 0.8], [1, 13, 0.7], [-1, 17, 0.5]]:
		var y: int = base - int(q[1]); var ex: int = x + int(q[0] * spread * q[2]); var ey: int = y - 9 - int(q[1] * 0.35)
		_branch(x, y, ex, ey, c, true)
		for k in [0.45, 0.72]: var mx := int(lerpf(x, ex, k)); var my := int(lerpf(y, ey, k)); L(mx, my, mx + int(q[0] * 3), my - 6, c); P(mx + int(q[0] * 3), my - 7, Color("#eef6fb")); L(mx, my, mx + int(q[0] * 5), my + 1, dn(c, 0.12))
	R(x - 5, 60, 11, 2, Color("#dcebf4"))

func _plane(se: String) -> void:
	if se == "winter": _bare(24, 6, 38, 17); return
	_trunk(24, 34, 62, 9.0, Color("#84664a")); _branch(23, 40, 14, 32, Color("#84664a"), false); _branch(25, 40, 34, 31, Color("#84664a"), false)
	foliage([[24, 17, 15, 14], [13, 25, 11, 11], [35, 25, 11, 11], [24, 30, 14, 9]], _pal(se, GOLD), 21, 4.6)

func _poplar(se: String) -> void:
	if se == "winter":
		_trunk(24, 8, 62, 5.0, Color("#8a7a64"))
		for k in range(9): var y: int = 46 - k * 4; var s: int = -1 if k % 2 == 0 else 1; _branch(24, y, 24 + s * (8 - k / 2), y - 9, Color("#8a7a64"), true)
		R(19, 60, 11, 2, Color("#dcebf4")); return
	_trunk(24, 46, 62, 6.0, Color("#8a7a64"))
	foliage([[24, 12, 6.5, 10], [24, 26, 9, 15], [24, 39, 10, 11]], _pal(se, YELLOW), 33, 3.6)

func _pine(se: String) -> void:
	_trunk(24, 50, 62, 6.0, Color("#5a3a28"))
	var tiers := [[52, 18.0], [43, 15.5], [34, 12.5], [25, 9.5], [16, 6.0]]
	for q in tiers:
		var yb: int = q[0]; var w: float = q[1]
		for y in range(yb - 14, yb + 1):
			var t: float = float(y - yb + 14) / 14.0; var hw: float = w * (0.16 + 0.84 * t)
			for x in range(int(24 - hw), int(24 + hw) + 1):
				var e: float = absf(x - 24) / maxf(1.0, hw)
				if y > yb - 3 and hsh(x / 2, yb, 4) > 0.5 + (yb - y) * 0.2: continue
				var lit: float = (24.0 - x) / maxf(1.0, hw) * 0.55 + (0.5 - t) * 0.5 + (hsh(x, y, 9) - 0.5) * 0.5
				P(x, y, Color(PINE[0] if t > 0.86 or lit < -0.5 else (PINE[1] if lit < -0.1 else (PINE[2] if lit < 0.35 else (PINE[3] if e < 0.95 else PINE[4])))))
				if se == "winter" and (t < 0.34 or (lit > 0.42 and hsh(x / 2, y / 2, 7) > 0.35)): P(x, y, Color("#f4fafd") if lit > -0.1 else Color("#bcd2e2"))
	P(24, 2, Color(PINE[3])); P(24, 3, Color(PINE[2]))
	if se == "spring": for k in range(9): P(12 + int(hsh(k, 1, 3) * 24), 26 + int(hsh(k, 2, 3) * 24), Color("#a6d47e"))
	if se == "autumn": for k in range(6): var x: int = 13 + int(hsh(k, 4, 3) * 21); var y: int = 28 + int(hsh(k, 5, 3) * 20); R(x, y, 2, 2, Color("#8a5a34")); P(x, y, Color("#b88450"))
	if se == "winter": R(18, 60, 13, 2, Color("#dcebf4"))

func _fruit(se: String) -> void:
	if se == "winter": _bare(24, 14, 42, 14, Color("#5e4030")); return
	_trunk(24, 40, 62, 7.0, Color("#5e4030")); _branch(23, 44, 14, 37, Color("#5e4030"), false); _branch(25, 44, 34, 36, Color("#5e4030"), false)
	var b := [[24, 24, 14, 12], [14, 32, 10, 9], [34, 32, 10, 9]]
	foliage(b, BLOOM if se == "spring" else _pal(se, GOLD), 45, 4.2)
	if se == "spring": dots(b, ["#ffffff", "#ffe2ec"], 16, 3); for q in [[8, 58], [15, 61], [36, 60], [41, 57], [31, 62]]: P(q[0], q[1], Color("#ffcadb"))
	if se == "summer": dots(b, ["#d8302a", "#e84a34"], 15, 4)

func _birch(se: String) -> void:
	var w := Color("#ece6da")
	_trunk(21, 14, 62, 5.0, w); _trunk(29, 24, 61, 3.6, w)
	for k in range(9): var y: int = 24 + k * 4; R(20 + (k % 2) * 2, y, 2, 1, Color("#3a3230")); if k % 2 == 0: P(29, y + 1, Color("#3a3230"))
	if se == "winter":
		for q in [[21, 30, 11, 18], [21, 26, 32, 12], [21, 20, 14, 8], [29, 34, 38, 22], [29, 30, 24, 18]]: _branch(q[0], q[1], q[2], q[3], Color("#8a7c70"), true)
		R(16, 60, 17, 2, Color("#dcebf4")); return
	foliage([[21, 12, 10, 10], [14, 23, 8, 8], [29, 21, 11, 10], [22, 30, 9, 6]], _pal(se, YELLOW), 57, 3.4, 0.82)

func _willow(se: String) -> void:
	if se == "winter": _bare(24, 12, 38, 15); for k in range(8): var x: int = 9 + k * 4; L(x, 24 + (k % 3) * 2, x, 40 + (k * 5) % 9, Color("#9a8468")); return
	_trunk(24, 32, 62, 8.0, Color("#6a563e"))
	var pal: Array = _pal(se, YELLOW)
	foliage([[24, 17, 16, 12], [12, 24, 9, 9], [36, 24, 9, 9]], pal, 63, 4.2)
	for k in range(17):
		var x: int = 4 + int(k * 2.45); var y0: int = 24 + int(6.0 * absf(sin(k * 1.7))); var n: int = 17 + int(hsh(k, 2, 8) * 14)
		for j in range(n): var c := Color(pal[1 + (k + j / 3) % 3]); P(x + int(sin(j * 0.3 + k) * 0.8), y0 + j, c); if j % 3 == 0: P(x + 1, y0 + j, Color(pal[3])); if j % 4 == 2: P(x - 1, y0 + j, Color(pal[1]))

func _maple(se: String) -> void:
	if se == "winter": _bare(24, 8, 40, 16, Color("#5a4238")); return
	_trunk(24, 38, 62, 8.0, Color("#5a4238")); _branch(23, 43, 15, 35, Color("#5a4238"), false); _branch(25, 43, 33, 35, Color("#5a4238"), false)
	foliage([[24, 14, 11, 11], [16, 23, 11, 10], [32, 23, 11, 10], [24, 31, 15, 9]], _pal(se, RED), 71, 4.4)
