extends "res://tools/pixel_kit.gd"
## Dünya haritası: eskitilmiş kağıt üstünde altı bölgenin küçük çizimleri (396x200, 2 kat gösterilir).
## Çalıştırma: godot --headless --path . -s tools/generate_world_map.gd

const W := 396
const H := 200
var road: Array = []

func _initialize() -> void:
	new_im(W, H)
	for y in range(H):
		for x in range(W):
			var n: float = sin(x * 0.05 + sin(y * 0.07) * 2.0) + sin(y * 0.06 + x * 0.02)
			var c := Color("#8fb866") if n > 0.9 else (Color("#84ad5e") if n > -0.6 else Color("#7aa257"))
			if hsh(x, y) > 0.965: c = up(c, 0.18)
			elif hsh(y, x) > 0.97: c = dn(c, 0.14)
			im.set_pixel(x, y, c)
	_river(); _roads(); _forest()
	_home(71, 84); _town(182, 50); _yard(293, 80); _valley(182, 146); _junk(333, 144); _track(128, 110); _strip(81, 152)
	_edge()
	im.save_png("res://assets/sprites/world_map.png"); print("HARITA TAMAM"); quit()

func band(p: Array, w: int, c: Color, wob: float = 0.0) -> void:
	for i in range(p.size() - 1):
		var a := Vector2(p[i][0], p[i][1]); var b := Vector2(p[i + 1][0], p[i + 1][1]); var n: int = int(a.distance_to(b))
		for k in range(n + 1):
			var q := a.lerp(b, float(k) / n); q.y += sin(q.x * 0.11) * wob
			E(q.x, q.y, w, w, c)
func _river() -> void:
	var p := [[0, 180], [60, 172], [120, 180], [230, 170], [270, 118], [262, 60], [280, 0]]
	band(p, 9, Color("#5f8a4a"), 2.0); band(p, 7, Color("#d9c27e"), 2.0); band(p, 6, Color("#3f8fbf"), 2.0); band(p, 3, Color("#5aaad4"), 2.0)
	for k in range(60):
		var x: int = int(hsh(k, 5) * W); var y: int = int(hsh(k, 9) * H)
		if im.get_pixel(x, y).is_equal_approx(Color("#5aaad4")): R(x, y, 4, 1, Color("#a9dcee"))
func _roads() -> void:
	for p in [[[71, 92], [120, 74], [182, 66]], [[182, 66], [240, 78], [293, 92]], [[293, 92], [326, 118], [333, 150]], [[182, 66], [190, 110], [182, 152]], [[71, 92], [96, 136], [182, 152]], [[182, 152], [252, 140], [293, 92]], [[142, 144], [134, 132], [130, 120]], [[92, 128], [88, 140], [84, 148]]]:
		band(p, 4, Color("#4a4038")); road.append(p)
	for p in road: band(p, 3, Color("#6b6a72"))
	for p in road:
		for i in range(p.size() - 1):
			var a := Vector2(p[i][0], p[i][1]); var b := Vector2(p[i + 1][0], p[i + 1][1])
			for k in range(int(a.distance_to(b) / 7.0)):
				var q := a.lerp(b, (k + 0.5) * 7.0 / a.distance_to(b)); R(int(q.x) - 1, int(q.y), 3, 1, Color("#f0d060"))
func clear(x: int, y: int) -> bool:
	for q in [[71, 84, 44, 30], [182, 50, 50, 34], [293, 80, 50, 32], [182, 146, 50, 30], [333, 144, 44, 30], [128, 108, 34, 22], [81, 150, 42, 18]]:
		if absi(x - q[0]) < q[2] and absi(y - q[1]) < q[3]: return false
	for d in [[0, 0], [-6, 0], [6, 0], [0, 4], [0, -10]]:
		var c := im.get_pixel(clampi(x + d[0], 0, W - 1), clampi(y + d[1], 0, H - 1))
		if c.b > 0.5 or absf(c.r - c.g) < 0.06: return false
	return true
func _forest() -> void:
	for y in range(16, H - 8, 7):
		for k in range(46):
			var x: int = 8 + int(hsh(k, y) * (W - 16)); var yy: int = y + int(hsh(y, k) * 6)
			if hsh(k * 3, y) < 0.42 or not clear(x, yy): continue
			tree(x, yy, hsh(k, y * 2) > 0.6)
func tree(x: int, y: int, pine: bool) -> void:
	E(x, y + 1, 4, 1.4, Color(0.1, 0.18, 0.08, 0.35))
	R(x, y - 2, 1, 3, Color("#5a3a22"))
	if pine:
		for k in range(4): R(x - k, y - 10 + k * 2, k * 2 + 1, 2, Color("#2f6b45") if k % 2 == 0 else Color("#3f8054"))
	else: E(x, y - 6, 4, 3.6, OUT); E(x, y - 6, 3.2, 2.9, Color("#4f8f46")); E(x - 1, y - 7, 1.6, 1.4, Color("#79b45e"))
func house(x: int, y: int, w: int, h: int, roof: Color, wall: Color, door: Color = Color("#6b4025")) -> void: ## y: taban
	E(x + w / 2.0, y, w * 0.6, 2, Color(0.1, 0.1, 0.08, 0.35)); R(x - 1, y - h, w + 2, h + 1, OUT); R(x, y - h, w, h, wall); R(x + w - 2, y - h, 2, h, dn(wall, 0.18))
	var rh: int = maxi(4, h - 1); R(x - 3, y - h - rh, w + 6, rh + 1, OUT); R(x - 2, y - h - rh + 1, w + 4, rh - 1, roof); R(x - 2, y - h - rh + 1, w + 4, 1, up(roof, 0.4))
	for k in range(2, rh - 1, 2): R(x - 2, y - h - rh + 1 + k, w + 4, 1, dn(roof, 0.2))
	R(x + w / 2 - 1, y - 5, 3, 5, door); R(x + 2, y - 5, 2, 2, Color("#ffe08a")); R(x + w - 5, y - 5, 2, 2, Color("#ffe08a"))
func ground(x: int, y: int, rx: float, ry: float, c: Color) -> void: E(x, y, rx, ry, dn(c, 0.25)); E(x, y - 1, rx - 1, ry - 1, c)
func car(x: int, y: int, c: Color) -> void: R(x, y, 9, 4, OUT); R(x + 1, y, 7, 3, c); R(x + 2, y - 2, 5, 3, OUT); R(x + 3, y - 1, 3, 2, Color("#bfe6f2")); P(x + 2, y + 3, Color("#8d95a1")); P(x + 6, y + 3, Color("#8d95a1"))
func _home(x: int, y: int) -> void:
	house(x - 28, y + 2, 17, 9, Color("#c8502f"), Color("#f2e2c0")); house(x - 4, y, 16, 8, Color("#8d5a3a"), Color("#cbb48c"), Color("#3a3f4c")); tree(x + 22, y + 2, false); tree(x + 30, y - 4, false)
	for k in range(4): R(x - 26 + k * 5, y + 9, 3, 5, Color("#7a5230")); P(x - 25 + k * 5, y + 9, Color("#f0c040"))
func _town(x: int, y: int) -> void:
	ground(x, y + 6, 40, 14, Color("#cdbd9a"))
	for q in [[-36, 0, 13, "#3a8a48"], [-18, -4, 13, "#2c6da8"], [2, -6, 15, "#8f3a2c"], [22, -2, 13, "#b83c66"], [-26, 16, 12, "#c8502f"], [18, 16, 14, "#666e7a"]]: house(x + q[0], y + q[1], q[2], 8, Color(q[3]), Color("#f2e2c0"))
	E(x, y + 9, 5, 3, OUT); E(x, y + 9, 4, 2.2, Color("#5aaad4")); R(x, y + 4, 1, 5, Color("#e8e0d0")); R(x + 8, y - 20, 4, 6, Color("#f2e2c0")); R(x + 9, y - 19, 2, 2, OUT)
func _yard(x: int, y: int) -> void:
	ground(x, y + 4, 42, 14, Color("#a39a8c"))
	for q in [[-38, 0, 17, "#3a6ea8"], [-16, -3, 17, "#b23530"], [7, -3, 16, "#e07a28"], [-28, 16, 17, "#3a2a5c"], [14, 15, 18, "#2f343f"]]: house(x + q[0], y + q[1], q[2], 8, Color(q[3]), Color("#c9bda8"), Color("#8d95a1"))
	R(x + 31, y - 22, 4, 20, OUT); R(x + 32, y - 21, 2, 19, Color("#c25a3c")); R(x + 32, y - 17, 2, 3, CREAM_); E(x + 34, y - 25, 3, 2, Color(0.8, 0.8, 0.8, 0.7)); car(x - 4, y + 10, Color("#d3422f"))
const CREAM_ := Color("#f4ecd8")
func _valley(x: int, y: int) -> void:
	ground(x, y + 6, 36, 11, Color("#8f897e")); R(x - 25, y - 14, 30, 6, OUT); R(x - 24, y - 13, 28, 4, Color("#d3322a")); R(x - 24, y - 10, 28, 1, Color("#ffd24d")); R(x - 22, y - 8, 2, 12, Color("#b9bec6")); R(x + 1, y - 8, 2, 12, Color("#b9bec6"))
	for k in range(2): R(x - 16 + k * 9, y - 3, 5, 7, OUT); R(x - 15 + k * 9, y - 2, 3, 5, Color("#f0c040"))
	house(x + 12, y + 3, 16, 8, Color("#d3322a"), Color("#f4f4f4")); car(x - 6, y + 9, Color("#36c5d8")); car(x + 8, y + 11, Color("#f0b932"))
func _junk(x: int, y: int) -> void:
	ground(x, y + 4, 34, 12, Color("#a5815a")); house(x - 28, y + 1, 15, 7, Color("#6b665e"), Color("#8c6d4a"))
	for q in [[2, 4, "#6f7a8a"], [12, 6, "#a85a34"], [6, 0, "#c79a2e"], [17, 1, "#3f6f96"]]: car(x + q[0], y + q[1], Color(q[2]))
	L(x + 24, y + 6, x + 24, y - 14, Color("#e0a92f")); L(x + 25, y + 6, x + 25, y - 14, dn(Color("#e0a92f"), 0.3)); L(x + 24, y - 14, x + 6, y - 20, Color("#e0a92f")); L(x + 6, y - 20, x + 6, y - 10, OUT); E(x + 6, y - 9, 3, 1.4, Color("#565b66"))
func _track(x: int, y: int) -> void: ## küçük pist: asfalt halka, bordür, tribün
	ground(x, y + 1, 31, 15, Color("#8fb866"))
	for q in [[26.0, 11.0, "#e9e2cf"], [25.0, 10.0, "#55525c"], [17.0, 4.6, "#e9e2cf"], [16.0, 3.8, "#8fc46a"]]: E(x, y + 2, q[0], q[1], Color(q[2]))
	for k in range(0, 360, 24): R(x + int(cos(deg_to_rad(k)) * 26.0), y + 2 + int(sin(deg_to_rad(k)) * 11.0), 2, 1, Color("#d3392d"))
	R(x - 4, y + 7, 2, 5, Color("#f4f0e6")); R(x - 16, y - 19, 32, 10, OUT); R(x - 15, y - 18, 30, 3, Color("#2f6aa8")); R(x - 15, y - 15, 30, 5, Color("#97949c"))
	for k in range(28): P(x - 14 + k, y - 14 + (k * 7) % 4, [Color("#d94a38"), Color("#e3b33b"), Color("#f4f0e6"), Color("#3c80ba")][k % 4])
	car(x + 10, y + 8, Color("#f0b932")); car(x - 19, y - 1, Color("#d3422f"))
func _strip(x: int, y: int) -> void: ## eski havaalanı: uzun pist, hangar, uçak
	R(x - 36, y - 1, 72, 9, dn(Color("#8fb866"), 0.2)); R(x - 35, y, 70, 7, Color("#55525c")); R(x - 35, y, 70, 1, Color("#e9e2cf")); R(x - 35, y + 6, 70, 1, Color("#e9e2cf"))
	for k in range(7): R(x - 28 + k * 9, y + 3, 5, 1, Color("#f0d060"))
	for a in range(2): for b in range(5): P(x + 26 + a, y + 1 + b, Color("#f4f0e6") if (a + b) % 2 == 0 else OUT)
	R(x - 31, y - 9, 18, 9, OUT); R(x - 30, y - 6, 16, 5, Color("#8d95a1")); E(x - 22, y - 6, 8, 3.4, Color("#b9bec6")); R(x - 27, y - 5, 10, 4, Color("#3a3f4c"))
	L(x + 6, y - 5, x + 20, y - 5, Color("#f4f0e6")); L(x + 6, y - 6, x + 20, y - 6, Color("#d3392d")); R(x + 12, y - 9, 3, 8, Color("#e9e2cf")); R(x + 6, y - 8, 2, 3, Color("#d3392d"))
	car(x - 24, y + 2, Color("#8a5ac2"))
func _edge() -> void: ## kağıt kenarı ve pusula
	for y in range(H):
		for x in range(W):
			var d: float = minf(minf(x, W - 1 - x), minf(y, H - 1 - y)); var k: float = 5.0 + sin(x * 0.21) * 1.2 + sin(y * 0.27) * 1.2
			if d < k: im.set_pixel(x, y, Color("#e9d5a4") if d < k - 1.5 else Color("#a9844e"))
	E(368, 32, 13, 13, Color("#a9844e")); E(368, 32, 12, 12, Color("#f3e2bd"))
	for k in range(9): R(368 - k / 3, 22 + k, 1 + (k / 3) * 2, 1, Color("#c23b2e")); R(368 - k / 3, 42 - k, 1 + (k / 3) * 2, 1, Color("#5a4632"))
	R(359, 32, 3, 1, Color("#5a4632")); R(375, 32, 3, 1, Color("#5a4632"))
