extends "res://tools/pixel_kit.gd"
## Sanayi bölgesinin eşya sprite'ları (ind_*.png) ve yumuşak ışık dokuları.
## Çalıştır: godot --headless --path godot -s tools/generate_sanayi_props.gd

func _init() -> void:
	render_all("ind_", ["weeds"])
	_lights()
	print("SANAYI ESYALARI TAMAM")
	quit()

# --- Atölye eşyaları --------------------------------------------------------
func s_tires() -> void:
	new_im(34, 28); stack(2, 26, 13, 4); stack(17, 26, 14, 3); wheel(16, 21, 5.4)

func s_tirewall() -> void:
	new_im(60, 24)
	for i in range(4): stack(2 + i * 14, 22, 13, 3 if i % 2 == 0 else 2)

func s_barrels() -> void:
	new_im(38, 27)
	drum(12, 1, 11, 17, Color("#c79a2e")); drum(2, 6, 11, 18, Color("#2f6aa8")); drum(21, 7, 11, 18, Color("#b3382c"))
	rust(2, 8, 11, 16, 0.08, 1); rust(21, 9, 11, 16, 0.10, 2)
	R(24, 14, 5, 4, Color("#f1e3c0")); R(26, 15, 1, 2, Color("#b3382c"))
	E(15, 25, 4, 1, Color(0.08, 0.06, 0.10, 0.5))

func s_compressor() -> void:
	new_im(36, 28)
	var c := Color("#c0392b")
	R(4, 12, 27, 10, c); R(3, 13, 29, 8, c); R(4, 13, 26, 2, up(c, 0.38)); R(4, 19, 27, 3, dn(c, 0.3))
	R(11, 12, 1, 10, dn(c, 0.3)); R(23, 12, 1, 10, dn(c, 0.3))
	box(7, 4, 10, 2, 6, Color("#7c848f")); for k in range(4): R(8, 7 + k, 8, 1, Color("#4e545e") if k % 2 == 0 else Color("#939ba6"))
	wheel(23, 7, 5.0, Color("#8d95a1")); L(16, 6, 22, 2, Color("#23222a")); L(16, 9, 22, 12, Color("#23222a"))
	R(28, 9, 1, 3, Color("#d9d3c2")); E(28, 8, 1.8, 1.8, Color("#f4efe0")); P(28, 8, Color("#b3382c"))
	wheel(8, 23, 3.0); wheel(27, 23, 3.0)

func s_notice() -> void:
	new_im(36, 34)
	post(5, 12, 21, Color("#6e4527"), 3); post(28, 12, 21, Color("#6e4527"), 3)
	R(2, 2, 32, 4, Color("#9b3326")); R(3, 1, 30, 1, Color("#c4503d")); R(2, 5, 32, 1, Color("#6b2119"))
	R(4, 6, 28, 18, Color("#7c5130")); R(6, 8, 24, 14, Color("#b98c58"))
	for d in [[7, 9, 7, 8, "#f6efdc"], [15, 9, 6, 5, "#ffe08a"], [22, 9, 7, 9, "#f6efdc"], [15, 15, 6, 6, "#a9d4e8"], [8, 18, 6, 3, "#f3b9a6"]]:
		R(d[0], d[1], d[2], d[3], Color(d[4])); P(d[0] + d[2] / 2, d[1], Color("#c0392b"))
		for k in range(2, d[3] - 1, 2): R(d[0] + 1, d[1] + k, d[2] - 2, 1, Color(0.25, 0.2, 0.2, 0.55))

func s_toolcart() -> void:
	new_im(24, 28)
	var c := Color("#c0392b")
	box(3, 4, 17, 5, 16, c)
	R(4, 5, 15, 3, Color("#3d3f49")); L(5, 7, 10, 5, Color("#d5dbe3")); L(12, 5, 17, 7, Color("#e0b23a")); P(11, 6, Color("#d5dbe3"))
	for k in range(4): R(4, 11 + k * 3, 15, 2, up(c, 0.08)); R(8, 11 + k * 3, 7, 1, Color("#e8e3d5"))
	wheel(6, 25, 1.8); wheel(17, 25, 1.8); R(20, 6, 2, 1, Color("#8d95a1")); R(21, 6, 1, 6, Color("#8d95a1"))

func s_dumpster() -> void:
	new_im(46, 32)
	var c := Color("#3b7d4f")
	E(12, 7, 6, 4.5, Color("#33333c")); E(21, 5, 6, 4.5, Color("#42424d")); P(20, 3, Color("#74747f")); E(30, 7, 6, 4, Color("#33333c")); R(34, 4, 6, 5, Color("#c39a63"))
	box(3, 8, 39, 3, 18, c); R(3, 8, 39, 3, dn(c, 0.5))
	for k in range(7, 41, 6): R(k, 13, 2, 12, dn(c, 0.22)); R(k + 2, 13, 1, 12, up(c, 0.16))
	R(2, 10, 41, 2, up(c, 0.2)); R(0, 14, 3, 3, Color("#7c848f")); R(42, 14, 3, 3, Color("#7c848f"))
	R(15, 14, 17, 10, Color("#f1e3c0")); text("ÇÖP", 17, 17, Color("#2f6540"))
	rust(3, 22, 39, 7, 0.16, 5); wheel(8, 29, 2); wheel(37, 29, 2)

func s_engine() -> void:
	new_im(36, 28)
	pallet(2, 20, 31)
	box(8, 8, 18, 4, 9, Color("#7f8792")); R(9, 5, 16, 4, Color("#a83c2d")); R(9, 5, 16, 1, Color("#d6624e"))
	for k in range(4): R(10 + k * 4, 3, 2, 2, Color("#d9dee5")); R(10 + k * 4, 14, 2, 5, Color("#59606b"))
	E(28, 14, 3.4, 3.4, Color("#4b515c")); E(28, 14, 1.6, 1.6, Color("#b9c0ca")); R(4, 11, 4, 3, Color("#b87333")); R(4, 14, 2, 5, Color("#8e5626"))
	L(26, 6, 31, 10, Color("#23222a"))

func s_bench() -> void:
	new_im(38, 20)
	for k in range(3): plank(3, 1 + k * 3, 32, 2, Color("#a3683a"))
	for k in range(2): plank(2, 11 + k * 2, 34, 2, Color("#b97c47"))
	for k in [5, 30]: R(k, 3, 2, 8, Color("#454a55")); R(k, 15, 2, 4, Color("#454a55"))

func s_hydrant() -> void:
	new_im(14, 20)
	var c := Color("#c8402f")
	E(6.5, 4, 3.6, 3, c); R(3, 5, 8, 2, up(c, 0.25)); R(4, 7, 6, 10, c); R(4, 7, 2, 10, up(c, 0.3)); R(9, 7, 1, 10, dn(c)); R(1, 9, 12, 4, dn(c, 0.12)); R(1, 9, 2, 4, Color("#d8c9a4")); R(11, 9, 2, 4, Color("#d8c9a4")); R(3, 16, 8, 2, dn(c, 0.35)); P(6, 1, Color("#d8c9a4"))

func s_cone() -> void:
	new_im(13, 17)
	for y in range(1, 14):
		var hw: int = 1 + y / 3
		R(6 - hw, y, hw * 2 + 1, 1, Color("#f3eee2") if y in [6, 7, 8] else Color("#e8641c")); P(6 - hw, y, Color("#ffa35c"))
	R(1, 13, 11, 2, Color("#c24e12")); R(1, 13, 11, 1, Color("#f07f3a"))

func s_jack() -> void:
	new_im(32, 17)
	var c := Color("#2f6aa8")
	R(3, 9, 20, 4, c); R(3, 9, 20, 1, up(c, 0.35)); L(20, 9, 29, 2, Color("#c9ced6")); L(20, 10, 29, 3, Color("#7b828d")); E(6, 6, 3, 1.5, Color("#c9ced6")); R(5, 6, 3, 4, dn(c)); wheel(5, 13, 2.2); wheel(20, 13, 2.2)

func s_tea() -> void:
	new_im(44, 30)
	var st := Color("#a3683a")
	for q in [[3, 14], [33, 13], [18, 22]]: # tabureler
		R(q[0], q[1], 8, 3, up(st, 0.16)); R(q[0], q[1] + 2, 8, 1, dn(st)); R(q[0], q[1] + 3, 1, 4, dn(st, 0.1)); R(q[0] + 7, q[1] + 3, 1, 4, dn(st, 0.2))
	R(15, 12, 2, 9, dn(st, 0.3)); R(27, 12, 2, 9, dn(st, 0.3))
	E(21.5, 9, 9.5, 5, Color("#8a5530")); E(21.5, 8, 9.5, 5, Color("#c58b52")); E(21.5, 8, 7, 3.4, Color("#cfd5dc")); E(21.5, 7.6, 6, 2.6, Color("#e9edf1"))
	for g in [[18, 6], [24, 7], [21, 9]]: R(g[0], g[1] - 2, 2, 3, Color("#b3341d")); P(g[0], g[1] - 2, Color("#f2c9b0")); R(g[0] - 1, g[1] + 1, 4, 1, Color("#ffffff"))

func s_gas() -> void:
	new_im(26, 32)
	for d in [[3, "#3a78b5"], [11, "#c79a2e"]]:
		var c := Color(d[1]); var x: int = d[0]
		R(x, 7, 7, 20, c); R(x + 1, 5, 5, 2, c); R(x + 1, 7, 2, 20, up(c, 0.35)); R(x + 6, 7, 1, 20, dn(c, 0.35)); R(x + 2, 2, 3, 3, Color("#b99a4a")); R(x, 20, 7, 1, dn(c, 0.4)); R(x, 12, 7, 3, Color("#f1e3c0"))
	R(2, 17, 18, 1, Color("#454a55")); R(19, 6, 2, 20, Color("#a83c2d")); L(20, 6, 23, 3, Color("#a83c2d")); wheel(20, 27, 3); R(3, 27, 15, 2, Color("#454a55"))
	L(6, 3, 17, 10, Color("#a83c2d"))

func s_pallets() -> void:
	new_im(34, 30)
	for i in range(4): pallet(2 + (i % 2), 23 - i * 6, 29, Color("#b58a55") if i != 2 else Color("#9c7a50"))

func s_crates() -> void:
	new_im(38, 32)
	for q in [[2, 12, 17, 5, 13], [20, 14, 15, 5, 11], [7, 1, 14, 4, 9]]:
		var c := Color("#b58a55")
		box(q[0], q[1], q[2], q[3], q[4], c)
		R(q[0] + 1, q[1] + q[3] + 1, q[2] - 2, 2, up(c, 0.12)); R(q[0] + 1, q[1] + q[3] + q[4] - 4, q[2] - 2, 2, dn(c, 0.08))
		L(q[0] + 2, q[1] + q[3] + q[4] - 4, q[0] + q[2] - 3, q[1] + q[3] + 3, dn(c, 0.3))
		L(q[0], q[1] + 2, q[0] + q[2] - 1, q[1] + 2, dn(c, 0.12))

func s_spool() -> void:
	new_im(30, 28)
	E(14, 8, 12.5, 6.5, Color("#c0935c")); E(14, 7.5, 11, 5.4, Color("#cfa56d")); E(14, 7.5, 3, 1.6, Color("#4a2e1a"))
	for a in range(6): L(14, 7, 14 + int(cos(a * 1.05) * 10), 7 + int(sin(a * 1.05) * 5), Color("#a97b46"))
	R(5, 13, 19, 8, Color("#2a2a33")); for k in range(4): R(5, 13 + k * 2, 19, 1, Color("#4b4b58"))
	E(14, 21, 12.5, 5, Color("#9c7143")); R(5, 17, 19, 3, Color("#33333e")); E(14, 20, 9.5, 2, Color("#33333e"))

func s_planter() -> void:
	new_im(24, 24)
	E(11, 17, 10, 5, Color("#b3382c")); E(11, 15, 10, 5, Color("#d6584a")); E(11, 15, 7, 3, Color("#4a2e1a"))
	for i in range(26):
		var x: int = 3 + int(hsh(i, 1, 9) * 16); var y: int = 3 + int(hsh(i, 2, 9) * 11)
		R(x, y, 2, 2, [Color("#3f7a3a"), Color("#5a9a48"), Color("#76b558")][i % 3])
	for i in range(8): R(4 + int(hsh(i, 5, 3) * 14), 3 + int(hsh(i, 6, 3) * 8), 2, 2, [Color("#ff6b7f"), Color("#ffd24d"), Color("#fff3e0")][i % 3])

func s_doors() -> void:
	new_im(50, 28)
	var cols := ["#b3382c", "#e6e0d5", "#2f6aa8", "#c79a2e"]
	for i in range(4):
		var c := Color(cols[i]); var x: int = 2 + i * 10; var y: int = 4 + i % 2
		R(x + 3, y, 12, 9, c); R(x + 5, y + 2, 9, 6, Color("#24303c")); L(x + 6, y + 6, x + 9, y + 3, Color("#6f8ba0"))
		R(x, y + 9, 16, 12, c); R(x, y + 9, 16, 1, up(c, 0.4)); R(x, y + 18, 16, 3, dn(c, 0.3)); R(x + 11, y + 12, 3, 1, Color("#e9edf1")); R(x + 15, y + 1, 1, 20, dn(c, 0.4))
	rust(2, 14, 46, 10, 0.10, 8)

func s_paint() -> void:
	new_im(40, 24)
	var cols := ["#d8434f", "#36a8d8", "#f0be28", "#8a36c4", "#3fae62"]
	E(20, 20, 16, 2.6, Color("#8a36c4")); E(9, 21, 6, 1.8, Color("#d8434f"))
	for i in range(5):
		var c := Color(cols[i]); var x: int = 3 + i * 7; var y: int = 9 + (i % 2) * 3
		R(x, y, 7, 8, Color("#c9ced6")); R(x + 1, y, 1, 8, Color("#ffffff")); R(x + 6, y, 1, 8, Color("#878e99")); R(x, y + 3, 7, 3, c)
		E(x + 3, y, 3.5, 1.6, dn(c, 0.12)); E(x + 3, y, 2.5, 1, up(c, 0.18))
	R(12, 2, 7, 7, Color("#c9ced6")); R(12, 4, 7, 3, Color("#e8641c")); E(15, 2, 3.5, 1.5, Color("#e8641c"))

func s_speakers() -> void:
	new_im(34, 32)
	for q in [[2, 12, 14, 16], [17, 6, 14, 22], [4, 2, 10, 9]]:
		R(q[0], q[1], q[2], q[3], Color("#2d2638")); R(q[0], q[1], q[2], 2, Color("#5b4d70")); R(q[0] + q[2] - 1, q[1], 1, q[3], Color("#1a1522"))
		var r: float = q[2] * 0.36
		E(q[0] + q[2] * 0.5 - 0.5, q[1] + q[3] - r - 2, r, r, Color("#8a36c4")); E(q[0] + q[2] * 0.5 - 0.5, q[1] + q[3] - r - 2, r - 1, r - 1, Color("#17141f")); E(q[0] + q[2] * 0.5 - 0.5, q[1] + q[3] - r - 2, r * 0.35, r * 0.35, Color("#36f5ff"))
	E(23.5, 12, 2.6, 2.6, Color("#36f5ff")); E(23.5, 12, 1.5, 1.5, Color("#17141f"))

func s_hoist() -> void:
	new_im(38, 42)
	var c := Color("#e0a52a")
	R(5, 7, 3, 30, c); R(5, 7, 1, 30, up(c, 0.4)); L(6, 8, 30, 2, c); L(6, 9, 30, 3, dn(c)); L(8, 24, 18, 6, Color("#8d95a1"))
	R(3, 36, 28, 2, dn(c, 0.15)); wheel(5, 38, 2); wheel(29, 38, 2)
	L(29, 4, 29, 14, Color("#8d95a1")); R(28, 13, 3, 2, Color("#454a55"))
	box(21, 16, 15, 3, 10, Color("#7f8792")); R(22, 14, 13, 3, Color("#2f6aa8")); for k in range(3): R(23 + k * 4, 22, 2, 4, Color("#59606b"))

func s_rack() -> void:
	new_im(64, 40)
	for lvl in range(3):
		var y: int = 6 + lvl * 11
		for k in range(4):
			var c: Color = [Color("#aeb6c0"), Color("#8d95a1"), Color("#a0562f"), Color("#c3cad2")][(k + lvl) % 4]
			R(4 + hsh(k, lvl) * 4, y + k * 2, 52 + int(hsh(lvl, k) * 5), 2, c); R(4, y + k * 2, 54, 1, up(c, 0.2))
			R(58, y + k * 2, 2, 2, Color("#2b2a31"))
		R(3, y + 8, 58, 2, Color("#2f6aa8")); R(3, y + 8, 58, 1, Color("#5b95cf"))
	for x in [5, 31, 57]: R(x, 2, 3, 36, Color("#2f6aa8")); R(x, 2, 1, 36, Color("#6aa3da")); R(x - 1, 36, 5, 2, Color("#1f4875"))

func s_forklift() -> void:
	new_im(46, 36)
	var c := Color("#e0a52a")
	R(6, 3, 2, 26, Color("#3d3f49")); R(9, 3, 2, 26, Color("#59606b")); R(0, 28, 9, 2, Color("#8d95a1"))
	box(14, 16, 26, 4, 11, c); R(33, 14, 8, 13, dn(c, 0.12)); R(33, 14, 8, 2, up(c, 0.3)); for k in range(3): R(34, 18 + k * 2, 6, 1, dn(c, 0.5))
	R(14, 4, 21, 2, Color("#2b2a31")); R(15, 4, 2, 13, Color("#2b2a31")); R(32, 4, 2, 12, Color("#2b2a31"))
	R(24, 11, 6, 6, Color("#33323a")); L(18, 17, 21, 12, Color("#23222a")); R(14, 26, 27, 2, Color("#23222a"))
	wheel(17, 29, 4); wheel(35, 29, 4); R(34, 1, 3, 3, Color("#ff8a2b"))

# --- Büyük parçalar ---------------------------------------------------------
func container(c: Color, label: String) -> void:
	new_im(82, 42)
	R(2, 2, 78, 13, up(c, 0.24)); R(2, 2, 78, 1, up(c, 0.45))
	for x in range(5, 79, 4): R(x, 4, 1, 10, c)
	R(2, 14, 78, 2, dn(c, 0.42)); R(2, 16, 78, 22, c)
	for x in range(5, 77, 4): R(x, 17, 2, 19, dn(c, 0.18)); R(x + 2, 17, 1, 19, up(c, 0.14))
	R(2, 36, 78, 3, dn(c, 0.4)); R(2, 16, 2, 22, up(c, 0.2)); R(78, 16, 2, 22, dn(c, 0.3))
	for p in [[2, 14], [77, 14], [2, 37], [77, 37]]: R(p[0], p[1], 3, 2, Color("#8d95a1"))
	var tw := PixelText.width(label)
	R(12, 21, tw + 5, 11, c); text(label, 14, 23, Color("#f4ecd8"))
	rust(2, 30, 78, 8, 0.15, 3); rust(2, 3, 78, 12, 0.05, 4); rust(2, 16, 78, 14, 0.03, 6)

func s_container_blue() -> void: container(Color("#2f6f9f"), "VADİ LOJİSTİK")
func s_container_red() -> void: container(Color("#b0472f"), "HURDA DEMİR")
func s_container_green() -> void: container(Color("#4b7f5c"), "YEDEK PARÇA")

func s_crushed() -> void:
	new_im(46, 46)
	var cols := ["#2f6aa8", "#b3382c", "#c79a2e", "#6e7480", "#3b7d4f"]
	for i in range(5):
		var c := Color(cols[i]); var y: int = 36 - i * 7; var x: int = 3 + int(hsh(i, 3) * 4); var w: int = 36 - int(hsh(i, 8) * 4)
		R(x, y, w, 7, c); R(x + 1, y, w - 2, 1, up(c, 0.4)); R(x, y + 5, w, 2, dn(c, 0.45))
		for k in range(6): L(x + int(hsh(k, i, 2) * w), y + 1, x + int(hsh(k, i, 7) * w), y + 5, dn(c, 0.3) if k % 2 == 0 else up(c, 0.25))
		R(x + 6 + i * 2, y + 2, 7, 3, Color("#24303c")); R(x + 7 + i * 2, y + 2, 3, 1, Color("#8fb0c4")); E(x + w - 5, y + 4, 2.4, 2, Color("#23222a")); R(x, y + 3, 2, 2, Color("#ffe08a"))
	R(5, 4, 33, 4, up(Color(cols[4]), 0.22)); R(12, 4, 16, 3, Color("#24303c")); rust(2, 4, 42, 40, 0.16, 11)

func s_teahouse() -> void:
	new_im(72, 70)
	R(6, 26, 60, 40, Color("#8a5a35"))
	for k in range(6, 66, 6): R(k, 26, 1, 40, Color("#5f3b21")); R(k + 1, 26, 1, 40, Color("#a26c42"))
	R(6, 61, 60, 5, Color("#6b6560")); for k in range(6, 66, 8): R(k, 61, 1, 5, Color("#4d4844"))
	roof(3, 5, 66, 19, Color("#a8452f")); R(50, 1, 6, 9, Color("#7c848f")); R(49, 0, 8, 2, Color("#4b515c"))
	R(10, 37, 34, 17, Color("#2b1c12")); R(11, 38, 32, 15, Color("#f0bf66")); R(11, 38, 32, 5, Color("#ffdf9c")) # servis penceresi
	E(20, 47, 4.5, 5, Color("#c9ced6")); E(19, 45, 1.5, 2.5, Color("#ffffff")); R(17, 40, 7, 2, Color("#9aa2ad")); R(18, 38, 5, 2, Color("#b3341d")) # semaver
	for k in range(4): R(29 + k * 4, 48, 2, 4, Color("#b3341d")); P(29 + k * 4, 48, Color("#ffffff"))
	R(28, 45, 15, 1, Color("#8a5a35")); for k in range(4): R(29 + k * 3, 42, 2, 3, Color("#f6efdc"))
	R(8, 53, 38, 3, Color("#c58b52")); R(8, 55, 38, 1, Color("#7c5130"))
	awning(8, 30, 38, 7, Color("#c0392b"), Color("#f4ecd8"))
	R(50, 36, 12, 27, Color("#4a2e1a")); R(51, 37, 10, 26, Color("#2f6f63")); R(53, 39, 6, 8, Color("#ffd98a")); P(59, 51, Color("#e0b23a"))
	sign_board(36, 13, "ÇAY OCAĞI", Color("#f2dfc0"), Color("#7a2a1c"))

func s_booth() -> void:
	new_im(66, 58)
	var c := Color("#e2ddd0")
	R(5, 20, 56, 34, c); for k in range(8, 60, 5): R(k, 20, 1, 32, dn(c, 0.10))
	R(5, 50, 56, 4, Color("#6e7480")); roof(3, 6, 60, 13, Color("#2f6aa8"))
	window(11, 28, 22, 14); R(12, 36, 4, 6, Color("#7a4626")); R(20, 37, 9, 5, Color("#5a3a22"))
	R(41, 26, 14, 26, Color("#33485c")); R(42, 27, 12, 25, Color("#4d7ba6")); R(44, 29, 8, 11, Color("#ffd98a")); P(52, 42, Color("#f1e3c0"))
	sign_board(33, 11, "OTO GALERİ", Color("#1f3350"), Color("#ffd24d")); R(5, 20, 56, 2, Color(0.1, 0.07, 0.1, 0.35))
	box(56, 24, 7, 2, 6, Color("#c9ced6"))

func s_kantar() -> void:
	new_im(44, 50)
	var c := Color("#d9b36a")
	R(4, 18, 34, 29, c); R(4, 43, 34, 4, Color("#6b6560")); roof(2, 5, 38, 12, Color("#5a6472"))
	window(8, 24, 14, 11); R(26, 24, 10, 21, Color("#5a3a22")); R(27, 25, 8, 20, Color("#8a5a35")); R(4, 18, 34, 2, Color(0.1, 0.07, 0.1, 0.3))
	sign_board(21, 9, "KANTAR", Color("#f2dfc0"), Color("#3b2314"))
	R(8, 38, 13, 5, OUT); R(9, 39, 11, 3, Color("#2a0f0f")); for k in range(4): R(10 + k * 3, 40, 1, 1, Color("#ff4b3a"))

func s_trafo() -> void:
	new_im(46, 52)
	var c := Color("#b9b2a3")
	R(4, 14, 38, 34, c); roof(2, 4, 42, 9, Color("#7c8790")); R(4, 45, 38, 3, dn(c, 0.4))
	for q in [[7, 18], [24, 18]]:
		R(q[0], q[1], 15, 26, Color("#5c7a68")); R(q[0], q[1], 15, 1, Color("#86a693")); R(q[0] + 14, q[1], 1, 26, Color("#3f5749"))
		for k in range(5): R(q[0] + 3, q[1] + 17 + k * 2, 9, 1, Color("#33483c"))
	for y in range(9):
		R(14 - y / 2 + 9 - 1, 21 + y, y + 1, 1, Color("#ffd24d"))
	L(22, 23, 21, 26, OUT); L(21, 26, 23, 26, OUT); L(23, 26, 22, 29, OUT)

func s_tank() -> void:
	new_im(40, 60)
	var c := Color("#7fa3b8")
	for x in [7, 18, 30]: R(x, 30, 3, 27, Color("#6e7480")); R(x, 30, 1, 27, Color("#a3abb7"))
	L(9, 34, 30, 54, Color("#59606b")); L(30, 34, 9, 54, Color("#59606b")); R(5, 29, 30, 3, Color("#59606b"))
	drum(4, 3, 32, 27, c); rust(4, 6, 32, 24, 0.09, 12); text_c("SU", 20, 13, Color("#f4ecd8"))
	R(34, 6, 1, 50, Color("#c9ced6")); R(37, 6, 1, 50, Color("#c9ced6")); for k in range(8, 56, 4): R(34, k, 4, 1, Color("#c9ced6"))

func s_pole() -> void:
	new_im(32, 78)
	R(14, 3, 4, 72, Color("#7c5a3c")); R(14, 3, 1, 72, Color("#a37a54")); R(17, 3, 1, 72, Color("#543a25")); R(12, 73, 8, 3, Color("#8d8779"))
	R(3, 8, 26, 3, Color("#6a4a30")); R(3, 8, 26, 1, Color("#8f6a49")); R(6, 17, 20, 2, Color("#6a4a30"))
	for x in [4, 11, 20, 27]: R(x, 4, 2, 4, Color("#d9dee5")); P(x, 4, Color("#ffffff"))
	drum(19, 22, 9, 15, Color("#8d95a1")); R(13, 46, 6, 7, Color("#ffd24d")); L(16, 47, 15, 51, OUT)

func s_lamp() -> void:
	new_im(24, 50)
	var c := Color("#4f5866")
	R(5, 6, 3, 40, c); R(5, 6, 1, 40, Color("#8b96a6")); R(3, 42, 7, 5, dn(c, 0.15)); R(3, 42, 7, 1, Color("#8b96a6"))
	L(6, 6, 9, 3, c); R(8, 2, 9, 2, c); R(8, 2, 9, 1, Color("#8b96a6")); R(13, 3, 9, 4, Color("#39414d")); R(13, 3, 9, 1, Color("#8b96a6")); R(14, 6, 7, 2, Color("#fff1b8"))
	R(5, 30, 3, 2, Color("#e0a52a")); R(5, 34, 3, 2, Color("#e0a52a"))

func s_gate() -> void:
	new_im(92, 50)
	post(8, 14, 34, Color("#6e7480"), 4); post(79, 14, 34, Color("#6e7480"), 4)
	R(2, 2, 88, 27, OUT); R(3, 3, 86, 25, Color("#1f4a6e")); R(3, 3, 86, 2, Color("#4b84b0")); R(5, 6, 82, 1, Color("#f2dfc0")); R(5, 25, 82, 1, Color("#f2dfc0"))
	text_c("KOÇVADİSİ", 46, 9, Color("#ffd24d")); text_c("SANAYİ SİTESİ", 46, 18, Color("#f6efdc"))

func s_lotsign() -> void:
	new_im(114, 46)
	post(10, 16, 28, Color("#6e7480"), 3); post(100, 16, 28, Color("#6e7480"), 3)
	R(2, 2, 110, 20, OUT); R(3, 3, 108, 18, Color("#b3382c")); R(3, 3, 108, 1, Color("#e0705c"))
	text_c("İKİNCİ EL OTO PAZARI", 57, 10, Color("#fff3d0"))
	for k in range(5, 110, 6): P(k, 4, Color("#ffe08a")); P(k, 19, Color("#ffe08a"))
	R(4, 5, 1, 14, Color("#d6584a"))

func s_pennant() -> void:
	new_im(92, 44)
	post(2, 6, 37, Color("#a3abb7")); post(87, 6, 37, Color("#a3abb7"))
	var cols := ["#c0392b", "#f4ecd8", "#2f6aa8", "#ffd24d"]
	for i in range(84):
		var y: int = 8 + int(sin(float(i) / 84.0 * PI) * 7.0)
		P(4 + i, y, Color("#3d3f49"))
		if i % 8 < 5 and i > 2 and i < 80:
			var k: int = i % 8; var h: int = [2, 4, 6, 4, 2][k]
			R(4 + i, y + 1, 1, h, Color(cols[(i / 8) % 4]))

func s_billboard() -> void:
	new_im(70, 56)
	post(12, 34, 20, Color("#59606b"), 3); post(54, 34, 20, Color("#59606b"), 3)
	R(2, 2, 66, 34, OUT); R(3, 3, 64, 32, Color("#ffb23a")); R(3, 21, 64, 14, Color("#d8542c")); R(3, 20, 64, 1, Color("#ffd98a"))
	E(57, 15, 8, 9, Color("#ffe08a"))
	R(53, 10, 11, 20, Color("#23222a")); R(55, 7, 5, 3, Color("#b3382c")); R(53, 14, 11, 7, Color("#f4ecd8")); R(57, 15, 3, 5, Color("#c79a2e")); R(54, 11, 1, 18, Color("#59606b"))
	text("VADİ", 8, 9, Color("#7a2a1c")); text("MOTOR YAĞI", 5, 26, Color("#fff3d0"))

func s_direction() -> void:
	new_im(52, 42)
	post(23, 4, 36, Color("#6e7480"), 3)
	R(3, 4, 46, 12, Color("#1f6b45")); R(3, 4, 46, 1, Color("#57a87f")); text("HURDALIK", 6, 8, Color("#f6efdc"))
	R(3, 18, 46, 11, Color("#1f4a6e")); R(3, 18, 46, 1, Color("#4b84b0")); text("KASABA", 13, 21, Color("#f6efdc"))
	for k in range(4): R(43 + k, 7 + k, 1, 7 - k * 2, Color("#ffd24d")); R(8 - k, 20 + k, 1, 7 - k * 2, Color("#ffd24d"))

func s_truck() -> void: # kuş bakışı, araç sprite'larıyla aynı yön (burun sağda)
	new_im(96, 44)
	for x in [8, 20, 62, 78]: R(x, 1, 9, 42, Color("#1f1e24"))
	R(2, 4, 66, 36, Color("#5e7d57")); R(2, 4, 66, 2, Color("#8bab80")); R(2, 37, 66, 3, Color("#3e553a"))
	for x in range(8, 68, 10): R(x, 5, 1, 33, Color("#46613f")); R(x + 1, 5, 2, 33, Color("#6f9066"))
	for x in range(5, 66, 6): P(x, 5, Color("#e8dcc0")); P(x, 38, Color("#e8dcc0"))
	R(68, 8, 4, 28, Color("#2b2a31"))
	var c := Color("#c0552f")
	R(71, 5, 20, 34, c); R(91, 7, 2, 30, dn(c, 0.3)); R(71, 5, 20, 2, up(c, 0.35)); R(71, 36, 20, 3, dn(c, 0.3))
	R(84, 8, 5, 28, Color("#24303c")); R(85, 9, 2, 12, Color("#6f8ba0")); R(73, 9, 9, 26, up(c, 0.14)); R(75, 13, 5, 18, dn(c, 0.12))
	R(91, 8, 2, 5, Color("#ffe08a")); R(91, 31, 2, 5, Color("#ffe08a")); R(86, 2, 3, 3, Color("#2b2a31")); R(86, 39, 3, 3, Color("#2b2a31"))

func fence(w: int) -> void:
	new_im(w, 28)
	for x in range(2, w - 2):
		for y in range(6, 24):
			if (x + y) % 5 == 0 or (x - y + 100) % 5 == 0: P(x, y, Color(0.70, 0.74, 0.79, 0.86))
	R(1, 5, w - 2, 1, Color("#c9ced6")); R(1, 24, w - 2, 1, Color("#7c848f"))
	for x in range(1, w - 1, 20): post(x, 3, 24, Color("#8d95a1"))

func s_fence() -> void: fence(64)

func s_weeds() -> void:
	new_im(24, 16)
	for i in range(11):
		var x: int = 3 + int(hsh(i, 2, 1) * 17); var h: int = 5 + int(hsh(i, 3, 1) * 7)
		L(x, 14, x + int(hsh(i, 4, 1) * 5) - 2, 14 - h, [Color("#5a8a3c"), Color("#7aa34a"), Color("#456f34")][i % 3])
	for i in range(3): R(4 + i * 7, 3 + i % 2, 2, 2, Color("#ffd24d"))

# --- Işık dokuları ----------------------------------------------------------
func _lights() -> void:
	var g := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var d: float = Vector2(x - 63.5, y - 63.5).length() / 63.5
			g.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.7)))
	g.save_png("res://assets/ui/light_soft.png")
	var c := Image.create(160, 128, false, Image.FORMAT_RGBA8) # far: soldan sağa açılan yumuşak koni
	for y in range(128):
		for x in range(160):
			var t: float = x / 159.0
			var half: float = lerpf(0.13, 0.92, pow(t, 0.8))
			var s: float = clampf(1.0 - absf((y - 63.5) / 63.5) / half, 0.0, 1.0)
			c.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 0.75, s) * pow(1.0 - t, 1.25) * smoothstep(0.0, 0.04, t)))
	c.save_png("res://assets/ui/light_cone.png")
