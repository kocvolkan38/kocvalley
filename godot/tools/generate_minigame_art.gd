extends "res://tools/pixel_kit.gd"
## Mini oyun sahneleri ve parçaları (assets/ui/mini/*.png). 1 sanat pikseli kaydedilir, oyunda 2 kat çizilir.
## Adı bg_ ile başlayanlar 300x150 arka plandır, dış çizgi almaz.
## Çalıştır: godot --headless --path . -s tools/generate_minigame_art.gd

const TO := "res://assets/ui/mini/"
const IRON := Color("#8b929c")
const STEEL := Color("#aeb6c0")
const DARK := Color("#33323a")
const GOLD := Color("#f0bb4e")
const RED := Color("#c8402f")
const BLUE := Color("#3f78b8")
const MINT := Color("#4f9c50")
const CREAM := Color("#f2e6cc")
const WOOD := Color("#a3683a")
const RUBBER := Color("#2b2a31")

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(TO)
	for m in get_method_list():
		var n: String = m["name"]
		if not n.begins_with("m_"): continue
		call(n)
		n = n.substr(2)
		if not n.begins_with("bg_") and not n in ["glass"]: _outline()
		im.save_png(TO + n + ".png")
	print("MINI OYUN CIZIMLERI TAMAM"); quit()

# --- Yardımcılar -------------------------------------------------------------
func ring(cx: float, cy: float, r0: float, r1: float, c: Color) -> void:
	for y in range(int(cy - r1) - 1, int(cy + r1) + 2):
		for x in range(int(cx - r1) - 1, int(cx + r1) + 2):
			var d := Vector2(x - cx, y - cy).length()
			if d <= r1 and d >= r0: P(x, y, c)
func ball(cx: float, cy: float, r: float, c: Color) -> void:
	E(cx, cy, r, r, dn(c, 0.28)); E(cx - r * 0.08, cy - r * 0.08, r * 0.86, r * 0.86, c); E(cx - r * 0.28, cy - r * 0.28, r * 0.42, r * 0.42, up(c, 0.28))
func hole(cx: float, cy: float, r: float) -> void: E(cx, cy, r, r, Color("#17151b")); E(cx + 0.4, cy + 0.6, r - 1, r - 1, Color("#26232b"))
## Köşesi kırpılmış, üstü açık altı koyu levha
func plate(x: int, y: int, w: int, h: int, c: Color) -> void:
	R(x + 1, y, w - 2, h, c); R(x, y + 1, w, h - 2, c); R(x + 1, y, w - 2, 1, up(c, 0.4)); R(x, y + 1, 1, h - 2, up(c, 0.2))
	R(x + 1, y + h - 1, w - 2, 1, dn(c, 0.4)); R(x + w - 1, y + 1, 1, h - 2, dn(c, 0.3))
func hexnut(cx: int, cy: int, c: Color) -> void:
	R(cx - 3, cy - 2, 7, 5, c); R(cx - 2, cy - 3, 5, 7, c); R(cx - 2, cy - 3, 5, 1, up(c, 0.45)); R(cx - 3, cy - 2, 1, 5, up(c, 0.25)); R(cx - 2, cy + 3, 5, 1, dn(c, 0.4)); R(cx - 1, cy - 1, 3, 3, dn(c, 0.35)); P(cx, cy, dn(c, 0.6))
func grain(x: int, y: int, w: int, h: int, c: Color, amt: float, s: int) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w): if hsh(xx, yy, s) < amt: P(xx, yy, c)

# --- Arka planlar --------------------------------------------------------------
func m_bg_shop() -> void:
	new_im(300, 150)
	R(0, 0, 300, 112, Color("#8f9a86"))
	for y in range(0, 112, 14):
		R(0, y, 300, 1, Color("#7f8a77"))
		for x in range(-10 + (y / 14 % 2) * 14, 300, 28): R(x, y, 1, 14, Color("#7f8a77"))
	grain(0, 0, 300, 112, Color("#99a48f"), 0.05, 3)
	R(0, 0, 300, 3, Color("#5f6a5a")); R(0, 92, 300, 20, Color("#6b7564")); R(0, 91, 300, 1, Color("#a9b39d"))
	# takım panosu
	for q in [[8, 10], [232, 10]]:
		var px: int = q[0]; plate(px, 9, 60, 46, WOOD)
		for y in range(13, 52, 4): for x in range(px + 4, px + 58, 4): P(x, y, dn(WOOD, 0.35))
		for k in range(4):
			var tx: int = px + 8 + k * 13; var th: int = 14 + (k * 7) % 11
			R(tx, 16, 3, th, STEEL); R(tx, 16, 1, th, up(STEEL, 0.4)); R(tx - 1, 13, 5, 4, STEEL); P(tx + 1, 13, dn(WOOD, 0.4)); R(tx, 16 + th, 3, 8, [RED, BLUE, GOLD, MINT][k]); R(tx + 2, 17, 1, th, dn(STEEL, 0.3))
	# tezgah
	R(0, 112, 300, 4, up(WOOD, 0.34)); R(0, 116, 300, 22, WOOD)
	for y in [122, 130]: R(0, y, 300, 1, dn(WOOD, 0.26))
	for k in range(70): var gx := int(hsh(k, 2, 1) * 300); var gy := 117 + int(hsh(k, 5, 2) * 20); R(gx, gy, 3 + int(hsh(k, 1, 8) * 9), 1, dn(WOOD, 0.14))
	R(0, 138, 300, 12, dn(WOOD, 0.5)); R(0, 138, 300, 1, dn(WOOD, 0.7))
func m_bg_floor() -> void:
	new_im(300, 150)
	for y in range(0, 150): for x in range(0, 300): P(x, y, Color("#7b7d80") if (x / 30 + y / 30) % 2 == 0 else Color("#84868a"))
	for y in range(0, 150, 30): R(0, y, 300, 1, Color("#686a6e"))
	for x in range(0, 300, 30): R(x, 0, 1, 150, Color("#686a6e"))
	grain(0, 0, 300, 150, Color("#8f9196"), 0.04, 5); grain(0, 0, 300, 150, Color("#6c6e72"), 0.04, 9)
	for q in [[40, 120, 22, 9], [262, 30, 17, 8], [236, 132, 26, 7]]: E(q[0], q[1], q[2], q[3], Color(0.15, 0.13, 0.15, 0.30)); E(q[0] - 4, q[1] - 1, q[2] * 0.5, q[3] * 0.5, Color(0.15, 0.13, 0.15, 0.28))
func m_bg_pit() -> void:
	new_im(300, 150)
	R(0, 0, 300, 150, Color("#55565e")); grain(0, 0, 300, 150, Color("#62636c"), 0.10, 5); grain(0, 0, 300, 150, Color("#484952"), 0.10, 8)
	R(0, 0, 300, 34, Color("#d8d2c2")); R(0, 30, 300, 4, Color("#8f8a7e"))
	for k in range(6):
		R(4 + k * 50, 4, 42, 26, Color("#3b3d46"))
		for y in range(6, 28, 4): R(5 + k * 50, y, 40, 2, Color("#4a4d58"))
		R(4 + k * 50, 4, 42, 2, [RED, BLUE, GOLD, MINT, Color("#8a4fa0"), Color("#e07a2e")][k])
	for k in range(0, 300, 12): R(k, 34, 6, 3, RED); R(k + 6, 34, 6, 3, CREAM)
	for x in [22, 276]: R(x, 46, 3, 98, GOLD)
	R(22, 141, 257, 3, GOLD)
	for k in range(26): var a := int(hsh(k, 1, 4) * 280); L(a, 100 + int(hsh(k, 3, 4) * 46), a + 14, 100 + int(hsh(k, 3, 4) * 46), Color(0.1, 0.1, 0.12, 0.25))
func m_bg_water() -> void:
	new_im(300, 150)
	R(0, 0, 300, 26, Color("#5fae52")); grain(0, 0, 300, 26, Color("#78c266"), 0.12, 2); grain(0, 0, 300, 26, Color("#4c9444"), 0.12, 7)
	for k in range(44): var x := int(hsh(k, 6, 1) * 300); var h := 8 + int(hsh(k, 7, 1) * 10); R(x, 28 - h, 1, h, Color("#3f7f3c")); if k % 4 == 0: R(x - 1, 26 - h, 2, 5, Color("#8a5a35"))
	R(0, 24, 300, 3, Color("#b99a62")); R(0, 27, 300, 123, Color("#3f8fc0"))
	for y in range(27, 150):
		P(0, y, Color("#3f8fc0")); if y > 90: R(0, y, 300, 1, Color("#3a84b4"))
	for k in range(90): var y := 32 + int(hsh(k, 1, 3) * 114); R(int(hsh(k, 2, 3) * 290), y, 4 + int(hsh(k, 4, 3) * 9), 1, Color("#7cc4e4") if k % 3 else Color("#2f74a4"))
	for q in [[60, 60], [214, 48], [250, 110]]: E(q[0], q[1], 11, 5, Color("#3f8a4a")); E(q[0] - 1, q[1] - 1, 9, 3.4, Color("#5fae5c")); L(q[0], q[1], q[0] + 11, q[1] + 1, Color("#3f8fc0"))
	E(62, 57, 3, 2.4, Color("#f59ac0")); P(62, 56, GOLD)

# --- Jant, bijon, anahtar --------------------------------------------------------
func m_wheel() -> void:
	new_im(98, 98); var c := 48.5
	E(c, c, 47, 47, RUBBER); ring(c, c, 42, 46, Color("#3b3a43"))
	for k in range(40): var a := k * TAU / 40; L(roundi(c + cos(a) * 44), roundi(c + sin(a) * 44), roundi(c + cos(a) * 47), roundi(c + sin(a) * 47), Color("#1b1a20"))
	ring(c, c, 33, 34.4, Color("#55545e")); E(c, c, 32, 32, Color("#1d1c22")); ring(c, c, 28, 32, STEEL); ring(c, c, 31, 32, up(STEEL, 0.4)); ring(c, c, 28, 28.8, dn(STEEL, 0.4))
	for k in range(5):
		var a := -PI / 2 + k * TAU / 5
		for w in range(-4, 5):
			var o := Vector2(-sin(a), cos(a)) * w * 0.9
			L(roundi(c + cos(a) * 10 + o.x), roundi(c + sin(a) * 10 + o.y), roundi(c + cos(a) * 29 + o.x * 0.7), roundi(c + sin(a) * 29 + o.y * 0.7), up(STEEL, 0.25) if w < -1 else (dn(STEEL, 0.28) if w > 2 else STEEL))
	E(c, c, 15, 15, dn(STEEL, 0.16)); E(c, c, 14, 14, STEEL); E(c, c, 6, 6, dn(STEEL, 0.4)); E(c - 1, c - 1, 4, 4, RED)
	for k in range(5): var a := -PI / 2 + PI / 5 + k * TAU / 5; hole(c + cos(a) * 10.5, c + sin(a) * 10.5, 2)
func m_hub() -> void:
	new_im(62, 62); var c := 30.5
	E(c, c, 30, 30, dn(IRON, 0.3)); E(c, c, 28, 28, IRON)
	for r in [17, 20, 23, 26]: ring(c, c, r, r + 0.8, dn(IRON, 0.16))
	E(c, c, 14, 14, dn(IRON, 0.35)); E(c, c, 12, 12, Color("#6a5240")); E(c, c, 5, 5, dn(IRON, 0.5)); E(c - 1, c - 1, 3, 3, STEEL)
	for k in range(5): var a := -PI / 2 + PI / 5 + k * TAU / 5; ball(c + cos(a) * 9.5, c + sin(a) * 9.5, 1.8, STEEL)
	R(48, 14, 13, 34, dn(RED, 0.1)); R(48, 14, 13, 2, up(RED, 0.3)); R(48, 46, 13, 2, dn(RED, 0.4)); R(52, 20, 5, 22, dn(RED, 0.3))
func m_nut() -> void: new_im(11, 11); hexnut(5, 5, GOLD)
func m_nut_done() -> void: new_im(11, 11); hexnut(5, 5, Color("#66c46f"))
func m_nut_off() -> void: new_im(11, 11); hole(5, 5, 3)
func m_wrench() -> void:
	new_im(64, 15); R(12, 5, 34, 5, STEEL); R(12, 5, 34, 1, up(STEEL, 0.5)); R(12, 9, 34, 1, dn(STEEL, 0.35)); E(7, 7, 6, 6, STEEL); E(7, 7, 3, 3, DARK); R(5, 1, 5, 1, up(STEEL, 0.5))
	R(44, 3, 18, 9, RED); R(44, 3, 18, 2, up(RED, 0.3)); R(44, 10, 18, 2, dn(RED, 0.35))
	for x in range(47, 61, 3): R(x, 5, 1, 5, dn(RED, 0.35)); R(38, 4, 6, 7, GOLD)
func m_gun() -> void:
	new_im(44, 34); plate(12, 4, 28, 13, RED); R(12, 7, 28, 2, up(RED, 0.3)); R(2, 7, 11, 7, STEEL); R(2, 7, 11, 1, up(STEEL, 0.4)); R(0, 8, 3, 5, dn(STEEL, 0.3))
	R(26, 16, 9, 15, DARK); R(26, 16, 2, 15, up(DARK, 0.2)); R(23, 17, 3, 5, GOLD); R(28, 30, 5, 3, STEEL); R(34, 8, 4, 5, dn(RED, 0.4))
func m_dial() -> void:
	new_im(92, 92); var c := 45.5
	E(c, c, 45, 45, dn(IRON, 0.35)); E(c, c, 43, 43, IRON); E(c, c, 40, 40, dn(CREAM, 0.12)); E(c, c + 0.5, 38.5, 38.5, CREAM)
	for k in range(41): var a := deg_to_rad(150.0 + k * 6.0); var r0 := 31.0 if k % 5 == 0 else 34.0; L(roundi(c + cos(a) * r0), roundi(c + sin(a) * r0), roundi(c + cos(a) * 37), roundi(c + sin(a) * 37), Color("#5a4434"))
	hexnut(45, 72, IRON)

# --- Motor, yağ --------------------------------------------------------------------
func m_engine() -> void:
	new_im(176, 84)
	plate(8, 26, 160, 56, dn(IRON, 0.12))
	for x in range(16, 164, 12): R(x, 50, 2, 28, dn(IRON, 0.32)); R(x + 2, 50, 1, 28, up(IRON, 0.12))
	plate(2, 40, 172, 8, IRON)
	for x in range(8, 172, 20): hexnut(x, 44, STEEL)
	plate(14, 8, 148, 32, RED)
	for y in range(13, 36, 5): R(20, y, 136, 2, dn(RED, 0.22)); R(20, y, 136, 1, up(RED, 0.12))
	R(14, 9, 148, 2, up(RED, 0.4)); plate(62, 16, 52, 16, dn(RED, 0.35)); text("16V", 80, 21, GOLD)
	E(134, 10, 11, 5, dn(IRON, 0.4)); E(134, 9, 9, 4, Color("#17151b")); R(0, 54, 9, 16, DARK); R(167, 54, 9, 16, DARK)
func m_can() -> void:
	new_im(46, 40); plate(10, 8, 28, 30, Color("#e0a32e")); R(12, 16, 24, 14, CREAM); R(12, 16, 24, 1, up(CREAM, 0.5)); E(24, 23, 4, 5, dn(Color("#b0701e"), 0.3)); P(24, 17, dn(Color("#b0701e"), 0.3)); R(12, 31, 24, 2, RED)
	R(18, 2, 14, 3, DARK); R(18, 2, 2, 7, DARK); R(30, 2, 2, 7, DARK)
	for k in range(4): R(9 - k * 2, 9 - k * 2 + 1, 4, 5, Color("#c98d22"))
	R(0, 1, 5, 4, dn(Color("#c98d22"), 0.3))
func m_funnel() -> void:
	new_im(34, 24)
	for k in range(12): R(2 + k, 3 + k, 30 - k * 2, 1, BLUE if k > 1 else up(BLUE, 0.4)); R(14, 14, 6, 10, dn(BLUE, 0.2)); E(16.5, 3, 15, 2.4, dn(BLUE, 0.4))
func m_glass() -> void:
	new_im(26, 112); R(3, 0, 20, 112, Color("#cfe6ee")); R(0, 0, 26, 4, IRON); R(0, 108, 26, 4, IRON); R(0, 3, 26, 1, OUT); R(0, 107, 26, 1, OUT); R(2, 4, 1, 103, OUT); R(23, 4, 1, 103, OUT)
	R(0, 0, 26, 1, up(IRON, 0.4)); R(5, 6, 2, 98, Color("#ffffff"))
	for y in range(12, 104, 10): R(18, y, 5, 1, Color("#7c98a4"))

# --- Kablo kutusu --------------------------------------------------------------------
func m_fusebox() -> void:
	new_im(66, 120); plate(1, 1, 64, 118, Color("#3f424c")); R(5, 5, 56, 110, Color("#2b2d35")); R(5, 5, 56, 1, Color("#1a1b21"))
	for k in range(4): R(9, 11 + k * 26, 48, 21, Color("#50535f")); R(9, 11 + k * 26, 48, 1, up(Color("#50535f"), 0.3))
	for q in [[3, 3], [61, 3], [3, 115], [61, 115]]: P(q[0], q[1], STEEL)
func m_battery() -> void:
	new_im(66, 120); plate(1, 14, 64, 104, Color("#2f5f95")); plate(1, 14, 64, 16, Color("#26282f")); R(8, 6, 12, 9, RED); R(46, 6, 12, 9, Color("#3d3f49")); R(8, 6, 12, 2, up(RED, 0.4)); R(46, 6, 12, 2, STEEL)
	for k in range(4): R(9, 11 + k * 26, 48, 21, Color("#24466e")); R(9, 11 + k * 26, 48, 1, dn(Color("#24466e"), 0.4))

# --- Paslı levha ------------------------------------------------------------------------
func m_rustplate() -> void:
	new_im(212, 116); plate(1, 1, 210, 114, Color("#7d8794")); R(10, 12, 192, 1, dn(Color("#7d8794"), 0.25)); R(10, 102, 192, 1, dn(Color("#7d8794"), 0.25))
	plate(78, 42, 56, 32, Color("#6b7480"))
	for y in range(47, 70, 5): R(84, y, 44, 2, DARK)
	rust(1, 1, 210, 114, 0.22, 7); rust(1, 70, 90, 45, 0.3, 9); rust(150, 1, 60, 50, 0.3, 4)
	grain(1, 1, 210, 114, Color("#5e3a22"), 0.02, 3)
func bolt(c: Color) -> void:
	new_im(21, 21); E(10, 10, 10, 10, dn(c, 0.42)); E(10, 10, 8.6, 8.6, dn(c, 0.15)); hexnut(10, 10, c)
	R(6, 7, 9, 7, c); R(7, 6, 7, 9, c); R(7, 6, 7, 1, up(c, 0.45)); R(6, 7, 1, 7, up(c, 0.25)); R(7, 14, 7, 1, dn(c, 0.4)); R(14, 8, 1, 6, dn(c, 0.3)); R(9, 9, 3, 3, dn(c, 0.4))
func m_bolt() -> void: bolt(Color("#a8683c"))
func m_bolt_hot() -> void: bolt(GOLD)
func m_bolt_out() -> void: new_im(21, 21); E(10, 10, 9, 9, dn(IRON, 0.3)); hole(10, 10, 6.5)

# --- Silindirler ----------------------------------------------------------------------------
func m_block() -> void:
	new_im(248, 104); plate(1, 24, 246, 78, IRON); plate(1, 12, 246, 14, dn(IRON, 0.18)); R(1, 96, 246, 6, dn(IRON, 0.35))
	for k in range(4):
		var x := 12 + k * 58; R(x, 24, 48, 66, dn(IRON, 0.45)); R(x + 3, 26, 42, 64, Color("#211f27")); R(x + 3, 26, 2, 64, Color("#3a3843"))
		R(x + 18, 2, 12, 14, CREAM); R(x + 18, 2, 3, 14, up(CREAM, 0.6)); R(x + 27, 2, 3, 14, dn(CREAM, 0.2)); R(x + 20, 14, 8, 12, STEEL); R(x + 21, 0, 6, 3, DARK)
		text(str(k + 1), x + 23, 92, CREAM)
func m_piston() -> void:
	new_im(42, 44); plate(1, 1, 40, 22, STEEL)
	for y in [5, 9, 13]: R(1, y, 40, 1, dn(STEEL, 0.5)); R(4, 2, 3, 19, up(STEEL, 0.35)); R(33, 2, 5, 19, dn(STEEL, 0.2))
	E(20.5, 17, 4, 4, DARK); R(17, 21, 8, 22, dn(IRON, 0.1)); R(17, 21, 2, 22, up(IRON, 0.25)); R(23, 21, 2, 22, dn(IRON, 0.35))

# --- Fren takımı ----------------------------------------------------------------------------
func m_disc() -> void:
	new_im(66, 66); var c := 32.5
	E(c, c, 32, 32, dn(STEEL, 0.35)); E(c, c, 30.5, 30.5, STEEL)
	for r in [16, 19, 22, 25, 28]: ring(c, c, r, r + 0.7, dn(STEEL, 0.14))
	for k in range(18): var a := k * TAU / 18; hole(c + cos(a) * (21 + k % 3 * 3), c + sin(a) * (21 + k % 3 * 3), 1.4)
	E(c, c, 13, 13, dn(IRON, 0.3)); E(c, c, 11, 11, IRON); hole(c, c, 4)
	for k in range(5): var a := k * TAU / 5; hole(c + cos(a) * 7.6, c + sin(a) * 7.6, 1.2)
func m_pad() -> void:
	new_im(22, 44); plate(1, 1, 8, 42, DARK); plate(8, 5, 12, 34, Color("#8a5a3c")); grain(9, 6, 10, 32, Color("#a87850"), 0.2, 4); R(12, 21, 6, 2, dn(Color("#8a5a3c"), 0.4))
func m_caliper() -> void:
	new_im(36, 58); plate(6, 1, 28, 56, RED); R(1, 12, 10, 34, dn(RED, 0.2)); R(6, 3, 28, 3, up(RED, 0.35)); plate(12, 14, 16, 30, dn(RED, 0.25)); E(20, 22, 5, 5, dn(RED, 0.45)); E(20, 36, 5, 5, dn(RED, 0.45)); E(19, 21, 3, 3, STEEL); E(19, 35, 3, 3, STEEL)
func m_cap() -> void: new_im(26, 26); ball(12.5, 12.5, 12, STEEL); E(12, 12, 5, 5, dn(STEEL, 0.2)); hexnut(12, 12, GOLD)
func m_tray() -> void:
	new_im(66, 126); plate(1, 1, 64, 124, Color("#4a4f5c")); R(4, 4, 58, 118, Color("#363a45")); R(4, 4, 58, 1, Color("#23262e"))
	for y in range(12, 120, 12): R(4, y, 58, 1, Color("#3d414d"))

# --- Radyatör -------------------------------------------------------------------------------------
func m_radiator() -> void:
	new_im(212, 134); plate(1, 12, 210, 121, DARK); R(9, 20, 194, 105, Color("#2c8f8a")); R(9, 20, 194, 4, Color("#59c4b8"))
	for x in range(14, 200, 9): R(x, 24, 1, 101, Color("#277f7c"))
	R(88, 0, 36, 14, IRON); R(88, 0, 36, 2, up(IRON, 0.4)); R(94, 4, 24, 6, GOLD); R(0, 40, 9, 16, RUBBER); R(203, 90, 9, 16, RUBBER)

# --- Triger -----------------------------------------------------------------------------------------
func pulley(r: float, c: Color) -> void:
	var s := int(r * 2) + 7; new_im(s, s); var m := (s - 1) / 2.0
	var n := int(r * 1.4)
	for k in range(n): var a := k * TAU / n; E(m + cos(a) * (r + 0.6), m + sin(a) * (r + 0.6), 1.6, 1.6, c)
	E(m, m, r, r, c); ring(m, m, r - 1.6, r - 0.6, up(c, 0.3)); E(m, m, r * 0.72, r * 0.72, dn(c, 0.22))
	for k in range(5): var a := k * TAU / 5 + 0.3; E(m + cos(a) * r * 0.46, m + sin(a) * r * 0.46, r * 0.15, r * 0.15, Color("#211f27"))
	E(m, m, r * 0.24, r * 0.24, c); hexnut(int(m), int(m), GOLD)
	E(m, m - r * 0.86, 2.4, 2.4, OUT); E(m, m - r * 0.86, 1.6, 1.6, Color("#ff5a4a"))
func m_pulley_l() -> void: pulley(26, IRON)
func m_pulley_s() -> void: pulley(17, STEEL)

# --- Amortisör -----------------------------------------------------------------------------------------
func m_press() -> void:
	new_im(120, 140); plate(4, 2, 112, 12, GOLD)
	for x in range(8, 112, 12): L(x, 13, x + 6, 3, DARK); L(x + 1, 13, x + 7, 3, DARK); L(x + 2, 13, x + 8, 3, DARK)
	for x in [6, 104]: R(x, 14, 10, 116, dn(GOLD, 0.12)); R(x, 14, 2, 116, up(GOLD, 0.3)); R(x + 8, 14, 2, 116, dn(GOLD, 0.35))
	plate(1, 128, 118, 11, dn(GOLD, 0.2))
func m_pressplate() -> void: new_im(84, 14); plate(1, 1, 82, 12, STEEL); R(4, 9, 76, 1, dn(STEEL, 0.3))
func m_shock() -> void: new_im(24, 60); plate(4, 24, 16, 32, BLUE); R(6, 25, 3, 30, up(BLUE, 0.35)); R(10, 2, 4, 24, STEEL); R(10, 2, 1, 24, up(STEEL, 0.5)); R(8, 0, 8, 4, IRON); R(8, 55, 8, 5, IRON)

# --- Kaynak ------------------------------------------------------------------------------------------------
func m_pipe() -> void:
	new_im(252, 54); var c := STEEL
	for y in range(50): var t := y / 49.0; R(1, 2 + y, 250, 1, up(c, 0.45) if t > 0.12 and t < 0.24 else (dn(c, 0.5) if t > 0.88 else (dn(c, 0.3) if t > 0.7 else (dn(c, 0.12) if t < 0.06 or t > 0.5 else c))))
	for x in [26, 220]: R(x, 0, 8, 54, dn(IRON, 0.1)); R(x, 6, 8, 5, up(IRON, 0.4)); R(x, 44, 8, 8, dn(IRON, 0.4))
	R(38, 26, 178, 2, Color("#3a3036")); grain(38, 24, 178, 6, Color("#55474a"), 0.3, 2)
func m_torch() -> void:
	new_im(40, 40)
	for k in range(16): R(4 + k, 4 + k, 6, 5, IRON if k > 5 else GOLD)
	for k in range(12): R(20 + k, 20 + k, 8, 7, dn(RED, 0.1)); R(2, 2, 5, 5, dn(GOLD, 0.2)); R(28, 24, 6, 3, up(RED, 0.3)); R(33, 34, 6, 6, RUBBER)

# --- Dizüstü ---------------------------------------------------------------------------------------------------
func m_laptop() -> void:
	new_im(236, 146); plate(14, 1, 208, 116, Color("#3b3d47")); R(20, 7, 196, 104, Color("#12202a")); R(20, 7, 196, 1, Color("#0a1218"))
	for x in range(20, 216, 14): R(x, 7, 1, 104, Color("#1a2f3b"))
	for y in range(13, 111, 14): R(20, y, 196, 1, Color("#1a2f3b"))
	plate(1, 118, 234, 27, Color("#4b4e5a"))
	for r in range(3): for k in range(26): R(12 + k * 8 + r * 2, 122 + r * 5, 6, 3, Color("#2b2d36")); R(90, 138, 56, 5, Color("#3b3d47"))

# --- Dişliler ----------------------------------------------------------------------------------------------------
func gear(r: float, c: Color) -> void:
	var s := int(r * 2) + 11; new_im(s, s); var m := (s - 1) / 2.0; var n := roundi(r * 0.8)
	for k in range(n):
		var a := k * TAU / n
		for w in range(-2, 3): var o := Vector2(-sin(a), cos(a)) * w * 0.8; L(roundi(m + cos(a) * (r - 3) + o.x), roundi(m + sin(a) * (r - 3) + o.y), roundi(m + cos(a) * (r + 3) + o.x * 0.7), roundi(m + sin(a) * (r + 3) + o.y * 0.7), c if w < 1 else dn(c, 0.25))
	E(m, m, r - 1, r - 1, c); ring(m, m, r - 4, r - 3, dn(c, 0.3)); ring(m, m, r - 5.2, r - 4, up(c, 0.3)); E(m, m, r * 0.45, r * 0.45, dn(c, 0.22)); E(m, m, r * 0.3, r * 0.3, up(c, 0.15)); hole(m, m, 3)
func m_gear_10() -> void: gear(10, Color("#d0a04a"))
func m_gear_15() -> void: gear(15, STEEL)
func m_gear_20() -> void: gear(20, Color("#c0704a"))
func m_gearcase() -> void:
	new_im(200, 134); plate(1, 1, 198, 132, dn(IRON, 0.08)); R(8, 8, 184, 118, Color("#3a3640")); R(8, 8, 184, 2, Color("#24212a")); grain(8, 10, 184, 116, Color("#443f4b"), 0.08, 3)
	for q in [[4, 4], [100, 4], [195, 4], [4, 129], [100, 129], [195, 129]]: hexnut(clampi(q[0], 5, 194), clampi(q[1], 5, 128), STEEL)
func m_shaft() -> void: new_im(13, 13); E(6, 6, 6, 6, dn(IRON, 0.4)); E(6, 6, 4, 4, STEEL); E(5, 5, 1.6, 1.6, up(STEEL, 0.5))

# --- Kapı, tabanca, bez, cam ------------------------------------------------------------------------------------------
## Boyanacak kapı: gri astar; kaplama oyunda hücre hücre renklenir
func m_door() -> void:
	new_im(208, 124); var c := Color("#b9b4ab")
	R(8, 44, 192, 74, c); R(6, 48, 196, 66, c)
	for k in range(38): R(30 + int(k * 0.55), 44 - k, 146 - k, 1, c)
	for k in range(30): R(38 + int(k * 0.5), 42 - k, 62 - int(k * 0.35), 1, Color("#8fb8c8") if k % 9 else Color("#b5d6e0")); R(106, 42 - k, 60 - k, 1, Color("#8fb8c8") if k % 9 else Color("#b5d6e0"))
	R(6, 70, 196, 1, dn(c, 0.25)); R(6, 71, 196, 1, up(c, 0.3)); R(8, 114, 192, 4, dn(c, 0.3)); R(164, 58, 22, 6, dn(c, 0.4)); R(164, 58, 22, 2, STEEL)
func m_spray() -> void:
	new_im(40, 44); R(4, 14, 28, 9, STEEL); R(4, 14, 28, 2, up(STEEL, 0.5)); R(0, 15, 5, 6, dn(STEEL, 0.3)); R(22, 22, 9, 20, DARK); R(22, 22, 2, 20, up(DARK, 0.2)); R(18, 23, 3, 9, GOLD); plate(10, 1, 14, 13, RED); R(12, 3, 3, 9, up(RED, 0.4)); R(24, 40, 5, 4, STEEL)
func m_rag() -> void: new_im(34, 26); E(17, 13, 15, 10, Color("#e8a13c")); E(14, 10, 11, 7, up(Color("#e8a13c"), 0.25)); L(6, 14, 26, 18, dn(Color("#e8a13c"), 0.3)); L(10, 8, 20, 6, up(Color("#e8a13c"), 0.5)); R(4, 18, 6, 4, dn(Color("#e8a13c"), 0.15)); R(25, 16, 6, 5, dn(Color("#e8a13c"), 0.2))
func m_windscreen() -> void:
	new_im(236, 118); var c := Color("#c8402f")
	for k in range(100): var i := int((99 - k) * 0.30); R(4 + i, 8 + k, 228 - i * 2, 1, c)
	for k in range(82): var i := int((81 - k) * 0.30); R(18 + i, 16 + k, 200 - i * 2, 1, Color("#7fb4cc") if (k + 200) % 41 > 6 else Color("#a4d0e0"))
	for k in range(60): L(70 + k / 3, 20 + k, 92 + k / 3, 20 + k, Color("#a4d0e0"))
	R(4, 106, 228, 10, dn(c, 0.3)); R(4, 106, 228, 1, up(c, 0.3)); L(60, 104, 128, 92, DARK); L(60, 103, 128, 91, DARK); L(140, 104, 204, 92, DARK); L(140, 103, 204, 91, DARK)

# --- Pit --------------------------------------------------------------------------------------------------------------------
## Yandan yarış arabası (tekersiz); tekerler ayrı çizilir
func m_pitcar() -> void:
	new_im(236, 74); var c := Color("#e8e2d2")
	for k in range(28): R(66 + int(k * -0.9) + 14, 2 + k, 92 + int(k * 1.5), 1, c)
	for k in range(22): R(84 - int(k * 0.8), 6 + k, 38 + int(k * 0.7), 1, Color("#4f7f94")); R(128, 6 + k, 28 + int(k * 0.9), 1, Color("#4f7f94"))
	R(4, 30, 228, 32, c); R(2, 34, 232, 24, c); R(4, 30, 228, 2, up(c, 0.5)); R(2, 56, 232, 6, dn(c, 0.4)); R(2, 44, 232, 5, RED); R(2, 50, 232, 2, BLUE)
	R(224, 36, 9, 6, GOLD); R(2, 36, 7, 7, RED); R(0, 20, 26, 4, DARK); R(8, 24, 3, 7, DARK); R(120, 32, 1, 28, dn(c, 0.4)); R(106, 36, 9, 2, dn(c, 0.5))
	for x in [50, 188]: E(x, 58, 23, 22, Color("#1b1a20"))
	for y in range(62, 74): R(27, y, 46, 1, Color(0, 0, 0, 0)); R(165, y, 46, 1, Color(0, 0, 0, 0))
	for y in range(62, 74): for x in range(236): im.set_pixel(x, y, Color(0, 0, 0, 0))
	E(134, 53, 8, 6.5, CREAM); text("07", 130, 51, DARK)
func m_pitwheel() -> void:
	new_im(40, 40); E(19.5, 19.5, 19, 19, RUBBER); ring(19.5, 19.5, 16.6, 18, Color("#45444d")); E(19.5, 19.5, 11.5, 11.5, STEEL); ring(19.5, 19.5, 10.4, 11.5, up(STEEL, 0.4))
	for k in range(5): var a := -PI / 2 + k * TAU / 5; E(19.5 + cos(a) * 7, 19.5 + sin(a) * 7, 2.4, 2.4, DARK)
	E(19.5, 19.5, 3, 3, RED)
func m_jack() -> void:
	new_im(86, 44); R(2, 34, 60, 6, RED); R(2, 34, 60, 1, up(RED, 0.4)); E(8, 40, 4, 4, RUBBER); E(56, 40, 4, 4, RUBBER)
	for k in range(20): R(16 + k, 33 - k, 8, 3, dn(RED, 0.15))
	R(30, 10, 18, 4, STEEL); R(30, 10, 18, 1, up(STEEL, 0.5))
func m_jackbar() -> void: new_im(60, 9); R(1, 2, 44, 5, STEEL); R(1, 2, 44, 1, up(STEEL, 0.5)); R(42, 1, 17, 7, DARK); R(42, 1, 17, 1, up(DARK, 0.3))
func m_nozzle() -> void: new_im(58, 34); R(0, 13, 20, 6, STEEL); R(0, 13, 20, 1, up(STEEL, 0.5)); plate(18, 8, 26, 16, RED); R(20, 10, 22, 3, up(RED, 0.35)); R(28, 23, 6, 9, DARK); R(42, 10, 16, 12, RUBBER); R(42, 12, 16, 2, up(RUBBER, 0.25))
func m_bumper() -> void:
	new_im(256, 84); var c := Color("#e8e2d2")
	plate(3, 10, 250, 60, c); R(3, 12, 250, 3, up(c, 0.5)); R(20, 66, 216, 14, DARK); R(20, 66, 216, 2, Color("#4a4953")); R(78, 40, 100, 22, DARK)
	for x in range(82, 176, 8): R(x, 42, 2, 18, Color("#4a4953"))
	for x in [10, 214]: plate(x, 22, 32, 18, Color("#f4d98a")); R(x + 3, 25, 26, 5, Color("#fff4c4"))
	R(3, 58, 74, 3, RED); R(180, 58, 73, 3, RED)
func m_tape() -> void: new_im(22, 22); E(10.5, 10.5, 10, 10, STEEL); ring(10.5, 10.5, 8, 9, up(STEEL, 0.4)); E(10.5, 10.5, 5, 5, Color("#8a5a35")); hole(10.5, 10.5, 3.5)
func m_marshal() -> void:
	new_im(52, 92); var sk := Color("#ecc39e")
	R(16, 34, 20, 30, Color("#e07a2e")); R(16, 34, 20, 2, up(Color("#e07a2e"), 0.4)); R(16, 48, 20, 3, CREAM); R(24, 34, 3, 30, CREAM); R(18, 64, 7, 22, BLUE); R(27, 64, 7, 22, BLUE); R(17, 85, 9, 5, DARK); R(27, 85, 9, 5, DARK)
	E(26, 21, 11, 12, sk); R(14, 8, 24, 9, RED); R(14, 8, 24, 2, up(RED, 0.4)); R(12, 16, 28, 2, dn(RED, 0.3)); P(22, 23, OUT); P(22, 24, OUT); P(30, 23, OUT); P(30, 24, OUT); R(24, 28, 5, 1, dn(sk, 0.4)); R(12, 18, 4, 10, DARK); R(36, 18, 4, 10, DARK)
	R(9, 36, 7, 18, Color("#e07a2e")); R(36, 36, 7, 18, Color("#e07a2e")); R(9, 54, 7, 6, sk); R(36, 54, 7, 6, sk)
func m_pad_arrow() -> void:
	new_im(30, 30); plate(1, 1, 28, 28, Color("#f2dfb0")); R(2, 25, 26, 3, dn(Color("#f2dfb0"), 0.3))
	for k in range(7): R(14 - k, 6 + k, k * 2 + 2, 1, Color("#3a2416")); R(12, 13, 6, 9, Color("#3a2416"))

# --- Balık ---------------------------------------------------------------------------------------------------------------------
func fish(w: int, h: int, c: Color, belly: Color) -> void:
	new_im(w + 12, h + 8); var m := (h + 7) / 2.0; E(w * 0.5 + 1, m, w * 0.5, h * 0.5, c); E(w * 0.5 + 1, m + h * 0.18, w * 0.42, h * 0.28, belly)
	for k in range(9): R(w - 1 + k, int(m) - k / 2 - 1, 1, k + 2, dn(c, 0.15)); L(int(w * 0.4), int(m - h * 0.5), int(w * 0.7), int(m - h * 0.5) - 2, dn(c, 0.2))
	E(7, m - 2, 1.8, 1.8, CREAM); P(7, int(m) - 2, OUT); L(12, int(m) - 3, 12, int(m) + 3, dn(c, 0.3))
	for x in range(16, w - 4, 4): P(x, int(m) - 2, up(c, 0.35)); P(x + 2, int(m), up(c, 0.2))
func m_fish_1() -> void: fish(26, 11, Color("#7d9aa8"), CREAM)
func m_fish_2() -> void: fish(34, 15, Color("#8a9a4a"), Color("#e8dca0"))
func m_fish_3() -> void: fish(44, 19, Color("#e07a3a"), Color("#ffd9a0"))
func m_float() -> void:
	new_im(11, 17); E(5, 9, 4.6, 5, CREAM)
	for y in range(9, 15): for x in range(11): if im.get_pixel(x, y).a > 0.5: P(x, y, RED); R(5, 0, 1, 5, DARK); P(3, 6, Color.WHITE)
func m_dock() -> void:
	new_im(96, 40)
	for k in range(5): plank(0, 2 + k * 6, 92, 6, Color("#a3683a") if k % 2 == 0 else Color("#96602f"))
	for x in [6, 78]: R(x, 30, 6, 10, dn(WOOD, 0.35)); R(x, 0, 6, 5, up(WOOD, 0.1))
func m_star() -> void: new_im(17, 17); star(GOLD)
func m_star_off() -> void: new_im(17, 17); star(Color("#7a675a"))
func star(c: Color) -> void:
	for q in [[8, 1, 1], [7, 3, 3], [7, 5, 3], [1, 6, 15], [2, 7, 13], [3, 8, 11], [4, 9, 9], [4, 10, 9], [3, 11, 11], [3, 12, 11], [3, 13, 4], [10, 13, 4], [2, 14, 3], [12, 14, 3]]: R(q[0], q[1], q[2], 1, c)
	R(7, 4, 3, 1, c); R(8, 2, 1, 1, c); R(7, 3, 1, 5, up(c, 0.5)); R(3, 7, 5, 1, up(c, 0.4))

# --- İşletmeler: kafe, büfe, yıkama, elektrik, folyo, galeri ------------------------------------------------------------
## Tezgah arkası: açık boyalı duvar, raf, ahşap tezgah
func m_bg_counter() -> void:
	new_im(300, 150)
	R(0, 0, 300, 104, Color("#d9c9a4")); grain(0, 0, 300, 104, Color("#e2d4b2"), 0.06, 3); R(0, 0, 300, 3, Color("#8f7a58"))
	for x in range(0, 300, 20): R(x, 66, 1, 38, Color("#c4b28a"))
	R(0, 64, 300, 2, Color("#efe3c4")); R(0, 66, 300, 1, Color("#a8946c"))
	R(0, 104, 300, 46, WOOD); R(0, 104, 300, 3, up(WOOD, 0.4)); R(0, 107, 300, 1, dn(WOOD, 0.2)); R(0, 140, 300, 10, dn(WOOD, 0.45))
	for y in [116, 128]: R(0, y, 300, 1, dn(WOOD, 0.25))
	grain(0, 108, 300, 31, dn(WOOD, 0.14), 0.07, 6)
## Yıkama yeri: fayans duvar, ıslak zemin, su gideri
func m_bg_wash() -> void:
	new_im(300, 150)
	for y in range(0, 90): for x in range(0, 300): P(x, y, Color("#8fc0cc") if (x / 12 + y / 12) % 2 == 0 else Color("#a4d0d8"))
	for y in range(0, 90, 12): R(0, y, 300, 1, Color("#7aaab8"))
	for x in range(0, 300, 12): R(x, 0, 1, 90, Color("#7aaab8"))
	R(0, 0, 300, 4, Color("#4a6a78")); R(0, 40, 300, 6, BLUE); R(0, 40, 300, 1, up(BLUE, 0.4)); R(0, 88, 300, 3, Color("#4a6a78"))
	R(0, 91, 300, 59, Color("#6e7a82")); grain(0, 91, 300, 59, Color("#7c8890"), 0.10, 4)
	for q in [[40, 140, 30, 4], [150, 144, 44, 4], [252, 138, 28, 4]]: E(q[0], q[1], q[2], q[3], Color("#8fb4c4")); E(q[0] - 6, q[1] - 1, q[2] * 0.5, 1.5, Color("#cfe8ee"))
	for x in range(110, 190, 6): R(x, 146, 4, 2, DARK)
## Elektrik panosu: koyu yeşil devre levhası
func m_bg_board() -> void:
	new_im(300, 150); var c := Color("#2f5a48")
	R(0, 0, 300, 150, Color("#3a3844")); grain(0, 0, 300, 150, Color("#44424f"), 0.08, 3)
	plate(38, 8, 224, 134, c); grain(40, 10, 220, 130, up(c, 0.08), 0.08, 5)
	for q in [[43, 13], [252, 13], [43, 132], [252, 132]]: E(q[0] + 2, q[1] + 2, 3, 3, IRON); P(q[0] + 2, q[1] + 2, DARK)
func m_griddle() -> void:
	new_im(236, 66); plate(2, 12, 232, 46, Color("#8b929c")); R(8, 16, 220, 34, DARK)
	for x in range(10, 226, 4): R(x, 16, 1, 34, up(DARK, 0.14))
	R(8, 52, 220, 4, dn(IRON, 0.35)); for x in [30, 86, 142, 198]: E(x + 4, 54, 3, 3, RED); P(x + 3, 53, up(RED, 0.5))
	R(14, 58, 8, 7, DARK); R(214, 58, 8, 7, DARK); R(2, 12, 232, 2, up(STEEL, 0.5))
## Beyaz ekmek; pişme rengi oyunda verilir
func m_bread() -> void:
	new_im(38, 26); var c := Color("#f4ead2"); R(3, 5, 32, 17, c); E(10, 6, 8, 5, c); E(27, 6, 8, 5, c); R(3, 5, 1, 17, Color("#ffffff")); R(4, 20, 30, 3, Color("#c9b896"))
	for x in [10, 18, 26]: R(x, 7, 2, 12, Color("#cdbb98"))
	R(1, 12, 3, 3, Color("#ffe9a0")); R(34, 14, 3, 3, Color("#ffe9a0"))
func m_plate_w() -> void: new_im(44, 14); E(22, 7, 20, 5.5, Color("#c9c4b8")); E(22, 6, 20, 5, Color("#f6f0e2")); E(22, 6, 13, 3, Color("#ddd5c4"))
func m_bell() -> void: new_im(34, 24); R(4, 18, 26, 4, DARK); E(17, 16, 11, 11, GOLD); R(0, 18, 34, 1, Color(0, 0, 0, 0)); R(4, 18, 26, 4, DARK); E(13, 11, 3, 4, up(GOLD, 0.5)); R(15, 2, 4, 4, dn(GOLD, 0.3)); im.fill_rect(Rect2i(0, 22, 34, 2), Color(0, 0, 0, 0))
func m_note() -> void:
	new_im(44, 22); var c := Color("#e6e6e6"); R(1, 1, 42, 20, c); R(1, 1, 42, 1, Color("#ffffff")); R(1, 20, 42, 1, Color("#a8a8a8")); R(3, 3, 38, 16, Color("#cfcfcf")); R(4, 4, 36, 14, c); E(35, 11, 5, 5, Color("#bdbdbd"))
func m_coin() -> void: new_im(22, 22); E(10.5, 10.5, 10, 10, dn(GOLD, 0.25)); E(10, 10, 9, 9, GOLD); ring(10, 10, 6.6, 7.6, dn(GOLD, 0.2)); R(4, 5, 3, 3, up(GOLD, 0.6))
func m_drawer() -> void:
	new_im(200, 36); plate(1, 1, 198, 34, Color("#5a4a42")); for k in range(4): R(6 + k * 48, 5, 44, 26, dn(Color("#5a4a42"), 0.4)); R(6 + k * 48, 5, 44, 2, dn(Color("#5a4a42"), 0.65))
# Raf ürünleri 26x26
func m_it_tea() -> void: new_im(26, 26); E(13, 22, 10, 3, CREAM); for k in range(15): R(9 - int(absf(k - 8) * 0.25) + (1 if k > 5 and k < 10 else 0), 5 + k, 9 + int(absf(k - 8) * 0.4) - (2 if k > 5 and k < 10 else 0), 1, Color("#b8401f") if k > 2 else Color("#f0d9c0")); R(10, 9, 1, 9, Color("#e87a4a"))
func m_it_toast() -> void: new_im(26, 26); R(3, 9, 20, 11, Color("#c8863c")); E(8, 9, 5, 3, Color("#c8863c")); E(18, 9, 5, 3, Color("#c8863c")); R(3, 14, 20, 2, Color("#ffd24a")); for x in [7, 12, 17]: R(x, 8, 2, 5, Color("#8a5426")); R(4, 7, 5, 1, Color("#e8b06a"))
func m_it_ayran() -> void: new_im(26, 26); for k in range(16): R(7 + k / 6, 7 + k, 12 - k / 3, 1, Color("#f2f2ee")); R(7, 11, 11, 4, BLUE); R(6, 5, 14, 3, Color("#cfd6dc")); R(8, 8, 2, 12, Color("#ffffff"))
func m_it_simit() -> void: new_im(26, 26); ring(13, 13, 4.5, 10.5, Color("#b8692a")); ring(12.5, 12.5, 6.5, 8.6, Color("#d88a3e")); for k in range(16): var a := k * TAU / 16; P(int(13 + cos(a) * 7.5), int(13 + sin(a) * 7.5), CREAM)
func m_it_cake() -> void: new_im(26, 26); for k in range(14): R(4 + (13 - k) / 2, 6 + k, 18 - (13 - k) / 2, 1, Color("#8a4a2a") if k > 4 else Color("#f6e2e2")); R(4, 13, 18, 2, Color("#f6e2e2")); E(16, 5, 2.5, 2.5, RED); R(3, 20, 20, 2, CREAM)
func m_it_coffee() -> void: new_im(26, 26); R(6, 9, 13, 12, CREAM); R(6, 9, 13, 3, Color("#6a3f26")); R(18, 12, 4, 2, CREAM); R(20, 13, 2, 5, CREAM); R(18, 17, 4, 2, CREAM); R(7, 12, 2, 8, Color("#ffffff")); R(4, 21, 17, 2, Color("#c9bfa8")); for q in [[9, 3], [13, 5], [16, 2]]: R(q[0], q[1], 1, 4, Color("#e8e8ee"))
func m_it_paper() -> void: new_im(26, 26); R(4, 4, 18, 19, Color("#e8e4d8")); R(4, 4, 18, 1, Color("#ffffff")); R(6, 6, 14, 3, DARK); R(6, 11, 6, 5, Color("#8a9aa8")); for y in [11, 13, 15, 18, 20]: R(13 if y < 17 else 6, y, 7 if y < 17 else 14, 1, Color("#a8a498"))
func m_it_water() -> void: new_im(26, 26); R(9, 8, 8, 15, Color("#9ad4ee")); R(8, 11, 10, 11, Color("#9ad4ee")); R(8, 14, 10, 4, BLUE); R(11, 3, 4, 3, BLUE); R(10, 6, 6, 2, Color("#c8ecf8")); R(9, 9, 1, 12, Color("#e8f8ff"))
func m_it_gum() -> void: new_im(26, 26); R(3, 9, 20, 9, Color("#e86a9a")); R(3, 9, 20, 2, Color("#ffb0cc")); R(3, 9, 4, 9, Color("#f6f0e2")); R(9, 13, 11, 2, CREAM); R(3, 17, 20, 1, Color("#a83a68"))
func m_it_chips() -> void: new_im(26, 26); R(6, 4, 14, 19, GOLD); R(6, 4, 14, 2, up(GOLD, 0.5)); R(6, 21, 14, 2, dn(GOLD, 0.3)); E(13, 13, 5, 5, RED); E(13, 13, 3, 2, Color("#ffe9a0")); R(7, 6, 1, 15, up(GOLD, 0.4))
func m_it_cell() -> void: new_im(26, 26); for q in [5, 14]: R(q, 6, 7, 17, DARK); R(q, 6, 7, 6, GOLD); R(q + 2, 4, 3, 2, STEEL); R(q + 1, 7, 1, 15, up(DARK, 0.4)); R(q + 2, 16, 3, 1, CREAM)
func m_it_soda() -> void: new_im(26, 26); R(10, 3, 6, 6, Color("#7a4a26")); R(8, 9, 10, 14, Color("#8a5426")); R(8, 13, 10, 5, CREAM); R(9, 14, 8, 1, RED); R(9, 16, 8, 1, RED); R(10, 2, 6, 2, GOLD); R(9, 10, 1, 12, Color("#c88a4a"))
func m_sponge() -> void: new_im(36, 24); R(2, 4, 32, 16, GOLD); R(2, 4, 32, 3, up(GOLD, 0.45)); R(2, 14, 32, 6, MINT); R(2, 14, 32, 1, up(MINT, 0.3)); for q in [[7, 9], [14, 11], [21, 8], [28, 10], [11, 7], [25, 12]]: R(q[0], q[1], 2, 2, dn(GOLD, 0.3))
func m_lance() -> void: new_im(54, 40); L(14, 12, 44, 34, DARK); L(14, 13, 44, 35, DARK); L(15, 12, 45, 34, STEEL); L(14, 14, 43, 35, DARK); R(6, 6, 12, 9, RED); R(6, 6, 12, 2, up(RED, 0.4)); R(2, 8, 5, 5, STEEL); R(42, 32, 10, 6, DARK)
func m_lamp_off() -> void: new_im(30, 38); E(15, 13, 11, 11, Color("#6a7480")); E(12, 9, 4, 4, Color("#98a4b0")); R(10, 23, 10, 9, IRON); for y in [25, 28]: R(10, y, 10, 1, DARK); R(12, 32, 6, 3, DARK); L(11, 14, 15, 18, DARK); L(15, 18, 19, 14, DARK)
func m_lamp_on() -> void: new_im(30, 38); E(15, 13, 11, 11, Color("#ffd84a")); E(14, 12, 7, 7, Color("#fff6c0")); R(10, 23, 10, 9, IRON); for y in [25, 28]: R(10, y, 10, 1, DARK); R(12, 32, 6, 3, DARK)
func m_cell() -> void: new_im(30, 40); R(3, 6, 24, 31, DARK); R(3, 6, 24, 10, RED); R(3, 6, 24, 2, up(RED, 0.4)); R(6, 2, 6, 4, STEEL); R(18, 2, 6, 4, STEEL); R(8, 22, 14, 2, CREAM); R(14, 26, 2, 7, CREAM); R(11, 29, 8, 2, CREAM); R(4, 8, 1, 28, up(DARK, 0.25))
func m_squeegee() -> void: new_im(38, 30); R(2, 2, 34, 8, BLUE); R(2, 2, 34, 2, up(BLUE, 0.45)); R(2, 10, 34, 3, CREAM); R(14, 13, 10, 15, DARK); R(14, 13, 2, 15, up(DARK, 0.3))
func m_btn_hold() -> void: new_im(92, 26); plate(1, 1, 90, 24, GOLD); R(3, 21, 86, 3, dn(GOLD, 0.3))
func m_btn_sell() -> void: new_im(92, 26); plate(1, 1, 90, 24, MINT); R(3, 21, 86, 3, dn(MINT, 0.3))
