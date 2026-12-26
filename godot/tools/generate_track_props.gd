extends "res://tools/pixel_kit.gd"
## KoçVadisi Pisti'nin eşya sprite'ları (tr_*.png): tribün, pit garajları, kule, panolar, seyirciler.
## Sonu _a / _b olanlar aynı eşyanın iki karesidir; oyunda pist günü kalabalığı bu iki kare arasında oynar.
## Çalıştır: godot --headless --path godot -s tools/generate_track_props.gd

const STEEL := Color("#6e7480")
const WHITE := Color("#f4f0e6")
const RED := Color("#d3392d")
const SHIRTS := ["#d94a38", "#3c80ba", "#e3b33b", "#f4f0e6", "#58a05a", "#8a5ac2", "#f08a3a", "#2f3a52", "#e88ab0", "#5ec2c0"]
const SKINS := ["#ecc39e", "#d9a679", "#b98258", "#f3d2b3"]
const HAIRS := ["#2b1e16", "#5e412c", "#1a1a1f", "#9e733b", "#c43c30", "#e8e2d2"]

func _init() -> void:
	render_all("tr_", ["fans1_a", "fans1_b", "fans2_a", "fans2_b"])
	print("PIST ESYALARI TAMAM")
	quit()

## Küçük seyirci: (x, y) ayak ortası; up_ = kollar havada
func fan(x: int, y: int, s: int, cheer: bool, seated: bool = false) -> void:
	var c := Color(SHIRTS[int(hsh(s, 1, 5) * 9.99)]); var sk := Color(SKINS[int(hsh(s, 2, 5) * 3.99)]); var hr := Color(HAIRS[int(hsh(s, 3, 5) * 5.99)])
	var j: int = 1 if cheer else 0
	if not seated: R(x - 2, y - 4, 2, 4, Color("#2b3346")); R(x + 1, y - 4, 2, 4, Color("#2b3346"))
	R(x - 3, y - 9 - j, 7, 6, c); R(x - 3, y - 9 - j, 1, 6, up(c, 0.25)); R(x + 3, y - 9 - j, 1, 6, dn(c, 0.25))
	R(x - 2, y - 14 - j, 5, 5, sk); R(x - 2, y - 15 - j, 5, 2, hr); P(x - 1, y - 12 - j, OUT); P(x + 1, y - 12 - j, OUT)
	if cheer:
		R(x - 5, y - 14, 2, 6, sk); R(x + 4, y - 14, 2, 6, sk)
		if s % 5 == 0: R(x + 4, y - 21, 1, 8, WHITE); R(x + 5, y - 21, 6, 4, Color(SHIRTS[s % 10])); R(x + 5, y - 19, 6, 1, WHITE)
	elif s % 4 == 1: R(x + 3, y - 8, 3, 2, sk); R(x + 5, y - 10, 2, 3, Color("#e9e2cf")) # bardak

# --- Tribün -----------------------------------------------------------------
func _stand(state: int) -> void: ## 0 boş, 1 ve 2 dolu kareler
	new_im(132, 94)
	var roofc := Color("#2f6aa8")
	for x in [6, 62, 121]: post(x, 14, 46, STEEL, 4)
	# basamaklar: arkadan öne beş sıra
	for r in range(5):
		var y: int = 26 + r * 11
		R(2, y, 128, 11, Color("#8d8a92") if r % 2 == 0 else Color("#97949c")); R(2, y, 128, 1, Color("#c3c0c6")); R(2, y + 9, 128, 2, Color("#5f5c66"))
		for k in range(15):
			var sx: int = 7 + k * 8 + (4 if k > 7 else 0)
			var sc: Color = Color("#3c80ba") if (k / 4 + r) % 2 == 0 else Color("#e0463a")
			R(sx, y + 3, 6, 4, sc); R(sx, y + 3, 6, 1, up(sc, 0.35)); R(sx, y + 7, 6, 1, dn(sc, 0.4))
			var id: int = r * 40 + k + 11
			if state > 0 and hsh(id, 4, 8) < 0.86: fan(sx + 3, y + 9, id, hsh(id, state, 21) > 0.62, true)
		R(63, y, 5, 11, Color("#b9b5bb")); R(63, y + 5, 5, 1, Color("#77747e")) # merdiven
	# ön duvar
	R(0, 81, 132, 12, Color("#e4ded0")); R(0, 81, 132, 1, WHITE); R(0, 90, 132, 3, Color("#8f897e"))
	for k in range(0, 132, 12): R(k, 84, 6, 4, RED)
	# çatı en üstte, önden görünen kiriş
	R(0, 2, 132, 13, roofc); R(0, 2, 132, 1, up(roofc, 0.5))
	for k in range(4, 132, 6): R(k, 3, 1, 12, dn(roofc, 0.16)); R(k + 1, 3, 1, 12, up(roofc, 0.10))
	R(0, 15, 132, 4, WHITE); R(0, 18, 132, 1, Color("#a9a294")); R(2, 19, 128, 5, Color(0.08, 0.07, 0.12, 0.34))
	for k in range(5): # çatı flamaları
		var fx: int = 12 + k * 27
		R(fx, 0, 1, 4, STEEL); R(fx + 1, 0, 7, 3, Color(SHIRTS[k]))
func s_stand_empty() -> void: _stand(0)
func s_stand_a() -> void: _stand(1)
func s_stand_b() -> void: _stand(2)

func _fans(n: int, seed_v: int, k: int) -> void:
	new_im(64, 26)
	for i in range(n): fan(6 + i * 9 + int(hsh(i, seed_v) * 3.0), 23 + int(hsh(i, seed_v + 1) * 3.0), seed_v * 17 + i, hsh(i, seed_v + k * 7) > 0.55)
	_outline()
func s_fans1_a() -> void: _fans(6, 3, 1)
func s_fans1_b() -> void: _fans(6, 3, 2)
func s_fans2_a() -> void: _fans(6, 8, 1)
func s_fans2_b() -> void: _fans(6, 8, 2)

# --- Pit binası -------------------------------------------------------------
func _garage(team: Color, kind: int) -> void:
	new_im(66, 70)
	R(0, 12, 66, 57, Color("#dcd6c8")); R(0, 12, 66, 1, WHITE)
	R(0, 4, 66, 10, Color("#5b6270")); R(0, 4, 66, 1, Color("#98a0ae")); for k in range(3, 66, 7): R(k, 5, 1, 9, Color("#474d5a"))
	R(0, 14, 66, 9, team); R(0, 14, 66, 1, up(team, 0.4)); R(0, 22, 66, 1, dn(team, 0.4)); for k in range(4): R(46 + k * 4, 16, 2, 5, WHITE)
	# açık kapı ve içerisi
	R(5, 26, 56, 42, Color("#2a2832")); R(7, 29, 52, 39, Color("#3b3944")); R(7, 29, 52, 3, Color("#1f1d26"))
	for k in range(26, 29): R(5, k, 56, 1, Color("#b9bec6") if k % 2 == 0 else Color("#8a909a"))
	R(7, 58, 52, 10, Color("#6d6a72")); for k in range(7, 59, 8): R(k, 58, 1, 10, Color("#5a5760"))
	R(9, 34, 12, 2, Color("#fff0c0")); R(44, 34, 12, 2, Color("#fff0c0"))
	match kind:
		0: # lastik rafı + alet dolabı
			stack(10, 62, 12, 4); stack(23, 63, 12, 3); box(42, 46, 14, 3, 14, RED); for k in range(3): R(44, 51 + k * 4, 10, 1, Color("#7a1c16"))
		1: # motor askısı + bilgisayar
			R(12, 40, 2, 24, Color("#e0a92f")); R(12, 40, 16, 2, Color("#e0a92f")); R(26, 42, 1, 6, OUT); box(20, 48, 13, 4, 8, Color("#7c828d")); box(42, 50, 15, 3, 10, Color("#454b58")); R(44, 41, 11, 9, OUT); R(45, 42, 9, 7, Color("#58c0a0")); L(46, 47, 52, 44, WHITE)
		2: # krikoda araba gövdesi
			R(14, 46, 38, 9, team); R(20, 40, 24, 7, team); R(23, 42, 8, 5, Color("#bfe6f2")); R(33, 42, 8, 5, Color("#bfe6f2")); R(14, 46, 38, 1, up(team, 0.4)); wheel(21, 56, 4); wheel(45, 56, 4); R(17, 60, 6, 5, RED); R(42, 60, 6, 5, RED); R(15, 49, 4, 3, Color("#fff5a8"))
	R(0, 26, 4, 43, Color("#c4bdae")); R(62, 26, 4, 43, Color("#b3ac9e")); R(0, 66, 5, 3, Color("#7c776e")); R(61, 66, 5, 3, Color("#7c776e"))
func s_garage_a() -> void: _garage(Color("#d3392d"), 0)
func s_garage_b() -> void: _garage(Color("#2f7bbd"), 1)
func s_garage_c() -> void: _garage(Color("#e0a92f"), 2)
func s_garage_d() -> void: _garage(Color("#3f8f5a"), 0)
func s_garage_e() -> void: _garage(Color("#7a4fb0"), 1)

func s_tower() -> void: # yarış kontrol kulesi
	new_im(78, 122)
	var c := Color("#e8e2d4")
	R(16, 50, 46, 71, c); R(16, 50, 2, 71, WHITE); R(56, 50, 6, 71, dn(c, 0.18)); R(16, 117, 46, 4, Color("#77747e"))
	for y in range(62, 116, 18): window(23, y, 11, 9); window(42, y, 11, 9)
	R(33, 100, 12, 21, Color("#2f6aa8")); R(35, 103, 8, 8, Color("#bfe6f2"))
	# camlı seyir katı
	R(6, 22, 66, 28, Color("#3a4354")); R(8, 25, 62, 17, Color("#8fd0e4")); R(8, 25, 62, 5, Color("#c8eef6")); for x in range(20, 70, 12): R(x, 25, 2, 17, Color("#3a4354"))
	for k in range(5): L(12 + k * 13, 40, 18 + k * 13, 27, Color(1, 1, 1, 0.35))
	R(4, 42, 70, 8, RED); R(4, 42, 70, 1, up(RED, 0.4)); R(4, 49, 70, 2, dn(RED, 0.4))
	text_c("KONTROL", 39, 43, WHITE, 60)
	R(2, 16, 74, 6, Color("#4b5262")); R(2, 16, 74, 1, Color("#98a0ae"))
	for x in range(6, 72, 8): R(x, 10, 1, 6, STEEL)
	R(5, 10, 68, 1, STEEL); R(38, 0, 2, 16, STEEL); E(39, 2, 2, 2, Color("#ff5a48")); R(28, 6, 8, 5, Color("#c9ced8")); R(26, 5, 2, 7, STEEL)

func s_scoreboard() -> void: # dev ekran
	new_im(92, 78)
	for x in [14, 73]: post(x, 48, 28, STEEL, 5)
	R(2, 4, 88, 48, Color("#22242e")); R(2, 4, 88, 1, Color("#5b6270")); R(5, 14, 82, 35, Color("#0e1420"))
	R(5, 6, 82, 7, RED); text_c("KOÇVADİSİ PİSTİ", 46, 7, WHITE, 80)
	for k in range(5):
		R(8, 17 + k * 6, 5, 4, [Color("#f2b83a"), Color("#c9ced8"), Color("#c9743a"), Color("#4b5262"), Color("#4b5262")][k])
		R(16, 18 + k * 6, 14 + int(hsh(k, 2) * 16.0), 2, Color("#7be07b") if k == 0 else Color("#8fd0e4")); R(66, 18 + k * 6, 16, 2, Color("#f5d138"))
	for k in range(40): P(6 + int(hsh(k, 5) * 80.0), 15 + int(hsh(k, 6) * 33.0), Color(1, 1, 1, 0.10))

# --- Panolar ----------------------------------------------------------------
func _board(t: String, bg: Color, fg: Color, trim: Color) -> void: ## pist kenarı reklam duvarı
	new_im(66, 24)
	R(0, 3, 66, 16, bg); R(0, 3, 66, 1, up(bg, 0.45)); R(0, 17, 66, 2, dn(bg, 0.35)); R(0, 3, 4, 16, trim); R(62, 3, 4, 16, trim)
	R(0, 19, 66, 4, Color("#a9a49a")); R(0, 22, 66, 1, Color("#6c685f"))
	text_c(t, 33, 8, fg, 56)
func s_board_a() -> void: _board("VADİ PETROL", Color("#c8302a"), WHITE, Color("#f2b83a"))
func s_board_b() -> void: _board("KOÇ OTO", Color("#f0ead8"), Color("#2f6aa8"), Color("#2f6aa8"))
func s_board_c() -> void: _board("TURBO TOST", Color("#f0a030"), Color("#4a2214"), Color("#4a2214"))
func s_board_d() -> void: _board("BALATAMAX", Color("#22242e"), Color("#f5d138"), Color("#f5d138"))
func s_board_e() -> void: _board("BOL BUJİ", Color("#2f8f86"), WHITE, Color("#e8f0a0"))

func s_wall() -> void: # beton pit duvarı
	new_im(66, 18)
	R(0, 2, 66, 12, Color("#cbc5b8")); R(0, 2, 66, 3, Color("#ece6d8")); R(0, 12, 66, 3, Color("#8f897e")); for k in range(0, 66, 22): R(k, 2, 1, 13, Color("#8f897e"))
	for k in range(3): R(3 + k * 22, 7, 8, 4, RED); R(11 + k * 22, 7, 8, 4, WHITE)
func s_rail_v() -> void: # yukarı aşağı uzanan tel çit
	new_im(10, 74)
	R(2, 1, 6, 72, Color("#c9ced8")); R(2, 1, 1, 72, Color("#eef1f5")); R(4, 1, 1, 72, Color("#8f96a3")); R(7, 1, 1, 72, Color("#7c828d"))
	for y in range(1, 73, 12): R(2, y, 6, 4, RED); R(2, y, 1, 4, up(RED, 0.4)); R(7, y, 1, 4, dn(RED, 0.3))
func s_tirecol() -> void: # yukarı aşağı lastik duvarı
	new_im(20, 72)
	for k in range(4): stack(3, 22 + k * 15, 14, 2)
	for k in range(4): R(4, 13 + k * 15, 12, 2, RED if k % 2 == 0 else WHITE)

func s_marshal() -> void: # hakem kulübesi
	new_im(34, 50)
	for x in [6, 25]: post(x, 22, 26, STEEL, 3)
	box(3, 18, 28, 4, 12, Color("#f08a3a")); R(4, 25, 26, 2, WHITE)
	fan(17, 19, 32, false, true); R(14, 4, 7, 3, Color("#f08a3a"))
	R(26, 1, 1, 18, WHITE); R(27, 1, 7, 6, Color("#f5d138")); R(27, 6, 7, 1, Color("#c08f20"))
	for y in range(32, 47, 4): R(13, y, 8, 1, STEEL)

# --- Paddock ----------------------------------------------------------------
func s_desk() -> void: # kayıt çadırı
	new_im(92, 72)
	for x in [6, 82]: post(x, 28, 42, Color("#c9ced8"), 3)
	R(10, 32, 72, 30, Color("#3f5870")); R(10, 32, 72, 3, Color("#2c4054"))
	fan(32, 56, 7, false); fan(58, 56, 14, false); R(29, 41, 7, 2, RED); R(55, 41, 7, 2, RED)
	box(14, 50, 64, 4, 14, Color("#e8e2d4")); R(14, 56, 64, 3, RED); R(20, 47, 9, 5, WHITE); R(21, 48, 6, 1, Color("#8a909a")); box(66, 45, 8, 2, 5, Color("#454b58")); R(44, 47, 4, 5, Color("#f2b83a"))
	for k in range(9): # çizgili çadır
		var c: Color = RED if k % 2 == 0 else WHITE
		for y in range(6, 28):
			var t: float = float(y - 6) / 22.0; var x0: float = lerpf(20.0 + k * 5.8, 1.0 + k * 10.0, t); var x1: float = lerpf(20.0 + (k + 1) * 5.8, 1.0 + (k + 1) * 10.0, t)
			R(int(x0), y, int(x1) - int(x0), 1, up(c, 0.15) if y < 9 else (dn(c, 0.12) if y > 24 else c))
		R(1 + k * 10, 28, 10, 5, c); R(3 + k * 10, 33, 6, 1, c)
	R(45, 0, 1, 7, STEEL); R(46, 0, 9, 5, Color("#f2b83a"))
	R(26, 14, 40, 12, OUT); R(27, 15, 38, 10, Color("#22242e")); text_c("KAYIT", 46, 18, Color("#f5d138"), 36)
func _tent(a: Color, t: String, kind: int = 0) -> void: # takım çadırı
	new_im(70, 58)
	for x in [5, 62]: post(x, 24, 32, Color("#c9ced8"), 3)
	R(8, 28, 54, 20, dn(a, 0.55)); 
	match kind:
		0: stack(12, 54, 12, 3); stack(25, 55, 12, 2); box(43, 42, 16, 3, 9, Color("#454b58")); R(45, 38, 6, 4, Color("#c9ced8"))
		1: # hoparlörler ve müzik masası
			for x in [9, 50]: box(x, 32, 12, 2, 21, Color("#24252e")); E(x + 5.5, 39, 3, 3, Color("#6e7480")); E(x + 5.5, 48, 4, 4, Color("#6e7480")); E(x + 5.5, 48, 2, 2, Color("#24252e"))
			fan(35, 50, 23, true, true); box(23, 45, 25, 3, 7, Color("#e0463a")); E(29, 46, 3, 1.4, OUT); E(41, 46, 3, 1.4, OUT)
		2: # ocak başı
			fan(26, 50, 41, false, true); box(11, 45, 48, 3, 8, Color("#e8e2d4")); R(36, 42, 20, 4, Color("#33323a")); for k in range(5): R(37 + k * 4, 41, 3, 2, Color("#8a4a26")); P(38 + k * 4, 37 - k % 2, Color(1, 1, 1, 0.6)); P(39 + k * 4, 34 - k % 3, Color(1, 1, 1, 0.4))
	for y in range(3, 22): var hw: float = lerpf(9.0, 34.0, float(y - 3) / 19.0); R(int(35 - hw), y, int(hw * 2), 1, up(a, 0.14) if y % 6 == 0 else a); R(int(35 + hw * 0.4), y, int(hw * 0.6), 1, dn(a, 0.16))
	R(1, 22, 68, 9, up(a, 0.08)); R(1, 22, 68, 1, up(a, 0.45)); R(1, 30, 68, 1, dn(a, 0.45)); text_c(t, 35, 24, WHITE, 62)
func s_tent_a() -> void: _tent(Color("#2f7bbd"), "LASTİKÇİ")
func s_tent_b() -> void: _tent(Color("#3a3c48"), "MÜZİK", 1)
func s_tent_c() -> void: _tent(Color("#e08a2f"), "KÖFTE EKMEK", 2)

func s_podium() -> void:
	new_im(78, 60)
	for q in [[2, 26, 24, "2", "#c9ced8"], [26, 16, 26, "1", "#f2b83a"], [52, 32, 24, "3", "#c9743a"]]:
		var c := Color(q[4]); box(q[0], q[1], q[2], 6, 53 - q[1], WHITE); R(q[0] + 1, q[1] + 8, q[2] - 2, 3, c); PixelText.draw(im, q[3], q[0] + q[2] / 2 - 3, q[1] + 14, dn(c, 0.4), 2)
	R(4, 0, 1, 26, STEEL); R(73, 0, 1, 32, STEEL)
	for x in [5, 66]: for a in range(7): for b in range(4): P(x + a, 1 + b, OUT if (a + b) % 2 == 0 else WHITE)
func s_welcome() -> void: # girişteki büyük levha
	new_im(112, 66)
	for x in [12, 95]: post(x, 34, 30, STEEL, 5)
	R(2, 6, 108, 34, Color("#22242e")); R(2, 6, 108, 1, Color("#5b6270"))
	for x in range(3, 109, 4): for r in range(2): P(x + r * 2, 8 + r, WHITE); P(x + 1 + r * 2, 8 + r, WHITE); P(x + r * 2, 36 + r, WHITE); P(x + 1 + r * 2, 36 + r, WHITE)
	R(5, 12, 102, 22, RED); R(5, 12, 102, 1, up(RED, 0.4)); text_c("KOÇVADİSİ PİSTİ", 56, 16, WHITE, 96); R(20, 24, 72, 1, Color("#f2b83a")); text_c("YARIŞ SEVERLER BURADA", 56, 27, Color("#ffd98a"), 98)
func _feather(c: Color) -> void: # yelken bayrak
	new_im(20, 62)
	R(3, 2, 1, 56, STEEL); E(4, 59, 4, 1.6, Color("#454b58"))
	for y in range(2, 46): var w: int = int(4.0 + 9.0 * sin(minf(1.0, (y - 1) / 14.0) * PI * 0.5) - maxf(0.0, y - 36) * 0.5); R(4, y, w, 1, up(c, 0.2) if y < 8 else c); P(4 + w - 1, y, dn(c, 0.3))
	for y in [12, 24, 36]: R(6, y, 6, 5, WHITE); R(7, y + 1, 4, 3, c)
func s_feather_a() -> void: _feather(RED)
func s_feather_b() -> void: _feather(Color("#2f7bbd"))
func s_feather_c() -> void: _feather(Color("#e0a92f"))
func s_balloon() -> void: # yere bağlı reklam balonu
	new_im(72, 104)
	for k in range(9):
		var c: Color = [RED, WHITE, Color("#2f7bbd")][k % 3]
		for y in range(0, 66):
			var hw: float = 34.0 * sqrt(maxf(0.0, 1.0 - pow((y - 32.0) / 33.0, 2.0))) if y < 44 else 34.0 * sqrt(maxf(0.0, 1.0 - pow(12.0 / 33.0, 2.0))) * lerpf(1.0, 0.30, (y - 44) / 22.0)
			var a: float = -cos(PI * k / 9.0) * hw; var b: float = -cos(PI * (k + 1) / 9.0) * hw
			R(int(36 + a), y, int(36 + b) - int(36 + a), 1, up(c, 0.2) if k in [2, 3] and y < 40 else (dn(c, 0.18) if k > 6 else c))
	for x in [27, 44]: L(x, 66, 30 if x < 36 else 41, 82, Color("#7a5230"))
	box(28, 82, 16, 3, 11, Color("#a3683a")); for x in range(29, 43, 3): R(x, 87, 1, 8, Color("#7a4a26"))
	L(28, 95, 12, 103, Color("#6d6558")); L(43, 95, 60, 103, Color("#6d6558"))
func s_hauler() -> void: # yandan görünen takım tırı
	new_im(134, 58)
	var c := Color("#2a2d3a")
	R(2, 4, 96, 38, c); R(2, 4, 96, 2, up(c, 0.4)); R(2, 40, 96, 3, dn(c, 0.4))
	for y in range(12, 34): R(2 + int((y - 12) * 0.9), y, 30, 1, RED); R(36 + int((y - 12) * 0.9), y, 7, 1, Color("#f2b83a"))
	text_c("VADİ PRO", 77, 20, WHITE, 38)
	R(100, 12, 26, 31, RED); R(100, 12, 26, 2, up(RED, 0.4)); R(110, 16, 16, 12, Color("#bfe6f2")); R(110, 16, 16, 4, Color("#e0f6fa")); R(126, 28, 5, 15, RED); R(128, 33, 4, 4, Color("#fff5a8")); R(98, 38, 34, 6, Color("#3a3c48"))
	for x in [16, 28, 40, 84, 108, 122]: wheel(x, 48, 6.2)
func s_sign() -> void: # vadi yolundaki yön levhası
	new_im(48, 46)
	for x in [9, 36]: post(x, 24, 20, STEEL, 3)
	R(2, 4, 44, 22, Color("#22242e")); R(2, 4, 44, 1, Color("#5b6270")); for a in range(22): for b in range(2): P(3 + a * 2 + b, 6 + b, WHITE); P(3 + a * 2 + b, 22 + b, WHITE)
	text_c("PİST", 19, 12, Color("#f5d138"), 26); for k in range(5): R(38 - k, 10 + k, k * 2 + 1, 1, WHITE)
	R(37, 15, 3, 5, WHITE)

# --- Karting, rallikros ve drag alanları -------------------------------------
func s_kart_hut() -> void: # karting gişesi
	new_im(92, 72)
	var c := Color("#e9e2cf")
	R(6, 28, 80, 42, c); R(6, 28, 80, 1, WHITE); for y in range(33, 66, 6): R(6, y, 80, 1, dn(c, 0.10)); R(80, 28, 6, 42, dn(c, 0.16)); R(6, 66, 80, 4, Color("#77747e"))
	R(14, 38, 40, 18, Color("#2a2832")); fan(27, 56, 27, false); R(24, 44, 7, 2, RED); R(41, 42, 9, 12, Color("#454b58")); for k in range(3): E(45, 45 + k * 4, 1.6, 1.4, [RED, Color("#2f7bbd"), Color("#f0a030")][k])
	box(11, 54, 46, 3, 5, Color("#a3683a")); R(62, 40, 16, 30, Color("#2f7bbd")); R(62, 40, 16, 1, up(Color("#2f7bbd"), 0.4)); R(65, 44, 10, 9, Color("#bfe6f2")); P(75, 57, Color("#f5d138"))
	for y in range(20, 30): # damalı saçak
		for x in range(2, 90): P(x, y, OUT if (x / 5 + y / 5) % 2 == 0 else WHITE)
	R(2, 30, 88, 1, Color(0.1, 0.05, 0.1, 0.4))
	R(12, 3, 68, 16, Color("#2f7bbd")); R(12, 3, 68, 1, up(Color("#2f7bbd"), 0.45)); R(12, 18, 68, 1, dn(Color("#2f7bbd"), 0.4)); text_c("KARTİNG", 52, 8, WHITE, 44)
	wheel(21, 11, 6.0); R(15, 19, 3, 2, STEEL); R(74, 19, 3, 2, STEEL)
func _tirebar(a: Color, b: Color) -> void: # yan yana boyalı lastikler
	new_im(60, 18)
	for k in range(6):
		var c: Color = a if k % 2 == 0 else b
		E(5 + k * 10, 11, 4.9, 5.4, dn(c, 0.45)); E(5 + k * 10, 8, 4.9, 4.8, c); E(5 + k * 10, 8, 2.2, 2.0, OUT); P(3 + k * 10, 5, up(c, 0.6)); P(4 + k * 10, 4, up(c, 0.6))
func s_tirebar_a() -> void: _tirebar(Color("#2f7bbd"), WHITE)
func s_tirebar_b() -> void: _tirebar(RED, WHITE)
func s_rally_tent() -> void: _tent(Color("#a5582a"), "RALLİKROS")
func s_mud() -> void: # çamur yığını ve kürek
	new_im(40, 24)
	E(20, 16, 18, 7, Color("#6b4a33")); E(17, 13, 13, 6, Color("#7d583c")); E(14, 11, 7, 3, Color("#94704e")); for k in range(12): P(6 + int(hsh(k, 3) * 28), 10 + int(hsh(k, 4) * 10), Color("#4d3322"))
	L(26, 1, 30, 12, Color("#a3683a")); R(29, 11, 5, 6, STEEL)
func s_xmas() -> void: # drag start ağacı
	new_im(24, 62)
	R(10, 8, 4, 50, STEEL); R(6, 57, 12, 4, Color("#454b58"))
	R(2, 4, 20, 46, Color("#22242e")); R(2, 4, 20, 1, Color("#5b6270"))
	for r in range(6):
		for k in range(2):
			var c: Color = [Color("#f4f0e6"), Color("#f5b93a"), Color("#f5b93a"), Color("#f5b93a"), Color("#3eff6b"), Color("#ff3b30")][r]
			E(7 + k * 10, 9 + r * 7.2, 2.8, 2.8, dn(c, 0.62)); P(6 + k * 10, 8 + int(r * 7.2), dn(c, 0.2))
func s_timeboard() -> void: # bitiş süre panosu
	new_im(62, 60)
	for x in [8, 50]: post(x, 34, 24, STEEL, 4)
	R(1, 3, 60, 34, Color("#22242e")); R(1, 3, 60, 1, Color("#5b6270")); R(4, 6, 54, 7, RED); text_c("ZAMAN", 31, 7, WHITE, 40)
	for k in range(2): R(4, 16 + k * 10, 54, 8, Color("#0e1420")); R(6, 18 + k * 10, 4, 4, Color("#f5d138")); for d in range(5): R(16 + d * 8, 18 + k * 10, 5, 4, Color("#ff8a3c") if (d + k) % 3 != 0 else Color("#7a3a1c"))
func s_hangar() -> void: # paslı uçak hangarı, drag atölyesi
	new_im(150, 104)
	var c := Color("#8d98a4")
	for y in range(4, 102):
		var hw: float = 74.0 * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, 62.0 - y) / 60.0, 2.0)))
		R(int(75 - hw), y, int(hw * 2), 1, c)
	for x in range(3, 148, 7):
		for y in range(4, 102): if im.get_pixel(x, y).a > 0.5: P(x, y, dn(c, 0.22)); P(x + 1, y, up(c, 0.18))
	for k in range(26): var x: int = int(hsh(k, 9) * 130) + 8; var y: int = 28 + int(hsh(k, 10) * 60); if im.get_pixel(x, y).a > 0.5: R(x, y, 2, 5 + int(hsh(k, 11) * 12), Color(0.62, 0.32, 0.16, 0.45))
	R(24, 42, 102, 60, Color("#2a2832")); R(28, 46, 94, 56, Color("#3b3944")); R(28, 84, 94, 18, Color("#6d6a72")); for x in range(28, 122, 12): R(x, 84, 1, 18, Color("#5a5760"))
	for x in [36, 68, 100]: R(x, 48, 16, 2, Color("#fff0c0"))
	R(40, 70, 46, 12, RED); R(48, 62, 26, 9, RED); R(51, 64, 9, 6, Color("#bfe6f2")); R(62, 64, 9, 6, Color("#bfe6f2")); R(76, 62, 9, 8, STEEL); wheel(48, 83, 7.5); wheel(80, 85, 4.0)
	stack(98, 96, 14, 4); box(108, 78, 12, 3, 16, Color("#2f7bbd"))
	R(24, 40, 102, 3, Color("#c9ced8")); R(30, 22, 90, 16, Color("#22242e")); R(30, 22, 90, 1, Color("#5b6270")); text_c("DRAG ATÖLYESİ", 75, 27, Color("#f5d138"), 82)
	R(0, 98, 24, 4, Color("#77747e")); R(126, 98, 24, 4, Color("#77747e"))
func s_plane() -> void: # otların sardığı eski uçak
	new_im(128, 66)
	var c := Color("#b9c0c8")
	for x in range(8, 118): var h: float = 9.0 * sqrt(maxf(0.0, 1.0 - pow((x - 66.0) / 60.0, 4.0))); R(x, int(38 - h), 1, int(h * 2), c); P(x, int(38 - h), up(c, 0.6)); P(x, int(37 + h), dn(c, 0.4)); P(x, int(36 + h), dn(c, 0.25))
	for k in range(7): R(38 + k * 8, 33, 4, 4, Color("#4a6a7c"))
	R(100, 30, 11, 6, Color("#4a6a7c")); R(8, 40, 106, 2, RED)
	for k in range(22): R(10 + k / 3, 12 + k, 14 - k / 3, 1, RED if k < 8 else c)
	for k in range(14): R(52 - k, 42 + k, 34, 1, dn(c, 0.10 + 0.01 * k)); R(52, 55, 24, 3, dn(c, 0.35))
	E(56, 50, 5, 4, Color("#5b6270")); E(92, 58, 5, 5, TIREC); E(30, 58, 4, 4, TIREC); R(91, 46, 2, 9, STEEL); R(29, 46, 2, 9, STEEL)
	for k in range(9): R(20 + int(hsh(k, 6) * 80), 30 + int(hsh(k, 7) * 12), 4, 3, Color(0.62, 0.32, 0.16, 0.5))
	for k in range(40): var x: int = 6 + int(hsh(k, 8) * 114); L(x, 65, x + int(hsh(k, 12) * 5) - 2, 58 - int(hsh(k, 13) * 6), Color("#589b45") if k % 2 == 0 else Color("#3a6e33"))
const TIREC := Color("#24252e")
func s_windsock() -> void: # rüzgar tulumu
	new_im(44, 72)
	R(5, 4, 2, 66, STEEL); R(2, 68, 8, 3, Color("#454b58"))
	for k in range(30): var h: int = 11 - k / 5; R(8 + k, 6 + k / 6, 1, h, RED if (k / 6) % 2 == 0 else WHITE)
func s_drag_desk() -> void: # drag kayıt masası
	new_im(92, 72)
	for x in [6, 82]: post(x, 26, 44, Color("#c9ced8"), 3)
	R(10, 30, 72, 32, Color("#33323e")); fan(32, 56, 38, false); fan(58, 56, 45, false); R(29, 41, 7, 2, Color("#f5d138")); R(55, 41, 7, 2, Color("#f5d138"))
	box(14, 50, 64, 4, 14, Color("#e8e2d4")); for k in range(16): R(14 + k * 4, 57 + (k % 2) * 3, 4, 3, OUT)
	for y in range(6, 26): var t: float = float(y - 6) / 20.0; R(int(lerpf(18.0, 1.0, t)), y, int(lerpf(56.0, 90.0, t)), 1, Color("#2a2d3a") if y > 9 else Color("#454b5e"))
	R(1, 26, 90, 6, RED); R(1, 26, 90, 1, up(RED, 0.4)); R(1, 31, 90, 1, dn(RED, 0.4))
	R(24, 10, 44, 13, Color("#f5d138")); R(24, 10, 44, 1, WHITE); text_c("PRO DRAG", 46, 14, OUT, 42)

func s_racewear() -> void: # yarış giyim mağazası: damalı saçak, kask ve tulum dolu vitrin
	new_im(80, 77); var c := Color("#e9e2cf")
	R(5, 24, 70, 50, c); R(5, 24, 2, 50, WHITE); R(70, 24, 5, 50, dn(c, 0.18)); for y in range(30, 70, 6): R(5, y, 70, 1, dn(c, 0.10))
	R(5, 66, 70, 8, Color("#5b5866")); R(5, 66, 70, 1, up(Color("#5b5866"), 0.4)); for x in range(5, 75, 10): R(x, 67, 1, 7, dn(Color("#5b5866"), 0.3))
	# çatı: kırmızı sac, ortada iki beyaz yarış şeridi
	R(2, 3, 76, 20, RED); R(2, 3, 76, 1, up(RED, 0.5)); for k in range(6, 78, 6): R(k, 4, 1, 19, dn(RED, 0.25)); R(k + 1, 4, 1, 19, up(RED, 0.14))
	R(34, 3, 5, 20, WHITE); R(41, 3, 5, 20, WHITE); R(2, 22, 76, 2, dn(RED, 0.5))
	for y in range(33, 41): # damalı saçak
		for x in range(3, 77): P(x, y, OUT if (x / 4 + y / 4) % 2 == 0 else WHITE)
	R(3, 41, 74, 2, Color(0.1, 0.05, 0.1, 0.4))
	# vitrinler
	for q in [[8, 21], [51, 21]]:
		R(q[0], 44, q[1], 20, Color("#4a2e1a")); R(q[0] + 1, 45, q[1] - 2, 18, Color("#33405c")); R(q[0] + 1, 45, q[1] - 2, 3, Color("#ffe6a8")); R(q[0] + 1, 60, q[1] - 2, 3, Color("#7a4a2b"))
	var s := Color("#d3392d"); for q in [[13, s], [22, Color("#2f7bbd")]]:
		R(q[0] - 2, 53, 5, 7, q[1]); R(q[0] - 2, 55, 5, 1, WHITE); E(q[0], 50, 2.6, 2.4, WHITE); R(q[0] - 1, 50, 4, 1, OUT)
	for k in range(3): var h: Color = [Color("#f0a030"), Color("#f4f0e6"), Color("#7a4fb0")][k]; E(56 + k * 6, 57, 2.6, 2.6, h); R(54 + k * 6, 57, 5, 1, OUT); R(54 + k * 6, 59, 5, 1, Color("#8d95a1"))
	R(53, 53, 17, 1, Color("#8d95a1")); for k in range(4): R(54 + k * 4, 50, 3, 3, [Color("#22242e"), s, Color("#2f7bbd"), Color("#f5d138")][k])
	L(10, 60, 18, 47, Color(1, 1, 1, 0.28)); L(53, 60, 61, 47, Color(1, 1, 1, 0.28))
	# kapı
	R(32, 44, 16, 30, Color("#4a2e1a")); R(33, 45, 14, 29, Color("#2f6aa8")); R(35, 47, 10, 15, Color("#bfe6f2")); L(36, 58, 43, 49, WHITE); R(35, 64, 10, 7, dn(Color("#2f6aa8"), 0.25)); R(44, 63, 2, 3, Color("#f5d138")); R(30, 73, 20, 3, Color("#aca290"))
	stack(3, 75, 10, 3); R(72, 60, 1, 14, STEEL)
