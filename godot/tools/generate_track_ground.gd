extends "res://tools/zone_ground.gd"
## KoçVadisi Pisti'nin zemini (pist_ground, pist_veg_*, pist_over_*). Asfalt, catalog.json RACE_ROUTES çizgilerinden doğar.
## Çalıştır: godot --headless --path godot -s tools/generate_track_ground.gd

const RP := preload("res://scripts/race/race_path.gd")
var paths: Array = []      ## RacePath listesi
var routes: Array = []     ## aynı sırayla catalog kayıtları
var mask := PackedByteArray()   ## asfalt
var soil := PackedByteArray()   ## rallikrosun toprak bölümü
## Pit yolunun giriş ve çıkış rampaları (karo); kurallar scripts/race/pit_stop.gd içinde
const RAMPS := [[17.7, 16.2, 18.7, 12.6, 20.4, 10.5, 21.6, 9.95], [46.0, 9.95, 49.3, 11.0, 54.0, 13.2]]

func _setup() -> void:
	zone = "koc_pist"; out_name = "pist"; base_mat = GRASS; band_mat = GRAVEL; band_px = 7.0; curb = false
	for r in JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))["RACE_ROUTES"]:
		if r["scene"] == zone: paths.append(RP.of_route(r)); routes.append(r)
	roads = [[-1, 18, 4.6, 22], [80.0, 51, 89, 55], [21.4, 9.15, 46.3, 10.6], [21.0, 10.4, 25.1, 11.8], [41.9, 10.4, 47.0, 11.8]]
	areas = [[YARD, [12.0, 6.2, 50.8, 11.2, 0.3], 0.03, 1], [YARD, [0.8, 2.6, 13.8, 27.0, 0.8], 0.05], [YARD, [50, 8.8, 76, 11.2, 0.2], 0.03], [YARD, [0.8, 51.0, 13.2, 58.4, 0.5], 0.05], [GRAVEL, [2.0, 48.0, 12.0, 52.0, 0.5], 0.4], [GRAVEL, [7.2, 62.6, 20.6, 69.6, 1.2], 0.35], [GRAVEL, [56.0, 67.6, 65.6, 74.2, 1.2], 0.4], [DIRT, ["yol", 2.0, 57, 60, 65, 60.4], 0.6],
		[GRAVEL, [0.8, 27.6, 13.6, 48.6, 1.0], 0.35], [DIRT, ["yol", 1.6, 48, 33.6, 53, 33.2, 57, 30], 0.6], [GRAVEL, [62.6, 31.8, 78.0, 35.2, 0.8], 0.4], [DIRT, ["yol", 1.4, 34, 28, 32.6, 38, 34, 47, 33, 53], 0.7],
		[GRAVEL, [83.6, 12.2, 3.4], 0.4], [GRAVEL, [84.6, 30.2, 3.0], 0.4], [GRAVEL, [59.0, 23.4, 2.6], 0.4], [GRAVEL, [57.0, 41.6, 2.4], 0.4], [GRAVEL, [82.2, 38.6, 3.0], 0.4], [GRAVEL, [78.2, 53.8, 2.8], 0.4], [GRAVEL, [25.6, 21.0, 2.4], 0.3], [GRAVEL, [30.6, 53.2, 2.6], 0.4], [GRAVEL, [15.0, 53.6, 2.6], 0.4], [GRAVEL, [44.6, 22.4, 1.8], 0.3]]
	crack_count = 60; litter_count = 200; weed_count = 1500; flower_count = 700

## Pistin tamamı bir kez disklerle damgalanır, sonra sorulur.
func _is_road(px: float, py: float) -> bool:
	if mask.is_empty():
		mask.resize(W * H)
		soil.resize(W * H)
		for i in range(paths.size()):
			var lim: float = float(routes[i].get("dirt", 1e6)) * U
			for q in paths[i].pts: _disc(q * 0.5, paths[i].half * 0.5, lim)
		for r in RAMPS:
			for k in range(0, r.size() - 2, 2):
				var a := Vector2(r[k], r[k + 1]) * U; var b := Vector2(r[k + 2], r[k + 3]) * U
				for j in range(17): _disc(a.lerp(b, j / 16.0), 15.0, 1e6)
	return mask[int(py) * W + int(px)] == 1 or super._is_road(px, py)

## lim altında kalan satırlar asfalt değil toprak olur; toprağın kenarı oynaktır.
func _disc(c: Vector2, r: float, lim: float) -> void:
	for y in range(maxi(0, int(c.y - r) - 1), mini(H, int(c.y + r) + 2)):
		var hw: float = sqrt(maxf(0.0, r * r - pow(y + 0.5 - c.y, 2.0)))
		if hw <= 0.0: continue
		for x in range(maxi(0, int(c.x - hw)), mini(W, int(c.x + hw) + 1)):
			if y < lim + n2.get_noise_2d(x * 1.6, 7.0) * 9.0: mask[y * W + x] = 1
			elif hw - absf(x - c.x) > 1.5 + n2.get_noise_2d(x * 2.0, y * 2.0) * 4.0: soil[y * W + x] = 1

func _materials() -> void:
	super._materials()
	for i in range(W * H): if soil[i] == 1 and mat[i] != ROAD: mat[i] = DIRT

func _decals() -> void:
	edge_line(0.16)
	for i in range(paths.size()):
		if str(routes[i].get("kind", "")) == "rally": _ruts_along(paths[i], float(routes[i]["dirt"]) * U)
		_racing_line(paths[i], float(routes[i].get("dirt", 1e6)) * U)
	for i in range(paths.size()): if str(routes[i].get("kind", "")) != "rally": _kerbs(paths[i], str(routes[i].get("kind", "")) == "kart")
	for id in ["pist_tam", "rally_tam", "kart_tam"]:
		for i in range(routes.size()): if routes[i]["id"] == id: _start_line(Vector2(routes[i]["start"][0], routes[i]["start"][1]) * U, int(paths[i].half * 0.5) - 2)
	for q in [[84.5, 52.0, 1], [85.8, 54.0, -1], [1.5, 19.0, 1], [3.0, 21.0, -1]]: arrow(q[0], q[1], q[2])
	bays(4, 3.2, 23.9, 2, 1.7)
	for k in range(7): worn_r(int((21.1 + k * 4.125) * U), 7 * U + 2, 2, 34, YEL, 0.16) # pit cepleri
	worn_r(21 * U, 7 * U + 36, 25 * U, 2, WHITE, 0.14)
	ground_text("PİT", 33.0, 10.0, Color(1, 1, 1, 0.55), 1)
	ground_text("KOÇVADİSİ", 28.4, 17.6, Color(1, 1, 1, 0.62), 4)
	for q in [[23.5, 8.0, 6, 4], [31.6, 8.2, 7, 3], [40, 8.0, 5, 8], [8, 24.4, 6, 5], [10, 12, 5, 7]]: oil(q[0], q[1], q[2], q[3])
	for q in [[78.6, 17.6, 60, 5.0, 6.0], [77.0, 25.0, 46, 0.4, 1.6], [44.4, 27.6, 40, 3.4, 4.6], [24.6, 26.4, 44, 3.0, 4.4], [22.6, 46.8, 60, 0.8, 2.4], [48.6, 18.4, 44, 4.8, 6.1]]: skid(q[0], q[1], q[2], q[3], q[4], 1.0)
	for q in [[3, 32.4, 12, 32.6], [3, 36.4, 12, 36.6], [3, 40.2, 12, 40.2], [3, 43.8, 12, 43.8]]: ruts(q)

func _late() -> void: # biçilmiş çimen şeritleri
	for y in range(H):
		for x in range(W):
			var i: int = y * W + x
			if mat[i] != GRASS or d_road[i] > 62.0 or d_road[i] < 3.0: continue
			if posmod(x + y, 44) < 22: V(x, y, 4 if hsh(x, y, 9) > 0.35 else 3)
			elif hsh(x, y, 10) > 0.45: V(x, y, 2)

func _turn(p, i: int) -> float: # yumuşatılmış viraj yönü
	var n: int = p.pts.size(); var k: float = 0.0
	for j in range(-10, 11, 2): k += p.curve[posmod(i + j, n)]
	return k / 11.0

## Lastiklerin karartığı ideal çizgi: virajda içeride, düzlükte dışarıya açılır.
func _racing_line(p, lim: float) -> void:
	var wide: float = p.half / 80.0
	var n: int = p.pts.size(); var lat := PackedFloat32Array(); lat.resize(n)
	for i in range(n):
		var v: float = 0.0
		for j in range(-14, 15, 2): v += clampf(p.curve[posmod(i + j, n)] * 160.0, -1.0, 1.0)
		lat[i] = v / 15.0 * 17.0 * wide
	for i in range(n):
		var a: Vector2 = p.pts[i] * 0.5; var t: Vector2 = (p.pts[(i + 1) % n] - p.pts[i]).normalized(); var m := Vector2(-t.y, t.x)
		if a.y > lim: continue
		var hard: float = 0.16 if absf(p.curve[(i + 12) % n]) > 0.002 else 0.09
		for w in range(-9, 10):
			for k in range(4):
				var q: Vector2 = a + t * k + m * (lat[i] + w)
				if absf(w) in [4.0, 5.0, 6.0] or hsh(int(q.x), int(q.y), 44) > 0.62: P(int(q.x), int(q.y), Color(0.06, 0.05, 0.08, hard * (1.0 if absf(w) < 7 else 0.5)))

## Kırmızı-beyaz bordürler: virajın içinde ve çıkışında. Başka bir yolun üstüne taşmaz.
func _kerbs(p, kart: bool = false) -> void:
	var edge: int = int(p.half)
	var n: int = p.pts.size(); var run: float = 0.0
	for i in range(n):
		run += p.spacing * 0.5
		var k: float = _turn(p, i)
		if absf(k) < 0.0016: continue
		var a: Vector2 = p.pts[i] * 0.5; var b: Vector2 = p.pts[(i + 1) % n] * 0.5; var t := (b - a).normalized(); var m := Vector2(-t.y, t.x) * signf(k)
		var c: Color = (Color("#2f7bbd") if kart else Color("#c43c30")) if int(run / (6.0 if kart else 9.0)) % 2 == 0 else Color("#efe8d8")
		for side in [1.0, -1.0]:
			if side < 0.0 and absf(k) < 0.005: continue
			for r in range(edge - 4, edge + (4 if kart else 10)):
				for h in range(7):
					var q: Vector2 = a + t * (h * 0.7) + m * side * (r * 0.5)
					var x := int(q.x); var y := int(q.y)
					if x < 0 or y < 0 or x >= W or y >= H or d_in[y * W + x] > 3.5: continue
					var c2: Color = c.darkened(0.3) if r < edge - 2 or r > edge + (1 if kart else 7) else (c.lightened(0.2) if r < edge + 1 else c)
					im.set_pixel(x, y, c2); veg[y * W + x] = 0; if mat[y * W + x] == GRASS: mat[y * W + x] = GRAVEL

## Toprakta teker izleri: iki derin iz, yer yer çamur.
func _ruts_along(p, lim: float) -> void:
	var n: int = p.pts.size()
	for i in range(n):
		var a: Vector2 = p.pts[i] * 0.5; var t: Vector2 = (p.pts[(i + 1) % n] - p.pts[i]).normalized(); var m := Vector2(-t.y, t.x)
		if a.y < lim + 6.0: continue
		var lat: float = clampf(p.curve[(i + 6) % n] * 160.0, -1.0, 1.0) * 14.0
		for side in [-15.0, -6.0, 6.0, 15.0]:
			for w in range(-2, 3):
				for k in range(4):
					var q: Vector2 = a + t * k + m * (lat + side + w + n2.get_noise_2d(i * 1.3, side * 30.0) * 4.0)
					if hsh(int(q.x), int(q.y), 51) > 0.25: P(int(q.x), int(q.y), Color(0.24, 0.13, 0.08, 0.20 if absf(w) < 2 else 0.08))
		if i % 46 == 11: blot(a.x + m.x * lat, a.y + m.y * lat, 9.0, 6.0, Color(0.27, 0.16, 0.10, 0.55), i)

func _start_line(start: Vector2, hw: int) -> void:
	for y in range(-hw, hw + 1):
		for x in range(-4, 4): im.set_pixel(int(start.x) + x, int(start.y) + y, Color("#f4f0e6") if (floori(x / 4.0) + floori(y / 4.0)) % 2 == 0 else Color("#17181d"))
