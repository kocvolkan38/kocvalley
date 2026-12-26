extends "res://tools/zone_ground.gd"
## Eski havaalanındaki drag pistinin zemini (strip_*). Şerit ölçüleri scripts/race/drag_run.gd içindeki STRIPS["prodrag"] ile aynıdır.
## Çalıştır: godot --headless --path godot -s tools/generate_strip_ground.gd

const LANES := [12.56, 15.44] ## şerit ortaları (karo)

func _setup() -> void:
	zone = "drag_strip"; out_name = "strip"; base_mat = GRASS; band_mat = GRAVEL; band_px = 8.0; curb = false
	roads = [[11, 10.8, 151, 17.2], [-1, 20, 5, 24]]
	areas = [[YARD, [0.6, 17.0, 21.2, 27.2, 0.5], 0.05], [YARD, [1.6, 8.6, 14.6, 11.6, 0.4], 0.05, 1], [YARD, [23.0, 8.6, 59.0, 11.2, 0.3], 0.05], [GRAVEL, [59, 8.0, 74, 11, 0.8], 0.4], [DIRT, ["yol", 1.8, 21, 21.4, 40, 21.0, 60, 21.6], 0.6], [DIRT, ["yol", 1.6, 90, 9.4, 98, 9.0, 106, 9.6], 0.7],
		[GRAVEL, [36.8, 23.4, 1.8], 0.4], [GRAVEL, [112, 8.0, 3.0], 0.5]]
	crack_count = 120; litter_count = 160; weed_count = 1700; flower_count = 500

func _decals() -> void:
	edge_line(0.22)
	arrow(1.5, 21.0, 1); arrow(3.0, 23.0, -1)
	bays(3, 1.6, 24.4, 2, 1.5)
	# eski uçak pistinden kalan işaretler
	for k in range(6): worn_r(142 * U, int((11.5 + k * 0.95) * U), 4 * U, 8, WHITE, 0.52)
	for x in range(30, 128, 14): worn_r(x * U, 14 * U - 1, 3 * U, 2, WHITE, 0.24)
	# şeritlerde biriken lastik: kalkışta koyu, ileride seyrek
	for lane in LANES:
		for side in [-9, 9]:
			for x in range(13 * U, 134 * U):
				var fade: float = lerpf(0.50, 0.10, clampf((x / float(U) - 18.0) / 70.0, 0.0, 1.0)) * (0.55 if x < 15 * U else 1.0)
				for w in range(-4, 5):
					if hsh(x / 3, w, 61) > 0.18: P(x, int(lane * U) + side + w + int(n2.get_noise_2d(x * 0.12, side * 9.0 + lane) * 3.0), Color(0.05, 0.04, 0.07, fade * (1.0 if absi(w) < 3 else 0.45)))
	for lane in LANES: blot(15.2 * U, lane * U, 26.0, 13.0, Color(0.55, 0.68, 0.78, 0.16), 3) # su birikintisi
	ground_text("PRO DRAG", 26.4, 14.6, Color(1, 1, 1, 0.42), 2)
	for q in [[6, 10.2, 8, 4], [11, 10.0, 6, 3], [10, 19, 7, 5], [17, 24, 5, 4]]: oil(q[0], q[1], q[2], q[3])
