extends "res://tools/pixel_kit.gd"
## Dükkan tabelaları: her iş kolunun kendi biçimi, simgesi ve süsü vardır.
## Görsel üç parçadır: sol 32 px (simge), orta 8 px (yazı kadar tekrarlanır), sağ 16 px (süs). Yükseklik 34 px.
## Yazıyı SignPainter çalışırken seçili dilde basar. Çalıştırma: godot --headless --path . -s tools/generate_shop_signs.gd

const W := 56
const STEEL := Color("#aab2bd"); const DARK := Color("#2a2832"); const CR := Color("#fff3d6"); const WD := Color("#7a4a2b"); const GOLD := Color("#f2b83a")

func _initialize() -> void:
	for m in get_method_list():
		var n: String = m["name"]
		if not n.begins_with("t_"): continue
		new_im(W, 34); call(n); _outline(); im.save_png("res://assets/ui/signs/%s.png" % n)
	print("TABELALAR TAMAM"); quit()

# --- Ortak gövdeler ----------------------------------------------------------
func slab(x: int, y: int, w: int, h: int, c: Color, trim: Color, round_px: int = 1) -> void:
	R(x, y, w, h, trim); R(x, y, w, 1, up(trim, 0.45)); R(x, y + h - 1, w, 1, dn(trim, 0.35))
	R(x + 2, y + 2, w - 4, h - 4, c); R(x + 2, y + 2, w - 4, 1, dn(c, 0.3)); R(x + 2, y + h - 3, w - 4, 1, up(c, 0.14))
	for k in range(round_px): for q in [[x, y + k], [x + w - 1, y + k], [x, y + h - 1 - k], [x + w - 1, y + h - 1 - k], [x + k, y], [x + w - 1 - k, y], [x + k, y + h - 1], [x + w - 1 - k, y + h - 1]]: im.set_pixel(q[0], q[1], Color(0, 0, 0, 0))
func disc(cx: float, cy: float, r: float, c: Color) -> void: E(cx, cy, r, r, c); E(cx - r * 0.25, cy - r * 0.3, r * 0.5, r * 0.4, up(c, 0.22))
func chains(xs: Array) -> void:
	for x in xs: for y in range(0, 7): P(x + y % 2, y, STEEL if y % 2 == 0 else dn(STEEL, 0.3))
func bulbs(y: int, c: Color) -> void:
	for x in range(18, W - 1, 4): P(x, y, up(c, 0.6)); P(x + 1, y, c)

# --- Kasaba -------------------------------------------------------------------
func t_market() -> void: # tenteli manav tahtası, meyve kasası
	slab(14, 7, 41, 20, Color("#2f8a45"), CR)
	for x in range(14, 55):
		var a: bool = (x / 4) % 2 == 0; var c := Color("#e0483a") if a else CR
		R(x, 4, 1, 5, c); P(x, 4, up(c, 0.4)); if x % 4 in [1, 2]: P(x, 9, dn(c, 0.12))
	box(1, 18, 26, 3, 9, Color("#b57a45")); R(2, 24, 24, 1, dn(WD, 0.2))
	disc(6, 15, 4, Color("#d9382e")); P(6, 10, WD); P(7, 10, Color("#58a848")); disc(14, 14, 4.4, Color("#f0952c")); disc(22, 15, 4, Color("#7cb342"))
	for q in [[10, 6], [11, 5], [12, 7]]: R(q[0], q[1], 1, 6, Color("#4f9a3c"))
	R(18, 5, 3, 8, Color("#d8ecf2")); R(19, 3, 1, 2, Color("#3a78b8")); R(18, 8, 3, 3, Color("#3a78b8"))
func _pole(x: int) -> void:
	R(x, 4, 7, 26, CR)
	for y in range(8, 27): for k in range(7): var q: int = posmod(y + k, 9); P(x + k, y, Color("#cf3a32") if q < 3 else (Color("#2f6aa8") if q in [5, 6] else CR))
	R(x, 8, 1, 19, Color(1, 1, 1, 0.45)); R(x + 6, 8, 1, 19, Color(0, 0, 0, 0.25))
	R(x - 1, 5, 9, 3, STEEL); R(x - 1, 27, 9, 3, STEEL); R(x - 1, 5, 9, 1, up(STEEL, 0.6)); R(x - 1, 27, 9, 1, up(STEEL, 0.6)); E(x + 3, 3, 2, 2, GOLD)
func t_barber() -> void: # dönen berber direkleri, makas ve tarak
	slab(5, 8, 46, 19, Color("#f7eeda"), Color("#2566a8"), 2); _pole(2); _pole(47)
	L(12, 12, 22, 22, STEEL); L(12, 13, 21, 22, up(STEEL, 0.5)); L(22, 12, 12, 22, STEEL); L(23, 12, 13, 22, dn(STEEL, 0.3))
	for q in [[12, 23], [23, 23]]: E(q[0], q[1], 3, 3, Color("#c8302a")); E(q[0], q[1], 1.4, 1.4, Color("#f7eeda"))
	R(27, 11, 2, 13, Color("#4a2b1a")); for y in range(12, 24, 2): R(29, y, 2, 1, Color("#4a2b1a"))
func t_clothes() -> void: # askı ve elbise, dantel kenar
	slab(12, 7, 43, 19, Color("#c23a72"), Color("#ffd9e6"), 2)
	for x in range(13, 54): if x % 4 < 3: P(x, 26, Color("#ffd9e6")); if x % 4 == 1: P(x, 27, Color("#ffd9e6"))
	L(15, 5, 4, 11, STEEL); L(15, 5, 26, 11, STEEL); R(15, 1, 1, 4, STEEL); P(16, 0, STEEL); P(17, 1, STEEL)
	var c := Color("#5fc6c0"); for y in range(9, 31):
		var hw: int = 6 if y < 13 else (3 if y < 18 else 3 + (y - 17) / 2); R(15 - hw, y, hw * 2 + 1, 1, c); P(15 - hw, y, up(c, 0.4)); P(15 + hw, y, dn(c, 0.3))
	R(13, 9, 5, 3, Color("#c23a72")); R(12, 17, 7, 2, GOLD); for q in [[11, 24], [16, 22], [19, 27], [13, 28]]: P(q[0], q[1], CR)
	for q in [[50, 11], [50, 21]]: E(q[0], q[1], 2, 2, GOLD); P(q[0], q[1], Color("#8a2450"))
func t_racewear() -> void: # siyah levha, damalı kuyruk, kask
	slab(12, 7, 43, 19, Color("#22242e"), Color("#d3392d"), 2)
	for y in range(9, 24): for x in range(45, 53): P(x, y, CR if (x / 2 + y / 2) % 2 == 0 else Color("#22242e"))
	var c := Color("#d3392d"); E(14, 15, 11, 10, c); E(11, 11, 5, 4, up(c, 0.35)); R(4, 20, 21, 7, c); R(4, 26, 21, 2, dn(c, 0.4)); R(13, 5, 3, 7, CR); R(9, 14, 17, 7, Color("#1b2536")); R(10, 14, 15, 2, Color("#8fd0e4")); R(11, 16, 5, 1, Color("#4f8a9a")); R(5, 16, 3, 3, STEEL); R(20, 23, 5, 2, OUT)
func t_shoes() -> void: # köseleden levha, dikişli kenar, deri bot
	chains([24, 48]); slab(14, 7, 41, 20, Color("#a8683a"), Color("#6b3d22"), 3)
	for x in range(16, 53): if x % 4 < 2: P(x, 9, Color("#f0d8a8")); P(x, 24, Color("#f0d8a8"))
	var c := Color("#4a2b1a"); R(6, 5, 10, 17, c); R(6, 5, 10, 3, Color("#d9a86e")); R(6, 17, 18, 8, c); E(22, 20, 5, 4, c); R(7, 8, 2, 13, up(c, 0.35)); R(17, 18, 7, 1, up(c, 0.4))
	for y in range(9, 18, 2): R(13, y, 4, 1, Color("#f0d8a8"))
	R(4, 25, 24, 3, Color("#e6d3a8")); R(4, 27, 8, 3, Color("#2a1c14")); R(16, 27, 12, 2, Color("#2a1c14"))
func t_restaurant() -> void: # bakır tencere, buhar, kareli örtü
	slab(12, 7, 43, 20, Color("#a8402c"), Color("#f0dcae"), 2)
	for x in range(14, 53): for y in range(22, 25): P(x, y, CR if (x / 2 + y) % 2 == 0 else Color("#d9584a"))
	var c := Color("#c8743a"); E(14, 14, 11, 3, dn(c, 0.4)); R(3, 14, 23, 13, c); E(14, 27, 11.5, 3, dn(c, 0.15)); R(5, 15, 3, 12, up(c, 0.5)); R(22, 15, 3, 12, dn(c, 0.3)); R(3, 14, 23, 2, up(c, 0.35))
	R(0, 17, 3, 4, DARK); R(26, 17, 3, 4, DARK); E(14, 13, 9, 2, Color("#e8a04a")); for q in [[10, 13], [15, 12], [18, 13]]: R(q[0], q[1], 2, 1, Color("#58a848"))
	for q in [[9, 9], [15, 7], [20, 9]]: for k in range(6): P(q[0] + int(sin(k * 1.3) * 1.5), q[1] - k, Color("#fff8e8"))
	R(49, 10, 1, 12, CR); E(49, 10, 1.6, 2.6, CR)
func t_cafe() -> void: # papatyalı kahve fincanı
	slab(12, 7, 43, 20, Color("#2f7a55"), Color("#f0dcae"), 3)
	var c := Color("#fbf7ea"); R(4, 13, 18, 10, c); E(13, 23, 9, 4, c); E(23, 17, 4, 4, c); E(23, 17, 2, 2, Color("#2f7a55")); E(13, 13, 9, 2.4, Color("#6b3d22")); E(12, 13, 4, 1, Color("#d9a86e")); R(5, 15, 2, 8, Color.WHITE); R(19, 15, 2, 8, dn(c, 0.18))
	E(13, 28, 13, 1.8, Color("#e6d3a8"))
	for q in [[9, 9], [15, 8]]: for k in range(6): P(q[0] + int(sin(k * 1.3) * 1.5), q[1] - k, Color("#fff8e8"))
	for f in [[49, 11], [51, 22], [45, 23]]:
		for d in [[-2, 0], [2, 0], [0, -2], [0, 2], [-1, -1], [1, 1], [-1, 1], [1, -1]]: P(f[0] + d[0], f[1] + d[1], Color.WHITE)
		P(f[0], f[1], GOLD)
func t_furniture() -> void: # oymalı ceviz, berjer koltuk
	var w := Color("#6b3d22"); slab(12, 8, 43, 18, Color("#8a5430"), w, 2)
	for x in range(14, 53): if (x * 3) % 8 < 2: P(x, 12, dn(Color("#8a5430"), 0.2)); P(x, 20, dn(Color("#8a5430"), 0.2))
	for q in [[53, 8], [53, 25]]: E(q[0], q[1], 2.6, 2.6, w); P(q[0], q[1], GOLD)
	for x in range(28, 48): if x % 8 < 5: P(x, 6 - (1 if x % 8 in [1, 2, 3] else 0), GOLD)
	var c := Color("#b8443a"); E(14, 10, 8, 6, c); R(6, 9, 17, 12, c); R(2, 15, 5, 11, up(c, 0.12)); R(22, 15, 5, 11, dn(c, 0.12)); E(4, 15, 2.6, 2, up(c, 0.25)); E(24, 15, 2.6, 2, up(c, 0.1)); R(7, 19, 15, 6, up(c, 0.2)); R(7, 19, 15, 1, up(c, 0.5)); R(3, 26, 23, 2, w); R(4, 28, 2, 3, w); R(23, 28, 2, 3, w)
	for q in [[10, 9], [14, 7], [18, 9], [12, 13], [16, 13]]: P(q[0], q[1], GOLD)
func t_appliances() -> void: # buzdolabı, buz saçakları
	slab(14, 7, 41, 18, Color("#2a78b8"), Color("#e6f4fb"), 2)
	for x in range(15, 54): var h: int = [3, 5, 2, 0, 1, 4, 2, 0][x % 8]; for k in range(h): P(x, 25 + k, Color("#e6f4fb") if k < h - 1 else Color("#a8dcf2"))
	var c := Color("#eef3f6"); R(4, 2, 19, 29, c); R(4, 2, 19, 1, Color.WHITE); R(5, 3, 2, 27, Color.WHITE); R(20, 3, 3, 27, dn(c, 0.18)); R(4, 12, 19, 1, dn(c, 0.45)); R(18, 6, 2, 5, STEEL); R(18, 15, 2, 8, STEEL); R(6, 31, 3, 1, DARK); R(18, 31, 3, 1, DARK)
	for a in range(4): var v := Vector2.RIGHT.rotated(a * PI / 4); L(11 - roundi(v.x * 4), 20 - roundi(v.y * 4), 11 + roundi(v.x * 4), 20 + roundi(v.y * 4), Color("#3a9fd8"))

# --- Sanayi ---------------------------------------------------------------------
func t_workshop() -> void: # aile atölyesi: dişli, çapraz anahtar, lastik
	slab(12, 7, 43, 20, Color("#20507e"), Color("#f0dcae"), 2); R(14, 23, 39, 1, Color("#e0483a")); R(14, 10, 39, 1, Color("#e0483a"))
	var c := GOLD
	for a in range(8): var v := Vector2.RIGHT.rotated(a * PI / 4) * 12.0; E(15 + v.x, 17 + v.y, 2.6, 2.6, dn(c, 0.12))
	E(15, 17, 11.5, 11.5, c); E(15, 17, 9, 9, dn(c, 0.35)); E(15, 17, 8, 8, Color("#20507e"))
	L(9, 23, 20, 12, STEEL); L(10, 23, 21, 12, up(STEEL, 0.5)); L(9, 22, 19, 12, dn(STEEL, 0.3)); E(21, 11, 3, 3, STEEL); R(21, 8, 2, 3, Color("#20507e")); E(9, 23, 2.4, 2.4, STEEL); P(9, 23, DARK)
	L(9, 11, 20, 22, Color("#c8302a")); L(10, 11, 21, 22, Color("#e8685a")); R(7, 9, 4, 3, STEEL)
	E(50, 17, 5.4, 9, DARK); E(50, 17, 3.4, 6.2, STEEL); E(50, 17, 1.6, 3, DARK)
func t_rival() -> void: # Hasan Usta: yamalı teneke, çekiç, pas
	var c := Color("#8d959c"); chains([20, 50]); slab(10, 6, 45, 21, c, Color("#5a6068")); rust(12, 8, 41, 17, 0.25, 11)
	for q in [[13, 9], [52, 9], [13, 23], [52, 23]]: P(q[0], q[1], up(STEEL, 0.6)); P(q[0] + 1, q[1] + 1, DARK)
	R(44, 18, 9, 7, Color("#a9744a")); R(44, 18, 9, 1, up(Color("#a9744a"), 0.4))
	L(6, 29, 18, 13, WD); L(7, 29, 19, 13, up(WD, 0.3)); L(5, 28, 17, 13, dn(WD, 0.3)); R(11, 5, 15, 8, Color("#4b525c")); R(11, 5, 15, 2, Color("#8a93a0")); R(9, 6, 3, 6, Color("#6a727d")); P(26, 7, DARK)
func t_bolt() -> void: # Şimşek: levhayı yaran şimşek
	var c := Color("#c8302a"); slab(8, 8, 47, 18, c, Color("#f7eeda"), 1)
	for x in range(28, 53): if posmod(x + 2, 8) < 3: L(x, 23, x - 2, 11, dn(c, 0.12))
	for y in range(0, 34):
		var x0: int = int(22 - y * 0.62) if y < 17 else int(24 - (y - 14) * 0.85); var w2: int = 9 if y < 17 else maxi(1, int(9 - (y - 17) * 0.55)); R(x0, y, w2, 1, GOLD); P(x0, y, up(GOLD, 0.6)); P(x0 + w2 - 1, y, Color("#d98a1e"))
	R(9, 14, 17, 3, GOLD); R(9, 14, 17, 1, up(GOLD, 0.5))
	L(48, 10, 45, 17, GOLD); L(45, 17, 50, 16, GOLD); L(50, 16, 47, 23, GOLD)
func t_parts() -> void: # piston ve buji, raf düzeni
	slab(12, 7, 43, 20, Color("#1f3a5c"), Color("#e0a13c"), 1)
	R(6, 3, 17, 14, STEEL); R(6, 3, 17, 2, up(STEEL, 0.6)); R(7, 5, 2, 12, up(STEEL, 0.4)); R(20, 5, 3, 12, dn(STEEL, 0.25)); for y in [7, 10]: R(6, y, 17, 1, DARK)
	R(12, 15, 5, 12, dn(STEEL, 0.15)); R(12, 15, 1, 12, STEEL); E(14.5, 28, 4.6, 4.6, STEEL); E(14.5, 28, 2.2, 2.2, DARK)
	R(48, 6, 3, 6, STEEL); R(47, 12, 5, 6, Color("#f7f4ea")); R(47, 14, 5, 1, dn(STEEL, 0.2)); R(46, 18, 7, 3, Color("#8d95a1")); R(48, 21, 3, 5, dn(STEEL, 0.2)); R(48, 27, 4, 1, STEEL); P(51, 26, STEEL)
func t_electric() -> void: # yıldız ampul, ampullü çerçeve
	slab(12, 6, 43, 22, Color("#1f7a70"), Color("#12403c")); bulbs(6, GOLD); bulbs(27, GOLD)
	for y in range(28): for x in range(30):
		var d := Vector2(x - 15, y - 15); var a: float = fposmod(d.angle() + PI * 0.5, TAU / 5.0) - TAU / 10.0
		if d.length() < 6.2 + 6.6 * absf(a) / (TAU / 10.0) * 0.0 + 7.6 * (1.0 - absf(absf(a) - TAU / 10.0) * 0.0) * pow(absf(a) / (TAU / 10.0), 1.4): P(x, y, up(GOLD, 0.35) if d.length() < 7 else GOLD)
	R(12, 24, 7, 6, STEEL); for y in [25, 27, 29]: R(12, y, 7, 1, dn(STEEL, 0.4)); L(12, 18, 14, 13, Color("#c86a1e")); L(14, 13, 16, 18, Color("#c86a1e")); L(16, 18, 18, 13, Color("#c86a1e"))
func t_paint() -> void: # boya tabancası, akan renkler
	slab(12, 7, 43, 18, Color("#f7eeda"), Color("#7a3aa8"), 1)
	var cs := [Color("#e0483a"), Color("#f2b83a"), Color("#58b848"), Color("#36a8d8"), Color("#b04ac8")]
	for x in range(14, 53): var c: Color = cs[(x / 8) % 5] if x < 32 or x >= 40 else cs[(x - 32) / 2]; R(x, 25, 1, 3 + [1, 4, 5, 2, 0, 0, 3, 1][x % 8], c)
	R(5, 9, 17, 6, STEEL); R(5, 9, 17, 1, up(STEEL, 0.7)); R(22, 10, 3, 3, GOLD); R(6, 15, 5, 13, Color("#4b525c")); R(6, 15, 1, 13, Color("#8a93a0")); R(12, 16, 2, 5, STEEL); R(11, 2, 8, 7, Color("#b04ac8")); R(11, 2, 8, 2, up(STEEL, 0.4)); R(12, 4, 2, 5, up(Color("#b04ac8"), 0.4))
	for q in [[26, 9], [28, 11], [27, 13], [30, 8], [30, 14], [29, 10]]: P(q[0], q[1], Color("#b04ac8"))
func t_body() -> void: # geniş kasa araba, krom kenar
	slab(6, 6, 49, 21, Color("#34303c"), STEEL, 2); R(8, 22, 45, 1, Color("#ff8a3a"))
	var c := Color("#ff8a3a"); R(1, 17, 28, 9, c); R(6, 11, 17, 7, c); R(7, 12, 7, 5, Color("#a8dcf2")); R(16, 12, 6, 5, Color("#a8dcf2")); R(1, 17, 28, 1, up(c, 0.5)); R(0, 24, 30, 2, DARK)
	for x in [7, 23]: E(x, 24, 5.4, 5, dn(c, 0.2)); E(x, 25, 4.4, 4.4, DARK); E(x, 25, 2.2, 2.2, STEEL)
	R(0, 8, 3, 2, DARK); R(1, 10, 1, 7, DARK); R(28, 18, 2, 3, CR)
func t_neon() -> void: # hoparlör ve ekolayzer
	slab(8, 6, 47, 21, Color("#1c1524"), Color("#ff3cc8"), 3); R(10, 8, 43, 17, Color("#1c1524"))
	R(4, 1, 21, 31, DARK); R(5, 2, 19, 1, Color("#6a6478")); E(14, 9, 4.6, 4.6, Color("#36f5ff")); E(14, 9, 3.4, 3.4, Color("#17141e")); E(14, 9, 1.4, 1.4, STEEL); E(14, 22, 8, 8, Color("#ff3cc8")); E(14, 22, 6.8, 6.8, Color("#17141e")); E(14, 22, 4.6, 4.6, Color("#3a3444")); E(14, 22, 2, 2, STEEL)
	for q in [[43, 5], [45, 9], [47, 13], [49, 7], [51, 10]]: R(q[0], 24 - q[1], 1, q[1], Color("#36f5ff")); P(q[0], 24 - q[1], Color.WHITE)
func t_turbo() -> void: # turbo salyangozu ve alev
	slab(10, 7, 45, 20, Color("#211a24"), Color("#ff4b3e"), 1); R(12, 9, 41, 16, Color("#211a24"))
	E(14, 17, 12.4, 12.4, STEEL); E(14, 17, 10.8, 10.8, dn(STEEL, 0.25)); R(14, 3, 14, 8, STEEL); R(14, 3, 14, 1, up(STEEL, 0.6)); R(26, 2, 3, 10, dn(STEEL, 0.2)); E(14, 17, 7.4, 7.4, DARK)
	for a in range(8): var v := Vector2.RIGHT.rotated(a * PI / 4 + 0.2); L(14, 17, 14 + roundi(v.x * 6), 17 + roundi(v.y * 6), up(STEEL, 0.3))
	E(14, 17, 2, 2, GOLD); E(10, 9, 4, 1.6, up(STEEL, 0.6))
	for x in range(41, 55): var h: int = [3, 5, 8, 6, 4, 7, 11, 8, 5, 9, 13, 9, 6, 4][x - 41]; R(x, 25 - h, 1, h, Color("#ff7a2e")); R(x, 25 - h / 2, 1, h / 2, GOLD)
func t_fuel() -> void: # pompa ve hortum
	slab(12, 7, 43, 20, Color("#c8302a"), Color("#f7f4ea"), 2); R(14, 21, 39, 2, GOLD); R(14, 23, 39, 2, Color("#2f6aa8"))
	var c := Color("#e8e2d2"); R(4, 2, 16, 28, c); R(4, 2, 16, 4, Color("#c8302a")); R(5, 6, 2, 24, Color.WHITE); R(17, 6, 3, 24, dn(c, 0.2)); R(7, 8, 10, 7, DARK); R(8, 9, 8, 2, Color("#7be07b")); R(8, 12, 5, 1, GOLD); E(12, 21, 3, 3.6, Color("#c8302a")); P(12, 17, Color("#c8302a")); P(12, 16, Color("#c8302a")); R(2, 30, 20, 2, DARK)
	L(20, 10, 25, 13, DARK); L(25, 13, 25, 24, DARK); L(26, 13, 26, 24, DARK); L(25, 24, 22, 26, DARK); R(21, 7, 5, 3, STEEL)
func t_scrap() -> void: # jant kapağı, eski plaka parçaları, zincir
	chains([18, 34, 50]); slab(10, 7, 45, 20, Color("#a5683a"), Color("#6b4a33")); rust(12, 9, 41, 16, 0.3, 5)
	R(42, 5, 11, 6, Color("#f0ead8")); R(42, 5, 2, 6, Color("#2f6aa8")); R(45, 7, 6, 1, DARK); R(40, 22, 13, 6, Color("#c79a2e")); R(42, 24, 8, 1, DARK)
	E(13, 17, 11.6, 11.6, STEEL); E(13, 17, 9.8, 9.8, dn(STEEL, 0.2)); for a in range(6): var v := Vector2.RIGHT.rotated(a * PI / 3) * 6.4; E(13 + v.x, 17 + v.y, 1.8, 1.8, DARK)
	E(13, 17, 3, 3, up(STEEL, 0.4)); E(9, 10, 4, 1.8, up(STEEL, 0.6)); rust(4, 20, 18, 8, 0.25, 9)

# --- Oyuncunun açabildiği işletmeler ----------------------------------------------
func t_wash() -> void: # köpük ve sünger
	slab(10, 7, 45, 19, Color("#2a9ac8"), Color("#e6f8ff"), 3)
	for q in [[5, 26, 4], [12, 28, 4], [20, 28, 3.4], [26, 27, 2.6], [36, 27, 2], [44, 27, 3], [51, 26, 3.4], [50, 8, 2.4], [22, 6, 2.6], [4, 9, 2.4]]: E(q[0], q[1], q[2], q[2], Color("#f4fcff")); P(int(q[0]) - 1, int(q[1]) - 1, Color("#a8e4f8"))
	R(5, 11, 18, 13, GOLD); R(5, 11, 18, 2, up(GOLD, 0.5)); R(5, 20, 18, 4, Color("#58b848")); for q in [[8, 14], [13, 16], [18, 14], [10, 18], [20, 17]]: R(q[0], q[1], 2, 2, Color("#d99a2a"))
func t_battery() -> void: # akü ve kıvılcım
	slab(12, 7, 43, 20, Color("#e0b02a"), DARK, 1); for x in range(14, 53): for y in [9, 24]: P(x, y, DARK if (x / 4) % 2 == 0 else Color("#e0b02a"))
	R(3, 10, 23, 19, Color("#33404e")); R(3, 10, 23, 3, Color("#c8302a")); R(4, 13, 2, 15, up(Color("#33404e"), 0.25)); R(6, 6, 5, 4, STEEL); R(18, 6, 5, 4, STEEL); R(7, 17, 5, 1, CR); R(18, 17, 5, 1, CR); R(20, 15, 1, 5, CR)
	L(11, 5, 14, 1, Color("#7df9ff")); L(14, 1, 15, 4, Color("#7df9ff")); L(15, 4, 18, 1, Color("#7df9ff"))
func t_toast() -> void: # tost ve eriyen kaşar
	slab(12, 7, 43, 20, Color("#8a4a24"), GOLD, 3)
	var c := Color("#e0a050"); R(3, 6, 22, 20, dn(c, 0.35)); E(8, 7, 6, 5, dn(c, 0.35)); E(20, 7, 6, 5, dn(c, 0.35)); R(5, 7, 18, 17, c); E(9, 7, 4.6, 3.6, c); E(19, 7, 4.6, 3.6, c); for k in range(3): L(7, 12 + k * 4, 20, 9 + k * 4, dn(c, 0.3))
	for x in range(3, 25): R(x, 24, 1, 3 + [0, 1, 4, 5, 2, 0, 1, 3][x % 8], Color("#ffd24d"))
	R(3, 23, 22, 2, Color("#c8483a"))
func t_kiosk() -> void: # gazoz şişesi ve gazete
	slab(12, 7, 43, 20, Color("#c8302a"), Color("#f7f4ea"), 1); for x in range(14, 53): R(x, 3, 1, 4, Color("#c8302a") if (x / 4) % 2 == 0 else CR)
	R(2, 12, 15, 18, Color("#f0ead8")); R(4, 14, 11, 2, DARK); for y in [18, 20, 22, 24, 26]: R(4, y, 5, 1, STEEL); R(10, 18, 5, 6, Color("#8d95a1"))
	var c := Color("#58a848"); R(20, 10, 8, 20, c); R(22, 3, 4, 7, c); R(21, 2, 6, 2, GOLD); R(21, 11, 2, 18, up(c, 0.5)); R(20, 16, 8, 7, CR); R(22, 18, 4, 3, Color("#c8302a"))
func t_vinyl() -> void: # folyo rulosu, kalkan köşe
	slab(12, 7, 43, 20, Color("#1c1a2a"), Color("#36f5ff"), 1); R(14, 9, 39, 16, Color("#1c1a2a"))
	var c := Color("#ff4fb0"); R(8, 6, 17, 22, c); R(8, 6, 17, 2, up(c, 0.5)); for y in range(8, 28): P(24 - (y % 3), y, up(c, 0.25)); E(8, 17, 6, 11.5, dn(c, 0.15)); E(8, 17, 4.6, 9.4, c); E(8, 17, 2.6, 5.6, Color("#d9b98a")); E(8, 17, 1.4, 3.6, DARK)
	for k in range(9): R(54 - k, 26 - (8 - k), 1, 9 - k, Color("#e6f8ff")); L(46, 26, 54, 18, Color("#36f5ff"))
func t_gallery() -> void: # podyumda araba, flamalar
	slab(12, 8, 43, 19, Color("#20507e"), GOLD, 2)
	for x in range(12, 55): P(x, 4 + (1 if x % 8 in [2, 3, 4, 5] else 0), STEEL); if x % 8 in [2, 3, 4]: R(x, 6, 1, 4 - absi(x % 8 - 3) * 2, [Color("#e0483a"), GOLD, Color("#58b848")][(x / 8) % 3])
	E(14, 28, 14, 3, dn(GOLD, 0.3)); E(14, 27, 13, 2.4, GOLD)
	var c := Color("#e0483a"); R(2, 17, 25, 7, c); R(7, 11, 14, 7, c); R(8, 12, 6, 5, Color("#a8dcf2")); R(15, 12, 5, 5, Color("#a8dcf2")); R(2, 17, 25, 1, up(c, 0.5)); for x in [7, 21]: E(x, 24, 3.6, 3.6, DARK); E(x, 24, 1.6, 1.6, STEEL)
