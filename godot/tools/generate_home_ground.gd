extends "res://tools/zone_ground.gd"
## Ev mahallesinin zemini (home_ground, home_veg_*, home_over_*).
## Çalıştır: godot --headless --path godot -s tools/generate_home_ground.gd

func _setup() -> void:
	zone = "home_yard"; out_name = "home"; base_mat = GRASS; band_mat = GRAVEL; band_px = 8.0; curb = false
	roads = [[18, 12, 22, 29], [15.6, 12, 43, 16]]
	corners = [[18, 16, -1, 1, 1.4], [22, 16, 1, 1, 1.4]]
	areas = [[YARD, [9.8, 6.9, 18.2, 11.5, 0.3], 0.03, 1], [PAVE, [25.0, 8.9, 37.0, 10.9, 0.3], 0.03], [PAVE, ["yol", 1.5, 29.5, 7.9, 29.5, 12], 0.05], [LOT, [10.6, 18.2, 17.4, 22.6, 0.8], 0.12],
		[SOIL, [2.5, 12.0, 8.8, 16.4, 0.3], 0.10], [GRAVEL, ["yol", 1.5, 6.5, 7.2, 6.5, 9.4, 10, 9.4], 0.35], [GRAVEL, ["yol", 1.3, 9.6, 9.6, 9.6, 17.0, 11.4, 19.0], 0.5], [GRAVEL, ["yol", 1.1, 9.4, 17.2, 7.0, 18.2], 0.5],
		[GRAVEL, ["yol", 1.5, 34.5, 23.9, 34.5, 25.0, 29.3, 25.0, 29.3, 16], 0.4], [DIRT, ["yol", 2.6, 23.4, 23.8, 27.4, 24.0], 0.9], [DIRT, [22.8, 17.6, 27.2, 20.0, 0.8], 0.8], [DIRT, [1.2, 7.2, 3.4, 9.2, 0.6], 0.8], [DIRT, [9.4, 11.6, 13.4, 15.4, 1.0], 0.8]]
	crack_count = 60; litter_count = 160; weed_count = 700; flower_count = 520

func _decals() -> void:
	edge_line(0.55)
	lane_v(20, 16.4, 27.6); lane_h(14, 22.6, 41.6)
	zebra_h(29.5, 12, 16)
	for q in [[19.0, 22.0, 1.4, 2.0], [33, 14.4, 3.0, 1.0], [24.4, 12.4, 2.0, 1.1]]: patch(q[0], q[1], q[2], q[3])
	manhole(20.9, 20.2); manhole(37.4, 13.2); arrow(39, 15.0, 1); arrow(35, 13.0, -1)
	bays(2, 14.4, 9.6, 1, 1.5, YEL); skid(17.2, 13.6, 20, 3.4, 5.0); skid(23.6, 13.4, 24, 2.6, 4.0)
	oil(13.0, 8.6, 6, 4); oil(16.6, 9.9, 6, 7); oil(14.2, 10.6, 5, 1); ruts([11.0, 13.4, 16.0, 14.0])
	door_mats(["b_garage"])

func _late() -> void:
	wood_fence(1.0, 41.0, 1.7); wood_fence(1.0, 17.5, 26.7); wood_fence(22.5, 41.0, 26.7)
	for r in [[22.9, 1.2, 40.6, 1.8], [37.8, 8.4, 38.4, 11.0]]: hedge(r[0], r[1], r[2], r[3])
	wood_fence(2.2, 8.9, 17.3, Color("#8f6a45"))
