extends "res://tools/pixel_kit.gd"
## Kasaba, ev mahallesi, hurdalık ve vadi yolunun eşya sprite'ları (z_*.png).
## Mevsimlik olanlar dört kez kaydedilir: z_<ad>_<mevsim>.png (scenes.json'da "seasonal": true).
## Çalıştır: godot --headless --path godot -s tools/generate_zone_props.gd

const NO_OUT := ["reeds", "ducks"]
const SEASONAL := ["flowerbed", "bigplanter", "pot", "bush", "reeds", "tomato", "cabbage", "sunflower", "bushflower", "climber"]
const LEAF := [Color("#3f7a3a"), Color("#5a9a48"), Color("#76b558")]
const WOOD := Color("#a3683a")
const STEEL := Color("#6e7480")

func _init() -> void:
	render_all("z_", NO_OUT, SEASONAL)
	print("BOLGE ESYALARI TAMAM")
	quit()

func leaves(x: int, y: int, w: int, h: int, n: int, s: int) -> void:
	for i in range(n):
		var a: float = hsh(i, 1, s) * TAU; var r: float = sqrt(hsh(i, 2, s))
		var px: float = x + w * 0.5 + cos(a) * r * w * 0.5; var py: float = y + h * 0.5 + sin(a) * r * h * 0.5
		var lit: float = 1.0 - (py - y) / h
		R(int(px), int(py), 2, 2, LEAF[clampi(int(lit * 2.2 + hsh(i, 3, s) * 1.1), 0, 2)])
func blooms(x: int, y: int, w: int, h: int, n: int, s: int, cols: Array) -> void:
	for i in range(n): R(x + int(hsh(i, 5, s) * w), y + int(hsh(i, 6, s) * h), 2, 2, Color(cols[i % cols.size()]))

# --- Kasaba -----------------------------------------------------------------
func s_fountain() -> void:
	new_im(76, 58)
	var st := Color("#cdbfa6")
	E(37.5, 42, 36, 14, dn(st, 0.35)); E(37.5, 38, 36, 14, st); E(37.5, 37, 36, 13.4, up(st, 0.3)); E(37.5, 37, 32, 11.2, dn(st, 0.35)); E(37.5, 38, 31.5, 10.4, Color("#2f86ad"))
	for i in range(26): R(9 + int(hsh(i, 1, 5) * 54), 31 + int(hsh(i, 2, 5) * 14), 3 + i % 4, 1, Color("#8fd4e4") if i % 3 else Color("#d7f3f6"))
	for k in range(10): R(4 + k * 7, 45 + int(6 * sin(k * 0.35)), 1, 6, dn(st, 0.45))
	E(37.5, 38, 7, 3, dn(st, 0.3)); R(33, 22, 10, 16, st); R(33, 22, 2, 16, up(st, 0.3)); R(41, 22, 2, 16, dn(st, 0.25))
	E(37.5, 22, 16, 5.4, dn(st, 0.3)); E(37.5, 20.4, 16, 5, up(st, 0.24)); E(37.5, 20.2, 13.6, 3.6, Color("#49a6c6"))
	R(35, 9, 6, 11, st); R(35, 9, 1, 11, up(st, 0.35)); E(37.5, 9, 7, 2.6, up(st, 0.24)); E(37.5, 8.6, 5, 1.5, Color("#8fd4e4")); E(37.5, 4.5, 2.4, 3, Color("#d7f3f6"))
	for sx in [-1, 1]:
		for k in range(12): P(37 + sx * (6 + k / 2), 9 + k, Color("#c8eef4"))
		for k in range(16): P(37 + sx * (15 + k / 3), 20 + k, Color("#d7f3f6")); P(37 + sx * (10 + k / 4), 22 + k, Color("#a9dfea"))

func s_flowerbed() -> void:
	new_im(50, 24)
	var c := Color("#a5583f")
	R(2, 8, 45, 13, c); for y in range(12, 21, 4): R(2, y, 45, 1, dn(c, 0.4)); for x in range(5, 46, 7): P(x, 14, dn(c, 0.4)); P(x + 3, 18, dn(c, 0.4))
	R(2, 6, 45, 6, up(c, 0.3)); R(4, 7, 41, 4, Color("#4a2e1a")); leaves(3, 2, 42, 10, 90, 3)
	blooms(4, 1, 39, 8, 20, 7, ["#ff6b7f", "#ffd24d", "#fff3e0", "#c07cf0"])
func s_bigplanter() -> void: # kare saksıda top ağaç
	new_im(30, 48)
	box(6, 34, 17, 3, 10, Color("#b9ae9b")); R(8, 35, 13, 1, Color("#4a2e1a")); R(13, 22, 3, 13, Color("#7a4b2b")); R(13, 22, 1, 13, Color("#a06a40"))
	foliage([[14.5, 13.5, 11.5, 11.5]], GREEN, 8, 3.6); dots([[14.5, 13.5, 10, 10]], ["#fff3e0", "#ff9db0"], 9, 2)
func s_pot() -> void:
	new_im(20, 24)
	var c := Color("#c26a3e"); R(5, 13, 9, 8, c); R(4, 12, 11, 3, up(c, 0.25)); R(12, 15, 2, 6, dn(c, 0.3)); foliage([[7, 8, 5, 5], [12, 7.5, 5, 5.5]], GREEN, 4, 2.8); dots([[7, 7, 4, 4], [12, 6, 4, 4]], ["#ff6b5e", "#fff3e0"], 8, 9)
func s_bush() -> void:
	new_im(34, 26); foliage([[11, 14, 9, 9], [22, 15, 9, 8], [16, 10, 8, 8]], GREEN, 5, 3.8)
func s_bushflower() -> void:
	new_im(34, 26); var bl := [[11, 15, 9, 8], [21, 13, 10, 10], [15, 11, 7, 7]]; foliage(bl, GREEN, 6, 3.8); dots(bl, ["#e0527c", "#ff8fae", "#ffc2d2"], 17, 3)
func s_climber() -> void: # çiçekli kameriye
	new_im(66, 58)
	for x in [5, 56]: post(x, 14, 41, Color("#8a5a35"), 4)
	for y in [14, 19]: plank(3, y, 59, 3, WOOD)
	for x in range(8, 58, 8): R(x, 10, 2, 14, dn(WOOD, 0.1)); P(x, 10, up(WOOD, 0.3))
	leaves(1, 5, 62, 15, 260, 12); leaves(1, 14, 10, 26, 60, 13); leaves(54, 14, 10, 20, 50, 14); blooms(3, 6, 56, 14, 26, 15, ["#c07cf0", "#a55fe0", "#e6c4ff"])
	for k in range(2): plank(13, 43 + k * 3, 40, 2, WOOD)
	for x in [16, 47]: R(x, 48, 2, 5, Color("#454a55"))
func s_trashbin() -> void:
	new_im(18, 24); drum(3, 4, 12, 17, Color("#4f7d5c")); R(2, 4, 14, 3, Color("#36583f")); R(5, 2, 8, 2, Color("#2a3a30")); R(6, 11, 6, 5, Color("#e9e2cf")); R(8, 12, 2, 3, Color("#4f7d5c"))
func s_bike() -> void:
	new_im(38, 26)
	for cx in [8, 28]:
		for a in range(40): P(roundi(cx + cos(a * TAU / 40) * 6.4), roundi(17 + sin(a * TAU / 40) * 6.4), Color("#2b2a31"))
		for a in range(8): L(cx, 17, roundi(cx + cos(a * TAU / 8) * 5.0), roundi(17 + sin(a * TAU / 8) * 5.0), Color(0.62, 0.65, 0.7, 0.55))
	var c := Color("#d0452f")
	L(8, 17, 14, 8, c); L(14, 8, 25, 8, c); L(25, 8, 28, 17, c); L(14, 8, 18, 17, c); L(18, 17, 25, 8, c); L(8, 17, 18, 17, c); L(14, 9, 25, 9, dn(c))
	R(10, 5, 7, 2, Color("#3a2416")); L(25, 8, 24, 3, Color("#8c9098")); R(21, 2, 5, 1, Color("#2b2a31")); R(27, 5, 7, 5, Color("#b98a4a")); R(27, 5, 7, 1, Color("#dcb377"))
func _parasol(a: String, b: String) -> void:
	new_im(46, 50)
	for x in [7, 34]: R(x, 33, 6, 2, WOOD); R(x, 26, 1 if x == 7 else 0, 8, WOOD); R(x + (0 if x == 7 else 5), 26, 1, 8, up(WOOD, 0.2)); R(x + 1, 35, 1, 6, dn(WOOD, 0.4)); R(x + 4, 35, 1, 6, dn(WOOD, 0.4))
	E(22.5, 34, 10, 4, Color("#cfc7b8")); E(22.5, 33, 10, 4, Color("#f4eee0")); R(22, 36, 2, 9, STEEL); R(18, 45, 10, 2, dn(STEEL, 0.3)); R(22, 12, 2, 20, Color("#d8d3c6"))
	R(16, 31, 4, 3, Color("#ffffff")); R(17, 31, 2, 1, Color("#7a4626")); R(27, 32, 3, 3, Color("#b3341d"))
	for y in range(3, 18): # şemsiye dilimleri
		var hw: float = 20.5 * sqrt(clampf((y - 2) / 14.0, 0.0, 1.0))
		for x in range(int(22.5 - hw), int(22.5 + hw) + 1):
			var seg: int = int((x - 22.5 + hw) / maxf(1.0, hw * 2.0 + 1.0) * 6.0); var c: Color = Color(a) if seg % 2 == 0 else Color(b)
			P(x, y, up(c, 0.22) if y < 6 else (dn(c, 0.16) if x > 30 else c))
	for x in range(3, 43): P(x, 18, dn(Color(a if (x / 5) % 2 == 0 else b), 0.25)); if x % 5 in [1, 2, 3]: P(x, 19, dn(Color(a if (x / 5) % 2 == 0 else b), 0.1))
	R(22, 1, 2, 2, Color("#e0b23a"))
func s_parasol_red() -> void: _parasol("#c8402f", "#f4ecd8")
func s_parasol_green() -> void: _parasol("#2f7d5a", "#f4ecd8")
func s_kiosk() -> void:
	new_im(62, 62)
	var c := Color("#2f6f63")
	R(6, 24, 49, 34, c); for x in range(10, 54, 7): R(x, 44, 1, 12, dn(c, 0.25)); R(6, 54, 49, 4, Color("#4d4844"))
	roof(3, 4, 55, 13, Color("#7a2f2a")); R(11, 27, 39, 15, Color("#2b1c12")); R(12, 28, 37, 13, Color("#ffd98a"))
	for k in range(7): R(13 + k * 5, 29, 4, 5, Color(["#d0452f", "#2f6aa8", "#f4ecd8", "#3b7d4f", "#e0b23a", "#b04a9a", "#f4ecd8"][k])); R(13 + k * 5, 30, 4, 1, Color(1, 1, 1, 0.45))
	E(30, 38, 3.4, 3.4, Color("#e8b98a")); R(27, 33, 7, 3, Color("#4a3a2a")); R(8, 41, 45, 3, Color("#c58b52"))
	for k in range(5): R(12 + k * 8, 46, 6, 7, Color("#f4ecd8")); R(13 + k * 8, 47, 4, 2, Color(["#b3341d", "#1f3350", "#2f6aa8", "#3b7d4f", "#b3341d"][k])); R(13 + k * 8, 50, 4, 1, Color("#9a9488"))
	awning(5, 18, 51, 7, Color("#e0b23a"), Color("#f4ecd8")); sign_board(30, 5, "BÜFE", Color("#f2dfc0"), Color("#7a2a1c"))
func s_busstop() -> void:
	new_im(78, 58)
	for x in [6, 66]: post(x, 14, 40, STEEL, 3)
	R(9, 16, 57, 28, Color("#7fb2c4")); R(9, 16, 57, 28, Color(0.75, 0.92, 0.97, 0.35)); for x in [28, 47]: R(x, 16, 1, 28, STEEL)
	for k in range(9): L(12 + k * 6, 40, 16 + k * 6, 20, Color(1, 1, 1, 0.16))
	R(48, 19, 16, 21, Color("#1f3350")); R(49, 20, 14, 19, Color("#e8743a")); E(56, 27, 4, 4, Color("#ffd24d")); text("5 TL", 50, 33, Color("#ffffff"))
	plank(12, 37, 33, 3, WOOD); R(14, 40, 2, 9, Color("#454a55")); R(41, 40, 2, 9, Color("#454a55"))
	R(2, 6, 72, 8, Color("#2f6aa8")); R(2, 6, 72, 2, up(Color("#2f6aa8"), 0.4)); R(2, 13, 72, 2, dn(Color("#2f6aa8"), 0.4)); text_c("OTOBÜS DURAĞI", 38, 8, Color("#ffffff"))
func _stall(a: String, b: String, goods: Array, s: int) -> void:
	new_im(62, 54)
	for x in [5, 54]: R(x, 16, 2, 34, Color("#7a4b2b"))
	R(8, 17, 45, 15, Color(0.17, 0.11, 0.09, 1.0)); box(4, 30, 53, 6, 14, WOOD)
	for k in range(4):
		var c := Color(goods[k]); R(6 + k * 13, 28, 11, 8, dn(WOOD, 0.35)); R(7 + k * 13, 29, 9, 6, dn(c, 0.4))
		for i in range(9): R(7 + k * 13 + (i % 4) * 2 + (i / 4) % 2, 28 + (i / 4) * 2, 2, 2, up(c, hsh(i, k, s) * 0.4))
		R(9 + k * 13, 39, 7, 5, Color("#2b2a31")); R(10 + k * 13, 41, 4, 1, Color("#f4ecd8"))
	awning(2, 5, 57, 11, Color(a), Color(b)); R(2, 4, 57, 2, up(Color(a), 0.35))
func s_stall_fruit() -> void: _stall("#c0392b", "#f4ecd8", ["#d0452f", "#f0a63a", "#6fa53f", "#8a4fa0"], 1)
func s_stall_veg() -> void: _stall("#2f7d5a", "#f4ecd8", ["#5a9a48", "#e2703a", "#e8d9a0", "#b3341d"], 2)
func s_stall_flower() -> void: _stall("#7a4fa8", "#f6e6f4", ["#ff6b7f", "#ffd24d", "#c07cf0", "#fff3e0"], 3)
func s_simit() -> void:
	new_im(46, 48)
	awning(3, 4, 39, 8, Color("#c0392b"), Color("#f4ecd8")); R(3, 3, 39, 1, Color("#e0705c"))
	for x in [6, 38]: R(x, 12, 1, 16, Color("#d8d3c6"))
	R(7, 14, 31, 13, Color(0.75, 0.92, 0.97, 0.55)); R(7, 14, 31, 13, Color("#c9e4ea")); R(8, 15, 29, 11, Color("#f4e2b8"))
	for k in range(8):
		var cx: int = 11 + (k % 4) * 7; var cy: int = 18 + (k / 4) * 5
		E(cx, cy, 2.8, 2.2, Color("#a8602a")); P(cx, cy, Color("#f4e2b8")); P(cx - 1, cy - 2, Color("#e6b878"))
	box(4, 26, 37, 3, 10, Color("#c8402f")); text_c("SİMİT", 22, 31, Color("#ffe8b0")); wheel(11, 40, 5.0, Color("#e0b23a")); wheel(33, 40, 5.0, Color("#e0b23a"))
func s_clock() -> void:
	new_im(22, 60)
	post(9, 16, 40, Color("#33485c"), 4); R(6, 52, 10, 5, Color("#24303c")); R(6, 52, 10, 1, Color("#4b6a86")); R(8, 30, 6, 2, Color("#4b6a86"))
	E(10.5, 10, 8.5, 8.5, Color("#33485c")); E(10.5, 10, 6.6, 6.6, Color("#f8f0da")); L(10, 10, 10, 5, OUT); L(10, 10, 14, 11, OUT)
	for a in range(8): P(roundi(10.5 + cos(a * TAU / 8) * 5.6), roundi(10 + sin(a * TAU / 8) * 5.6), Color("#8a6a3a"))
	R(9, 0, 3, 2, Color("#e0b23a"))
func s_phonebooth() -> void:
	new_im(26, 46)
	var c := Color("#c8402f"); R(3, 3, 19, 40, c); R(3, 3, 19, 6, up(c, 0.12)); R(3, 3, 19, 1, up(c, 0.45)); text_c("PTT", 13, 4, Color("#ffd24d")); R(20, 3, 2, 40, dn(c, 0.35)); R(3, 41, 19, 2, dn(c, 0.45))
	R(6, 12, 13, 26, Color("#5a7f92")); R(7, 12, 5, 26, Color("#8fb8c8")); R(12, 12, 1, 26, c); R(6, 24, 13, 1, c); R(14, 17, 4, 6, Color("#2b2a31")); R(15, 18, 2, 1, Color("#58d0c0"))
func s_postbox() -> void:
	new_im(18, 28); var c := Color("#e0a92f"); R(3, 4, 12, 15, c); R(3, 3, 12, 2, up(c, 0.4)); R(13, 5, 2, 14, dn(c, 0.3)); R(5, 8, 7, 1, OUT); text("P", 7, 11, Color("#1f3350")); R(7, 19, 4, 7, STEEL); R(5, 25, 8, 1, dn(STEEL))
func s_statue() -> void: # meydandaki eski yarış arabası anıtı
	new_im(60, 48)
	box(6, 28, 47, 5, 12, Color("#b9ae9b")); R(18, 35, 23, 7, Color("#c79a2e")); R(18, 35, 23, 1, Color("#f0d27a")); text_c("1998", 30, 36, Color("#4a2e1a"))
	var c := Color("#a8854a"); R(10, 17, 40, 9, c); R(10, 17, 40, 1, up(c, 0.45)); R(19, 10, 20, 8, c); R(19, 10, 20, 1, up(c, 0.5)); R(21, 12, 7, 5, dn(c, 0.4)); R(30, 12, 7, 5, dn(c, 0.4)); R(44, 13, 8, 2, up(c, 0.2)); R(46, 15, 2, 3, c)
	for cx in [18, 41]: E(cx, 26, 4.6, 4.6, dn(c, 0.5)); E(cx, 26, 2.4, 2.4, up(c, 0.2))
	R(10, 23, 40, 2, dn(c, 0.3))
func s_reeds() -> void:
	new_im(30, 32)
	for i in range(15):
		var x: int = 4 + int(hsh(i, 1, 2) * 21); var h: int = 12 + int(hsh(i, 2, 2) * 13)
		L(x, 30, x + int(hsh(i, 3, 2) * 5) - 2, 30 - h, LEAF[i % 3])
		if i % 3 == 0: var tx: int = x + int(hsh(i, 3, 2) * 5) - 2; R(tx, 28 - h, 2, 6, Color("#6b4226")); P(tx, 28 - h, Color("#9a6a40")); P(tx, 27 - h, Color("#c9b27a"))
func s_ducks() -> void:
	new_im(40, 18)
	for q in [[4, 4, "#f4efe2"], [18, 8, "#8a6a4a"], [28, 3, "#f4efe2"]]:
		var c := Color(q[2]); E(q[0] + 4, q[1] + 4, 4, 2.4, c); R(q[0] + 7, q[1], 3, 4, Color("#2f7d5a") if q[2] == "#8a6a4a" else c); R(q[0] + 10, q[1] + 1, 2, 1, Color("#f0a63a")); P(q[0] + 8, q[1] + 1, OUT); R(q[0], q[1] + 7, 10, 1, Color(0.8, 0.95, 1.0, 0.6)); L(q[0] + 1, q[1] + 3, q[0] + 5, q[1] + 3, up(c, 0.4))
func s_pier() -> void:
	new_im(36, 62)
	for y in range(2, 56): R(4, y, 27, 1, dn(WOOD, 0.5) if y % 5 == 4 else up(WOOD, 0.06 + hsh(1, y / 5, 3) * 0.22))
	for y in [2, 20, 38, 52]:
		for x in [2, 30]: R(x, y, 4, 9, Color("#6b4428")); R(x, y, 4, 2, Color("#c08a58"))
	R(4, 56, 27, 2, Color("#4a2e1a"))
func s_boat() -> void:
	new_im(58, 28)
	E(28, 14, 26, 10, Color("#8a3a2a")); E(28, 12, 26, 9.4, Color("#c8553a")); E(28, 12, 22, 7, Color("#6b4428")); for x in [16, 28, 39]: R(x, 6, 4, 13, WOOD); R(x, 6, 1, 13, up(WOOD, 0.3))
	L(20, 4, 50, 24, Color("#d9b27a")); R(48, 22, 6, 3, Color("#d9b27a")); for x in range(8, 50, 7): P(x, 21, Color("#e9c9a8"))
func _road_sign(rows: Array) -> void:
	new_im(66, 14 * rows.size() + 24)
	post(31, 6, 14 * rows.size() + 14, STEEL, 3)
	for i in range(rows.size()):
		var c := Color(rows[i][1]); var y: int = 3 + i * 14; R(3, y, 60, 12, c); R(3, y, 60, 1, up(c, 0.4)); R(3, y + 11, 60, 1, dn(c, 0.3))
		var d: int = rows[i][2]; text_c(rows[i][0], 33 + (-3 if d > 0 else (3 if d < 0 else 0)), y + 4, Color("#f6efdc"))
		for k in range(4): if d != 0: R((57 + k) if d > 0 else (8 - k), y + 3 + k, 1, 7 - k * 2, Color("#ffd24d"))
func s_sign_town() -> void: _road_sign([["SANAYİ", "#1f4a6e", 1], ["EV", "#1f6b45", -1], ["VADİ YOLU", "#7a3a2a", 0]])
func s_sign_home() -> void: _road_sign([["KASABA", "#1f4a6e", 1], ["VADİ YOLU", "#7a3a2a", 0]])
func s_sign_valley() -> void: _road_sign([["KASABA", "#1f4a6e", 0], ["PİST", "#7a3a2a", 1], ["SANAYİ", "#1f6b45", 0]])
func s_bollard() -> void: new_im(10, 16); R(3, 3, 4, 11, Color("#33485c")); R(3, 3, 1, 11, Color("#5f7f9a")); R(2, 2, 6, 2, Color("#e0b23a")); R(2, 13, 6, 1, Color("#24303c"))
func s_lights() -> void: # meydan ampulleri
	new_im(126, 58)
	for x in [4, 119]: post(x, 6, 50, Color("#7a4b2b"), 3)
	for x in range(6, 120):
		var y: int = 8 + int(12.0 * (1.0 - pow((x - 62.5) / 57.0, 2)))
		P(x, y, Color("#33323a")); if x % 9 == 4: R(x, y + 1, 2, 1, Color("#33323a")); R(x, y + 2, 2, 3, Color(["#ffe08a", "#ff9d5c", "#ffe9b0"][(x / 9) % 3]))

# --- Ev mahallesi -----------------------------------------------------------
func _crop(n: int, f: Callable) -> void:
	new_im(66, 24)
	E(32, 18, 31, 4, Color("#5a3d2a")); R(3, 17, 59, 3, Color("#6b4a33")); R(3, 17, 59, 1, Color("#8a6446"))
	for i in range(n): f.call(7 + i * int(56.0 / n), i)
func s_tomato() -> void: _crop(6, func(x: int, i: int) -> void:
	R(x + 3, 2, 1, 17, Color("#b58a55")); leaves(x - 1, 3, 9, 14, 34, i); blooms(x, 6, 6, 9, 4, i + 20, ["#d8392b", "#f0633f"]))
func s_cabbage() -> void: _crop(5, func(x: int, i: int) -> void:
	E(x + 4, 14, 5.6, 4.4, Color("#4f8f45")); E(x + 4, 13, 4, 3.2, Color("#86c06a")); E(x + 4, 12, 2, 1.8, Color("#bfe09a")); L(x + 1, 15, x + 3, 12, Color("#cfe8b0")); P(x + 7, 14 - i % 2, Color("#cfe8b0")))
func s_sunflower() -> void: # yüksek sıra
	new_im(66, 38)
	E(32, 33, 31, 3.6, Color("#5a3d2a")); R(3, 32, 59, 2, Color("#6b4a33"))
	for i in range(6):
		var x: int = 8 + i * 10; var y: int = 8 + (i * 5) % 7
		R(x, y, 2, 33 - y, Color("#4f8f3f")); E(x - 2, y + 13, 3, 1.6, LEAF[2]); E(x + 4, y + 17, 3, 1.6, LEAF[1]); E(x + 0.5, y, 5.2, 5.2, Color("#f0b429")); E(x + 0.5, y, 4.0, 4.0, Color("#ffd24d")); E(x + 0.5, y, 2.4, 2.4, Color("#6b4226"))
func s_scarecrow() -> void:
	new_im(34, 44)
	R(15, 14, 3, 28, Color("#8a5a35")); R(4, 19, 26, 3, Color("#8a5a35")); R(9, 17, 15, 14, Color("#b3492f")); for k in range(3): R(9, 19 + k * 4, 15, 1, Color("#d97a4a")); R(12 + k * 4, 17, 1, 14, Color("#7c2f20"))
	for x in [3, 28]: R(x, 18, 3, 5, Color("#e0bd62")); R(9, 31, 15, 2, Color("#e0bd62")); E(16, 12, 5, 5, Color("#e6c98a")); R(9, 7, 15, 2, Color("#7a5a2a")); R(12, 3, 9, 5, Color("#9a7436")); P(14, 12, OUT); P(18, 12, OUT); R(14, 15, 5, 1, OUT)
func s_well() -> void:
	new_im(42, 52)
	var st := Color("#a39c90"); E(20, 41, 17, 8, dn(st, 0.35)); R(3, 33, 35, 8, st); E(20, 33, 17, 7, up(st, 0.25)); E(20, 33, 13, 5, Color("#16242e")); E(20, 35, 9, 2.4, Color("#2f6f8d"))
	for y in range(37, 47, 4): for x in range(4, 38, 6): P(x + (y % 8) / 2, y, dn(st, 0.4)); P(x + (y % 8) / 2, y + 1, dn(st, 0.4))
	R(5, 14, 3, 21, WOOD); R(33, 14, 3, 21, WOOD); R(7, 20, 27, 3, Color("#7a4b2b")); R(19, 22, 1, 7, Color("#d9c79a")); R(16, 28, 8, 6, Color("#8c9098")); R(16, 28, 8, 1, Color("#c9ced6"))
	for y in range(3, 14): R(20 - 7 - (y - 3), y, 15 + (y - 3) * 2, 1, up(Color("#b3492f"), 0.2) if y % 4 == 3 else (dn(Color("#b3492f"), 0.2) if y % 4 == 2 else Color("#b3492f")))
func s_woodpile() -> void:
	new_im(46, 30)
	for r in range(3): for k in range(6 - r): E(6 + k * 7 + r * 3.5, 23 - r * 6, 3.4, 3.2, Color("#7a4b2b")); E(6 + k * 7 + r * 3.5, 23 - r * 6, 2.5, 2.3, Color("#dcb377")); P(int(6 + k * 7 + r * 3.5), 23 - r * 6, Color("#a06a40"))
	R(38, 6, 2, 14, WOOD); R(35, 5, 8, 4, Color("#9aa2ad")); R(35, 5, 8, 1, Color("#dfe4ea"))
func s_mailbox() -> void:
	new_im(20, 32); R(8, 14, 3, 15, WOOD); var c := Color("#c8402f"); R(3, 5, 14, 9, c); R(3, 4, 14, 2, up(c, 0.35)); R(3, 5, 4, 9, dn(c, 0.25)); R(4, 8, 2, 1, OUT); R(15, 1, 1, 6, Color("#e0b23a")); R(15, 1, 3, 3, Color("#ffd24d"))
func s_picket() -> void:
	new_im(66, 22)
	for y in [8, 14]: R(1, y, 64, 2, Color("#d8d0be")); R(1, y + 1, 64, 1, Color("#a89f8d"))
	for x in range(1, 64, 5): R(x, 4, 3, 16, Color("#f1ebdc")); R(x + 2, 4, 1, 16, Color("#bdb4a2")); P(x + 1, 3, Color("#f1ebdc"))
func s_doghouse() -> void:
	new_im(42, 38)
	R(6, 17, 29, 18, Color("#b9804a")); for x in range(9, 35, 5): R(x, 17, 1, 18, Color("#8a5a35")); for y in range(4, 17): R(20 - (y - 3) - 4, y, 9 + (y - 3) * 2, 1, up(Color("#b3382c"), 0.25) if y % 4 == 0 else Color("#b3382c"))
	E(20, 27, 6, 6, Color("#2b1c12")); R(14, 27, 13, 8, Color("#2b1c12")); R(11, 18, 19, 4, Color("#f2dfc0")); R(14, 19, 13, 2, Color("#7a4b2b")); E(37, 34, 3, 1.6, Color("#5aa0ff"))
func s_clothesline() -> void:
	new_im(90, 46)
	for x in [5, 81]: post(x, 5, 38, Color("#8a5a35"), 3); R(x - 3, 7, 9, 2, Color("#8a5a35"))
	L(6, 8, 44, 11, Color("#e9e2cf")); L(44, 11, 82, 8, Color("#e9e2cf"))
	for q in [[12, "#f4efe2", 13, 18], [29, "#5a8fc8", 11, 13], [44, "#e07a5a", 14, 16], [62, "#f0c85a", 11, 14]]:
		var c := Color(q[1]); R(q[0], 11, q[2], q[3], c); R(q[0], 11, q[2], 1, up(c, 0.4)); R(q[0] + q[2] - 3, 12, 1, q[3] - 1, dn(c, 0.15)); R(q[0], 11 + q[3] - 2, q[2], 2, dn(c, 0.18)); R(q[0] + 1, 9, 1, 3, Color("#a3683a")); R(q[0] + q[2] - 2, 9, 1, 3, Color("#a3683a"))
	R(28, 12, 3, 5, dn(Color("#5a8fc8"), 0.1)); R(39, 12, 3, 5, dn(Color("#5a8fc8"), 0.1))
func s_swing() -> void:
	new_im(60, 50)
	for x in [5, 50]: L(x, 46, x + 3, 5, WOOD); L(x + 1, 46, x + 4, 5, WOOD); L(x + 6, 46, x + 3, 5, dn(WOOD, 0.25))
	R(5, 4, 50, 3, up(WOOD, 0.1)); for x in [20, 37]: R(x - 4, 7, 1, 27, Color("#c9ced6")); R(x + 4, 7, 1, 27, Color("#c9ced6")); R(x - 5, 34, 11, 3, Color("#c8402f") if x == 20 else Color("#2f6aa8"))
func s_gardenset() -> void:
	new_im(52, 34)
	for x in [4, 40]: R(x, 17, 8, 3, Color("#f1ebdc")); R(x + (0 if x == 4 else 6), 8, 2, 11, Color("#f1ebdc")); R(x + 1, 20, 1, 7, Color("#bdb4a2")); R(x + 6, 20, 1, 7, Color("#bdb4a2"))
	E(26, 16, 13, 5, Color("#bdb4a2")); E(26, 14.6, 13, 5, Color("#f1ebdc")); R(25, 20, 3, 9, Color("#bdb4a2")); R(20, 29, 13, 2, Color("#a89f8d"))
	R(18, 11, 5, 4, Color("#c9ced6")); R(19, 8, 3, 4, Color("#b3341d")); for k in range(3): R(26 + k * 4, 13 + k % 2, 2, 3, Color("#b3341d")); P(26 + k * 4, 13 + k % 2, Color("#ffffff"))
func s_wheelbarrow() -> void:
	new_im(40, 26); var c := Color("#3b7d4f"); for y in range(8, 17): R(7 + (y - 8) / 2, y, 23 - (y - 8), 1, c); R(6, 7, 25, 2, up(c, 0.35)); E(18, 7, 10, 3.6, Color("#5a3d2a")); leaves(10, 2, 15, 5, 20, 6); L(28, 9, 37, 6, WOOD); L(28, 10, 37, 7, WOOD); wheel(10, 20, 4.0); L(26, 16, 28, 23, STEEL)
func s_coop() -> void:
	new_im(66, 52)
	R(5, 21, 33, 25, Color("#c58b52")); for y in range(24, 46, 4): R(5, y, 33, 1, Color("#8a5a35")); roof(2, 8, 39, 13, Color("#7a2f2a")); R(13, 29, 11, 13, Color("#2b1c12")); E(18, 38, 4, 3, Color("#f4efe2")); R(20, 33, 3, 4, Color("#f4efe2")); R(20, 32, 2, 1, Color("#d0342a")); R(23, 35, 1, 1, Color("#f0a63a")); L(14, 42, 8, 47, WOOD); L(15, 42, 9, 47, WOOD)
	R(39, 24, 23, 2, WOOD); R(60, 24, 2, 23, WOOD); R(39, 45, 23, 2, WOOD)
	for y in range(26, 45): for x in range(39, 60): if (x + y) % 4 == 0 or (x - y + 80) % 4 == 0: P(x, y, Color("#b9bec6"))
	E(49, 41, 4, 3, Color("#c07a3a")); R(52, 36, 3, 4, Color("#c07a3a")); R(52, 35, 2, 1, Color("#d0342a")); P(55, 38, Color("#f0a63a"))
func s_chicken() -> void: new_im(16, 15); E(6, 8, 4.4, 3.4, Color("#f4efe2")); R(9, 3, 3, 5, Color("#f4efe2")); R(9, 2, 2, 1, Color("#d0342a")); R(12, 5, 2, 1, Color("#f0a63a")); P(10, 4, OUT); R(1, 5, 2, 3, Color("#dcd4c0")); R(5, 12, 1, 2, Color("#f0a63a")); R(8, 12, 1, 2, Color("#f0a63a"))
func s_grill() -> void:
	new_im(28, 34); E(13, 13, 11, 4, Color("#2b2a31")); for y in range(13, 20): R(2 + (y - 13), y, 23 - (y - 13) * 2, 1, Color("#3d3c45")); E(13, 12, 9, 2.6, Color("#e8602a")); for x in range(5, 23, 3): R(x, 10, 1, 5, Color("#8c9098")); for k in range(3): R(6 + k * 5, 11, 4, 2, Color("#8a4a2a"))
	for q in [[8, 5], [13, 4], [18, 5]]: L(q[0], 19, q[0] + (q[0] - 13) / 2, 31, STEEL)
func s_tarpcar() -> void: # dedenin brandalı eski arabası
	new_im(64, 34)
	var c := Color("#7f8a78"); R(3, 14, 56, 14, c); R(14, 6, 31, 10, c); for k in range(9): R(14 - k, 7 + k, 3, 8, c); R(44 + k, 7 + k, 3, 8, c)
	R(14, 6, 31, 1, up(c, 0.4)); for k in range(7): L(7 + k * 8, 15 + k % 2, 5 + k * 8, 27, dn(c, 0.22)); L(9 + k * 8, 14, 8 + k * 8, 27, up(c, 0.16))
	R(3, 27, 56, 2, dn(c, 0.4)); for cx in [14, 47]: R(cx - 4, 26, 9, 5, Color("#23222a")); R(cx - 2, 28, 4, 2, Color("#6e7480"))
	L(3, 20, 59, 20, Color("#c9b27a")); rust(4, 24, 54, 5, 0.1, 3)
func s_rainbarrel() -> void: new_im(20, 30); drum(3, 5, 14, 22, Color("#8a5a35")); E(9.5, 7, 6, 1.8, Color("#4a9ac0")); R(2, 11, 16, 1, Color("#565b66")); R(2, 21, 16, 1, Color("#565b66"))

# --- Hurdalık ---------------------------------------------------------------
func _car_side(x: int, y: int, c: Color, s: int, flip: bool) -> void:
	var f := func(px: int, w: int) -> int: return x + (52 - px - w if flip else px)
	R(x, y + 8, 52, 9, c); R(x, y + 8, 52, 1, up(c, 0.4)); R(x, y + 15, 52, 2, dn(c, 0.42)); R(f.call(12, 25), y + 1, 25, 8, c); R(f.call(12, 25), y + 1, 25, 1, up(c, 0.45)); R(f.call(10, 3), y + 4, 3, 5, c); R(f.call(36, 4), y + 4, 4, 5, c)
	R(f.call(14, 10), y + 3, 10, 5, Color("#1d262e")); R(f.call(26, 10), y + 3, 10, 5, Color("#1d262e")); if s % 2 == 0: L(f.call(27, 1), y + 7, f.call(31, 1), y + 3, Color("#8fb0c4"))
	R(f.call(25, 1), y + 3, 1, 12, dn(c, 0.35)); R(f.call(28, 3), y + 10, 3, 1, dn(c, 0.5)); R(f.call(49, 3), y + 10, 3, 3, Color("#ffe08a") if s % 3 else Color("#24303c")); R(f.call(0, 2), y + 10, 2, 3, Color("#8a2a22"))
	for cx in [10, 41]: E(x + cx, y + 17, 5, 4.4, Color("#16151a")); if s % 2: E(x + cx, y + 17, 2.4, 2.2, Color("#77737a"))
	rust(x, y + 1, 52, 16, 0.20, s)
func s_wreck_red() -> void: new_im(58, 26); _car_side(3, 2, Color("#a33a2e"), 1, false)
func s_wreck_blue() -> void: new_im(58, 26); _car_side(3, 2, Color("#3f6f96"), 2, true)
func s_wreck_white() -> void: new_im(58, 26); _car_side(3, 2, Color("#cfc7b4"), 4, false)
func _stackcars(cols: Array, s: int) -> void:
	new_im(66, 14 + cols.size() * 17)
	for i in range(cols.size()): _car_side(4 + int(hsh(i, 1, s) * 7), 1 + (cols.size() - 1 - i) * 17, Color(cols[i]), s + i, i % 2 == 1)
func s_carstack_a() -> void: _stackcars(["#3f6f96", "#c79a2e", "#a33a2e"], 2)
func s_carstack_b() -> void: _stackcars(["#cfc7b4", "#3b7d4f"], 5)
func s_carstack_c() -> void: _stackcars(["#8a4a2a", "#6e7480", "#d0702f"], 8)
func _heap(w: int, h: int, n: int, s: int) -> void:
	new_im(w, h)
	for y in range(4, h - 2):
		var hw: float = (w * 0.5 - 3) * sqrt(float(y - 3) / (h - 5)) * (0.94 + hsh(y / 3, 1, s) * 0.08); R(int(w * 0.5 - hw), y, int(hw * 2), 1, Color("#4c4344"))
	var cols := [Color("#8a4f2e"), Color("#6e7480"), Color("#a8683a"), Color("#8c9098"), Color("#5a4440"), Color("#3f6f96"), Color("#a33a2e")]
	for i in range(n):
		var t: float = sqrt(hsh(i, 2, s)); var y: int = 5 + int(t * (h - 13)); var hw: float = (w * 0.5 - 7) * sqrt(float(y - 3) / (h - 5)); var x: int = int(w * 0.5 + (hsh(i, 1, s) * 2.0 - 1.0) * hw); var c: Color = cols[i % 7]
		match i % 6:
			0, 1: R(x - 4, y, 9, 4, c); R(x - 4, y, 9, 1, up(c, 0.4)); R(x - 4, y + 3, 9, 1, dn(c, 0.5))
			2: L(x - 6, y + 4, x + 6, y - 2, up(c, 0.2)); L(x - 6, y + 5, x + 6, y - 1, dn(c, 0.4))
			3: E(x, y + 1, 3.6, 3.6, Color("#26252c")); E(x, y + 1, 1.6, 1.6, Color("#8c9098"))
			4: R(x - 3, y - 1, 6, 6, c); R(x - 2, y, 4, 4, dn(c, 0.35)); P(x - 3, y - 1, up(c, 0.5))
			5: for a in range(12): P(roundi(x + cos(a * TAU / 12) * 3.4), roundi(y + sin(a * TAU / 12) * 2.6), up(c, 0.3))
	rust(2, 4, w - 4, h - 7, 0.16, s)
func s_heap() -> void: _heap(78, 50, 90, 3)
func s_heap_s() -> void: _heap(46, 30, 40, 9)
func s_salvage() -> void: # sökülebilir çıkma parça yığını
	new_im(26, 24); _heap(26, 22, 14, 21); R(9, 6, 9, 7, Color("#9aa2ad")); R(9, 6, 9, 1, Color("#e3e7ec")); for k in range(3): R(10 + k * 3, 8, 2, 4, Color("#565b66")); E(6, 15, 3.4, 3.4, Color("#e0b23a")); E(6, 15, 1.4, 1.4, Color("#4a2e1a")); L(17, 17, 22, 11, Color("#d8dde3")); L(18, 17, 23, 11, Color("#8c9098"))
func s_crane() -> void: # mıknatıslı vinç
	new_im(120, 96)
	var c := Color("#e0a92f")
	R(6, 82, 40, 11, Color("#26252c")); for x in range(9, 45, 7): E(x + 1, 88, 2.8, 2.8, Color("#6e7480")); R(6, 81, 40, 2, Color("#4b4a54")); box(9, 60, 33, 5, 16, c); R(12, 68, 9, 6, dn(c, 0.4)); text("RIZA", 23, 69, Color("#4a2e1a")); R(26, 45, 15, 18, c); R(28, 47, 11, 10, Color("#8fb8c8")); R(28, 47, 5, 10, Color("#bfe0ea")); R(25, 43, 17, 3, dn(c, 0.2))
	for k in range(4): L(40, 58 + (k % 2) * 4 - k / 2, 104, 8 + (k % 2) * 4 - k / 2, dn(c, 0.12 * (k % 2)))
	for k in range(8): L(43 + k * 8, 59 - k * 6, 47 + k * 8, 52 - k * 6, dn(c, 0.35))
	R(103, 6, 5, 6, dn(c, 0.3)); R(105, 12, 1, 26, Color("#33323a")); E(105, 41, 9, 3.4, Color("#565b66")); R(97, 41, 17, 4, Color("#3d424d")); E(105, 40, 7, 2, Color("#8c9098"))
	for q in [[98, 46, "#a33a2e"], [106, 45, "#6e7480"], [102, 49, "#3f6f96"]]: R(q[0], q[1], 9, 5, Color(q[2])); R(q[0], q[1], 9, 1, up(Color(q[2]), 0.4))
func s_press() -> void: # araba presi
	new_im(82, 58)
	var c := Color("#3b7d4f"); R(5, 10, 70, 8, c); R(5, 10, 70, 2, up(c, 0.35)); for x in [5, 66]: R(x, 18, 9, 34, dn(c, 0.12)); R(x, 18, 2, 34, up(c, 0.2))
	for x in [24, 50]: R(x, 17, 6, 11, Color("#c9ced6")); R(x, 17, 2, 11, Color("#ffffff")); R(16, 27, 48, 5, Color("#565b66")); R(16, 27, 48, 1, Color("#9aa2ad"))
	R(16, 33, 48, 12, Color("#8a4a2a")); for k in range(9): L(18 + k * 5, 34, 22 + k * 5, 43, Color("#c79a2e") if k % 3 == 0 else Color("#4c4344")); R(5, 45, 70, 8, Color("#4b515c")); for x in range(6, 74, 8): R(x, 47, 4, 4, Color("#ffd24d"))
	R(32, 3, 17, 7, Color("#e8602a")); text_c("PRES", 41, 4, Color("#ffffff"))
func s_whitegoods() -> void:
	new_im(52, 32); box(4, 7, 15, 3, 18, Color("#e2ddd0")); E(11, 18, 4.6, 4.6, Color("#8c9098")); E(11, 18, 3, 3, Color("#24303c")); box(20, 3, 13, 2, 23, Color("#c9d2d6")); R(20, 13, 13, 1, Color("#7c848f")); R(30, 7, 1, 5, Color("#7c848f")); box(34, 11, 14, 3, 14, Color("#d8b98a")); R(36, 17, 10, 7, Color("#2b2a31")); rust(4, 5, 45, 24, 0.12, 4)
func s_sign_junk() -> void: # giriş takı
	new_im(150, 62)
	for x in [5, 138]: R(x, 12, 6, 47, Color("#6b4428")); R(x, 12, 2, 47, Color("#8f5f3a")); R(x - 1, 56, 8, 3, Color("#4c4344"))
	R(4, 5, 141, 20, OUT); R(5, 6, 139, 18, Color("#8c8276")); for x in range(7, 144, 5): R(x, 6, 1, 18, Color("#6f665c")); rust(5, 6, 139, 18, 0.24, 6); text_c("RIZA HURDA", 75, 9, Color("#ffe8b0"), 128); text("ALIM - SATIM", 52, 18, Color("#ffd24d"))
	E(16, 15, 5.4, 5.4, Color("#26252c")); E(16, 15, 2.2, 2.2, Color("#9aa2ad")); E(133, 15, 5.4, 5.4, Color("#26252c")); E(133, 15, 2.2, 2.2, Color("#9aa2ad"))
func s_tinfence() -> void: # oluklu sac çit
	new_im(68, 36)
	for x in range(2, 65):
		var c: Color = [Color("#8a8f94"), Color("#7f8a78"), Color("#8c7a68")][(x - 2) / 21]; R(x, 4 + ((x - 2) / 21) % 2, 1, 29 - ((x - 2) / 21) % 2, up(c, 0.22) if x % 4 == 0 else (dn(c, 0.28) if x % 4 == 2 else c))
	for y in [10, 25]: R(2, y, 63, 1, Color(0.1, 0.08, 0.1, 0.4))
	rust(2, 4, 63, 30, 0.26, 12)
func s_firebarrel() -> void: new_im(20, 34); drum(3, 12, 13, 19, Color("#7a4a34")); E(9, 14, 5.4, 1.6, Color("#ffd24d")); for q in [[9, 2, "#e8602a"], [6, 6, "#e8602a"], [12, 5, "#e8602a"], [9, 6, "#ffb03a"], [8, 9, "#ffe08a"], [11, 9, "#ffb03a"]]: L(q[0], q[1], q[0], 14, Color(q[2])); L(q[0] + 1, q[1] + 2, q[0] + 1, 14, Color(q[2]))

# --- Vadi yolu --------------------------------------------------------------
func s_pumps() -> void:
	new_im(66, 42)
	box(4, 30, 57, 3, 6, Color("#b9ae9b"))
	for x in range(5, 60, 8): R(x, 34, 4, 4, Color("#e0a92f"))
	_pump(12, 7); _pump(36, 7)
	for x in [15, 39]: R(x, 3, 8, 4, Color("#f4ecd8")); R(x, 5, 8, 2, Color("#ffd24d"))
func s_totem() -> void:
	new_im(38, 84)
	R(14, 48, 9, 33, STEEL); R(14, 48, 3, 33, up(STEEL, 0.3)); box(8, 76, 21, 2, 5, Color("#b9ae9b")); R(3, 3, 31, 47, OUT); R(4, 4, 29, 45, Color("#f4ecd8")); R(4, 4, 29, 18, Color("#d3322a")); text_c("VADİ", 19, 6, Color("#ffffff")); text_c("PETROL", 19, 15, Color("#ffd24d"))
	for k in range(3): R(6, 25 + k * 8, 25, 7, Color("#17161b")); PixelText.draw(im, ["34.90", "36.15", "18.40"][k], 8, 26 + k * 8, Color("#ff5a3a") if k == 0 else Color("#ffd24d"))
func s_airpump() -> void:
	new_im(34, 34)
	var c := Color("#2f6aa8")
	R(3, 3, 24, 26, c); R(3, 3, 24, 1, up(c, 0.4)); E(14.5, 10, 4.4, 4.4, Color("#ffffff")); L(14, 10, 16, 7, Color("#d0342a")); text_c("HAVA", 15, 18, Color("#ffffff"))
	L(27, 8, 30, 18, Color("#26252c")); L(30, 18, 27, 27, Color("#26252c")); R(2, 28, 26, 3, dn(c, 0.4))
func s_atm() -> void:
	new_im(26, 38)
	var c := Color("#2f6aa8")
	R(3, 3, 20, 32, c); R(3, 3, 20, 8, up(c, 0.1)); R(3, 3, 20, 1, up(c, 0.45)); text_c("ATM", 13, 5, Color("#ffffff")); R(21, 3, 2, 32, dn(c, 0.3))
	R(5, 12, 15, 8, Color("#13232e")); R(6, 13, 13, 6, Color("#58d0c0")); R(7, 14, 7, 1, Color("#d7fff6")); R(5, 22, 15, 5, Color("#c9ced6"))
	for k in range(4): R(6 + k * 3, 23, 2, 1, Color("#565b66")); R(6 + k * 3, 25, 2, 1, Color("#565b66"))
	R(7, 29, 11, 2, Color("#16151a")); R(3, 33, 20, 2, dn(c, 0.4))
func s_lamp() -> void: # eski usul sokak feneri; ışık başı ind_lamp ile aynı yerde
	new_im(24, 50)
	var c := Color("#2f4a44")
	R(5, 8, 3, 38, c); R(5, 8, 1, 38, Color("#6f9a8c")); R(3, 41, 7, 6, dn(c, 0.15)); R(3, 41, 7, 1, Color("#6f9a8c")); R(4, 32, 5, 2, Color("#c9a24a")); R(4, 14, 5, 1, Color("#c9a24a"))
	L(6, 8, 9, 4, c); L(9, 4, 14, 2, c); L(14, 2, 17, 2, c); L(7, 12, 13, 4, c); P(4, 7, Color("#c9a24a")); R(5, 6, 3, 2, Color("#c9a24a"))
	R(14, 3, 8, 2, c); R(15, 5, 6, 6, Color("#ffe9a8")); R(15, 5, 1, 6, c); R(20, 5, 1, 6, c); R(16, 5, 4, 2, Color("#fffbe6")); R(14, 11, 8, 1, c); P(17, 12, c)
func _pump(x: int, y: int) -> void:
	var c := Color("#d3322a"); R(x, y, 14, 26, c); R(x, y, 14, 1, up(c, 0.4)); R(x + 12, y, 2, 26, dn(c, 0.3)); R(x + 2, y + 3, 9, 7, Color("#17161b")); R(x + 3, y + 4, 7, 2, Color("#8af0a8")); R(x + 3, y + 7, 5, 2, Color("#ffd24d")); R(x + 2, y + 13, 9, 5, Color("#f4ecd8")); text("1", x + 5, y + 13, c)
	L(x + 14, y + 6, x + 17, y + 14, Color("#26252c")); L(x + 17, y + 14, x + 14, y + 20, Color("#26252c")); R(x + 14, y + 4, 3, 4, Color("#26252c"))
func s_guardrail() -> void:
	new_im(68, 20)
	for x in [6, 32, 58]: R(x, 4, 4, 14, Color("#6e7480")); R(x, 4, 1, 14, Color("#a9afb8"))
	R(1, 3, 66, 8, Color("#b9bec6")); R(1, 3, 66, 1, Color("#eef1f4")); R(1, 6, 66, 2, Color("#8c9098")); R(1, 10, 66, 1, Color("#6e7480")); for x in [8, 34, 60]: P(x, 4, Color("#e8602a")); P(x + 1, 4, Color("#e8602a")); P(x, 5, Color("#ffb03a"))
func _rock(w: int, h: int, s: int) -> void:
	new_im(w, h); var c := Color("#8f8a86"); E(w * 0.5 - 0.5, h * 0.58, w * 0.44, h * 0.36, dn(c, 0.25)); E(w * 0.46, h * 0.48, w * 0.38, h * 0.34, c); E(w * 0.40, h * 0.36, w * 0.24, h * 0.18, up(c, 0.24))
	for i in range(w / 3): var x: int = 3 + int(hsh(i, 1, s) * (w - 8)); var y: int = 4 + int(hsh(i, 2, s) * (h - 9)); if im.get_pixel(x, y).a > 0.9: L(x, y, x + 2, y + 2, dn(c, 0.4)); if i % 2 == 0: R(x, y - 1, 3, 1, Color("#6f8f4a"))
func s_rock() -> void: _rock(36, 26, 3)
func s_rock_s() -> void: _rock(20, 15, 5)
func s_picnic() -> void:
	new_im(52, 34); for k in range(3): plank(7, 6 + k * 4, 38, 3, up(WOOD, 0.08)); plank(3, 21, 46, 3, WOOD); plank(9, 1, 34, 3, dn(WOOD, 0.1)); for x in [12, 38]: L(x, 18, x - 4, 30, dn(WOOD, 0.35)); L(x, 18, x + 4, 30, dn(WOOD, 0.35)); R(14, 8, 7, 4, Color("#d0452f")); R(15, 9, 5, 1, Color("#f4ecd8")); E(30, 10, 3.4, 2.2, Color("#5a9a48")); R(38, 5, 3, 5, Color("#2f6aa8"))
func s_campfire() -> void:
	new_im(34, 32)
	for a in range(10): E(16 + cos(a * TAU / 10) * 12, 24 + sin(a * TAU / 10) * 4.6, 2.8, 2.2, Color("#8f8a86") if a % 2 else Color("#746f6c"))
	L(9, 25, 23, 21, Color("#6b4428")); L(9, 21, 23, 25, Color("#7a4b2b"))
	for q in [[16, 5, 6, "#e8602a"], [13, 10, 5, "#e8602a"], [19, 9, 5, "#e8602a"], [16, 11, 4, "#ffb03a"], [16, 16, 2, "#ffe9a0"]]:
		for y in range(q[1], 24):
			var hw: float = q[2] * sin(clampf(float(y - q[1]) / (25 - q[1]), 0.05, 0.95) * PI) * 0.8
			R(int(q[0] - hw), y, int(hw * 2) + 1, 1, Color(q[3]))
func s_tent() -> void:
	new_im(62, 44)
	var c := Color("#e08a2f")
	for y in range(4, 40):
		var hw: float = (y - 3) * 0.74
		R(int(30 - hw), y, int(hw), 1, up(c, 0.12) if y % 8 else dn(c, 0.12)); R(30, y, int(hw), 1, dn(c, 0.2))
	for y in range(16, 40): R(int(30 - (y - 15) * 0.36), y, int((y - 15) * 0.72) + 1, 1, Color("#2b1c12"))
	L(30, 4, 4, 39, up(c, 0.4)); L(30, 4, 56, 39, dn(c, 0.4))
func s_binocular() -> void: new_im(24, 36); R(10, 17, 4, 15, STEEL); R(7, 31, 10, 2, dn(STEEL)); box(4, 6, 15, 3, 7, Color("#2f6aa8")); E(6, 11, 2.6, 2.6, Color("#24303c")); E(16, 11, 2.6, 2.6, Color("#24303c")); P(5, 10, Color("#bfe0ea")); P(15, 10, Color("#bfe0ea"))
func s_banner() -> void: # yarış afişi
	new_im(104, 48)
	for x in [6, 94]: post(x, 5, 40, STEEL, 3)
	R(4, 5, 95, 24, OUT); R(5, 6, 93, 22, Color("#17161b")); for x in range(5, 98, 4): for y in [6, 24]: for k in range(2): R(x + (2 if k == 1 else 0), y + k * 2, 2, 2, Color("#f4ecd8"))
	text_c("VADİ GECE YARIŞI", 52, 14, Color("#ffd24d")); R(20, 21, 64, 1, Color("#ff3cc8"))
func s_haybale() -> void: new_im(36, 28); var c := Color("#d9b45a"); E(17, 14, 14, 11, dn(c, 0.3)); E(16, 13, 13, 10.4, c); for r in [9.0, 6.0, 3.0]: for a in range(40): P(roundi(16 + cos(a * TAU / 40) * r), roundi(13 + sin(a * TAU / 40) * r * 0.8), dn(c, 0.3)); for i in range(20): P(5 + int(hsh(i, 1) * 22), 5 + int(hsh(i, 2) * 17), up(c, 0.4))
func s_chevron() -> void: # viraj levhası
	new_im(38, 28); for x in [8, 27]: post(x, 14, 12, STEEL); R(3, 3, 31, 13, Color("#c43c30")); for k in range(3): for j in range(5): R(7 + k * 9 + j, 4 + j, 3, 1, Color("#ffffff")); R(7 + k * 9 + j, 13 - j, 3, 1, Color("#ffffff"))
