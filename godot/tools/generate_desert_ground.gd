extends "res://tools/zone_ground.gd"
## Sarıkum Mili'nin zemini (desert_ground, desert_veg_summer): kumulların ortasında 1 millik asfalt ve kamp alanı.
## Çölde mevsim yoktur: scenes.json "climate": "desert" olan sahne hep yaz katmanını kullanır.
## Şerit ölçüleri scripts/race/drag_run.gd içindeki STRIPS["mile"] ile aynıdır.
## Çalıştır: godot --headless --path godot -s tools/generate_desert_ground.gd

const LANES := [15.62, 18.38]  ## şerit ortaları (karo)
const TOP := 13.0
const BOT := 21.0

func _setup() -> void:
	zone = "sarikum"; out_name = "desert"; base_mat = SAND; band_mat = SAND; band_px = 0.0; curb = false
	roads = [[6, TOP, 254, BOT], [-1, 26.2, 9, 29.4]]
	areas = [[DIRT, [7.0, 21.0, 72.0, 32.6, 2.0], 0.5], [DIRT, [10.0, 7.4, 60.0, 13.0, 1.6], 0.5], [DIRT, [196.0, 8.6, 246.0, 13.0, 1.6], 0.5], [DIRT, [200.0, 21.0, 244.0, 26.0, 1.6], 0.5]]
	crack_count = 420; litter_count = 0; weed_count = 0; flower_count = 0

func _paint() -> void:
	super._paint()
	var lit := Color("#f6d998"); var base := Color("#dfb671"); var mid := Color("#cd9d58"); var deep := Color("#a8743f")
	for y in range(H):
		for x in range(W):
			var m: int = mat[y * W + x]
			if m == ROAD: # güneşte ağarmış asfalt; kenarına kum sürünür
				var c: Color = im.get_pixel(x, y).lerp(Color("#6c625f"), 0.42)
				var e: float = minf(absf(y - TOP * U), absf(y - BOT * U)) if x > 9 * U else 99.0
				var drift: float = 9.0 + n1.get_noise_2d(x * 0.9, y * 0.4) * 26.0
				if e < drift and hsh(x, y) < 1.05 - e / maxf(1.0, drift): c = c.lerp(base, 0.75)
				im.set_pixel(x, y, c); continue
			if not m in [SAND, DIRT]: continue
			var h: float = hsh(x, y)
			var w: float = x * 0.011 + y * 0.034 + n1.get_noise_2d(x * 0.34, y * 0.34) * 2.3 + n2.get_noise_2d(x * 0.3, y * 0.3) * 0.10
			var f: float = fposmod(w, 1.0); var amp: float = clampf(0.55 + n1.get_noise_2d(x * 0.5 + 900.0, y * 0.5) * 1.6, 0.0, 1.0)
			if m == DIRT: amp *= 0.15
			var s: Color
			if f < 0.62: s = base.lerp(lit, f / 0.62 * amp)
			elif f < 0.68: s = base.lerp(Color("#fdeebb"), amp)
			else: s = base.lerp(deep if f < 0.80 else mid, amp * (1.0 - (f - 0.68) / 0.32) * 0.85)
			var rip: float = sin(y * 1.25 + x * 0.22 + n2.get_noise_2d(x * 0.6, y * 0.6) * 7.0)
			if m == DIRT: # çiğnenmiş kum: koyu, taneli
				s = s.lerp(Color("#c08f56"), 0.55)
				if h > 0.95: s = s.lightened(0.14)
				elif h < 0.06: s = s.darkened(0.14)
			elif rip > 0.82: s = s.lerp(lit, 0.35)
			elif rip < -0.90: s = s.lerp(mid, 0.45)
			if h > 0.985: s = s.darkened(0.12)
			im.set_pixel(x, y, s)

func _edges() -> void: pass

func _decals() -> void:
	for y in [TOP + 0.42, BOT - 0.5]: worn_r(8 * U, int(y * U), 245 * U, 3, WHITE, 0.62)
	for x in range(30, 226, 6): worn_r(x * U, 17 * U - 1, 3 * U, 2, Color("#f2c230"), 0.5)
	# şeritlerde biriken lastik: kalkışta koyu, ileride seyrek; fren bölgesinde yeniden koyulaşır
	for lane in LANES:
		for side in [-9, 9]:
			for x in range(12 * U, 250 * U):
				var t: float = x / float(U); var fade: float = lerpf(0.55, 0.13, clampf((t - 20.0) / 60.0, 0.0, 1.0)); if t > 231.0: fade = 0.36
				for w in range(-4, 5): if hsh(x / 3, w, 61) > 0.18: P(x, int(lane * U) + side + w + int(n2.get_noise_2d(x * 0.12, side * 9.0 + lane) * 3.0), Color(0.05, 0.04, 0.07, fade * (1.0 if absi(w) < 3 else 0.45)))
	for lane in LANES: blot(15.0 * U, lane * U, 28.0, 14.0, Color(0.55, 0.68, 0.78, 0.16), 3)
	ground_text("1 MIL", 29.0, 17.0, Color(1, 1, 1, 0.42), 3)
	arrow(2.0, 27.0, 1); arrow(3.4, 28.6, -1)
	for q in [[12, 24, 60, 24.6], [14, 30, 40, 27], [20, 11.6, 56, 11.2], [204, 11.6, 240, 11.4], [30, 23, 34, 31]]: _foot(q)
	for k in range(60):
		var x := int(hsh(k, 7) * W); var y := int(hsh(k, 8) * H)
		if m_at(x, y) == SAND: R(x, y, 3, 2, Color("#a8653f")); P(x, y, Color("#d08a60")); R(x + 1, y + 2, 3, 1, Color(0.3, 0.16, 0.10, 0.35))

func _foot(q: Array) -> void:
	var a := Vector2(q[0], q[1]) * U; var b := Vector2(q[2], q[3]) * U; var n: int = int(a.distance_to(b) / 7.0)
	for k in range(n):
		var p := a.lerp(b, float(k) / n) + Vector2(sin(k * 0.5) * 2.0, 2.5 if k % 2 else -2.5); R(int(p.x), int(p.y), 3, 2, Color(0.42, 0.26, 0.14, 0.34))

func _save_veg(se: String) -> void: if se == "summer": super._save_veg(se)
func _save_over() -> void: pass
