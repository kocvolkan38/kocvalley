extends "res://tools/zone_ground.gd"
## Sanayi bölgesinin zemini (ind_ground, ind_veg_*, ind_over_*).
## Çalıştır: godot --headless --path godot -s tools/generate_sanayi_ground.gd

func _setup() -> void:
	zone = "industrial_zone"; out_name = "ind"; base_mat = YARD
	roads = [[0, 13, 66, 17], [6, 17, 10, 27], [56, 17, 60, 27], [6, 27, 60, 31], [30, 31, 34, 44], [10.45, 17, 27.95, 18.85]]
	corners = [[6, 17, -1, 1, 1.1], [56, 17, -1, 1, 1.3], [60, 17, 1, 1, 1.3], [10, 27, 1, -1, 1.3], [56, 27, -1, -1, 1.3], [30, 31, -1, 1, 1.3], [34, 31, 1, 1, 1.3], [27.95, 17, 1, 1, 0.7]]
	areas = [[GRASS, [-1, 41.35, 28.9, 45], 1.0], [GRASS, [35.1, 41.35, 67, 45], 1.0], [GRASS, [-1, -1, 67, 0.5], 0.0], [DIRT, [-1, 40.8, 67, 45], 1.0]]
	for r in [[31.0, 19.0, 49.2, 25.1], [22.2, 21.9, 29.6, 25.6]]: areas.append([LOT, r, 0.0])
	for r in [[0.0, 18.2, 5.2, 26.6], [10.7, 20.2, 21.3, 26.0], [60.9, 18.6, 66.0, 30.4], [59.4, 32.4, 66.0, 41.0], [0.0, 32.6, 3.5, 41.0], [59.2, 2.0, 66.0, 9.6], [0.0, 1.9, 2.6, 5.0], [0.0, 27.4, 5.0, 30.8], [22.0, 38.6, 29.0, 41.0]]: areas.append([DIRT, r, 1.0])

func _decals() -> void:
	for q in [[18, 14.2, 3.0, 1.0], [35.5, 15.4, 2.2, 1.2], [46, 13.6, 4.0, 0.9], [63, 15.2, 2.0, 1.3], [7.0, 21.0, 1.6, 2.2], [57.0, 23.2, 1.4, 2.6], [21, 28.0, 3.6, 1.0], [44, 29.3, 2.6, 1.1], [31.0, 36.4, 1.8, 1.8], [2.6, 14.0, 1.8, 1.1]]: patch(q[0], q[1], q[2], q[3])
	_markings(); _aprons(); _stains()

func _late() -> void:
	_details(); _wall()
	for i in range(70): tuft(int(hsh(i, 7, 93) * W), 2 * U + 1, i)

func _markings() -> void:
	var white := Color("#e9e2cf"); var yel := Color("#eab93c")
	# Orta kesik çizgi (sarı) ve kenar çizgileri (beyaz)
	for x in range(0, W, 24):
		var tx: float = float(x) / U
		if not (tx > 5.0 and tx < 10.6) and not (tx > 55.0 and tx < 60.5) and not (tx > 21.0 and tx < 24.0): worn_r(x, 15 * U - 1, 13, 2, yel, 0.24)
		if tx > 10.8 and tx < 55.0 and not (tx > 28.6 and tx < 34.6): worn_r(x, 29 * U - 1, 13, 2, yel, 0.24)
	for y in range(18 * U + 8, 26 * U, 24):
		worn_r(8 * U - 1, y, 2, 13, yel, 0.24); worn_r(58 * U - 1, y, 2, 13, yel, 0.24)
	for y in range(32 * U + 8, H, 24): worn_r(32 * U - 1, y, 2, 13, yel, 0.24)
	for x in range(W):
		var tx: float = float(x) / U
		worn(x, 13 * U + 5, white, 0.44)
		if (tx < 5 or tx > 28.8) and (tx < 54.5 or tx > 61.5): worn(x, 17 * U - 6, white, 0.44)
		if tx > 11.5 and tx < 54.5: worn(x, 27 * U + 5, white, 0.46)
		if tx > 7 and tx < 59 and (tx < 28.5 or tx > 35.5): worn(x, 31 * U - 6, white, 0.46)
	# Yaya geçitleri
	for k in range(8): worn_r(int(21.35 * U) + k * 0, 13 * U + 3 + k * 8, 34, 5, white, 0.26)
	for k in range(8): worn_r(int(30.0 * U) + 3 + k * 8, int(32.9 * U), 5, 28, white, 0.28)
	# Dur çizgileri
	worn_r(6 * U + 4, int(18.5 * U), 28, 4, white, 0.24); worn_r(58 * U + 2, int(18.7 * U), 26, 4, white, 0.24)
	worn_r(32 * U + 2, int(32.2 * U), 26, 3, white, 0.24)
	# Oklar
	for a in [[3.0, 16.0, 1], [40.0, 16.0, 1], [28.0, 13.95, -1], [50.0, 13.95, -1], [18.0, 30.0, 1]]:
		var ax: int = int(a[0] * U); var ay: int = int(a[1] * U)
		worn_r(ax - 9, ay - 1, 14, 3, white, 0.3)
		for k in range(6): worn_r(ax + a[2] * (6 + k) - (0 if a[2] > 0 else 3), ay - (5 - k), 1, (5 - k) * 2 + 1, white, 0.3)
	# Paralel park cepleri (araçların bırakıldığı yer)
	for k in range(8):
		var x: int = int((10.45 + k * 2.5) * U)
		worn_r(clampi(x, 0, W), int(17.2 * U), 2, 26, white, 0.2)
	for x in range(int(10.45 * U), int(27.95 * U)):
		if x % 10 < 6: worn(x, int(17.15 * U), white, 0.22)
	for k in range(7): PixelText.draw(im, "P", int((11.7 + k * 2.5) * U) - 4, int(17.75 * U), Color(0.92, 0.89, 0.81, 0.45), 2)
	# Oto pazarı araç yerleri: araçlar 32,2 + 3,1k karosunda, 20,6'da durur
	for k in range(6):
		var x: int = int((31.85 + k * 3.1) * U)
		worn_r(x, int(20.1 * U), 2, 36, white, 0.18)
		if k < 5: worn_r(x, int(20.1 * U), int(3.1 * U), 2, white, 0.18)
	ground_text("SATILIK", 33.5, 23.1, Color(0.95, 0.92, 0.84, 0.42), 2)
	ground_text("TAKAS OLUR", 39.2, 23.1, Color(0.95, 0.92, 0.84, 0.42), 2)

func _aprons() -> void: # garaj önü: rampa + sarı kutu
	var yel := Color("#e8b93e")
	for b in scene["buildings"]:
		var cx: int = int((float(b["x"]) + float(b["w"]) * 0.5) * U); var y0: int = int((float(b["y"]) + float(b["h"])) * U)
		if not b.get("hasGarageDoor", false): continue
		if b["sprite"] in ["b_tuner_paint", "b_tuner_body", "b_tuner_neon"]: cx = int((float(b["x"]) + float(b["w"]) * 0.257) * U) # bu cephelerde kapı solda
		var north: bool = y0 < 13 * U
		var y1: int = 13 * U if north else y0 + 20
		for y in range(y0, y1):
			for x in range(cx - 27, cx + 27):
				if north and y > y1 - 23: # kaldırımı kesen araç rampası
					var t: float = 0.10 if (x + y) % 6 == 0 else 0.0
					P(x, y, Color(0.52 - t, 0.49 - t, 0.46 - t, 0.94)); if y >= y1 - 3: P(x, y, Color(0.22, 0.2, 0.22, 0.3))
				elif hsh(x, y, 51) > 0.35: P(x, y, Color(0.18, 0.16, 0.18, 0.13))
		for x in [cx - 27, cx + 26]:
			for y in range(y0, y1): worn(x, y, yel, 0.24); worn(x + 1, y, yel, 0.24)
		if not north: worn_r(cx - 27, y1, 54, 2, yel, 0.24)
		else:
			for k in range(5): worn_r(cx - 24 + k * 11, y1 - 25, 6, 2, yel, 0.24)
		for s in [-9, 9]: # lastik izi
			for y in range(y0, y1 + 8):
				for w in range(3):
					if hsh(cx + s + w, y, 53) > 0.3: P(cx + s + w + int(sin(y * 0.05) * 2.0), y, Color(0.12, 0.10, 0.12, 0.28))

func _stains() -> void:
	var oil := Color(0.10, 0.09, 0.13, 0.42)
	var i := 0
	for q in [[5.2, 11.6], [17.2, 11.4], [25.1, 11.7], [28.2, 11.2], [34.8, 11.4], [44.5, 12.2], [55.2, 12.0], [12.6, 23.2], [16.4, 23.6], [19.6, 25.4], [2.2, 24.0], [52.4, 23.2], [51.0, 25.9], [6.8, 40.4], [16.4, 40.5], [54.4, 40.4], [50.6, 40.8], [25.4, 39.2], [62.8, 24.0], [61.0, 38.2], [35.3, 21.6], [41.4, 21.4], [46.8, 24.2], [9.0, 23.4], [58.8, 21.0], [27.4, 14.4], [39.2, 28.3], [14.8, 30.0], [32.8, 40.2], [48.8, 15.8]]:
		var r: float = 6.0 + hsh(i, 1, 61) * 8.0
		blot(q[0] * U, q[1] * U, r, r * 0.6, oil, i)
		if i % 4 == 0: blot(q[0] * U + 2, q[1] * U - 1, r * 0.4, r * 0.22, Color(0.45, 0.42, 0.62, 0.30), i + 50) # gökkuşağı yağ parlaması
		for k in range(4): P(int(q[0] * U + (hsh(i, k, 62) - 0.5) * r * 3.4), int(q[1] * U + (hsh(i, k, 63) - 0.5) * r * 2.4), oil)
		i += 1
	for q in [[42.6, 40.6, "#36c8e8"], [40.6, 40.5, "#a04be0"], [6.0, 40.6, "#d8434f"], [8.6, 40.7, "#36a8d8"], [10.6, 40.4, "#f0be28"]]:
		var c := Color(q[2]); c.a = 0.34; blot(q[0] * U, q[1] * U, 8, 4, c, i); i += 1
	# Patinaj izleri
	for a in [[26.0, 29.0, 34, 0.2, 1.5], [44.0, 15.0, 40, 3.4, 4.6], [31.8, 29.4, 30, 1.6, 3.0], [26.2, 37.8, 24, 3.6, 5.6], [58.0, 18.2, 30, 3.3, 4.4]]:
		for o in [0, 7]:
			var r: float = a[2] + o; var n: int = int(r * absf(a[4] - a[3]))
			for k in range(n):
				var an: float = lerpf(a[3], a[4], float(k) / n); var fade: float = sin(float(k) / n * PI)
				for w in range(2):
					var px := int(a[0] * U + cos(an) * (r + w)); var py := int(a[1] * U + sin(an) * (r + w) * 0.8)
					if hsh(px, py, 65) > 0.25: P(px, py, Color(0.07, 0.06, 0.08, 0.34 * fade))

func _details() -> void:
	for q in [[13.0, 15.9], [33.0, 14.1], [52.4, 15.9], [8.9, 24.6], [57.1, 20.0], [24.0, 29.9], [47.0, 28.1], [33.0, 38.6]]: # rögar kapakları
		var cx := int(q[0] * U); var cy := int(q[1] * U)
		for y in range(-7, 8):
			for x in range(-7, 8):
				var d: float = sqrt(x * x + y * y)
				if d <= 7.2: P(cx + x, cy + y, Color("#26242b") if d > 6.0 else (Color("#6f6b70") if (x + y) % 3 != 0 else Color("#4f4b52")))
				if d > 4.0 and d < 5.0: P(cx + x, cy + y, Color("#8a8588"))
	for q in [[14, 12.92], [24.3, 12.92], [43.5, 12.92], [55, 12.92], [36, 17.0], [51, 17.0], [16, 26.92], [26, 26.92], [42, 26.92], [13, 31.0], [40, 31.0], [53, 31.0]]: # yağmur ızgaraları (yol kenarında)
		var x0 := int(q[0] * U); var y0 := int(q[1] * U) + (3 if fmod(q[1], 1.0) > 0.5 else -7)
		R(x0, y0, 15, 5, Color("#1f1d24"))
		for k in range(1, 14, 2): R(x0 + k, y0 + 1, 1, 3, Color("#77737a"))
	# Kantar platformu
	var kx := int(22.6 * U); var ky := int(35.0 * U)
	R(kx - 2, ky - 2, 104, 46, Color("#3a363d"))
	for y in range(42):
		for x in range(100):
			var c := Color("#8b9098")
			if (x + y) % 6 == 0 and x % 3 != 0: c = Color("#a9aeb6")
			if x % 25 == 0 or y == 21: c = Color("#5b6069")
			if x < 4 or x > 95: c = Color("#eab93c") if (x + y) / 4 % 2 == 0 else Color("#2b2a31")
			P(kx + x, ky + y, c)
	blot(kx + 44, ky + 24, 22, 9, Color(0.42, 0.24, 0.14, 0.35), 5)

func _wall() -> void: # arka sınır: prefabrik beton duvar, yer yer duvar yazısı
	var y0 := 9; var yb := 2 * U - 2
	for x in range(W):
		for y in range(y0, yb):
			var c := Color("#a59c8c")
			c = c.lerp(Color("#5d5348"), clampf(float(y - y0) / 30.0 + n1.get_noise_2d(x * 2.0, y) * 0.22, 0.0, 0.7))
			if y == y0: c = Color("#d6ccb8")
			elif y < y0 + 3: c = Color("#b9af9d")
			elif y == y0 + 3: c = Color("#5f564c")
			elif (y - y0) % 7 == 3: c = c.darkened(0.20)
			if x % 34 < 4: c = Color("#8b8172") if x % 34 > 0 else Color("#c1b7a4")
			if x % 34 == 4: c = c.darkened(0.35)
			im.set_pixel(x, y, c)
		im.set_pixel(x, y0 - 1, Color("#23150e")); im.set_pixel(x, yb, Color("#23150e"))
		for k in range(6): P(x, yb + 1 + k, Color(0.07, 0.05, 0.08, 0.34 - k * 0.05))
	for g in [[11.4, "GECE KUŞU", "#36f5ff"], [20.4, "TURBO", "#ff5c9a"], [30.6, "38", "#ffd24d"], [40.4, "NOS", "#7cff8a"], [58.8, "VADİ DRİFT", "#ff8a3a"]]:
		ground_text(g[1], g[0], float(y0 + 8) / U, Color(g[2]), 1, true)
