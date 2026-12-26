extends SceneTree
## İç mekanların kabuğu: zemin, duvarlar, kapı eşiği ve zemine düşen gölgeler (room_<id>.png).
## Biçim scenes.json'daki "room" alanından gelir; eşyalar burada değil, "props" listesindedir.
## Resim odadan her yana 16 sanat pikseli taşar. Çalıştır: godot --headless --path . -s tools/generate_rooms.gd

const PAD := 16
const VOID := Color("#17100f")
const OUT := Color("#23150e")
const TOP := -3          ## arka duvar yüzünün üst kenarı (sanat pikseli, oda koordinatı)
const FLOOR := 32        ## zeminin başladığı satır
const CAP := 6           ## duvar üstünün kalınlığı

var im: Image
var W := 0
var H := 0
var room: Dictionary
var fc: Color

func _init() -> void:
	var scenes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenes.json"))
	scenes = scenes.get("scenes", scenes)
	var only := OS.get_environment("KV_ROOM")
	var n := 0
	for id in scenes:
		var sc: Dictionary = scenes[id]
		if not sc.has("room") or (only != "" and id != only): continue
		room = sc["room"]; W = int(sc["width"]) * 16; H = int(sc["height"]) * 16
		im = Image.create(W + PAD * 2, H + PAD * 2, false, Image.FORMAT_RGBA8); im.fill(VOID)
		var main: Dictionary = room
		_floor(); _marks(); _ao(sc); _walls()
		for a in main.get("areas", []): # ayrı döşemeli oda: aynı kabuğa başka zemin ve duvar kağıdı
			room = main.merged(a, true); from_x = int(float(a["x"]) * 16)
			_floor(); _ao(sc); _walls()
		room = main; from_x = 0; fc = Color(str(room["floor_color"]))
		for q in main.get("parts", []): _part(int(q[0]) * 16, int(q[1]) * 16, (int(q[1]) + int(q[2])) * 16)
		_door(sc)
		im.save_png("res://assets/sprites/room_%s.png" % id); n += 1
	print("ODA KABUGU ", n); quit()

var from_x := 0          ## bu sütundan önceki pikseller olduğu gibi kalır
func P(x: int, y: int, c: Color) -> void:
	if x < from_x and from_x > 0: return
	x += PAD; y += PAD
	if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height(): return
	im.set_pixel(x, y, c if c.a >= 0.999 else im.get_pixel(x, y).blend(c))
func R(x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w): P(xx, yy, c)
func up(c: Color, a: float = 0.16) -> Color: return c.lerp(Color("#fff0cf"), a)
func dn(c: Color, a: float = 0.22) -> Color: return c.lerp(Color("#1d1420"), a)
func hsh(x: int, y: int, s: int = 0) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
## Yumuşak leke gürültüsü (0..1)
func blob(x: float, y: float, cell: float, s: int) -> float:
	var gx := floori(x / cell); var gy := floori(y / cell)
	var fx: float = smoothstep(0.0, 1.0, x / cell - gx); var fy: float = smoothstep(0.0, 1.0, y / cell - gy)
	return lerpf(lerpf(hsh(gx, gy, s), hsh(gx + 1, gy, s), fx), lerpf(hsh(gx, gy + 1, s), hsh(gx + 1, gy + 1, s), fx), fy)

# --- Zemin -------------------------------------------------------------------
func _floor() -> void:
	fc = Color(str(room["floor_color"]))
	for y in range(FLOOR, H - 16):
		for x in range(16, W - 16): P(x, y, _floor_at(x, y))

func _floor_at(x: int, y: int) -> Color:
	var c := fc
	match str(room["floor"]):
		"plank":
			var r: int = y / 6; var off: int = int(hsh(r, 0, 3) * 40.0); var k: int = (x + off) / 38
			c = c.lerp(up(c, 0.34), hsh(k, r, 5) * 0.55).lerp(dn(c), hsh(k, r, 6) * 0.40)
			if y % 6 == 5: return dn(c, 0.42)
			if y % 6 == 0: c = up(c, 0.14)
			if (x + off) % 38 == 0: return dn(c, 0.42)
			if (x + off) % 38 in [2, 36] and y % 6 == 2: return dn(c, 0.36)
			if hsh(x / 7, y, 9) < 0.10: c = dn(c, 0.12)
		"parquet":
			var bx: int = x / 10; var by: int = y / 10; var lx: int = x % 10; var ly: int = y % 10
			var t: int = lx if (bx + by) % 2 == 0 else ly
			c = c.lerp(up(c, 0.36), hsh(bx * 3 + t / 5, by * 5, 4) * 0.6).lerp(dn(c), 0.12 if (bx + by) % 2 == 0 else 0.0)
			if t % 5 == 4: return dn(c, 0.26)
			if lx == 9 or ly == 9: return dn(c, 0.34)
			if t % 5 == 0: c = up(c, 0.10)
		"tile", "checker":
			var s: int = int(room.get("tile", 10)); var bx: int = x / s; var by: int = y / s
			if str(room["floor"]) == "checker" and (bx + by) % 2 == 0: c = Color(str(room["floor_color2"]))
			c = c.lerp(up(c, 0.3), hsh(bx, by, 7) * 0.35)
			if x % s == s - 1 or y % s == s - 1: return dn(c, 0.20)
			if x % s == 0 or y % s == 0: c = up(c, 0.26)
			if (x % s) + (y % s) == s / 2 + 1 and hsh(bx, by, 8) > 0.45: c = up(c, 0.24)
		"concrete":
			var b: float = blob(x, y, 26, 1) * 0.6 + blob(x, y, 9, 2) * 0.4
			c = dn(c, 0.07) if b < 0.36 else (up(c, 0.06) if b > 0.62 else c)
			if hsh(x, y, 3) < 0.035: c = dn(c, 0.16)
			elif hsh(x, y, 4) < 0.02: c = up(c, 0.18)
			if x % 48 == 0 or (y - FLOOR) % 48 == 46: return dn(c, 0.30)
			if x % 48 == 1 or (y - FLOOR) % 48 == 47: return up(c, 0.12)
		"epoxy":
			c = c.lerp(up(c, 0.4), 0.22 * float(blob(x + y, y - x, 40, 1) > 0.55))
			if (x + y * 2) % 96 < 5 and hsh(x / 3, y / 2, 5) > 0.35: c = up(c, 0.12)
			if hsh(x, y, 3) < 0.02: c = dn(c, 0.12)
		"dark":
			var bx: int = x / 16; var by: int = y / 16
			c = c.lerp(up(c, 0.4), hsh(bx, by, 7) * 0.16)
			if x % 16 == 15 or y % 16 == 15: return dn(c, 0.45)
			if x % 16 == 0 or y % 16 == 0: c = c.lerp(Color("#8a6ad8"), 0.16)
			if (x % 16) - (y % 16) in [5, 6] and hsh(bx, by, 2) > 0.4: c = c.lerp(Color("#8a6ad8"), 0.14)
	return c

## Zemindeki boyalı çizgiler, yağ lekeleri ve tekerlek izleri (tile ölçüsü)
func _marks() -> void:
	for m in room.get("marks", []):
		var x: int = int(float(m[1]) * 16); var y: int = int(float(m[2]) * 16); var w: int = int(float(m[3]) * 16); var h: int = int(float(m[4]) * 16)
		match str(m[0]):
			"bay":
				var c := Color(str(m[5]))
				for k in range(w + 1):
					for q in range(2): _worn(x + k, y + q, c); _worn(x + k, y + h - q, c)
				for k in range(h + 1):
					for q in range(2): _worn(x + q, y + k, c); _worn(x + w - q, y + k, c)
			"hazard":
				for yy in range(h):
					for xx in range(w):
						if xx < 4 or yy < 4 or xx >= w - 4 or yy >= h - 4: _worn(x + xx, y + yy, Color("#e6b83c") if (xx + yy) % 10 < 5 else Color("#2e2c30"))
			"pad": # boyalı alan
				for yy in range(h):
					for xx in range(w): P(x + xx, y + yy, Color(Color(str(m[5])), 0.82 if hsh(x + xx, y + yy, 2) > 0.04 else 0.4))
				for xx in range(w): P(x + xx, y, up(Color(str(m[5])), 0.3)); P(x + xx, y + h - 1, dn(Color(str(m[5])), 0.4))
			"grate": # ızgaralı zemin
				R(x, y, w, h, Color("#4a525e"))
				for yy in range(h):
					for xx in range(w):
						if xx % 5 in [1, 2, 3] and yy % 4 in [1, 2]: P(x + xx, y + yy, Color("#242930"))
						elif yy % 4 == 0: P(x + xx, y + yy, Color("#68727f"))
				R(x, y, w, 1, Color("#828d9b")); R(x, y + h - 1, w, 1, Color("#242930"))
			"oil":
				for yy in range(-1, h + 1):
					for xx in range(-1, w + 1):
						var d: float = pow((xx - w * 0.5) / (w * 0.5), 2) + pow((yy - h * 0.5) / (h * 0.5), 2) + (blob(x + xx, y + yy, 5, 7) - 0.5) * 0.9
						if d < 0.55: P(x + xx, y + yy, Color(0.10, 0.08, 0.12, 0.50))
						elif d < 1.0: P(x + xx, y + yy, Color(0.10, 0.08, 0.12, 0.24))
			"tracks":
				for yy in [0, 1, 2, h - 3, h - 2, h - 1]:
					for xx in range(w): if hsh(xx / 2, yy, x) > 0.3 and xx % 4 != 3: P(x + xx, y + yy, Color(0.08, 0.07, 0.09, 0.26))
			"splat": # boya sıçraması
				for k in range(int(m[5])):
					var c := Color(["#d0452f", "#2f8fd0", "#e6b83c", "#58c06a", "#b45ad0", "#f0f0f0"][k % 6])
					var px: int = x + int(hsh(k, 1, 4) * w); var py: int = y + int(hsh(k, 2, 4) * h)
					R(px, py, 2, 1, Color(c, 0.8)); if hsh(k, 3, 4) > 0.5: R(px, py + 1, 3, 2, Color(c, 0.7))
func _worn(x: int, y: int, c: Color) -> void:
	if x < 16 or x >= W - 16 or y < FLOOR or y >= H - 16: return
	if hsh(x / 2, y / 2, 31) > 0.12: P(x, y, Color(c, 0.86))

## Duvar dibi gölgesi, köşe karartısı ve lamba altındaki açıklık; kademeli ve benekli (piksel) geçiş.
func _ao(sc: Dictionary) -> void:
	var lamps: Array = room.get("lamps", [[sc["width"] * 0.5, sc["height"] * 0.5]])
	var warm := Color(str(room.get("warm", "#ffdc9a")))
	for y in range(FLOOR, H - 16):
		for x in range(maxi(16, from_x), W - 16):
			var dt: float = y - FLOOR; var ds: float = minf(x - 16, W - 17 - x)
			for q in room.get("parts", []): if y < int(q[1]) * 16 - 4 or y > (int(q[1]) + int(q[2])) * 16: ds = minf(ds, absf(x - int(q[0]) * 16 - 7.5) - 6.0)
			ds = maxf(0.0, ds); var db: float = H - 17 - y
			var a: float = 0.0
			a += 0.40 * clampf(1.0 - dt / 9.0, 0.0, 1.0)
			a += 0.22 * clampf(1.0 - ds / 7.0, 0.0, 1.0) + 0.14 * clampf(1.0 - db / 6.0, 0.0, 1.0)
			var g: float = 0.0
			for l in lamps:
				g = maxf(g, 1.0 - Vector2((x - float(l[0]) * 16) / 74.0, (y - float(l[1]) * 16) / 52.0).length())
			a += 0.15 * clampf(0.10 - g, 0.0, 1.0)
			var dith: float = (float((x % 2) * 2 + ((x + y) % 2)) / 4.0 - 0.375) * 0.055
			a = snappedf(maxf(0.0, a + dith), 0.055)
			if a > 0.0: P(x, y, Color(0.11, 0.06, 0.13, a))
			var gl: float = snappedf(clampf(g, 0.0, 1.0) * 0.16 + dith * 0.6, 0.032)
			if gl > 0.0: P(x, y, Color(warm, gl))

# --- Duvarlar ------------------------------------------------------------------
func _walls() -> void:
	var c := Color(str(room["wall_color"])); var c2 := Color(str(room.get("wall_color2", room["wall_color"])))
	for y in range(TOP, FLOOR):
		for x in range(16, W - 16):
			var f: int = y - TOP; var h: int = FLOOR - TOP
			var p := _wall_at(x, f, h, c, c2)
			if f < 2: p = dn(p, 0.42)      # tavan gölgesi
			elif f < 4: p = dn(p, 0.18)
			var ds: int = mini(x - 16, W - 17 - x)
			if ds < 2: p = dn(p, 0.30)
			elif ds < 5 and (x + y) % 2 == 0: p = dn(p, 0.16)
			P(x, y, p)
	# Süpürgelik
	var base := Color(str(room.get("base", "#6a4326")))
	R(16, FLOOR - 4, W - 32, 4, base); R(16, FLOOR - 4, W - 32, 1, up(base, 0.32)); R(16, FLOOR - 1, W - 32, 1, dn(base, 0.55))
	# Duvarların üstten görünen kalınlığı
	var cap := Color(str(room.get("cap", "#5b3a26")))
	var x0: int = 16 - CAP; var x1: int = W - 16; var yb: int = H - 16
	R(x0 - 1, TOP - CAP - 1, W - 32 + CAP * 2 + 2, CAP + 1, OUT); R(x0 - 1, TOP - 1, CAP + 1, H - 16 - TOP + CAP + 2, OUT); R(x1, TOP - 1, CAP + 1, H - 16 - TOP + CAP + 2, OUT); R(x0 - 1, yb, W - 32 + CAP * 2 + 2, CAP + 1, OUT)
	R(x0, TOP - CAP, W - 32 + CAP * 2, CAP - 1, cap); R(x0, TOP - CAP, W - 32 + CAP * 2, 1, up(cap, 0.35))
	R(x0, TOP - CAP, CAP - 1, yb - TOP + CAP * 2 - 1, cap); R(x0, TOP - CAP, 1, yb - TOP + CAP * 2 - 1, up(cap, 0.30)); R(x0 + CAP - 2, TOP - 1, 1, yb - TOP + 1, dn(cap, 0.25))
	R(x1 + 1, TOP - CAP, CAP - 1, yb - TOP + CAP * 2 - 1, cap); R(x1 + 1, TOP - 1, 1, yb - TOP + 1, up(cap, 0.2)); R(x1 + CAP - 1, TOP - CAP, 1, yb - TOP + CAP * 2 - 1, dn(cap, 0.3))
	R(x0, yb + 1, W - 32 + CAP * 2, CAP - 1, cap); R(x0 + CAP, yb + 1, W - 32, 1, up(cap, 0.34)); R(x0, yb + CAP - 1, W - 32 + CAP * 2, 1, dn(cap, 0.35))

func _wall_at(x: int, f: int, h: int, c: Color, c2: Color) -> Color:
	var low: int = h - 15   # lambri / yağlı boya üst sınırı
	match str(room["wall"]):
		"paper", "stripe":
			if f >= low:
				var w := c2
				if f == low: return up(w, 0.45)
				if f == low + 1: return dn(w, 0.36)
				var k: int = x % 12
				if k == 0: return dn(w, 0.35)
				if k in [2, 9] or f in [low + 3, h - 6]: return dn(w, 0.14) if k > 2 or f == low + 3 else up(w, 0.18)
				return w
			if str(room["wall"]) == "stripe": return c if (x / 5) % 2 == 0 else up(c, 0.22)
			var mx: int = x % 10; var my: int = (f + (5 if (x / 10) % 2 else 0)) % 10
			if (mx in [4, 5] and my in [3, 5]) or (my == 4 and mx in [3, 6]): return up(c, 0.34)
			if my == 4 and mx in [4, 5]: return dn(c, 0.12)
			return c
		"plaster": # altı yağlı boya, üstü badana
			if f == low - 1: return dn(c2, 0.4)
			if f == low: return up(c2, 0.3)
			var b: float = blob(x, f * 2, 15, 6)
			if f > low: return dn(c2, 0.14) if b < 0.30 or hsh(x, f, 2) < 0.02 else c2
			return dn(c, 0.09) if b < 0.34 else (up(c, 0.2) if b > 0.7 else c)
		"brick":
			var r: int = f / 5; var bx: int = x + (5 if r % 2 else 0); var k: int = bx / 10
			if f % 5 == 4 or bx % 10 == 9: return c2
			var b: Color = c.lerp(up(c, 0.35), hsh(k, r, 3) * 0.55).lerp(dn(c), hsh(k, r, 4) * 0.55)
			return up(b, 0.16) if f % 5 == 0 else b
		"cini": # altı fayans, üstü badana
			if f < low: return c if f != low - 1 else dn(c, 0.2)
			if f == low: return Color("#2f6aa8")
			var tx: int = x % 8; var ty: int = (f - low) % 8
			if tx == 7 or ty == 7: return dn(c2, 0.16)
			if (tx == 3 and ty in [1, 2, 4, 5]) or (ty == 3 and tx in [1, 2, 4, 5]): return Color("#3f86c4")
			return Color("#d0452f") if tx == 3 and ty == 3 else c2
		"sheet": # oluklu sac
			var k: int = x % 6
			var s: Color = up(c, 0.30) if k == 1 else (dn(c, 0.26) if k in [4, 5] else c)
			if f == h / 2: return dn(s, 0.3)
			if f == h / 2 + 2 and k == 1: return dn(s, 0.5)
			return s.lerp(Color("#8a4a2a"), 0.4) if hsh(x / 3, f / 2, 8) < 0.06 * float(room.get("rust", 0)) else s
		"boards":
			var k: int = x / 9; var b: Color = c.lerp(up(c, 0.3), hsh(k, 1, 5) * 0.6).lerp(dn(c), hsh(k, 2, 5) * 0.5)
			if x % 9 == 8: return dn(b, 0.5)
			if x % 9 == 4 and f in [5, h - 8]: return dn(b, 0.55)
			return dn(b, 0.12) if hsh(x, f / 5, 6) < 0.18 else b
		"panel": # koyu panel, ışıklı şerit
			if f in [low - 1, low]: return c2
			if x % 24 == 0: return dn(c, 0.5)
			if x % 24 == 1: return up(c, 0.14)
			return dn(c, 0.2) if f > low else c
	return c

## Alt duvardaki kapı boşluğu: eşik, paspas ve dışarıdan sızan ışık
func _door(sc: Dictionary) -> void:
	var pt: Dictionary = sc["portals"][0]; var x: int = int(pt["x"]) * 16; var y: int = H - 16
	for yy in range(y, y + CAP + 8):
		for xx in range(x, x + 16): P(xx, yy, dn(fc, 0.10 + 0.07 * (yy - y)))
	for s in [x - 2, x + 16]:
		R(s, y - 1, 2, CAP + 6, Color("#8a5a35")); R(s, y - 1, 2, 1, Color("#c08a55")); R(s - 1, y - 1, 1, CAP + 6, OUT); R(s + 2, y - 1, 1, CAP + 6, OUT)
	R(x, y, 16, 1, up(Color("#8a5a35"), 0.35)); R(x, y + 1, 16, 1, Color("#5c3a20"))
	var m := Color(str(room.get("mat", "#9a4a34")))
	R(x - 3, y - 12, 22, 10, OUT); R(x - 2, y - 11, 20, 8, m); R(x - 1, y - 10, 18, 6, up(m, 0.20)); R(x, y - 9, 16, 4, m)
	for k in range(x + 2, x + 15, 4): R(k, y - 8, 2, 2, up(m, 0.45))
	for k in range(x - 2, x + 18, 2): P(k, y - 3, dn(m, 0.4))

## Ara duvar: üstten kalınlığı görünür, kapı boşluğunun üstündeki parçanın alnı aşağı bakar.
func _part(x: int, y0: int, y1: int) -> void:
	var cap := Color(str(room.get("cap", "#5b3a26"))); var c := Color(str(room["wall_color"])); var a: int = x + 2; var w := 12; var face := 24
	R(a - 1, TOP - 1, w + 2, y0 - TOP + 2, OUT); R(a, TOP - CAP, w, y0 - face - TOP + CAP, cap); R(a, TOP - CAP, 1, y0 - face - TOP + CAP, up(cap, 0.3)); R(a + w - 1, TOP - 1, 1, y0 - face - TOP + 1, dn(cap, 0.3)); R(a, TOP - CAP, w, 1, up(cap, 0.35))
	R(a, y0 - face, w, 1, OUT); R(a, y0 - face + 1, w, face - 1, c); R(a, y0 - face + 1, w, 2, dn(c, 0.4)); R(a, y0 - 11, w, 7, Color(str(room.get("wall_color2", "#8a5a35")))); R(a, y0 - 11, w, 1, up(Color(str(room.get("wall_color2", "#8a5a35"))), 0.4)); R(a, y0 - 4, w, 4, Color("#6a4326")); R(a, y0 - 4, w, 1, up(Color("#6a4326"), 0.32)); R(a, y0 - face + 1, 1, face - 1, up(c, 0.2)); R(a + w - 1, y0 - face + 1, 1, face - 1, dn(c, 0.3))
	R(a - 1, y1, w + 2, H - 16 - y1, OUT); R(a, y1 + 1, w, H - 16 - y1 + CAP - 1, cap); R(a, y1 + 1, w, 1, up(cap, 0.35)); R(a, y1 + 1, 1, H - 16 - y1, up(cap, 0.3)); R(a + w - 1, y1 + 2, 1, H - 17 - y1, dn(cap, 0.3))
	# eşik tahtası ve duvar dibi gölgesi
	R(a - 1, y0, w + 2, y1 - y0, Color("#8a5a35")); for k in range(4, w, 4): R(a + k, y0, 1, y1 - y0, dn(Color("#8a5a35"), 0.3))
	R(a - 1, y0, 1, y1 - y0, dn(Color("#8a5a35"), 0.5)); R(a + w, y0, 1, y1 - y0, dn(Color("#8a5a35"), 0.5)); R(a - 1, y0, w + 2, 3, Color(0.11, 0.06, 0.13, 0.45)); R(a - 1, y0 + 3, w + 2, 3, Color(0.11, 0.06, 0.13, 0.22))
