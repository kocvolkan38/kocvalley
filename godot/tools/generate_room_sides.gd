extends "res://tools/generate_room_props.gd"
## Taşınabilen eşyaların yan (<ad>_l: önü sola bakar) ve arka (<ad>_b) görünüşleri. Sağa bakan hali oyunda aynalanır.
## Önce generate_room_props.gd çalışmış olmalı. Tabanın derinliği data/room_facings.json içine yazılır.
## Çalıştır: godot --headless --path . -s tools/generate_room_sides.gd

var out: Dictionary = {}
const BEDC := Color("#b8443a")

func _init() -> void:
	_sides(); _backs()
	FileAccess.open("res://data/room_facings.json", FileAccess.WRITE).store_string(JSON.stringify(out, " ", true))
	print("YAN VE ARKA GORUNUSLER ", out.size()); quit()

func _put(name: String, kind: String, solid: int) -> void:
	_outline(); im.save_png(DIR + name + "_" + kind + ".png")
	if not out.has(name): out[name] = {}
	out[name][kind] = solid * 2

## Yan duran kutu: w derinlik, l uzunluk (üstten), f yan yüzün yüksekliği. Ön yüz solda ince bir şerit olarak kalır.
func sbox(w: int, l: int, f: int, body: Color, slab: Color) -> void:
	new_im(w + 4, l + f + 4)
	R(2, 2, w, l, slab); R(2, 2, w, 1, up(slab, 0.45)); R(2, 2, 1, l, up(slab, 0.25)); R(w, 2, 2, l, dn(slab, 0.16)); R(3, 2 + l - 1, w - 2, 1, dn(slab, 0.2))
	R(2, 2 + l, w, f, body); R(2, 2 + l, w, 1, dn(body, 0.45)); R(2, 3 + l, 1, f - 1, up(body, 0.3)); R(w + 1, 3 + l, 1, f - 1, dn(body, 0.3)); R(2, l + f, w, 2, dn(body, 0.32))
	if w > 9 and f > 9: R(5, l + 5, w - 6, f - 8, dn(body, 0.12)); R(5, l + 5, w - 6, 1, dn(body, 0.35))

func _side_sofa(name: String, c: Color, seats: int, trim: bool = false) -> void:
	var l: int = 8 + seats * 11; new_im(29, l + 12)
	R(17, 2, 9, l + 4, c); R(17, 2, 9, 2, up(c, 0.35)); R(24, 4, 2, l + 2, dn(c, 0.3)); if trim: R(25, 2, 1, l + 4, Color("#c89a3c"))
	for k in range(seats): cushion(4, 7 + k * 11, 13, 10, up(c, 0.2)); cushion(16, 7 + k * 11, 6, 10, up(c, 0.06))
	cushion(3, 2, 20, 6, c); cushion(3, l - 1, 20, 6, c); R(3, l + 5, 22, 5, dn(c, 0.28)); R(4, l + 9, 3, 2, WALNUT); R(21, l + 9, 3, 2, WALNUT)
	if seats > 1: cushion(13, 9, 6, 6, Color("#e6b83c"))
	_put(name, "l", l - 2)

func _sides() -> void:
	# Yatak: başı sağda, ayak ucu solda
	new_im(56, 42); R(48, 2, 5, 34, WALNUT); R(48, 2, 5, 1, up(WALNUT, 0.45)); R(48, 2, 1, 34, up(WALNUT, 0.2)); R(4, 5, 44, 26, Color("#f4ecd8")); cushion(38, 7, 9, 10, Color("#ffffff")); cushion(38, 19, 9, 10, Color("#ffffff"))
	R(3, 5, 31, 26, BEDC); R(32, 5, 3, 26, Color("#f4ecd8")); R(31, 5, 1, 26, dn(BEDC, 0.3))
	for y in range(6, 31):
		for x in range(4, 31):
			if (x + y) % 8 == 0 or (x - y + 80) % 8 == 0: P(x, y, up(BEDC, 0.28))
			elif (x + y) % 8 == 4 and (x - y + 80) % 8 == 4: P(x, y, Color("#e6b83c"))
	R(3, 31, 32, 5, dn(BEDC, 0.3)); R(35, 31, 13, 4, dn(Color("#f4ecd8"), 0.22)); R(4, 36, 3, 3, WALNUT); R(50, 36, 3, 3, WALNUT); _put("i_bed", "l", 30)
	# Yarış arabası yatak: burnu solda
	var c := Color("#d3392d"); new_im(60, 44); R(4, 8, 48, 24, c); R(4, 8, 48, 2, up(c, 0.35)); R(2, 10, 3, 24, dn(c, 0.12)); R(51, 3, 6, 32, dn(c, 0.15)); R(51, 3, 6, 1, up(c, 0.45)); R(20, 11, 30, 18, Color("#f4ecd8")); cushion(41, 13, 8, 14, Color("#ffffff")); R(20, 11, 18, 18, Color("#2f5fa8")); R(37, 11, 2, 18, CREAM)
	for y in range(11, 29): for x in range(22, 34): if (x / 4 + y / 4) % 2 == 0: P(x, y, Color("#f4f0e6"))
	R(5, 16, 14, 2, CREAM); R(5, 20, 14, 2, CREAM); R(3, 32, 50, 6, dn(c, 0.22)); R(3, 11, 2, 5, Color("#ffe08a")); R(3, 26, 2, 5, Color("#ffe08a")); R(3, 33, 4, 2, Color("#ffe08a")); for x in [14, 43]: wheel(x, 37, 4.6)
	E(29, 34.5, 3, 2.6, Color("#ffffff")); _put("i_carbed", "l", 30)
	_side_sofa("i_sofa", Color("#5f86a0"), 2); _side_sofa("i_sofalux", Color("#7a3a4a"), 3, true); _side_sofa("i_armchair", Color("#5a7a4a"), 1)
	# Kutu biçimli ev eşyaları
	sbox(12, 10, 11, WALNUT, up(WALNUT, 0.24)); im.blend_rect(_lamp(), Rect2i(0, 0, 16, 16), Vector2i(0, 0)); _put("i_nightstand", "l", 10)
	sbox(15, 22, 12, WALNUT, up(WALNUT, 0.24)); R(6, 3, 9, 17, Color("#5c4232")); R(6, 3, 9, 1, up(Color("#5c4232"), 0.4)); R(4, 5, 3, 14, Color("#1d2a33")); R(4, 6, 1, 11, Color("#8fc8d0")); R(6, 20, 9, 3, dn(Color("#5c4232"), 0.4)); L(11, 4, 14, 0, STEEL); _put("i_tv", "l", 21)
	sbox(15, 32, 11, Color("#3a3440"), up(Color("#3a3440"), 0.24)); R(8, 2, 4, 27, Color("#1a1a20")); R(7, 3, 1, 25, Color("#5aa6e0")); R(11, 3, 1, 25, Color("#3a3a46")); R(8, 29, 4, 5, dn(Color("#1a1a20"), 0.2)); R(12, 14, 3, 4, DARK); _put("i_bigtv", "l", 30)
	sbox(18, 40, 17, Color("#6f9a86"), Color("#e6ddca")); R(4, 5, 11, 12, Color("#2b2d33")); for q in [[7, 8], [12, 8], [7, 13], [12, 13]]: E(q[0], q[1], 1.8, 1.4, Color("#6e7480")); P(q[0], q[1], Color("#e8743a"))
	R(9, 4, 7, 7, Color("#c8402f")); R(9, 4, 7, 1, Color("#f08a6a")); R(5, 21, 11, 10, Color("#aeb6c0")); R(6, 23, 8, 6, Color("#76808c")); R(15, 25, 3, 1, STEEL); R(13, 25, 1, 3, STEEL); E(10, 36, 3.6, 2.6, Color("#e8c078")); R(16, 33, 2, 6, Color("#58a06a")); _put("i_kitchen", "l", 40)
	sbox(17, 13, 27, Color("#dfe4e7"), Color("#ffffff")); R(2, 25, 17, 1, Color("#8a949e")); R(1, 19, 1, 4, STEEL); R(1, 28, 1, 7, STEEL); _put("i_fridge", "l", 14)
	sbox(17, 15, 16, Color("#d2d7db"), Color("#eef1f3")); for q in [[7, 6], [14, 6], [7, 12], [14, 12]]: E(q[0], q[1], 2.4, 1.8, Color("#3a3d45")); R(1, 20, 1, 6, STEEL)
	_put("i_oven", "l", 16)
	new_im(12, 14); R(3, 4, 6, 8, Color("#c9ced6")); R(3, 4, 6, 1, Color("#ffffff")); R(8, 5, 1, 7, Color("#8a919e")); R(5, 1, 3, 4, Color("#e0b070")); R(5, 1, 3, 1, Color("#b87a3a")); R(2, 7, 1, 2, Color("#d0452f")); _put("i_toaster", "l", 6)
	new_im(15, 18); R(4, 2, 9, 14, Color("#3a3d45")); R(4, 2, 9, 3, Color("#d0452f")); R(4, 2, 9, 1, Color("#f07a62")); R(2, 5, 4, 2, STEEL); R(2, 14, 11, 2, STEEL); R(2, 11, 3, 3, CREAM); R(12, 5, 1, 9, Color("#26282e")); _put("i_espresso", "l", 6)
	_side_table(); _side_shelf("i_bookshelf", 13, 24, 30, WALNUT, "book"); _side_shelf("i_partsrack", 13, 28, 32, Color("#4f6f9a"), "box"); _side_shelf("i_modelcase", 13, 28, 32, Color("#5a3222"), "")
	sbox(17, 26, 13, WALNUT, WALNUT); R(3, 2, 15, 25, DARK); R(4, 3, 13, 21, Color("#2a86b8")); R(4, 3, 13, 3, Color("#6cc4e0")); for q in [[6, 9, "#ff8a3c"], [11, 13, "#ffe04a"], [7, 18, "#ff5a7a"]]: R(q[0], q[1], 4, 2, Color(q[2])); P(q[0] + 4, q[1], Color(q[2])); P(q[0], q[1], OUT)
	for k in range(3): L(14, 7 + k * 6, 15, 11 + k * 6, Color("#4fae5a")); R(4, 24, 13, 3, Color("#1f5f86")); R(4, 27, 13, 1, OUT)
	_put("i_aquarium", "l", 24)
	new_im(28, 40); for r in range(5): for k in range(2 - r % 2 * 0): var x: int = 3 + k * 10; plank(x, 4 + r * 5, 11, 5, Color("#8a5a35")); E(x + 1, 6 + r * 5, 1.4, 2.2, Color("#e0b478"))
	for k in range(2): R(3 + k * 10, 29, 10, 8, Color("#7a4c2c")); E(8 + k * 10, 33, 4.4, 3.8, Color("#8a5a35")); E(8 + k * 10, 33, 3.2, 2.7, Color("#e0b478")); E(8 + k * 10, 33, 1.4, 1.2, Color("#b98350"))
	_put("z_woodpile", "l", 28)
	# Yeni ev eşyaları
	new_im(20, 36); R(2, 3, 14, 23, WOOD); R(2, 3, 14, 1, up(WOOD, 0.45)); R(2, 3, 1, 23, up(WOOD, 0.3)); R(2, 26, 14, 3, dn(WOOD, 0.35)); legs(3, 29, 12, 5, WALNUT); R(5, 6, 6, 8, Color("#d0452f")); R(6, 5, 6, 8, Color("#3f86c4")); E(9, 19, 3, 2.4, Color("#ffffff")); E(9, 19, 1.8, 1.4, Color("#b3441d")); _put("i_coffeetable", "l", 24)
	new_im(20, 48); for y in [2, 28]: R(3, y, 12, 6, up(Color("#4a2f22"), 0.2)); R(3, y, 12, 1, up(Color("#4a2f22"), 0.5)); R(3, y + 6, 12, 11, Color("#4a2f22")); R(3, y + 6, 1, 11, Color("#26242c")); R(14, y + 6, 1, 11, dn(Color("#4a2f22"), 0.4))
	R(3, 19, 13, 9, Color("#3a3d45")); R(3, 19, 13, 1, up(STEEL, 0.4)); R(2, 20, 1, 7, Color("#7df0a8")); R(6, 22, 7, 1, STEEL); R(3, 44, 12, 1, OUT); _put("i_stereo", "l", 34)
	sbox(20, 15, 33, Color("#2f5fa8"), up(Color("#2f5fa8"), 0.25)); R(2, 2, 3, 15, Color("#ffd24d")); R(1, 26, 5, 3, up(Color("#2f5fa8"), 0.4)); R(2, 24, 1, 3, Color("#d0452f")); L(6, 46, 18, 22, Color("#ef4fb0")); L(8, 46, 20, 22, Color("#ffd24d")); R(2, 18, 1, 8, Color("#e07a3a")); _put("i_arcade", "l", 16)
	new_im(28, 46); R(5, 3, 17, 29, WALNUT); R(5, 3, 17, 1, up(WALNUT, 0.45)); R(7, 5, 13, 25, Color("#3f8a4a")); R(7, 17, 13, 1, CREAM); for k in range(6): R(3, 7 + k * 4, 21, 1, Color("#dfe3e6")); R(2 if k % 2 else 23, 6 + k * 4, 2, 3, OUT); for x in [10, 15]: R(x, 6 + k * 4, 2, 3, Color("#d0452f") if k % 2 == 0 else Color("#3f86c4"))
	R(5, 32, 17, 5, dn(WALNUT, 0.2)); legs(6, 37, 15, 6, WALNUT); _put("i_foosball", "l", 34)
	sbox(15, 22, 15, Color("#a5683a"), up(Color("#a5683a"), 0.24)); R(4, 4, 11, 13, Color("#5a3222")); E(9, 10, 4, 4.4, Color("#1d1c22")); E(9, 10, 1.4, 1.5, Color("#d0452f")); L(14, 5, 10, 8, Color("#dfe3e6")); R(2, 27, 1, 9, Color("#d0452f")); _put("i_turntable", "l", 22)
	sbox(16, 26, 17, Color("#b98350"), up(Color("#b98350"), 0.24)); R(14, 6, 4, 18, dn(Color("#b98350"), 0.35)); R(13, 7, 1, 16, Color("#a9d8e4")); R(5, 5, 3, 4, Color("#d8637a")); R(6, 21, 2, 5, Color("#58b6a8")); _put("i_dresser", "l", 25)
	new_im(28, 42); R(4, 7, 3, 27, STEEL); R(5, 5, 2, 32, Color("#dfe3e6")); for q in [[2, 8, 3], [5, 8, 3], [31, 8, 3], [34, 8, 3]]: R(2, q[0] + 1, q[1], q[2], Color("#2b2a31")); R(2, q[0] + 1, q[1], 1, Color("#565560"))
	cushion(8, 14, 17, 12, Color("#b3301f")); R(16, 14, 1, 12, dn(Color("#b3301f"), 0.4)); R(9, 26, 2, 5, STEEL); R(22, 26, 2, 5, STEEL); _put("i_weights", "l", 26)
	var w := Color("#6f3f26"); sbox(12, 10, 38, w, up(w, 0.24)); R(2, 27, 12, 1, up(w, 0.25)); R(2, 40, 12, 1, up(w, 0.25)); R(1, 16, 1, 7, CREAM); _put("i_grandclock", "l", 11)
	# Tamirhane ve garaj
	sbox(16, 34, 13, Color("#5d6672"), WOOD); for y in range(6, 34, 5): R(3, y, 14, 1, dn(WOOD, 0.14)); R(5, 5, 9, 8, Color("#4a525e")); R(5, 5, 9, 1, STEEL); R(6, 18, 2, 8, STEEL); E(12, 22, 2.4, 2.4, STEEL); E(12, 22, 1.2, 1.2, DARK); R(5, 29, 7, 3, Color("#e6b83c")); R(4, 39, 12, 7, Color("#d0452f")); R(4, 39, 12, 1, up(Color("#d0452f"), 0.4))
	_put("i_workbench", "l", 33)
	var r := Color("#c8402f"); sbox(13, 14, 17, r, up(r, 0.2)); R(4, 4, 9, 10, DARK); L(5, 5, 9, 12, STEEL); L(8, 5, 12, 11, Color("#e6b83c")); for k in range(4): R(1, 19 + k * 3, 1, 1, CREAM); E(4, 33, 1.8, 1.8, DARK); E(12, 33, 1.8, 1.8, DARK)
	_put("ind_toolcart", "l", 15)
	new_im(24, 36); E(11, 26, 8.4, 7, r); E(11, 25, 6, 4.6, up(r, 0.22)); E(11, 26, 2, 1.8, dn(r, 0.4)); R(5, 6, 13, 13, Color("#4a4f5a")); for y in range(7, 19, 2): R(5, y, 13, 1, STEEL); E(16, 10, 5, 6, Color("#2b2b33")); E(16, 10, 2, 2.4, STEEL); R(4, 32, 3, 3, DARK); R(16, 32, 3, 3, DARK)
	_put("ind_compressor", "l", 18)
	new_im(18, 36); R(4, 4, 9, 18, Color("#3f86c4")); R(4, 4, 9, 1, up(Color("#3f86c4"), 0.4)); R(6, 6, 5, 4, STEEL); R(7, 22, 3, 11, STEEL); R(5, 32, 7, 2, OUT); for q in [[2, 6], [13, 6], [2, 17], [13, 17]]: R(q[0], q[1], 2, 4, DARK)
	_put("ind_jack", "l", 18)
	sbox(17, 30, 14, WOOD, up(WOOD, 0.25)); R(6, 6, 6, 9, Color("#ffffff")); R(7, 8, 4, 1, Color("#9aa4ac")); R(7, 10, 3, 1, Color("#9aa4ac")); R(11, 24, 4, 5, Color("#d0452f")); L(12, 21, 12, 24, Color("#3f86c4")); L(14, 20, 14, 24, Color("#e6b83c")); _put("i_desk", "l", 29)
	var dl := Color("#5a3222"); sbox(18, 36, 15, dl, up(dl, 0.24)); R(2, 37, 18, 1, Color("#c89a3c")); R(17, 11, 4, 16, Color("#26242c")); R(17, 11, 4, 1, Color("#5a5666")); R(6, 24, 6, 9, Color("#ffffff")); R(6, 5, 5, 5, Color("#2f7d5a")); R(8, 10, 1, 3, Color("#c89a3c")); _put("i_desklux", "l", 35)
	new_im(19, 20); R(7, 2, 10, 12, Color("#d8d3c6")); R(7, 2, 10, 1, Color("#ffffff")); R(5, 3, 2, 10, Color("#c4bdae")); R(5, 4, 1, 8, Color("#7df9ff")); R(9, 14, 6, 1, Color("#a8a294")); R(2, 6, 3, 11, Color("#c4bdae")); for k in range(4): P(3, 8 + k * 2, Color("#7a7468"))
	_put("i_pc", "l", 6)
	new_im(18, 18); R(11, 2, 2, 12, Color("#33363f")); R(10, 3, 1, 10, Color("#7df9ff")); R(3, 4, 8, 11, Color("#5a5f6b")); R(4, 6, 5, 7, Color("#8a919e")); _put("i_laptop", "l", 6)
	sbox(15, 22, 22, r, up(r, 0.25)); R(5, 4, 5, 7, Color("#3f86c4")); R(8, 15, 5, 5, Color("#e6b83c")); for k in range(5): R(1, 27 + k * 4, 1, 2, CREAM); E(5, 46, 2, 2, DARK); E(14, 46, 2, 2, DARK)
	_put("i_cabinet", "l", 23)
	sbox(14, 14, 28, Color("#dfe4e7"), Color("#ffffff")); for k in range(4): R(1, 20 + k * 2, 1, 1, Color("#8a949e"))
	_put("i_heater", "l", 14)
	# Çay köşesi: tezgah arkada, koltuk önde
	var gr := Color("#5a7a4a"); new_im(29, 60); R(8, 2, 16, 18, Color("#e6ddca")); R(8, 2, 16, 1, Color("#ffffff")); R(8, 20, 16, 8, Color("#8a5a35")); R(12, 4, 8, 8, Color("#c9ced6")); R(12, 4, 8, 1, Color("#ffffff")); for k in range(3): R(11 + k * 4, 14, 2, 3, Color("#b3441d")); P(11 + k * 4, 14, CREAM)
	R(17, 27, 9, 26, gr); R(17, 27, 9, 1, up(gr, 0.4)); cushion(5, 31, 13, 9, up(gr, 0.2)); cushion(5, 41, 13, 9, up(gr, 0.2)); cushion(3, 26, 20, 5, gr); cushion(3, 48, 20, 5, gr); R(3, 53, 22, 4, dn(gr, 0.3)); _put("i_coffee", "l", 50)
	new_im(16, 46); R(6, 2, 4, 26, Color("#1a1626")); R(5, 3, 1, 24, Color("#ff42e2")); R(6, 28, 4, 5, dn(Color("#1a1626"), 0.3)); for y in [18, 30]: R(7, y + 4, 2, 9, STEEL); R(4, y + 12, 8, 2, DARK)
	_put("i_neoncorner", "l", 28)
	var yl := Color("#e0a030"); sbox(15, 18, 16, yl, up(yl, 0.3)); R(1, 22, 1, 5, Color("#ff7a4a")); R(11, 0, 6, 8, up(Color("#4a7a52"), 0.2)); R(11, 6, 6, 18, Color("#4a7a52")); R(11, 6, 1, 18, up(Color("#4a7a52"), 0.4)); R(4, 8, 6, 7, DARK); R(4, 10, 1, 3, Color("#3fae7a")); E(5, 36, 2, 2, DARK); E(14, 36, 2, 2, DARK); _put("i_gaswelder", "l", 18)
	sbox(15, 14, 17, r, up(r, 0.35)); R(9, 0, 3, 12, DARK); R(8, 1, 1, 9, Color("#58e08a")); R(0, 11, 6, 15, Color("#2b2b33")); R(1, 11, 1, 15, Color("#565560")); R(5, 17, 3, 3, STEEL); _put("i_balancer", "l", 14)
	new_im(18, 46); var py := Color("#e6b83c"); R(4, 3, 9, 6, py); R(4, 3, 9, 1, up(py, 0.45)); R(5, 9, 7, 31, py); R(5, 9, 1, 31, up(py, 0.4)); R(11, 9, 1, 31, dn(py, 0.4)); for y in range(12, 38, 5): P(8, y, OUT); R(2, 28, 13, 4, STEEL); R(2, 28, 13, 1, up(STEEL, 0.45)); R(2, 40, 13, 3, DARK)
	_put("i_press", "l", 14)
	new_im(24, 46); R(8, 3, 6, 36, r); R(8, 3, 1, 36, up(r, 0.4)); R(13, 3, 1, 36, dn(r, 0.4)); R(7, 2, 8, 4, up(r, 0.2)); R(10, 6, 2, 8, STEEL); R(4, 14, 14, 13, Color("#7c8592")); R(4, 14, 14, 3, Color("#b03a2c")); R(4, 14, 14, 1, up(Color("#b03a2c"), 0.5)); for k in range(3): R(6 + k * 4, 19, 2, 6, dn(STEEL, 0.4))
	R(3, 38, 4, 4, r); R(15, 38, 4, 4, r); E(5, 43, 1.8, 1.8, DARK); E(17, 43, 1.8, 1.8, DARK); _put("i_crane", "l", 18)
	for q in [["i_trophy1", 14, 34, 24, "#8a5a35"], ["i_trophy2", 14, 44, 44, "#6b3f2a"], ["i_trophy3", 15, 60, 68, "#2a2f3c"]]: var tc := Color(q[4]); sbox(q[1], q[2], q[3], tc, up(tc, 0.24)); R(1, q[2] + 5, 1, q[3] - 9, Color("#ffd98a")); _put(q[0], "l", q[2])
	sbox(16, 26, 34, Color("#8a5230"), up(Color("#8a5230"), 0.3)); R(1, 40, 1, 5, Color("#e6b83c")); R(1, 51, 1, 2, Color("#e6b83c")); _put("i_wardrobe", "l", 26)
	new_im(12, 46); R(4, 3, 4, 34, Color("#c89a3c")); R(4, 3, 4, 1, up(Color("#c89a3c"), 0.5)); R(3, 5, 1, 30, Color("#bfe6f2")); R(2, 38, 8, 3, WALNUT); R(7, 5, 1, 32, dn(Color("#c89a3c"), 0.4)); _put("i_standmirror", "l", 10)
	new_im(18, 32); var pc := Color("#4f6f9a"); cushion(3, 3, 11, 20, up(pc, 0.16)); R(3, 23, 11, 5, dn(pc, 0.18)); for y in [8, 13, 18]: P(8, y, dn(pc, 0.4)); R(4, 28, 2, 2, WALNUT); R(11, 28, 2, 2, WALNUT)
	_put("i_ottoman", "l", 20)

func _lamp() -> Image:
	var keep := im; new_im(16, 16); R(8, 7, 1, 5, Color("#c89a3c")); for k in range(6): R(6 - k / 2, 1 + k, 5 + (k / 2) * 2, 1, Color("#f0c878"))
	var l := im; im = keep; return l
func _side_table() -> void:
	new_im(40, 52); var c := Color("#b98350")
	for y in [9, 23]: R(2, y, 9, 9, up(WOOD, 0.15)); R(2, y, 2, 9, up(WOOD, 0.4)); R(28, y, 9, 9, up(WOOD, 0.15)); R(35, y, 2, 9, dn(WOOD, 0.2)); R(3, y + 9, 1, 4, WALNUT); R(35, y + 9, 1, 4, WALNUT)
	R(9, 3, 21, 34, c); R(9, 3, 21, 1, up(c, 0.5)); R(9, 3, 1, 34, up(c, 0.3)); R(9, 37, 21, 3, dn(c, 0.3)); legs(10, 40, 19, 7, WALNUT); E(19, 20, 4, 4.4, Color("#7a4a2a")); for q in [[17, 17, "#d0452f"], [20, 19, "#e6b83c"], [17, 21, "#5a9a48"]]: R(q[0], q[1], 4, 3, Color(q[2]))
	E(13, 13, 2, 2.2, CREAM); E(26, 27, 2, 2.2, CREAM); _put("i_dining", "l", 38)
func _side_shelf(name: String, w: int, l: int, f: int, c: Color, kind: String) -> void:
	sbox(w, l, f, c, up(c, 0.26)); for k in range(4): R(1, l + 4 + k * (f - 4) / 4, 2, (f - 4) / 4 - 2, g(k, 3) if kind != "" else Color("#bfe6f2"))
	if kind == "book": R(6, 6, 6, 9, Color("#d0452f")); R(6, 6, 6, 1, CREAM); E(9, 20, 2.4, 2, Color("#e6b83c"))
	if kind == "box": R(4, 6, 9, 8, Color("#b98a4a")); R(4, 6, 9, 1, up(Color("#b98a4a"), 0.4)); R(5, 18, 8, 7, Color("#b98a4a")); R(5, 18, 8, 1, up(Color("#b98a4a"), 0.4))
	_put(name, "l", l)

# --- Arka görünüş: ön resim aynalanır, yüzü düz arkalıkla kapanır --------------
func _backs() -> void:
	var W := up(WALNUT, 0.06)
	for q in [["nightstand", 16, W], ["sofa", 4, Color("#5f86a0")], ["sofalux", 4, Color("#7a3a4a")], ["armchair", 4, Color("#5a7a4a")], ["tv", 7, Color("#4a3428")], ["bigtv", 3, Color("#2a2a32")], ["kitchen", 22, Color("#6f9a86")],
		["fridge", 7, Color("#b4bdc4")], ["oven", 11, Color("#b4bdc4")], ["toaster", 5, Color("#aab0ba")], ["espresso", 5, Color("#3a3d45")], ["bookshelf", 4, WALNUT], ["partsrack", 4, Color("#4f6f9a")], ["modelcase", 4, Color("#5a3222")],
		["stereo", 5, Color("#4a2f22")], ["arcade", 9, Color("#2f5fa8")], ["turntable", 17, Color("#a5683a")], ["dresser", 3, Color("#b98350")], ["grandclock", 5, Color("#6f3f26")], ["desk", 17, WOOD], ["desklux", 18, Color("#5a3222")],
		["pc", 3, Color("#d8d3c6")], ["laptop", 3, Color("#4a4e59")], ["cabinet", 8, Color("#c8402f")], ["heater", 6, Color("#c4ccd2")], ["neoncorner", 3, Color("#2a2438")], ["balancer", 20, Color("#c8402f")], ["wardrobe", 7, Color("#8a5230")], ["standmirror", 4, Color("#a5782c")]]:
		call("s_" + q[0]); _panel(q[1], q[2], q[0] in ["bookshelf", "wardrobe", "dresser", "desk", "desklux", "modelcase"]); _put("i_" + q[0], "b", 0)
	for q in [["i_trophy1", 5, "#8a5a35"], ["i_trophy2", 5, "#6b3f2a"], ["i_trophy3", 5, "#2a2f3c"], ["ind_toolcart", 6, "#c8402f"]]:
		im = Image.load_from_file(ProjectSettings.globalize_path(DIR + q[0] + ".png")); im.convert(Image.FORMAT_RGBA8)
		for y in range(im.get_height()): for x in range(im.get_width()): if im.get_pixel(x, y).is_equal_approx(OUT) and _edge(x, y): im.set_pixel(x, y, Color(0, 0, 0, 0))
		_panel(q[1], Color(q[2]), true); _put(q[0], "b", 0)
	# Yatakların başlığı öne gelir
	s_bed(); im.flip_y(); R(0, 0, 38, 5, Color(0, 0, 0, 0)); for x in range(38): for y in range(5): im.set_pixel(x, y, Color(0, 0, 0, 0))
	R(3, 34, 31, 2, Color("#f4ecd8")); R(2, 34, 33, 13, WALNUT); R(2, 34, 33, 2, up(WALNUT, 0.4)); for k in [8, 16, 24]: R(k, 37, 1, 9, dn(WALNUT, 0.3)); R(2, 46, 33, 1, dn(WALNUT, 0.45))
	_put("i_bed", "b", 40)
	s_carbed(); im.flip_y(); var c := Color("#d3392d"); R(3, 44, 35, 9, dn(c, 0.12)); R(2, 42, 37, 4, up(c, 0.1)); R(2, 42, 37, 1, up(c, 0.45)); R(6, 48, 8, 3, Color("#ff7a5a")); R(27, 48, 8, 3, Color("#ff7a5a")); R(15, 48, 11, 4, Color("#f4f0e6")); R(17, 49, 7, 2, OUT); R(3, 52, 35, 1, dn(c, 0.5)); _put("i_carbed", "b", 44)

func _edge(x: int, y: int) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = Vector2i(x, y) + d
		if q.x < 0 or q.y < 0 or q.x >= im.get_width() or q.y >= im.get_height() or im.get_pixel(q.x, q.y).a < 0.5: return true
	return false
func _panel(top: int, c: Color, boards: bool) -> void:
	im.flip_x(); var src: Image = im.duplicate(); var w := im.get_width(); var h := im.get_height()
	var solid := func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < w and y < h and src.get_pixel(x, y).a > 0.5
	for x in range(w):
		for y in range(top, h):
			if not solid.call(x, y): continue
			var p := c
			if not solid.call(x - 1, y): p = up(c, 0.26)
			elif not solid.call(x + 1, y): p = dn(c, 0.34)
			elif y == top: p = dn(c, 0.38)
			elif not solid.call(x, y + 1) or not solid.call(x, y + 2): p = dn(c, 0.4)
			elif boards and x % 8 == 0: p = dn(c, 0.24)
			elif not solid.call(x, y - 1): p = up(c, 0.35)
			im.set_pixel(x, y, p)
