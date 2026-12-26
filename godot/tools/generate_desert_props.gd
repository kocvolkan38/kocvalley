extends "res://tools/pixel_kit.gd"
## Sarıkum Çölü'nün eşyaları (ds_*.png): kamp çadırları, kaktüsler, kayalar, vaha, su geçidi, terk edilmiş yapılar.
## Çalıştır: godot --headless --path godot -s tools/generate_desert_props.gd

const ROCK := Color("#b8653f")
const SAND := Color("#dcb26c")
const CLOTH := Color("#efe2c4")
const RED := Color("#b8382c")
const TEAL := Color("#2f8a86")
const WOOD := Color("#8a5a35")
const STEEL := Color("#7a828f")
const LEAF := Color("#4f8a4a")

func _init() -> void:
	render_all("ds_", ["rugs"])
	print("COL ESYALARI TAMAM")
	quit()

# --- Bitkiler ---------------------------------------------------------------
func _trunk(x: int, y: int, w: int, h: int, c: Color = LEAF) -> void:
	R(x + 1, y, w - 2, h, c); R(x, y + 2, w, h - 2, c)
	R(x + 1, y + 1, 1, h - 1, up(c, 0.35)); R(x + w - 2, y + 2, 2, h - 2, dn(c, 0.32))
	for k in range(x + 3, x + w - 2, 3): R(k, y + 2, 1, h - 2, dn(c, 0.18))
	for k in range(y + 3, y + h - 1, 4): P(x, k, Color("#f3ecd0")); P(x + w - 1, k + 1, Color("#e6d9ae")); P(x + w / 2, k + 2, Color("#e6d9ae"))
func _bloom(x: int, y: int) -> void: R(x, y, 3, 2, Color("#ef6f8f")); P(x + 1, y - 1, Color("#ffd1dc"))
func s_cactus1() -> void:
	new_im(28, 42); _trunk(10, 3, 9, 37)
	R(4, 19, 7, 6, LEAF); _trunk(2, 10, 6, 14); R(18, 15, 6, 6, dn(LEAF, 0.12)); _trunk(20, 6, 6, 14, dn(LEAF, 0.06)); _bloom(13, 2); _bloom(4, 9)
	R(6, 39, 16, 2, Color("#b98647"))
func s_cactus2() -> void:
	new_im(24, 32); _trunk(8, 3, 8, 27); R(15, 14, 5, 5, dn(LEAF, 0.1)); _trunk(17, 6, 5, 12); _bloom(10, 2); R(4, 29, 15, 2, Color("#b98647"))
func s_cactus3() -> void: ## yassı dikenli incir
	new_im(30, 24)
	for q in [[9, 15, 6, 7, 0.0], [20, 16, 6, 6, 0.1], [15, 9, 5, 6, -0.1], [24, 9, 4, 5, 0.05], [5, 8, 4, 4, 0.0]]:
		var c: Color = LEAF.lerp(Color("#7fae5a"), 0.35).darkened(maxf(0.0, q[4]))
		E(q[0], q[1], q[2], q[3], dn(c, 0.3)); E(q[0] - 0.6, q[1] - 0.6, q[2] - 0.8, q[3] - 0.8, c); E(q[0] - 1.6, q[1] - 2, q[2] * 0.4, q[3] * 0.35, up(c, 0.25))
		P(int(q[0]), int(q[1]), Color("#f3ecd0")); P(int(q[0]) + 2, int(q[1]) + 2, Color("#f3ecd0")); P(int(q[0]) - 2, int(q[1]) + 2, Color("#f3ecd0"))
	for q in [[14, 3], [24, 4], [5, 4]]: R(q[0], q[1], 2, 3, Color("#d8433a")); P(q[0], q[1], Color("#ff9a7a"))
func _palm(lean: float, h: int) -> void:
	new_im(56, h + 18)
	var top := Vector2(28 + lean * 12.0, 17); var foot := Vector2(27, h + 15)
	for k in range(h):
		var t: float = float(k) / h; var p := foot.lerp(top, t); p.x += sin(t * PI) * lean * -4.0
		var w: int = 5 if t < 0.2 else 4
		R(int(p.x) - w / 2, int(p.y), w, 1, Color("#9a6a40") if k % 4 != 0 else Color("#6f4a2b")); P(int(p.x) - w / 2, int(p.y), Color("#c4925c"))
	for a in [[-1.0, 0.10, 22], [-0.8, -0.55, 19], [-0.2, -1.0, 13], [0.5, -0.8, 17], [1.0, -0.15, 22], [0.9, 0.42, 18], [-0.85, 0.5, 18]]:
		var n: int = a[2]
		for k in range(n):
			var t: float = float(k) / n; var p := top + Vector2(a[0], a[1]) * k + Vector2(0, t * t * 13.0)
			var hgt: int = int(sin(minf(1.0, t * 1.25 + 0.15) * PI) * 5.0) + 1
			var c: Color = LEAF if a[1] < 0.0 else dn(LEAF, 0.16)
			R(int(p.x), int(p.y) - 1, 1, 2, up(c, 0.3)); R(int(p.x), int(p.y) + 1, 1, hgt, c if k % 3 != 0 else dn(c, 0.3))
	for q in [[-3, 2], [2, 3], [-1, 4]]: E(top.x + q[0], top.y + q[1], 2, 2, Color("#8a4a26")); P(int(top.x) + q[0] - 1, int(top.y) + q[1] - 1, Color("#d08a4a"))
func s_palm() -> void: _palm(0.6, 42)
func s_palm2() -> void: _palm(-0.8, 34)
func s_drybush() -> void:
	new_im(22, 15)
	for k in range(13):
		var a: float = lerpf(-2.8, -0.34, k / 12.0); var n: int = 6 + int(hsh(k, 3) * 5.0)
		for j in range(n): P(11 + int(cos(a) * j), 13 + int(sin(a) * j), Color("#a07a44") if (k + j) % 3 else Color("#d3a862"))
	R(7, 13, 9, 1, Color("#7a5a32"))
func s_grasses() -> void:
	new_im(18, 11)
	for k in range(9):
		var x: int = 2 + k * 2 - (k % 2); var h: int = 4 + int(hsh(k, 8) * 5.0)
		for j in range(h): P(x + (1 if j > 3 and k % 2 == 0 else (-1 if j > 4 else 0)), 10 - j, Color("#c9b25a") if j > h - 3 else Color("#94913f"))
func s_skull() -> void: ## öküz kafatası
	new_im(20, 13); var b := Color("#f0e6cf")
	R(6, 3, 8, 5, b); R(7, 8, 6, 3, b); R(8, 11, 4, 1, dn(b, 0.2)); R(7, 5, 2, 2, OUT); R(11, 5, 2, 2, OUT); R(9, 8, 2, 2, dn(b, 0.35)); R(6, 3, 8, 1, up(b, 0.6))
	for s in [-1, 1]:
		var x: int = 6 if s < 0 else 13
		for k in range(5): P(x + s * (k + 1), 4 - int(k * 0.8), dn(b, 0.12)); P(x + s * (k + 1), 5 - int(k * 0.8), dn(b, 0.3))

# --- Kayalar ----------------------------------------------------------------
## Katmanlı kızıl kaya: üstü güneşli, önü şeritli
func _rock(x: int, y: int, w: int, h: int, top: int, s: int, c: Color = ROCK) -> void:
	for xx in range(w):
		var e: float = sin(PI * (xx + 0.5) / w)
		var up_y: int = int((1.0 - pow(e, 0.42)) * h * 0.55 + hsh((x + xx) / 3, s, 6) * 2.4)
		var lip: int = up_y + int(top * (0.7 + 0.3 * e))
		for yy in range(up_y, h):
			var band: float = [0.0, 0.10, -0.08, 0.05, -0.14][int((yy + sin(xx * 0.22 + s) * 1.6) / 3.0) % 5]
			var q: Color = up(c, 0.34) if yy < lip else (up(c, band) if band > 0.0 else dn(c, -band + 0.10))
			if yy == up_y: q = up(c, 0.55)
			elif yy == lip: q = dn(c, 0.36)
			if xx > w * 0.72 and yy >= lip: q = dn(q, 0.22)
			if yy >= lip and hsh((xx + s) / 4, yy / 6, 5) > 0.86: q = dn(q, 0.16)
			P(x + xx, y + yy, q)
	R(x + 2, y + h - 2, w - 4, 2, dn(c, 0.45))
func s_rock_big() -> void: new_im(62, 40); _rock(1, 8, 40, 31, 9, 3); _rock(30, 16, 31, 23, 7, 8, dn(ROCK, 0.06)); _rock(10, 27, 18, 12, 4, 5, up(ROCK, 0.06))
func s_rock_mid() -> void: new_im(38, 25); _rock(1, 3, 26, 21, 7, 12); _rock(19, 11, 18, 13, 4, 4, dn(ROCK, 0.08))
func s_rock_small() -> void: new_im(18, 11); _rock(1, 2, 11, 8, 3, 2); _rock(10, 5, 7, 5, 2, 9)
func s_mesa() -> void: new_im(104, 74); _rock(2, 4, 62, 69, 14, 1); _rock(48, 16, 54, 57, 12, 7, dn(ROCK, 0.05)); _rock(18, 46, 36, 27, 7, 4, up(ROCK, 0.05)); _rock(70, 54, 26, 19, 5, 11)
func s_mesa2() -> void: new_im(76, 56); _rock(2, 3, 44, 52, 11, 15); _rock(34, 15, 40, 40, 9, 6, dn(ROCK, 0.06)); _rock(12, 38, 26, 17, 5, 3, up(ROCK, 0.05))
func s_arch() -> void: ## doğal kaya kemeri
	new_im(112, 76); _rock(2, 6, 108, 69, 12, 21)
	for y in range(28, 76):
		for x in range(112):
			var d: float = pow((x - 55) / 27.0, 2) + pow((y - 72) / 42.0, 2)
			if d < 1.0: im.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d < 1.16: P(x, y, dn(ROCK, 0.45) if y < 66 else dn(ROCK, 0.3))

# --- Kamp -------------------------------------------------------------------
func _tent(w: int, h: int, a: Color, b: Color, open_w: int) -> void:
	new_im(w, h)
	var wall: int = int(h * 0.46); var ry: int = h - wall - 2
	for x in range(w - 2): # duvar kumaşı
		var c: Color = a if (x / 9) % 2 == 0 else b
		if x % 9 == 0: c = dn(c, 0.22)
		elif x % 9 == 1: c = up(c, 0.16)
		R(x + 1, ry, 1, wall, c)
	R(1, h - 5, w - 2, 3, dn(a, 0.35))
	for y in range(6, ry + 3): # çatı: ortadan iki yana sarkan kumaş
		var t: float = float(y - 6) / (ry - 3); var hw: int = int(lerpf(w * 0.10, w * 0.5, pow(t, 0.72)))
		for x in range(w / 2 - hw, w / 2 + hw):
			var stripe: int = int((x - w / 2) / maxf(0.05, 0.22 + t * 0.78) / 11.0 + 40.0)
			var c: Color = a if stripe % 2 == 0 else b
			P(x, y, up(c, 0.24) if x < w / 2 - hw * 0.3 else (dn(c, 0.2) if x > w / 2 + hw * 0.45 else c))
	for x in range(0, w): # saçak dilimleri
		var c: Color = a if (x / 6) % 2 == 0 else b
		R(x, ry + 2, 1, 4 if x % 6 in [2, 3] else 3, dn(c, 0.06))
	R(0, ry + 1, w, 1, dn(a, 0.45))
	R(w / 2 - open_w / 2, ry + 6, open_w, wall - 6, Color("#3a2418")); R(w / 2 - open_w / 2, ry + 6, open_w, 3, Color("#22140e"))
	for s in [-1, 1]: for k in range(5): R(w / 2 + s * open_w / 2 - (0 if s < 0 else 1) + s * -(4 - k) * 0, ry + 6 + k * 3, 1, 3, up(b, 0.1))
	R(w / 2, 0, 1, 8, WOOD); R(w / 2 + 1, 0, 8, 5, TEAL); R(w / 2 + 1, 0, 8, 1, up(TEAL, 0.4))
func s_tent_big() -> void:
	_tent(104, 74, CLOTH, RED, 58)
	R(24, 58, 56, 13, WOOD); R(24, 58, 56, 2, up(WOOD, 0.4)); R(24, 69, 56, 2, dn(WOOD, 0.4)) # kayıt masası
	R(26, 61, 52, 7, TEAL); for k in range(26, 78, 6): P(k + 2, 64, Color("#f5d138")); P(k + 3, 63, Color("#f5d138")); P(k + 3, 65, Color("#f5d138")); P(k + 4, 64, Color("#f5d138"))
	R(32, 53, 10, 5, Color("#f4f0e6")); R(33, 54, 7, 1, Color("#8d8476")); R(48, 50, 5, 8, Color("#f2b83a")); R(47, 50, 7, 3, Color("#ffe08a")); R(62, 54, 8, 4, Color("#3a3f4c")); R(64, 51, 4, 3, Color("#8fd0e4"))
	for x in [30, 74]: R(x, 44, 1, 3, OUT); R(x - 2, 47, 5, 6, Color("#ffcf6a")); R(x - 1, 48, 3, 4, Color("#fff3c4"))
func s_tent_work() -> void:
	_tent(104, 74, Color("#d9a35a"), Color("#8a5a35"), 66)
	R(20, 44, 64, 27, Color("#4a3426")); R(20, 44, 64, 5, Color("#2f1f16")) # içerisi: raflar, motor, lastik
	R(24, 52, 22, 2, Color("#a3764a")); for k in range(4): R(25 + k * 5, 48, 4, 4, [Color("#c43c30"), Color("#f2b83a"), STEEL, TEAL][k])
	for k in range(5): R(27 + k * 4, 56, 1, 6 + k % 3, Color("#aeb6c2"))
	stack(62, 70, 17, 3); R(40, 60, 18, 8, STEEL); R(40, 60, 18, 2, up(STEEL, 0.4)); R(43, 56, 5, 4, Color("#c43c30")); R(50, 57, 5, 3, dn(STEEL, 0.3)); R(42, 68, 2, 3, OUT); R(54, 68, 2, 3, OUT)
	R(22, 64, 12, 7, RED); R(22, 64, 12, 1, up(RED, 0.4)); R(24, 67, 8, 1, dn(RED, 0.4))
func s_tent_small() -> void: _tent(62, 46, Color("#c9b083"), Color("#a8865a"), 20)
func s_lamp() -> void: ## kazığa asılı fener (24x50)
	new_im(24, 50); R(11, 8, 2, 40, WOOD); R(11, 8, 1, 40, up(WOOD, 0.3)); R(11, 8, 9, 2, WOOD); R(9, 46, 6, 2, dn(WOOD, 0.3))
	R(18, 10, 1, 3, OUT); R(15, 13, 7, 2, STEEL); R(15, 15, 7, 8, Color("#ffcf6a")); R(17, 16, 3, 6, Color("#fff6d8")); R(15, 23, 7, 2, STEEL)
func s_campfire() -> void:
	new_im(32, 26)
	for k in range(9): var a: float = TAU * k / 9.0; E(16 + cos(a) * 11.0, 20 + sin(a) * 4.0, 2.6, 2.0, Color("#8d8a92") if k % 2 else Color("#a9a5ad"))
	L(8, 21, 23, 17, WOOD); L(8, 22, 23, 18, dn(WOOD, 0.3)); L(9, 17, 24, 21, up(WOOD, 0.1))
	E(16, 14, 6, 7, Color("#e0562a")); E(16, 15, 4.4, 5.4, Color("#f5a03a")); E(16, 17, 2.6, 3.4, Color("#ffe88a")); R(15, 3, 2, 5, Color("#e0562a")); R(11, 7, 2, 4, Color("#e0562a")); R(20, 6, 2, 4, Color("#f5a03a"))
func s_rugs() -> void: ## yere serili kilimler
	new_im(74, 24)
	for q in [[0, 6, 34, 15, "#a83a30", "#f2c86a"], [39, 3, 34, 15, "#2f6f8a", "#efe2c4"]]:
		var a := Color(q[4]); var b := Color(q[5])
		R(q[0], q[1], q[2], q[3], dn(a, 0.35)); R(q[0] + 1, q[1] + 1, q[2] - 2, q[3] - 2, a); R(q[0] + 3, q[1] + 2, q[2] - 6, 1, b); R(q[0] + 3, q[1] + q[3] - 3, q[2] - 6, 1, b)
		for k in range(4):
			var cx: int = q[0] + 5 + k * 8; var cy: int = q[1] + q[3] / 2
			for j in range(-3, 4): R(cx + j - 0, cy - (3 - absi(j)), 1, (3 - absi(j)) * 2 + 1, b if absi(j) != 1 else dn(a, 0.3))
		for k in range(q[1], q[1] + q[3], 2): P(q[0] - 1 if q[0] > 0 else 0, k, b); P(q[0] + q[2], k, b)
func s_podium() -> void:
	new_im(56, 40)
	for q in [[2, 20, 17, 18, "#c9ced8", "2"], [19, 12, 18, 26, "#f2b83a", "1"], [37, 24, 17, 14, "#c98a4a", "3"]]:
		box(q[0], q[1], q[2], 4, q[3] - 4, Color("#e9dcc0")); R(q[0] + 2, q[1] + 6, q[2] - 4, 7, Color(q[4])); PixelText.draw(im, q[5], q[0] + q[2] / 2 - 1, q[1] + 7, OUT)
	R(4, 2, 1, 18, WOOD); R(5, 2, 8, 6, RED); R(51, 6, 1, 18, WOOD); R(43, 6, 8, 6, TEAL)
func s_crates() -> void:
	new_im(38, 30)
	for q in [[1, 12, 18], [19, 14, 17], [9, 1, 17]]:
		var c := Color("#b58a55"); box(q[0], q[1], q[2], 4, 12, c); R(q[0] + 1, q[1] + 9, q[2] - 2, 1, dn(c, 0.3)); R(q[0] + q[2] / 2, q[1] + 4, 1, 12, dn(c, 0.3))
	R(23, 20, 8, 4, TEAL)
func s_drum() -> void: new_im(16, 21); drum(1, 1, 14, 19, Color("#c9682f")); R(4, 9, 8, 4, Color("#f5d138")); P(7, 10, OUT); P(8, 11, OUT)
func s_radio() -> void: ## telsiz direği
	new_im(26, 92)
	for y in range(8, 90, 1):
		var hw: int = 2 + int(y / 13.0)
		P(13 - hw, y, STEEL); P(13 + hw, y, dn(STEEL, 0.3))
		if y % 9 == 0: R(13 - hw, y, hw * 2, 1, dn(STEEL, 0.15))
		var z: int = y % 18; var t: float = float(z if z < 9 else 18 - z) / 9.0; P(int(lerpf(13 - hw, 13 + hw, t)), y, up(STEEL, 0.2))
	R(12, 0, 2, 9, STEEL); R(11, 0, 4, 3, Color("#ff4b3e")); E(20, 26, 5, 5, Color("#e9e2d2")); E(21, 26, 3, 3.4, Color("#b9b2a2"))
func s_banner() -> void: ## uzun yelken bayrak
	new_im(16, 52); R(3, 2, 1, 49, WOOD); R(1, 49, 5, 2, dn(WOOD, 0.3))
	for y in range(3, 38): var w: int = 9 - int(pow(absf(y - 16) / 21.0, 2) * 6.0); R(4, y, w, 1, RED if (y / 6) % 2 == 0 else Color("#f2b83a")); P(4 + w - 1, y, dn(RED, 0.3))
	E(8, 16, 2.4, 2.4, Color("#fff3d6"))
func s_crestflag() -> void: ## tümsek işareti: sarı üçgen flama
	new_im(16, 30); R(3, 1, 2, 27, Color("#f4f0e6")); R(3, 8, 2, 5, RED); R(3, 18, 2, 5, RED); R(1, 27, 6, 2, Color("#8d8476"))
	for k in range(9): R(5, 2 + k / 2, 10 - k, 1, Color("#f5d138")); R(5, 10 - k / 2, 10 - k, 1, dn(Color("#f5d138"), 0.18))
	R(7, 5, 1, 2, OUT)
func s_tanker() -> void: ## su tankeri: kamyonun yandan görünüşü
	new_im(96, 50); var c := TEAL
	R(4, 34, 88, 6, Color("#3a3f4c"))
	for y in range(8, 34): # silindir tank
		var t: float = float(y - 8) / 26.0; var q: Color = up(c, 0.45) if t < 0.18 else (c if t < 0.62 else dn(c, 0.28)); var inset: int = 3 if y < 10 or y > 31 else (1 if y < 12 or y > 29 else 0)
		R(4 + inset, y, 60 - inset * 2, 1, q)
	for x in [18, 34, 50]: R(x, 8, 2, 26, dn(c, 0.3))
	E(12, 20, 4, 5, Color("#dff6ff")); E(12, 21, 3, 3.6, Color("#58b0e0")); R(28, 5, 8, 4, STEEL)
	R(66, 12, 24, 23, Color("#e9e2d2")); R(66, 12, 24, 2, WHITE_); R(78, 15, 12, 9, Color("#2b5a7c")); R(79, 16, 4, 4, Color("#8fd0e4")); R(68, 15, 8, 9, Color("#3a5c70")); R(66, 27, 24, 2, RED); R(88, 28, 4, 5, Color("#ffd98a")); R(90, 33, 4, 5, STEEL)
	for x in [16, 30, 78]: wheel(x, 41, 7.5)
const WHITE_ := Color("#fff8e6")
func s_camel() -> void: ## oturan deve
	new_im(52, 38); var c := Color("#cf9a5a")
	E(22, 26, 16, 8, c); E(22, 23, 14, 4, up(c, 0.2)); E(20, 15, 7, 7, c); E(19, 13, 5, 4, up(c, 0.24)); E(22, 31, 15, 4, dn(c, 0.24))
	for k in range(14): R(36 + k / 4, 25 - k, 5, 2, c if k % 5 else dn(c, 0.08))
	E(43, 9, 5, 4, c); R(46, 8, 5, 4, up(c, 0.1)); R(49, 11, 2, 1, dn(c, 0.4)); P(44, 7, OUT); R(40, 4, 2, 3, dn(c, 0.2)); R(3, 24, 4, 7, dn(c, 0.2))
	R(12, 18, 18, 7, RED); R(12, 18, 18, 1, Color("#f2b83a")); R(12, 24, 18, 1, Color("#f2b83a")); for k in range(13, 30, 4): R(k, 25, 1, 3, Color("#f2b83a")); P(k + 2, 21, Color("#fff3d6"))
	R(40, 12, 6, 1, RED)

# --- Yol boyu ---------------------------------------------------------------
func s_water() -> void: ## su geçidi: yolun üstüne uzanan kollu fıskiye; damlaları oyun çizer
	new_im(80, 78); var c := Color("#3a86b8")
	R(4, 24, 5, 52, STEEL); R(4, 24, 1, 52, up(STEEL, 0.4)); R(1, 73, 14, 4, dn(STEEL, 0.35))
	R(4, 18, 74, 7, c); R(4, 18, 74, 2, up(c, 0.45)); R(4, 24, 74, 1, dn(c, 0.4))
	for x in range(18, 78, 9): R(x, 25, 3, 3, STEEL); P(x + 1, 28, Color("#bfe6f2"))
	R(0, 30, 26, 16, Color("#f4f0e6")); R(0, 30, 26, 2, c); R(0, 44, 26, 2, c); text_c("SU", 13, 35, Color("#1f5f8a"))
	E(9, 8, 6, 6, c); R(7, 0, 4, 6, c); P(8, 1, up(c, 0.5)); E(7, 9, 2, 2.4, up(c, 0.5)) # damla simgesi
	R(9, 58, 9, 18, TEAL); R(9, 58, 9, 1, up(TEAL, 0.4)); R(11, 62, 5, 5, Color("#dff6ff")); L(13, 64, 15, 62, RED)
func s_roadsign() -> void: ## hurdalığın çıkışındaki yön levhası
	new_im(50, 38); R(9, 14, 3, 23, WOOD); R(38, 14, 3, 23, WOOD)
	R(2, 3, 46, 15, Color("#d9a441")); R(2, 3, 46, 1, up(Color("#d9a441"), 0.5)); R(2, 17, 46, 1, dn(Color("#d9a441"), 0.4)); R(40, 5, 1, 11, OUT)
	for k in range(4): R(42 + k, 7 + k, 1, 8 - k * 2, OUT)
	text_c("ÇÖL", 21, 8, OUT, 32)
func s_windpump() -> void: ## rüzgarlı su pompası
	new_im(48, 92)
	for y in range(30, 90): var hw: int = 2 + int((y - 30) / 7.0); P(24 - hw, y, WOOD); P(23 - hw, y, up(WOOD, 0.2)); P(24 + hw, y, dn(WOOD, 0.3)); P(25 + hw, y, dn(WOOD, 0.3)); if (y - 30) % 15 == 0: R(24 - hw, y, hw * 2, 2, dn(WOOD, 0.12))
	for k in range(12):
		var a: float = TAU * k / 12.0
		for r in range(5, 19): for w in range(-2, 3): if absi(w) <= r / 7: P(24 + int(cos(a) * r - sin(a) * w), 21 + int(sin(a) * r + cos(a) * w), Color("#d8dce2") if k % 2 == 0 else Color("#aeb6c2"))
	E(24, 21, 4, 4, RED); P(23, 20, up(RED, 0.5)); R(39, 18, 8, 8, RED); R(28, 21, 12, 2, STEEL)
func s_well() -> void:
	new_im(38, 40); var s := Color("#b9a98c")
	E(19, 30, 16, 7, dn(s, 0.3)); R(3, 24, 32, 7, s); E(19, 24, 16, 6, up(s, 0.2)); E(19, 24, 12, 4, Color("#2b5a7c")); E(17, 24, 6, 1.6, Color("#58a0c8"))
	for k in range(4, 34, 7): R(k, 28, 1, 6, dn(s, 0.3))
	R(4, 6, 2, 20, WOOD); R(32, 6, 2, 20, WOOD); R(2, 4, 34, 3, WOOD); R(2, 4, 34, 1, up(WOOD, 0.4)); R(18, 7, 1, 10, Color("#e6d9ae")); R(15, 16, 7, 6, Color("#a3764a")); R(15, 16, 7, 1, up(WOOD, 0.4))
func s_ruin() -> void: ## yıkık kerpiç ev
	new_im(100, 66); var m := Color("#cfa06a")
	for x in range(96):
		var t: int = 14 + int(hsh(x / 9, 2) * 16.0) + (12 if x > 60 else 0) + (3 if x % 9 < 3 else 0)
		for y in range(t, 62): P(x + 2, y, up(m, 0.3) if y < t + 5 else (dn(m, 0.08) if hsh(x / 6, y / 4, 3) > 0.7 else m))
		P(x + 2, t + 5, dn(m, 0.35))
	R(16, 38, 14, 24, Color("#4a2e1a")); R(16, 36, 14, 3, WOOD); R(42, 34, 11, 11, Color("#4a2e1a")); R(41, 45, 13, 2, WOOD); R(46, 34, 1, 11, WOOD)
	for q in [[70, 44, 9, 4], [6, 48, 7, 3], [58, 52, 8, 4]]: for k in range(q[3]): R(q[0] + (k % 2) * 3, q[1] + k * 3, q[2], 2, dn(m, 0.28))
	for q in [[62, 57, 12], [80, 58, 14], [34, 58, 8]]: E(q[0], q[1], q[2] * 0.5, 4, dn(m, 0.15)); E(q[0] - 1, q[1] - 1, q[2] * 0.36, 2.4, up(m, 0.2))
	R(12, 24, 2, 5, WOOD); R(30, 22, 2, 5, WOOD); R(48, 24, 2, 5, WOOD); R(0, 62, 100, 3, Color("#b98647"))
func s_station() -> void: ## terk edilmiş benzinlik
	new_im(112, 78); var w := Color("#d8c7a4")
	R(46, 26, 62, 48, w); R(46, 26, 62, 2, up(w, 0.5)); R(106, 26, 2, 48, dn(w, 0.3)); R(42, 20, 70, 8, Color("#a8442f")); R(42, 20, 70, 1, up(Color("#a8442f"), 0.4)); R(42, 27, 70, 1, OUT)
	R(54, 40, 18, 16, Color("#33434e")); L(55, 41, 70, 54, Color("#5a7684")); R(62, 40, 1, 16, dn(w, 0.3)); R(80, 40, 14, 34, Color("#4a2e1a")); R(80, 48, 14, 3, WOOD); R(78, 58, 18, 3, WOOD)
	R(4, 12, 46, 6, Color("#efe2c4")); R(4, 12, 46, 2, up(CLOTH, 0.4)); R(4, 17, 46, 3, Color("#a8442f")); R(8, 20, 3, 54, STEEL); R(40, 20, 3, 54, dn(STEEL, 0.1))
	for x in [18, 28]: R(x, 48, 8, 24, Color("#c9682f")); R(x, 48, 8, 1, up(Color("#c9682f"), 0.5)); R(x + 1, 51, 6, 6, Color("#efe2c4")); R(x + 1, 62, 6, 1, dn(Color("#c9682f"), 0.4)); R(x + 8, 54, 1, 10, OUT)
	E(23, 73, 14, 3, Color("#a39886")); rust(8, 12, 100, 60, 0.05, 5); E(100, 72, 12, 5, SAND); E(98, 71, 8, 3, up(SAND, 0.3)); R(88, 6, 1, 14, STEEL); E(88, 5, 4, 4, Color("#e9e2d2"))
func s_plane() -> void: ## kuma saplanmış eski uçak
	new_im(118, 62); var c := Color("#c9ced8")
	for x in range(104): var hh: float = 10.0 * minf(1.0, 0.35 + x / 60.0) * (1.0 if x < 88 else sqrt(maxf(0.0, 1.0 - pow((x - 88) / 16.0, 2)))); var y: int = 26 + int(x * 0.12)
	for x in range(104):
		var hh2: float = 11.0 * minf(1.0, 0.35 + x / 60.0) * (1.0 if x < 88 else sqrt(maxf(0.0, 1.0 - pow((x - 88) / 16.0, 2)))); var y0: int = 24 + int(x * 0.14)
		for k in range(-int(hh2), int(hh2) + 1): P(x + 6, y0 + k, up(c, 0.4) if k < -hh2 * 0.4 else (dn(c, 0.28) if k > hh2 * 0.45 else c))
	for x in range(30, 92, 9): R(x, 26 + int(x * 0.14), 4, 4, Color("#2b3e4c"))
	R(98, 32, 8, 5, Color("#2b3e4c")); for k in range(16): R(4 + k / 2, 4 + k, 12 - k / 4, 1, RED if k < 9 else c)
	for k in range(26): R(44 + k, 40 + k / 2, 26 - k / 3, 1, dn(c, 0.12) if k % 6 else dn(c, 0.35))
	for x in range(8, 100): var y1: int = 24 + int(x * 0.14); P(x, y1 + 3, RED)
	E(92, 54, 22, 6, SAND); E(88, 52, 16, 4, up(SAND, 0.3)); E(52, 57, 26, 4, SAND)
func s_bones() -> void: ## dev iskelet
	new_im(88, 40); var b := Color("#efe4ca")
	for k in range(7):
		var x: int = 12 + k * 8; var h: int = 14 + int(sin(k / 6.0 * PI) * 13.0)
		for j in range(h): var o: int = int(sin(float(j) / h * 1.9) * 5.0); R(x + o, 35 - j, 2, 1, b); P(x + o + 2, 35 - j, dn(b, 0.3))
	for x in range(8, 68): E(x, 8 + absf(x - 38) * 0.22, 1.6, 1.8, b if x % 5 else dn(b, 0.25))
	E(74, 26, 9, 7, b); E(72, 23, 6, 3, up(b, 0.6)); R(76, 29, 11, 4, dn(b, 0.1)); E(75, 25, 2.4, 2.4, OUT); for k in range(77, 87, 2): R(k, 33, 1, 2, b)
	E(30, 37, 26, 3, SAND)
func s_wreck() -> void: ## kuma gömülü paslı araba
	new_im(66, 34); var c := Color("#8f5a3c")
	R(6, 14, 54, 13, c); R(6, 14, 54, 2, up(c, 0.35)); R(16, 4, 28, 11, c); R(16, 4, 28, 2, up(c, 0.4)); R(19, 7, 10, 7, Color("#33291f")); R(32, 7, 10, 7, Color("#33291f")); R(30, 6, 2, 8, dn(c, 0.3))
	rust(6, 4, 54, 24, 0.3, 9); wheel(16, 27, 5.5, Color("#6b5a4c")); R(44, 16, 1, 10, dn(c, 0.4)); R(56, 17, 4, 4, Color("#e6d9ae"))
	E(48, 30, 18, 4, SAND); E(46, 29, 12, 2.4, up(SAND, 0.3)); E(10, 31, 10, 3, SAND)

# --- Mil şenliği --------------------------------------------------------------
func s_stage() -> void: ## DJ sahnesi: iki hoparlör kulesi, ışık köprüsü, güneş amblemi
	new_im(120, 78)
	R(10, 58, 100, 16, Color("#4a3428")); R(10, 58, 100, 2, Color("#a8703f")); for x in range(14, 108, 8): R(x, 62, 1, 12, Color("#33231c"))
	R(20, 12, 80, 46, Color("#2a1c2e")); for k in range(5): R(20, 12 + k * 9, 80, 5, [Color("#4c2440"), Color("#7a2f44"), Color("#b04a3c"), Color("#d9783a"), Color("#f0a83c")][k])
	E(59.5, 36, 13, 13, Color("#ffd86a")); E(57, 33, 9, 9, Color("#fff0b0")); for k in range(4): R(45, 40 + k * 3, 30, 1, Color("#d9783a"))
	for x in [4, 102]:
		R(x, 18, 14, 42, Color("#23252f")); R(x, 18, 14, 1, Color("#5a6070"))
		for k in range(3): E(x + 6.5, 25 + k * 13, 5, 5, Color("#0f1016")); E(x + 6.5, 25 + k * 13, 3, 3, Color("#4a5060")); P(x + 6, 24 + k * 13, Color("#c0c8d8"))
	R(2, 8, 116, 4, Color("#8a92a0")); R(2, 8, 116, 1, Color("#d0d6e0")); for x in range(4, 116, 6): P(x, 10, Color("#4a5060")); P(x + 1, 11, Color("#4a5060"))
	R(2, 8, 3, 64, Color("#8a92a0")); R(115, 8, 3, 64, Color("#6a7280"))
	for k in range(7): var x: int = 12 + k * 15; R(x, 12, 5, 4, Color("#23252f")); R(x + 1, 15, 3, 2, [Color("#ff5ad0"), Color("#36f5ff"), Color("#ffe066")][k % 3])
	R(44, 48, 32, 11, Color("#2c303c")); R(44, 48, 32, 1, Color("#7a8494")); E(51, 51, 3, 1.6, Color("#c0c8d8")); E(68, 51, 3, 1.6, Color("#c0c8d8")); R(57, 50, 6, 3, Color("#36f5ff"))
	R(57, 36, 6, 4, Color("#dba982")); R(56, 34, 8, 3, Color("#2e2017")); R(55, 40, 10, 8, Color("#e0463a")); R(54, 41, 2, 6, Color("#dba982")); R(64, 41, 2, 6, Color("#dba982"))

func _truck(c: Color, roof: Color, food: Color) -> void:
	new_im(74, 50); R(3, 12, 50, 28, c); R(3, 12, 50, 2, up(c, 0.4)); R(3, 34, 50, 6, dn(c, 0.3)); R(2, 9, 52, 4, roof); R(2, 9, 52, 1, up(roof, 0.4))
	R(53, 20, 16, 20, dn(c, 0.08)); R(53, 20, 16, 1, up(c, 0.4)); R(57, 22, 11, 8, Color("#8fc4d8")); R(57, 22, 11, 2, Color("#d4eef6")); R(66, 34, 4, 3, Color("#ffe8a0"))
	R(9, 18, 34, 12, Color("#3a2418")); R(9, 18, 34, 3, Color("#ffd890")); R(22, 21, 5, 4, Color("#dba982")); R(21, 19, 7, 2, Color("#f4f0e6")); R(20, 25, 9, 5, Color("#f4f0e6")); R(7, 30, 38, 2, Color("#c9ced8"))
	for k in range(9): var a: Color = roof if k % 2 == 0 else Color("#f4f0e6"); R(7 + k * 4, 14, 4, 4, a); P(7 + k * 4, 18, a); P(8 + k * 4, 18, a)
	for k in range(4): R(11 + k * 8, 28, 4, 2, food); P(11 + k * 8, 28, up(food, 0.4))
	for x in [14, 58]: E(x, 41, 5.4, 5.4, Color("#1c1c24")); E(x, 41, 2.4, 2.4, Color("#a8b0bc"))
func s_truck_a() -> void: _truck(Color("#e0a030"), Color("#c8402f"), Color("#d9783a"))
func s_truck_b() -> void: _truck(Color("#3aa8a8"), Color("#2f5a8a"), Color("#f2d0dc"))

func s_sunboard() -> void: ## kanatlı güneş panosu: şenliğin işareti
	new_im(92, 66); R(14, 40, 4, 24, STEEL); R(72, 40, 4, 24, dn(STEEL, 0.2)); R(2, 4, 87, 40, Color("#5a2a2a")); R(4, 6, 83, 36, Color("#2a1c2e")); R(4, 6, 83, 1, Color("#f0a83c")); R(4, 41, 83, 1, Color("#f0a83c"))
	for k in range(4): R(4, 30 + k * 3, 83, 2, [Color("#7a2f44"), Color("#b04a3c"), Color("#d9783a"), Color("#f0a83c")][k])
	E(45, 24, 11, 11, Color("#f2b83a")); E(43, 21, 8, 8, Color("#ffe08a"))
	for k in range(5): R(9 + k * 3, 15 + k * 4, 25 - k * 3, 3, Color("#fff0b8") if k < 2 else Color("#f2b83a")); R(56, 15 + k * 4, 25 - k * 3, 3, Color("#f2b83a") if k < 2 else Color("#c8862c"))
	for k in range(12): P(5 + k * 7, 4, Color("#fff5c0")); P(5 + k * 7, 43, Color("#fff5c0"))

func s_flood() -> void: ## seyyar ışık kulesi
	new_im(30, 70); R(13, 14, 3, 48, STEEL); for y in range(18, 60, 6): R(13, y, 3, 1, dn(STEEL, 0.35)); R(6, 60, 18, 7, Color("#e0a92f")); R(6, 60, 18, 1, Color("#ffd86a")); E(9, 67, 2.4, 2.4, OUT); E(21, 67, 2.4, 2.4, OUT)
	for k in range(4): var x: int = 3 + (k % 2) * 12; var y: int = 3 + (k / 2) * 7; R(x, y, 11, 6, Color("#3a4050")); R(x + 1, y + 1, 9, 4, Color("#fff5cc")); R(x + 1, y + 1, 9, 1, Color("#ffffff"))

func s_balloon() -> void: ## kampın üstünde salınan sıcak hava balonu
	new_im(58, 88)
	for y in range(2, 54):
		var t: float = (y - 26.0) / 27.0; var w: float = 25.0 * sqrt(maxf(0.0, 1.0 - pow(maxf(-0.95, t), 2.0))) if y < 34 else lerpf(24.0, 6.0, (y - 34.0) / 20.0)
		for x in range(int(28.5 - w), int(28.5 + w) + 1):
			var u: float = (x - 28.5) / maxf(1.0, w); var k: int = int(floor(asin(clampf(u, -1.0, 1.0)) / PI * 8.0 + 4.0)); var c: Color = [Color("#c8402f"), Color("#f2b83a")][absi(k) % 2]
			if y > 24 and y < 31: c = Color("#fff0cf") if absi(k) % 2 == 0 else Color("#2f8a86")
			P(x, y, up(c, 0.28) if u < -0.35 and t < 0.2 else (dn(c, 0.28) if u > 0.5 else c))
	for x in [23, 34]: L(x, 54, 25 if x < 28 else 32, 70, Color("#6a4a30"))
	R(23, 70, 12, 10, Color("#a8703f")); for y in range(72, 80, 2): R(23, y, 12, 1, Color("#7a4b2b")); R(22, 69, 14, 2, Color("#d9a860")); R(27, 56, 3, 5, Color("#ffb43a")); P(28, 55, Color("#fff0b0"))

func _post(n: int) -> void: ## milin çeyrekleri: dolan dilimli yuvarlak
	new_im(22, 40); R(9, 18, 3, 20, STEEL); E(10.5, 10, 9, 9, Color("#f4f0e6"))
	for y in range(3, 18): for x in range(3, 19): var d := Vector2(x + 0.5 - 11, y + 0.5 - 10.5); if d.length() < 6.6 and fposmod(atan2(d.x, -d.y), TAU) < TAU * n / 4.0: P(x, y, Color("#c8402f"))
func s_mark1() -> void: _post(1)
func s_mark2() -> void: _post(2)
func s_mark3() -> void: _post(3)
func s_mark4() -> void: _post(4)
