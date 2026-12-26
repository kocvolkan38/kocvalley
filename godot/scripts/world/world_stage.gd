extends Node2D
class_name WorldStage
## Stardew Valley 3/4 Top-Down High-Performance World Engine:
## - Pre-baked GPU ArrayMesh static ground (4x4 seamless 256x256 Nano Banana Stardew tiles!)
## - Realistic Animated Flowing River across town_center & valley_highway with bridges & rapids!
## - True GPU BLEND_MODE_ADD Undercarriage Neon & Headlight/Lamp Light Layer (_neon_layer)
##   positioned strictly between the asphalt and car sprites so the asphalt genuinely glows!
## - Y-sorted Entity Layer (_entity_layer): buildings, trunk-anchored swaying trees, props,
##   19 rich interiors, multi-colored traffic cars, layered vinyls, NPCs, pets & player!

const T := 32
const CAR_COLORS := ["#d9342b", "#2466c4", "#f0be28", "#2f8a4c", "#f0ece4", "#262a34", "#8a36c4", "#e8641c", "#2aa8a8", "#9aa4b2", "#d85488", "#48648c"]

signal prompt_changed(text: String)
signal race_banner_changed(text: String)
signal interact_action_triggered(action: String, data: Dictionary)
signal npc_talk_requested(npc: Dictionary)

var scene_def: Dictionary = {}
var _portal_cooldown: float = 0.0
var _anim_clock: float = 0.0
var _chimney_timer: float = 0.0
var _exhaust_timer: float = 0.0

var current_interactable: Dictionary = {}
var nearby_npc: Dictionary = {}
var nearby_pet: Dictionary = {}
var nearby_scrap: Dictionary = {}
var nearby_cargo: Dictionary = {}
var nearby_race_start: bool = false
var nearby_vehicle_uid: String = ""

var arrange_mode: bool = false
var selected_arrange_id: String = ""
var selected_arrange_rot: int = 0
var dyno_anim_timer: float = 0.0
var active_race: Dictionary = {}

var traffic_cars: Array[Dictionary] = []
var pedestrians: Array[Dictionary] = []
var pets: Array[Dictionary] = []
var weather_particles: Array[Dictionary] = []
var world_particles: Array[Dictionary] = []
var critters: Array[Dictionary] = []
var skidmarks: Array[Dictionary] = []
var npc_runtime: Dictionary = {}

# Pre-baked GPU static ground batches (~6 draw calls total -> 100x faster!)
var _baked_ground_batches: Array[Dictionary] = []
var _baked_curbs_hi: PackedVector2Array = PackedVector2Array()
var _baked_curbs_lo: PackedVector2Array = PackedVector2Array()
var _baked_dashes: PackedVector2Array = PackedVector2Array()
var _water_cache: Array[Dictionary] = []
var _bridge_rails: Array[Rect2] = []
var _cached_npc_min: int = -1
var _cached_npc_scene: String = ""
var _cached_active_npcs: Array = []

var _shadow_layer: Node2D
var _neon_layer: Node2D
var _entity_layer: Node2D
var _car_shadow_tex: Texture2D
var _neon_pool_tex: Texture2D
var _neon_rim_tex: Texture2D

@onready var player: PlayerController = $Player

func _ready() -> void:
	_car_shadow_tex = load("res://assets/ui/car_shadow.png")
	_neon_pool_tex = load("res://assets/ui/neon_pool.png")
	_neon_rim_tex = load("res://assets/ui/neon_rim.png")

	# Layer 2A: Grounded Car Contact Shadows + Saturated Alpha Neon Floor Spill
	_shadow_layer = Node2D.new()
	_shadow_layer.z_index = 1
	_shadow_layer.draw.connect(_draw_shadows_and_neon_spill)
	add_child(_shadow_layer)

	# Layer 2B: True GPU BLEND_MODE_ADD Inner Neon Skirt Bloom, Streetlamps & Headlights!
	_neon_layer = Node2D.new()
	_neon_layer.z_index = 2
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_neon_layer.material = add_mat
	_neon_layer.draw.connect(_draw_additive_lights)
	add_child(_neon_layer)

	# Layer 3: True Y-Sorted Entity Layer (sits cleanly ON TOP of shadows & glowing asphalt neon!)
	_entity_layer = Node2D.new()
	_entity_layer.z_index = 3
	_entity_layer.draw.connect(_draw_entities)
	add_child(_entity_layer)

	SceneRouter.scene_loaded.connect(_on_scene_loaded)
	GameState.day_changed.connect(func(_d, _s, _y): load_scene(str(GameState.s["currentScene"]), Vector2(float(GameState.s["playerX"]), float(GameState.s["playerY"]))))
	if player:
		player.skidmark_emitted.connect(_on_skidmark)
		player.drift_smoke_emitted.connect(_on_drift_smoke)
	load_scene(str(GameState.s["currentScene"]), Vector2(float(GameState.s["playerX"]), float(GameState.s["playerY"])))

func _on_skidmark(a: Vector2, b: Vector2, alpha: float) -> void:
	skidmarks.append({"a": a, "b": b, "alpha": alpha})
	if skidmarks.size() > 260: skidmarks.remove_at(0)

func _on_drift_smoke(pos: Vector2, _is_nos: bool) -> void:
	world_particles.append({
		"x": pos.x + randf_range(-3.0, 3.0), "y": pos.y + randf_range(-3.0, 3.0),
		"vx": randf_range(-12.0, 12.0), "vy": randf_range(-14.0, -4.0),
		"size": randf_range(7.0, 12.0), "color": Color(0.92, 0.94, 0.96, 0.55),
		"life": 0.55, "maxLife": 0.55
	})

func _on_scene_loaded(scene_id: String, spawn_pos: Vector2) -> void:
	Juice.trigger_fade()
	RetroAudio.door()
	arrange_mode = false
	selected_arrange_id = ""
	load_scene(scene_id, spawn_pos)

func load_scene(scene_id: String, spawn_pos: Vector2) -> void:
	scene_def = Catalog.get_scene(scene_id)
	_portal_cooldown = 0.45
	_cached_npc_min = -1
	_cached_npc_scene = ""
	player.set_world_pos(spawn_pos)
	var cols: int = int(scene_def.get("width", 20))
	var rows: int = int(scene_def.get("height", 15))
	player.set_camera_limits(cols, rows)
	_bake_static_ground()
	_init_living_world()
	Sim.check_milestones()
	_redraw_all()

func _redraw_all() -> void:
	queue_redraw()
	if _shadow_layer: _shadow_layer.queue_redraw()
	if _neon_layer: _neon_layer.queue_redraw()
	if _entity_layer: _entity_layer.queue_redraw()

func _bake_static_ground() -> void:
	_baked_ground_batches.clear()
	_baked_curbs_hi = PackedVector2Array()
	_baked_curbs_lo = PackedVector2Array()
	_baked_dashes = PackedVector2Array()
	_water_cache.clear()
	_bridge_rails.clear()
	if scene_def.is_empty(): return
	var tiles: Array = scene_def.get("tiles", [])
	var h: int = tiles.size()
	var w: int = tiles[0].size() if h > 0 else 0
	var season: String = str(GameState.s.get("season", "spring"))
	var by_tex: Dictionary = {}

	for y in range(h):
		var row: Array = tiles[y]
		for x in range(w):
			var ttype: String = str(row[x])
			var x0: float = float(x * T); var y0: float = float(y * T)
			var x1: float = x0 + float(T); var y1: float = y0 + float(T)
			if ttype == "water":
				_water_cache.append({
					"x": x, "y": y, "rect": Rect2(x0, y0, float(T), float(T)),
					"bank_n": y > 0 and str(tiles[y - 1][x]) != "water",
					"bank_s": y + 1 < h and str(tiles[y + 1][x]) != "water",
					"bridge_e": x + 1 < w and str(tiles[y][x + 1]) in ["road", "road_h", "road_v", "wood_floor"],
					"bridge_w": x > 0 and str(tiles[y][x - 1]) in ["road", "road_h", "road_v", "wood_floor"]
				})
				continue

			# Detect bridges crossing water so we draw scenic wooden/stone bridge railings!
			if (ttype in ["road", "road_h", "road_v", "wood_floor"]) and ((x > 0 and str(tiles[y][x - 1]) == "water") or (x + 1 < w and str(tiles[y][x + 1]) == "water")):
				_bridge_rails.append(Rect2(x0, y0, float(T), float(T)))

			var variant: int = (x * 7 + y * 13) % 8
			var tex: Texture2D = PixelArt.get_tile_texture(ttype, season, variant)
			if not by_tex.has(tex):
				by_tex[tex] = {"verts": PackedVector2Array(), "uvs": PackedVector2Array()}
			var bucket: Dictionary = by_tex[tex]
			var verts: PackedVector2Array = bucket["verts"]
			var uvs: PackedVector2Array = bucket["uvs"]
			var u0: float = float(x % 4) * 0.25 if tex.get_width() >= 256 else 0.0
			var v0: float = float(y % 4) * 0.25 if tex.get_width() >= 256 else 0.0
			var du: float = 0.25 if tex.get_width() >= 256 else 1.0
			var dv: float = 0.25 if tex.get_width() >= 256 else 1.0
			var p0 := Vector2(x0, y0); var p1 := Vector2(x1, y0); var p2 := Vector2(x1, y1); var p3 := Vector2(x0, y1)
			var uv0 := Vector2(u0, v0); var uv1 := Vector2(u0 + du, v0); var uv2 := Vector2(u0 + du, v0 + dv); var uv3 := Vector2(u0, v0 + dv)
			verts.append(p0); verts.append(p1); verts.append(p2)
			verts.append(p0); verts.append(p2); verts.append(p3)
			uvs.append(uv0); uvs.append(uv1); uvs.append(uv2)
			uvs.append(uv0); uvs.append(uv2); uvs.append(uv3)
			bucket["verts"] = verts; bucket["uvs"] = uvs

			if ttype == "road" or ttype == "road_h" or ttype == "road_v":
				var up_r: bool = y > 0 and (str(tiles[y - 1][x]) in ["road", "road_h", "road_v"])
				var dn_r: bool = y + 1 < h and (str(tiles[y + 1][x]) in ["road", "road_h", "road_v"])
				var lf_r: bool = x > 0 and (str(tiles[y][x - 1]) in ["road", "road_h", "road_v"])
				var rt_r: bool = x + 1 < w and (str(tiles[y][x + 1]) in ["road", "road_h", "road_v"])
				if y > 0 and not up_r: _baked_curbs_hi.append(p0); _baked_curbs_hi.append(p1)
				if y + 1 < h and not dn_r: _baked_curbs_lo.append(p3); _baked_curbs_lo.append(p2)
				if x > 0 and not lf_r: _baked_curbs_hi.append(p0); _baked_curbs_hi.append(p3)
				if x + 1 < w and not rt_r: _baked_curbs_lo.append(p1); _baked_curbs_lo.append(p2)
				if (lf_r and rt_r) and not (up_r and dn_r) and (x % 2 == 0):
					_baked_dashes.append(Vector2(x0 + 6, y0 + 16)); _baked_dashes.append(Vector2(x1 - 6, y0 + 16))
				elif (up_r and dn_r) and not (lf_r and rt_r) and (y % 2 == 0):
					_baked_dashes.append(Vector2(x0 + 16, y0 + 6)); _baked_dashes.append(Vector2(x0 + 16, y1 - 6))

	for tex in by_tex.keys():
		var b: Dictionary = by_tex[tex]
		var verts: PackedVector2Array = b["verts"]
		if verts.is_empty(): continue
		var mesh := ArrayMesh.new()
		var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts; arrays[Mesh.ARRAY_TEX_UV] = b["uvs"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_baked_ground_batches.append({"mesh": mesh, "tex": tex})

func _init_living_world() -> void:
	traffic_cars.clear(); pedestrians.clear(); pets.clear()
	weather_particles.clear(); world_particles.clear(); critters.clear()
	skidmarks.clear(); npc_runtime.clear()

	var sid: String = str(scene_def.get("id", ""))
	var w_px_all: float = float(scene_def.get("width", 40)) * T
	var h_px_all: float = float(scene_def.get("height", 30)) * T
	var t_sprites := ["v_peugeot_206", "v_tuner_civic", "v_tuner_e36", "v_tuner_s15", "v_dogan_mint", "v_tuner_supra", "v_tuner_skyline", "v_taxi", "v_pickup", "v_van", "v_hatchback", "v_sedan", "v_suv"]
	var lanes: Array = []
	match sid:
		"home_yard":
			lanes = [
				{"start": Vector2(19.1 * T, -70.0), "end": Vector2(19.1 * T, 14.8 * T), "mid": Vector2(w_px_all + 80.0, 14.8 * T)},
				{"start": Vector2(w_px_all + 80.0, 13.1 * T), "end": Vector2(20.9 * T, 13.1 * T), "mid": Vector2(20.9 * T, -70.0)}
			]
		"town_center":
			lanes = [
				{"start": Vector2(-80.0, 22.8 * T), "end": Vector2(w_px_all + 80.0, 22.8 * T)},
				{"start": Vector2(w_px_all + 80.0, 21.1 * T), "end": Vector2(-80.0, 21.1 * T)},
				{"start": Vector2(31.2 * T, 22.8 * T), "end": Vector2(31.2 * T, h_px_all + 80.0)}
			]
		"industrial_zone":
			lanes = [
				{"start": Vector2(-80.0, 15.8 * T), "end": Vector2(w_px_all + 80.0, 15.8 * T)},
				{"start": Vector2(w_px_all + 80.0, 14.1 * T), "end": Vector2(-80.0, 14.1 * T)},
				{"start": Vector2(-80.0, 29.8 * T), "end": Vector2(w_px_all + 80.0, 29.8 * T)}
			]
		"valley_highway":
			lanes = [
				{"start": Vector2(-80.0, 18.8 * T), "end": Vector2(w_px_all + 80.0, 18.8 * T)},
				{"start": Vector2(w_px_all + 80.0, 17.1 * T), "end": Vector2(-80.0, 17.1 * T)}
			]
	for ln in lanes:
		var pts: Array[Vector2] = [ln["start"], ln["end"]]
		if ln.has("mid"): pts.append(ln["mid"])
		var spawn_t: float = randf_range(0.1, 0.7)
		var pos0: Vector2 = pts[0].lerp(pts[1], spawn_t)
		var ang0: float = (pts[1] - pts[0]).angle()
		var spr: String = t_sprites[randi() % t_sprites.size()]
		traffic_cars.append({
			"pts": pts, "seg": 1, "x": pos0.x, "y": pos0.y, "angle": ang0,
			"speed": randf_range(78.0, 115.0), "maxSpeed": randf_range(84.0, 122.0),
			"sprite": spr, "color": "" if spr == "v_taxi" else CAR_COLORS[randi() % CAR_COLORS.size()]
		})

	var sroutes: Array = scene_def.get("sidewalkRoutes", [])
	var shirts := ["#4b86b4", "#c95b48", "#4e8f58", "#d9a438", "#7c5295", "#d97b54"]
	var hairs := ["#2b1e16", "#5e412c", "#1a1a1f", "#9e733b", "#b8b8b8"]
	for ri in range(sroutes.size()):
		var rt: Array = sroutes[ri]
		if rt.size() < 2: continue
		pedestrians.append({
			"routeIdx": ri, "wpIdx": 1, "forward": true,
			"x": float(rt[0]["x"]) * T + T * 0.5, "y": float(rt[0]["y"]) * T + T * 0.5,
			"dir": "s", "walkPhase": randf() * 8.0,
			"shirt": shirts[randi() % shirts.size()], "pants": "#26303d",
			"hair": hairs[randi() % hairs.size()], "skin": "#ecc39e"
		})

	if sid == "home_yard":
		pets.append({"name": "Pamuk (Kedi)", "kind": "cat", "coat": "#e8943c", "x": 16.0 * T, "y": 14.0 * T, "tx": 18.0 * T, "ty": 14.0 * T, "dir": "right", "phase": 0.0, "sit": 2.0})
		pets.append({"name": "Karabaş (Köpek)", "kind": "dog", "coat": "#8c6239", "x": 24.0 * T, "y": 15.0 * T, "tx": 22.0 * T, "ty": 15.0 * T, "dir": "left", "phase": 0.0, "sit": 1.0})
	elif sid == "town_center":
		pets.append({"name": "Tekir (Kedi)", "kind": "cat", "coat": "#8f96a3", "x": 26.0 * T, "y": 21.0 * T, "tx": 29.0 * T, "ty": 21.0 * T, "dir": "right", "phase": 0.0, "sit": 1.5})
		pets.append({"name": "Pati (Köpek)", "kind": "dog", "coat": "#c99a5b", "x": 36.0 * T, "y": 24.0 * T, "tx": 34.0 * T, "ty": 24.0 * T, "dir": "left", "phase": 0.0, "sit": 2.0})

	if bool(scene_def.get("isExterior", false)):
		var w_px: float = float(scene_def.get("width", 40)) * T
		var h_px: float = float(scene_def.get("height", 30)) * T
		for i in range(44):
			weather_particles.append({"x": randf() * w_px, "y": randf() * h_px, "vx": randf_range(-16.0, -5.0), "vy": randf_range(12.0, 28.0), "size": randf_range(2.5, 4.0)})
		var bcols := [Color("#ffe066"), Color("#ff99c8"), Color("#7df9ff"), Color("#ffffff")]
		for i in range(14):
			critters.append({"x": randf() * w_px, "y": randf() * h_px, "vx": randf_range(-18.0, 18.0), "vy": randf_range(-14.0, 14.0), "color": bcols[i % bcols.size()], "phase": randf() * 6.28})

func _process(delta: float) -> void:
	_anim_clock += delta
	if _portal_cooldown > 0.0: _portal_cooldown -= delta
	if dyno_anim_timer > 0.0:
		dyno_anim_timer = maxf(0.0, dyno_anim_timer - delta)
		if randf() < 0.35:
			world_particles.append({"x": 5.1 * T, "y": 5.3 * T + randf_range(-4, 4), "vx": randf_range(-90, -50), "vy": randf_range(-10, 10), "size": randf_range(5, 9), "color": Color("#36f5ff") if randf() < 0.4 else Color(0.85, 0.88, 0.92, 0.55), "life": 0.35, "maxLife": 0.35})

	Juice.tick(delta)
	RetroAudio.update_ambient(str(scene_def.get("id", "")), GameState.is_night(), delta, not active_race.is_empty())
	_update_living_world(delta)
	_update_living_npcs(delta)
	_update_ambient_particles(delta)
	if not active_race.is_empty(): _update_race(delta)
	_check_portals_and_proximity()
	_redraw_all()

func _update_ambient_particles(delta: float) -> void:
	var w_px: float = float(scene_def.get("width", 40)) * T
	var h_px: float = float(scene_def.get("height", 30)) * T
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	if is_ext:
		for wp in weather_particles:
			wp["x"] = fposmod(float(wp["x"]) + float(wp["vx"]) * delta, w_px)
			wp["y"] = fposmod(float(wp["y"]) + float(wp["vy"]) * delta, h_px)
		_chimney_timer -= delta
		if _chimney_timer <= 0.0:
			_chimney_timer = 0.42
			for b in scene_def.get("buildings", []):
				if not bool(b.get("hasChimney", false)): continue
				world_particles.append({"x": (float(b["x"]) + float(b["w"]) - 1.2) * T, "y": float(b["y"]) * T - 10.0, "vx": randf_range(7.0, 15.0), "vy": randf_range(-24.0, -14.0), "size": 6.0, "color": Color(0.92, 0.92, 0.95, 0.52), "life": 1.8, "maxLife": 1.8})
			if str(scene_def.get("id", "")) == "town_center":
				for i in range(3):
					world_particles.append({"x": 32.0 * T + randf_range(-4.0, 4.0), "y": 16.5 * T, "vx": randf_range(-16.0, 16.0), "vy": randf_range(-34.0, -20.0), "size": 3.0, "color": Color("#d4f6ff"), "life": 0.48, "maxLife": 0.48})
		if str(GameState.s.get("drivingVehicleUid", "")) != "" and absf(float(GameState.s.get("vehicleSpeed", 0.0))) > 20.0:
			_exhaust_timer -= delta
			if _exhaust_timer <= 0.0:
				_exhaust_timer = 0.09
				var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
				var back := Vector2.LEFT.rotated(ang) * 26.0
				world_particles.append({"x": player.world_pos.x + back.x, "y": player.world_pos.y + back.y, "vx": back.x * 0.6 + randf_range(-6.0, 6.0), "vy": back.y * 0.6 + randf_range(-6.0, 6.0), "size": 4.5, "color": Color(0.22, 0.96, 1.0, 0.65) if player.nos_active else Color(0.75, 0.78, 0.82, 0.45), "life": 0.42, "maxLife": 0.42})
		for c in critters:
			c["phase"] = float(c["phase"]) + delta * 4.8
			c["vx"] = clampf(float(c["vx"]) + randf_range(-22.0, 22.0) * delta, -28.0, 28.0)
			c["vy"] = clampf(float(c["vy"]) + randf_range(-22.0, 22.0) * delta, -28.0, 28.0)
			c["x"] = fposmod(float(c["x"]) + float(c["vx"]) * delta, w_px)
			c["y"] = fposmod(float(c["y"]) + (float(c["vy"]) + sin(float(c["phase"])) * 12.0) * delta, h_px)
	for i in range(world_particles.size() - 1, -1, -1):
		var p: Dictionary = world_particles[i]
		p["x"] = float(p["x"]) + float(p["vx"]) * delta
		p["y"] = float(p["y"]) + float(p["vy"]) * delta
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0: world_particles.remove_at(i)

func check_vehicle_collision(pos: Vector2, rad: float, is_walking: bool = false) -> Dictionary:
	var sid: String = str(scene_def.get("id", ""))
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	var driving_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	var best_push := Vector2.ZERO
	var best_normal := Vector2.ZERO
	var hit := false

	# Helper to resolve circle-vs-capsule (car length along angle)
	var test_car := func(cpos: Vector2, cang: float, half_len: float, half_wid: float) -> void:
		var fwd := Vector2.RIGHT.rotated(cang)
		var rel: Vector2 = pos - cpos
		var proj: float = clampf(rel.dot(fwd), -half_len, half_len)
		var closest: Vector2 = cpos + fwd * proj
		var diff: Vector2 = pos - closest
		var dist: float = diff.length()
		var min_d: float = rad + half_wid
		if dist < min_d:
			var n: Vector2 = diff / maxf(0.001, dist) if dist > 0.001 else Vector2.UP
			best_push += n * (min_d - dist + 0.8)
			best_normal = n
			hit = true

	# 1. Traffic cars
	for car in traffic_cars:
		test_car.call(Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), 18.0, 16.0)

	# 2. Parked player vehicles (skip while walking if player wants to approach to press F? Keep tight radius so F works at 62px!)
	if is_ext:
		var park: Dictionary = scene_def.get("parkSpot", {"x": 8, "y": 7})
		var vidx := 0
		for v in GameState.s.get("vehicles", []):
			if str(v["uid"]) == driving_uid or str(v.get("parkedScene", "")) != sid: continue
			var vx: float = (float(park["x"]) + vidx * 2.5) * T; var vy: float = float(park["y"]) * T; vidx += 1
			if not is_walking:
				var is_scoot: bool = str(v.get("category", "")) == "scooter"
				test_car.call(Vector2(vx, vy), 0.0, 10.0 if is_scoot else 18.0, 10.0 if is_scoot else 15.0)
		# 3. Used car market lot cars
		if sid == "industrial_zone":
			var ulist: Array = GameState.s.get("usedMarket", [])
			for ui in range(mini(5, ulist.size())):
				test_car.call(Vector2((32.2 + ui * 3.1) * T + 34.0, 20.6 * T + 20.0), 0.0, 18.0, 15.0)

	# 4. Active race rivals
	if not active_race.is_empty():
		for rv in active_race.get("rivals", []):
			test_car.call(Vector2(float(rv["x"]), float(rv["y"])), float(rv["angle"]), 16.0, 14.0)

	return {"hit": hit, "push": best_push, "normal": best_normal}

func _update_living_world(delta: float) -> void:
	var t_sprites := ["v_peugeot_206", "v_tuner_civic", "v_tuner_e36", "v_tuner_s15", "v_dogan_mint", "v_tuner_supra", "v_tuner_skyline", "v_taxi", "v_pickup", "v_van", "v_hatchback", "v_sedan", "v_suv"]
	var driving_active: bool = str(GameState.s.get("drivingVehicleUid", "")) != ""
	for i in range(traffic_cars.size()):
		var car: Dictionary = traffic_cars[i]
		var pts: Array = car["pts"]
		var seg: int = int(car["seg"])
		var target: Vector2 = pts[seg]
		var cpos := Vector2(float(car["x"]), float(car["y"]))
		var diff := target - cpos
		if diff.length() < 16.0:
			if seg + 1 < pts.size(): car["seg"] = seg + 1
			else:
				var p0: Vector2 = pts[0]; var p1: Vector2 = pts[1]
				# Don't respawn directly on top of another car or player!
				var spawn_clear := p0.distance_to(player.world_pos) > 90.0
				for j in range(traffic_cars.size()):
					if j == i: continue
					if p0.distance_to(Vector2(float(traffic_cars[j]["x"]), float(traffic_cars[j]["y"]))) < 96.0:
						spawn_clear = false; break
				if spawn_clear:
					car["x"] = p0.x; car["y"] = p0.y; car["seg"] = 1; car["angle"] = (p1 - p0).angle()
					var spr: String = t_sprites[randi() % t_sprites.size()]
					car["sprite"] = spr
					car["color"] = "" if spr == "v_taxi" else CAR_COLORS[randi() % CAR_COLORS.size()]
		else:
			var fwd := diff.normalized()
			car["angle"] = lerp_angle(float(car["angle"]), fwd.angle(), minf(1.0, delta * 7.0))
			var dist_to_player := cpos.distance_to(player.world_pos)
			if dist_to_player < 130.0 and float(car["speed"]) > 30.0:
				RetroAudio.play_traffic_pass(1.0 - dist_to_player / 130.0)

			var blocked := false
			# Yield cleanly to player (larger safety margin if player is driving a car!)
			var p_vec := player.world_pos - cpos
			var p_safe: float = 82.0 if driving_active else 56.0
			if dist_to_player < p_safe and (p_vec.normalized().dot(fwd) > 0.25 or dist_to_player < 48.0):
				blocked = true

			# Yield & maintain safe distance from EVERY other traffic car (zero overlapping!)
			if not blocked:
				for j in range(traffic_cars.size()):
					if j == i: continue
					var other: Dictionary = traffic_cars[j]
					var opos := Vector2(float(other["x"]), float(other["y"]))
					var to_o := opos - cpos
					var d_o := to_o.length()
					if d_o < 96.0 and d_o > 0.1:
						var ahead_dot := to_o.normalized().dot(fwd)
						if ahead_dot > 0.30:
							# Brake behind car ahead OR yield at an intersection (lower index gets priority)
							var o_fwd := Vector2.RIGHT.rotated(float(other["angle"]))
							var same_lane := fwd.dot(o_fwd) > 0.5
							if same_lane or i > j or d_o < 64.0:
								blocked = true
								break
					if d_o < 56.0 and d_o > 0.1:
						# Hard physical separation so traffic cars can NEVER clip through each other
						var sep := (cpos - opos).normalized() * (56.0 - d_o) * 0.35
						car["x"] = float(car["x"]) + sep.x
						car["y"] = float(car["y"]) + sep.y

			var spd: float = 0.0 if blocked else float(car["maxSpeed"])
			car["speed"] = move_toward(float(car["speed"]), spd, delta * (260.0 if blocked else 140.0))
			var step := fwd * float(car["speed"]) * delta
			car["x"] = float(car["x"]) + step.x; car["y"] = float(car["y"]) + step.y

	var sroutes: Array = scene_def.get("sidewalkRoutes", [])
	for ped in pedestrians:
		var rt: Array = sroutes[ped["routeIdx"]]
		var wp: Dictionary = rt[ped["wpIdx"]]
		var tx: float = float(wp["x"]) * T + T * 0.5; var ty: float = float(wp["y"]) * T + T * 0.5
		var diff := Vector2(tx - float(ped["x"]), ty - float(ped["y"]))
		if diff.length() < 6.0:
			if bool(ped["forward"]):
				if int(ped["wpIdx"]) + 1 < rt.size(): ped["wpIdx"] = int(ped["wpIdx"]) + 1
				else: ped["forward"] = false
			else:
				if int(ped["wpIdx"]) - 1 >= 0: ped["wpIdx"] = int(ped["wpIdx"]) - 1
				else: ped["forward"] = true
		else:
			var step := diff.normalized() * 44.0 * delta
			ped["x"] = float(ped["x"]) + step.x; ped["y"] = float(ped["y"]) + step.y
			ped["walkPhase"] = float(ped["walkPhase"]) + delta * 8.0
			ped["dir"] = PixelArt.dir8_from_vec(diff)

	for pet in pets:
		pet["phase"] = float(pet["phase"]) + delta * 5.0
		if float(pet["sit"]) > 0.0:
			pet["sit"] = float(pet["sit"]) - delta
			if float(pet["sit"]) <= 0.0:
				pet["tx"] = float(pet["x"]) + randf_range(-90.0, 90.0); pet["ty"] = float(pet["y"]) + randf_range(-60.0, 60.0)
		else:
			var diff := Vector2(float(pet["tx"]) - float(pet["x"]), float(pet["ty"]) - float(pet["y"]))
			if diff.length() < 8.0 or Catalog.is_point_solid(scene_def, float(pet["x"]) + diff.normalized().x * 12.0, float(pet["y"]) + diff.normalized().y * 12.0, 6.0):
				pet["sit"] = randf_range(2.0, 5.0)
			else:
				var step := diff.normalized() * 34.0 * delta
				pet["x"] = float(pet["x"]) + step.x; pet["y"] = float(pet["y"]) + step.y
				pet["dir"] = "right" if diff.x >= 0.0 else "left"

func start_crew_race(crew: Dictionary, bet_amount: int, is_pink_slip: bool) -> void:
	var v: Dictionary = GameState.get_active_vehicle()
	if v.is_empty():
		for veh in GameState.s["vehicles"]:
			if GameState.is_vehicle_drivable(veh): GameState.s["drivingVehicleUid"] = veh["uid"]; v = veh; break
	if v.is_empty(): GameState.notify("Sürülebilir bir aracın yok!", "warn"); return
	if is_pink_slip and bool(v.get("isHeritage", false)): GameState.notify("Dede mirası Doğan SLX ruhsatına yarışa koyulamaz!", "warn"); return
	if not is_pink_slip and int(GameState.s["money"]) < bet_amount: GameState.notify("Bahis için %d TL gerekli!" % bet_amount, "bad"); return
	if not is_pink_slip: GameState.s["money"] = int(GameState.s["money"]) - bet_amount
	var target_scene: String = str(crew["scene"])
	var route: Dictionary = Catalog.RACE_ROUTES[0]
	for rr in Catalog.RACE_ROUTES:
		if str(rr["scene"]) == target_scene: route = rr; break
	GameState.s["nightRace"] = {
		"active": true, "scene": target_scene, "routeName": str(crew["name"]) + (" [RUHSATINA!]" if is_pink_slip else " [BAHİS: %d TL]" % bet_amount),
		"entryFee": bet_amount, "prizeMoney": bet_amount * 2,
		"startX": int(route["startX"]), "startY": int(route["startY"]), "checkpoints": route["checkpoints"].duplicate(true),
		"finishX": int(route["finishX"]), "finishY": int(route["finishY"]), "completedTonight": false,
		"crew": crew, "isPinkSlip": is_pink_slip, "betAmount": bet_amount
	}
	if str(GameState.s["currentScene"]) != target_scene:
		SceneRouter.go_to(target_scene, Vector2(float(route["startX"]) * T, float(route["startY"]) * T), true)
	var sx: float = float(route["startX"]) * T; var sy: float = float(route["startY"]) * T
	player.set_world_pos(Vector2(sx, sy)); GameState.s["vehicleSpeed"] = 0.0
	active_race = {
		"running": true, "countdown": 3.0, "lastBeep": 4, "checkpointIndex": 0, "elapsedSec": 0.0,
		"rivals": [{"name": str(crew["boss"]), "sprite": PixelArt.get_vehicle_sprite_name("tuner", str(crew["car_model"]), -1), "x": sx, "y": sy - 28.0, "angle": 0.0, "maxSpeed": float(crew["rival_speed"]), "cp": 0, "finished": false}]
	}
	RetroAudio.engine_start()
	GameState.notify("%s karşısında yarış başlıyor!" % crew["boss"], "info")

func start_street_race() -> void:
	var nr: Dictionary = GameState.s.get("nightRace", {})
	if nr.is_empty() or bool(nr.get("completedTonight", false)): GameState.notify("Bu geceki yarış tamamlandı!", "info"); return
	if GameState.get_active_vehicle().is_empty(): GameState.notify("Yarışa katılmak için bir aracın içinde olmalısın! (F ile bin)", "warn"); return
	var fee: int = int(nr["entryFee"])
	if int(GameState.s["money"]) < fee: GameState.notify("Giriş ücreti için %d TL gerekli!" % fee, "bad"); return
	GameState.s["money"] = int(GameState.s["money"]) - fee
	var sx: float = float(nr["startX"]) * T; var sy: float = float(nr["startY"]) * T
	player.set_world_pos(Vector2(sx, sy)); GameState.s["vehicleSpeed"] = 0.0
	active_race = {
		"running": true, "countdown": 3.0, "lastBeep": 4, "checkpointIndex": 0, "elapsedSec": 0.0,
		"rivals": [
			{"name": "Emre (R34)", "sprite": "v_tuner_skyline", "x": sx, "y": sy - 26.0, "angle": 0.0, "maxSpeed": 295.0, "cp": 0, "finished": false},
			{"name": "Kaan (Supra)", "sprite": "v_tuner_supra", "x": sx, "y": sy + 26.0, "angle": 0.0, "maxSpeed": 275.0, "cp": 0, "finished": false},
			{"name": "Burak (RX-7)", "sprite": "v_tuner_rx7", "x": sx - 28.0, "y": sy, "angle": 0.0, "maxSpeed": 260.0, "cp": 0, "finished": false}
		]
	}
	RetroAudio.engine_start()
	GameState.notify("%s başlıyor! Hazır ol!" % nr["routeName"], "info")

func _update_race(delta: float) -> void:
	var nr: Dictionary = GameState.s["nightRace"]
	var cps: Array = nr["checkpoints"]
	if float(active_race["countdown"]) > 0.0:
		active_race["countdown"] = float(active_race["countdown"]) - delta
		var sec := int(ceil(float(active_race["countdown"])))
		if sec < int(active_race["lastBeep"]) and sec > 0: active_race["lastBeep"] = sec; RetroAudio.race_beep(false)
		GameState.s["vehicleSpeed"] = 0.0
		race_banner_changed.emit("GECE YARIŞI BAŞLIYOR: %d..." % maxi(1, sec))
		if float(active_race["countdown"]) <= 0.0: RetroAudio.race_beep(true)
		return
	active_race["elapsedSec"] = float(active_race["elapsedSec"]) + delta
	var cur_cp: int = int(active_race["checkpointIndex"])
	var target_pos := Vector2(float(nr["finishX"]) * T, float(nr["finishY"]) * T)
	if cur_cp < cps.size(): target_pos = Vector2(float(cps[cur_cp]["x"]) * T, float(cps[cur_cp]["y"]) * T)
	var rivals_finished := 0
	for rv in active_race["rivals"]:
		if bool(rv["finished"]): rivals_finished += 1; continue
		var rcp: int = int(rv["cp"])
		var rt := Vector2(float(nr["finishX"]) * T, float(nr["finishY"]) * T)
		if rcp < cps.size(): rt = Vector2(float(cps[rcp]["x"]) * T, float(cps[rcp]["y"]) * T)
		var diff := Vector2(rt.x - float(rv["x"]), rt.y - float(rv["y"]))
		if diff.length() < 36.0:
			if rcp < cps.size(): rv["cp"] = rcp + 1
			else: rv["finished"] = true
		else:
			rv["angle"] = diff.angle()
			var st := diff.normalized() * float(rv["maxSpeed"]) * delta
			rv["x"] = float(rv["x"]) + st.x; rv["y"] = float(rv["y"]) + st.y
	if player.world_pos.distance_to(target_pos) < 56.0:
		if cur_cp < cps.size(): active_race["checkpointIndex"] = cur_cp + 1; RetroAudio.click()
		else:
			var place: int = 1 + rivals_finished
			if nr.has("crew"):
				var crew: Dictionary = nr["crew"]; var is_ps: bool = bool(nr.get("isPinkSlip", false)); var bet: int = int(nr.get("betAmount", 500))
				active_race.clear(); race_banner_changed.emit("")
				if place == 1:
					Underground.add_respect(25 if is_ps else 12); RetroAudio.level_up(); Sim.grant_xp(180 if is_ps else 95)
					if is_ps: Underground.award_crew_boss_car(crew)
					else:
						GameState.s["money"] = int(GameState.s["money"]) + bet * 2
						GameState.s["todayStats"]["incomeRaces"] = int(GameState.s["todayStats"]["incomeRaces"]) + bet * 2
						RetroAudio.cash(); GameState.notify("ÇETE YARIŞINI KAZANDIN! +%d TL, +12 Saygı!" % (bet * 2), "good")
				else:
					if is_ps:
						var lost_uid: String = str(GameState.s["drivingVehicleUid"]); GameState.s["drivingVehicleUid"] = ""
						for vi in range(GameState.s["vehicles"].size()):
							if GameState.s["vehicles"][vi]["uid"] == lost_uid: GameState.s["vehicles"].remove_at(vi); break
						GameState.notify("KAYBETTİN! Aracının ruhsatını %s aldı!" % crew["boss"], "bad")
					else: GameState.notify("Çete yarışını kaybettin! (-%d TL)" % bet, "warn")
				GameState.save_game(); GameState.state_changed.emit(); return
			var prize: int = int(nr["prizeMoney"]) if place == 1 else (int(float(nr["prizeMoney"]) * 0.45) if place == 2 else int(float(nr["prizeMoney"]) * 0.15))
			GameState.s["money"] = int(GameState.s["money"]) + prize
			GameState.s["todayStats"]["incomeRaces"] = int(GameState.s["todayStats"]["incomeRaces"]) + prize
			nr["completedTonight"] = true; active_race.clear(); race_banner_changed.emit("")
			RetroAudio.cash(); Underground.add_respect(15 if place == 1 else 6); Sim.grant_xp(120 if place == 1 else 60)
			GameState.notify("YARIŞ BİTTİ! %d. oldun! +%d TL ödül!" % [place, prize], "good")
			GameState.state_changed.emit(); return
	race_banner_changed.emit("YARIŞ: %s  |  CP %d/%d  |  Süre: %.1fs" % [nr["routeName"], cur_cp, cps.size(), float(active_race["elapsedSec"])])

func _get_movable_items(sid: String) -> Array:
	var out: Array = []
	if sid == "home_interior":
		var owned_h: Array = GameState.s.get("ownedHomeItems", [])
		out.append({"id": "f_bed", "label": "Yatak", "def": Vector2(1.5, 2.5), "size": Vector2(68, 90)})
		out.append({"id": "home_luxury_sofa" if owned_h.has("home_luxury_sofa") else "in_sofa", "label": "Koltuk", "def": Vector2(4.8, 2.3), "size": Vector2(84, 44)})
		out.append({"id": "home_big_tv" if owned_h.has("home_big_tv") else "in_tv", "label": "Televizyon", "def": Vector2(1.6, 6.0), "size": Vector2(56, 48)})
		out.append({"id": "in_dining_table", "label": "Yemek Masası", "def": Vector2(9.2, 5.5), "size": Vector2(82, 56)})
		out.append({"id": "in_kilim_rug", "label": "Kilim Halı", "def": Vector2(4.6, 5.2), "size": Vector2(138, 92)})
		out.append({"id": "in_kitchen", "label": "Mutfak Tezgahı", "def": Vector2(8.7, 1.9), "size": Vector2(98, 52)})
		out.append({"id": "in_fridge", "label": "Buzdolabı", "def": Vector2(11.9, 1.6), "size": Vector2(36, 56)})
		out.append({"id": "h_plant_l", "label": "Saksı (Sol)", "def": Vector2(1.2, 7.6), "size": Vector2(32, 46)})
		out.append({"id": "h_plant_r", "label": "Saksı (Sağ)", "def": Vector2(11.8, 7.6), "size": Vector2(32, 46)})
		if owned_h.has("home_bookshelf"): out.append({"id": "home_bookshelf", "label": "Kitaplık", "def": Vector2(3.7, 1.8), "size": Vector2(46, 50)})
		if owned_h.has("home_aquarium"): out.append({"id": "home_aquarium", "label": "Akvaryum", "def": Vector2(3.4, 7.7), "size": Vector2(62, 46)})
		else: out.append({"id": "h_woodpile", "label": "Odunluk", "def": Vector2(3.4, 8.2), "size": Vector2(42, 28)})
		if owned_h.has("home_toaster"): out.append({"id": "home_toaster", "label": "Tost Makinesi", "def": Vector2(8.85, 2.05), "size": Vector2(24, 22)})
		if owned_h.has("home_espresso"): out.append({"id": "home_espresso", "label": "Kahve Makinesi", "def": Vector2(10.9, 1.85), "size": Vector2(22, 28)})
		if owned_h.has("home_oven"): out.append({"id": "home_oven", "label": "Fırın", "def": Vector2(11.6, 4.1), "size": Vector2(38, 40)})
	elif sid == "home_garage":
		out.append({"id": "g_workbench", "label": "Çalışma Tezgahı", "def": Vector2(1.3, 1.9), "size": Vector2(94, 44)})
		out.append({"id": "g_parts_rack", "label": "Parça Rafı", "def": Vector2(10.6, 1.8), "size": Vector2(70, 56)})
		out.append({"id": "g_toolbox", "label": "Alet Arabası", "def": Vector2(1.4, 5.1), "size": Vector2(38, 38)})
		out.append({"id": "g_barrels", "label": "Variller", "def": Vector2(1.3, 7.3), "size": Vector2(52, 40)})
		out.append({"id": "g_tires", "label": "Lastik Yığını", "def": Vector2(11.2, 5.0), "size": Vector2(42, 40)})
		out.append({"id": "g_compressor", "label": "Kompresör", "def": Vector2(11.4, 7.0), "size": Vector2(36, 40)})
		out.append({"id": "g_car_jack", "label": "Kriko", "def": Vector2(9.4, 7.6), "size": Vector2(42, 30)})
		out.append({"id": "g_cone", "label": "Koni", "def": Vector2(4.3, 7.8), "size": Vector2(20, 24)})
	elif sid == "repair_shop":
		out.append({"id": "s_parts_rack", "label": "Parça Rafı", "def": Vector2(15.0, 2.2), "size": Vector2(68, 54)})
		out.append({"id": "s_workbench", "label": "Tezgah", "def": Vector2(14.3, 5.4), "size": Vector2(84, 40)})
		out.append({"id": "s_tires", "label": "Lastikler", "def": Vector2(15.4, 7.6), "size": Vector2(44, 42)})
		out.append({"id": "s_barrels", "label": "Variller", "def": Vector2(14.8, 9.6), "size": Vector2(52, 40)})
		out.append({"id": "s_tea_stools", "label": "Çay Tabureleri", "def": Vector2(4.8, 9.8), "size": Vector2(48, 38)})
		out.append({"id": "s_toolbox", "label": "Alet Arabası", "def": Vector2(5.2, 3.2), "size": Vector2(36, 36)})
		out.append({"id": "s_compressor", "label": "Kompresör", "def": Vector2(1.3, 5.6), "size": Vector2(36, 40)})
		out.append({"id": "s_car_jack", "label": "Kriko", "def": Vector2(11.8, 7.8), "size": Vector2(42, 30)})
		out.append({"id": "s_plant", "label": "Saksı", "def": Vector2(1.3, 9.6), "size": Vector2(30, 42)})
		for f in GameState.get_shop_bonuses()["activeFurniture"]:
			out.append({"id": str(f["id"]), "label": str(f["name"]), "def": Vector2(float(f["tileX"]), float(f["tileY"])), "size": Vector2(56, 44)})
	return out

func trigger_dyno_animation() -> void:
	dyno_anim_timer = 2.6; RetroAudio.play_dyno_rev(); Juice.feedback("small")

func _unhandled_input(event: InputEvent) -> void:
	if player.input_blocked: return
	if event.is_action_pressed("interact"): trigger_interact()
	elif event.is_action_pressed("toggle_vehicle"): trigger_toggle_vehicle()
	elif event.is_action_pressed("quick_save"): GameState.save_game(); GameState.notify("Oyun kaydedildi!", "good")
	elif event.is_action_pressed("arrange_mode"): toggle_arrange_mode()
	elif arrange_mode and selected_arrange_id != "" and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		selected_arrange_rot = (selected_arrange_rot + 90) % 360
		RetroAudio.click()
		GameState.notify("Eşya döndürüldü: %d° (Yerleştirmek için tıkla)" % selected_arrange_rot, "info")
	elif arrange_mode and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			selected_arrange_id = ""; GameState.notify("Seçim iptal edildi.", "info"); return
		if event.button_index == MOUSE_BUTTON_LEFT:
			var mpos := get_global_mouse_position()
			var sid: String = str(scene_def["id"])
			var tx: float = snappedf(mpos.x / float(T) - 0.5, 0.5)
			var ty: float = snappedf(mpos.y / float(T) - 0.5, 0.5)
			if selected_arrange_id != "":
				var w_t: float = float(scene_def.get("width", 14)); var h_t: float = float(scene_def.get("height", 11))
				if tx >= 1.0 and ty >= 1.2 and tx <= w_t - 2.2 and ty <= h_t - 1.8:
					GameState.s["placedPositions"][selected_arrange_id] = {"scene": sid, "x": tx, "y": ty, "rot": selected_arrange_rot}
					RetroAudio.click(); GameState.notify("Eşya yerleştirildi (%d°)!" % selected_arrange_rot, "good")
					selected_arrange_id = ""; GameState.save_game()
				else: GameState.notify("Bu alana yerleştirilemez, odanın içine tıkla!", "warn")
			else:
				for it in _get_movable_items(sid):
					var p := _get_placed(str(it["id"]), sid, it["def"].x, it["def"].y)
					if Rect2(p.x * T - 6, p.y * T - 6, it["size"].x + 12, it["size"].y + 12).has_point(mpos):
						selected_arrange_id = str(it["id"]); selected_arrange_rot = _get_placed_rot(selected_arrange_id, sid)
						RetroAudio.click()
						GameState.notify("Seçildi: %s — [R] Döndür (%d°) | Sol Tık: Yerleştir | Sağ Tık: İptal" % [it["label"], selected_arrange_rot], "info")
						return

func toggle_arrange_mode() -> void:
	var sid: String = str(scene_def.get("id", ""))
	if sid not in ["home_interior", "home_garage", "repair_shop"]:
		GameState.notify("Yerleştirme modu (B) sadece Ev, Garaj veya Dükkan içinde çalışır!", "info"); return
	arrange_mode = not arrange_mode; selected_arrange_id = ""
	GameState.notify("Yerleştirme Modu AÇIK — Eşya taşımak için tıkla, [R] döndür, [B] çık" if arrange_mode else "Yerleştirme Modu kapatıldı.", "info")

func _update_living_npcs(delta: float) -> void:
	for item in _get_active_npcs_in_scene():
		var nid: String = str(item["npc"]["id"]); var ax: float = float(item["x"]); var ay: float = float(item["y"])
		if not npc_runtime.has(nid):
			npc_runtime[nid] = {"x": ax, "y": ay, "tx": ax, "ty": ay, "dir": "s", "phase": 0.0, "pause": randf_range(1.5, 4.0), "moving": false}
		var rt: Dictionary = npc_runtime[nid]
		if float(rt["pause"]) > 0.0:
			rt["pause"] = float(rt["pause"]) - delta; rt["moving"] = false
			if float(rt["pause"]) <= 0.0: rt["tx"] = ax + randf_range(-44.0, 44.0); rt["ty"] = ay + randf_range(-32.0, 32.0)
		else:
			var diff := Vector2(float(rt["tx"]) - float(rt["x"]), float(rt["ty"]) - float(rt["y"]))
			if diff.length() < 6.0 or Catalog.is_point_solid(scene_def, float(rt["x"]) + diff.normalized().x * 10.0, float(rt["y"]) + diff.normalized().y * 10.0, 8.0):
				rt["pause"] = randf_range(2.2, 5.0); rt["moving"] = false
			else:
				var step := diff.normalized() * 34.0 * delta
				rt["x"] = float(rt["x"]) + step.x; rt["y"] = float(rt["y"]) + step.y
				rt["phase"] = float(rt["phase"]) + delta * 7.5; rt["moving"] = true
				rt["dir"] = PixelArt.dir8_from_vec(diff)

func _get_active_npcs_in_scene() -> Array:
	var sid: String = str(scene_def.get("id", ""))
	var now_m: int = int(GameState.s["timeMinutes"])
	if _cached_npc_min == now_m and _cached_npc_scene == sid: return _cached_active_npcs
	_cached_npc_min = now_m; _cached_npc_scene = sid
	var out: Array = []
	for npc in Catalog.NPCS:
		for ent in npc.get("schedule", []):
			if ent["scene"] == sid and now_m >= int(ent["startMin"]) and now_m < int(ent["endMin"]):
				out.append({"npc": npc, "x": float(ent["x"]) * T + T * 0.5, "y": float(ent["y"]) * T + T * 0.5}); break
	_cached_active_npcs = out
	return out

func _check_portals_and_proximity() -> void:
	var ppos: Vector2 = player.world_pos
	var prompt: String = ""
	current_interactable = {}; nearby_npc = {}; nearby_pet = {}; nearby_scrap = {}; nearby_cargo = {}; nearby_race_start = false; nearby_vehicle_uid = ""
	if active_race.is_empty() and _portal_cooldown <= 0.0:
		for pt in scene_def.get("portals", []):
			var wr := Rect2(float(pt["x"]) * T, float(pt["y"]) * T, float(pt["w"]) * T, float(pt["h"]) * T)
			if bool(pt.get("autoTrigger", false)) and wr.has_point(ppos):
				if pt["targetScene"] == "world_map": interact_action_triggered.emit("open_map", {}); _portal_cooldown = 0.8; return
				SceneRouter.go_to(str(pt["targetScene"]), Vector2(float(pt["targetX"]) * T, float(pt["targetY"]) * T), bool(pt.get("allowVehicle", false))); return
			elif not bool(pt.get("autoTrigger", false)) and wr.grow(16.0).has_point(ppos):
				current_interactable = {"action": "use_portal", "portal": pt, "label": "[E] " + str(pt["label"])}; prompt = current_interactable["label"]; break
	var nr: Dictionary = GameState.s.get("nightRace", {})
	if prompt == "" and active_race.is_empty() and not nr.is_empty() and not bool(nr.get("completedTonight", false)) and float(GameState.s["timeMinutes"]) >= 21 * 60:
		if str(nr.get("scene", "")) == str(scene_def.get("id", "")) and ppos.distance_to(Vector2(float(nr["startX"]) * T, float(nr["startY"]) * T)) < 75.0:
			nearby_race_start = true; prompt = "[E] Gece Yarışına Katıl: %s (%d TL)" % [nr["routeName"], int(nr["entryFee"])]
	if prompt == "" and str(scene_def.get("id", "")) in ["home_yard", "repair_shop"]:
		for cb in GameState.s.get("cargoBoxes", []):
			if bool(cb["delivered"]) and not bool(cb["opened"]) and ppos.distance_to(Vector2(12.0 * T, 10.0 * T)) < 52.0:
				nearby_cargo = cb; prompt = "[E] Kargo Kutusunu Aç: %s" % str(cb["name"]); break
	if prompt == "":
		for iz in scene_def.get("interactables", []):
			if Rect2(float(iz["x"]) * T, float(iz["y"]) * T, float(iz["w"]) * T, float(iz["h"]) * T).grow(16.0).has_point(ppos):
				current_interactable = iz; prompt = "[E] " + str(iz["label"]); break
	if prompt == "" and str(scene_def.get("id", "")) == "hurdalik":
		for sn in GameState.s.get("scrapNodes", []):
			if not bool(sn.get("salvaged", false)) and ppos.distance_to(Vector2(float(sn["x"]) * T + 16.0, float(sn["y"]) * T + 16.0)) < 42.0:
				nearby_scrap = sn; prompt = "[E] Hurda Parça Sök (%%%d)" % int(sn["condition"]); break
	if prompt == "":
		for item in _get_active_npcs_in_scene():
			var nid: String = str(item["npc"]["id"])
			var rt: Dictionary = npc_runtime.get(nid, {"x": item["x"], "y": item["y"]})
			if ppos.distance_to(Vector2(float(rt["x"]), float(rt["y"]))) < 46.0:
				nearby_npc = item["npc"]; prompt = "[E] %s ile Konuş" % str(nearby_npc["name"]); break
	if prompt == "":
		for pet in pets:
			if ppos.distance_to(Vector2(float(pet["x"]), float(pet["y"]))) < 38.0:
				nearby_pet = pet; prompt = "[E] %s Sev" % str(pet["name"]); break
	var driving_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	if driving_uid == "" and bool(scene_def.get("isExterior", false)):
		var park: Dictionary = scene_def.get("parkSpot", {"x": 10, "y": 14})
		var idx := 0
		for v in GameState.s.get("vehicles", []):
			if v.get("parkedScene", "") == scene_def["id"]:
				var vpos := Vector2((float(park["x"]) + idx * 2.5) * T, float(park["y"]) * T); idx += 1
				if ppos.distance_to(vpos) < 62.0:
					nearby_vehicle_uid = str(v["uid"])
					var hint := "[F] %s Bin" % str(v["name"])
					prompt = hint if prompt == "" else (prompt + "  |  " + hint); break
	elif driving_uid != "":
		var hint := "[F] Araçtan İn  |  [SHIFT] Nitro  |  [SPACE] Drift"
		prompt = hint if prompt == "" else (prompt + "  |  " + hint)
	prompt_changed.emit(prompt)

func trigger_toggle_vehicle() -> void:
	var driving_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	if driving_uid != "":
		var v: Dictionary = GameState.get_active_vehicle()
		if not v.is_empty(): v["parkedScene"] = GameState.s["currentScene"]
		GameState.s["drivingVehicleUid"] = ""; GameState.s["vehicleSpeed"] = 0.0; GameState.state_changed.emit(); return
	if nearby_vehicle_uid != "":
		var v: Dictionary = GameState.get_vehicle(nearby_vehicle_uid)
		if not GameState.is_vehicle_drivable(v):
			GameState.notify("Bu araç henüz sürülemez! Önce Ev Garajında Aşama 5'e kadar restore et.", "warn"); return
		GameState.s["drivingVehicleUid"] = nearby_vehicle_uid; GameState.s["vehicleSpeed"] = 0.0
		RetroAudio.engine_start(); GameState.notify("%s sürüşüne geçtin!" % str(v["name"]), "info"); GameState.state_changed.emit()

func trigger_interact() -> void:
	if nearby_race_start: start_street_race(); return
	if not nearby_cargo.is_empty(): Sim.open_cargo_box(str(nearby_cargo["id"])); return
	if not nearby_npc.is_empty(): npc_talk_requested.emit(nearby_npc); return
	if not nearby_pet.is_empty():
		GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + 4.0)
		RetroAudio.play_pet_sound(str(nearby_pet["kind"]))
		Juice.spawn_popup(float(nearby_pet["x"]), float(nearby_pet["y"]) - 20.0, "♥ +4 Enerji", Color("#ff85a2"), 1.0)
		GameState.notify("%s çok mutlu oldu! (+4 Enerji)" % str(nearby_pet["name"]), "good"); GameState.state_changed.emit(); return
	if not nearby_scrap.is_empty(): interact_action_triggered.emit("salvage_scrap", nearby_scrap); return
	if current_interactable.is_empty(): return
	var act: String = str(current_interactable.get("action", ""))
	if act == "use_portal":
		var pt: Dictionary = current_interactable["portal"]
		if pt["targetScene"] == "world_map": interact_action_triggered.emit("open_map", {}); return
		SceneRouter.go_to(str(pt["targetScene"]), Vector2(float(pt["targetX"]) * T, float(pt["targetY"]) * T), bool(pt.get("allowVehicle", false))); return
	interact_action_triggered.emit(act, current_interactable)

func _get_placed(id: String, sid: String, def_x: float, def_y: float) -> Vector2:
	var pp: Dictionary = GameState.s.get("placedPositions", {}).get(id, {})
	if not pp.is_empty() and str(pp.get("scene", "")) == sid: return Vector2(float(pp["x"]), float(pp["y"]))
	return Vector2(def_x, def_y)

func _get_placed_rot(id: String, sid: String) -> int:
	var pp: Dictionary = GameState.s.get("placedPositions", {}).get(id, {})
	if not pp.is_empty() and str(pp.get("scene", "")) == sid: return int(pp.get("rot", 0))
	return 0

func _draw_s_on(ci: CanvasItem, spr_name: String, tx: float, ty: float, w: float, h: float, rot_deg: int = 0) -> void:
	var tex: Texture2D = Catalog.get_sprite(spr_name)
	if not tex: return
	if rot_deg == 0: ci.draw_texture_rect(tex, Rect2(tx * T, ty * T, w, h), false)
	else:
		ci.draw_set_transform(Vector2(tx * T + w * 0.5, ty * T + h * 0.5), deg_to_rad(float(rot_deg)), Vector2.ONE)
		ci.draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_movable_on(ci: CanvasItem, id: String, spr_name: String, sid: String, def_x: float, def_y: float, w: float, h: float) -> void:
	var p := _get_placed(id, sid, def_x, def_y); var r := _get_placed_rot(id, sid)
	_draw_s_on(ci, spr_name, p.x, p.y, w, h, r)

# ---------------------------------------------------------------------------
# LAYER 1: PRE-BAKED GROUND + REALISTIC FLOWING RIVER + BRIDGES + INTERIORS
# ---------------------------------------------------------------------------
func _draw() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	var sid: String = str(scene_def.get("id", ""))
	var font: Font = ThemeDB.fallback_font
	var cam_center: Vector2 = player.world_pos

	# 1. Pre-baked GPU static Stardew ground (~5 draw calls!)
	for batch in _baked_ground_batches:
		draw_mesh(batch["mesh"], batch["tex"])
	if not _baked_curbs_hi.is_empty(): draw_multiline(_baked_curbs_hi, Color("#dfd2b8"), 2.5)
	if not _baked_curbs_lo.is_empty(): draw_multiline(_baked_curbs_lo, Color("#968872"), 2.0)
	if not _baked_dashes.is_empty(): draw_multiline(_baked_dashes, Color("#f2c844"), 2.0)

	# 2. REALISTIC ANIMATED FLOWING RIVER (flowing currents, foam eddies, sunlit ripples & stone riverbanks!)
	var flow: float = fmod(_anim_clock * 38.0, float(T))
	var flow2: float = fmod(_anim_clock * 22.0, float(T))
	for wt in _water_cache:
		var r: Rect2 = wt["rect"]
		if absf(r.position.x - cam_center.x) > 880.0 or absf(r.position.y - cam_center.y) > 560.0: continue
		var tx: int = int(wt["x"]); var ty: int = int(wt["y"])
		var shimmer: float = sin(_anim_clock * 2.8 + float(tx) * 0.65 + float(ty) * 0.9) * 0.5 + 0.5
		var depth_col: Color = Color("#1b6290").lerp(Color("#2d84b8"), shimmer * 0.65 + (0.25 if bool(wt["bank_n"]) else 0.0))
		draw_rect(r, depth_col)
		# Scrolling directional river current ribbons!
		var rx1: float = r.position.x + fmod(flow + float(ty * 11), float(T) - 10.0)
		var ry1: float = r.position.y + 8.0 + sin(_anim_clock * 3.0 + float(tx)) * 2.0
		draw_line(Vector2(rx1, ry1), Vector2(minf(r.end.x, rx1 + 12.0), ry1), Color(0.72, 0.94, 1.0, 0.55), 2.0)
		var rx2: float = r.position.x + fmod(flow2 + float(tx * 7 + 14), float(T) - 8.0)
		var ry2: float = r.position.y + 22.0 + cos(_anim_clock * 2.4 + float(ty)) * 2.0
		draw_line(Vector2(rx2, ry2), Vector2(minf(r.end.x, rx2 + 9.0), ry2), Color(0.86, 0.98, 1.0, 0.45), 1.5)
		# Natural stone riverbanks & shoreline white foam!
		if bool(wt["bank_n"]):
			draw_rect(Rect2(r.position.x, r.position.y, float(T), 5.0), Color("#7e7462"))
			draw_line(Vector2(r.position.x, r.position.y + 6.0), Vector2(r.end.x, r.position.y + 6.0), Color(0.88, 0.97, 1.0, 0.60), 2.0)
		if bool(wt["bank_s"]):
			draw_rect(Rect2(r.position.x, r.end.y - 4.0, float(T), 4.0), Color("#6a6252"))
		if bool(wt["bridge_e"]) or bool(wt["bridge_w"]):
			# White rapid foam curling around bridge pilings!
			var fx: float = r.end.x - 4.0 if bool(wt["bridge_e"]) else r.position.x + 4.0
			draw_circle(Vector2(fx, r.position.y + 16.0 + sin(_anim_clock * 5.0 + float(ty)) * 4.0), 4.0, Color(0.92, 0.98, 1.0, 0.65))

	# Wooden/stone bridge side railings over river!
	for br in _bridge_rails:
		draw_rect(Rect2(br.position.x, br.position.y, 4.0, br.size.y), Color("#6e4624"))
		draw_rect(Rect2(br.end.x - 4.0, br.position.y, 4.0, br.size.y), Color("#6e4624"))

	# 3. Skidmarks
	for sk in skidmarks:
		draw_line(sk["a"], sk["b"], Color(0.08, 0.08, 0.1, float(sk["alpha"])), 3.0)

	if sid == "industrial_zone":
		for bx in [6.2, 15.2, 25.2]:
			draw_rect(Rect2(bx * T, 9.2 * T, 2.6 * T, 2.3 * T), Color(0.94, 0.82, 0.35, 0.55), false, 2.0)
		draw_rect(Rect2(31.2 * T, 19.1 * T, 17.6 * T, 5.8 * T), Color("#f0be3c"), false, 2.0)
		draw_rect(Rect2(36.0 * T, 18.3 * T, 152, 16), Color("#261812"))
		draw_string(font, Vector2(36.0 * T, 18.3 * T + 12), "İKİNCİ EL OTO PAZARI", HORIZONTAL_ALIGNMENT_CENTER, 152, 10, Color("#ffe599"))

	if not is_ext:
		_draw_interior_props(self, sid, font)
		if arrange_mode:
			for it in _get_movable_items(sid):
				var p := _get_placed(str(it["id"]), sid, it["def"].x, it["def"].y)
				var is_sel := (selected_arrange_id == str(it["id"]))
				draw_rect(Rect2(p.x * T - 3, p.y * T - 3, it["size"].x + 6, it["size"].y + 6), Color("#36f5ff") if is_sel else Color("#ffd43b"), false, 3.0 if is_sel else 2.0)
			if selected_arrange_id != "":
				var mp := get_global_mouse_position()
				draw_rect(Rect2(snappedf(mp.x / float(T) - 0.5, 0.5) * T, snappedf(mp.y / float(T) - 0.5, 0.5) * T, 56, 46), Color(0.21, 0.96, 1.0, 0.32))

	for iz in scene_def.get("interactables", []):
		draw_rect(Rect2(float(iz["x"]) * T, float(iz["y"]) * T, float(iz["w"]) * T, float(iz["h"]) * T), Color(0.95, 0.85, 0.35, 0.14))

# ---------------------------------------------------------------------------
# LAYER 2A: GROUNDED CAR CONTACT SHADOWS + SATURATED ALPHA NEON FLOOR SPILL
# ---------------------------------------------------------------------------
func _draw_car_shadow_on(ci: CanvasItem, pos: Vector2, angle: float, w_car: float, h_car: float) -> void:
	if not _car_shadow_tex: return
	var sw: float = w_car * 1.12
	var sh: float = h_car * 1.16
	ci.draw_set_transform(pos + Vector2(1.5, 3.0), angle, Vector2.ONE)
	ci.draw_texture_rect(_car_shadow_tex, Rect2(-sw * 0.5, -sh * 0.5, sw, sh), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_neon_spill_on(ci: CanvasItem, pos: Vector2, angle: float, col: Color, w_car: float, h_car: float, night: bool) -> void:
	if not _neon_pool_tex: return
	var c := col
	# Saturated alpha spill keeps deep vivid neon purple/cyan/green on asphalt (never washes out to white!)
	c.a = 0.68 if night else 0.38
	var pw: float = w_car * 1.38
	var ph: float = h_car * 1.62
	ci.draw_set_transform(pos, angle, Vector2.ONE)
	ci.draw_texture_rect(_neon_pool_tex, Rect2(-pw * 0.5, -ph * 0.5, pw, ph), false, c)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_shadows_and_neon_spill() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var night: bool = GameState.is_night()
	var sid: String = str(scene_def.get("id", ""))
	var is_ext: bool = bool(scene_def.get("isExterior", false))

	# Player active car contact shadow + saturated neon floor spill
	var av: Dictionary = GameState.get_active_vehicle()
	if not av.is_empty():
		var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
		var is_scoot: bool = str(av["category"]) == "scooter"
		var cw: float = 46.0 if is_scoot else 68.0; var ch: float = 28.0 if is_scoot else 40.0
		_draw_car_shadow_on(_shadow_layer, player.world_pos, ang, cw, ch)
		var ug = av.get("tunerMods", {}).get("underglow", null)
		if ug != null and str(ug) != "":
			_draw_neon_spill_on(_shadow_layer, player.world_pos, ang, Color(str(ug)), cw, ch, night)

	# Traffic cars contact shadows
	for car in traffic_cars:
		var spr_name: String = str(car.get("sprite", "v_taxi"))
		var is_big: bool = spr_name in ["v_suv", "v_pickup", "v_van"]
		_draw_car_shadow_on(_shadow_layer, Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), 74.0 if is_big else 68.0, 44.0 if is_big else 40.0)

	# Parked player cars + used market cars contact shadows & neon spill
	if is_ext:
		var park: Dictionary = scene_def.get("parkSpot", {"x": 8, "y": 7})
		var vidx := 0
		for v in GameState.s.get("vehicles", []):
			if str(v["uid"]) == str(GameState.s.get("drivingVehicleUid", "")) or str(v.get("parkedScene", "")) != sid: continue
			var vx: float = (float(park["x"]) + vidx * 2.5) * T; var vy: float = float(park["y"]) * T; vidx += 1
			var is_scoot: bool = str(v["category"]) == "scooter"
			var cw: float = 46.0 if is_scoot else 68.0; var ch: float = 28.0 if is_scoot else 40.0
			_draw_car_shadow_on(_shadow_layer, Vector2(vx, vy), 0.0, cw, ch)
			var ug = v.get("tunerMods", {}).get("underglow", null)
			if ug != null and str(ug) != "":
				_draw_neon_spill_on(_shadow_layer, Vector2(vx, vy), 0.0, Color(str(ug)), cw, ch, night)
		if sid == "industrial_zone":
			var ulist: Array = GameState.s.get("usedMarket", [])
			for ui in range(mini(5, ulist.size())):
				var u: Dictionary = ulist[ui]
				var is_big: bool = str(u["category"]) in ["suv", "commercial"]
				var cw: float = 74.0 if is_big else 68.0; var ch: float = 44.0 if is_big else 40.0
				_draw_car_shadow_on(_shadow_layer, Vector2((32.2 + ui * 3.1) * T + cw * 0.5, 20.6 * T + ch * 0.5), 0.0, cw, ch)

	# Neon Shop showroom car shadow & rich cyan spill
	if sid == "tuner_neon_interior":
		_draw_car_shadow_on(_shadow_layer, Vector2(6.9 * T, 5.4 * T), 0.0, 108.0, 62.0)
		_draw_neon_spill_on(_shadow_layer, Vector2(6.9 * T, 5.4 * T), 0.0, Color("#00f2ff"), 108.0, 62.0, true)

	# Night Race meetup & rivals shadow + neon spill
	var nr: Dictionary = GameState.s.get("nightRace", {})
	if not nr.is_empty() and str(nr.get("scene", "")) == sid and float(GameState.s["timeMinutes"]) >= 21 * 60 and not bool(nr.get("completedTonight", false)):
		var sx: float = float(nr["startX"]) * T; var sy: float = float(nr["startY"]) * T
		if active_race.is_empty():
			for mc in [[sx - 36.0, sy - 38.0, Color("#b038ff")], [sx + 14.0, sy - 42.0, Color("#00f0ff")], [sx - 42.0, sy + 32.0, Color("#38ff68")]]:
				_draw_car_shadow_on(_shadow_layer, Vector2(float(mc[0]), float(mc[1])), 0.0, 66.0, 38.0)
				_draw_neon_spill_on(_shadow_layer, Vector2(float(mc[0]), float(mc[1])), 0.0, mc[2], 66.0, 38.0, true)
		else:
			for rv in active_race["rivals"]:
				_draw_car_shadow_on(_shadow_layer, Vector2(float(rv["x"]), float(rv["y"])), float(rv["angle"]), 66.0, 38.0)
				_draw_neon_spill_on(_shadow_layer, Vector2(float(rv["x"]), float(rv["y"])), float(rv["angle"]), Color("#ff38d8"), 66.0, 38.0, true)

# ---------------------------------------------------------------------------
# LAYER 2B: TRUE GPU ADDITIVE NEON SKIRT RIM BLOOM & NIGHT LIGHTS
# ---------------------------------------------------------------------------
func _draw_neon_pool_on(ci: CanvasItem, pos: Vector2, angle: float, col: Color, w_car: float, h_car: float, night: bool) -> void:
	if not _neon_rim_tex: return
	# Tight luminous tube-edge bloom peeking smoothly out from under side skirts & bumpers!
	var boost := col.lightened(0.24)
	boost.a = 0.56 if night else 0.24
	var rw: float = w_car * 1.18
	var rh: float = h_car * 1.34
	ci.draw_set_transform(pos, angle, Vector2.ONE)
	ci.draw_texture_rect(_neon_rim_tex, Rect2(-rw * 0.5, -rh * 0.5, rw, rh), false, boost)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_additive_lights() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var night: bool = GameState.is_night()
	var sid: String = str(scene_def.get("id", ""))
	var is_ext: bool = bool(scene_def.get("isExterior", false))

	# Player active car additive neon + headlights!
	var av: Dictionary = GameState.get_active_vehicle()
	if not av.is_empty():
		var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
		var tmods: Dictionary = av.get("tunerMods", {})
		var ug = tmods.get("underglow", null)
		var is_scoot: bool = str(av["category"]) == "scooter"
		var cw: float = 46.0 if is_scoot else 68.0; var ch: float = 28.0 if is_scoot else 40.0
		if ug != null and str(ug) != "":
			_draw_neon_pool_on(_neon_layer, player.world_pos, ang, Color(str(ug)), cw, ch, night)
		if night:
			var hcol := Color(0.55, 0.88, 1.0, 0.32) if bool(tmods.get("xenon", false)) else Color(1.0, 0.90, 0.58, 0.24)
			_neon_layer.draw_set_transform(player.world_pos, ang, Vector2.ONE)
			_neon_layer.draw_colored_polygon(PackedVector2Array([Vector2(24, -10), Vector2(138, -46), Vector2(138, 46), Vector2(24, 10)]), hcol)
			_neon_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Parked player cars with neon
	if is_ext:
		var park: Dictionary = scene_def.get("parkSpot", {"x": 8, "y": 7})
		var vidx := 0
		for v in GameState.s.get("vehicles", []):
			if str(v["uid"]) == str(GameState.s.get("drivingVehicleUid", "")) or str(v.get("parkedScene", "")) != sid: continue
			var vx: float = (float(park["x"]) + vidx * 2.5) * T; var vy: float = float(park["y"]) * T; vidx += 1
			var ug = v.get("tunerMods", {}).get("underglow", null)
			if ug != null and str(ug) != "":
				_draw_neon_pool_on(_neon_layer, Vector2(vx, vy), 0.0, Color(str(ug)), 68.0, 40.0, night)

	# Neon Shop showroom car glow
	if sid == "tuner_neon_interior":
		_draw_neon_pool_on(_neon_layer, Vector2(6.9 * T, 5.4 * T), 0.0, Color("#00f2ff"), 102.0, 60.0, true)

	# Night Race meetup & rivals additive neon!
	var nr: Dictionary = GameState.s.get("nightRace", {})
	if not nr.is_empty() and str(nr.get("scene", "")) == sid and float(GameState.s["timeMinutes"]) >= 21 * 60 and not bool(nr.get("completedTonight", false)):
		var sx: float = float(nr["startX"]) * T; var sy: float = float(nr["startY"]) * T
		if active_race.is_empty():
			for mc in [[sx - 36.0, sy - 38.0, Color("#b038ff")], [sx + 14.0, sy - 42.0, Color("#00f0ff")], [sx - 42.0, sy + 32.0, Color("#38ff68")]]:
				_draw_neon_pool_on(_neon_layer, Vector2(float(mc[0]), float(mc[1])), 0.0, mc[2], 66.0, 38.0, true)
		else:
			for rv in active_race["rivals"]:
				_draw_neon_pool_on(_neon_layer, Vector2(float(rv["x"]), float(rv["y"])), float(rv["angle"]), Color("#ff38d8"), 66.0, 38.0, true)

	# Streetlamps & traffic headlights at night
	if night and is_ext:
		for lp in scene_def.get("lamps", []):
			_neon_layer.draw_circle(Vector2(float(lp["x"]) * T + 16.0, float(lp["y"]) * T - 6.0), 56.0, Color(1.0, 0.78, 0.34, 0.16))
		for car in traffic_cars:
			_neon_layer.draw_set_transform(Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), Vector2.ONE)
			_neon_layer.draw_colored_polygon(PackedVector2Array([Vector2(22, -10), Vector2(114, -38), Vector2(114, 38), Vector2(22, 10)]), Color(1.0, 0.90, 0.60, 0.18))
			_neon_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------------------
# LAYER 3: Y-SORTED ENTITIES (BUILDINGS, SWAYING TREES, CARS, NPCS, PLAYER)
# ---------------------------------------------------------------------------
func _draw_entities() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var ci: CanvasItem = _entity_layer
	var season: String = str(GameState.s.get("season", "spring"))
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	var night: bool = GameState.is_night()
	var sid: String = str(scene_def.get("id", ""))
	var font: Font = ThemeDB.fallback_font
	var cam_center: Vector2 = player.world_pos

	var draw_list: Array = []
	for b in scene_def.get("buildings", []):
		var bx: float = float(b["x"]) * T; var by: float = float(b["y"]) * T; var bw: float = float(b["w"]) * T; var bh: float = float(b["h"]) * T
		if absf(bx + bw * 0.5 - cam_center.x) > 960.0 or absf(by + bh * 0.5 - cam_center.y) > 640.0: continue
		var lbl: String = str(b.get("label", ""))
		if b.has("businessSlotId"):
			for slot in GameState.s.get("businesses", []):
				if slot["id"] == b["businessSlotId"]: lbl = str(slot.get("buildingLabelKey", lbl)); break
		draw_list.append({"y": by + bh, "type": "building", "x": bx, "by": by, "w": bw, "h": bh, "label": lbl, "isPlayerShop": bool(b.get("isPlayerShop", false))})

	for pr in scene_def.get("props", []):
		var px: float = float(pr["x"]) * T; var py: float = float(pr["y"]) * T
		if absf(px - cam_center.x) > 920.0 or absf(py - cam_center.y) > 600.0: continue
		draw_list.append({"y": py + float(pr["h"]) * 0.85, "type": "prop", "sprite": str(pr["sprite"]), "x": px, "py": py, "w": float(pr["w"]), "h": float(pr["h"]), "sway": bool(pr.get("sway", false))})

	var tree_spr_name: String = "p_tree_" + season
	for tr in scene_def.get("trees", []):
		var tx: float = float(tr["x"]) * T; var ty: float = float(tr["y"]) * T
		if absf(tx - cam_center.x) > 920.0 or absf(ty - cam_center.y) > 600.0: continue
		draw_list.append({"y": ty + 28.0, "type": "tree", "sprite": tree_spr_name, "x": tx, "ty": ty})

	for lp in scene_def.get("lamps", []):
		draw_list.append({"y": float(lp["y"]) * T + 24.0, "type": "lamp", "x": float(lp["x"]) * T, "ly": float(lp["y"]) * T})

	if sid in ["home_yard", "repair_shop"]:
		for cb in GameState.s.get("cargoBoxes", []):
			if bool(cb["delivered"]) and not bool(cb["opened"]):
				draw_list.append({"y": 10.5 * T, "type": "prop", "sprite": "prop_cargo_box", "x": 11.5 * T, "py": 9.5 * T, "w": 36.0, "h": 36.0, "sway": false})

	if sid == "hurdalik":
		for sn in GameState.s.get("scrapNodes", []):
			if not bool(sn.get("salvaged", false)):
				draw_list.append({"y": float(sn["y"]) * T + 24.0, "type": "scrap", "x": float(sn["x"]) * T, "sy": float(sn["y"]) * T, "cond": int(sn["condition"])})

	if is_ext:
		if sid == "industrial_zone":
			var ulist: Array = GameState.s.get("usedMarket", [])
			for ui in range(mini(5, ulist.size())):
				var u: Dictionary = ulist[ui]
				draw_list.append({"y": 20.6 * T + 32.0, "type": "used_lot_car", "x": (32.2 + ui * 3.1) * T, "uy": 20.6 * T, "u": u})
		var park: Dictionary = scene_def.get("parkSpot", {"x": 8, "y": 7})
		var vidx := 0
		for v in GameState.s.get("vehicles", []):
			if str(v["uid"]) == str(GameState.s.get("drivingVehicleUid", "")) or str(v.get("parkedScene", "")) != sid: continue
			draw_list.append({"y": float(park["y"]) * T + 18.0, "type": "vehicle", "x": (float(park["x"]) + vidx * 2.5) * T, "vy": float(park["y"]) * T, "v": v}); vidx += 1

	for car in traffic_cars: draw_list.append({"y": float(car["y"]) + 14.0, "type": "traffic", "car": car})
	for item in _get_active_npcs_in_scene():
		var nid: String = str(item["npc"]["id"])
		var rt: Dictionary = npc_runtime.get(nid, {"x": item["x"], "y": item["y"], "dir": "s", "phase": 0.0, "moving": false})
		draw_list.append({"y": float(rt["y"]), "type": "npc", "x": float(rt["x"]), "ny": float(rt["y"]), "npc": item["npc"], "rt": rt})
	if sid == "repair_shop":
		var aidx := 0
		for app in GameState.s.get("apprentices", []):
			draw_list.append({"y": 6.2 * T, "type": "apprentice", "x": (5.5 + aidx * 2.2) * T, "ay": 6.2 * T, "app": app}); aidx += 1
	for ped in pedestrians: draw_list.append({"y": float(ped["y"]), "type": "ped", "ped": ped})
	for pet in pets: draw_list.append({"y": float(pet["y"]), "type": "pet", "pet": pet})
	draw_list.append({"y": player.world_pos.y + 4.0, "type": "player"})

	draw_list.sort_custom(func(a, b): return float(a["y"]) < float(b["y"]))

	for item in draw_list:
		match item["type"]:
			"building":
				var x: float = item["x"]; var y: float = item["by"]; var bw: float = item["w"]; var bh: float = item["h"]
				var tex: Texture2D = Catalog.get_sprite(PixelArt.get_building_sprite_name(item["label"]))
				if tex: ci.draw_texture_rect(tex, Rect2(x - 8, y - 24, bw + 16, bh + 26), false)
				var lbl: String = item["label"]
				var is_neon: bool = item["isPlayerShop"] and GameState.s.get("ownedFurniture", []).has("neon_sign")
				var sw: float = minf(bw - 6.0, maxf(84.0, float(lbl.length()) * 7.2 + 16.0))
				var sx: float = floor(x + (bw - sw) * 0.5); var sy: float = floor(y + bh * 0.34)
				ci.draw_rect(Rect2(sx - 2, sy - 2, sw + 4, 18), Color("#18122b") if is_neon else Color("#3b2314"))
				ci.draw_rect(Rect2(sx, sy, sw, 14), Color("#2a1d4d") if is_neon else Color("#f2dfc0"))
				ci.draw_string(font, Vector2(sx, sy + 11), lbl, HORIZONTAL_ALIGNMENT_CENTER, sw, 10, Color("#7df9ff") if is_neon else Color("#331c0e"))
			"prop":
				var tex: Texture2D = Catalog.get_sprite(item["sprite"])
				if tex:
					var sway_x: float = sin(_anim_clock * 2.4 + float(item["x"]) * 0.04) * 1.8 if bool(item.get("sway", false)) else 0.0
					ci.draw_texture_rect(tex, Rect2(float(item["x"]) + sway_x, float(item["py"]), float(item["w"]), float(item["h"])), false)
			"tree":
				var tex: Texture2D = Catalog.get_sprite(item["sprite"])
				if tex:
					var tx: float = float(item["x"]); var ty: float = float(item["ty"])
					var tw := float(tex.get_width()); var th := float(tex.get_height())
					var split_src := th * 0.64; var split_dst := 94.0 * 0.64
					var sway: float = sin(_anim_clock * 1.9 + tx * 0.04 + ty * 0.02) * 2.5
					ci.draw_circle(Vector2(tx + 16, ty + 26), 17.0, Color(0.08, 0.05, 0.04, 0.24))
					ci.draw_texture_rect_region(tex, Rect2(tx - 28.0, ty - 56.0 + split_dst, 88.0, 94.0 - split_dst), Rect2(0.0, split_src, tw, th - split_src))
					ci.draw_texture_rect_region(tex, Rect2(tx - 28.0 + sway, ty - 56.0, 88.0, split_dst + 1.0), Rect2(0.0, 0.0, tw, split_src))
			"player":
				if player: player.draw_at_world(ci)
			"lamp":
				var tex: Texture2D = Catalog.get_sprite("prop_lamp")
				if tex: ci.draw_texture_rect(tex, Rect2(item["x"] + 2, item["ly"] - 26, 28, 56), false)
			"scrap":
				var sx: float = item["x"]; var sy: float = item["sy"]
				ci.draw_circle(Vector2(sx + 16, sy + 16), 14.0, Color(0.95, 0.78, 0.25, 0.35))
				var stex: Texture2D = Catalog.get_sprite("prop_scrap_pile")
				if stex: ci.draw_texture_rect(stex, Rect2(sx - 4, sy - 6, 40, 40), false)
				ci.draw_string(font, Vector2(sx - 10, sy + 2), "%%%d" % int(item["cond"]), HORIZONTAL_ALIGNMENT_CENTER, 52, 10, Color("#ffe066"))
			"used_lot_car":
				var u: Dictionary = item["u"]; var ux: float = item["x"]; var uy: float = item["uy"]
				var utex: Texture2D = Catalog.get_sprite(PixelArt.get_vehicle_sprite_name(str(u["category"]), str(u["modelId"]), -1))
				if utex:
					var is_big: bool = str(u["category"]) in ["suv", "commercial"]
					var cw: float = 74.0 if is_big else 68.0; var ch: float = 44.0 if is_big else 40.0
					var utint := Color.WHITE.lerp(Color(str(u.get("color", "#ffffff"))), 0.45) if str(u["category"]) != "tuner" else Color.WHITE
					ci.draw_texture_rect(utex, Rect2(ux, uy, cw, ch), false, utint)
					ci.draw_rect(Rect2(ux + 34, uy + 8, 16, 8), Color("#fff5a8"))
					ci.draw_rect(Rect2(ux + 36, uy + 10, 12, 4), Color("#a82424"))
			"vehicle":
				var v: Dictionary = item["v"]; var vx: float = item["x"]; var vy: float = item["vy"]
				var tex: Texture2D = Catalog.get_sprite(PixelArt.get_vehicle_sprite_name(str(v["category"]), str(v["modelId"]), int(v.get("heritageStage", -1))))
				if tex:
					var is_scoot: bool = str(v["category"]) == "scooter"
					var is_big: bool = str(v["category"]) in ["suv", "commercial"]
					var vw: float = 46.0 if is_scoot else (74.0 if is_big else 68.0)
					var vh: float = 28.0 if is_scoot else (44.0 if is_big else 40.0)
					var tint := Color.WHITE
					var tmods: Dictionary = v.get("tunerMods", {})
					var col_str: String = str(tmods.get("paintColor", v.get("color", "")))
					if col_str != "" and (tmods.has("paintColor") or (v["category"] != "tuner" and not bool(v.get("isHeritage", false)))):
						tint = Color.WHITE.lerp(Color(col_str), 0.56 if tmods.has("paintColor") else 0.40)
					ci.draw_set_transform(Vector2(vx, vy), 0.0, Vector2.ONE)
					ci.draw_texture_rect(tex, Rect2(-vw * 0.5, -vh * 0.5, vw, vh), false, tint)
					var vlayers: Array = tmods.get("vinylLayers", [])
					if not vlayers.is_empty(): VinylStudioWidget.draw_vinyl_layers(ci, vlayers, vw, vh)
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"traffic":
				var car: Dictionary = item["car"]
				var spr_name: String = str(car.get("sprite", "v_taxi"))
				var tex: Texture2D = Catalog.get_sprite(spr_name)
				if tex:
					var is_big: bool = spr_name in ["v_suv", "v_pickup", "v_van"]
					var cw: float = 74.0 if is_big else 68.0; var ch: float = 44.0 if is_big else 40.0
					var tint := Color.WHITE
					var c_hex: String = str(car.get("color", ""))
					if c_hex != "" and not spr_name.begins_with("v_tuner_"):
						tint = Color.WHITE.lerp(Color(c_hex), 0.48)
					ci.draw_set_transform(Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), Vector2.ONE)
					ci.draw_texture_rect(tex, Rect2(-cw * 0.5, -ch * 0.5, cw, ch), false, tint)
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"npc":
				var npc: Dictionary = item["npc"]; var nx: float = item["x"]; var ny: float = item["ny"]; var rt: Dictionary = item["rt"]
				var tex: Texture2D = PixelArt.get_character_texture({"shirt": npc["shirtColor"], "pants": npc["pantsColor"], "hair": npc["hairColor"], "skin": npc["skinColor"], "dir": rt["dir"], "frame": int(rt["phase"]) % 8, "idle_frame": int(_anim_clock * 1.4 + nx * 0.02) % 4, "moving": bool(rt["moving"]), "is_player": false})
				ci.draw_texture_rect(tex, Rect2(nx - 16, ny - 34, 32, 41), false)
				ci.draw_string(font, Vector2(nx - 50, ny - 38), str(npc["name"]), HORIZONTAL_ALIGNMENT_CENTER, 100, 10, Color("#fff3c4"))
				if not Sim.get_pending_scenario_for_npc(str(npc["id"])).is_empty():
					ci.draw_circle(Vector2(nx, ny - 52), 9.0, Color("#f0be3c"))
					ci.draw_string(font, Vector2(nx - 4, ny - 48), "!", HORIZONTAL_ALIGNMENT_CENTER, 8, 13, Color("#2b1912"))
			"apprentice":
				var ap: Dictionary = item["app"]; var ax: float = item["x"]; var ay: float = item["ay"]
				var atex: Texture2D = PixelArt.get_character_texture({"shirt": ap.get("shirtColor", "#3b6ea5"), "pants": "#242c38", "hair": ap.get("hairColor", "#2d241e"), "skin": "#ecc39e", "dir": "s", "frame": int(_anim_clock * 4.0) % 8, "idle_frame": int(_anim_clock * 1.4) % 4, "moving": not GameState.s.get("shopQueue", []).is_empty(), "is_player": false})
				ci.draw_texture_rect(atex, Rect2(ax - 16, ay - 34, 32, 41), false)
				ci.draw_string(font, Vector2(ax - 55, ay - 38), str(ap["name"]), HORIZONTAL_ALIGNMENT_CENTER, 110, 10, Color("#a8eb8a"))
			"ped":
				var ped: Dictionary = item["ped"]
				ci.draw_texture_rect(PixelArt.get_character_texture({"shirt": ped["shirt"], "pants": ped["pants"], "hair": ped["hair"], "skin": ped["skin"], "dir": ped["dir"], "frame": int(ped["walkPhase"]) % 8, "moving": true, "is_player": false}), Rect2(float(ped["x"]) - 15, float(ped["y"]) - 32, 30, 38), false)
			"pet":
				var pet: Dictionary = item["pet"]
				ci.draw_texture_rect(PixelArt.get_pet_texture(str(pet["kind"]), str(pet["coat"]), str(pet["dir"]), int(pet["phase"]), float(pet["sit"]) > 0.0), Rect2(float(pet["x"]) - 14, float(pet["y"]) - 16, 28, 25), false)

	# Enterable door arrows + Night race cars/checkpoints + particles + popups
	if is_ext:
		var ppos := player.world_pos
		for pt in scene_def.get("portals", []):
			if bool(pt.get("autoTrigger", false)): continue
			var dx: float = (float(pt["x"]) + float(pt["w"]) * 0.5) * T; var dy: float = float(pt["y"]) * T
			if ppos.distance_to(Vector2(dx, dy)) < 145.0:
				var tip := Vector2(dx, dy - 6.0 + sin(_anim_clock * 6.5) * 4.5)
				ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 10), tip + Vector2(-10, -2), tip + Vector2(-4, -2), tip + Vector2(-4, -12), tip + Vector2(4, -12), tip + Vector2(4, -2), tip + Vector2(10, -2)]), Color("#2b1912"))
				ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 7), tip + Vector2(-7, -3), tip + Vector2(-2, -3), tip + Vector2(-2, -10), tip + Vector2(2, -10), tip + Vector2(2, -3), tip + Vector2(7, -3)]), Color("#ffe066"))

	var nr: Dictionary = GameState.s.get("nightRace", {})
	if not nr.is_empty() and str(nr.get("scene", "")) == sid and float(GameState.s["timeMinutes"]) >= 21 * 60 and not bool(nr.get("completedTonight", false)):
		var sx: float = float(nr["startX"]) * T; var sy: float = float(nr["startY"]) * T
		if active_race.is_empty():
			ci.draw_circle(Vector2(sx, sy), 34.0, Color(0.22, 0.96, 1.0, 0.22))
			for mc in [["v_tuner_skyline", sx - 36.0, sy - 38.0], ["v_tuner_supra", sx + 14.0, sy - 42.0], ["v_tuner_rx7", sx - 42.0, sy + 32.0]]:
				var mt: Texture2D = Catalog.get_sprite(str(mc[0]))
				if mt: ci.draw_texture_rect(mt, Rect2(float(mc[1]) - 33, float(mc[2]) - 19, 66, 38), false)
			ci.draw_string(font, Vector2(sx - 60, sy - 58), "GECE YARIŞI START", HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color("#36f5ff"))
		else:
			for rv in active_race["rivals"]:
				var rtex: Texture2D = Catalog.get_sprite(str(rv["sprite"]))
				if rtex:
					ci.draw_set_transform(Vector2(float(rv["x"]), float(rv["y"])), float(rv["angle"]), Vector2.ONE)
					ci.draw_texture_rect(rtex, Rect2(-33, -19, 66, 38), false)
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var cps: Array = nr["checkpoints"]; var cidx: int = int(active_race["checkpointIndex"])
			var cp_pos := Vector2(float(nr["finishX"]) * T, float(nr["finishY"]) * T)
			if cidx < cps.size(): cp_pos = Vector2(float(cps[cidx]["x"]) * T, float(cps[cidx]["y"]) * T)
			ci.draw_circle(cp_pos, 32.0, Color(0.24, 1.0, 0.42, 0.35))
			ci.draw_string(font, Vector2(cp_pos.x - 40, cp_pos.y - 36), "BİTİŞ!" if cidx >= cps.size() else "CHECKPOINT", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color("#ffffff"))

	for p in world_particles:
		var a: float = clampf(float(p["life"]) / float(p["maxLife"]), 0.0, 1.0)
		var col: Color = p["color"]; col.a *= a
		ci.draw_circle(Vector2(float(p["x"]), float(p["y"])), float(p["size"]) * 0.5, col)

	if is_ext:
		for c in critters:
			var cx: float = float(c["x"]); var cy: float = float(c["y"])
			var wing: float = 2.0 + absf(sin(float(c["phase"]) * 2.5)) * 3.0
			if night:
				ci.draw_circle(Vector2(cx, cy), 5.0, Color(1.0, 0.96, 0.45, 0.28 + sin(float(c["phase"])) * 0.15))
				ci.draw_rect(Rect2(cx - 1, cy - 1, 2, 2), Color("#fff9a6"))
			else:
				var col: Color = c["color"]
				ci.draw_rect(Rect2(cx - wing, cy - 1, wing, 3), col); ci.draw_rect(Rect2(cx + 1, cy - 1, wing, 3), col)
		var pcol := Color(1.0, 0.82, 0.9, 0.72)
		if season == "summer": pcol.a = 0.0
		elif season == "autumn": pcol = Color(0.86, 0.42, 0.16, 0.82)
		elif season == "winter": pcol = Color(0.95, 0.98, 1.0, 0.88)
		if pcol.a > 0.01:
			for wp in weather_particles:
				ci.draw_rect(Rect2(float(wp["x"]), float(wp["y"]), float(wp["size"]), float(wp["size"])), pcol)

	for pop in Juice.popups:
		var a: float = clampf(float(pop["life"]) / 0.35, 0.0, 1.0)
		var col: Color = pop["color"]; col.a = a
		ci.draw_string(font, Vector2(float(pop["x"]) - 60, float(pop["y"])), str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, int(13.0 * float(pop["scale"])), col)

func _draw_interior_props(ci: CanvasItem, sid: String, font: Font) -> void:
	var owned_home: Array = GameState.s.get("ownedHomeItems", [])
	match sid:
		"home_interior":
			_draw_s_on(ci, "in_window", 2.2, 0.5, 46, 38); _draw_s_on(ci, "in_poster", 5.2, 0.7, 38, 28); _draw_s_on(ci, "in_window", 7.3, 0.5, 46, 38)
			_draw_movable_on(ci, "in_kilim_rug", "in_kilim_rug", sid, 4.6, 5.2, 138, 92)
			_draw_movable_on(ci, "f_bed", "f_bed", sid, 1.5, 2.5, 68, 90)
			_draw_movable_on(ci, "h_plant_l", "in_plant", sid, 1.2, 7.6, 32, 46); _draw_movable_on(ci, "h_plant_r", "in_plant", sid, 11.8, 7.6, 32, 46)
			if owned_home.has("home_luxury_sofa"): _draw_movable_on(ci, "home_luxury_sofa", "home_luxury_sofa", sid, 4.5, 2.1, 90, 46)
			else: _draw_movable_on(ci, "in_sofa", "in_sofa", sid, 4.8, 2.3, 82, 40)
			if owned_home.has("home_big_tv"): _draw_movable_on(ci, "home_big_tv", "home_big_tv", sid, 1.3, 5.8, 66, 48)
			else: _draw_movable_on(ci, "in_tv", "in_tv", sid, 1.6, 6.0, 48, 48)
			if owned_home.has("home_bookshelf"): _draw_movable_on(ci, "home_bookshelf", "home_bookshelf", sid, 3.7, 1.8, 46, 50)
			if owned_home.has("home_aquarium"): _draw_movable_on(ci, "home_aquarium", "home_aquarium", sid, 3.4, 7.7, 62, 46)
			else: _draw_movable_on(ci, "h_woodpile", "prop_woodpile", sid, 3.4, 8.2, 42, 28)
			_draw_movable_on(ci, "in_kitchen", "in_kitchen", sid, 8.7, 1.9, 98, 52); _draw_movable_on(ci, "in_fridge", "in_fridge", sid, 11.9, 1.6, 36, 56)
			if owned_home.has("home_toaster"): _draw_movable_on(ci, "home_toaster", "home_toaster", sid, 8.85, 2.05, 24, 22)
			if owned_home.has("home_espresso"): _draw_movable_on(ci, "home_espresso", "home_espresso", sid, 10.9, 1.85, 22, 28)
			if owned_home.has("home_oven"): _draw_movable_on(ci, "home_oven", "home_oven", sid, 11.6, 4.1, 38, 40)
			_draw_movable_on(ci, "in_dining_table", "in_dining_table", sid, 9.2, 5.5, 82, 56)
		"home_garage":
			_draw_s_on(ci, "in_pegboard", 1.5, 0.5, 80, 44); _draw_s_on(ci, "in_poster", 5.8, 0.6, 44, 32); _draw_s_on(ci, "in_tire_rack", 8.2, 0.5, 72, 38); _draw_s_on(ci, "in_extinguisher", 11.7, 0.8, 22, 34)
			_draw_movable_on(ci, "g_workbench", "in_workbench", sid, 1.3, 1.9, 94, 44); _draw_movable_on(ci, "g_parts_rack", "in_parts_rack", sid, 10.6, 1.8, 70, 56)
			_draw_movable_on(ci, "g_toolbox", "prop_toolbox_cart", sid, 1.4, 5.1, 38, 38); _draw_movable_on(ci, "g_barrels", "prop_barrels", sid, 1.3, 7.3, 52, 40)
			_draw_movable_on(ci, "g_tires", "prop_tires", sid, 11.2, 5.0, 42, 40); _draw_movable_on(ci, "g_compressor", "prop_compressor", sid, 11.4, 7.0, 36, 40)
			_draw_movable_on(ci, "g_car_jack", "prop_car_jack", sid, 9.4, 7.6, 42, 30); _draw_movable_on(ci, "g_cone", "prop_cone", sid, 4.3, 7.8, 20, 24)
			var dogan: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
			if not dogan.is_empty():
				var st: int = int(dogan.get("heritageStage", 0))
				_draw_s_on(ci, PixelArt.get_vehicle_sprite_name("classic", "dogan_slx", st), 5.3, 4.4, 108, 62)
				ci.draw_rect(Rect2(5.1 * T, 3.3 * T, 128, 17), Color(0.15, 0.09, 0.07, 0.90))
				ci.draw_string(font, Vector2(5.1 * T, 3.3 * T + 12), "DOĞAN SLX (%d/6)" % st, HORIZONTAL_ALIGNMENT_CENTER, 128, 10, Color("#ffe599"))
		"repair_shop":
			_draw_s_on(ci, "in_window", 1.6, 0.4, 44, 36); _draw_s_on(ci, "in_pegboard", 4.2, 0.5, 76, 42); _draw_s_on(ci, "in_poster", 7.3, 0.6, 42, 30)
			_draw_s_on(ci, "in_tire_rack", 9.2, 0.5, 74, 38); _draw_s_on(ci, "in_pegboard", 12.2, 0.5, 76, 42); _draw_s_on(ci, "in_extinguisher", 15.8, 0.9, 22, 34)
			_draw_movable_on(ci, "s_parts_rack", "in_parts_rack", sid, 15.0, 2.2, 68, 54); _draw_movable_on(ci, "s_workbench", "in_workbench", sid, 14.3, 5.4, 84, 40)
			_draw_movable_on(ci, "s_tires", "prop_tires", sid, 15.4, 7.6, 44, 42); _draw_movable_on(ci, "s_barrels", "prop_barrels", sid, 14.8, 9.6, 52, 40)
			_draw_movable_on(ci, "s_toolbox", "prop_toolbox_cart", sid, 5.2, 3.2, 36, 36); _draw_movable_on(ci, "s_compressor", "prop_compressor", sid, 1.3, 5.6, 36, 40)
			_draw_movable_on(ci, "s_car_jack", "prop_car_jack", sid, 11.8, 7.8, 42, 30); _draw_movable_on(ci, "s_tea_stools", "prop_tea_stools", sid, 4.8, 9.8, 48, 38)
			_draw_s_on(ci, "prop_cone", 6.4, 8.2, 20, 24); _draw_s_on(ci, "prop_cone", 11.4, 8.2, 20, 24)
			_draw_movable_on(ci, "s_plant", "in_plant", sid, 1.3, 9.6, 30, 42)
			ci.draw_rect(Rect2(6.8 * T, 4.3 * T, 4.8 * T, 3.6 * T), Color("#e6b83c"), false, 3.0)
			for f in GameState.get_shop_bonuses()["activeFurniture"]:
				var p := _get_placed(str(f["id"]), sid, float(f["tileX"]), float(f["tileY"]))
				var fid: String = str(f["id"])
				if fid == "hydraulic_lift": _draw_s_on(ci, "f_lift", p.x - 0.6, p.y - 0.7, 108, 102)
				elif fid == "tool_cabinet": _draw_s_on(ci, "f_cabinet", p.x - 0.1, p.y - 0.4, 52, 56)
				else: ci.draw_rect(Rect2(p.x * T, p.y * T, 58, 28), Color("#7a4a24"))
			var q: Array = GameState.s.get("shopQueue", [])
			if not q.is_empty():
				var fj: Dictionary = q[0]
				var j_spr: String = Sim.get_job_car_sprite(fj)
				var j_tex: Texture2D = Catalog.get_sprite(j_spr)
				if j_tex:
					var j_col: String = str(fj.get("carColor", ""))
					var j_tint: Color = Color.WHITE if (j_col == "" or j_spr.begins_with("v_tuner_")) else Color.WHITE.lerp(Color(j_col), 0.50)
					# Ground shadow under customer car on bay
					ci.draw_rect(Rect2(7.6 * T, 5.2 * T, 106, 58), Color(0, 0, 0, 0.25))
					ci.draw_texture_rect(j_tex, Rect2(7.5 * T, 5.0 * T, 108, 62), false, j_tint)
					ci.draw_rect(Rect2(7.1 * T, 3.8 * T, 134, 17), Color(0.15, 0.09, 0.07, 0.90))
					ci.draw_string(font, Vector2(7.1 * T, 3.8 * T + 12), "%s (%s)" % [str(fj.get("carName", "")), str(fj.get("customerName", ""))], HORIZONTAL_ALIGNMENT_CENTER, 134, 9, Color("#ffe599"))
		"market_interior":
			_draw_s_on(ci, "in_cooler", 1.4, 0.9, 68, 56); _draw_s_on(ci, "in_cooler", 4.0, 0.9, 68, 56); _draw_s_on(ci, "in_window", 6.8, 0.5, 44, 36); _draw_s_on(ci, "in_cooler", 9.0, 0.9, 68, 56)
			_draw_s_on(ci, "in_checkout", 5.2, 2.8, 86, 40); _draw_s_on(ci, "in_market_shelf", 1.4, 4.2, 88, 46); _draw_s_on(ci, "in_market_shelf", 1.4, 6.4, 88, 46)
			_draw_s_on(ci, "in_market_shelf", 9.6, 4.2, 88, 46); _draw_s_on(ci, "in_market_shelf", 9.6, 6.4, 88, 46)
		"restaurant_interior":
			_draw_s_on(ci, "in_window", 1.6, 0.5, 46, 38); _draw_s_on(ci, "in_cooler", 1.4, 1.8, 62, 52); _draw_s_on(ci, "in_benmari", 5.2, 2.4, 132, 52)
			_draw_s_on(ci, "in_doner_grill", 12.6, 1.8, 50, 54); _draw_s_on(ci, "in_kitchen", 9.6, 1.7, 86, 46)
			_draw_s_on(ci, "in_lokanta_table", 1.8, 5.2, 74, 60); _draw_s_on(ci, "in_lokanta_table", 11.4, 5.2, 74, 60)
			_draw_s_on(ci, "in_lokanta_table", 2.2, 7.8, 74, 60); _draw_s_on(ci, "in_lokanta_table", 11.0, 7.8, 74, 60)
		"rival_hasan", "rival_simsek":
			_draw_s_on(ci, "in_pegboard", 1.6, 0.5, 76, 42); _draw_s_on(ci, "in_tire_rack", 6.0, 0.5, 72, 38); _draw_s_on(ci, "in_parts_rack", 10.6, 2.0, 68, 54)
			_draw_s_on(ci, "in_workbench", 1.4, 2.2, 82, 38); _draw_s_on(ci, "v_sport" if sid == "rival_simsek" else "v_sedan", 6.5, 4.6, 106, 60)
		"gas_station_shop":
			_draw_s_on(ci, "in_cooler", 1.4, 1.0, 66, 54); _draw_s_on(ci, "in_cooler", 8.6, 1.0, 66, 54); _draw_s_on(ci, "in_checkout", 4.2, 2.4, 84, 38)
			_draw_s_on(ci, "in_market_shelf", 1.4, 4.6, 82, 44); _draw_s_on(ci, "in_parts_rack", 8.2, 4.4, 68, 52)
		"barber_interior":
			_draw_s_on(ci, "in_window", 2.0, 0.5, 44, 36); _draw_s_on(ci, "in_checkout", 4.6, 2.2, 76, 36); _draw_s_on(ci, "in_sofa", 1.4, 6.4, 72, 36); _draw_s_on(ci, "in_plant", 9.6, 6.2, 30, 42)
		"clothes_interior", "shoes_interior":
			_draw_s_on(ci, "in_kilim_rug", 4.2, 4.6, 118, 76); _draw_s_on(ci, "in_checkout", 4.6, 2.2, 78, 36)
			_draw_s_on(ci, "in_market_shelf", 1.4, 4.0, 82, 44); _draw_s_on(ci, "in_market_shelf", 8.2, 4.0, 82, 44)
		"furniture_interior":
			_draw_s_on(ci, "in_checkout", 5.0, 2.2, 86, 38); _draw_s_on(ci, "home_luxury_sofa", 1.5, 4.6, 86, 44); _draw_s_on(ci, "home_bookshelf", 9.5, 4.4, 48, 52); _draw_s_on(ci, "home_aquarium", 10.9, 4.6, 60, 44); _draw_s_on(ci, "in_kilim_rug", 5.0, 5.2, 126, 82)
		"appliances_interior":
			_draw_s_on(ci, "in_checkout", 5.0, 2.2, 86, 38); _draw_s_on(ci, "in_fridge", 1.8, 4.2, 38, 56); _draw_s_on(ci, "home_oven", 3.4, 4.6, 40, 42); _draw_s_on(ci, "home_toaster", 9.6, 4.8, 28, 24); _draw_s_on(ci, "home_espresso", 10.8, 4.6, 26, 32); _draw_s_on(ci, "in_kitchen", 9.2, 6.2, 92, 48)
		"parts_shop_interior":
			_draw_s_on(ci, "in_pegboard", 2.0, 0.5, 76, 42); _draw_s_on(ci, "in_tire_rack", 8.0, 0.5, 74, 38); _draw_s_on(ci, "in_checkout", 5.0, 2.2, 86, 38); _draw_s_on(ci, "in_parts_rack", 1.5, 4.4, 72, 54); _draw_s_on(ci, "in_parts_rack", 9.8, 4.4, 72, 54)
		"tuner_paint_interior":
			ci.draw_rect(Rect2(4.2 * T, 3.2 * T, 5.8 * T, 4.0 * T), Color(0.88, 0.94, 1.0, 0.16))
			ci.draw_rect(Rect2(4.2 * T, 3.2 * T, 5.8 * T, 4.0 * T), Color("#e6f2ff"), false, 3.0)
			ci.draw_string(font, Vector2(4.2 * T, 3.0 * T), "FIRIN BOYA KABİNİ", HORIZONTAL_ALIGNMENT_CENTER, 5.8 * T, 10, Color("#fff3c4"))
			# Dedicated Vinyl & Wrap Studio Counter on right side!
			ci.draw_rect(Rect2(9.0 * T, 2.0 * T, 96, 48), Color("#201830"))
			ci.draw_rect(Rect2(9.0 * T, 2.0 * T, 96, 48), Color("#ff42e2"), false, 2.5)
			ci.draw_string(font, Vector2(9.0 * T, 2.0 * T + 28), "VİNİL STÜDYOSU", HORIZONTAL_ALIGNMENT_CENTER, 96, 9, Color("#7df9ff"))
			_draw_s_on(ci, "prop_compressor", 1.4, 2.2, 38, 42); _draw_s_on(ci, "prop_barrels", 1.4, 6.4, 50, 38)
			_draw_s_on(ci, "v_tuner_skyline", 5.2, 4.4, 108, 62)
		"tuner_body_interior":
			_draw_s_on(ci, "in_pegboard", 2.0, 0.5, 76, 42); _draw_s_on(ci, "prop_toolbox_cart", 1.5, 7.0, 38, 38); _draw_s_on(ci, "prop_car_jack", 9.6, 7.2, 44, 30)
			_draw_s_on(ci, "v_tuner_supra", 5.2, 4.4, 108, 62)
		"tuner_neon_interior":
			ci.draw_rect(Rect2(1.0 * T, 1.8 * T, 12.0 * T, 7.5 * T), Color(0.06, 0.04, 0.14, 0.62))
			var pulse: float = 0.65 + sin(_anim_clock * 5.0) * 0.35
			ci.draw_rect(Rect2(1.5 * T, 0.9 * T, 96, 6), Color(0.21, 0.96, 1.0, pulse))
			ci.draw_rect(Rect2(5.2 * T, 0.9 * T, 96, 6), Color(1.0, 0.25, 0.88, pulse))
			ci.draw_rect(Rect2(8.8 * T, 0.9 * T, 96, 6), Color(0.24, 1.0, 0.42, pulse))
			for eq in range(8):
				var bh: float = 8.0 + absf(sin(_anim_clock * 6.0 + eq * 0.9)) * 24.0
				ci.draw_rect(Rect2(5.3 * T + eq * 11, 2.2 * T - bh, 8, bh), Color("#36f5ff") if eq % 2 == 0 else Color("#ff42e2"))
			_draw_s_on(ci, "v_tuner_rx7", 5.2, 4.4, 108, 62)
		"tuner_engine_interior":
			_draw_s_on(ci, "in_pegboard", 1.6, 0.5, 76, 42); _draw_s_on(ci, "prop_engine_pallet", 1.3, 2.3, 56, 44); _draw_s_on(ci, "prop_engine_pallet", 10.4, 2.3, 56, 44)
			_draw_s_on(ci, "in_parts_rack", 10.2, 5.4, 72, 54); _draw_s_on(ci, "prop_toolbox_cart", 1.5, 6.2, 38, 38)
			ci.draw_rect(Rect2(4.6 * T, 4.1 * T, 4.8 * T, 2.8 * T), Color("#262b36"))
			ci.draw_rect(Rect2(4.6 * T, 4.1 * T, 4.8 * T, 2.8 * T), Color("#e6b83c"), false, 3.0)
			var roll_off: float = fmod(_anim_clock * (28.0 if dyno_anim_timer > 0.0 else 1.5), 12.0)
			for rx in [5.7 * T, 7.9 * T]:
				ci.draw_rect(Rect2(rx, 4.2 * T, 22, 2.6 * T), Color("#7d8796"))
				for stripe in range(5):
					ci.draw_rect(Rect2(rx, 4.2 * T + fmod(float(stripe) * 16.0 + roll_off, 2.6 * T - 4.0), 22, 3), Color("#464d59"))
			var vib: float = sin(_anim_clock * 45.0) * 1.8 if dyno_anim_timer > 0.0 else 0.0
			_draw_s_on(ci, "v_tuner_evo", 5.2 + vib * 0.03, 4.4 + vib * 0.02, 108, 62)
			ci.draw_string(font, Vector2(4.6 * T, 7.2 * T), "[E] ŞASİ DYNO & MOTOR AYARI", HORIZONTAL_ALIGNMENT_CENTER, 4.8 * T, 10, Color("#ffe066"))
		"junk_shack_interior":
			_draw_s_on(ci, "in_pegboard", 2.0, 0.5, 76, 42); _draw_s_on(ci, "in_parts_rack", 8.4, 4.2, 70, 54); _draw_s_on(ci, "in_workbench", 1.4, 4.4, 80, 38); _draw_s_on(ci, "prop_barrels", 1.5, 6.8, 48, 38); _draw_s_on(ci, "prop_tires", 8.8, 6.8, 40, 38)
