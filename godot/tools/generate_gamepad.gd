extends "res://tools/pixel_kit.gd"
## Gamepad görselleri: iki gövde şeması (Xbox ve DualShock/DualSense) ve tuş simgeleri.
## Çalıştırma: godot --headless --path . -s tools/generate_gamepad.gd
## Tuşların şemadaki yeri scripts/ui/controls_board.gd içindeki SPOTS ile aynıdır.

const UI := "res://assets/ui/"
const INKC := Color("#23232b")
const PALE := Color("#efe9dc")
const XB := {"a": Color("#58b04a"), "b": Color("#d9483a"), "x": Color("#3a7fd0"), "y": Color("#e8b52e")}
const PSC := {"cross": Color("#7fa8ec"), "circle": Color("#ee6a72"), "square": Color("#e88ac4"), "triangle": Color("#58c4a4")}

func _initialize() -> void:
	_glyphs(); _body("xbox"); _body("ps")
	print("GAMEPAD TAMAM"); quit()

func T(s: String, cx: int, y: int, c: Color) -> void: PixelText.draw(im, s, cx - PixelText.width(s) / 2, y, c)
func icon(n: String) -> void: _outline(); im.save_png(UI + "icons/pad_" + n + ".png")

func disc(cx: float, cy: float, r: float, c: Color) -> void:
	E(cx, cy + 0.8, r, r, dn(c, 0.45)); E(cx, cy, r, r, c); E(cx - 0.6, cy - 0.9, r - 1.4, r - 1.5, up(c, 0.22)); E(cx, cy + 0.2, r - 1.6, r - 1.6, c)

func shape(n: String, cx: int, cy: int, c: Color, k: int = 3) -> void:
	match n:
		"cross": L(cx - k, cy - k, cx + k, cy + k, c); L(cx + k, cy - k, cx - k, cy + k, c); L(cx - k + 1, cy - k, cx + k, cy + k - 1, c); L(cx + k - 1, cy - k, cx - k, cy + k - 1, c)
		"circle":
			for a in range(48): P(cx + roundi(cos(a * TAU / 48) * k), cy + roundi(sin(a * TAU / 48) * k), c)
		"square": R(cx - k, cy - k, k * 2 + 1, k * 2 + 1, c); R(cx - k + 1, cy - k + 1, k * 2 - 1, k * 2 - 1, INKC)
		"triangle": L(cx, cy - k, cx - k, cy + k - 1, c); L(cx, cy - k, cx + k, cy + k - 1, c); L(cx - k, cy + k - 1, cx + k, cy + k - 1, c)

func dpad(cx: int, cy: int, s: int, w: int, lit: String, c: Color) -> void:
	R(cx - s, cy - w, s * 2 + 1, w * 2 + 1, c); R(cx - w, cy - s, w * 2 + 1, s * 2 + 1, c)
	R(cx - s, cy - w, s * 2 + 1, 1, up(c, 0.35)); R(cx - w, cy - s, w * 2 + 1, 1, up(c, 0.35))
	R(cx - s, cy + w, s - w, 1, dn(c, 0.4)); R(cx + w + 1, cy + w, s - w, 1, dn(c, 0.4)); R(cx - w, cy + s, w * 2 + 1, 1, dn(c, 0.4))
	var g := Color("#f2b83a")
	match lit:
		"up": R(cx - w, cy - s, w * 2 + 1, s - w, g)
		"down": R(cx - w, cy + w + 1, w * 2 + 1, s - w, g)
		"left": R(cx - s, cy - w, s - w, w * 2 + 1, g)
		"right": R(cx + w + 1, cy - w, s - w, w * 2 + 1, g)

func _glyphs() -> void:
	for q in XB: new_im(16, 16); disc(7.5, 7.5, 6.2, XB[q]); T(q.to_upper(), 8, 5, Color("#fffaf0")); icon("xb_" + q)
	for q in PSC: new_im(16, 16); disc(7.5, 7.5, 6.2, INKC); shape(q, 7, 7, PSC[q]); icon("ps_" + q)
	for q in [["xb_lb", "LB"], ["xb_rb", "RB"], ["ps_l1", "L1"], ["ps_r1", "R1"]]:
		new_im(16, 16); R(1, 4, 14, 8, PALE); R(2, 3, 12, 10, PALE); R(2, 3, 12, 1, up(PALE, 0.6)); R(2, 12, 12, 1, dn(PALE, 0.35)); T(q[1], 8, 6, INKC); icon(q[0])
	for q in [["xb_lt", "LT"], ["xb_rt", "RT"], ["ps_l2", "L2"], ["ps_r2", "R2"]]:
		new_im(16, 16); R(2, 2, 12, 12, PALE); R(4, 1, 8, 1, PALE); R(1, 6, 14, 8, PALE); R(4, 1, 8, 1, up(PALE, 0.6)); R(1, 13, 14, 1, dn(PALE, 0.35)); T(q[1], 8, 7, INKC); icon(q[0])
	for q in [["ls", "L"], ["rs", "R"]]: new_im(16, 16); E(7.5, 7.5, 6.6, 6.6, Color("#55565f")); E(7.5, 7.5, 5, 5, PALE); T(q[1], 8, 5, INKC); icon(q[0])
	for q in [["l3", "L3"], ["r3", "R3"]]: new_im(16, 16); E(7.5, 7.5, 6.6, 6.6, Color("#55565f")); E(7.5, 7.5, 5.4, 5.4, Color("#f2b83a")); T(q[1], 8, 5, INKC); icon(q[0])
	for q in ["up", "down", "left", "right"]: new_im(16, 16); dpad(7, 7, 6, 2, q, Color("#4a4b55")); icon("d" + q)
	new_im(16, 16); dpad(7, 7, 6, 2, "", Color("#4a4b55")); icon("dpad")
	new_im(16, 16); disc(7.5, 7.5, 6.2, PALE); for k in range(3): R(5, 5 + k * 2, 6, 1, INKC)
	icon("menu")
	new_im(16, 16); disc(7.5, 7.5, 6.2, PALE); R(4, 4, 5, 5, INKC); R(5, 5, 3, 3, PALE); R(7, 7, 5, 4, INKC); R(8, 8, 3, 2, PALE); icon("view")
	new_im(16, 16); disc(7.5, 7.5, 6.2, PALE); R(7, 8, 1, 3, INKC); L(5, 6, 4, 4, INKC); R(7, 4, 1, 3, INKC); L(9, 6, 10, 4, INKC); R(5, 10, 5, 1, INKC); icon("share")

func stick(cx: int, cy: int, c: Color) -> void:
	E(cx, cy, 13.5, 13.5, dn(c, 0.55)); E(cx, cy, 12, 12, dn(c, 0.3)); E(cx, cy + 1.5, 10, 10, Color("#17171c")); E(cx, cy, 10, 10, Color("#3e3f49")); E(cx, cy, 7.4, 7.4, Color("#2c2d35")); E(cx - 1, cy - 1.4, 5.5, 4.6, Color("#383944"))
	for a in range(12): P(cx + roundi(cos(a * TAU / 12) * 9), cy + roundi(sin(a * TAU / 12) * 9), Color("#5c5d69"))

func _body(kind: String) -> void:
	var ps: bool = kind == "ps"
	var c := Color("#e4dfd4") if ps else Color("#474a57")
	var sh := Color("#3a3b45") if ps else Color("#2f3039")
	new_im(200, 134)
	for m in [0, 1]:   # tetikler ve omuzlar gövdenin arkasında kalır
		var x: int = 34 if m == 0 else 136
		R(x + 4, 4, 22, 22, sh); R(x + 6, 2, 18, 2, sh); R(x + 6, 2, 18, 1, up(sh, 0.4)); R(x + 4, 5, 2, 18, up(sh, 0.18)); T(("L2" if m == 0 else "R2") if ps else ("LT" if m == 0 else "RT"), x + 15, 9, PALE)
		var y: int = 21
		R(x - 6, y, 42, 14, up(sh, 0.12)); R(x - 4, y - 1, 38, 1, up(sh, 0.45)); T(("L1" if m == 0 else "R1") if ps else ("LB" if m == 0 else "RB"), x + 15, y + 3, PALE)
	R(48, 32, 104, 52, c); E(50, 60, 36, 30, c); E(149, 60, 36, 30, c)
	for k in range(30): E(38 - k * 0.42, 72 + k * 1.05, 24 - k * 0.24, 22, c); E(161 + k * 0.42, 72 + k * 1.05, 24 - k * 0.24, 22, c)
	for y in range(92, 134):
		for x in range(54, 146):
			if pow((x - 100) / 45.0, 2) + pow((y - 122) / 25.0, 2) <= 1.0: im.set_pixel(x, y, Color(0, 0, 0, 0))
	# ışık üstte, koyuluk altta
	var src: Image = im.duplicate()
	for y in range(31, 134):
		for x in range(200):
			if src.get_pixel(x, y).a < 0.5 or not src.get_pixel(x, y).is_equal_approx(src.get_pixel(100, 60)): continue
			var bottom := false
			for k in range(1, 5): if y + k >= 134 or src.get_pixel(x, y + k).a < 0.5: bottom = true
			if y > 0 and src.get_pixel(x, y - 1).a < 0.5 or y == 32: P(x, y, up(c, 0.55))
			elif bottom: P(x, y, dn(c, 0.28))
			elif y > 104: P(x, y, dn(c, 0.10))
	if ps:
		R(72, 32, 56, 60, Color("#2b2c35")); R(66, 64, 68, 26, Color("#2b2c35")); E(74, 78, 17, 17, Color("#2b2c35")); E(126, 78, 17, 17, Color("#2b2c35"))
		R(80, 34, 40, 24, Color("#4a4c59")); R(80, 34, 40, 1, Color("#7a7d8c")); R(80, 57, 40, 1, Color("#1c1d23")); R(76, 34, 2, 20, Color("#3aa0ee")); R(122, 34, 2, 20, Color("#3aa0ee"))
		dpad(48, 52, 12, 4, "", Color("#3a3b45")); stick(74, 80, Color("#2b2c35")); stick(126, 80, Color("#2b2c35"))
		R(66, 36, 3, 8, Color("#6a6b77")); R(131, 36, 3, 8, Color("#6a6b77"))
		for q in [["triangle", 0, -13], ["circle", 13, 0], ["cross", 0, 13], ["square", -13, 0]]: disc(152 + q[1], 52 + q[2], 6.4, INKC); shape(q[0], 152 + q[1], 52 + q[2], PSC[q[0]])
		E(100, 72, 4, 3, Color("#6a6b77"))
	else:
		stick(50, 52, c); stick(124, 80, c); E(76, 80, 14, 14, dn(c, 0.3)); dpad(76, 80, 11, 4, "", Color("#26272f"))
		E(100, 40, 6.5, 6.5, Color("#d8dbe4")); E(100, 40, 4.5, 4.5, Color("#8f94a2")); E(99, 39, 2.4, 2.2, Color("#c2c6d2"))
		for q in [[87, 54], [113, 54]]: E(q[0], q[1], 4, 4, Color("#26272f")); R(q[0] - 2, q[1] - 1, 4, 1, PALE); R(q[0] - 2, q[1] + 1, 4, 1, PALE)
		for q in [["y", 0, -13], ["b", 13, 0], ["a", 0, 13], ["x", -13, 0]]: disc(150 + q[1], 52 + q[2], 6.4, XB[q[0]]); T(q[0].to_upper(), 151 + q[1], 50 + q[2], Color("#fffaf0"))
	_outline()
	im.save_png(UI + "pad_" + kind + ".png")
