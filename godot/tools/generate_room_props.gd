extends "res://tools/pixel_kit.gd"
## İç mekan eşyaları (i_*.png). Duvara asılanlar "w_" ile başlar: i_w_window gibi.
## Çalıştır: godot --headless --path . -s tools/generate_room_props.gd

const WOOD := Color("#a3683a")
const WALNUT := Color("#6f4228")
const STEEL := Color("#7a828e")
const DARK := Color("#33323a")
const CREAM := Color("#f2e6cc")
const GOODS := ["#d0452f", "#e6b83c", "#3f86c4", "#5a9a48", "#f2e6cc", "#c86a2e", "#8a4fa0", "#58b6a8"]

func _init() -> void:
	render_all("i_", ["kilim", "rug_round"])
	print("ODA ESYALARI TAMAM"); quit()

# --- Yardımcılar -------------------------------------------------------------
func g(i: int, s: int = 0) -> Color: return Color(GOODS[int(hsh(i, s, 77) * GOODS.size()) % GOODS.size()])
func legs(x: int, y: int, w: int, h: int, c: Color) -> void:
	for k in [x, x + w - 3]: R(k, y, 3, h, c); R(k, y, 1, h, up(c, 0.2)); R(k + 2, y, 1, h, dn(c, 0.3))
## Raf: arkalıklı dolap, her gözde ürün. kind: kutu, kavanoz, şişe, kitap, parça
func shelf(x: int, y: int, w: int, h: int, rows: int, c: Color, kinds: Array, s: int = 1) -> void:
	R(x, y, w, h, dn(c, 0.55)); R(x, y, w, 2, up(c, 0.30)); R(x, y, 2, h, up(c, 0.10)); R(x + w - 2, y, 2, h, dn(c, 0.22))
	var rh: int = (h - 3) / rows
	for r in range(rows):
		var yb: int = y + 2 + rh * (r + 1) - 2
		goods(x + 3, yb, w - 6, rh - 3, str(kinds[r % kinds.size()]), s * 10 + r)
		R(x + 1, yb, w - 2, 2, c); R(x + 1, yb, w - 2, 1, up(c, 0.34))
	R(x, y + h - 2, w, 2, dn(c, 0.35))
func goods(x: int, yb: int, w: int, h: int, kind: String, s: int) -> void:
	var k: int = x; var i := 0
	while k < x + w - 1:
		i += 1; var c := g(i, s)
		match kind:
			"box":
				var bw: int = mini(4 + int(hsh(i, s, 1) * 5), x + w - k); var bh: int = clampi(int(h * (0.6 + hsh(i, s, 2) * 0.4)), 3, h)
				R(k, yb - bh, bw, bh, c); R(k, yb - bh, bw, 1, up(c, 0.4)); R(k + bw - 1, yb - bh, 1, bh, dn(c, 0.25)); if bw > 4 and bh > 4: R(k + 1, yb - bh / 2 - 1, bw - 3, 2, CREAM)
				k += bw + int(hsh(i, s, 3) * 1.6)
			"can":
				R(k, yb - 5, 3, 5, c); R(k, yb - 5, 3, 1, Color("#dfe3e6")); R(k + 2, yb - 4, 1, 4, dn(c, 0.3)); R(k, yb - 3, 2, 1, CREAM); k += 4
			"bottle":
				R(k, yb - 5, 3, 5, c); R(k + 1, yb - mini(h, 8), 1, 4, up(c, 0.3)); P(k + 1, yb - mini(h, 8), Color("#f2e6cc")); R(k + 2, yb - 5, 1, 5, dn(c, 0.3)); P(k, yb - 4, up(c, 0.6)); k += 4
			"book":
				var bh: int = clampi(int(h * (0.72 + hsh(i, s, 2) * 0.28)), 4, h)
				if hsh(i, s, 5) < 0.12: k += 2; continue
				R(k, yb - bh, 2, bh, c); P(k, yb - bh + 2, up(c, 0.6)); P(k + 1, yb - 2, dn(c, 0.3)); k += 2
			"part":
				var t: int = int(hsh(i, s, 4) * 4)
				if t == 0: E(k + 3, yb - 4, 3.4, 3.4, STEEL); E(k + 3, yb - 4, 1.6, 1.6, DARK); P(k + 1, yb - 6, up(STEEL, 0.6)); k += 8
				elif t == 1: R(k, yb - 4, 6, 4, Color("#b98a4a")); R(k, yb - 4, 6, 1, up(Color("#b98a4a"), 0.4)); R(k + 2, yb - 3, 2, 1, CREAM); k += 7
				elif t == 2: R(k, yb - 6, 4, 6, c); R(k, yb - 6, 4, 1, up(c, 0.4)); R(k, yb - 4, 4, 2, CREAM); k += 5
				else: R(k, yb - 3, 7, 2, STEEL); R(k, yb - 3, 7, 1, up(STEEL, 0.4)); R(k + 1, yb - 5, 2, 2, STEEL); R(k + 5, yb - 5, 1, 2, STEEL); k += 8
			"shoe":
				R(k, yb - 2, 7, 2, dn(c, 0.55)); R(k, yb - 4, 6, 2, c); R(k, yb - 6, 3, 2, c); R(k, yb - 6, 3, 1, up(c, 0.4)); R(k + 3, yb - 4, 2, 1, CREAM); k += 9
			"cloth":
				var cw: int = mini(9, x + w - k)
				for q in range(3): R(k, yb - 2 - q * 2, cw, 2, g(i * 3 + q, s)); R(k, yb - 2 - q * 2, cw, 1, up(g(i * 3 + q, s), 0.3))
				k += cw + 2
			_: return # boş raf
func cushion(x: int, y: int, w: int, h: int, c: Color) -> void:
	R(x, y, w, h, c); R(x + 1, y, w - 2, 1, up(c, 0.35)); R(x, y + 1, 1, h - 2, up(c, 0.2)); R(x, y + h - 1, w, 1, dn(c, 0.35)); R(x + w - 1, y + 1, 1, h - 1, dn(c, 0.25))
func _register(x: int, y: int) -> void:
	R(x, y + 3, 13, 6, Color("#4a4f5a")); R(x, y + 3, 13, 1, Color("#8a919e")); R(x + 2, y, 9, 4, Color("#2b2f38")); R(x + 3, y + 1, 7, 2, Color("#7df0a8"))
	for k in range(4): P(x + 2 + k * 2, y + 5, CREAM); P(x + 2 + k * 2, y + 7, Color("#e6b83c"))
	R(x + 10, y + 5, 2, 3, Color("#d0452f"))
## Tezgah: üstü açık renk, önü kaplamalı
func counter(x: int, y: int, w: int, top: int, front: int, body: Color, slab: Color) -> void:
	R(x, y, w, top, slab); R(x, y, w, 1, up(slab, 0.5)); R(x, y + top - 1, w, 1, dn(slab, 0.18)); R(x, y + top, w, 1, dn(body, 0.6))
	R(x + 1, y + top + 1, w - 2, front, body); R(x + 1, y + top + 1, w - 2, 2, dn(body, 0.28))
	var n: int = maxi(1, w / 16)
	for k in range(n):
		var px: int = x + 3 + k * (w - 4) / n; var pw: int = (w - 4) / n - 3
		R(px, y + top + 4, pw, front - 7, dn(body, 0.14)); R(px, y + top + 4, pw, 1, dn(body, 0.36)); R(px, y + top + front - 4, pw, 1, up(body, 0.26)); R(px + pw - 1, y + top + 4, 1, front - 7, up(body, 0.16))
	R(x + 1, y + top + front - 1, w - 2, 2, dn(body, 0.5))
func _plant(cx: int, y: int, w: int, h: int, s: int, cols: Array) -> void:
	for i in range(26):
		var a: float = -PI * (0.06 + 0.88 * hsh(i, 1, s)); var l: float = h * (0.55 + 0.45 * hsh(i, 2, s))
		var ex: float = cx + cos(a) * w * 0.5 * (0.5 + 0.5 * hsh(i, 3, s)); var ey: float = y + sin(a) * l
		var c := Color(cols[i % cols.size()]); L(cx, y, int(ex), int(ey), c); R(int(ex) - 1, int(ey), 3, 2, up(c, 0.12)); P(int(ex), int(ey) - 1, up(c, 0.3))
func lamp_shade(cx: int, y: int, c: Color) -> void:
	for k in range(9): R(cx - 3 - k / 2, y + k, 7 + (k / 2) * 2, 1, up(c, 0.35) if k < 2 else c)
	R(cx - 7, y + 8, 15, 1, Color("#fff0b8"))

# --- Duvar ------------------------------------------------------------------
func _window(night: bool, curtain: Color) -> void:
	new_im(34, 26)
	var sky := Color("#16203f") if night else Color("#8fd0ee"); var fr := Color("#e9dcc0")
	R(3, 2, 28, 21, fr); R(3, 2, 28, 1, up(fr, 0.5)); R(5, 4, 24, 16, sky)
	if night: for k in range(7): P(7 + int(hsh(k, 1) * 20), 5 + int(hsh(k, 2) * 9), Color("#fff3c4")); E(22, 8, 2.4, 2.4, Color("#f6eec4")); E(23, 7, 2.0, 2.0, sky)
	else: R(5, 4, 24, 4, Color("#74bfe6")); E(12, 9, 4, 1.8, Color("#ffffff")); E(16, 8, 3, 2, Color("#ffffff")); E(24, 11, 3, 1.4, Color("#e8f6fc"))
	E(9, 21, 7, 5, Color("#26433c") if night else Color("#5a9a48")); E(23, 22, 9, 5.4, Color("#1d3630") if night else Color("#76b558")); R(3, 20, 28, 6, Color(0, 0, 0, 0))
	for y in range(20, 26): for x in range(34): im.set_pixel(x, y, Color(0, 0, 0, 0))
	R(16, 4, 2, 16, fr); R(5, 11, 24, 1, fr); R(1, 20, 32, 3, up(fr, 0.2)); R(1, 22, 32, 1, dn(fr, 0.3))
	for sx in [4, 24]:
		for k in range(6): R(sx + k, 3, 1, 15 - (absi(k - (0 if sx == 4 else 5)) / 2) * 2, curtain if k % 2 == 0 else dn(curtain, 0.2))
	R(1, 1, 32, 2, Color("#8a5a35")); R(1, 1, 32, 1, Color("#c08a55"))
func s_w_window() -> void:
	_window(false, Color("#d8604a"))
func s_w_window_night() -> void:
	_window(true, Color("#b34a3a"))
func _winshop(night: bool) -> void:
	new_im(44, 24); var fr := Color("#4a525e")
	R(2, 2, 40, 19, fr); R(2, 2, 40, 1, up(fr, 0.5))
	for r in range(2):
		for k in range(4):
			var c := Color("#1a2647") if night else Color("#a9d8ea"); if hsh(k, r, 5) > 0.7: c = up(c, 0.12)
			R(4 + k * 9, 4 + r * 8, 8, 7, c)
			if not night: L(5 + k * 9, 9 + r * 8, 9 + k * 9, 5 + r * 8, Color(1, 1, 1, 0.55)); P(6 + k * 9, 10 + r * 8, Color(1, 1, 1, 0.4))
	R(1, 20, 42, 2, Color("#8a919e"))
func s_w_winshop() -> void:
	_winshop(false)
func s_w_winshop_night() -> void:
	_winshop(true)
func s_w_pegboard() -> void:
	new_im(48, 24); var c := Color("#c79a5e"); R(1, 1, 46, 21, WALNUT); R(2, 2, 44, 19, c)
	for y in range(4, 20, 3): for x in range(4, 45, 3): P(x, y, dn(c, 0.3))
	for k in range(4): R(5 + k * 4, 5, 1, 9 - k, STEEL); R(4 + k * 4, 4, 3, 2, up(STEEL, 0.4)); R(4 + k * 4, 13 - k, 3, 2, up(STEEL, 0.2))
	R(23, 5, 2, 8, Color("#d0452f")); R(23, 13, 2, 5, STEEL); R(27, 5, 2, 7, Color("#e6b83c")); R(27, 12, 2, 4, STEEL)
	R(32, 5, 7, 3, DARK); R(35, 8, 2, 10, WOOD); L(41, 5, 44, 9, STEEL); L(44, 5, 41, 9, STEEL); L(41, 9, 40, 17, Color("#3f86c4")); L(44, 9, 45, 17, Color("#3f86c4"))
	E(8, 18, 2, 2, STEEL); E(14, 18, 1.6, 1.6, STEEL); P(8, 18, c)
func s_w_poster_race() -> void:
	new_im(22, 25); R(2, 2, 17, 20, Color("#1c1a34")); R(2, 2, 17, 7, Color("#c2356e")); R(2, 6, 17, 4, Color("#f08a3c")); E(10, 8, 4, 3.4, Color("#ffe08a")); R(2, 10, 17, 1, Color("#5a2f8a"))
	for k in range(5): L(10, 11, 2 + k * 4, 20, Color("#5a3f9a"))
	R(6, 13, 9, 4, Color("#e8402e")); R(8, 11, 5, 2, Color("#7fd0ea")); R(6, 17, 2, 2, OUT); R(13, 17, 2, 2, OUT); P(6, 14, Color("#fff3c4")); P(14, 14, Color("#fff3c4")); R(3, 20, 15, 1, CREAM)
func s_w_poster_car() -> void:
	new_im(28, 20); R(2, 2, 23, 15, CREAM); R(3, 3, 21, 10, Color("#6fb5d8")); R(3, 10, 21, 3, Color("#8a7f74")); R(6, 8, 15, 3, Color("#d8d3c6")); R(9, 6, 8, 2, Color("#3a4a5a")); E(9, 11, 1.8, 1.8, OUT); E(18, 11, 1.8, 1.8, OUT); R(5, 14, 17, 1, Color("#b3341d"))
func s_w_calendar() -> void:
	new_im(16, 18); R(2, 2, 11, 13, CREAM); R(2, 2, 11, 4, Color("#c8402f")); for k in range(12): P(4 + (k % 4) * 2, 8 + (k / 4) * 2, Color("#8a7f74")); R(8, 10, 2, 1, Color("#c8402f")); P(7, 1, STEEL)
func s_w_clock() -> void:
	new_im(16, 16); E(7, 7, 5.6, 5.6, WALNUT); E(7, 7, 4.4, 4.4, Color("#fbf3dc")); L(7, 7, 7, 4, OUT); L(7, 7, 9, 8, OUT); for q in [[7, 3], [11, 7], [7, 11], [3, 7]]: P(q[0], q[1], Color("#8a6a3a"))
func s_w_frame() -> void:
	# dededen kalma aile fotoğrafı
	new_im(20, 18); R(2, 2, 15, 13, Color("#c89a3c")); R(2, 2, 15, 1, Color("#f0d080")); R(4, 4, 11, 9, Color("#d8c39a")); R(4, 10, 11, 3, Color("#a08a62")); E(7, 7, 1.6, 1.8, Color("#8a6a4a")); R(5, 9, 5, 4, Color("#5a4a3a")); E(12, 8, 1.4, 1.6, Color("#a07a54")); R(10, 10, 4, 3, Color("#7a6248"))
func s_w_landscape() -> void:
	new_im(28, 20); R(2, 2, 23, 15, WALNUT); R(2, 2, 23, 1, up(WALNUT, 0.4)); R(4, 4, 19, 11, Color("#f0c890")); E(17, 7, 2, 2, Color("#fff0b0")); for k in range(19): var h: int = 3 + int(3.0 * absf(sin(k * 0.33 + 0.6))); R(4 + k, 15 - h - 2, 1, h, Color("#8a6a9a")); R(4 + k, 13 - int(1.5 * absf(sin(k * 0.6))), 1, 2 + int(1.5 * absf(sin(k * 0.6))), Color("#5a9a48"))
func s_w_cert() -> void:
	new_im(18, 15); R(2, 2, 13, 10, Color("#c89a3c")); R(3, 3, 11, 8, Color("#fbf3dc")); R(5, 4, 7, 1, Color("#3a4a6a")); R(5, 6, 7, 1, Color("#b0a890")); R(5, 8, 4, 1, Color("#b0a890")); R(11, 8, 2, 2, Color("#c8402f"))
func s_w_extinguisher() -> void:
	new_im(12, 20); R(3, 6, 6, 11, Color("#d0342a")); R(3, 6, 1, 11, Color("#f07a62")); R(8, 7, 1, 10, Color("#8f2018")); R(4, 3, 4, 3, DARK); R(7, 4, 3, 1, STEEL); L(9, 5, 9, 11, DARK); R(4, 10, 4, 3, CREAM)
func s_w_prices() -> void:
	new_im(52, 28); R(2, 2, 47, 23, WALNUT); R(2, 2, 47, 1, up(WALNUT, 0.4)); R(4, 4, 43, 19, Color("#26352f")); text_c("FİYATLAR", 25, 6, Color("#ffe08a"), 40)
	for k in range(3): R(7, 14 + k * 3, 18 + (k * 5) % 7, 1, Color("#cfd8cc")); R(36, 14 + k * 3, 8, 1, Color("#ffe08a"))
func s_w_menu() -> void:
	new_im(70, 28); R(2, 2, 65, 23, WOOD); R(2, 2, 65, 1, up(WOOD, 0.4)); R(4, 4, 61, 19, Color("#2b2f33")); text_c("GÜNÜN MENÜSÜ", 34, 6, Color("#ffffff"), 60)
	for k in range(3): R(7, 14 + k * 3, 20 + (k * 7) % 9, 1, Color("#cfd8cc")); R(54, 14 + k * 3, 8, 1, Color("#ffe08a"))
	E(43, 17, 3.4, 2.4, Color("#e6b83c")); E(43, 16.4, 2.4, 1.4, Color("#c8402f"))
func s_w_mirror() -> void:
	new_im(24, 27); E(11, 12, 9, 11, Color("#c89a3c")); E(11, 12, 7.4, 9.4, Color("#a9d8e4")); L(7, 15, 14, 7, Color("#e8f8fb")); L(8, 17, 16, 8, Color("#d3eef4")); P(11, 1, Color("#f0d080"))
func s_w_shelf() -> void:
	# erzak rafı
	new_im(48, 24)
	for r in range(2): goods(3, 9 + r * 11, 41, 7, ["can", "bottle"][r], 5 + r); R(2, 9 + r * 11, 43, 2, WOOD); R(2, 9 + r * 11, 43, 1, up(WOOD, 0.35)); R(6, 11 + r * 11, 2, 1, dn(WOOD, 0.4)); R(38, 11 + r * 11, 2, 1, dn(WOOD, 0.4))
func s_w_oils() -> void:
	new_im(56, 26); var rows := [["#d0452f", "#e6b83c"], ["#3f86c4", "#33323a"]]
	for r in range(2):
		for k in range(8):
			var c := Color(rows[r][(k / 2) % 2]); var x: int = 4 + k * 6; var y: int = 2 + r * 12
			R(x, y + 2, 5, 7, c); R(x + 1, y, 2, 2, CREAM); R(x, y + 4, 5, 3, up(c, 0.6)); P(x + 2, y + 5, c); R(x + 4, y + 2, 1, 7, dn(c, 0.3))
		R(2, 11 + r * 12, 51, 2, STEEL); R(2, 11 + r * 12, 51, 1, up(STEEL, 0.4))
func s_w_belts() -> void:
	new_im(48, 25); R(2, 2, 43, 2, STEEL); R(2, 2, 43, 1, up(STEEL, 0.4))
	for k in range(6):
		var x: int = 7 + k * 6; for a in range(28): P(roundi(x + cos(a * TAU / 28) * 2.4), roundi(11 + (k % 3) + sin(a * TAU / 28) * (7 + k % 3)), DARK if k % 2 == 0 else Color("#4a4a55")); P(x, 4, CREAM)
func s_w_tires() -> void:
	new_im(56, 25); R(2, 19, 51, 3, STEEL); R(2, 19, 51, 1, up(STEEL, 0.4))
	for k in range(4): wheel(9 + k * 12, 11, 7.6, [Color("#c9ced6"), Color("#e6b83c"), Color("#d8d8dc"), Color("#c86a4a")][k])
func s_w_bumpers() -> void:
	new_im(58, 26)
	for q in [["#d0452f", 2], ["#f2e6cc", 10], ["#3f86c4", 18]]:
		var c := Color(q[0]); var y: int = q[1]; R(3, y, 50, 5, c); R(3, y, 50, 1, up(c, 0.45)); R(5, y + 5, 46, 1, dn(c, 0.35)); R(18, y + 2, 20, 2, OUT); R(6, y + 2, 5, 2, Color("#fff0b8")); R(45, y + 2, 5, 2, Color("#fff0b8"))
func s_w_hoods() -> void:
	new_im(56, 27)
	for k in range(3):
		var c := Color(["#33323a", "#d0452f", "#dfe3e6"][k]); var x: int = 3 + k * 17
		for y in range(21): var i: int = (20 - y) / 7; R(x + i, 3 + y, 15 - i * 2, 1, c)
		R(x + 3, 3, 9, 1, up(c, 0.4)); R(x + 5, 9, 2, 8, dn(c, 0.4)); R(x + 9, 9, 2, 8, dn(c, 0.4)); if k == 0: for y in range(4, 22, 2): for xx in range(x + 3, x + 12, 2): P(xx + (y / 2) % 2, y, Color("#4d4c57"))
func s_w_cans() -> void:
	# boya kutuları
	new_im(56, 26)
	for r in range(2):
		for k in range(7):
			var c := Color(["#d0452f", "#e6b83c", "#58c06a", "#2f8fd0", "#b45ad0", "#f08a3c", "#f0f0f0"][(k + r * 3) % 7]); var x: int = 4 + k * 7; var y: int = 3 + r * 12
			R(x, y, 6, 8, Color("#c9ced6")); R(x, y + 2, 6, 4, c); R(x, y, 6, 1, Color("#ffffff")); R(x + 5, y, 1, 8, Color("#8a919e")); if hsh(k, r) > 0.5: R(x + 1, y + 6, 1, 2, c)
		R(2, 11 + r * 12, 51, 2, STEEL); R(2, 11 + r * 12, 51, 1, up(STEEL, 0.4))
func s_w_chips() -> void:
	# renk kartelası
	new_im(46, 27); R(2, 2, 41, 22, Color("#f4f4f6")); for r in range(3): for k in range(7): R(4 + k * 5 + (k / 4) * 2, 4 + r * 6, 4, 5, Color.from_hsv(k / 7.0, 0.35 + r * 0.25, 0.95 - r * 0.18))
func s_w_vinyl() -> void:
	new_im(44, 18); R(2, 2, 39, 13, Color("#201830")); R(2, 2, 39, 1, Color("#ff42e2")); R(2, 14, 39, 1, Color("#ff42e2")); R(2, 2, 1, 13, Color("#ff42e2")); R(40, 2, 1, 13, Color("#ff42e2")); text_c("VİNİL", 21, 7, Color("#7df9ff"), 34)
func s_w_booth() -> void:
	new_im(58, 18); R(2, 2, 53, 13, Color("#1f4a6e")); R(3, 3, 51, 11, Color("#f4f4f6")); R(4, 4, 49, 9, Color("#1f4a6e")); text_c("FIRIN BOYA", 28, 6, Color("#ffffff"), 46)
func s_w_dyno() -> void:
	new_im(58, 18); R(2, 2, 53, 13, Color("#e6b83c")); for k in range(0, 53, 6): R(2 + k, 2, 3, 2, OUT); R(2 + k, 13, 3, 2, OUT); text_c("ŞASİ DYNO", 28, 6, OUT, 48)
func s_w_eq() -> void:
	# ekolayzırlı ses paneli (çubukları oyun çizer)
	new_im(54, 24); R(2, 2, 49, 19, Color("#121018")); R(2, 2, 49, 1, Color("#5a4a8a")); R(4, 4, 45, 15, Color("#1c1830"))
func s_w_tvs() -> void:
	new_im(66, 27)
	for q in [[2, 2, 26, 18, "#3f86c4"], [31, 4, 18, 13, "#58c06a"], [51, 5, 12, 10, "#e6b83c"]]:
		var c := Color(q[4]); R(q[0], q[1], q[2], q[3], Color("#22222a")); R(q[0] + 1, q[1] + 1, q[2] - 2, q[3] - 3, c); R(q[0] + 1, q[1] + 1, q[2] - 2, (q[3] - 3) / 2, up(c, 0.4)); L(q[0] + 2, q[1] + q[3] - 4, q[0] + 7, q[1] + 2, Color(1, 1, 1, 0.5)); R(q[0] + q[2] / 2 - 3, q[1] + q[3], 6, 2, STEEL)
func s_w_fabric() -> void:
	# askıda kumaşlar
	new_im(50, 26); R(2, 3, 45, 2, Color("#c89a3c"))
	for k in range(7):
		var c := g(k, 21); var x: int = 4 + k * 6; R(x, 5, 5, 14 + (k * 3) % 5, c); R(x, 5, 1, 14, up(c, 0.35)); R(x + 3, 6, 1, 13, dn(c, 0.2))
		for y in range(8, 18, 4): P(x + 2, y, up(c, 0.6))
func s_w_guitar() -> void:
	new_im(16, 27); E(7, 18, 5, 5.6, Color("#b3522a")); E(7, 12, 3.6, 3.6, Color("#b3522a")); E(6, 16, 3, 3, Color("#d8803c")); E(7, 15, 1.6, 1.6, OUT); R(6, 2, 2, 12, WALNUT); R(5, 1, 4, 3, Color("#4a2e1a")); R(5, 20, 4, 1, OUT); R(7, 4, 1, 16, CREAM)
func s_w_hubcaps() -> void:
	new_im(41, 25); for k in range(4): var cx: int = 7 + k * 9; var cy: int = 7 + (k % 2) * 9; var c := up(STEEL, 0.15 + 0.1 * (k % 3)); E(cx, cy, 5.4, 5.4, c); E(cx, cy, 3.4, 3.4, dn(c, 0.3)); E(cx, cy, 1.4, 1.4, up(c, 0.5)); P(cx - 3, cy - 3, Color("#ffffff"))
func s_w_plates() -> void:
	# eski plakalar
	new_im(48, 24)
	for q in [[3, 3, "38 KV 94"], [6, 14, "34 TF 88"]]:
		R(q[0], q[1], 38, 8, Color("#f4f0e4")); R(q[0], q[1], 4, 8, Color("#2f5aa8")); R(q[0] + 6, q[1] + 2, 28, 4, Color("#f4f0e4"))
		for k in range(7): R(q[0] + 7 + k * 4, q[1] + 2, 1 + (k * 5) % 3, 4, OUT)

# Lig kupaları: her lig kazanıldıkça raf dolar
func _cup(cx: int, yb: int, h: int, c: Color) -> void:
	R(cx - 3, yb - 2, 7, 2, WALNUT); R(cx - 1, yb - 5, 3, 3, dn(c, 0.25))
	R(cx - 3, yb - h, 7, h - 6, c); R(cx - 2, yb - 6, 5, 1, dn(c, 0.15)); R(cx - 3, yb - h, 7, 1, up(c, 0.6)); R(cx - 2, yb - h + 1, 1, h - 8, up(c, 0.6)); R(cx + 3, yb - h + 1, 1, h - 7, dn(c, 0.3))
	R(cx - 5, yb - h + 1, 2, 1, c); R(cx - 5, yb - h + 1, 1, 3, c); R(cx + 4, yb - h + 1, 2, 1, c); R(cx + 5, yb - h + 1, 1, 3, c)
func _cups(n: int) -> void:
	new_im(46, 25); R(2, 19, 41, 3, WOOD); R(2, 19, 41, 1, up(WOOD, 0.4)); R(5, 22, 2, 2, dn(WOOD, 0.4)); R(38, 22, 2, 2, dn(WOOD, 0.4))
	for q in [[1, 9, 12, "#c9743a"], [2, 35, 14, "#c3cedb"], [3, 22, 17, "#f2b83a"]]:
		if n >= q[0]: _cup(q[1], 19, q[2], Color(q[3]))
func s_w_cups1() -> void: _cups(1)
func s_w_cups2() -> void: _cups(2)
func s_w_cups3() -> void: _cups(3)
## Pist kupaları: damalı pano üstünde kurdeleli madalyalar
func _track_cups(n: int) -> void:
	new_im(46, 27); R(1, 1, 43, 24, dn(WOOD, 0.35)); R(2, 2, 41, 22, Color("#2a2832"))
	for x in range(41): for y in [2, 3, 22, 23]: P(2 + x, y, Color("#f4f0e6") if (x / 2 + y) % 2 == 0 else Color("#17181d"))
	for q in [[1, 9, "#58b0e0"], [2, 22, "#f0a030"], [3, 35, "#e0463a"]]:
		if n < q[0]: E(q[1], 13, 4, 4, Color("#3d3a46")); continue
		var c := Color(q[2]); R(q[1] - 4, 15, 3, 6, c); R(q[1] + 2, 15, 3, 6, dn(c, 0.2)); E(q[1], 11, 5, 5, Color("#f2b83a")); E(q[1], 11, 3.6, 3.6, Color("#ffe08a")); E(q[1], 11, 2.6, 2.6, c); P(q[1] - 2, 8, Color("#fff6d8"))
func s_w_track1() -> void: _track_cups(1)
func s_w_track2() -> void: _track_cups(2)
func s_w_track3() -> void: _track_cups(3)
## Pist ligi plaketleri: dört yuvalı ahşap pano; kazanılan ligin plaketi üstüne takılır
func s_w_motor() -> void:
	new_im(28, 27); R(1, 1, 25, 24, dn(WOOD, 0.35)); R(2, 2, 23, 22, WOOD); R(2, 2, 23, 1, up(WOOD, 0.4))
	for x in [3, 14]: for y in [3, 14]: R(x, y, 10, 9, dn(WOOD, 0.45)); P(x + 4, y + 4, up(WOOD, 0.2))
func _plaque(c: Color) -> void: new_im(10, 9); R(0, 0, 10, 9, Color("#f2b83a")); R(0, 0, 10, 1, Color("#ffe08a")); R(1, 1, 8, 7, c)
func s_w_motor_rally() -> void: _plaque(Color("#c9743a")); R(2, 4, 6, 2, Color("#f4f0e6")); R(3, 2, 4, 2, Color("#f4f0e6")); R(2, 6, 2, 1, OUT); R(6, 6, 2, 1, OUT)
func s_w_motor_kart() -> void: _plaque(Color("#2f7bbd")); R(2, 4, 6, 1, Color("#f4f0e6")); R(4, 2, 2, 2, Color("#e0463a")); R(2, 5, 2, 2, OUT); R(6, 5, 2, 2, OUT)
func s_w_motor_drag() -> void: _plaque(Color("#2a2832")); for k in [3, 6]: P(k, 2, Color("#ffffff")); P(k, 3, Color("#ffc83a")); P(k, 4, Color("#ffc83a")); P(k, 5, Color("#3eff6b"))
func s_w_motor_prodrag() -> void: _plaque(Color("#8a5ac2")); E(3.4, 4.6, 2, 2, OUT); R(3, 3, 5, 1, Color("#f4f0e6")); R(7, 5, 1, 1, OUT)

# --- Ev ----------------------------------------------------------------------
func s_bed() -> void:
	new_im(38, 50); var q := Color("#b8443a")
	R(2, 2, 33, 13, WALNUT); R(2, 2, 33, 2, up(WALNUT, 0.4)); for k in [7, 15, 23]: R(k, 6, 6, 7, dn(WALNUT, 0.2)); R(k, 6, 6, 1, dn(WALNUT, 0.45))
	R(3, 13, 31, 32, Color("#f4ecd8")); cushion(6, 13, 11, 7, Color("#ffffff")); cushion(20, 13, 11, 7, Color("#ffffff"))
	R(3, 22, 31, 21, q); R(3, 22, 31, 3, Color("#f4ecd8")); R(3, 25, 31, 1, dn(q, 0.3))
	for y in range(27, 43):
		for x in range(3, 34):
			if (x + y) % 8 == 0 or (x - y + 80) % 8 == 0: P(x, y, up(q, 0.28))
			elif (x + y) % 8 == 4 and (x - y + 80) % 8 == 4: P(x, y, Color("#e6b83c"))
	R(3, 43, 31, 4, dn(q, 0.28)); R(2, 45, 3, 3, WALNUT); R(32, 45, 3, 3, WALNUT); R(33, 14, 1, 30, Color(0.1, 0.05, 0.1, 0.25))
func _sofa(w: int, c: Color, seats: int) -> void:
	new_im(w, 28); R(4, 2, w - 9, 12, c); R(4, 2, w - 9, 2, up(c, 0.35)); R(4, 12, w - 9, 2, dn(c, 0.35))
	var sw: int = (w - 14) / seats
	for k in range(seats): cushion(7 + k * sw, 4, sw - 1, 9, up(c, 0.08)); cushion(7 + k * sw, 13, sw - 1, 7, up(c, 0.2))
	R(5, 20, w - 11, 4, dn(c, 0.25)); cushion(2, 8, 6, 15, c); cushion(w - 9, 8, 6, 15, c); R(4, 24, 3, 2, WALNUT); R(w - 9, 24, 3, 2, WALNUT)
func s_sofa() -> void:
	_sofa(46, Color("#5f86a0"), 2); cushion(9, 6, 6, 6, Color("#e6b83c"))
func s_sofalux() -> void:
	_sofa(62, Color("#7a3a4a"), 3); cushion(10, 6, 6, 6, Color("#e6b83c")); cushion(45, 6, 6, 6, Color("#f2e6cc")); R(4, 1, 53, 1, Color("#c89a3c"))
func s_armchair() -> void:
	_sofa(28, Color("#5a7a4a"), 1)
func s_waitsofa() -> void:
	_sofa(46, Color("#8a2f2a"), 2)
func s_tv() -> void:
	new_im(32, 32); box(2, 18, 27, 3, 9, WALNUT); R(5, 23, 9, 4, dn(WALNUT, 0.3)); R(17, 23, 9, 4, dn(WALNUT, 0.3)); P(12, 25, Color("#e6b83c")); P(19, 25, Color("#e6b83c"))
	R(5, 6, 21, 14, Color("#5c4232")); R(5, 6, 21, 1, up(Color("#5c4232"), 0.4)); R(7, 8, 13, 10, Color("#1d2a33")); R(8, 9, 11, 8, Color("#4f8a9a")); R(8, 9, 11, 3, Color("#8fc8d0")); R(22, 9, 2, 2, Color("#e6b83c")); R(22, 13, 2, 2, STEEL); L(14, 6, 9, 1, STEEL); L(15, 6, 21, 1, STEEL)
func s_bigtv() -> void:
	new_im(46, 34); box(2, 22, 41, 3, 8, Color("#3a3440")); R(4, 27, 37, 3, Color("#26222c")); R(20, 19, 6, 4, DARK); R(4, 2, 37, 18, Color("#1a1a20")); R(5, 3, 35, 15, Color("#2f6aa8")); R(5, 3, 35, 5, Color("#5aa6e0")); R(5, 13, 35, 5, Color("#4a4a55")); R(14, 10, 14, 4, Color("#e8402e")); R(17, 8, 8, 2, Color("#cfe8f4")); E(17, 14, 1.8, 1.8, OUT); E(25, 14, 1.8, 1.8, OUT); L(6, 16, 12, 4, Color(1, 1, 1, 0.35)); P(39, 19, Color("#58ff8a"))
func s_kilim() -> void:
	new_im(74, 48); var c := Color("#a8322c"); var n := Color("#27375a"); var y2 := Color("#e6b85a")
	for y in range(3, 45): for x in [0, 1, 72, 73]: if y % 2 == 0: P(x, y, Color("#e9dcc0"))
	R(2, 2, 70, 44, n); R(4, 4, 66, 40, y2); R(5, 5, 64, 38, c)
	for y in range(5, 43):
		for x in range(5, 69):
			var dx: int = absi((x - 5) % 22 - 11); var dy: int = absi(y - 24); var m: int = dx + dy
			if m <= 3: P(x, y, y2)
			elif m <= 6: P(x, y, n)
			elif m <= 8: P(x, y, Color("#e9dcc0"))
			elif m == 11: P(x, y, y2)
			elif (y < 11 or y > 37) and (x / 3 + (y / 3)) % 2 == 0: P(x, y, n if (y == 5 or y == 42 or x % 6 < 3) else y2)
	for y in range(2, 46, 2): R(2, y, 70, 1, Color(0.1, 0.03, 0.05, 0.10))
func s_rug_round() -> void:
	new_im(66, 40)
	for q in [[32, 19, "#5c2a3e"], [30, 17.4, "#e9c9b0"], [28, 16, "#a8506a"], [18, 10, "#e9c9b0"], [16.4, 8.8, "#8a3a54"], [6, 3.4, "#e6b85a"]]: E(32.5, 19.5, q[0], q[1], Color(q[2]))
	for a in range(16): R(roundi(32.5 + cos(a * TAU / 16) * 23) - 1, roundi(19.5 + sin(a * TAU / 16) * 13), 2, 2, Color("#e6b85a"))
func s_kitchen() -> void:
	new_im(58, 40); var c := Color("#6f9a86")
	counter(2, 14, 53, 8, 15, c, Color("#e6ddca")); for k in range(3): P(17 + k * 17, 29, Color("#f0d080"))
	R(6, 15, 14, 6, Color("#2b2d33")); for q in [[9, 17], [16, 17], [9, 20], [16, 20]]: E(q[0], q[1], 1.8, 1.2, Color("#6e7480")); P(q[0], q[1], Color("#e8743a"))
	R(8, 10, 8, 6, Color("#c8402f")); R(8, 10, 8, 1, Color("#f08a6a")); R(7, 12, 1, 1, OUT); R(16, 12, 2, 1, OUT); R(10, 8, 4, 2, Color("#e9dcc0"))
	R(26, 15, 13, 6, Color("#aeb6c0")); R(28, 16, 9, 4, Color("#76808c")); R(32, 10, 1, 6, STEEL); R(32, 10, 4, 1, STEEL); R(36, 10, 1, 3, STEEL)
	R(44, 13, 8, 5, Color("#c79a5e")); E(48, 13, 3, 2.4, Color("#e8c078")); R(42, 8, 2, 8, Color("#58a06a"))
func s_fridge() -> void:
	new_im(24, 40); var c := Color("#e8ecee"); R(3, 2, 17, 5, up(c, 0.5)); R(3, 7, 17, 29, c); R(3, 7, 2, 29, Color("#ffffff")); R(18, 7, 2, 29, Color("#b4bdc4")); R(3, 17, 17, 1, Color("#8a949e")); R(16, 10, 1, 5, STEEL); R(16, 20, 1, 8, STEEL); R(3, 34, 17, 2, Color("#9aa4ac"))
	R(7, 20, 4, 4, Color("#e6b83c")); R(8, 26, 3, 3, Color("#d0452f")); R(6, 10, 3, 3, Color("#58a06a"))
func s_oven() -> void:
	new_im(26, 30); box(2, 5, 21, 6, 17, Color("#dfe3e6")); for q in [[7, 7], [16, 7]]: E(q[0], q[1], 3.2, 1.6, Color("#3a3d45")); R(5, 15, 15, 8, Color("#26282e")); R(6, 16, 13, 6, Color("#c8622a")); R(6, 19, 13, 3, Color("#f0a03c")); R(5, 14, 15, 1, STEEL)
	for k in range(4): P(6 + k * 4, 12, DARK)
func s_toaster() -> void:
	new_im(16, 13); R(2, 4, 11, 7, Color("#c9ced6")); R(2, 4, 11, 1, Color("#ffffff")); R(11, 5, 2, 6, Color("#8a919e")); R(4, 1, 3, 4, Color("#e0b070")); R(8, 1, 3, 4, Color("#e0b070")); R(4, 1, 3, 1, Color("#b87a3a")); R(8, 1, 3, 1, Color("#b87a3a")); P(4, 8, Color("#d0452f"))
func s_espresso() -> void:
	new_im(15, 18); R(2, 2, 11, 14, Color("#3a3d45")); R(2, 2, 11, 3, Color("#d0452f")); R(2, 2, 11, 1, Color("#f07a62")); R(4, 7, 7, 6, Color("#1c1d22")); R(6, 6, 3, 2, STEEL); R(6, 10, 3, 3, CREAM); P(7, 9, Color("#8a5a35")); R(2, 14, 11, 2, STEEL)
func s_bookshelf() -> void:
	new_im(34, 40); shelf(2, 2, 29, 35, 4, WALNUT, ["book"], 3); R(20, 5, 6, 5, dn(WALNUT, 0.55)); E(23, 8, 2, 2, Color("#e6b83c"))
func s_aquarium() -> void:
	new_im(40, 34); box(2, 20, 35, 2, 10, WALNUT); R(3, 3, 33, 18, DARK); R(4, 5, 31, 15, Color("#2a86b8")); R(4, 5, 31, 4, Color("#6cc4e0")); R(4, 17, 31, 3, Color("#d8b878"))
	for k in range(4): L(8 + k * 8, 17, 7 + k * 8 + k % 3, 10, Color("#4fae5a")); L(9 + k * 8, 17, 10 + k * 8, 12, Color("#7fce6a"))
	for q in [[12, 9, "#ff8a3c"], [22, 13, "#ffe04a"], [28, 8, "#ff5a7a"], [17, 15, "#f0f4ff"]]: R(q[0], q[1], 4, 2, Color(q[2])); P(q[0] - 1, q[1], Color(q[2])); P(q[0] - 1, q[1] + 1, Color(q[2])); P(q[0] + 3, q[1], OUT)
	for k in range(5): P(31, 7 + k * 2, Color("#d7f3f6")); R(3, 2, 33, 2, Color("#4a4a55"))
func _table(w: int, h: int, cloth: Color, check: bool) -> void:
	new_im(w, h)
	for q in [[w / 2 - 14, 3], [w / 2 + 5, 3]]: R(q[0], q[1], 9, 9, WOOD); R(q[0], q[1], 9, 1, up(WOOD, 0.4)); R(q[0] + 2, q[1] + 3, 5, 5, dn(WOOD, 0.4)) # arka sandalyeler
	R(3, 10, w - 7, h - 21, cloth); R(3, 10, w - 7, 1, up(cloth, 0.5))
	if check:
		for y in range(10, h - 11):
			for x in range(3, w - 4):
				var n: int = int((x / 3) % 2 == 0) + int((y / 3) % 2 == 0)
				if n > 0: P(x, y, Color("#c8402f") if n == 2 else Color("#e89a86"))
	R(3, h - 11, w - 7, 3, dn(cloth, 0.3)); legs(5, h - 8, w - 11, 5, WALNUT)
	for q in [[w / 2 - 14, h - 11], [w / 2 + 5, h - 11]]: R(q[0], q[1], 9, 3, up(WOOD, 0.3)); R(q[0], q[1] + 3, 9, 3, WOOD); R(q[0] + 1, q[1] + 6, 1, 3, WALNUT); R(q[0] + 7, q[1] + 6, 1, 3, WALNUT)
func s_dining() -> void:
	_table(48, 36, Color("#b98350"), false); E(23, 16, 6, 3, Color("#7a4a2a")); for q in [[20, 14, "#d0452f"], [24, 14, "#e6b83c"], [22, 16, "#5a9a48"]]: R(q[0], q[1], 4, 3, Color(q[2])); E(9, 16, 2.6, 1.8, CREAM); E(38, 17, 2.6, 1.8, CREAM)
func s_table_check() -> void:
	_table(44, 36, Color("#fbf3dc"), true); E(13, 17, 4, 2.4, Color("#ffffff")); E(13, 17, 2.6, 1.4, Color("#c86a2e")); E(29, 17, 4, 2.4, Color("#ffffff")); E(29, 17, 2.6, 1.4, Color("#5a9a48")); R(20, 11, 2, 4, Color("#d0452f")); R(23, 11, 2, 4, Color("#ffffff"))
func s_plant() -> void:
	new_im(24, 32); R(7, 20, 10, 9, Color("#c26a3e")); R(6, 19, 12, 3, up(Color("#c26a3e"), 0.25)); R(15, 22, 2, 7, dn(Color("#c26a3e"), 0.3)); _plant(11, 20, 20, 17, 3, ["#3f7a3a", "#5a9a48", "#4c8a42"])
func s_ficus() -> void:
	new_im(28, 44); R(8, 32, 11, 9, Color("#e6ddca")); R(7, 31, 13, 2, Color("#ffffff")); R(17, 33, 2, 8, Color("#b0a890")); R(13, 18, 1, 13, WALNUT); for i in range(70): R(4 + int(hsh(i, 1, 6) * 18), 3 + int(hsh(i, 2, 6) * 20), 3, 2, Color(["#3f7a3a", "#5a9a48", "#76b558"][int(hsh(i, 3, 6) * 3)]))
func s_floorlamp() -> void:
	new_im(20, 44); R(9, 12, 1, 27, Color("#c89a3c")); E(9, 39, 5, 2, Color("#8a6a2c")); lamp_shade(9, 3, Color("#f0c878"))
func s_soba() -> void:
	# döküm soba
	new_im(26, 44); R(11, 1, 5, 20, Color("#5a5a64")); R(11, 1, 1, 20, Color("#8a8a96")); box(4, 18, 18, 4, 16, Color("#3a3840")); R(8, 25, 10, 6, OUT); R(9, 26, 8, 4, Color("#e8602a")); R(11, 27, 4, 3, Color("#ffd24d")); R(5, 38, 3, 3, DARK); R(18, 38, 3, 3, DARK); R(9, 15, 7, 4, Color("#4a86a8")); R(15, 16, 3, 1, Color("#4a86a8")); R(11, 14, 3, 1, OUT)
func s_nightstand() -> void:
	new_im(18, 28); box(2, 13, 13, 3, 9, WALNUT); R(4, 18, 9, 1, dn(WALNUT, 0.4)); P(8, 20, Color("#e6b83c")); R(8, 9, 1, 5, Color("#c89a3c")); for k in range(6): R(6 - k / 2, 3 + k, 5 + (k / 2) * 2, 1, Color("#f0c878"))

# --- Tamirhane ----------------------------------------------------------------
func s_workbench() -> void:
	new_im(52, 32); R(3, 9, 45, 7, WOOD); R(3, 9, 45, 1, up(WOOD, 0.45)); for y in [11, 14]: R(3, y, 45, 1, dn(WOOD, 0.14)); R(3, 16, 45, 3, dn(WOOD, 0.3)); legs(4, 19, 43, 10, Color("#5d6672")); R(7, 24, 37, 2, STEEL)
	R(8, 19, 14, 5, Color("#d0452f")); R(8, 19, 14, 1, up(Color("#d0452f"), 0.4)); R(13, 21, 4, 1, STEEL); R(26, 20, 9, 4, Color("#b98a4a")); R(37, 19, 6, 5, Color("#3f86c4"))
	R(6, 5, 8, 5, Color("#4a525e")); R(6, 5, 8, 1, STEEL); R(9, 3, 2, 3, STEEL); R(12, 7, 4, 1, STEEL); R(20, 11, 8, 1, STEEL); R(27, 10, 2, 3, STEEL); E(35, 11, 3, 2, STEEL); E(35, 11, 1.4, 1, DARK); R(41, 4, 1, 7, STEEL); L(41, 4, 37, 6, STEEL); R(35, 6, 4, 2, Color("#e6b83c"))
func s_partsrack() -> void:
	new_im(42, 42); shelf(2, 2, 37, 37, 4, Color("#4f6f9a"), ["part"], 4)
func s_desk() -> void:
	new_im(44, 32); counter(2, 8, 39, 8, 14, WOOD, up(WOOD, 0.25)); R(6, 10, 10, 5, Color("#ffffff")); R(7, 11, 7, 1, Color("#9aa4ac")); R(7, 13, 5, 1, Color("#9aa4ac")); R(30, 6, 4, 6, Color("#d0452f")); L(31, 3, 31, 6, Color("#3f86c4")); L(33, 2, 33, 6, Color("#e6b83c"))
func s_desklux() -> void:
	new_im(52, 34); var c := Color("#5a3222"); R(18, 1, 14, 9, Color("#26242c")); R(18, 1, 14, 1, Color("#5a5666")); counter(2, 9, 47, 8, 15, c, up(c, 0.24)); R(2, 17, 47, 1, Color("#c89a3c")); R(34, 10, 9, 5, Color("#ffffff")); R(35, 11, 6, 1, Color("#9aa4ac")); R(6, 6, 1, 6, Color("#c89a3c")); R(4, 4, 6, 3, Color("#2f7d5a")); R(4, 12, 6, 1, Color("#c89a3c"))
func s_pc() -> void:
	new_im(20, 19); R(3, 2, 14, 11, Color("#d8d3c6")); R(3, 2, 14, 1, Color("#ffffff")); R(5, 4, 10, 7, Color("#1f3350")); R(6, 5, 6, 1, Color("#7df9ff")); R(6, 7, 8, 1, Color("#58c06a")); R(6, 9, 4, 1, Color("#7df9ff")); R(8, 13, 4, 1, Color("#a8a294")); R(2, 14, 16, 3, Color("#c4bdae")); for k in range(6): P(4 + k * 2, 15, Color("#7a7468"))
func s_laptop() -> void:
	new_im(22, 18); R(4, 2, 14, 9, Color("#33363f")); R(5, 3, 12, 7, Color("#123a4a")); L(6, 8, 9, 5, Color("#7df9ff")); L(9, 5, 12, 7, Color("#7df9ff")); L(12, 7, 15, 4, Color("#ff42e2")); R(2, 11, 18, 4, Color("#5a5f6b")); R(4, 12, 13, 1, Color("#8a919e")); R(18, 14, 3, 1, Color("#e6b83c"))
func s_cabinet() -> void:
	new_im(32, 42); var c := Color("#c8402f"); R(2, 3, 27, 5, up(c, 0.25)); R(2, 8, 27, 29, c); R(2, 8, 2, 29, up(c, 0.25)); R(27, 8, 2, 29, dn(c, 0.3))
	for k in range(6): R(4, 9 + k * 4, 23, 1, dn(c, 0.42)); R(10, 11 + k * 4, 11, 1, Color("#dfe3e6"))
	R(4, 33, 23, 3, dn(c, 0.25)); E(6, 38, 2, 2, DARK); E(25, 38, 2, 2, DARK); R(6, 2, 8, 2, Color("#3f86c4")); R(17, 1, 5, 3, Color("#e6b83c"))
func s_heater() -> void:
	new_im(24, 42); var c := Color("#e8ecee"); R(2, 2, 19, 4, Color("#ffffff")); R(2, 6, 19, 32, c); R(19, 6, 2, 32, Color("#b4bdc4")); for k in range(5): R(4, 9 + k * 2, 14, 1, Color("#8a949e")); R(5, 22, 6, 3, Color("#1f3350")); R(6, 23, 3, 1, Color("#7df9ff")); P(15, 23, Color("#58ff8a")); R(4, 29, 14, 1, Color("#c4ccd2")); R(2, 36, 19, 2, Color("#9aa4ac"))
func s_coffee() -> void:
	# çay ocağı ve bekleme koltuğu
	new_im(62, 34); counter(2, 10, 24, 7, 14, Color("#8a5a35"), Color("#e6ddca")); R(6, 3, 9, 9, Color("#c9ced6")); R(6, 3, 9, 1, Color("#ffffff")); R(8, 1, 5, 3, Color("#d8dde2")); R(14, 7, 2, 1, OUT); for k in range(3): R(17 + k * 3, 11, 2, 3, Color("#b3441d")); P(17 + k * 3, 11, CREAM)
	var c := Color("#5a7a4a"); R(30, 8, 27, 10, c); R(30, 8, 27, 1, up(c, 0.4)); cushion(33, 15, 10, 6, up(c, 0.2)); cushion(44, 15, 10, 6, up(c, 0.2)); R(31, 21, 25, 5, dn(c, 0.3)); cushion(28, 13, 5, 13, c); cushion(54, 13, 5, 13, c)
func s_lift() -> void:
	# dört sütunlu lift (araç platformun üstünde durur)
	new_im(96, 66); var b := Color("#2f6aa8")
	for y in [16, 39]:
		R(8, y, 78, 10, Color("#9aa3af")); R(8, y, 78, 1, Color("#d3dae2")); R(8, y + 9, 78, 2, Color("#4a525e"))
		for x in range(10, 85, 5): R(x, y + 3, 2, 1, Color("#76808c")); R(x + 2, y + 6, 2, 1, Color("#76808c"))
	for x in [5, 83]:
		R(x, 12, 6, 42, Color("#e6b83c")); R(x, 12, 1, 42, Color("#fbe08a"))
		for y in range(14, 52, 8): R(x + 1, y, 5, 3, OUT)
	for q in [[2, 2], [84, 2], [2, 34], [84, 34]]: R(q[0], q[1], 9, 27, b); R(q[0], q[1], 9, 3, up(b, 0.4)); R(q[0], q[1] + 3, 2, 24, up(b, 0.2)); R(q[0] + 7, q[1] + 3, 2, 24, dn(b, 0.35)); R(q[0] + 4, q[1] + 5, 1, 18, dn(b, 0.5)); R(q[0] - 1, q[1] + 26, 11, 2, DARK)
func s_balancer() -> void:
	# balans makinesi: gövde, milde lastik, ekran
	new_im(28, 38); var c := Color("#c8402f")
	R(3, 18, 21, 16, c); R(3, 18, 21, 2, up(c, 0.4)); R(3, 20, 2, 14, up(c, 0.2)); R(22, 20, 2, 14, dn(c, 0.35)); R(6, 23, 7, 5, dn(c, 0.4)); R(7, 24, 5, 1, Color("#dfe3e6")); R(3, 33, 21, 2, DARK)
	R(4, 4, 2, 14, STEEL); R(2, 2, 13, 9, DARK); R(3, 3, 11, 7, Color("#1f3a30")); R(4, 5, 3, 3, Color("#58e08a")); R(9, 5, 3, 3, Color("#e6b83c"))
	E(18, 17, 7, 7.6, Color("#2b2b33")); E(18, 17, 5.4, 6, Color("#3c3c46")); E(18, 17, 4, 4.4, Color("#c9ced6")); E(18, 17, 2.4, 2.8, Color("#8a94a2")); E(18, 17, 1, 1, OUT); L(18, 13, 18, 21, up(STEEL, 0.5)); L(14, 17, 22, 17, up(STEEL, 0.5))
func s_gaswelder() -> void:
	# gazaltı kaynak: tekerlekli gövde, tüp, kablo ve maske
	new_im(32, 38); var c := Color("#e0a030")
	R(21, 6, 7, 25, Color("#4a7a52")); R(21, 6, 2, 25, up(Color("#4a7a52"), 0.35)); R(26, 6, 2, 25, dn(Color("#4a7a52"), 0.35)); R(22, 4, 5, 2, up(Color("#4a7a52"), 0.2)); R(23, 2, 3, 2, Color("#e6b83c")); R(21, 14, 7, 3, CREAM)
	R(3, 15, 18, 17, c); R(3, 15, 18, 2, up(c, 0.45)); R(3, 17, 2, 15, up(c, 0.2)); R(19, 17, 2, 15, dn(c, 0.35)); R(6, 19, 11, 5, DARK); R(7, 20, 4, 2, Color("#ff7a4a")); E(14, 21, 1.4, 1.4, CREAM)
	for k in range(3): R(6, 26 + k * 2, 11, 1, dn(c, 0.4))
	L(5, 28, 2, 31, DARK); L(2, 31, 6, 34, DARK); E(6, 33, 2.2, 2.2, DARK); E(18, 33, 2.2, 2.2, DARK); E(25, 33, 2.2, 2.2, DARK)
	R(6, 7, 10, 8, Color("#33323a")); R(6, 7, 10, 1, up(Color("#33323a"), 0.4)); R(8, 9, 6, 3, Color("#3fae7a")); R(8, 9, 6, 1, Color("#8fe6b8")); R(7, 14, 8, 1, DARK)
func s_press() -> void:
	# hidrolik pres: sarı çerçeve, piston, tabla
	new_im(30, 46); var c := Color("#e6b83c")
	R(3, 3, 24, 6, c); R(3, 3, 24, 2, up(c, 0.45)); R(3, 8, 24, 1, dn(c, 0.35))
	for x in [3, 22]: R(x, 9, 5, 31, c); R(x, 9, 1, 31, up(c, 0.4)); R(x + 4, 9, 1, 31, dn(c, 0.4)); for y in range(12, 38, 5): R(x + 2, y, 1, 2, OUT)
	R(11, 9, 8, 7, Color("#3f86c4")); R(11, 9, 2, 7, up(Color("#3f86c4"), 0.4)); R(13, 16, 4, 6, Color("#dfe3e6")); R(16, 16, 1, 6, STEEL); R(11, 22, 8, 2, STEEL)
	E(15, 27, 4.6, 2.6, Color("#9aa3af")); E(15, 26, 3, 1.5, Color("#5a626e")); R(6, 29, 18, 4, STEEL); R(6, 29, 18, 1, up(STEEL, 0.45)); R(6, 32, 18, 1, dn(STEEL, 0.4))
	R(6, 36, 18, 2, dn(c, 0.3)); R(1, 40, 28, 3, DARK); R(1, 40, 28, 1, up(DARK, 0.3)); E(25, 6, 2, 2, CREAM); P(25, 5, Color("#d0452f"))
func s_crane() -> void:
	# motor vinci: ayaklar, direk, kol, zincirde motor
	new_im(40, 42); var c := Color("#d0452f")
	L(10, 5, 34, 9, c); L(10, 6, 34, 10, c); L(10, 7, 34, 11, dn(c, 0.3)); L(10, 4, 34, 8, up(c, 0.45))
	R(7, 4, 5, 32, c); R(7, 4, 1, 32, up(c, 0.4)); R(11, 4, 1, 32, dn(c, 0.4)); L(12, 24, 21, 9, STEEL); L(13, 24, 22, 9, up(STEEL, 0.5))
	for y in range(11, 18, 2): P(32, y, Color("#dfe3e6")); P(33, y + 1, STEEL)
	R(25, 18, 14, 11, Color("#7c8592")); R(25, 18, 14, 3, Color("#b03a2c")); R(25, 18, 14, 1, up(Color("#b03a2c"), 0.5)); for k in range(3): R(27 + k * 4, 22, 2, 5, dn(STEEL, 0.4))
	R(27, 29, 10, 2, DARK); E(26, 26, 2.4, 2.4, DARK); E(26, 26, 1, 1, STEEL)
	R(3, 35, 34, 3, c); R(3, 35, 34, 1, up(c, 0.4)); R(3, 37, 34, 1, dn(c, 0.4)); for x in [5, 34]: E(x, 39, 2, 2, DARK)
func s_neoncorner() -> void:
	new_im(40, 38); R(3, 2, 33, 21, Color("#1a1626")); R(4, 3, 31, 19, Color("#241e38")); var m := Color("#ff42e2"); var c := Color("#5df4ff")
	L(8, 15, 12, 10, m); L(12, 10, 22, 10, m); L(22, 10, 26, 14, m); L(26, 14, 31, 15, m); L(8, 15, 8, 18, m); L(8, 18, 31, 18, m); L(31, 15, 31, 18, m); for x in [13, 26]: E(x, 18, 2.6, 2.6, c); E(x, 18, 1.2, 1.2, Color("#241e38")); L(7, 6, 20, 6, c); L(23, 6, 31, 6, c)
	R(9, 23, 3, 12, STEEL); R(27, 23, 3, 12, STEEL); R(6, 34, 9, 2, DARK); R(24, 34, 9, 2, DARK)
func s_gatejack() -> void:
	new_im(14, 24); for k in range(5): R(3 + k / 2, 19 - k * 3, 8 - (k / 2) * 2, 2, Color("#e6b83c") if k % 2 == 0 else STEEL); R(2, 20, 10, 2, DARK); R(5, 3, 4, 3, STEEL)

# --- Dükkanlar -----------------------------------------------------------------
func s_checkout() -> void:
	new_im(56, 34); counter(2, 11, 51, 8, 14, Color("#3f7d56"), Color("#e9dcc0")); _register(33, 3); R(6, 13, 20, 4, DARK); R(6, 13, 20, 1, STEEL); R(9, 10, 5, 5, Color("#d0452f")); R(16, 9, 3, 6, Color("#e6b83c")); R(21, 11, 4, 4, Color("#f4ecd8"))
func s_cooler() -> void:
	new_im(40, 46); var c := Color("#c9d3da"); R(2, 2, 35, 7, Color("#2f6aa8")); R(2, 2, 35, 1, Color("#7ab4e8")); for k in range(3): E(9 + k * 10, 5, 2.4, 1.6, Color("#ffffff"))
	R(2, 9, 35, 33, c)
	for sx in [4, 20]:
		R(sx, 11, 15, 27, Color("#dff4fa"))
		for r in range(4): goods(sx + 1, 17 + r * 7, 14, 5, ["bottle", "can"][r % 2], 30 + r + sx); R(sx, 17 + r * 7, 15, 1, Color("#8aa8b4"))
	L(6, 33, 14, 13, Color(1, 1, 1, 0.45)); L(22, 33, 30, 13, Color(1, 1, 1, 0.45)); R(18, 20, 1, 8, STEEL); R(20, 20, 1, 8, STEEL); R(2, 39, 35, 3, Color("#5a6672"))
func s_shelf_a() -> void:
	new_im(52, 34); shelf(2, 3, 47, 28, 3, Color("#b98350"), ["can", "box", "bottle"], 1)
func s_shelf_b() -> void:
	new_im(52, 34); shelf(2, 3, 47, 28, 3, Color("#b98350"), ["box", "bottle", "can"], 2)
func s_fruit() -> void:
	new_im(46, 28)
	for k in range(3):
		var x: int = 2 + k * 14; var c := Color(["#d0452f", "#f0a63a", "#6fa53f"][k]); R(x, 8, 13, 8, dn(WOOD, 0.4)); for i in range(14): R(x + 1 + (i % 5) * 2 + (i / 5) % 2, 7 + (i / 5) * 3, 3, 3, up(c, hsh(i, k, 5) * 0.35)); P(x + 1 + (i % 5) * 2 + (i / 5) % 2, 7 + (i / 5) * 3, up(c, 0.6))
		plank(x, 16, 13, 4, WOOD); plank(x, 21, 13, 4, WOOD); R(x + 3, 17, 7, 5, CREAM); R(x + 4, 19, 5, 1, Color("#b3341d"))
func s_icechest() -> void:
	new_im(42, 30); box(2, 6, 37, 9, 13, Color("#e8f2f6")); R(4, 7, 16, 7, Color("#7fc4dc")); R(21, 7, 16, 7, Color("#7fc4dc")); for k in range(8): R(5 + k * 4, 9 + k % 3, 3, 3, g(k, 8)); L(5, 13, 10, 7, Color(1, 1, 1, 0.6)); L(23, 13, 28, 7, Color(1, 1, 1, 0.6)); E(20, 21, 6, 4, Color("#ff7a9a")); E(20, 20, 4, 2.4, Color("#ffd0dc")); R(19, 24, 3, 2, Color("#e0b070"))
func s_benmari() -> void:
	new_im(72, 38); counter(2, 14, 67, 7, 15, Color("#a8432f"), Color("#c9ced6")); for k in range(5): var c := Color(["#c8622a", "#e6b83c", "#7a4a2a", "#f4ecd8", "#5a9a48"][k]); R(5 + k * 10, 15, 8, 5, DARK); R(6 + k * 10, 15, 6, 4, c); R(6 + k * 10, 15, 6, 1, up(c, 0.4)); P(8 + k * 10, 17, up(c, 0.5)); P(10 + k * 10, 16, dn(c, 0.3))
	R(3, 5, 52, 2, Color("#e6b83c")); for k in range(5): R(8 + k * 10, 7, 3, 1, Color("#fff0b8"))
	for x in [3, 54]: R(x, 5, 1, 10, STEEL); R(4, 8, 50, 6, Color(0.8, 0.95, 1.0, 0.30)); _register(56, 7)
func s_doner() -> void:
	new_im(28, 44); box(3, 25, 21, 4, 12, Color("#c9ced6")); R(4, 3, 4, 24, STEEL); R(5, 5, 2, 20, Color("#ff8a3c")); for k in range(0, 20, 2): P(5, 5 + k, Color("#ffd24d")); R(14, 2, 1, 25, STEEL)
	for y in range(18): var hw: int = 7 - y / 5 if y > 4 else 4 + y / 2; var c := Color("#a8562c"); R(14 - hw, 6 + y, hw * 2 + 1, 1, up(c, 0.24) if y % 4 == 0 else (dn(c, 0.2) if y % 4 == 2 else c)); P(14 - hw, 6 + y, up(c, 0.5)); R(13, 3, 3, 3, Color("#d0452f")); E(18, 26, 4, 1.4, CREAM)
func s_teastove() -> void:
	new_im(28, 40); counter(2, 17, 23, 6, 13, Color("#8a5a35"), Color("#e6ddca")); R(6, 7, 14, 12, Color("#d8a03c")); R(6, 7, 14, 1, Color("#ffe08a")); R(6, 8, 3, 11, Color("#f0c468")); R(18, 8, 2, 11, Color("#a8742a")); R(9, 2, 8, 6, Color("#f4ecd8")); R(17, 4, 3, 1, CREAM); R(12, 1, 2, 1, Color("#d0452f")); R(12, 15, 3, 1, OUT)
func s_barberchair() -> void:
	new_im(26, 38); var c := Color("#b8342c"); cushion(7, 3, 11, 5, up(c, 0.1)); cushion(5, 8, 15, 12, c); cushion(4, 19, 17, 7, up(c, 0.2)); R(2, 14, 4, 3, CREAM); R(19, 14, 4, 3, CREAM); R(3, 17, 1, 6, STEEL); R(21, 17, 1, 6, STEEL); R(10, 26, 5, 5, STEEL); R(10, 26, 1, 5, up(STEEL, 0.5)); R(5, 31, 15, 3, dn(STEEL, 0.2)); R(5, 31, 15, 1, up(STEEL, 0.5)); R(7, 27, 11, 2, up(STEEL, 0.2))
func s_barberstation() -> void:
	# ayna ve tezgah
	new_im(46, 46); R(5, 2, 34, 24, Color("#e6ddca")); R(5, 2, 34, 1, Color("#ffffff")); R(7, 4, 30, 20, Color("#a9d8e4")); L(12, 22, 24, 5, Color("#e8f8fb")); L(15, 22, 27, 5, Color("#d3eef4")); L(28, 22, 34, 13, Color("#d3eef4")); for k in range(4): P(6, 5 + k * 5, Color("#fff0b8")); P(38, 5 + k * 5, Color("#fff0b8"))
	counter(2, 26, 41, 5, 11, WALNUT, Color("#e9dcc0")); for k in range(5): R(6 + k * 4, 22, 2, 5, g(k, 14)); P(6 + k * 4, 21, CREAM); R(30, 26, 8, 3, Color("#ffffff"))
func s_barberpole() -> void:
	new_im(14, 38); for y in range(24): for x in range(6): P(4 + x, 7 + y, [Color("#f4f4f6"), Color("#d0342a"), Color("#f4f4f6"), Color("#2f5aa8")][((x + y) / 3) % 4]); R(4, 7, 1, 24, Color(1, 1, 1, 0.5)); R(3, 5, 8, 2, Color("#c89a3c")); E(6.5, 3.4, 2.6, 2.2, Color("#e6b83c")); R(3, 31, 8, 2, Color("#c89a3c")); R(5, 33, 4, 2, DARK)
func _hanger_row(x: int, y: int, w: int, s: int) -> void:
	for k in range(w / 5): var c := g(k, s); var cx: int = x + k * 5; P(cx + 2, y, STEEL); R(cx, y + 1, 5, 2, c); R(cx, y + 3, 5, 10 + (k * 2) % 4, c); R(cx, y + 1, 1, 12, up(c, 0.35)); R(cx + 4, y + 3, 1, 10, dn(c, 0.32)); P(cx + 2, y + 7, up(c, 0.5))
func s_clothesrack() -> void:
	new_im(50, 36); R(4, 5, 41, 2, Color("#c89a3c")); R(4, 5, 41, 1, Color("#f0d080")); for x in [4, 43]: R(x, 5, 2, 25, Color("#c89a3c")); R(x - 2, 30, 6, 2, dn(Color("#c89a3c"), 0.3)); _hanger_row(7, 7, 35, 41)
func _mannequin(top: Color, bot: Color, dress: bool) -> void:
	new_im(18, 42); var k := Color("#e0c4a0"); E(8, 5, 3, 3.4, k); R(7, 8, 3, 2, k); R(4, 10, 9, 10, top); R(4, 10, 9, 1, up(top, 0.4)); R(3, 11, 1, 8, top); R(13, 11, 1, 8, dn(top, 0.2)); R(11, 11, 2, 9, dn(top, 0.2))
	if dress: for y in range(12): R(4 - y / 4, 20 + y, 9 + (y / 4) * 2, 1, bot)
	else: R(4, 20, 4, 12, bot); R(9, 20, 4, 12, dn(bot, 0.12))
	R(8, 32, 1, 5, STEEL); E(8, 38, 5, 1.8, WALNUT)
func s_mannequin_a() -> void:
	_mannequin(Color("#c8342c"), Color("#33425c"), false); R(7, 11, 3, 8, CREAM)
func s_mannequin_b() -> void:
	_mannequin(Color("#2f7d8a"), Color("#2f7d8a"), true); R(4, 19, 9, 1, Color("#e6b83c"))
func s_foldtable() -> void:
	new_im(46, 28); R(2, 9, 41, 9, up(WOOD, 0.3)); R(2, 9, 41, 1, up(WOOD, 0.6)); R(2, 18, 41, 2, dn(WOOD, 0.2)); legs(4, 20, 37, 6, WALNUT); goods(5, 16, 36, 8, "cloth", 52)
func s_cabin() -> void:
	# deneme kabini
	new_im(34, 50); R(2, 2, 29, 5, WALNUT); R(2, 2, 29, 1, up(WALNUT, 0.4)); R(2, 7, 3, 38, WALNUT); R(28, 7, 3, 38, WALNUT); R(5, 7, 23, 38, Color("#4a2a3a")); for x in range(23): var c := Color("#c24a6a"); R(5 + x, 8, 1, 34 - (1 if x % 4 == 0 else 0), up(c, 0.2) if x % 4 == 1 else (dn(c, 0.25) if x % 4 == 3 else c)); R(5, 7, 23, 1, Color("#e6b83c"))
func s_standmirror() -> void:
	new_im(20, 42); R(3, 2, 13, 34, Color("#c89a3c")); R(3, 2, 13, 1, Color("#f0d080")); R(5, 4, 9, 30, Color("#a9d8e4")); L(6, 24, 12, 8, Color("#e8f8fb")); L(6, 28, 13, 11, Color("#d3eef4")); R(2, 36, 4, 3, WALNUT); R(13, 36, 4, 3, WALNUT)
func s_shoeshelf() -> void:
	new_im(50, 40); shelf(2, 2, 45, 35, 4, Color("#8a5a35"), ["shoe"], 6)
func s_bench() -> void:
	new_im(38, 20); cushion(2, 4, 33, 7, Color("#8a2f2a")); for k in range(4): P(7 + k * 7, 7, dn(Color("#8a2f2a"), 0.5)); R(2, 11, 33, 2, WALNUT); legs(4, 13, 29, 4, WALNUT)
func s_shoeboxes() -> void:
	new_im(34, 32)
	for q in [[3, 20, 0], [17, 20, 3], [5, 12, 2], [18, 12, 1], [10, 4, 5]]: var c := Color(["#c8622a", "#f4ecd8", "#3f86c4", "#d0452f", "#5a9a48", "#e6b83c"][q[2]]); R(q[0], q[1], 13, 8, c); R(q[0] - 1, q[1], 15, 3, up(c, 0.25)); R(q[0], q[1] + 3, 13, 1, dn(c, 0.35)); R(q[0] + 4, q[1] + 5, 5, 2, OUT if q[2] == 1 else CREAM)
func s_wardrobe() -> void:
	new_im(38, 48); var c := Color("#8a5230"); R(2, 2, 33, 5, up(c, 0.3)); R(2, 7, 33, 36, c); for x in [4, 19]: R(x, 9, 14, 25, dn(c, 0.12)); R(x, 9, 14, 1, dn(c, 0.4)); R(x, 33, 14, 1, up(c, 0.3)); R(x + 2, 12, 10, 19, up(c, 0.08)); R(17, 20, 1, 5, Color("#e6b83c")); R(19, 20, 1, 5, Color("#e6b83c")); R(4, 36, 29, 5, dn(c, 0.2)); P(18, 38, Color("#e6b83c")); R(3, 43, 4, 2, WALNUT); R(30, 43, 4, 2, WALNUT)
func s_rugrolls() -> void:
	new_im(34, 38)
	for k in range(4):
		var c := Color(["#a8322c", "#27477a", "#c08a3c", "#3f6f56"][k]); var x: int = 3 + k * 7; var y: int = 5 + (k * 5) % 7; R(x, y, 6, 33 - y, c); R(x, y, 1, 33 - y, up(c, 0.35)); R(x + 5, y, 1, 33 - y, dn(c, 0.35))
		for yy in range(y + 5, 31, 6): R(x + 1, yy, 4, 1, CREAM); P(x + 2, yy + 2, CREAM); E(x + 2.5, y, 2.8, 1.8, up(c, 0.2)); P(x + 2, y, dn(c, 0.6))
	R(2, 28, 29, 2, WOOD); R(2, 33, 29, 2, WOOD)
func s_washer() -> void:
	new_im(26, 32); box(2, 4, 21, 5, 21, Color("#eef2f4")); R(4, 11, 7, 3, Color("#b4bdc4")); E(17, 12, 1.6, 1.6, STEEL); P(20, 12, Color("#58ff8a")); E(12, 21, 6.6, 6.6, Color("#9aa4ac")); E(12, 21, 5, 5, Color("#2f5a7a")); E(12, 22, 4, 3, Color("#6cb8d8")); L(9, 20, 12, 17, Color("#d7f3f6"))
func s_dishtable() -> void:
	# küçük ev aletleri tezgahı
	new_im(58, 32); counter(2, 11, 53, 7, 12, Color("#7fa8bc"), Color("#ffffff")); R(6, 6, 10, 7, Color("#c9ced6")); R(6, 6, 10, 1, Color("#ffffff")); R(8, 4, 2, 3, Color("#e0b070")); R(12, 4, 2, 3, Color("#e0b070")); R(21, 3, 9, 11, Color("#3a3d45")); R(21, 3, 9, 2, Color("#d0452f")); R(24, 9, 3, 4, CREAM); R(35, 5, 5, 9, Color("#f0f4ff")); R(34, 5, 7, 2, Color("#d0452f")); R(36, 7, 3, 4, Color("#f0a03c")); E(48, 10, 4, 3.4, Color("#58b6a8")); R(46, 5, 4, 2, OUT); R(51, 9, 3, 1, Color("#58b6a8"))
func s_partscounter() -> void:
	new_im(64, 36); counter(2, 13, 59, 8, 14, Color("#4f6f9a"), Color("#c79a5e")); _register(42, 5); R(7, 14, 9, 5, Color("#ffffff")); R(8, 15, 6, 1, Color("#9aa4ac")); R(8, 17, 4, 1, Color("#9aa4ac")); E(24, 15, 4, 2.8, STEEL); E(24, 15, 1.8, 1.2, DARK); R(31, 12, 7, 6, Color("#e6b83c")); R(31, 12, 7, 1, up(Color("#e6b83c"), 0.5)); R(32, 15, 5, 1, OUT)
func s_batteries() -> void:
	new_im(36, 30)
	for q in [[3, 17, "#33323a"], [18, 17, "#2f5aa8"], [10, 7, "#d0342a"]]: var c := Color(q[2]); R(q[0], q[1], 14, 9, c); R(q[0], q[1], 14, 2, up(c, 0.35)); R(q[0] + 2, q[1] - 1, 3, 2, Color("#d0452f")); R(q[0] + 9, q[1] - 1, 3, 2, STEEL); R(q[0] + 3, q[1] + 4, 8, 3, CREAM); P(q[0] + 5, q[1] + 5, Color("#d0452f")); R(q[0] + 13, q[1] + 2, 1, 7, dn(c, 0.4))
func s_exhausts() -> void:
	# ayaklı susturucu askısı
	new_im(40, 38); for x in [4, 33]: R(x, 4, 2, 29, Color("#4f6f9a")); R(x - 2, 32, 6, 2, DARK); R(4, 4, 31, 2, Color("#4f6f9a"))
	for k in range(4): var y: int = 9 + k * 6; R(6, y + 1, 27, 1, up(STEEL, 0.3)); R(6, y + 2, 27, 1, dn(STEEL, 0.2)); R(12 + (k * 5) % 9, y, 11, 4, up(STEEL, 0.15)); R(12 + (k * 5) % 9, y, 11, 1, up(STEEL, 0.55)); R(12 + (k * 5) % 9, y + 3, 11, 1, dn(STEEL, 0.4))

# --- Modifiye ------------------------------------------------------------------
func s_paintcart() -> void:
	new_im(34, 36); box(3, 14, 27, 6, 11, Color("#4a525e")); R(5, 22, 23, 2, dn(STEEL, 0.4)); for k in range(4): var c := Color(["#d0452f", "#2f8fd0", "#e6b83c", "#58c06a"][k]); R(5 + k * 6, 10, 5, 7, Color("#c9ced6")); R(5 + k * 6, 12, 5, 3, c); R(5 + k * 6, 10, 5, 1, c); L(27, 13, 31, 5, STEEL); R(28, 3, 5, 3, Color("#c9ced6")); R(29, 1, 3, 2, Color("#d0452f")); E(7, 32, 2.4, 2.4, DARK); E(25, 32, 2.4, 2.4, DARK)
func s_plotter() -> void:
	new_im(52, 34); R(4, 6, 43, 4, Color("#f4f4f6")); R(3, 10, 45, 8, Color("#4a4660")); R(3, 10, 45, 1, Color("#8a84a8")); R(6, 12, 34, 4, Color("#201e2c")); R(41, 12, 5, 3, Color("#7df9ff")); for x in range(26): R(9 + x, 16, 1, 10 + (x * 7) % 3, Color.from_hsv(x / 26.0, 0.7, 0.95))
	for k in range(4): L(11 + k * 6, 26, 15 + k * 6, 18, Color(1, 1, 1, 0.5)); legs(5, 18, 41, 12, STEEL); R(18, 10, 5, 3, Color("#ff42e2"))
func s_vinylrolls() -> void:
	new_im(34, 42); R(3, 2, 27, 36, Color("#4a4660")); R(3, 2, 27, 1, Color("#8a84a8")); for r in range(5): for k in range(3): var c := Color.from_hsv(fmod(r * 0.21 + k * 0.33, 1.0), 0.72, 0.92); E(8 + k * 8, 7 + r * 7, 3.4, 3, c); E(8 + k * 8, 7 + r * 7, 1.2, 1, Color("#201e2c")); P(6 + k * 8, 5 + r * 7, up(c, 0.6))
func s_spoilers() -> void:
	new_im(48, 40); for x in [5, 39]: R(x, 3, 3, 32, STEEL); R(x - 2, 34, 7, 2, DARK)
	for k in range(3): var c := Color(["#33323a", "#d0452f", "#f2e6cc"][k]); var y: int = 5 + k * 10; R(2, y, 43, 3, c); R(2, y, 43, 1, up(c, 0.5)); R(2, y - 1, 2, 6, dn(c, 0.2)); R(43, y - 1, 2, 6, dn(c, 0.2)); R(13, y + 3, 2, 4, dn(c, 0.3)); R(32, y + 3, 2, 4, dn(c, 0.3))
func s_welder() -> void:
	new_im(30, 36); box(3, 12, 20, 5, 13, Color("#c8402f")); R(6, 19, 6, 4, OUT); R(7, 20, 4, 2, Color("#7df0a8")); E(17, 21, 2, 2, CREAM); R(6, 26, 13, 1, OUT); E(7, 31, 2.4, 2.4, DARK); E(18, 31, 2.4, 2.4, DARK); L(22, 20, 26, 27, DARK); L(26, 27, 25, 32, DARK); R(24, 8, 4, 18, Color("#3f7d56")); R(24, 8, 1, 18, up(Color("#3f7d56"), 0.4)); R(25, 5, 2, 3, STEEL); R(6, 6, 11, 7, DARK); R(8, 8, 7, 3, Color("#58c06a"))
func s_djbooth() -> void:
	new_im(60, 36); counter(2, 12, 55, 8, 14, Color("#2a2440"), Color("#3a3358")); R(2, 20, 55, 1, Color("#ff42e2")); R(3, 32, 53, 1, Color("#5df4ff")); for cx in [13, 45]: E(cx, 15, 6.4, 3.6, Color("#121018")); E(cx, 15, 4, 2.2, Color("#3a3a44")); E(cx, 15, 1.4, 0.9, Color("#ff42e2")); R(23, 12, 13, 7, Color("#121018"))
	for k in range(4): R(25 + k * 3, 13, 1, 5, STEEL); R(24 + k * 3, 14 + k % 3, 3, 1, Color("#5df4ff")); L(29, 11, 29, 4, STEEL); R(27, 2, 5, 3, DARK)
	for k in range(6): R(7 + k * 8, 26, 5, 2, Color("#5df4ff") if k % 2 == 0 else Color("#ff42e2"))
func s_neontubes() -> void:
	# sergi standında neon tüpler
	new_im(36, 42); R(2, 2, 31, 33, Color("#1a1626")); R(2, 2, 31, 1, Color("#5a4a8a")); for k in range(5): var c := Color(["#5df4ff", "#ff42e2", "#58ff8a", "#ffb03c", "#9a6aff"][k]); R(6 + k * 5, 6, 3, 24, Color(c, 0.35)); R(7 + k * 5, 6, 1, 24, up(c, 0.5)); R(6 + k * 5, 5, 3, 2, STEEL); R(6 + k * 5, 30, 3, 2, STEEL); R(6, 35, 3, 4, STEEL); R(26, 35, 3, 4, STEEL)
func s_subs() -> void:
	new_im(40, 38); R(2, 3, 35, 31, Color("#26222c")); R(2, 3, 35, 2, Color("#4a4458")); for q in [[11, 14], [28, 14]]: E(q[0], q[1], 7.4, 7.4, Color("#5df4ff")); E(q[0], q[1], 6.4, 6.4, Color("#15131a")); E(q[0], q[1], 3.6, 3.6, Color("#4a4a55")); E(q[0], q[1], 1.4, 1.4, up(STEEL, 0.4)); R(6, 25, 27, 6, Color("#121018")); R(8, 27, 10, 1, Color("#ff42e2")); R(21, 27, 10, 1, Color("#5df4ff"))
func s_dynopc() -> void:
	new_im(30, 40); box(3, 20, 23, 4, 11, Color("#4a525e")); E(6, 36, 2, 2, DARK); E(22, 36, 2, 2, DARK); R(4, 4, 21, 15, DARK); R(5, 5, 19, 12, Color("#10202c")); L(6, 15, 12, 10, Color("#7df9ff")); L(12, 10, 17, 7, Color("#7df9ff")); L(17, 7, 22, 9, Color("#7df9ff")); L(6, 14, 14, 11, Color("#f08a3c")); L(14, 11, 22, 13, Color("#f08a3c")); R(12, 19, 5, 2, STEEL); R(7, 21, 13, 2, CREAM)
func s_turboshelf() -> void:
	new_im(46, 42); var c := Color("#5a5f6b"); R(2, 2, 41, 36, dn(c, 0.55)); R(2, 2, 41, 2, up(c, 0.4)); R(2, 2, 2, 36, c); R(41, 2, 2, 36, dn(c, 0.3))
	for r in range(3):
		var y: int = 13 + r * 11; R(3, y, 39, 2, c); R(3, y, 39, 1, up(c, 0.4))
		for k in range(3): var x: int = 10 + k * 12; var m := up(STEEL, 0.3) if (k + r) % 3 != 0 else Color("#c86a3a"); E(x, y - 5, 4.4, 4.4, m); E(x, y - 5, 2.6, 2.6, DARK); E(x, y - 5, 1.2, 1.2, up(m, 0.4)); R(x + 3, y - 9, 4, 3, m); R(x + 3, y - 9, 4, 1, up(m, 0.4))
func s_nos() -> void:
	new_im(34, 38); R(2, 30, 29, 4, DARK); for k in range(3): var c := Color("#2f8fd0"); var x: int = 4 + k * 9; R(x, 9, 7, 22, c); R(x + 1, 7, 5, 2, c); R(x + 1, 9, 1, 22, up(c, 0.5)); R(x + 6, 9, 1, 22, dn(c, 0.35)); R(x + 2, 4, 3, 3, Color("#c89a3c")); R(x + 1, 15, 5, 8, CREAM); R(x + 2, 17, 3, 1, Color("#d0342a")); R(x + 2, 20, 3, 1, Color("#d0342a")); R(2, 24, 29, 1, STEEL)
func s_enginestand() -> void:
	new_im(38, 38); R(8, 30, 22, 2, Color("#c8402f")); R(17, 20, 4, 11, Color("#c8402f")); E(7, 33, 2, 2, DARK); E(30, 33, 2, 2, DARK); R(7, 10, 24, 12, STEEL); R(7, 10, 24, 1, up(STEEL, 0.4)); R(9, 5, 20, 5, Color("#d0452f")); R(9, 5, 20, 1, up(Color("#d0452f"), 0.5)); for k in range(4): R(11 + k * 5, 7, 2, 1, CREAM); R(10 + k * 5, 14, 3, 6, dn(STEEL, 0.35)); E(4, 14, 3, 3, Color("#c86a3a")); E(4, 14, 1.4, 1.4, DARK); E(33, 16, 3, 3, DARK); L(33, 13, 28, 8, DARK)

# --- Hurdacı --------------------------------------------------------------------
func s_junkcounter() -> void:
	new_im(58, 36); counter(2, 12, 53, 8, 15, Color("#7a6248"), Color("#a88a5e")); rust(4, 21, 49, 12, 0.25, 4); R(7, 6, 12, 9, Color("#8a919e")); R(9, 3, 8, 4, Color("#c9ced6")); E(13, 5, 2.4, 2, CREAM); L(13, 5, 14, 4, Color("#d0342a")); R(6, 14, 14, 2, DARK); R(26, 9, 12, 6, Color("#5c4232")); R(28, 10, 5, 4, Color("#c79a5e")); R(35, 10, 2, 2, Color("#e6b83c")); L(37, 9, 40, 2, STEEL); E(47, 15, 3.4, 2.4, STEEL); E(47, 15, 1.4, 1, DARK)
func s_junkpile() -> void:
	new_im(52, 34)
	for i in range(46):
		var y: int = 8 + int(hsh(i, 2, 9) * 20); var hw: int = 5 + (y - 6) * 4 / 5; var x: int = 25 + int((hsh(i, 1, 9) - 0.5) * 2.0 * hw)
		var c: Color = [STEEL, Color("#8a4a2a"), Color("#5c5a62"), Color("#3f6f96"), Color("#a33a2e")][i % 5]
		if i % 4 == 0: E(x, y, 3.4, 3, c); E(x, y, 1.6, 1.3, DARK)
		else: R(x - 3, y - 1, 7, 4, c); R(x - 3, y - 1, 7, 1, up(c, 0.35)); R(x + 3, y, 1, 3, dn(c, 0.35))
	E(24, 30, 21, 2.4, dn(Color("#8a4a2a"), 0.35))
func s_radiators() -> void:
	new_im(38, 34)
	for k in range(3):
		var x: int = 3 + k * 9; var y: int = 9 - k * 3; R(x, y, 14, 20 + k * 3, dn(STEEL, 0.15 * (2 - k))); R(x, y, 14, 2, up(STEEL, 0.4))
		for yy in range(y + 3, 28, 2): R(x + 1, yy, 12, 1, dn(STEEL, 0.4)); R(x, 27, 14, 2, dn(STEEL, 0.5))
func s_crt() -> void:
	new_im(20, 18); R(2, 4, 15, 11, Color("#8a7f70")); R(4, 6, 8, 7, Color("#26343a")); R(5, 7, 6, 2, Color("#4a6a72")); P(14, 7, Color("#e6b83c")); P(14, 10, DARK); L(8, 4, 5, 1, STEEL)

func s_cargo() -> void: # kargo kutusu
	new_im(26, 25)
	box(2, 4, 21, 6, 13, Color("#c08a4e")); R(11, 4, 3, 19, Color("#e8d0a0")); R(5, 14, 5, 4, CREAM); R(6, 15, 3, 1, Color("#8a7f74")); P(18, 18, Color("#b3341d")); R(17, 15, 3, 2, Color("#b3341d"))

# --- Eve alınan yeni eşyalar ---------------------------------------------------
func s_coffeetable() -> void:
	new_im(38, 24); R(2, 4, 33, 9, WOOD); R(2, 4, 33, 1, up(WOOD, 0.45)); R(2, 12, 33, 3, dn(WOOD, 0.35)); for y in [7, 10]: R(3, y, 31, 1, dn(WOOD, 0.12))
	legs(3, 15, 31, 6, WALNUT); R(6, 18, 25, 1, dn(WALNUT, 0.2)); R(6, 6, 9, 5, Color("#d0452f")); R(6, 6, 9, 1, up(Color("#d0452f"), 0.4)); R(8, 8, 5, 1, CREAM); R(7, 5, 9, 1, Color("#3f86c4"))
	E(24, 8, 3.6, 2.2, Color("#ffffff")); E(24, 8, 2.2, 1.2, Color("#b3441d")); R(29, 5, 3, 4, Color("#5a9a48")); P(30, 3, Color("#ff8ab0")); P(29, 4, Color("#ffd24d")); P(31, 4, Color("#ff8ab0"))
func s_stereo() -> void: # müzik seti ve iki kule hoparlör
	new_im(52, 36); box(15, 17, 21, 3, 13, WALNUT); R(17, 22, 17, 1, dn(WALNUT, 0.4)); P(25, 25, Color("#e6b83c"))
	R(16, 6, 19, 12, Color("#3a3d45")); R(16, 6, 19, 1, up(STEEL, 0.4)); R(18, 8, 15, 3, Color("#123a4a")); for k in range(7): R(18 + k * 2, 11 - [1, 3, 2, 3, 1, 2, 3][k], 1, [1, 3, 2, 3, 1, 2, 3][k], Color("#7df0a8") if k % 3 else Color("#ffd24d"))
	R(18, 13, 7, 3, Color("#22242b")); R(19, 14, 1, 1, CREAM); R(23, 14, 1, 1, CREAM); E(29, 14, 1.8, 1.8, STEEL); P(29, 13, CREAM); P(33, 14, Color("#d0452f"))
	for x in [2, 38]:
		R(x, 4, 11, 27, Color("#4a2f22")); R(x, 4, 11, 1, up(Color("#4a2f22"), 0.5)); R(x + 10, 5, 1, 26, dn(Color("#4a2f22"), 0.4)); R(x + 1, 6, 9, 23, Color("#26242c"))
		for q in [[10, 2.4], [18, 3.4], [25, 2.8]]: E(x + 5, q[0], q[1], q[1], Color("#55525e")); E(x + 5, q[0], q[1] - 1.2, q[1] - 1.2, Color("#17161b")); P(x + 4, q[0] - 1, Color("#8a8794"))
func s_arcade() -> void: # atari salonu makinesi
	new_im(28, 50); var c := Color("#2f5fa8")
	R(3, 3, 21, 43, c); R(3, 3, 2, 43, up(c, 0.3)); R(22, 3, 2, 43, dn(c, 0.35)); R(4, 3, 19, 7, Color("#ffd24d")); R(4, 3, 19, 1, Color("#fff0b8")); R(6, 5, 15, 3, Color("#d0452f")); for k in range(4): P(7 + k * 4, 6, CREAM)
	R(5, 11, 17, 14, OUT); R(6, 12, 15, 12, Color("#3a3a46")); R(6, 12, 15, 4, Color("#e07a3a")); R(6, 16, 15, 2, Color("#7a3a5a")); L(13, 17, 8, 23, CREAM); L(13, 17, 18, 23, CREAM); R(11, 19, 5, 3, Color("#e0463a")); R(12, 18, 3, 1, Color("#8fd0e4")); P(11, 22, OUT); P(15, 22, OUT)
	R(3, 26, 21, 5, up(c, 0.24)); R(3, 26, 21, 1, up(c, 0.5)); R(3, 31, 21, 1, dn(c, 0.55)); R(7, 25, 1, 3, STEEL); R(6, 23, 3, 2, Color("#d0452f")); for q in [[13, "#ffd24d"], [16, "#58c06a"], [19, "#d0452f"]]: R(q[0], 28, 2, 2, Color(q[1]))
	R(9, 35, 9, 6, DARK); R(11, 37, 2, 1, Color("#e6b83c")); R(15, 37, 1, 2, Color("#e6b83c")); R(3, 44, 21, 2, dn(c, 0.55)); for k in range(3): L(5 + k, 42, 7 + k, 33, Color("#ef4fb0") if k == 1 else c)
func s_foosball() -> void: # langırt
	new_im(52, 32); R(4, 5, 43, 14, WALNUT); R(4, 5, 43, 1, up(WALNUT, 0.45)); R(6, 7, 39, 10, Color("#3f8a4a")); R(25, 7, 1, 10, CREAM); E(25.5, 12, 3, 2.4, CREAM); E(25.5, 12, 2, 1.4, Color("#3f8a4a")); R(6, 10, 1, 4, CREAM); R(44, 10, 1, 4, CREAM)
	for k in range(6): R(10 + k * 6, 4, 1, 15, Color("#dfe3e6")); for y in [9, 13]: R(9 + k * 6, y, 3, 2, Color("#d0452f") if k % 2 == 0 else Color("#3f86c4"))
	for k in range(6): R(10 + k * 6, 19 if k % 2 == 0 else 2, 1, 2, STEEL); R(9 + k * 6, 21 if k % 2 == 0 else 1, 3, 2, OUT)
	R(4, 19, 43, 5, dn(WALNUT, 0.2)); R(4, 23, 43, 1, dn(WALNUT, 0.5)); for k in [0, 2, 4]: R(10 + k * 6, 19, 1, 3, STEEL); R(9 + k * 6, 21, 3, 2, Color("#e6b83c"))
	legs(6, 24, 39, 6, WALNUT); E(33, 11, 1, 1, Color("#ffffff"))
func s_turntable() -> void: # pikap ve plak dolabı
	new_im(34, 34); box(2, 11, 29, 6, 14, Color("#a5683a")); legs(4, 30, 25, 2, WALNUT)
	R(4, 8, 16, 7, Color("#5a3222")); R(4, 8, 16, 1, up(Color("#5a3222"), 0.4)); E(10.5, 11, 5.2, 2.6, Color("#1d1c22")); E(10.5, 11, 2, 1, Color("#d0452f")); L(18, 8, 14, 11, Color("#dfe3e6")); R(18, 7, 2, 2, STEEL)
	R(4, 19, 25, 10, dn(Color("#a5683a"), 0.55)); for k in range(22): R(5 + k, 20 + int(hsh(k, 3, 9) * 2), 1, 9 - int(hsh(k, 3, 9) * 2), g(k / 2, 14)); R(16, 19, 1, 10, Color("#a5683a"))
	R(23, 6, 7, 8, Color("#e07a3a")); R(23, 6, 7, 1, CREAM); E(26, 10, 2, 2, Color("#7a3a5a"))
func s_carbed() -> void: # yarış arabası biçimli yatak
	new_im(42, 56); var c := Color("#d3392d")
	for q in [[1, 12], [36, 12], [1, 38], [36, 38]]: R(q[0], q[1], 5, 11, Color("#2b2a31")); R(q[0] + 1, q[1] + 1, 3, 1, Color("#565560"))
	R(4, 6, 33, 44, c); R(4, 6, 2, 44, up(c, 0.35)); R(35, 6, 2, 44, dn(c, 0.35)); R(2, 2, 37, 5, dn(c, 0.15)); R(2, 2, 37, 1, up(c, 0.45)); R(2, 6, 37, 1, dn(c, 0.55)); R(9, 7, 3, 2, DARK); R(29, 7, 3, 2, DARK) # spoyler
	R(8, 9, 25, 27, Color("#f4ecd8")); cushion(12, 10, 17, 7, Color("#ffffff")); R(8, 19, 25, 17, Color("#2f5fa8")); R(8, 19, 25, 2, CREAM)
	for y in range(23, 36): for x in range(8, 33): if ((x - 8) / 4 + (y - 23) / 4) % 2 == 0 and y >= 27 and y < 35: P(x, y, Color("#f4f0e6"))
	R(17, 37, 3, 12, CREAM); R(21, 37, 3, 12, CREAM); R(4, 49, 33, 3, dn(c, 0.3)); R(6, 44, 7, 4, Color("#ffe08a")); R(28, 44, 7, 4, Color("#ffe08a")); R(6, 44, 7, 1, CREAM); R(28, 44, 7, 1, CREAM); R(13, 49, 15, 2, OUT); E(20.5, 43, 4.4, 4.4, Color("#ffffff")); R(20, 41, 1, 5, OUT); P(19, 42, OUT)
func s_dresser() -> void: # aynalı şifonyer
	new_im(38, 44); var c := Color("#b98350"); R(9, 2, 18, 18, dn(c, 0.3)); R(9, 2, 18, 1, up(c, 0.4)); R(11, 4, 14, 15, Color("#a9d8e4")); L(13, 14, 20, 5, Color("#e4f6fa")); L(14, 16, 23, 6, Color("#e4f6fa"))
	box(2, 19, 33, 5, 17, c); for y in [27, 33]: R(4, y, 14, 4, dn(c, 0.14)); R(19, y, 14, 4, dn(c, 0.14)); R(4, y, 14, 1, dn(c, 0.4)); R(19, y, 14, 1, dn(c, 0.4)); P(11, y + 2, Color("#e6b83c")); P(26, y + 2, Color("#e6b83c"))
	R(5, 18, 3, 4, Color("#d8637a")); P(6, 17, Color("#e6b83c")); R(29, 17, 2, 5, Color("#58b6a8")); R(29, 16, 2, 1, CREAM); E(26, 21, 2.4, 1.2, Color("#ffffff")); legs(3, 41, 31, 2, WALNUT)
func s_modelcase() -> void: # maket araba vitrini
	new_im(42, 44); shelf(2, 2, 37, 39, 4, Color("#5a3222"), [""], 5)
	for r in range(4):
		var yb: int = 2 + 9 * (r + 1)
		R(4, yb - 6, 33, 1, Color(1.0, 0.92, 0.7, 0.35))
		for k in range(3):
			var x: int = 6 + k * 11; var c := g(r * 3 + k, 21); R(x, yb - 3, 9, 2, c); R(x + 2, yb - 5, 5, 2, up(c, 0.12)); R(x + 3, yb - 5, 3, 1, Color("#bfe6f2")); R(x, yb - 3, 9, 1, up(c, 0.4)); P(x + 1, yb - 1, OUT); P(x + 2, yb - 1, OUT); P(x + 6, yb - 1, OUT); P(x + 7, yb - 1, OUT)
	L(6, 30, 18, 6, Color(1, 1, 1, 0.22)); L(8, 32, 20, 8, Color(1, 1, 1, 0.16)); R(2, 1, 37, 2, Color("#c89a3c"))
func s_weights() -> void: # ağırlık sehpası
	new_im(48, 36); for x in [11, 34]: R(x, 6, 2, 22, STEEL); R(x, 6, 1, 22, up(STEEL, 0.4)); R(x - 2, 28, 6, 2, DARK)
	R(4, 9, 39, 2, Color("#dfe3e6")); R(4, 10, 39, 1, STEEL); for q in [[4, 3, 8], [7, 2, 10], [38, 2, 10], [41, 3, 8]]: R(q[0], 10 - q[2] / 2, q[1], q[2], Color("#2b2a31")); R(q[0], 10 - q[2] / 2, 1, q[2], Color("#565560"))
	R(7, 7, 2, 1, Color("#d0452f")); R(38, 7, 2, 1, Color("#d0452f")); cushion(17, 13, 13, 17, Color("#b3301f")); R(17, 21, 13, 1, dn(Color("#b3301f"), 0.4)); R(18, 30, 2, 4, STEEL); R(27, 30, 2, 4, STEEL); R(36, 31, 8, 1, STEEL); R(35, 29, 3, 5, DARK); R(43, 29, 3, 5, DARK)
func s_grandclock() -> void: # sarkaçlı saat
	new_im(22, 54); var c := Color("#6f3f26"); E(10, 7, 7.4, 5.4, c); R(3, 7, 15, 13, c); R(3, 7, 1, 13, up(c, 0.35)); R(2, 19, 17, 2, up(c, 0.2)); R(4, 21, 13, 21, c); R(4, 21, 1, 21, up(c, 0.3)); R(16, 21, 1, 21, dn(c, 0.35)); R(2, 42, 17, 9, c); R(2, 42, 17, 1, up(c, 0.35)); R(4, 44, 13, 5, dn(c, 0.18)); R(2, 50, 17, 1, dn(c, 0.5))
	E(10, 12, 5.4, 5.4, Color("#c89a3c")); E(10, 12, 4.4, 4.4, CREAM); L(10, 12, 10, 9, OUT); L(10, 12, 12, 13, OUT); R(6, 23, 9, 17, Color("#2a1a14")); R(10, 23, 1, 11, Color("#e6b83c")); E(10, 35, 2.4, 2.4, Color("#e6b83c")); P(9, 34, Color("#fff0b8")); R(7, 24, 1, 8, Color(1, 1, 1, 0.2)); P(10, 1, Color("#e6b83c"))
func s_samovar() -> void: # semaver köşesi
	new_im(30, 38); _cloth_table(2, 18, 25); var b := Color("#d8a03c"); R(9, 5, 9, 12, b); E(13, 9, 5.6, 5, b); R(8, 7, 2, 5, up(b, 0.5)); R(17, 7, 1, 7, dn(b, 0.35)); R(10, 16, 7, 2, dn(b, 0.3)); R(8, 18, 11, 2, b); R(11, 2, 5, 3, Color("#c9ced6")); R(15, 2, 3, 1, Color("#c9ced6")); R(12, 1, 3, 1, OUT); R(18, 12, 3, 1, b); R(20, 12, 1, 2, dn(b, 0.3))
	for x in [22, 5]: R(x, 17, 3, 4, Color("#b3441d")); R(x, 17, 3, 1, Color("#ffffff")); R(x - 1, 21, 5, 1, CREAM)
func _cloth_table(x: int, y: int, w: int) -> void: # örtülü küçük sehpa
	R(x, y, w, 7, Color("#f4ecd8")); R(x, y, w, 1, Color("#ffffff")); R(x, y + 7, w, 4, Color("#e0d2b4")); for k in range(0, w, 4): R(x + k, y + 11, 2, 1, Color("#e0d2b4")); R(x + k + 1, y + 8, 1, 2, Color("#c8402f"))
	legs(x + 2, y + 12, w - 4, 6, WALNUT)
func s_cactusstand() -> void: # basamaklı çiçeklik
	new_im(38, 40); for q in [[2, 26, 33], [8, 17, 21]]: R(q[0], q[1], q[2], 4, WOOD); R(q[0], q[1], q[2], 1, up(WOOD, 0.45)); R(q[0], q[1] + 4, q[2], 2, dn(WOOD, 0.35))
	legs(4, 31, 29, 7, WALNUT); R(10, 23, 2, 4, WALNUT); R(25, 23, 2, 4, WALNUT)
	for q in [[10, 14, "#c26a3e"], [21, 14, "#3f86c4"], [4, 23, "#e6b83c"], [15, 23, "#c26a3e"], [27, 23, "#d8637a"]]: R(q[0], q[1], 7, 5, Color(q[2])); R(q[0] - 1, q[1], 9, 1, up(Color(q[2]), 0.3)); R(q[0] + 6, q[1] + 1, 1, 4, dn(Color(q[2]), 0.3))
	R(12, 4, 3, 10, Color("#4c8a42")); R(12, 4, 1, 10, Color("#76b558")); R(10, 7, 1, 3, Color("#4c8a42")); R(10, 9, 2, 1, Color("#4c8a42")); R(16, 6, 1, 4, Color("#4c8a42")); R(15, 9, 2, 1, Color("#4c8a42")); P(13, 3, Color("#ff8ab0"))
	_plant(24, 14, 11, 9, 5, ["#5a9a48", "#76b558"]); E(7, 20, 3, 3, Color("#4c8a42")); P(6, 18, Color("#cfe8a0")); P(8, 20, Color("#cfe8a0")); P(7, 17, Color("#ffd24d")); _plant(18, 23, 12, 6, 8, ["#3f7a3a", "#5a9a48"]); for q in [[28, 19], [31, 18], [33, 21]]: R(30, 19, 1, 5, Color("#4c8a42")); R(q[0], q[1], 2, 2, Color("#ff5a7a"))
func s_ottoman() -> void: # yatak ucu pufu
	new_im(34, 20); var c := Color("#4f6f9a"); cushion(3, 3, 27, 9, up(c, 0.16)); R(3, 12, 27, 4, dn(c, 0.18)); for x in [9, 16, 23]: P(x, 7, dn(c, 0.4)); R(4, 16, 3, 2, WALNUT); R(26, 16, 3, 2, WALNUT)
func s_racksuits() -> void: # askıda yarış tulumları
	new_im(52, 42); R(3, 5, 45, 2, STEEL); R(3, 5, 45, 1, up(STEEL, 0.5)); for x in [3, 46]: R(x, 5, 2, 33, STEEL); R(x - 1, 37, 5, 2, DARK)
	for k in range(5):
		var x: int = 6 + k * 8; var c := Color(["#d3392d", "#2f5fa8", "#22262e", "#f0a030", "#3f8f5a"][k]); R(x + 3, 6, 1, 3, DARK); R(x, 9, 7, 13, c); R(x, 9, 7, 1, up(c, 0.4)); R(x, 14, 7, 1, Color("#f4f0e6")); R(x + 3, 9, 1, 13, dn(c, 0.4)); R(x, 22, 3, 11, c); R(x + 4, 22, 3, 11, dn(c, 0.15)); R(x + 6, 10, 1, 12, dn(c, 0.3)); R(x + 1, 11, 2, 2, Color("#ffd24d"))
func s_helmetshelf() -> void: # kask rafı
	new_im(46, 44); shelf(2, 2, 41, 39, 3, Color("#3a4150"), [""], 5)
	for r in range(3):
		for k in range(3):
			var x: int = 10 + k * 13; var yb: int = 2 + 12 * (r + 1); var c := Color(["#d3392d", "#f4f0e6", "#2f7bbd", "#f0a030", "#22262e", "#3f8f5a", "#7a4c9c", "#e0463a", "#36a0b0"][r * 3 + k])
			E(x, yb - 5, 5, 4.4, c); R(x - 5, yb - 4, 11, 3, c); R(x - 4, yb - 6, 9, 3, Color("#25364a")); R(x - 3, yb - 6, 4, 1, Color("#8fd0e4")); R(x - 1, yb - 9, 2, 2, Color("#f4f0e6") if k != 1 else Color("#d3392d")); R(x - 2, yb - 9, 1, 1, up(c, 0.6)); R(x + 5, yb - 4, 1, 3, dn(c, 0.35))
func s_mannequin_r() -> void: # tulumlu, kasklı manken
	new_im(24, 44); var c := Color("#d3392d"); R(6, 15, 11, 14, c); R(6, 15, 1, 14, up(c, 0.3)); R(16, 15, 1, 14, dn(c, 0.3)); R(3, 16, 3, 11, c); R(17, 16, 3, 11, dn(c, 0.15)); R(3, 27, 3, 2, OUT); R(17, 27, 3, 2, OUT); R(6, 20, 11, 2, Color("#f4f0e6")); R(11, 15, 1, 14, dn(c, 0.4)); R(7, 29, 4, 9, c); R(12, 29, 4, 9, dn(c, 0.15)); R(6, 38, 5, 2, OUT); R(12, 38, 5, 2, OUT)
	E(11, 8, 6, 6, Color("#f4f0e6")); R(6, 6, 11, 4, Color("#25364a")); R(7, 6, 5, 1, Color("#8fd0e4")); R(10, 2, 3, 3, c); R(3, 40, 17, 2, STEEL)
func s_w_flags() -> void: # damalı flama ve eldivenler
	new_im(60, 26); R(2, 3, 55, 1, WALNUT); for k in range(6): for y in range(8): R(4 + k * 9 + y / 2, 4 + y, 7 - (y / 2) * 2, 1, Color(["#f4f0e6", "#d3392d", "#f5d138"][k % 3]) if y != 3 else dn(Color(["#f4f0e6", "#d3392d", "#f5d138"][k % 3]), 0.2))
	for q in [[8, "#22262e"], [24, "#d3392d"], [42, "#2f7bbd"]]: var c := Color(q[1]); R(q[0], 15, 6, 6, c); for f in range(3): R(q[0] + f * 2, 13, 1, 3, c); R(q[0], 20, 6, 2, Color("#f4f0e6")); R(q[0] + 6, 16, 2, 3, c); R(q[0], 15, 1, 5, up(c, 0.4))
func s_w_bedframe() -> void: # çerçeveli yarış fotoğrafları
	new_im(38, 20); for q in [[2, 3, 15, 13, "#5aa6e0", "#d3392d"], [20, 2, 15, 15, "#e8a04a", "#2f5fa8"]]:
		R(q[0], q[1], q[2], q[3], WALNUT); R(q[0], q[1], q[2], 1, up(WALNUT, 0.45)); R(q[0] + 2, q[1] + 2, q[2] - 4, q[3] - 4, Color(q[4])); R(q[0] + 2, q[1] + q[3] - 5, q[2] - 4, 3, Color("#4a4a55")); R(q[0] + 4, q[1] + q[3] - 7, 7, 2, Color(q[5])); R(q[0] + 5, q[1] + q[3] - 8, 4, 1, Color("#cfe8f4"))
