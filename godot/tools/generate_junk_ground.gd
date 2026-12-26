extends "res://tools/zone_ground.gd"
## Hurdalığın zemini (junk_ground, junk_veg_*, junk_over_*).
## Çalıştır: godot --headless --path godot -s tools/generate_junk_ground.gd

func _setup() -> void:
	zone = "hurdalik"; out_name = "junk"; base_mat = DIRT; band_mat = GRAVEL; band_px = 9.0; curb = false
	roads = [[-1, 14, 17.4, 18]]
	corners = []
	areas = [[YARD, [6.0, 7.7, 17.9, 13.4, 0.2], 0.10], [YARD, [17.4, 14.2, 29.5, 17.8, 0.4], 0.30], [YARD, [35.6, 5.2, 46.4, 9.6, 0.3], 0.25],
		[GRAVEL, ["yol", 3.4, 17, 16, 47, 16], 0.7], [GRAVEL, ["yol", 3.0, 25.5, 6.5, 25.5, 31.0], 0.8], [GRAVEL, ["yol", 2.4, 25.5, 30, 12, 31.6, 6, 27], 0.9], [GRAVEL, ["yol", 2.4, 46, 16, 46.4, 27, 36, 28.4, 26, 28], 0.9], [GRAVEL, ["yol", 2.0, 12, 13, 12, 14.4], 0.2],
		[GRASS, [-1, -1, 53, 1.2], 1.4], [GRASS, [-1, 33.6, 53, 37], 1.4], [GRASS, [-1, 19, 1.4, 34], 1.6], [GRASS, [50.2, 2, 53, 34], 1.6], [GRASS, [3.6, 31.0, 2.0], 1.5], [GRASS, [47.8, 5.0, 2.4], 1.5], [GRASS, [48.4, 30.6, 2.6], 1.5], [GRASS, [2.6, 5.0, 2.2], 1.5]]
	crack_count = 90; litter_count = 1500; weed_count = 1500; flower_count = 30

func _decals() -> void:
	lane_h(16, 0.4, 16.0); edge_line(0.66)
	for q in [[3.4, 14.5, 2.4, 1.1], [10.6, 16.6, 3.0, 1.0]]: patch(q[0], q[1], q[2], q[3])
	door_mats(); bays(3, 11.0, 11.4); manhole(8, 17.1)
	for r in [[18, 16, 47, 16], [25.5, 7, 25.5, 31], [25.5, 30, 12, 31.6, 6, 27], [46, 16, 46.4, 27, 36, 28.4, 26, 28], [18, 16.8, 25, 21]]: ruts(r)
	skid(26.0, 17.4, 26, 3.4, 5.2); skid(19, 15.6, 22, 0.4, 2.0)
	for i in range(26): # yağ ve pas lekeleri
		var x: float = 3.0 + hsh(i, 1, 201) * 46.0; var y: float = 4.0 + hsh(i, 2, 201) * 28.0
		if i % 3 == 0: blot(x * U, y * U, 11, 6, Color(0.55, 0.27, 0.12, 0.30), i)
		else: oil(x, y, 5.0 + hsh(i, 3, 201) * 6.0, i)
	for i in range(170): # yere dağılmış cıvata, somun, cam
		var x: float = (2.0 + hsh(i, 4, 201) * 48.0) * U; var y: float = (3.0 + hsh(i, 5, 201) * 30.0) * U
		if m_at(int(x), int(y)) == ROAD: continue
		var c: Color = [Color("#aeb6c2"), Color("#8a4f2e"), Color("#7fb2c4"), Color("#5a5f6b")][i % 4]
		R(int(x), int(y), 2 + i % 3, 1 + i % 2, c); P(int(x), int(y) + 1 + i % 2, Color(0.1, 0.07, 0.08, 0.5))
