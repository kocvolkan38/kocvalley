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
## Teslim edilen kargo kutusunun yeri (karo) ve çırakların dükkandaki yerleri.
## Bölgelerin ağaçları; hangi ağacın hangi tür olduğu yerinden belli olur, hiç değişmez.
const TREES := {
	"home_yard": ["fruit", "plane", "fruit", "willow", "birch"], "town_center": ["plane", "maple", "plane", "fruit", "birch"], "industrial_zone": ["poplar", "plane", "poplar"], "hurdalik": ["poplar", "plane"],
	"valley_highway": ["pine", "poplar", "pine", "birch", "maple"], "koc_pist": ["pine", "plane", "poplar", "maple", "pine"], "drag_strip": ["pine", "poplar", "pine", "birch"]
}
const CARGO := {"home_yard": Vector2(11.2, 8.9), "repair_shop": Vector2(7.35, 10.15)}
const SHOP_CARGO_SLOTS := [
	Vector2(7.35, 10.15),
	Vector2(10.65, 10.15),
	Vector2(6.05, 10.15),
	Vector2(11.95, 10.15),
	Vector2(7.35, 8.95),
	Vector2(10.65, 8.95),
]
const APPRENTICE_AT := [Vector2(4.2, 5.8), Vector2(4.2, 7.6), Vector2(13.4, 8.2), Vector2(10.6, 9.6)]
const CAR_COLORS := ["#d9342b", "#2466c4", "#f0be28", "#2f8a4c", "#f0ece4", "#262a34", "#8a36c4", "#e8641c", "#2aa8a8", "#9aa4b2", "#d85488", "#48648c"]

signal hints_changed(hints: Array)   ## [{action, kind, label, pos}]: nesne üstünde belirecek işaretler
signal race_offer_requested
signal race_finished(setup: Dictionary, result: Dictionary, reward: Dictionary)
signal tow_fade_requested(mid_cb: Callable)
signal interact_action_triggered(action: String, data: Dictionary)
signal npc_talk_requested(npc: Dictionary)
signal apprentice_talk_requested(app: Dictionary)

var scene_def: Dictionary = {}
var _portal_cooldown: float = 0.0
var _anim_clock: float = 0.0
var _chimney_timer: float = 0.0
var _exhaust_timer: float = 0.0

var current_interactable: Dictionary = {}
var nearby_npc: Dictionary = {}
var nearby_apprentice: Dictionary = {}
var nearby_pet: Dictionary = {}
var nearby_scrap: Dictionary = {}
var nearby_cargo: Dictionary = {}
var nearby_race_start: bool = false
var nearby_vehicle_uid: String = ""

var arrange_mode: bool = false
var paused: bool = false
var selected_arrange_id: String = ""
var selected_arrange_rot: int = 0
var dyno_anim_timer: float = 0.0
var race_session: RaceSession
var race_view := RaceView.new()
var _race_visible: bool = false
var room := RoomView.new()
var _road_closed: bool = false

var traffic := Traffic.new(self)
var traffic_cars: Array[Dictionary]:
	get: return traffic.cars
var pedestrians: Array[Dictionary] = []
var _ped_max: int = 0
var pets: Array[Dictionary] = []
var weather_particles: Array[Dictionary] = []
var world_particles: Array[Dictionary] = []
var _tow: Dictionary = {}              ## Aktif çekici kurtarma animasyonu durumu
var critters: Array[Dictionary] = []
var skidmarks: Array[Dictionary] = []
var npc_runtime: Dictionary = {}
var apprentice_runtime: Dictionary = {}
var _opening_boxes: Array[Dictionary] = []
var _cargo_floats: Array[Dictionary] = []
var _last_cargo_positions: Dictionary = {}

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
var _front_layer: Node2D       ## oyuncunun önünde kalanlar; onu örtünce çevresinde açılır (see_through.gdshader)
var _top_layer: Node2D         ## parçacık, ok, yağmur, düzenleme imleci: hiç saydamlaşmaz
var mirror := WorldMirror.new()
var draw_items: Array = []     ## bu karede çizilecekler, ayak hizasına göre sıralı
var _split: int = 0            ## draw_items içinde oyuncudan sonraki ilk sıra
var _reveal: float = 0.0
var _car_shadow_tex: Texture2D
var _neon_pool_tex: Texture2D
var _neon_rim_tex: Texture2D
var _light_soft_tex: Texture2D
var _light_cone_tex: Texture2D
## Bölgenin elle pişirilmiş zemini (scenes.json "groundArt"). Boşsa eski karo görünümü çizilir.
var _ground_art: Texture2D
## Zeminin altındaki mevsimlik bitki örtüsü ve üstündeki yaprak/kar katmanı (yoksa boş).
var _ground_veg: Texture2D
var _ground_over: Texture2D

@onready var player: PlayerController = $Player

func _ready() -> void:
	_car_shadow_tex = load("res://assets/ui/car_shadow.png")
	_neon_pool_tex = load("res://assets/ui/neon_pool.png")
	_neon_rim_tex = load("res://assets/ui/neon_rim.png")
	_light_soft_tex = load("res://assets/ui/light_soft.png")
	_light_cone_tex = load("res://assets/ui/light_cone.png")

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
	_front_layer = Node2D.new(); _front_layer.z_index = 3
	var see := ShaderMaterial.new(); see.shader = load("res://assets/shaders/see_through.gdshader"); _front_layer.material = see
	_front_layer.draw.connect(func() -> void: _draw_items(_front_layer, _split, draw_items.size()))
	add_child(_front_layer)
	_top_layer = Node2D.new(); _top_layer.z_index = 3
	_top_layer.draw.connect(_draw_top)
	add_child(_top_layer)
	mirror.setup(self)

	race_session = RaceSession.new()
	race_session.name = "RaceSession"
	race_session.race_over.connect(_on_race_over)
	add_child(race_session)

	SceneRouter.scene_loaded.connect(_on_scene_loaded)
	GameState.day_changed.connect(func(_d, _s, _y): load_scene(str(GameState.s["currentScene"]), Vector2(float(GameState.s["playerX"]), float(GameState.s["playerY"]))))
	if player:
		player.skidmark_emitted.connect(_on_skidmark)
		player.drift_smoke_emitted.connect(_on_drift_smoke)
	load_scene(str(GameState.s["currentScene"]), Vector2(float(GameState.s["playerX"]), float(GameState.s["playerY"])))
	GameState.state_changed.connect(_refresh_room)
	Sim.cargo_box_opened.connect(_on_cargo_box_opened)

## Alınan mobilya, sıradaki iş ya da yerleşim değişince odayı tazeler.
func _refresh_room() -> void:
	if not RoomView.is_room(scene_def) or GameState.s.is_empty() or str(GameState.s["currentScene"]) != str(scene_def["id"]): return
	room.refresh()
	player.world_pos = room.free_spot(player.world_pos)
	for aid in apprentice_runtime.keys():
		var rt: Dictionary = apprentice_runtime[aid]
		if str(rt.get("state", "")) == "wandering":
			rt["path"] = []
			rt["state"] = "working"
			rt["moving"] = false
			rt["pause"] = randf_range(0.8, 2.0)

func _on_skidmark(a: Vector2, b: Vector2, alpha: float) -> void:
	skidmarks.append({"a": a, "b": b, "alpha": alpha})
	if skidmarks.size() > 260: skidmarks.remove_at(0)

func tile_at(pos: Vector2) -> String:
	if scene_def.is_empty(): return ""
	var tiles: Array = scene_def.get("tiles", [])
	if tiles.is_empty(): return ""
	var tx: int = clampi(int(floor(pos.x / T)), 0, tiles[0].size() - 1)
	var ty: int = clampi(int(floor(pos.y / T)), 0, tiles.size() - 1)
	return str(tiles[ty][tx])

func is_dirt_ground(pos: Vector2) -> bool:
	if not bool(scene_def.get("isExterior", false)): return false
	return tile_at(pos) in ["dirt", "sand"]

func emit_water_splash(pos: Vector2, vel: Vector2) -> void:
	if world_particles.size() > 260: return
	var fwd: Vector2 = vel.normalized() if vel.length_squared() > 1.0 else Vector2.RIGHT
	var side := Vector2(-fwd.y, fwd.x)
	for sgn in [-1.0, 1.0]:
		for _k in range(2):
			var sp: Vector2 = side * sgn * randf_range(38.0, 76.0) - fwd * randf_range(12.0, 38.0)
			world_particles.append({
				"x": pos.x + side.x * sgn * 12.0, "y": pos.y + side.y * sgn * 12.0,
				"vx": sp.x, "vy": sp.y - 14.0, "grav": 140.0,
				"size": randf_range(3.5, 6.0),
				"color": Color("#85d4f7") if randf() < 0.6 else Color("#d9f6ff"),
				"life": 0.36, "maxLife": 0.36
			})

func _on_drift_smoke(pos: Vector2, _is_nos: bool) -> void:
	if str(GameState.s.get("drivingVehicleUid", "")) == "":
		if not is_dirt_ground(pos) or world_particles.size() > 260: return
		world_particles.append({
			"x": pos.x + randf_range(-4.0, 4.0), "y": pos.y + randf_range(0.0, 4.0),
			"vx": randf_range(-10.0, 10.0), "vy": randf_range(-12.0, -3.0),
			"size": randf_range(15.0, 21.0), "color": Color(1.0, 1.0, 1.0, 0.72),
			"life": 0.42, "maxLife": 0.42, "fx": "fx_dust"
		})
		return
	if race_session.is_running() and race_session.is_dirt(pos): # toprakta toz kalkar
		if world_particles.size() > 260: return
		world_particles.append({"x": pos.x + randf_range(-6.0, 6.0), "y": pos.y + randf_range(-6.0, 6.0), "vx": randf_range(-14.0, 14.0), "vy": randf_range(-16.0, -4.0),
			"size": randf_range(26.0, 34.0), "color": Color(1.0, 1.0, 1.0, 0.85), "life": 0.72, "maxLife": 0.72, "fx": "fx_dust"})
		return
	if race_session.is_running() and race_session.is_track: # pistte duman kalın ve uzun ömürlü
		if world_particles.size() > 260: return
		var life: float = randf_range(0.75, 1.15)
		world_particles.append({"x": pos.x + randf_range(-5.0, 5.0), "y": pos.y + randf_range(-5.0, 5.0), "vx": randf_range(-16.0, 10.0), "vy": randf_range(-20.0, -6.0),
			"size": randf_range(28.0, 36.0), "color": Color(1.0, 1.0, 1.0, 0.88), "life": life, "maxLife": life, "fx": "fx_smoke"})
		return
	world_particles.append({
		"x": pos.x + randf_range(-3.0, 3.0), "y": pos.y + randf_range(-3.0, 3.0),
		"vx": randf_range(-12.0, 12.0), "vy": randf_range(-14.0, -4.0),
		"size": randf_range(22.0, 28.0), "color": Color(1.0, 1.0, 1.0, 0.82),
		"life": 0.52, "maxLife": 0.52, "fx": "fx_smoke"
	})

func _on_scene_loaded(scene_id: String, spawn_pos: Vector2) -> void:
	Juice.trigger_fade()
	RetroAudio.door()
	arrange_mode = false
	selected_arrange_id = ""
	load_scene(scene_id, spawn_pos)

func load_scene(scene_id: String, spawn_pos: Vector2) -> void:
	race_session.abort()
	if str(GameState.s.get("drivingVehicleUid", "")) != MotorGarage.UID or not _starting: _release_guest()
	scene_def = Catalog.get_scene(scene_id)
	_portal_cooldown = 0.45
	_cached_npc_min = -1
	_cached_npc_scene = ""
	room.load_scene(scene_def)
	player.set_world_pos(room.free_spot(spawn_pos) if RoomView.is_room(scene_def) else spawn_pos)
	var cols: int = int(scene_def.get("width", 20))
	var rows: int = int(scene_def.get("height", 15))
	player.set_camera_limits(cols, rows, RoomView.is_room(scene_def))
	_bake_static_ground()
	mirror.load_scene(scene_def)
	_init_living_world()
	Sim.check_milestones()
	_redraw_all()

func _redraw_all() -> void:
	_collect_items()
	_update_reveal()
	mirror.redraw()
	queue_redraw()
	if _shadow_layer: _shadow_layer.queue_redraw()
	if _neon_layer: _neon_layer.queue_redraw()
	for n in [_entity_layer, _front_layer, _top_layer]: if n: n.queue_redraw()

## Çölde mevsim yoktur: hep yaz görünür.
func _look_season() -> String: return "summer" if str(scene_def.get("climate", "")) == "desert" else str(GameState.s.get("season", "spring"))

func _bake_static_ground() -> void:
	_baked_ground_batches.clear()
	_baked_curbs_hi = PackedVector2Array()
	_baked_curbs_lo = PackedVector2Array()
	_baked_dashes = PackedVector2Array()
	_water_cache.clear()
	_bridge_rails.clear()
	_ground_art = null; _ground_veg = null; _ground_over = null
	if scene_def.is_empty(): return
	var season: String = _look_season()
	if scene_def.has("groundArt"):
		var art: String = str(scene_def["groundArt"]); var base: String = art.trim_suffix("_ground")
		_ground_art = Catalog.get_sprite(art)
		_ground_veg = Catalog.get_sprite("%s_veg_%s" % [base, season])
		if season in ["autumn", "winter"]: _ground_over = Catalog.get_sprite("%s_over_%s" % [base, season])
	var tiles: Array = scene_def.get("tiles", [])
	var h: int = tiles.size()
	var w: int = tiles[0].size() if h > 0 else 0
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
			if _ground_veg or RoomView.is_room(scene_def): continue # pişmiş zemin bütün karoları örter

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

			if _ground_art == null and (ttype == "road" or ttype == "road_h" or ttype == "road_v"):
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

## Yarışçılar toplanınca yol trafiğe kapanır, yarış bitince açılır.
func _sync_road_closure() -> void:
	var closed: bool = (_race_visible and not race_view.is_transit_only()) or _foggy()
	if closed == _road_closed: return
	_road_closed = closed
	traffic_cars.clear()
	if not _road_closed: traffic.populate(true)

const BIG_CARS := ["v_suv", "v_pickup", "v_van", "v_dolmus"]
## Yoldaki arabalar: çoğu aile arabası, arada bir tuner.
## Akşam sokak boşalır: gözden uzaktaki yayalar evlerine gider, gece yarısı sonrası neredeyse kimse kalmaz.
static func crowd(minute: float) -> float:
	var h: float = minute / 60.0
	return 1.0 if h < 18.5 else (0.65 if h < 21.0 else (0.35 if h < 24.0 else 0.12))

func _thin_crowd(sight: float) -> void:
	var want: int = roundi(_ped_max * crowd(float(GameState.s["timeMinutes"])))
	for i in range(pedestrians.size() - 1, -1, -1):
		if pedestrians.size() <= want: return
		if Vector2(float(pedestrians[i]["x"]), float(pedestrians[i]["y"])).distance_to(player.world_pos) > sight: pedestrians.remove_at(i)

func _init_living_world() -> void:
	pedestrians.clear(); pets.clear()
	weather_particles.clear(); world_particles.clear(); critters.clear()
	skidmarks.clear(); npc_runtime.clear(); apprentice_runtime.clear()
	_opening_boxes.clear(); _cargo_floats.clear(); _last_cargo_positions.clear()

	var sid: String = str(scene_def.get("id", ""))
	_race_visible = race_view.sync(race_session, sid)
	_road_closed = (_race_visible and not race_view.is_transit_only()) or _foggy()
	traffic.setup(scene_def)
	if not _road_closed: traffic.populate()

	var sroutes: Array = scene_def.get("sidewalkRoutes", [])
	for ri in range(sroutes.size()):
		var rt: Array = sroutes[ri]
		if rt.size() < 2: continue
		var way := Vector2(float(rt[1]["x"]) - float(rt[0]["x"]), float(rt[1]["y"]) - float(rt[0]["y"])) * T
		if way.length() > 9.0 * T and not Traffic.LANES.get(sid, []).is_empty():   # uzun kaldırımda gündüz ikinci bir yaya karşıdan gelir
			var at2 := Vector2(float(rt[0]["x"]), float(rt[0]["y"])) * T + Vector2(16, 26) + way * randf_range(0.35, 0.9)
			pedestrians.append({"routeIdx": ri, "wpIdx": 0, "forward": false, "x": at2.x, "y": at2.y, "side": 10.0, "dir": "s", "walkPhase": randf() * 8.0, "look": PersonArt.passerby(randi() % 40)})
		pedestrians.append({
			"routeIdx": ri, "wpIdx": 1, "forward": true,
			"x": float(rt[0]["x"]) * T + T * 0.5, "y": float(rt[0]["y"]) * T + T * 0.5,
			"dir": "s", "walkPhase": randf() * 8.0,
			"look": PersonArt.passerby(randi() % 40)
		})
		for q in PetArt.WALKERS.get(sid, []):
			if int(q[0]) == ri: pedestrians[-1]["dog"] = {"kind": "dog", "name": "", "coat": q[1], "mark": q[2], "x": float(rt[0]["x"]) * T + 60.0, "y": float(rt[0]["y"]) * T + 22.0, "dir": "right", "phase": 0.0, "sit": 0.0}; pedestrians[-1]["rest"] = randf_range(5.0, 12.0)
	if sid == "repair_shop":
		_update_apprentices(0.0)

	_ped_max = pedestrians.size()
	_thin_crowd(0.0)
	for q in PetArt.HOMES.get(sid, []):
		var at := Vector2(float(q[4]), float(q[5])) * T
		pets.append({"kind": q[0], "name": q[1], "coat": q[2], "mark": q[3], "x": at.x, "y": at.y, "tx": at.x + 40.0, "ty": at.y, "hx": at.x, "hy": at.y, "dir": "right", "phase": randf() * 4.0, "sit": randf_range(1.0, 4.0)})
	for q in BIRDS.get(sid, []):
		for k in range(int(q[3])):
			var at := (Vector2(float(q[1]), float(q[2])) + Vector2(randf_range(-2.2, 2.2), randf_range(-1.2, 1.2))) * T
			if not _pet_ok({"z": 0}, at.x, at.y): continue
			pets.append({"kind": q[0], "name": "", "coat": ["#8f96a6", "#a8aebc", "#6f7686", "#d8dce4"][k % 4] if q[0] == "pigeon" else "#c8d0da", "mark": "", "x": at.x, "y": at.y, "tx": at.x, "ty": at.y, "hx": at.x, "hy": at.y, "dir": ["left", "right"][k % 2], "phase": randf() * 4.0, "sit": randf_range(0.5, 5.0), "z": 0.0})

	if bool(scene_def.get("isExterior", false)):
		var w_px: float = float(scene_def.get("width", 40)) * T
		var h_px: float = float(scene_def.get("height", 30)) * T
		for i in range(44):
			weather_particles.append({"x": randf() * w_px, "y": randf() * h_px, "vx": randf_range(-16.0, -5.0), "vy": randf_range(12.0, 28.0), "size": randf_range(2.5, 4.0)})
		var bcols := [Color("#ffe066"), Color("#ff99c8"), Color("#7df9ff"), Color("#ffffff")]
		for i in range(14):
			critters.append({"x": randf() * w_px, "y": randf() * h_px, "vx": randf_range(-18.0, 18.0), "vy": randf_range(-14.0, 14.0), "color": bcols[i % bcols.size()], "phase": randf() * 6.28})

func _process(delta: float) -> void:
	if paused:
		return
	_anim_clock += delta
	if _portal_cooldown > 0.0: _portal_cooldown -= delta
	if dyno_anim_timer > 0.0:
		dyno_anim_timer = maxf(0.0, dyno_anim_timer - delta)
		if randf() < 0.35:
			world_particles.append({"x": 4.9 * T, "y": 6.3 * T + randf_range(-4, 4), "vx": randf_range(-90, -50), "vy": randf_range(-10, 10), "size": randf_range(5, 9), "color": Color("#36f5ff") if randf() < 0.4 else Color(0.85, 0.88, 0.92, 0.55), "life": 0.35, "maxLife": 0.35})

	Juice.tick(delta)
	RetroAudio.update_ambient(str(scene_def.get("id", "")), GameState.is_night(), delta, race_session.is_running())
	_race_visible = race_view.sync(race_session, str(scene_def.get("id", "")))
	if _race_visible and not race_session.is_running():
		race_view.step_ambient(delta)
	_sync_road_closure()
	_update_living_world(delta)
	_update_living_npcs(delta)
	_update_apprentices(delta)
	_update_cargo_anims(delta)
	_step_tow(delta)
	_move_arrange_cursor(delta)
	_update_ambient_particles(delta)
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
		if p.has("grav"): p["vy"] = float(p["vy"]) + float(p["grav"]) * delta
		p["x"] = float(p["x"]) + float(p["vx"]) * delta
		p["y"] = float(p["y"]) + float(p["vy"]) * delta
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0: world_particles.remove_at(i)

## Bu sahnede park halindeki oyuncu araçları. Sürülen aracın yeri boş kalır, diğerleri kaymaz.
func _parked_cars() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not bool(scene_def.get("isExterior", false)): return out
	var sid: String = str(scene_def.get("id", ""))
	var park: Dictionary = scene_def.get("parkSpot", {"x": 8, "y": 7})
	var driving_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	var idx: int = 0
	for v in GameState.s.get("vehicles", []):
		if str(v.get("parkedScene", "")) != sid: continue
		var cols: int = int(park.get("cols", 99)) # dar yerlerde araçlar alt sıraya geçer
		var pos := Vector2(float(park["x"]) + (idx % cols) * 2.5, float(park["y"]) + (idx / cols) * float(park.get("rowStep", 1.5))) * T
		idx += 1
		if str(v["uid"]) != driving_uid: out.append({"v": v, "pos": pos})
	return out

## Daire (oyuncu) ile araç kapsüllerinin teması: {hit, push, normal}. normal araçtan oyuncuya bakar.
func check_vehicle_collision(pos: Vector2, rad: float, is_walking: bool = false) -> Dictionary:
	var out: Dictionary = {"hit": false, "push": Vector2.ZERO, "normal": Vector2.ZERO}
	for car in traffic_cars:
		_hit_test(out, pos, rad, Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), 18.0, 16.0)
	if not is_walking:
		for pc in _parked_cars():
			var is_scoot: bool = str(pc["v"].get("category", "")) == "scooter"
			_hit_test(out, pos, rad, pc["pos"], 0.0, 10.0 if is_scoot else 18.0, 10.0 if is_scoot else 15.0)
	if str(scene_def.get("id", "")) == "industrial_zone":
		var ulist: Array = GameState.s.get("usedMarket", [])
		for ui in range(mini(5, ulist.size())):
			_hit_test(out, pos, rad, Vector2((32.2 + ui * 3.1) * T + 34.0, 20.6 * T + 20.0), 0.0, 18.0, 15.0)
	if _race_visible and not race_session.is_running():
		for c in race_view.meetup_cars():
			_hit_test(out, pos, rad, c.pos, c.ang, 18.0, 15.0)
	for c in _pit_cars(): _hit_test(out, pos, rad, c.pos, c.ang, 18.0, 15.0)
	return out

func _hit_test(out: Dictionary, pos: Vector2, rad: float, cpos: Vector2, cang: float, half_len: float, half_wid: float) -> void:
	var hit := CarPhysics.contact(pos, 0.0, 0.0, rad, cpos, cang, half_len, half_wid)
	if not hit["hit"]: return
	out["hit"] = true
	out["push"] += hit["normal"] * (float(hit["depth"]) + 0.8)
	out["normal"] = hit["normal"]

## Birikintiden geçen araç su sıçratır.
func _splash(at: Vector2, ang: float) -> void:
	if randf() > 0.55 or not mirror.wet_at(at): return
	for side in [-1.0, 1.0]:
		var v := Vector2(randf_range(-30, 10), side * randf_range(40, 90)).rotated(ang)
		world_particles.append({"x": at.x + v.x * 0.22, "y": at.y + v.y * 0.22, "vx": v.x, "vy": v.y - 26.0, "size": randf_range(3.0, 6.0), "color": Color(0.80, 0.92, 1.0, 0.8), "life": 0.34, "maxLife": 0.34})

func _update_living_world(delta: float) -> void:
	if not mirror._seen.is_empty():
		if str(GameState.s.get("drivingVehicleUid", "")) != "" and player.velocity.length() > 60.0: _splash(player.world_pos, float(GameState.s.get("vehicleAngle", 0.0)))
		for car in traffic_cars: if float(car["speed"]) > 40.0: _splash(Vector2(car["x"], car["y"]), float(car["angle"]))
	if not _road_closed: traffic.step(delta)

	var sroutes: Array = scene_def.get("sidewalkRoutes", [])
	_thin_crowd(820.0)
	var driving_now: bool = str(GameState.s.get("drivingVehicleUid", "")) != "" and player.velocity.length() > 38.0
	var car_dir: Vector2 = player.velocity.normalized() if driving_now else Vector2.RIGHT
	for ped in pedestrians:
		if ped.has("dog") and _walk_dog(ped, delta): continue
		var p_at := Vector2(float(ped["x"]), float(ped["y"]))
		var panic_t: float = float(ped.get("panic", 0.0))
		if driving_now:
			var to_ped: Vector2 = p_at - player.world_pos
			var dist: float = to_ped.length()
			if dist < 128.0:
				var ahead: float = to_ped.dot(car_dir)
				var lat: float = to_ped.cross(car_dir)
				if ahead > -12.0 and absf(lat) < 58.0:
					panic_t = 1.25
					ped["panic"] = panic_t
					var side_n := Vector2(-car_dir.y, car_dir.x)
					var esc_sign: float = 1.0 if lat >= 0.0 else -1.0
					ped["dodge"] = (side_n * esc_sign + to_ped.normalized() * 0.35).normalized()
		if panic_t > 0.0:
			ped["panic"] = maxf(0.0, panic_t - delta)
			var ddir: Vector2 = ped.get("dodge", Vector2.UP)
			var step_p: Vector2 = ddir * 132.0 * delta
			var nxt_p: Vector2 = p_at + step_p
			if not Catalog.is_point_solid(scene_def, nxt_p.x, nxt_p.y, 9.0):
				ped["x"] = nxt_p.x; ped["y"] = nxt_p.y
			ped["walkPhase"] = float(ped["walkPhase"]) + delta * 15.0
			ped["dir"] = PixelArt.dir8_from_vec(ddir)
			continue
		var rt: Array = sroutes[ped["routeIdx"]]
		var wp: Dictionary = rt[ped["wpIdx"]]
		var tx: float = float(wp["x"]) * T + T * 0.5; var ty: float = float(wp["y"]) * T + T * 0.5 + float(ped.get("side", 0.0))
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

	for pet in pets: _step_pet(pet, delta)

## Kuş kümeleri: tür, karo, kaç tane. Yaklaşınca havalanır, ortalık sakinleşince dönerler.
const BIRDS := {
	"town_center": [["pigeon", 30.0, 17.0, 9], ["pigeon", 46.0, 25.2, 5]], "industrial_zone": [["pigeon", 24.0, 21.0, 5]], "koc_pist": [["gull", 40.0, 11.0, 5]],
	"valley_highway": [["gull", 20.0, 28.0, 4]], "drag_strip": [["pigeon", 16.0, 10.0, 5]], "home_yard": [["pigeon", 21.0, 19.5, 3]]
}

## Tasmalı köpek sahibinin önünden gider; arada durup koklar, sahibi bekler. Bekleniyorsa true döner.
func _walk_dog(ped: Dictionary, delta: float) -> bool:
	var dog: Dictionary = ped["dog"]
	var rt: Array = scene_def["sidewalkRoutes"][ped["routeIdx"]]
	var ahead: float = signf(float(rt[ped["wpIdx"]]["x"]) * T + T * 0.5 - float(ped["x"]))
	var want := Vector2(float(ped["x"]) + (46.0 if ahead >= 0.0 else -46.0), float(ped["y"]) + 7.0)
	var at := Vector2(float(dog["x"]), float(dog["y"])); var d := want - at
	ped["rest"] = float(ped["rest"]) - delta
	var waiting: bool = float(ped["rest"]) < 0.0
	if float(ped["rest"]) < -3.0: ped["rest"] = randf_range(8.0, 18.0)
	if waiting and d.length() < 8.0: dog["sit"] = 1.0; dog["phase"] = float(dog["phase"]) + delta * 1.1; return true
	dog["sit"] = 0.0; dog["phase"] = float(dog["phase"]) + delta * 9.0
	var step := d.limit_length(72.0 * delta)
	dog["x"] = at.x + step.x; dog["y"] = at.y + step.y
	if absf(d.x) > 3.0: dog["dir"] = "right" if d.x > 0.0 else "left"
	else: dog["dir"] = "right" if ahead >= 0.0 else "left"
	return waiting

func _pet_ok(pet: Dictionary, x: float, y: float) -> bool:
	var rows: Array = scene_def["tiles"]; var ty: int = int(y / T); var tx: int = int(x / T)
	if ty < 0 or ty >= rows.size() or tx < 0 or tx >= rows[ty].size(): return false
	return str(rows[ty][tx]) in (PetArt.PERCH if pet.has("z") else PetArt.GROUND) and not Catalog.is_point_solid(scene_def, x, y, 6.0)

func _step_pet(pet: Dictionary, delta: float) -> void:
	var bird: bool = pet.has("z")
	pet["phase"] = float(pet["phase"]) + delta * (12.0 if float(pet.get("z", 0.0)) > 0.0 else (5.0 if float(pet["sit"]) <= 0.0 else 1.1))
	var at := Vector2(float(pet["x"]), float(pet["y"]))
	if bird:
		var near: float = at.distance_to(player.world_pos)
		if str(pet.get("pose", "")) == "fly":
			pet["z"] = float(pet["z"]) + delta * 120.0
			pet["x"] = at.x + delta * (150.0 if str(pet["dir"]) == "right" else -150.0)
			if float(pet["z"]) > 900.0 and Vector2(float(pet["hx"]), float(pet["hy"])).distance_to(player.world_pos) > 320.0:
				pet["z"] = 0.0; pet["pose"] = ""; pet["x"] = pet["hx"]; pet["y"] = pet["hy"]; pet["sit"] = randf_range(1.0, 4.0)
			return
		if near < (150.0 if str(GameState.s.get("drivingVehicleUid", "")) != "" else 64.0):
			pet["pose"] = "fly"; pet["dir"] = "right" if at.x >= player.world_pos.x else "left"; return
	if float(pet["sit"]) > 0.0:
		pet["sit"] = float(pet["sit"]) - delta
		if float(pet["sit"]) <= 0.0:
			# Evinden uzaklaşmaz
			var r := Vector2(26.0, 16.0) if bird or str(pet["kind"]) == "hen" else Vector2(130.0, 70.0)
			pet["tx"] = pet["x"]; pet["ty"] = pet["y"]; pet["pose"] = ""
			for k in range(6):
				var to := Vector2(float(pet["hx"]) + randf_range(-r.x, r.x), float(pet["hy"]) + randf_range(-r.y, r.y))
				if _pet_ok(pet, to.x, to.y): pet["tx"] = to.x; pet["ty"] = to.y; break
		return
	var diff := Vector2(float(pet["tx"]), float(pet["ty"])) - at
	if diff.length() < 6.0 or not _pet_ok(pet, at.x + diff.normalized().x * 14.0, at.y + diff.normalized().y * 14.0):
		pet["sit"] = randf_range(2.0, 6.0)
		if str(pet["kind"]) in ["cat", "dog"] and randf() < 0.35: pet["sit"] = randf_range(8.0, 16.0); pet["pose"] = "sleep"
		return
	var step := diff.normalized() * (40.0 if str(pet["kind"]) == "dog" else 26.0) * delta
	pet["x"] = at.x + step.x; pet["y"] = at.y + step.y
	if absf(diff.x) > 2.0: pet["dir"] = "right" if diff.x >= 0.0 else "left"

## Yarışa girilemiyorsa sebebini, girilebiliyorsa boş metin döndürür.
func _race_vehicle_problem(v: Dictionary, laps_len: float) -> String:
	if v.is_empty(): return "Yarışa katılmak için bir aracın içinde olmalısın!"
	var burn: float = float(Catalog.CAR_MODEL_MAP.get(str(v["modelId"]), {}).get("fuelBurn", 1.0))
	var need: float = laps_len / 100.0 * burn * 0.20 * PlayerController.RACE_FUEL_MULT + 1.0
	if float(v.get("fuel", 0.0)) < need: return Loc.f("Yakıt yetmez: bu yarış için en az %d L gerekli.", [int(ceil(need))])
	return ""

func _race_length(setup: Dictionary) -> float:
	if str(setup.get("mode", "")) == "drag": return 7000.0 if str(setup["strip"]) == "mile" else 1500.0
	return RacePath.of_route(Underground.get_route(str(setup["routeId"]))).length * float(setup["laps"])

func validate_street_race() -> bool:
	if not Underground.is_meetup_live(str(scene_def.get("id", ""))):
		GameState.notify("Bu gece burada yarış yok.", "info")
		return false
	var setup: Dictionary = GameState.s["nightRace"]
	var v: Dictionary = GameState.get_active_vehicle()
	var why: String = _race_vehicle_problem(v, _race_length(setup))
	var fee: int = int(setup["entryFee"])
	if why == "" and int(GameState.s["money"]) < fee:
		why = Loc.f("Giriş için %d TL gerekli!", [fee])
	if why != "":
		GameState.notify(why, "warn")
		return false
	return true

func start_street_race(skip_fade: bool = false) -> bool:
	if not Underground.is_meetup_live(str(scene_def.get("id", ""))):
		GameState.notify("Bu gece burada yarış yok.", "info")
		return false
	return _start_race(GameState.s["nightRace"].duplicate(true), GameState.get_active_vehicle(), skip_fade)

## Pist gününün sıradaki etabı. Araç nerede olursa olsun çekiciyle grid'e gelir.
func start_track_event(v: Dictionary) -> bool:
	var setup: Dictionary = TrackDay.next_setup()
	if setup.is_empty(): return false
	if TrackDay.now() >= TrackDay.DUSK_MINUTE:
		GameState.notify("Hava karardı, program bitti.", "warn")
		return false
	return _start_race(setup, v)

func start_track_practice(v: Dictionary, route_id: String, reverse: bool) -> bool:
	if TrackDay.now() < TrackDay.OPEN_MINUTE or TrackDay.now() >= TrackDay.CLOSE_MINUTE:
		GameState.notify("Antrenman 09:00 - 21:00 arası yapılır.", "warn")
		return false
	return _start_race(TrackDay.practice_setup(route_id, reverse), v)

## Rallikros, karting ve drag ligleri. v yalnızca kendi arabanla girilen liglerde kullanılır.
func start_motor_race(id: String, v: Dictionary, practice: bool = false) -> bool:
	var hours: Array = MotorLeague.SERIES[id]["open"]
	var why: String = MotorLeague.problem(id) if not practice else ("" if TrackDay.now() >= float(hours[0]) and TrackDay.now() < float(hours[1]) else "Pist şu an kapalı.")
	if why != "":
		GameState.notify(why, "warn")
		return false
	return _start_race(MotorLeague.practice_setup(id) if practice else MotorLeague.next_setup(id), v)

## Sarıkum Mili: sıradaki düello ya da deneme sürüşü.
func start_mile(v: Dictionary, practice: bool = false) -> bool:
	var why: String = DesertMile.practice_problem() if practice else DesertMile.problem()
	if why != "":
		GameState.notify(why, "warn")
		return false
	return _start_race(DesertMile.practice_setup() if practice else DesertMile.next_setup(), v)

## Büyük Gece Yarışı ve rövanşları: finalde Doğan, rövanşta altındaki araba.
func start_story_race(rematch: bool = false) -> bool:
	var v: Dictionary = GameState.get_active_vehicle() if rematch else GameState.get_vehicle(Story.DOGAN)
	if rematch and v.is_empty(): v = GameState.get_vehicle(Story.DOGAN)
	if not rematch: v["fuel"] = maxf(float(v["fuel"]), float(v["maxFuel"]) * 0.6)   # kasabalı depoyu doldurur
	return _start_race(Story.race_setup(rematch), v)

var _starting: bool = false
var _own_uid: String = ""   ## Lig aracına binmeden önce sürülen araç

func _release_guest() -> void:
	if GameState.guest_vehicle.is_empty(): return
	GameState.guest_vehicle = {}
	if str(GameState.s.get("drivingVehicleUid", "")) == MotorGarage.UID: GameState.s["drivingVehicleUid"] = _own_uid

func start_crew_race(crew: Dictionary, bet_amount: int, is_pink_slip: bool) -> bool:
	var why: String = Underground.crew_block_reason(crew, is_pink_slip)
	if why != "":
		GameState.notify(why, "warn")
		return false
	var v: Dictionary = GameState.get_active_vehicle()
	if v.is_empty(): v = Underground.best_drivable_vehicle()
	if v.is_empty():
		GameState.notify("Sürülebilir bir aracın yok!", "warn")
		return false
	if is_pink_slip and bool(v.get("isHeritage", false)):
		GameState.notify("Dede mirası Doğan SLX ruhsatına yarışa koyulamaz!", "warn")
		return false
	if is_pink_slip and str(v.get("category", "")) == "scooter":
		GameState.notify(Loc.f("%s scooter ruhsatına yarışmaz! Bir araba getir.", [crew["boss"]]), "warn")
		return false
	var setup: Dictionary = Underground.crew_race_setup(crew, bet_amount, is_pink_slip)
	return _start_race(setup, v)

func _start_race(setup: Dictionary, v: Dictionary = GameState.get_active_vehicle(), skip_fade: bool = false) -> bool:
	if race_session.is_running(): return false
	if setup.has("ride"):
		_own_uid = str(GameState.s.get("drivingVehicleUid", ""))
		GameState.guest_vehicle = setup["ride"].duplicate(true)
		v = GameState.guest_vehicle
	var why: String = _race_vehicle_problem(v, _race_length(setup))
	var fee: int = int(setup["entryFee"])
	if why == "" and str(setup["scene"]) in [TrackDay.SCENE, DesertMile.SCENE] and str(v.get("category", "")) == "scooter": why = "Scooter piste alınmaz. Bir araba getir."
	if why == "" and int(GameState.s["money"]) < fee: why = Loc.f("Giriş için %d TL gerekli!", [fee])
	if why != "":
		GameState.notify(why, "warn")
		GameState.guest_vehicle = {}
		return false
	GameState.s["money"] = int(GameState.s["money"]) - fee
	GameState.record_stat("expenseRaces", fee)
	GameState.s["drivingVehicleUid"] = str(v["uid"])
	v["parkedScene"] = str(setup["scene"])
	_starting = true
	# Yarışa girerken sahne yeniden açılır, trafik/serbest yarışçılar temizlenir ve araçlar grid'de start bekler
	if not skip_fade:
		Juice.trigger_fade()
	if str(GameState.s["currentScene"]) != str(setup["scene"]):
		SceneRouter.go_to(str(setup["scene"]), player.world_pos, true)
	else:
		load_scene(str(setup["scene"]), player.world_pos)
	_starting = false
	skidmarks.clear()
	race_session.begin(setup, player)
	_race_visible = race_view.sync(race_session, str(scene_def.get("id", "")))
	_sync_road_closure()
	_redraw_all()
	GameState.state_changed.emit()
	return true

func _on_race_over(setup: Dictionary, result: Dictionary) -> void:
	_release_guest()
	var reward: Dictionary = Underground.settle_race(setup, result)
	if setup.has("kind") and str(setup["scene"]) in [TrackDay.SCENE, MotorLeague.STRIP, DesertMile.SCENE]: # etap bitti, araba paddock'a döner
		player.velocity = Vector2.ZERO
		player.set_world_pos((KART_PADDOCK if str(setup["routeId"]).begins_with("kart") else (STRIP_PADDOCK if str(setup["scene"]) == MotorLeague.STRIP else (MILE_PADDOCK if str(setup["scene"]) == DesertMile.SCENE else PADDOCK))) * T)
		GameState.s["vehicleAngle"] = 0.0; GameState.s["vehicleSpeed"] = 0.0
		GameState.s["playerX"] = player.world_pos.x; GameState.s["playerY"] = player.world_pos.y
		skidmarks.clear()
	if int(result.get("place", 99)) == 1 and not bool(result.get("dnf", false)):
		spawn_confetti(player.world_pos)
	GameState.state_changed.emit()
	race_finished.emit(setup, result, reward)

## Yarış birinciliğinde oyuncunun etrafına piksel sanat zafer konfetisi saçar.
func spawn_confetti(at: Vector2) -> void:
	for i in range(14):
		var a := randf() * TAU
		var spd := randf_range(28.0, 76.0)
		var life := randf_range(1.2, 2.0)
		world_particles.append({
			"x": at.x + randf_range(-24.0, 24.0), "y": at.y + randf_range(-28.0, 8.0),
			"vx": cos(a) * spd, "vy": sin(a) * spd * 0.6 - randf_range(18.0, 44.0),
			"size": 32.0, "color": Color.WHITE, "life": life, "maxLife": life,
			"fx": "fx_confetti", "loop": true, "phase": randf() * 6.0, "grav": 46.0
		})

const PADDOCK := Vector2(8.9, 11.2) ## kayıt çadırının önü
const KART_PADDOCK := Vector2(7.4, 57.3)
const MILE_PADDOCK := Vector2(16.0, 28.6)
const STRIP_PADDOCK := Vector2(9.4, 23.2)

func trigger_dyno_animation() -> void:
	dyno_anim_timer = 2.6; RetroAudio.play_dyno_rev(); Juice.feedback("small")

func is_tow_active() -> bool:
	return not _tow.is_empty()

## Çekici için bulunduğun yere en yakın gerçek yol şeridini oluşturur.
func _build_tow_route(car_pos: Vector2) -> Dictionary:
	var lane := traffic.find_nearest_lane(car_pos)
	if not lane.is_empty():
		return lane
	# Trafik şeridi tanımlı olmayan bölgelerde (hurdalık, pist, çöl vb.) en yakın "road" karosunu bul
	var tiles: Array = scene_def.get("tiles", [])
	var h: int = tiles.size()
	var w: int = tiles[0].size() if h > 0 else 0
	var best_tile := Vector2i(-1, -1)
	var best_d2 := INF
	for ty in range(h):
		var row: Array = tiles[ty]
		for tx in range(w):
			if str(row[tx]) != "road": continue
			var p := Vector2((float(tx) + 0.5) * T, (float(ty) + 0.5) * T)
			var d2: float = car_pos.distance_squared_to(p)
			if d2 < best_d2:
				best_d2 = d2; best_tile = Vector2i(tx, ty)
	var center := car_pos
	var dir := Vector2.RIGHT
	if best_tile.x >= 0:
		center = Vector2((float(best_tile.x) + 0.5) * T, (float(best_tile.y) + 0.5) * T)
		var h_span := 0
		for dx in [-3, -2, -1, 1, 2, 3]:
			var nx: int = best_tile.x + int(dx)
			if nx >= 0 and nx < w and str(tiles[best_tile.y][nx]) == "road": h_span += 1
		var v_span := 0
		for dy in [-3, -2, -1, 1, 2, 3]:
			var ny: int = best_tile.y + int(dy)
			if ny >= 0 and ny < h and str(tiles[ny][best_tile.x]) == "road": v_span += 1
		dir = Vector2.DOWN if v_span > h_span else Vector2.RIGHT
	var pts: Array[Vector2] = [center - dir * 500.0, center, center + dir * 500.0]
	var cum: Array[float] = [0.0, 500.0, 1000.0]
	return {"pts": pts, "cum": cum, "s": 500.0, "dist": car_pos.distance_to(center)}

## Telefon uygulamasından çekici çağrıldığında tüm yükleme ve götürme sekansını başlatır.
func start_tow_rescue(veh_uid: String) -> bool:
	if not _tow.is_empty() or race_session.is_running() or not bool(scene_def.get("isExterior", false)):
		return false
	var fee: int = Sim.tow_fee()
	if int(GameState.s.get("money", 0)) < fee:
		GameState.notify("Yeterli bakiyeniz bulunmamaktadır.", "bad")
		return false
	var v: Dictionary = GameState.get_vehicle(veh_uid)
	if v.is_empty(): return false

	var car_pos := player.world_pos
	var car_ang: float = float(GameState.s.get("vehicleAngle", 0.0))
	var driving_it: bool = str(GameState.s.get("drivingVehicleUid", "")) == veh_uid
	if not driving_it:
		for pc in _parked_cars():
			if str(pc["v"].get("uid", "")) == veh_uid:
				car_pos = pc["pos"]
				car_ang = 0.0
				break

	var route := _build_tow_route(car_pos)
	var stop_s: float = float(route["s"])
	var start_s: float = stop_s - 290.0
	var exit_s: float = stop_s + 370.0
	var start_samp := Traffic.sample_lane(route["pts"], route["cum"], start_s)
	var stop_samp := Traffic.sample_lane(route["pts"], route["cum"], stop_s)

	_tow = {
		"phase": "approach",
		"t": 0.0,
		"uid": veh_uid,
		"veh": v,
		"fee": fee,
		"driving_it": driving_it,
		"pts": route["pts"],
		"cum": route["cum"],
		"s": start_s,
		"stop_s": stop_s,
		"exit_s": exit_s,
		"truck_pos": start_samp["pos"],
		"truck_ang": float(start_samp["ang"]),
		"truck_dir": start_samp["dir"],
		"stop_pos": stop_samp["pos"],
		"stop_ang": float(stop_samp["ang"]),
		"stop_dir": stop_samp["dir"],
		"car_start": car_pos,
		"car_ang_start": car_ang,
		"car_pos": car_pos,
		"car_ang": car_ang,
		"car_scale": 1.0,
		"loaded": false,
		"speed": 340.0,
		"fade_sent": false,
	}
	if player:
		player.input_blocked = true
		player.velocity = Vector2.ZERO
		player.current_speed_kmh = 0
	GameState.time_paused = true
	RetroAudio.engine_start()
	GameState.notify("Çekici yola çıktı!", "info")
	return true

func _step_tow(delta: float) -> void:
	if _tow.is_empty(): return
	if player:
		player.input_blocked = true
		player.velocity = Vector2.ZERO
	_tow["t"] = float(_tow["t"]) + delta
	var pts: Array = _tow["pts"]
	var cum: Array = _tow["cum"]
	match str(_tow["phase"]):
		"approach":
			var s_now: float = float(_tow["s"])
			var stop_s: float = float(_tow["stop_s"])
			var rem: float = stop_s - s_now
			var spd: float = clampf(rem * 3.8, 95.0, 360.0)
			if rem <= spd * delta + 2.0:
				s_now = stop_s
				_tow["s"] = s_now
				var samp := Traffic.sample_lane(pts, cum, s_now)
				_tow["truck_pos"] = samp["pos"]
				_tow["truck_ang"] = float(samp["ang"])
				_tow["truck_dir"] = samp["dir"]
				_tow["phase"] = "pause_load"
				_tow["t"] = 0.0
			else:
				s_now += spd * delta
				_tow["s"] = s_now
				var samp := Traffic.sample_lane(pts, cum, s_now)
				_tow["truck_pos"] = samp["pos"]
				_tow["truck_ang"] = float(samp["ang"])
				_tow["truck_dir"] = samp["dir"]
		"pause_load":
			if float(_tow["t"]) >= 0.22:
				_tow["phase"] = "load"
				_tow["t"] = 0.0
				_tow["loaded"] = true
				RetroAudio.tow_winch()
		"load":
			var u: float = clampf(float(_tow["t"]) / 0.85, 0.0, 1.0)
			var e: float = u * u * (3.0 - 2.0 * u)
			var tp: Vector2 = _tow["truck_pos"]
			var td: Vector2 = _tow["truck_dir"]
			var deck_pos: Vector2 = tp - td * 22.0
			_tow["car_pos"] = Vector2(_tow["car_start"]).lerp(deck_pos, e)
			_tow["car_ang"] = lerp_angle(float(_tow["car_ang_start"]), float(_tow["truck_ang"]), e)
			_tow["car_scale"] = lerpf(1.0, 0.94, e)
			if u >= 1.0:
				_tow["phase"] = "pause_go"
				_tow["t"] = 0.0
				RetroAudio.wrench()
		"pause_go":
			if float(_tow["t"]) >= 0.20:
				_tow["phase"] = "depart"
				_tow["t"] = 0.0
				_tow["speed"] = 70.0
				RetroAudio.engine_start()
		"depart":
			var spd: float = minf(380.0, float(_tow["speed"]) + 340.0 * delta)
			_tow["speed"] = spd
			var s_now: float = float(_tow["s"]) + spd * delta
			_tow["s"] = s_now
			var samp := Traffic.sample_lane(pts, cum, s_now)
			_tow["truck_pos"] = samp["pos"]
			_tow["truck_ang"] = float(samp["ang"])
			_tow["truck_dir"] = samp["dir"]
			_tow["car_pos"] = Vector2(samp["pos"]) - Vector2(samp["dir"]) * 22.0
			_tow["car_ang"] = float(samp["ang"])
			if s_now >= float(_tow["exit_s"]) and not bool(_tow["fade_sent"]):
				_tow["fade_sent"] = true
				_tow["phase"] = "fade"
				tow_fade_requested.emit(_finish_tow_drop)
		"fade":
			pass

func _finish_tow_drop() -> void:
	if _tow.is_empty(): return
	var uid: String = str(_tow["uid"])
	var fee: int = int(_tow["fee"])
	var v: Dictionary = GameState.get_vehicle(uid)
	_tow.clear()
	if fee > 0:
		GameState.s["money"] = maxi(0, int(GameState.s["money"]) - fee)
		GameState.record_stat("expenseTow", fee)
	var added_l: float = 0.0
	var fuel_cost: int = 0
	if not v.is_empty():
		v["parkedScene"] = "valley_highway"
		# Benzinlikte hemen hareket edebilmek (ve yanlışlıkla araçtan inse bile kalmamak) için az miktar acil yakıt ekle
		var cur_f: float = float(v.get("fuel", 0.0))
		var target_emergency: float = minf(3.0, float(v.get("maxFuel", 30.0)))
		if cur_f < target_emergency:
			added_l = target_emergency - cur_f
			var raw_cost: int = maxi(15, int(round(added_l * float(GameState.s.get("fuelPricePerLiter", 44)) * 0.35)))
			fuel_cost = mini(int(GameState.s["money"]), raw_cost)
			if fuel_cost > 0:
				GameState.s["money"] = int(GameState.s["money"]) - fuel_cost
				GameState.record_stat("expenseFoodFuel", fuel_cost)
			v["fuel"] = target_emergency
		GameState.s["drivingVehicleUid"] = uid
		GameState.s["vehicleAngle"] = 0.0
		GameState.s["vehicleSpeed"] = 0.0
	# Pompanın katı alanının dışında, yolun açık kenarında (1056, 256) ve pompa etkileşim menzilinde bırak
	var drop := Vector2(33.0, 8.0) * T
	GameState.s["currentScene"] = "valley_highway"
	GameState.s["playerX"] = drop.x
	GameState.s["playerY"] = drop.y
	load_scene("valley_highway", drop)
	if player:
		player.velocity = Vector2.ZERO
		player.current_speed_kmh = 0
	RetroAudio.cash()
	if added_l > 0.1:
		GameState.notify(Loc.f("Çekici aracını Vadi Petrol'e getirdi (-%d TL) ve %d L acil yakıt eklendi (-%d TL). Kalanını pompadan doldur!", [fee, int(ceil(added_l)), fuel_cost]), "good")
	else:
		GameState.notify(Loc.f("Çekici aracını Vadi Petrol'e getirdi! (-%d TL)", [fee]), "good")
	GameState.state_changed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if player.input_blocked: return
	if arrange_mode and Binds.pad and event.is_action_pressed("interact"): arrange_click(arrange_point())
	elif event.is_action_pressed("interact"): trigger_interact()
	elif event.is_action_pressed("toggle_vehicle"): trigger_toggle_vehicle()
	elif race_session.is_running(): return
	elif event.is_action_pressed("quick_save"): GameState.pending_thumb_image = null; GameState.save_game("manual"); GameState.notify("Manuel kayıt alındı!", "good")
	elif event.is_action_pressed("arrange_mode"): toggle_arrange_mode()
	elif arrange_mode and selected_arrange_id != "" and event.is_action_pressed("rotate_item"): rotate_selected()
	elif arrange_mode and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			selected_arrange_id = ""; GameState.notify("Seçim iptal edildi.", "info"); return
		if event.button_index == MOUSE_BUTTON_LEFT:
			arrange_click(get_canvas_transform().affine_inverse() * event.position)
	elif not arrange_mode and ((event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed)):
		var world_tap: Vector2 = get_canvas_transform().affine_inverse() * event.position
		for entry in _delivered_cargo_entries():
			var hit_r: Rect2 = entry["rect"]
			if hit_r.grow(10.0).has_point(world_tap):
				var cid: String = str(entry["cb"]["id"])
				if Sim.open_cargo_box(cid):
					get_viewport().set_input_as_handled()
				return

## Her basışta çeyrek tur: önden, önü sola, arkadan, önü sağa.
func rotate_selected() -> void:
	if room.find(selected_arrange_id).has("wall"): GameState.notify("Duvardaki eşya dönmez.", "info"); return
	selected_arrange_rot = (selected_arrange_rot + 90) % 360
	RetroAudio.click()

func arrange_click(mpos: Vector2) -> void:
	var it := room.find(selected_arrange_id)
	if it.is_empty():
		it = room.pick(mpos)
		if it.is_empty(): return
		selected_arrange_id = str(it["id"]); selected_arrange_rot = int(it["rot"])
		RetroAudio.click()
		GameState.notify(Loc.f("Seçildi: %s — %s Çevir | %s Yerleştir", [Loc.t(it["label"]), Binds.word("rotate_item"), Loc.t("Sol tık") if not Binds.pad else Binds.word("interact")]), "info")
		return
	it = room.turned(it, selected_arrange_rot)
	var at := room.target(it, mpos); var why := room.problem(it, at, player.world_pos)
	if why != "": GameState.notify(why, "warn"); return
	if not GameState.s.has("placedPositions") or typeof(GameState.s["placedPositions"]) != TYPE_DICTIONARY:
		GameState.s["placedPositions"] = {}
	GameState.s["placedPositions"][selected_arrange_id] = {"scene": str(scene_def["id"]), "x": at.x / T, "y": at.y / T, "rot": selected_arrange_rot}
	selected_arrange_id = ""
	RetroAudio.click(); GameState.notify("Eşya yerleştirildi!", "good")
	_refresh_room()

## Yerleştirme imleci: farede fare, gamepad'de sağ çubukla gezen el.
var arrange_cursor: Vector2 = Vector2.ZERO
func arrange_point() -> Vector2: return arrange_cursor if Binds.pad else get_global_mouse_position()

func _move_arrange_cursor(delta: float) -> void:
	if not arrange_mode or not Binds.pad: return
	var v := Vector2(Input.get_joy_axis(Binds.device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(Binds.device, JOY_AXIS_RIGHT_Y))
	if v.length() < 0.22: return
	arrange_cursor += v * v.length() * 420.0 * delta
	arrange_cursor = arrange_cursor.clamp(Vector2(T, 0), Vector2(float(scene_def["width"]) - 1.0, float(scene_def["height"]) - 1.0) * T).clamp(player.world_pos - Vector2(560, 320), player.world_pos + Vector2(560, 320))

func can_arrange() -> bool: return str(scene_def.get("id", "")) in ["home_interior", "home_garage", "repair_shop"]

func toggle_arrange_mode() -> void:
	if not can_arrange():
		GameState.notify("Yerleştirme modu (B) sadece Ev, Garaj veya Dükkan içinde çalışır!", "info"); return
	if arrange_mode:
		# Seçili eşya sadece çevrildiyse (yerleştirilmeden Bitir'e basıldıysa) yeni yönünü koruyup kaydet
		if selected_arrange_id != "":
			var cur := room.find(selected_arrange_id)
			if not cur.is_empty() and int(cur.get("rot", 0)) != selected_arrange_rot:
				var turned_it := room.turned(cur, selected_arrange_rot)
				var at := room.clamp_pos(turned_it, cur["pos"])
				if room.problem(turned_it, at, player.world_pos) == "":
					if not GameState.s.has("placedPositions") or typeof(GameState.s["placedPositions"]) != TYPE_DICTIONARY:
						GameState.s["placedPositions"] = {}
					GameState.s["placedPositions"][selected_arrange_id] = {"scene": str(scene_def["id"]), "x": at.x / T, "y": at.y / T, "rot": selected_arrange_rot}
					_refresh_room()
		arrange_mode = false
		selected_arrange_id = ""
		GameState.notify("Yerleştirme Modu kapatıldı.", "info")
		return
	arrange_mode = true; selected_arrange_id = ""; arrange_cursor = player.world_pos - Vector2(0, 40)
	GameState.notify(Loc.f("Yerleştirme Modu AÇIK — Eşyayı seç, %s çevir, %s çık", [Binds.word("rotate_item"), Binds.word("arrange_mode")]), "info")

func _update_living_npcs(delta: float) -> void:
	for item in _get_active_npcs_in_scene():
		var nid: String = str(item["npc"]["id"]); var ax: float = float(item["x"]); var ay: float = float(item["y"])
		if not npc_runtime.has(nid):
			npc_runtime[nid] = {"x": ax, "y": ay, "tx": ax, "ty": ay, "dir": "s", "phase": 0.0, "pause": randf_range(1.5, 4.0), "moving": false}
		var rt: Dictionary = npc_runtime[nid]
		if float(rt["pause"]) > 0.0:
			rt["pause"] = float(rt["pause"]) - delta; rt["moving"] = false
			if float(rt["pause"]) <= 0.0:
				for _t in range(6):
					var cand_x: float = ax + randf_range(-40.0, 40.0)
					var cand_y: float = ay + randf_range(-24.0, 24.0)
					if tile_at(Vector2(cand_x, cand_y)) in ["road", "road_h", "road_v"]: continue
					if Catalog.is_point_solid(scene_def, cand_x, cand_y, 8.0): continue
					rt["tx"] = cand_x; rt["ty"] = cand_y
					break
		else:
			var diff := Vector2(float(rt["tx"]) - float(rt["x"]), float(rt["ty"]) - float(rt["y"]))
			var probe := Vector2(float(rt["x"]) + diff.normalized().x * 10.0, float(rt["y"]) + diff.normalized().y * 10.0)
			if diff.length() < 6.0 or Catalog.is_point_solid(scene_def, probe.x, probe.y, 8.0) or tile_at(probe) in ["road", "road_h", "road_v"]:
				rt["pause"] = randf_range(2.2, 5.0); rt["moving"] = false
			else:
				var step := diff.normalized() * 34.0 * delta
				rt["x"] = float(rt["x"]) + step.x; rt["y"] = float(rt["y"]) + step.y
				rt["phase"] = float(rt["phase"]) + delta * 7.5; rt["moving"] = true
				rt["dir"] = PixelArt.dir8_from_vec(diff)

## Tamir dükkanı içinde çırakların canlı hareket ve mesai rutini:
## - Mesai öncesi (09:00 öncesi) dükkanda olmazlar.
## - Sabah 09:00 olunca kapıdan yürüyerek girip iş başına geçerler.
## - Mesai içinde (09:00-18:00) sabit durmaz, dükkan içindeki eşyaların etrafından dolaşarak gezinirler.
## - Çay veya parça almaya gönderilince kapıdan yürüyerek çıkar, 15 dk sonra kapıdan yürüyerek geri dönerler.
## - Akşam 18:00'de mesai bitince kapıya yürüyüp çıkar ve kaybolurlar.
func _room_point_blocked(px: float, py: float, pad: float = 12.0) -> bool:
	var w_tiles: int = int(scene_def.get("width", 24))
	var h_tiles: int = int(scene_def.get("height", 13))
	var in_door_strip: bool = px >= 8.85 * T and px <= 10.15 * T and py >= (float(h_tiles) - 2.35) * T and py <= (float(h_tiles) - 0.55) * T
	if in_door_strip:
		return false
	if px < 1.3 * T or px > (float(w_tiles) - 1.3) * T or py < 2.55 * T or py > (float(h_tiles) - 1.15) * T:
		return true
	if Catalog.is_point_solid(scene_def, px, py, pad):
		return true
	# Oda içindeki bütün mobilya, makine ve araç gövdelerini tam alanıyla kontrol et (üstünden yürümesin!)
	if RoomView.is_room(scene_def):
		var pt := Vector2(px, py)
		for it in room.items:
			if it.has("wall") or it.has("flat") or it.has("on"): continue
			if it.has("car"):
				var at_c: Vector2 = it["pos"]
				var car_r := Rect2(at_c + Vector2(4.0, 14.0), Vector2(152.0, 58.0)).grow(pad * 0.65)
				if car_r.has_point(pt): return true
			else:
				var blk: Rect2 = it["block"]
				if blk.has_area() and blk.grow(pad).has_point(pt): return true
				var vis: Rect2 = room.rect(it)
				var body_r := Rect2(vis.position.x + 2.0, vis.position.y + vis.size.y * 0.28, maxf(4.0, vis.size.x - 4.0), maxf(4.0, vis.size.y * 0.72)).grow(pad * 0.45)
				if body_r.has_point(pt): return true
	for entry in _delivered_cargo_entries():
		var cr: Rect2 = entry["rect"]
		if cr.grow(pad * 0.5).has_point(Vector2(px, py)):
			return true
	return false

func _room_cell_walkable(gx: int, gy: int, w_tiles: int, h_tiles: int) -> bool:
	var cx: float = (float(gx) + 0.5) * 16.0
	var cy: float = (float(gy) + 0.5) * 16.0
	if gx < 1 or gx >= w_tiles * 2 - 1 or gy < 1 or gy >= h_tiles * 2 - 1:
		return false
	return not _room_point_blocked(cx, cy, 11.0)

func _find_room_path(from_pos: Vector2, to_pos: Vector2, allow_partial: bool = false) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var w_tiles: int = int(scene_def.get("width", 24))
	var h_tiles: int = int(scene_def.get("height", 13))
	var gw: int = w_tiles * 2
	var gh: int = h_tiles * 2
	var s := Vector2i(clampi(int(from_pos.x / 16.0), 1, gw - 2), clampi(int(from_pos.y / 16.0), 1, gh - 2))
	var g := Vector2i(clampi(int(to_pos.x / 16.0), 1, gw - 2), clampi(int(to_pos.y / 16.0), 1, gh - 2))
	if not _room_cell_walkable(s.x, s.y, w_tiles, h_tiles):
		s = _nearest_walkable_cell(s, w_tiles, h_tiles)
	if not _room_cell_walkable(g.x, g.y, w_tiles, h_tiles):
		g = _nearest_walkable_cell(g, w_tiles, h_tiles)
	if s == g:
		if not _room_point_blocked(to_pos.x, to_pos.y, 8.0):
			out.append(to_pos)
		return out
	var queue: Array[Vector2i] = [s]
	var head: int = 0
	var parent: Dictionary = {s: s}
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var found: bool = false
	var best_cell: Vector2i = s
	var best_d: int = (s - g).length_squared()
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var cd: int = (cur - g).length_squared()
		if cd < best_d:
			best_d = cd
			best_cell = cur
		if cur == g:
			found = true
			break
		for d in dirs:
			var nx: int = cur.x + d.x
			var ny: int = cur.y + d.y
			if nx < 1 or nx >= gw - 1 or ny < 1 or ny >= gh - 1: continue
			var nxt := Vector2i(nx, ny)
			if parent.has(nxt): continue
			if not _room_cell_walkable(nx, ny, w_tiles, h_tiles): continue
			parent[nxt] = cur
			queue.append(nxt)
	if not found:
		if not allow_partial or best_cell == s:
			return out
		g = best_cell
	var rev: Array[Vector2i] = []
	var node: Vector2i = g
	while node != s:
		rev.append(node)
		node = parent[node]
	rev.reverse()
	var prev_dir := Vector2i.ZERO
	for i in range(rev.size()):
		var pt_c: Vector2i = rev[i]
		var next_dir: Vector2i = (rev[i + 1] - pt_c) if i + 1 < rev.size() else Vector2i(99, 99)
		if i == rev.size() - 1 or next_dir != prev_dir:
			out.append(Vector2((float(pt_c.x) + 0.5) * 16.0, (float(pt_c.y) + 0.5) * 16.0))
			prev_dir = next_dir
	if found and not out.is_empty() and not _room_point_blocked(to_pos.x, to_pos.y, 8.0):
		out[out.size() - 1] = to_pos
	return out

func _nearest_walkable_cell(c: Vector2i, w_tiles: int, h_tiles: int) -> Vector2i:
	var gw: int = w_tiles * 2
	var gh: int = h_tiles * 2
	for r in range(1, 10):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r: continue
				var nx: int = clampi(c.x + dx, 1, gw - 2)
				var ny: int = clampi(c.y + dy, 1, gh - 2)
				if _room_cell_walkable(nx, ny, w_tiles, h_tiles):
					return Vector2i(nx, ny)
	return c

func _pick_shop_wander_target(home: Vector2, aidx: int) -> Vector2:
	var busy: bool = not GameState.s.get("shopQueue", []).is_empty()
	var bay_spots: Array[Vector2] = [
		home,
		Vector2(5.2, 5.6) * T,
		Vector2(5.2, 7.6) * T,
		Vector2(12.8, 5.6) * T,
		Vector2(12.8, 7.4) * T,
		Vector2(9.2, 8.6) * T,
	]
	var shop_spots: Array[Vector2] = [
		Vector2(4.4, 4.2) * T,
		Vector2(12.6, 6.8) * T,
		Vector2(11.6, 3.6) * T,
		Vector2(5.2, 8.8) * T,
		Vector2(11.4, 9.2) * T,
		Vector2(3.6, 7.4) * T,
		Vector2(15.2, 7.8) * T,
		Vector2(8.6, 9.5) * T,
	]
	var pool: Array[Vector2] = bay_spots if (busy and randf() < 0.58) else shop_spots
	for _try in range(14):
		var cand: Vector2 = pool[(randi() + aidx) % pool.size()] + Vector2(randf_range(-16.0, 16.0), randf_range(-12.0, 12.0))
		cand.x = clampf(cand.x, 1.8 * T, 16.2 * T)
		cand.y = clampf(cand.y, 2.8 * T, 10.0 * T)
		if not _room_point_blocked(cand.x, cand.y, 13.0):
			return cand
	return home

func _free_apprentice_spot(want: Vector2) -> Vector2:
	if not _room_point_blocked(want.x, want.y, 12.0):
		return want
	var w_tiles: int = int(scene_def.get("width", 24))
	var h_tiles: int = int(scene_def.get("height", 13))
	var c := Vector2i(clampi(int(want.x / 16.0), 1, w_tiles * 2 - 2), clampi(int(want.y / 16.0), 1, h_tiles * 2 - 2))
	var ok := _nearest_walkable_cell(c, w_tiles, h_tiles)
	return Vector2((float(ok.x) + 0.5) * 16.0, (float(ok.y) + 0.5) * 16.0)

func _update_apprentices(delta: float) -> void:
	if str(scene_def.get("id", "")) != "repair_shop" or GameState.s.is_empty(): return
	var apps: Array = GameState.s.get("apprentices", [])
	if apps.is_empty(): return
	var now_m: float = float(GameState.s.get("timeMinutes", 540.0))
	var in_hours: bool = Sim.is_shop_hours(int(now_m))
	var door_in: Vector2 = room.door() if RoomView.is_room(scene_def) else Vector2(9.5 * T, 11.1 * T)
	var door_out := Vector2(door_in.x, (float(scene_def.get("height", 13)) - 0.75) * T)
	var aidx: int = 0
	for app in apps:
		var aid: String = str(app.get("id", "app_%d" % aidx))
		var home_raw: Vector2 = APPRENTICE_AT[aidx % APPRENTICE_AT.size()] * T
		var home: Vector2 = _free_apprentice_spot(home_raw)
		var tea_left: int = Sim.apprentice_tea_left(app)
		var parts_left: int = Sim.apprentice_parts_left(app)
		if not apprentice_runtime.has(aid):
			var init_state: String = "off"
			var init_vis: bool = false
			var init_pos: Vector2 = door_out
			var init_path: Array[Vector2] = []
			if not in_hours:
				init_state = "off"
				init_vis = false
			elif tea_left > 0:
				if bool(app.get("teaLeaving", false)):
					app["teaLeaving"] = false
					init_state = "leaving_tea"
					init_vis = true
					init_pos = home
					init_path = _find_room_path(home, door_out, true)
				else:
					init_state = "away_tea"
					init_vis = false
			elif parts_left > 0:
				if bool(app.get("partsLeaving", false)):
					app["partsLeaving"] = false
					init_state = "leaving_parts"
					init_vis = true
					init_pos = home
					init_path = _find_room_path(home, door_out, true)
				else:
					init_state = "away_parts"
					init_vis = false
			elif bool(app.get("teaReturning", false)):
				app["teaReturning"] = false
				init_state = "returning_tea"
				init_vis = true
				init_pos = door_out
				init_path = _find_room_path(door_in, _free_apprentice_spot(player.world_pos), true)
			elif bool(app.get("partsReturning", false)):
				app["partsReturning"] = false
				init_state = "returning_parts"
				init_vis = true
				init_pos = door_out
				init_path = _find_room_path(door_in, home, true)
			elif now_m <= float(Sim.SHOP_OPEN_MIN) + 12.0:
				init_state = "entering"
				init_vis = true
				init_pos = door_out
				init_path = _find_room_path(door_in, home, true)
			else:
				init_state = "working"
				init_vis = true
				init_pos = home
			apprentice_runtime[aid] = {
				"state": init_state,
				"visible": init_vis,
				"x": init_pos.x,
				"y": init_pos.y,
				"dir": "n" if init_state in ["entering", "returning_tea", "returning_parts"] else "s",
				"phase": 0.0,
				"moving": not init_path.is_empty(),
				"pause": randf_range(1.6, 4.2),
				"path": init_path,
				"stuck": 0.0
			}
		var rt: Dictionary = apprentice_runtime[aid]
		var st: String = str(rt["state"])
		var cur := Vector2(float(rt["x"]), float(rt["y"]))

		# 1. Sabah mesai başlangıcı (09:00): kapıdan yürüyerek girer
		if st == "off" and in_hours and tea_left <= 0 and parts_left <= 0:
			rt["visible"] = true
			rt["x"] = door_out.x; rt["y"] = door_out.y
			rt["dir"] = "n"
			rt["state"] = "entering"
			rt["path"] = _find_room_path(door_in, home, true)
			rt["moving"] = true
			RetroAudio.door()
			GameState.notify(Loc.f("%s sabah mesaisine geldi!", [app["name"]]), "info")
			st = "entering"
			cur = door_out

		# 2. Akşam mesai bitişi (18:00): kapıya doğru yürüyüp çıkar ve kaybolur
		if not in_hours and st in ["entering", "working", "wandering", "returning_tea", "returning_parts"]:
			if st == "returning_tea" and bool(app.get("teaReady", false)):
				Sim.collect_apprentice_tea(aid)
			rt["state"] = "leaving_shift"
			rt["path"] = _find_room_path(cur, door_out, true)
			rt["moving"] = true
			GameState.notify(Loc.f("%s: “Mesai bitti usta, iyi akşamlar!”", [app["name"]]), "info")
			st = "leaving_shift"

		# 3. Çay almaya çıkış
		if bool(app.get("teaLeaving", false)) and st in ["entering", "working", "wandering", "returning_parts"]:
			app["teaLeaving"] = false
			rt["state"] = "leaving_tea"
			rt["path"] = _find_room_path(cur, door_out, true)
			rt["moving"] = true
			st = "leaving_tea"

		# 4. Malzeme almaya çıkış (15 dk, toplu sipariş)
		if bool(app.get("partsLeaving", false)) and st in ["entering", "working", "wandering", "returning_tea"]:
			app["partsLeaving"] = false
			rt["state"] = "leaving_parts"
			rt["path"] = _find_room_path(cur, door_out, true)
			rt["moving"] = true
			st = "leaving_parts"

		# 5. Çay ile dönüş
		if bool(app.get("teaReturning", false)) and st in ["away_tea", "leaving_tea", "off"]:
			app["teaReturning"] = false
			if in_hours:
				rt["visible"] = true
				rt["x"] = door_out.x; rt["y"] = door_out.y
				rt["dir"] = "n"
				rt["state"] = "returning_tea"
				rt["path"] = _find_room_path(door_in, _free_apprentice_spot(player.world_pos), true)
				rt["moving"] = true
				RetroAudio.door()
				st = "returning_tea"
				cur = door_out

		# 6. Malzemelerle dönüş (kutular girişe bırakıldı, çırak kapıdan içeri girer)
		if bool(app.get("partsReturning", false)) and st in ["away_parts", "leaving_parts", "off"]:
			app["partsReturning"] = false
			if in_hours:
				rt["visible"] = true
				rt["x"] = door_out.x; rt["y"] = door_out.y
				rt["dir"] = "n"
				rt["state"] = "returning_parts"
				rt["path"] = _find_room_path(door_in, home, true)
				rt["moving"] = true
				RetroAudio.door()
				st = "returning_parts"
				cur = door_out

		if not bool(rt["visible"]):
			aidx += 1
			continue

		if st in ["entering", "wandering", "leaving_shift", "leaving_tea", "leaving_parts", "returning_tea", "returning_parts"]:
			var path: Array = rt["path"]
			if path.is_empty():
				rt["moving"] = false
				if st == "entering" or st == "returning_parts":
					rt["state"] = "working"
					rt["dir"] = "s"
					rt["pause"] = randf_range(2.0, 5.0)
				elif st == "wandering":
					rt["state"] = "working"
					rt["pause"] = randf_range(2.8, 6.8)
					var bay_center := Vector2(9.3 * T, 5.9 * T)
					if not GameState.s.get("shopQueue", []).is_empty() and cur.distance_to(bay_center) < 170.0:
						rt["dir"] = PixelArt.dir8_from_vec(bay_center - cur)
				elif st == "leaving_shift":
					rt["visible"] = false
					rt["state"] = "off"
					RetroAudio.door()
				elif st == "leaving_tea":
					rt["visible"] = false
					rt["state"] = "away_tea"
					RetroAudio.door()
				elif st == "leaving_parts":
					rt["visible"] = false
					rt["state"] = "away_parts"
					RetroAudio.door()
				elif st == "returning_tea":
					if bool(app.get("teaReady", false)):
						Sim.collect_apprentice_tea(aid)
					rt["state"] = "working"
					rt["pause"] = randf_range(2.5, 5.0)
			else:
				var tgt: Vector2 = path[0]
				var diff: Vector2 = tgt - cur
				var dist: float = diff.length()
				var spd: float = 68.0 if st in ["leaving_shift", "leaving_tea", "leaving_parts", "returning_tea", "returning_parts", "entering"] else 46.0
				if dist <= maxf(4.0, spd * delta):
					cur = tgt
					path.remove_at(0)
					rt["x"] = cur.x; rt["y"] = cur.y
					rt["path"] = path
				else:
					var dir_v: Vector2 = diff / dist
					var nxt: Vector2 = cur + dir_v * spd * delta
					var exiting_door: bool = st in ["leaving_shift", "leaving_tea", "leaving_parts"] and nxt.y > (float(scene_def.get("height", 13)) - 2.35) * T
					if not exiting_door and _room_point_blocked(nxt.x, nxt.y, 10.0):
						rt["stuck"] = float(rt.get("stuck", 0.0)) + delta
						if float(rt["stuck"]) > 0.20:
							rt["stuck"] = 0.0
							if st == "wandering":
								rt["path"] = []
								rt["state"] = "working"
								rt["pause"] = randf_range(1.2, 2.8)
							else:
								var goal: Vector2 = door_out if st in ["leaving_shift", "leaving_tea", "leaving_parts"] else (_free_apprentice_spot(player.world_pos) if st == "returning_tea" else home)
								rt["path"] = _find_room_path(cur, goal, true)
					else:
						rt["stuck"] = 0.0
						rt["x"] = nxt.x; rt["y"] = nxt.y
					rt["dir"] = PixelArt.dir8_from_vec(diff)
					rt["phase"] = float(rt["phase"]) + delta * (8.5 if spd > 55.0 else 6.8)
					rt["moving"] = true
		elif st == "working":
			rt["moving"] = false
			rt["pause"] = float(rt["pause"]) - delta
			if float(rt["pause"]) <= 0.0:
				var dest: Vector2 = _pick_shop_wander_target(home, aidx)
				var wp: Array[Vector2] = _find_room_path(cur, dest, false)
				if not wp.is_empty():
					rt["path"] = wp
					rt["state"] = "wandering"
					rt["moving"] = true
				else:
					rt["pause"] = randf_range(2.0, 4.5)
		aidx += 1

## Mevcut sahnede teslim edilmiş ve henüz açılmamış kargo kutularının konumları.
func _delivered_cargo_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if scene_def.is_empty() or GameState.s.is_empty(): return out
	var sid: String = str(scene_def.get("id", ""))
	if sid != "repair_shop" and sid != "home_yard": return out
	var idx: int = 0
	for cb in GameState.s.get("cargoBoxes", []):
		if not bool(cb.get("delivered", false)) or bool(cb.get("opened", false)): continue
		var kind: String = str(cb.get("itemKind", "shop"))
		if sid == "home_yard" and kind != "home": continue
		if sid == "repair_shop" and kind == "home": continue
		var pos: Vector2
		if sid == "repair_shop":
			var slot: Vector2 = SHOP_CARGO_SLOTS[idx % SHOP_CARGO_SLOTS.size()]
			var stack_off := Vector2(0.0, -float(idx / SHOP_CARGO_SLOTS.size()) * 14.0)
			pos = slot * T + stack_off
		else:
			pos = (CARGO["home_yard"] + Vector2(float(idx % 3) * 1.35, 0.0)) * T
		var rect := Rect2(pos, Vector2(46.0, 44.0))
		_last_cargo_positions[str(cb["id"])] = pos
		out.append({"cb": cb, "pos": pos, "rect": rect, "center": rect.get_center()})
		idx += 1
	return out

func _on_cargo_box_opened(cargo_id: String, items: Array, target_scene: String) -> void:
	if str(scene_def.get("id", "")) != target_scene: return
	var pos: Vector2 = _last_cargo_positions.get(cargo_id, (SHOP_CARGO_SLOTS[0] if target_scene == "repair_shop" else CARGO["home_yard"]) * T)
	_last_cargo_positions.erase(cargo_id)
	var center: Vector2 = pos + Vector2(23.0, 22.0)
	_opening_boxes.append({"pos": pos, "t": 0.0, "dur": 0.78})
	# Kutu açılırken küçük altın/karton kıvılcım ve toz tanecikleri saçılır
	for _k in range(10):
		var ang: float = randf_range(-PI * 0.9, -PI * 0.1)
		var sp: float = randf_range(34.0, 82.0)
		world_particles.append({
			"x": center.x + randf_range(-10.0, 10.0), "y": center.y - 6.0,
			"vx": cos(ang) * sp, "vy": sin(ang) * sp - 18.0, "grav": 135.0,
			"size": randf_range(4.0, 7.0),
			"color": Color("#f2b83a") if randf() < 0.55 else Color("#d9a466"),
			"life": randf_range(0.42, 0.68), "maxLife": 0.68
		})
	# Kutudan çıkan ürünler sırayla yukarı doğru kayıp kaybolur
	for idx in range(items.size()):
		var it: Dictionary = items[idx]
		_cargo_floats.append({
			"x": center.x,
			"y": center.y - 18.0,
			"text": str(it.get("label", "")),
			"color": Color(str(it.get("color", "#ffe066"))),
			"delay": 0.14 + float(idx) * 0.46,
			"t": 0.0,
			"dur": 1.65
		})

func _update_cargo_anims(delta: float) -> void:
	for i in range(_opening_boxes.size() - 1, -1, -1):
		var b: Dictionary = _opening_boxes[i]
		b["t"] = float(b["t"]) + delta
		if float(b["t"]) >= float(b["dur"]):
			_opening_boxes.remove_at(i)
	for i in range(_cargo_floats.size() - 1, -1, -1):
		var fl: Dictionary = _cargo_floats[i]
		if float(fl["delay"]) > 0.0:
			fl["delay"] = float(fl["delay"]) - delta
		else:
			fl["t"] = float(fl["t"]) + delta
			if float(fl["t"]) >= float(fl["dur"]):
				_cargo_floats.remove_at(i)

func _draw_cargo_anims(ci: CanvasItem) -> void:
	var ctex: Texture2D = Catalog.get_sprite("i_cargo")
	for b in _opening_boxes:
		var pos: Vector2 = b["pos"]
		var t: float = float(b["t"])
		var dur: float = float(b["dur"])
		var p: float = clampf(t / dur, 0.0, 1.0)
		var alpha: float = 1.0 if p < 0.65 else clampf(1.0 - (p - 0.65) / 0.35, 0.0, 1.0)
		var shake_x: float = sin(t * 54.0) * 2.5 if p < 0.24 else 0.0
		var sx: float = 1.0 + (sin(p * PI * 3.0) * 0.10 if p < 0.32 else 0.0)
		var sy: float = 1.0 - (sin(p * PI * 3.0) * 0.10 if p < 0.32 else 0.0)
		var w: float = 46.0 * sx
		var h: float = 44.0 * sy
		var bx: float = roundf(pos.x + (46.0 - w) * 0.5 + shake_x)
		var by: float = roundf(pos.y + (44.0 - h))
		if ctex:
			ci.draw_texture_rect(ctex, Rect2(bx, by, w, h), false, Color(1, 1, 1, alpha))
		# Kapakların iki yana açılması ve içeriden sıcak altın parıltı
		if p >= 0.22:
			var open_p: float = clampf((p - 0.22) / 0.34, 0.0, 1.0)
			var glow_a: float = sin(open_p * PI) * 0.65 * alpha
			ci.draw_rect(Rect2(bx + 6, by + 2, w - 12, 10), Color(0.95, 0.72, 0.23, glow_a))
			var flap: float = roundf(open_p * 12.0)
			ci.draw_rect(Rect2(bx - flap, by - 4, 16, 6), Color(0.14, 0.08, 0.05, alpha))
			ci.draw_rect(Rect2(bx - flap + 2, by - 2, 12, 3), Color(0.76, 0.54, 0.30, alpha))
			ci.draw_rect(Rect2(bx + w - 16 + flap, by - 4, 16, 6), Color(0.14, 0.08, 0.05, alpha))
			ci.draw_rect(Rect2(bx + w - 14 + flap, by - 2, 12, 3), Color(0.76, 0.54, 0.30, alpha))
	for fl in _cargo_floats:
		if float(fl["delay"]) > 0.0: continue
		var p: float = clampf(float(fl["t"]) / float(fl["dur"]), 0.0, 1.0)
		var rise: float = (1.0 - pow(1.0 - p, 2.0)) * 52.0
		var alpha: float = 1.0 if p < 0.65 else clampf(1.0 - (p - 0.65) / 0.35, 0.0, 1.0)
		var col: Color = fl["color"]
		col.a = alpha
		var y_at: float = roundf(float(fl["y"]) - rise)
		var x_at: float = roundf(float(fl["x"]))
		UiKit.draw_text(ci, Vector2(x_at - 140, y_at), Loc.t(str(fl["text"])), 16, col, HORIZONTAL_ALIGNMENT_CENTER, 280, Color(0.14, 0.08, 0.05, alpha))

func _get_active_npcs_in_scene() -> Array:
	var sid: String = str(scene_def.get("id", ""))
	var now_m: int = int(GameState.s["timeMinutes"])
	if _cached_npc_min == now_m and _cached_npc_scene == sid: return _cached_active_npcs
	_cached_npc_min = now_m; _cached_npc_scene = sid
	var out: Array = []
	for npc in Catalog.NPCS:
		for ent in npc.get("schedule", []):
			if ent["scene"] == sid and now_m >= int(ent["startMin"]) and now_m < int(ent["endMin"]) and Story.on_schedule(ent):
				out.append({"npc": npc, "x": float(ent["x"]) * T + T * 0.5, "y": float(ent["y"]) * T + T * 0.5, "reach": float(ent.get("reach", 46.0))}); break
	_cached_active_npcs = out
	return out

## Etiketin " — " öncesi yeter; ayrıntı pencerede yazar.
func _hint(kind: String, label: String, pos: Vector2, action: String = "interact") -> Dictionary:
	return {"action": action, "kind": kind, "label": Loc.t(label).split(" — ")[0], "pos": pos}

## Yaklaşılan nesneyi bulur. Her iş için (etkileşim, araç) en çok bir işaret çıkar.
func _check_portals_and_proximity() -> void:
	Catalog.festival = str(scene_def.get("id", "")) == DesertMile.SCENE and DesertMile.is_crowded()
	var ppos: Vector2 = player.world_pos
	var hint: Dictionary = {}
	current_interactable = {}; nearby_npc = {}; nearby_apprentice = {}; nearby_pet = {}; nearby_scrap = {}; nearby_cargo = {}; nearby_race_start = false; nearby_vehicle_uid = ""
	if race_session.is_running():
		hints_changed.emit([])
		return
	if RoomView.is_room(scene_def) and not GameState.time_paused and not ShopHours.is_open(str(scene_def.get("id", ""))) and not scene_def.get("portals", []).is_empty():
		var out_pt: Dictionary = scene_def["portals"][0]   # kapanış saatinde içeride kalan nazikçe dışarı çıkarılır
		GameState.notify("Dükkan kapandı, seni kapıya kadar geçirdiler.", "info")
		SceneRouter.go_to(str(out_pt["targetScene"]), Vector2(float(out_pt["targetX"]), float(out_pt["targetY"])) * T, false); return
	if _portal_cooldown <= 0.0:
		for pt in scene_def.get("portals", []):
			var wr := Rect2(float(pt["x"]) * T, float(pt["y"]) * T, float(pt["w"]) * T, float(pt["h"]) * T)
			if bool(pt.get("autoTrigger", false)) and wr.grow(10.0).has_point(ppos):
				if pt["targetScene"] == "world_map": interact_action_triggered.emit("open_map", {}); _portal_cooldown = 0.8; return
				if str(pt.get("gate", "")) == "desert" and not DesertMile.road_open():
					GameState.notify(DesertMile.closed_text(), "info"); _portal_cooldown = 4.0; return
				SceneRouter.go_to(str(pt["targetScene"]), Vector2(float(pt["targetX"]) * T, float(pt["targetY"]) * T), bool(pt.get("allowVehicle", false))); return
			elif not bool(pt.get("autoTrigger", false)) and wr.grow(16.0).has_point(ppos):
				current_interactable = {"action": "use_portal", "portal": pt}; hint = _hint("use_portal" if ShopHours.is_open(str(pt["targetScene"])) else "closed", str(pt["label"]) if ShopHours.is_open(str(pt["targetScene"])) else "Kapalı", Vector2(wr.get_center().x, wr.position.y - 26.0)); break
	if hint.is_empty() and _race_visible and not race_session.is_running() and not race_view.is_transit_only():
		var org_p: Vector2 = race_view.organizer_pos()
		var org_rad: float = 120.0 if str(GameState.s.get("drivingVehicleUid", "")) != "" else 92.0
		if ppos.distance_to(org_p) < org_rad:
			nearby_race_start = true; hint = _hint("race", "Yarış Organizatörü ile konuş", org_p - Vector2(0, 56))
	if hint.is_empty():
		for entry in _delivered_cargo_entries():
			var cpos: Vector2 = entry["center"]
			if ppos.distance_to(cpos) < 56.0:
				nearby_cargo = entry["cb"]
				hint = _hint("cargo", "Kutuyu aç", cpos - Vector2(0, 38))
				break
	if hint.is_empty() and str(scene_def.get("id", "")) == Story.YARD and Story.has_perk("altin_anahtar") and ppos.distance_to(Story.PLAQUE * T) < 64.0:
		current_interactable = {"action": "read_plaque"}; hint = _hint("read_plaque", "Plaketi oku", Story.PLAQUE * T - Vector2(0, 100))
	if hint.is_empty():
		var near := INF   # üst üste binen yerlerde oyuncuya en yakın olan seçilir
		for iz in scene_def.get("interactables", []):
			var ir := Rect2(float(iz["x"]) * T, float(iz["y"]) * T, float(iz["w"]) * T, float(iz["h"]) * T)
			var grow_px: float = 42.0 if str(iz.get("action", "")) == "fuel_pump" else 16.0
			if not ir.grow(grow_px).has_point(ppos): continue
			var far: float = ppos.distance_to(ppos.clamp(ir.position, ir.end)) + ppos.distance_to(ir.get_center()) * 0.01
			if far >= near: continue
			near = far; current_interactable = iz
			hint = _hint(str(iz["action"]), Business.door_label(str(iz["businessSlotId"]), str(iz["label"])) if iz.has("businessSlotId") else str(iz["label"]), Vector2(ir.get_center().x, minf(ir.position.y - 10.0, ppos.y - 56.0)))
	if hint.is_empty() and str(scene_def.get("id", "")) == "hurdalik":
		for sn in GameState.s.get("scrapNodes", []):
			var at := Vector2(float(sn["x"]) * T + 16.0, float(sn["y"]) * T + 16.0)
			if not bool(sn.get("salvaged", false)) and ppos.distance_to(at) < 42.0:
				nearby_scrap = sn; hint = _hint("salvage", "Parça sök", at - Vector2(0, 34)); break
	if hint.is_empty() and str(scene_def.get("id", "")) == "repair_shop":
		var aidx := 0
		for app in GameState.s.get("apprentices", []):
			var aid: String = str(app.get("id", "app_%d" % aidx))
			aidx += 1
			var rt: Dictionary = apprentice_runtime.get(aid, {})
			if rt.is_empty() or not bool(rt.get("visible", false)): continue
			if str(rt.get("state", "")) in ["leaving_shift", "leaving_tea", "leaving_parts"]: continue
			var at := Vector2(float(rt["x"]), float(rt["y"]))
			if ppos.distance_to(at) < 58.0:
				nearby_apprentice = app
				var lbl: String = "Taze çayı al" if bool(app.get("teaReady", false)) else "Çırakla konuş"
				hint = _hint("talk", lbl, at - Vector2(0, 86))
				break
	if hint.is_empty():
		for item in _get_active_npcs_in_scene():
			var nid: String = str(item["npc"]["id"])
			var rt: Dictionary = npc_runtime.get(nid, {"x": item["x"], "y": item["y"]})
			var at := Vector2(float(rt["x"]), float(rt["y"]))
			if ppos.distance_to(at) < float(item["reach"]):
				nearby_npc = item["npc"]; hint = _hint("talk", "Konuş", at - Vector2(0, 90)); break
	if hint.is_empty():
		for pet in pets:
			var at := Vector2(float(pet["x"]), float(pet["y"]))
			if str(pet["name"]) != "" and ppos.distance_to(at) < 38.0:
				nearby_pet = pet; hint = _hint("pet", "Sev", at - Vector2(0, 34)); break
	var out: Array = [] if hint.is_empty() else [hint]
	if str(GameState.s.get("drivingVehicleUid", "")) != "":
		if player.velocity.length() < 12.0: out.append(_hint("exit_vehicle", "İn", ppos - Vector2(0, 34), "toggle_vehicle"))
	elif bool(scene_def.get("isExterior", false)):
		for pc in _parked_cars():
			if ppos.distance_to(pc["pos"]) < 62.0:
				nearby_vehicle_uid = str(pc["v"]["uid"])
				out.append(_hint("vehicle", "Bin", pc["pos"] - Vector2(0, 34), "toggle_vehicle")); break
	hints_changed.emit(out)

func trigger_toggle_vehicle() -> void:
	if race_session.is_running():
		GameState.notify(Loc.f("Yarış sürerken araçtan inemezsin. Bırakmak için %s.", [Binds.word("pause")]), "warn")
		return
	if GameState.is_test_driving():
		GameState.end_test_drive("manual")
		return
	var driving_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	if driving_uid != "":
		var v: Dictionary = GameState.get_active_vehicle()
		if not v.is_empty(): v["parkedScene"] = GameState.s["currentScene"]
		GameState.s["drivingVehicleUid"] = ""; GameState.s["vehicleSpeed"] = 0.0; GameState.state_changed.emit(); return
	if nearby_vehicle_uid != "":
		var v: Dictionary = GameState.get_vehicle(nearby_vehicle_uid)
		if not GameState.is_vehicle_drivable(v):
			GameState.notify("Bu araç henüz sürülemez! Önce Ev Garajında Aşama 5'e kadar restore et.", "warn"); return
		# Araç park yerinden çıkar; oyuncu yandaki aracın içine düşmesin.
		for pc in _parked_cars():
			if str(pc["v"]["uid"]) == nearby_vehicle_uid and not Catalog.is_point_solid(scene_def, pc["pos"].x, pc["pos"].y, 14.0):
				player.set_world_pos(pc["pos"])
				GameState.s["vehicleAngle"] = 0.0
		GameState.s["drivingVehicleUid"] = nearby_vehicle_uid; GameState.s["vehicleSpeed"] = 0.0
		RetroAudio.engine_start(); GameState.notify(Loc.f("%s sürüşüne geçtin!", [str(v["name"])]), "info"); GameState.state_changed.emit()

func trigger_interact() -> void:
	if race_session.is_running(): return
	if nearby_race_start: race_offer_requested.emit(); return
	if not nearby_cargo.is_empty(): Sim.open_cargo_box(str(nearby_cargo["id"])); return
	if not nearby_apprentice.is_empty(): apprentice_talk_requested.emit(nearby_apprentice); return
	if not nearby_npc.is_empty(): npc_talk_requested.emit(nearby_npc); return
	if not nearby_pet.is_empty():
		GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + 4.0)
		RetroAudio.play_pet_sound(str(nearby_pet["kind"]))
		Juice.spawn_popup(float(nearby_pet["x"]), float(nearby_pet["y"]) - 20.0, "♥ +4 Enerji", Color("#ff85a2"), 1.0)
		GameState.notify(Loc.f("%s çok mutlu oldu! (+4 Enerji)", [str(nearby_pet["name"])]), "good"); GameState.state_changed.emit(); return
	if not nearby_scrap.is_empty(): interact_action_triggered.emit("salvage_scrap", nearby_scrap); return
	if current_interactable.is_empty(): return
	var act: String = str(current_interactable.get("action", ""))
	if not ShopHours.action_open(act): GameState.notify(ShopHours.text(), "info"); return
	if act == "use_portal":
		var pt: Dictionary = current_interactable["portal"]
		if pt["targetScene"] == "world_map": interact_action_triggered.emit("open_map", {}); return
		if not ShopHours.is_open(str(pt["targetScene"])): GameState.notify(ShopHours.text(), "info"); return
		SceneRouter.go_to(str(pt["targetScene"]), Vector2(float(pt["targetX"]) * T, float(pt["targetY"]) * T), bool(pt.get("allowVehicle", false))); return
	interact_action_triggered.emit(act, current_interactable)

# ---------------------------------------------------------------------------
# LAYER 1: PRE-BAKED GROUND + REALISTIC FLOWING RIVER + BRIDGES + INTERIORS
# ---------------------------------------------------------------------------
func _draw() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	var sid: String = str(scene_def.get("id", ""))
	var cam_center: Vector2 = player.world_pos

	# 1. Pre-baked GPU static Stardew ground (~5 draw calls!)
	for batch in _baked_ground_batches:
		draw_mesh(batch["mesh"], batch["tex"])
	if _ground_art:
		var pad: float = -RoomView.PAD if RoomView.is_room(scene_def) else 0.0
		for layer in [_ground_veg, _ground_art, _ground_over]:
			if layer: draw_texture_rect(layer, Rect2(pad, pad, layer.get_width() * 2.0, layer.get_height() * 2.0), false)
		SignPainter.draw_ground_texts(self, sid)
	if not _baked_curbs_hi.is_empty(): draw_multiline(_baked_curbs_hi, Color("#dfd2b8"), 2.5)
	if not _baked_curbs_lo.is_empty(): draw_multiline(_baked_curbs_lo, Color("#968872"), 2.0)
	if not _baked_dashes.is_empty(): draw_multiline(_baked_dashes, Color("#f2c844"), 2.0)

	if _race_visible: race_view.draw_ground(self)

	# 2. REALISTIC ANIMATED FLOWING RIVER (flowing currents, foam eddies, sunlit ripples & stone riverbanks!)
	var flow: float = fmod(_anim_clock * 38.0, float(T))
	var flow2: float = fmod(_anim_clock * 22.0, float(T))
	for wt in _water_cache:
		if _ground_art: break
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

	if not is_ext:
		room.draw_ground(self, _anim_clock, dyno_anim_timer)

	for iz in scene_def.get("interactables", []):
		if _ground_art:
			_draw_corner_marks(Rect2(float(iz["x"]) * T, float(iz["y"]) * T, float(iz["w"]) * T, float(iz["h"]) * T), cam_center)
			continue
		draw_rect(Rect2(float(iz["x"]) * T, float(iz["y"]) * T, float(iz["w"]) * T, float(iz["h"]) * T), Color(0.95, 0.85, 0.35, 0.14))

## Pişmiş zeminin altındaki su: kıyı biçimini zemin verir, burada yalnızca yüzey ve akıntı çizilir.
func _draw_soft_water(ci: CanvasItem, cam: Vector2) -> void:
	for wt in _water_cache:
		var r: Rect2 = wt["rect"]
		if absf(r.position.x - cam.x) > 880.0 or absf(r.position.y - cam.y) > 560.0: continue
		ci.draw_rect(r, Color("#2b7ba3"))
	for wt in _water_cache:
		var r: Rect2 = wt["rect"]
		if absf(r.position.x - cam.x) > 880.0 or absf(r.position.y - cam.y) > 560.0: continue
		var tx: int = int(wt["x"]); var ty: int = int(wt["y"])
		for k in range(2):
			var seed_v: int = (tx * 37 + ty * 91 + k * 53) % 97
			var ph: float = fposmod(_anim_clock * (0.16 + 0.05 * float(k)) + float(seed_v) / 97.0, 1.0)
			var a: float = sin(ph * PI)
			var len_px: float = snappedf(6.0 + a * (10.0 + float(seed_v % 9)), 2.0)
			var px: float = r.position.x + snappedf(float((seed_v * 7) % 32) + ph * 22.0, 2.0)
			var py: float = r.position.y + float(((seed_v * 5) % 14) * 2 + k * 2)
			if (seed_v + k) % 3 == 0: ci.draw_rect(Rect2(px, py, len_px * 1.6, 4.0), Color(0.10, 0.36, 0.52, 0.30 * a))
			else: ci.draw_rect(Rect2(px, py, len_px, 2.0), Color(0.74, 0.93, 0.98, 0.42 * a))
		mirror.water_rings(ci, r, tx, ty)

## Etkileşim alanı: yaklaşınca beliren dört köşe işareti (zemini boyamaz).
func _draw_corner_marks(r: Rect2, near: Vector2) -> void:
	var gap: float = near.distance_to(near.clamp(r.position, r.end))
	var a: float = clampf(1.0 - gap / 120.0, 0.0, 1.0) * (0.70 + 0.20 * sin(_anim_clock * 4.0))
	if a < 0.02: return
	var col := Color(1.0, 0.88, 0.42, a)
	for c in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
		var p: Vector2 = c[0]; var sx: float = float(c[1]); var sy: float = float(c[2])
		draw_rect(Rect2(p, Vector2(12.0 * sx, 2.0 * sy)).abs(), col)
		draw_rect(Rect2(p, Vector2(2.0 * sx, 12.0 * sy)).abs(), col)

# ---------------------------------------------------------------------------
# LAYER 2A: GROUNDED CAR CONTACT SHADOWS + SATURATED ALPHA NEON FLOOR SPILL
# ---------------------------------------------------------------------------
func _draw_car_shadow_on(ci: CanvasItem, pos: Vector2, angle: float, w_car: float, h_car: float, sun_vec: Vector2 = Vector2.ZERO, sun_a: float = 0.0) -> void:
	if not _car_shadow_tex: return
	var sw: float = w_car * 1.12
	var sh: float = h_car * 1.16
	if sun_a > 0.02:
		ci.draw_set_transform(pos + Vector2(1.5, 3.0) + sun_vec * 0.28, angle, Vector2.ONE)
		ci.draw_texture_rect(_car_shadow_tex, Rect2(-sw * 0.5, -sh * 0.5, sw, sh), false, Color(1, 1, 1, clampf(sun_a * 1.6, 0.0, 0.55)))
	ci.draw_set_transform(pos + Vector2(1.5, 3.0), angle, Vector2.ONE)
	ci.draw_texture_rect(_car_shadow_tex, Rect2(-sw * 0.5, -sh * 0.5, sw, sh), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_neon_spill_on(ci: CanvasItem, pos: Vector2, angle: float, col: Color, w_car: float, h_car: float, lamp_f: float) -> void:
	if not _neon_pool_tex: return
	var c := col
	# Saturated alpha spill smoothly deepens from daytime to night
	c.a = lerpf(0.34, 0.70, clampf(lamp_f, 0.0, 1.0))
	var pw: float = w_car * 1.38
	var ph: float = h_car * 1.62
	ci.draw_set_transform(pos, angle, Vector2.ONE)
	ci.draw_texture_rect(_neon_pool_tex, Rect2(-pw * 0.5, -ph * 0.5, pw, ph), false, c)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_sun_world_shadows(ci: CanvasItem, sun: Dictionary) -> void:
	var sa: float = float(sun["alpha"])
	if sa <= 0.015 or not player: return
	var vec: Vector2 = sun["vec"]
	var col: Color = sun["color"]
	var cam: Vector2 = player.world_pos
	# 1) Binaların yönlü güneş gölgeleri (güneş doğudan batıya kaydıkça bina gölgesi sola->alt->sağa döner)
	for b in scene_def.get("buildings", []):
		var bx: float = float(b["x"]) * T; var by: float = float(b["y"]) * T
		var bw: float = float(b["w"]) * T; var bh: float = float(b["h"]) * T
		if absf(bx + bw * 0.5 - cam.x) > 960.0 or absf(by + bh * 0.5 - cam.y) > 640.0: continue
		var bvec := vec * clampf(bh / 110.0, 0.75, 1.65)
		var base_l := Vector2(bx + 6.0, by + bh - 4.0)
		var base_r := Vector2(bx + bw - 6.0, by + bh - 4.0)
		var roof_l := Vector2(bx + 6.0, by + bh * 0.42) + bvec
		var roof_r := Vector2(bx + bw - 6.0, by + bh * 0.42) + bvec
		var poly: PackedVector2Array
		if bvec.x < 0.0:
			poly = PackedVector2Array([base_l, base_r, base_r + Vector2(bvec.x * 0.45, absf(bvec.y) * 0.85), base_l + Vector2(bvec.x, absf(bvec.y)), roof_l])
		else:
			poly = PackedVector2Array([base_l, base_r, roof_r, base_r + Vector2(bvec.x, absf(bvec.y)), base_l + Vector2(bvec.x * 0.45, absf(bvec.y) * 0.85)])
		ci.draw_colored_polygon(poly, col)
	# 2) Ağaçların yönlü tepe gölgeleri (gövde dibinden güneşin tersine uzar)
	var tree_col := col; tree_col.a = sa * 0.92
	for tr in scene_def.get("trees", []):
		var tx: float = float(tr["x"]) * T + 48.0; var ty: float = float(tr["y"]) * T + 28.0
		if absf(tx - cam.x) > 920.0 or absf(ty - cam.y) > 600.0: continue
		var tcenter := Vector2(tx, ty) + vec * 0.85
		var tilt: float = atan2(vec.y, vec.x) * 0.18
		ci.draw_set_transform(tcenter, tilt, Vector2(1.0 + absf(vec.x) * 0.012, 0.52))
		ci.draw_circle(Vector2.ZERO, 30.0, tree_col)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 3) Karakterlerin (oyuncu, NPC, yayalar) yönlü güneş gölgeleri
	var pcol := col; pcol.a = sa * 0.85
	var poff := vec * 0.28 + Vector2(0.0, 4.0)
	if str(GameState.s.get("drivingVehicleUid", "")) == "":
		ci.draw_set_transform(player.world_pos + poff, 0.0, Vector2(1.15, 0.52))
		ci.draw_circle(Vector2.ZERO, 10.5, pcol)
	for ped in pedestrians:
		var px := float(ped["x"]); var py := float(ped["y"])
		if absf(px - cam.x) > 760.0 or absf(py - cam.y) > 500.0: continue
		ci.draw_set_transform(Vector2(px, py) + poff, 0.0, Vector2(1.1, 0.5))
		ci.draw_circle(Vector2.ZERO, 9.5, pcol)
	for item in _get_active_npcs_in_scene():
		var nid: String = str(item["npc"]["id"])
		var rt: Dictionary = npc_runtime.get(nid, {"x": item["x"], "y": item["y"]})
		var nx := float(rt["x"]); var ny := float(rt["y"])
		if absf(nx - cam.x) > 760.0 or absf(ny - cam.y) > 500.0: continue
		ci.draw_set_transform(Vector2(nx, ny) + poff, 0.0, Vector2(1.1, 0.5))
		ci.draw_circle(Vector2.ZERO, 9.5, pcol)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_shadows_and_neon_spill() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var mins: float = float(GameState.s.get("timeMinutes", 480.0))
	var sid: String = str(scene_def.get("id", ""))
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	var rain: float = 0.0 if str(scene_def.get("climate", "")) == "desert" else Weather.rain()
	var lf: float = Daylight.lamp_factor(mins)
	var sun: Dictionary = Daylight.sun_shadow(mins, rain) if is_ext else {"vec": Vector2.ZERO, "alpha": 0.0}
	var svec: Vector2 = sun["vec"]
	var sa: float = float(sun["alpha"])

	if is_ext and mirror.wet() > 0.02: _shadow_layer.draw_rect(Rect2(player.world_pos - Vector2(1000, 640), Vector2(2000, 1280)), Color(0.09, 0.13, 0.24, 0.15 * mirror.wet()))
	if is_ext:
		_draw_sun_world_shadows(_shadow_layer, sun)
	# Player active car contact shadow + saturated neon floor spill
	var av: Dictionary = GameState.get_active_vehicle()
	if not av.is_empty():
		var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
		var is_scoot: bool = str(av["category"]) == "scooter"
		var cw: float = 54.0 if is_scoot else 74.0; var ch: float = 26.0 if is_scoot else 40.0
		_draw_car_shadow_on(_shadow_layer, player.world_pos, ang, cw, ch, svec, sa)
		var ug = av.get("tunerMods", {}).get("underglow", null)
		if ug != null and str(ug) != "":
			_draw_neon_spill_on(_shadow_layer, player.world_pos, ang, Color(str(ug)), cw, ch, lf)

	# Çöl şenliğinde kurulan eşyaların ve sergi arabalarının gölgeleri
	if sid == DesertMile.SCENE and DesertMile.is_crowded():
		for pr in scene_def["props"]:
			if not pr.has("only") or absf(float(pr["x"]) * T - player.world_pos.x) > 920.0: continue
			var pw: float = float(pr["w"])
			_shadow_layer.draw_set_transform(Vector2(float(pr["x"]) * T + pw * 0.5 + 4.0, float(pr["sortY"]) - 4.0) + svec * 0.35, 0.0, Vector2(1.0, clampf(18.0 / pw, 0.12, 0.34)))
			_shadow_layer.draw_circle(Vector2.ZERO, pw * 0.54, Color(0.10, 0.05, 0.08, 0.30))
			_shadow_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for q in scene_def.get("showCars", []): _draw_car_shadow_on(_shadow_layer, Vector2(q[0], q[1]) * T, q[2], 74.0, 40.0, svec, sa)

	# Traffic cars contact shadows
	for car in traffic_cars:
		var spr_name: String = str(car.get("sprite", "v_taxi"))
		var is_big: bool = spr_name in BIG_CARS
		_draw_car_shadow_on(_shadow_layer, Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), 76.0 if is_big else 74.0, 42.0 if is_big else 40.0, svec, sa)

	# Parked player cars + used market cars contact shadows & neon spill
	if is_ext:
		for pc in _parked_cars():
			var v: Dictionary = pc["v"]
			var vx: float = pc["pos"].x; var vy: float = pc["pos"].y
			var is_scoot: bool = str(v["category"]) == "scooter"
			var cw: float = 54.0 if is_scoot else 74.0; var ch: float = 26.0 if is_scoot else 40.0
			_draw_car_shadow_on(_shadow_layer, Vector2(vx, vy), 0.0, cw, ch, svec, sa)
			var ug = v.get("tunerMods", {}).get("underglow", null)
			if ug != null and str(ug) != "":
				_draw_neon_spill_on(_shadow_layer, Vector2(vx, vy), 0.0, Color(str(ug)), cw, ch, lf)
		if sid == "industrial_zone":
			var ulist: Array = GameState.s.get("usedMarket", [])
			for ui in range(mini(5, ulist.size())):
				var u: Dictionary = ulist[ui]
				var cw: float = 80.0; var ch: float = 48.0
				_draw_car_shadow_on(_shadow_layer, Vector2((32.2 + ui * 3.1) * T + cw * 0.5, 20.6 * T + ch * 0.5), 0.0, cw, ch, svec, sa)

	# Neon Shop showroom car shadow & rich cyan spill
	if not is_ext: for q in room.side_neons(): RoomView.draw_side_neon(_shadow_layer, _light_soft_tex, q[0], q[1], false)

	# Yarış araçları: gölge + neon yansıması
	for c in _race_cars():
		_draw_car_shadow_on(_shadow_layer, c.pos, c.ang, c.size.x, c.size.y, svec, sa)
		if not sid in [TrackDay.SCENE, MotorLeague.STRIP, DesertMile.SCENE]: _draw_neon_spill_on(_shadow_layer, c.pos, c.ang, c.neon, RaceView.CAR_W, RaceView.CAR_H, maxf(0.85, lf))

## Görünen yarış araçları: yarışta rakipler, öncesinde grid'de bekleyenler.
func _race_cars() -> Array[RaceCar]:
	var out: Array[RaceCar] = []
	out.append_array(_pit_cars())
	if not _race_visible: return out
	for c in (race_session.cars if race_session.is_running() else race_view.meetup_cars()):
		if not c.is_player: out.append(c)
	return out

## Çöl şenliği: yol boyunca ayakta duran seyirciler ve sergilenen arabalar. scenes.json "fans" [x, y, kişi, yön], "showCars" [x, y, açı, çizim, renk].
func _add_fans(draw_list: Array, cam: Vector2) -> void:
	for q in scene_def.get("fans", []):
		var at := Vector2(q[0], q[1]) * T
		if absf(at.x - cam.x) < 700.0 and absf(at.y - cam.y) < 460.0: draw_list.append({"y": at.y, "type": "fan", "at": at, "n": int(q[2]), "dir": q[3]})
	for q in scene_def.get("showCars", []):
		var at := Vector2(q[0], q[1]) * T
		if absf(at.x - cam.x) < 740.0 and absf(at.y - cam.y) < 480.0: draw_list.append({"y": at.y + 14.0, "type": "traffic", "car": {"x": at.x, "y": at.y, "angle": q[2], "sprite": q[3], "color": q[4]}})

## Tribün karesi: seyirciler dalga dalga hareketlenir.
func _crowd_frame(px: float, crowded: bool) -> String:
	if not crowded: return "_empty"
	var speed: float = 2.6 if race_session.is_running() else 1.3
	return "_a" if sin(_anim_clock * speed * 2.0 + px * 0.011) > 0.0 else "_b"

## Pist gününde garajların önünde bekleyen takım arabaları; etapta piste çıkarlar.
var _pit_key: String = ""
var _pit: Array[RaceCar] = []
func _pit_cars() -> Array[RaceCar]:
	var empty: Array[RaceCar] = []
	if str(scene_def.get("id", "")) != TrackDay.SCENE or not TrackDay.is_crowded(): return empty
	if race_session.is_running() and (race_session.cars.size() > 1 or race_session.mode == "drag"): return empty
	var d := TrackDay.day()
	var tier: int = TrackDay.top_tier() if d.is_empty() else int(d["tier"])
	var key: String = "%d|%d" % [TrackDay.today(), tier]
	if key != _pit_key:
		_pit_key = key
		_pit = RaceSession.make_rivals({"rivals": TrackDay.CUPS[tier]["drivers"]})
		for i in range(_pit.size()):
			_pit[i].pos = Vector2(23.2 + 4.125 * i, 8.15) * T
			_pit[i].ang = PI * 0.5
	return _pit

# ---------------------------------------------------------------------------
# LAYER 2B: TRUE GPU ADDITIVE NEON SKIRT RIM BLOOM & NIGHT LIGHTS
# ---------------------------------------------------------------------------
func _draw_neon_pool_on(ci: CanvasItem, pos: Vector2, angle: float, col: Color, w_car: float, h_car: float, lamp_f: float) -> void:
	if not _neon_rim_tex: return
	# Tight luminous tube-edge bloom peeking smoothly out from under side skirts & bumpers!
	var boost := col.lightened(0.24)
	boost.a = lerpf(0.22, 0.58, clampf(lamp_f, 0.0, 1.0))
	var rw: float = w_car * 1.18
	var rh: float = h_car * 1.34
	ci.draw_set_transform(pos, angle, Vector2.ONE)
	ci.draw_texture_rect(_neon_rim_tex, Rect2(-rw * 0.5, -rh * 0.5, rw, rh), false, boost)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Gece ışıkları ve gün doğumu/batımı sıcak güneş parıltısı. HUD bunu atmosfer örtüsünün üstüne toplamalı çizer.
func has_night_glow() -> bool:
	if _ground_art == null or RoomView.is_room(scene_def) or GameState.s.is_empty(): return false
	var mins: float = float(GameState.s.get("timeMinutes", 480.0))
	var rain: float = 0.0 if str(scene_def.get("climate", "")) == "desert" else Weather.rain()
	return Daylight.lamp_factor(mins) > 0.01 or float(Daylight.horizon_glow(mins, rain)["alpha"]) > 0.01 or _foggy()

func draw_night_glow(ci: CanvasItem) -> void:
	var mins: float = float(GameState.s.get("timeMinutes", 480.0))
	var rain: float = 0.0 if str(scene_def.get("climate", "")) == "desert" else Weather.rain()
	var lf: float = Daylight.lamp_factor(mins)
	var hg: Dictionary = Daylight.horizon_glow(mins, rain)
	# Gün doğumu (doğu/sağ) ve gün batımı (batı/sol) sıcak güneş parıltısı
	if float(hg["alpha"]) > 0.01:
		var vsz: Vector2 = ci.size
		var gx: float = vsz.x * (0.94 if float(hg["side"]) > 0.0 else 0.06)
		_glow(ci, Vector2(gx, vsz.y * 0.14), Vector2(vsz.x * 0.62, vsz.y * 0.52), hg["color"])
	var view: Transform2D = get_viewport().canvas_transform
	var cam: Vector2 = player.world_pos
	ci.draw_set_transform_matrix(view)
	if _foggy(): _draw_fog(ci, cam)
	if lf <= 0.01:
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	for lp in scene_def.get("lamps", []):
		var pole := Vector2(float(lp["x"]) * T, float(lp["y"]) * T)
		if absf(pole.x - cam.x) > 660.0 or absf(pole.y - cam.y) > 500.0: continue
		var head := pole + Vector2(40, -54)
		_glow(ci, pole + Vector2(38, 26), Vector2(168, 108), Color(1.0, 0.64, 0.26, 0.42 * lf))
		_glow(ci, pole + Vector2(38, 26), Vector2(76, 46), Color(1.0, 0.76, 0.40, 0.28 * lf))
		_glow(ci, head, Vector2(26, 22), Color(1.0, 0.84, 0.55, 0.70 * lf))
		ci.draw_rect(Rect2(head - Vector2(7, 2), Vector2(14, 4)), Color(1.0, 0.92, 0.70, 0.8 * lf))
		mirror.streak(ci, head, pole.y + 30.0, 13.0, Color(1.0, 0.72, 0.36, 0.50 * lf))
	for li in scene_def.get("lights", []):
		var at := Vector2(float(li["x"]), float(li["y"])) * T
		if absf(at.x - cam.x) > 660.0 or absf(at.y - cam.y) > 500.0: continue
		var col := Color(str(li["color"])); col.a = float(li["a"]) * lf
		_glow(ci, at, Vector2(float(li["rx"]), float(li["ry"])) * T, col)
	for b in scene_def.get("buildings", []):
		var look: Array = _building_look(b)
		if look[1].is_empty(): continue
		var shine: String = str(look[1].get("glow", SignPainter.LIT.get(look[1]["trade"], "")))
		if shine == "": continue
		var stex: Texture2D = SignPainter.building(look[1], int((float(b["w"]) * T - 6.0) / 2.0))
		var sr := _sign_rect(b, look, stex); var mid := sr.get_center()
		if absf(mid.x - cam.x) > 800.0 or absf(mid.y - cam.y) > 520.0: continue
		var neon: bool = look[1].has("glow") or look[1]["trade"] in ["neon", "turbo", "vinyl"]
		_glow(ci, mid, sr.size * Vector2(0.85, 1.4), Color(Color(shine), (0.55 if neon else 0.30) * lf))
		ci.draw_texture_rect(stex, sr, false, Color(1, 1, 1, (0.75 if neon else 0.55) * lf))
		mirror.streak(ci, mid, (float(b["y"]) + float(b["h"])) * T + 2.0, sr.size.x * 0.34, Color(Color(shine), (0.50 if neon else 0.30) * lf))
	var beams: Array = []
	var av: Dictionary = GameState.get_active_vehicle()
	if not av.is_empty():
		var xenon: bool = bool(av.get("tunerMods", {}).get("xenon", false))
		beams.append([player.world_pos, float(GameState.s.get("vehicleAngle", 0.0)), 230.0, Color(0.55, 0.82, 1.0, 0.58 * lf) if xenon else Color(1.0, 0.84, 0.52, 0.52 * lf)])
	for c in _race_cars(): beams.append([c.pos, c.ang, 190.0, Color(1.0, 0.84, 0.52, 0.40 * lf)])
	for car in traffic_cars: beams.append([Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), 180.0, Color(1.0, 0.84, 0.52, 0.40 * lf)])
	if not mirror._seen.is_empty(): # farlar ve stoplar birikintide uzar
		for b in beams:
			for q in [[31.0, Color(1.0, 0.90, 0.66, 0.60 * lf)], [-33.0, Color(1.0, 0.16, 0.10, 0.62 * lf)]]:
				for side in [-11.0, 11.0]: var lamp: Vector2 = b[0] + Vector2(q[0], side).rotated(b[1]); mirror.streak(ci, lamp, lamp.y + 8.0, 6.0, q[1])
	for b in beams:
		ci.draw_set_transform_matrix(view * Transform2D(b[1], b[0]))
		var reach: float = b[2]
		ci.draw_texture_rect(_light_cone_tex, Rect2(28.0, -reach * 0.40, reach, reach * 0.80), false, b[3])
		for side in [-11.0, 11.0]: _glow(ci, Vector2(31, side), Vector2(9, 8), Color(1.0, 0.92, 0.72, 0.75 * lf))
		for side in [-11.0, 11.0]: _glow(ci, Vector2(-32, side), Vector2(12, 9), Color(1.0, 0.12, 0.08, 0.60 * lf))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

## Hikaye sahnesinde konuşanlar oyuncunun çevresinde durur: {kişi: {at, dir}}
var story_cast: Dictionary = {}
var story_speaker: String = ""   ## adı başının üstünde yazan kişi
const CAST_SPOTS := [Vector2(-62, -10), Vector2(62, -10), Vector2(-40, -58), Vector2(44, -58), Vector2(-112, -34), Vector2(112, -34), Vector2(-98, 26), Vector2(98, 26), Vector2(0, -84), Vector2(-150, 4), Vector2(150, 4)]

func gather_cast(b: Dictionary) -> void:
	story_cast.clear()
	if not b.has("at"): return
	var who: Array = []
	for l in b["lines"]:
		var all: Array = [l]
		for p in l.get("picks", []): all.append_array(p["then"])
		for q in all: if Catalog.NPC_MAP.has(q.get("who", "")) and not who.has(q["who"]): who.append(q["who"])
	var me: Vector2 = player.world_pos
	for item in _get_active_npcs_in_scene():   # zaten yanımızda olan yerinde kalır
		var id: String = str(item["npc"]["id"]); var rt: Dictionary = npc_runtime.get(id, item); var at := Vector2(rt["x"], rt["y"])
		if who.has(id) and at.distance_to(me) < 130.0: story_cast[id] = {"at": at, "dir": PixelArt.dir8_from_vec(me - at)}
	var wide: float = 1.45 if str(GameState.s.get("drivingVehicleUid", "")) != "" else 1.0
	for id in who:
		if story_cast.has(id): continue
		for off in CAST_SPOTS:
			var at: Vector2 = me + off * wide
			if Catalog.is_point_solid(scene_def, at.x, at.y, 10.0) or story_cast.values().any(func(c: Dictionary) -> bool: return c["at"].distance_to(at) < 34.0): continue
			story_cast[id] = {"at": at, "dir": PixelArt.dir8_from_vec(me - at)}; break

func _add_cast(draw_list: Array) -> void:
	for id in story_cast:
		var c: Dictionary = story_cast[id]
		draw_list.append({"y": c["at"].y, "type": "npc", "npc": Catalog.NPC_MAP[id], "x": c["at"].x, "ny": c["at"].y, "rt": {"dir": c["dir"], "phase": 0.0, "moving": false}})

## Final gecesinin sisi: vadide yavaşça kayan geniş, yumuşak bulutlar.
func _foggy() -> bool:
	return str(scene_def.get("id", "")) == Story.VALLEY and (Story.final_night() or (race_session.is_running() and bool(race_session.setup.get("fog", false))))

func _draw_fog(ci: CanvasItem, cam: Vector2) -> void:
	const CELL := Vector2(330, 210)
	var drift := Vector2(_anim_clock * 14.0, _anim_clock * 3.0)
	var from := ((cam - Vector2(760, 480) - drift) / CELL).floor()
	for gx in range(7):
		for gy in range(7):
			var cell := from + Vector2(gx, gy)
			var n: float = float(posmod(int(cell.x) * 73 + int(cell.y) * 151, 97)) / 97.0
			var at := cell * CELL + drift + Vector2(n * 170.0, fmod(n * 7.0, 1.0) * 110.0)
			_glow(ci, at, Vector2(300.0 + n * 150.0, 96.0 + n * 50.0), Color(0.66, 0.74, 0.86, 0.20 + 0.14 * n + 0.04 * sin(_anim_clock * 0.7 + n * 9.0)))

## Final gecesi yol kenarına dizilen kasabalılar ve fenerleri (kare, yüz yönü)
const FINAL_CROWD := [[10.9, 6.8, "s"], [12.0, 6.7, "s"], [13.2, 6.8, "s"], [14.6, 6.7, "s"], [16.0, 6.8, "s"], [17.6, 6.7, "s"], [21.4, 6.8, "s"], [22.8, 6.7, "s"], [24.2, 6.8, "s"],
	[10.9, 11.7, "n"], [12.4, 11.8, "n"], [14.0, 11.6, "n"], [15.6, 11.8, "n"], [17.2, 11.6, "n"], [22.0, 11.7, "n"], [14.6, 20.8, "n"], [16.2, 21.0, "n"], [18.0, 20.8, "n"], [27.0, 20.9, "n"], [36.6, 20.8, "n"], [38.4, 21.0, "n"]]
func _add_final_crowd(draw_list: Array, cam: Vector2) -> void:
	var n := 40
	for q in FINAL_CROWD:
		n += 3
		var at := Vector2(q[0], q[1]) * T
		if absf(at.x - cam.x) < 700.0 and absf(at.y - cam.y) < 460.0: draw_list.append({"y": at.y, "type": "fan", "at": at, "n": n, "dir": q[2], "lantern": n % 2 == 1})

func _glow(ci: CanvasItem, at: Vector2, half: Vector2, col: Color) -> void:
	ci.draw_texture_rect(_light_soft_tex, Rect2(at - half, half * 2.0), false, col)

func _draw_additive_lights() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var mins: float = float(GameState.s.get("timeMinutes", 480.0))
	var lf: float = Daylight.lamp_factor(mins)
	var sid: String = str(scene_def.get("id", ""))
	var is_ext: bool = bool(scene_def.get("isExterior", false))

	# Player active car additive neon + headlights!
	var av: Dictionary = GameState.get_active_vehicle()
	if not av.is_empty():
		var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
		var tmods: Dictionary = av.get("tunerMods", {})
		var ug = tmods.get("underglow", null)
		var is_scoot: bool = str(av["category"]) == "scooter"
		var cw: float = 54.0 if is_scoot else 74.0; var ch: float = 26.0 if is_scoot else 40.0
		if ug != null and str(ug) != "":
			_draw_neon_pool_on(_neon_layer, player.world_pos, ang, Color(str(ug)), cw, ch, lf)
		if lf > 0.02 and _ground_art == null:
			var hcol := Color(0.55, 0.88, 1.0, 0.32 * lf) if bool(tmods.get("xenon", false)) else Color(1.0, 0.90, 0.58, 0.24 * lf)
			_neon_layer.draw_set_transform(player.world_pos, ang, Vector2.ONE)
			_neon_layer.draw_colored_polygon(PackedVector2Array([Vector2(24, -10), Vector2(138, -46), Vector2(138, 46), Vector2(24, 10)]), hcol)
			_neon_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Parked player cars with neon
	if is_ext:
		for pc in _parked_cars():
			var v: Dictionary = pc["v"]
			var vx: float = pc["pos"].x; var vy: float = pc["pos"].y
			var ug = v.get("tunerMods", {}).get("underglow", null)
			if ug != null and str(ug) != "":
				_draw_neon_pool_on(_neon_layer, Vector2(vx, vy), 0.0, Color(str(ug)), 68.0, 40.0, lf)

	# Neon Shop showroom car glow
	if not is_ext: for q in room.side_neons(): RoomView.draw_side_neon(_neon_layer, _light_soft_tex, q[0], q[1], true)
	if not is_ext: room.draw_lights(_neon_layer, _light_soft_tex, _anim_clock)

	for c in _race_cars():
		if not c.is_kart(): _draw_neon_pool_on(_neon_layer, c.pos, c.ang, c.neon, c.size.x, c.size.y, maxf(0.85, lf))
		if _ground_art: continue
		_neon_layer.draw_set_transform(c.pos, c.ang, Vector2.ONE)
		_neon_layer.draw_colored_polygon(PackedVector2Array([Vector2(24, -10), Vector2(120, -40), Vector2(120, 40), Vector2(24, 10)]), Color(1.0, 0.90, 0.60, 0.18 * lf))
		_neon_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Tow truck flashing amber roof beacon glow
	if not _tow.is_empty():
		var tp: Vector2 = _tow["truck_pos"]
		var tang: float = float(_tow["truck_ang"])
		var b_side: float = -7.0 if int(_anim_clock * 7.0) % 2 == 0 else 7.0
		var b_pos: Vector2 = tp + Vector2(34.0, b_side).rotated(tang)
		_glow(_neon_layer, b_pos, Vector2(96, 96), Color(1.0, 0.68, 0.16, 0.55))

	# Streetlamps & traffic headlights smoothly glowing at dusk & night
	if lf > 0.02 and is_ext and _ground_art == null:
		for lp in scene_def.get("lamps", []):
			_neon_layer.draw_circle(Vector2(float(lp["x"]) * T + 16.0, float(lp["y"]) * T - 6.0), 56.0, Color(1.0, 0.78, 0.34, 0.16 * lf))
		for car in traffic_cars:
			_neon_layer.draw_set_transform(Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), Vector2.ONE)
			_neon_layer.draw_colored_polygon(PackedVector2Array([Vector2(22, -10), Vector2(114, -38), Vector2(114, 38), Vector2(22, 10)]), Color(1.0, 0.90, 0.60, 0.18 * lf))
			_neon_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------------------
# LAYER 3: Y-SORTED ENTITIES (BUILDINGS, SWAYING TREES, CARS, NPCS, PLAYER)
# ---------------------------------------------------------------------------
## Tabelanın bina görselindeki yeri (yüksekliğin oranı); yazmayanlarda çatı saçağının hemen üstü.
const SIGN_Y := {"b_tuner_neon": 0.37, "b_gas_station": 0.30}

## [görsel, tabela]. Tabela yalnızca dükkanda olur; ev, garaj ve muhtarlıkta boş sözlüktür. Kiralık dükkanlarda ikisini de işletmenin durumu belirler.
func _building_look(b: Dictionary) -> Array:
	var sign: Dictionary = b.get("sign", SignPainter.VACANT)
	if b.has("businessSlotId"):
		for slot in GameState.s.get("businesses", []):
			if slot["id"] != b["businessSlotId"]: continue
			if slot["status"] == "vacant": return ["b_vacant", SignPainter.VACANT]
			var info: Dictionary = Catalog.BUSINESS_TYPE_INFO.get(str(slot.get("businessType", "")), {})
			if str(slot["status"]).begins_with("player") and not info.is_empty(): return [info["sprite"], info["sign"]]
	elif bool(b.get("isPlayerShop", false)) and GameState.s.get("ownedFurniture", []).has("neon_sign"):
		sign = sign.merged({"glow": "#36f5ff"})
	return [b["sprite"], sign]

func _sign_rect(b: Dictionary, look: Array, tex: Texture2D) -> Rect2:
	var sz: Vector2 = tex.get_size() * 2.0
	var k: float = SIGN_Y.get(look[0], 0.31)
	return Rect2((Vector2((float(b["x"]) + float(b["w"]) * 0.5) * T, float(b["y"]) * T - 24.0 + (float(b["h"]) * T + 26.0) * k) - sz * 0.5).round(), sz)

## Karede görünen her şeyi ayak hizasına göre sıralar. Çizim, yansıma ve saydamlık aynı listeyi kullanır.
func _collect_items() -> void:
	draw_items = []; _split = 0
	if scene_def.is_empty() or GameState.s.is_empty() or not player: return
	var season: String = _look_season()
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	var sid: String = str(scene_def.get("id", ""))
	var cam_center: Vector2 = player.world_pos

	var draw_list: Array = []
	for b in scene_def.get("buildings", []):
		var bx: float = float(b["x"]) * T; var by: float = float(b["y"]) * T; var bw: float = float(b["w"]) * T; var bh: float = float(b["h"]) * T
		if absf(bx + bw * 0.5 - cam_center.x) > 960.0 or absf(by + bh * 0.5 - cam_center.y) > 640.0: continue
		draw_list.append({"y": by + bh, "type": "building", "x": bx, "by": by, "w": bw, "h": bh, "b": b})

	if not is_ext: room.add_entities(draw_list)
	var crowded: bool = (sid == TrackDay.SCENE and TrackDay.is_crowded()) or (sid == DesertMile.SCENE and DesertMile.is_crowded())
	if crowded: _add_fans(draw_list, cam_center)
	if _foggy(): _add_final_crowd(draw_list, cam_center)
	_add_cast(draw_list)
	if sid == Story.YARD and (Story.has_perk("altin_anahtar") or story_cast.has("muhtar_kemal")):
		draw_list.append({"y": Story.PLAQUE.y * T, "type": "prop", "sprite": "ind_plaque", "x": Story.PLAQUE.x * T - 40.0, "py": Story.PLAQUE.y * T - 92.0, "w": 80.0, "h": 96.0, "sway": false})
	for pr in (scene_def.get("props", []) if is_ext else []):
		if pr.has("only") and not crowded: continue
		var px: float = float(pr["x"]) * T; var py: float = float(pr["y"]) * T
		if absf(px - cam_center.x) > 920.0 or absf(py - cam_center.y) > 600.0: continue
		draw_list.append({"y": float(pr.get("sortY", py + float(pr["h"]) * 0.85)), "type": "prop", "sprite": str(pr["sprite"]) + (_crowd_frame(px, crowded) if pr.has("crowd") else ("_" + season if bool(pr.get("seasonal", false)) else "")), "x": px, "py": py, "w": float(pr["w"]), "h": float(pr["h"]), "sway": bool(pr.get("sway", false))})

	var kinds: Array = TREES.get(sid, ["plane", "maple", "poplar"])
	for tr in scene_def.get("trees", []):
		var tx: float = float(tr["x"]) * T; var ty: float = float(tr["y"]) * T
		if absf(tx - cam_center.x) > 920.0 or absf(ty - cam_center.y) > 600.0: continue
		draw_list.append({"y": ty + 28.0, "type": "tree", "sprite": "tree_%s_%s" % [kinds[absi(int(tr["x"] * 73.0) + int(tr["y"] * 151.0)) % kinds.size()], season], "x": tx, "ty": ty})

	for lp in scene_def.get("lamps", []):
		draw_list.append({"y": float(lp["y"]) * T + 24.0, "type": "lamp", "x": float(lp["x"]) * T, "ly": float(lp["y"]) * T})

	for entry in _delivered_cargo_entries():
		var cpos: Vector2 = entry["pos"]
		draw_list.append({"y": cpos.y + 42.0, "type": "cargo_box", "x": cpos.x, "py": cpos.y, "w": 46.0, "h": 44.0, "cb": entry["cb"]})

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
		for pc in _parked_cars():
			draw_list.append({"y": pc["pos"].y + 18.0, "type": "vehicle", "x": pc["pos"].x, "vy": pc["pos"].y, "v": pc["v"]})

	for car in traffic_cars: draw_list.append({"y": float(car["y"]) + 14.0, "type": "traffic", "car": car})
	var driving: Array = race_session.cars.map(func(c: RaceCar) -> String: return c.name) if race_session.is_running() else []   # direksiyondaki kişi kenarda da durmasın
	for item in _get_active_npcs_in_scene():
		var nid: String = str(item["npc"]["id"])
		if story_cast.has(nid) or driving.has(str(item["npc"]["name"])): continue
		var rt: Dictionary = npc_runtime.get(nid, {"x": item["x"], "y": item["y"], "dir": "s", "phase": 0.0, "moving": false})
		draw_list.append({"y": float(rt["y"]), "type": "npc", "x": float(rt["x"]), "ny": float(rt["y"]), "npc": item["npc"], "rt": rt})
	if sid == "repair_shop":
		var aidx := 0
		for app in GameState.s.get("apprentices", []):
			var aid: String = str(app.get("id", "app_%d" % aidx))
			aidx += 1
			var rt: Dictionary = apprentice_runtime.get(aid, {})
			if rt.is_empty() or not bool(rt.get("visible", false)): continue
			var at := Vector2(float(rt["x"]), float(rt["y"]))
			draw_list.append({"y": at.y, "type": "apprentice", "x": at.x, "ay": at.y, "app": app, "rt": rt})
	for ped in pedestrians: draw_list.append({"y": float(ped["y"]), "type": "ped", "ped": ped})
	for ped in pedestrians: if ped.has("dog"): draw_list.append({"y": float(ped["dog"]["y"]), "type": "leash", "ped": ped})
	for pet in pets: draw_list.append({"y": float(pet["y"]), "type": "pet", "pet": pet})
	draw_list.append({"y": player.world_pos.y + 4.0, "type": "player"})
	if _race_visible: race_view.add_signs(draw_list)
	if is_ext:
		for c in _race_cars(): draw_list.append({"y": c.pos.y + 14.0, "type": "race_car", "car": c})
	if not _tow.is_empty():
		draw_list.append({"y": float(_tow["truck_pos"].y) + 22.0, "type": "tow_truck"})

	draw_list.sort_custom(func(a, b): return float(a["y"]) < float(b["y"]))
	draw_items = draw_list; _split = draw_list.size()
	for i in range(draw_list.size()): if draw_list[i]["type"] == "player": _split = i + 1; break

# --- Oyuncunun önü ------------------------------------------------------------
const BODY := [Vector2(0, -38), Vector2(-8, -26), Vector2(8, -26), Vector2(0, -18), Vector2(-6, -6), Vector2(6, -6)]
var _pixels: Dictionary = {}   ## doku -> resmi (yalnız oyuncuyu örten eşyalar için okunur)

## Oyuncunun en az iki noktası önündeki bir eşyanın dolu pikseline denk geliyorsa çevresi açılır.
func _update_reveal() -> void:
	if not _front_layer or not player: return
	var car: bool = not GameState.s.is_empty() and str(GameState.s.get("drivingVehicleUid", "")) != ""
	var me: Vector2 = player.world_pos; var hidden := 0
	for i in range(_split, draw_items.size()):
		if hidden >= 2: break
		if not draw_items[i]["type"] in ["building", "prop", "tree", "room_item"]: continue
		for g in shapes_of(draw_items[i]):
			if not g[1].grow(30.0).has_point(me): continue
			for b in BODY: if _covers(g[0], g[1], me + (b * Vector2(2.6, 0.5) + Vector2(0, 8) if car else b), g.size() > 3 and g[3]): hidden += 1
	_reveal = move_toward(_reveal, 1.0 if hidden >= 2 else 0.0, get_process_delta_time() * 5.0)
	var m: ShaderMaterial = _front_layer.material
	m.set_shader_parameter("centre", me + (Vector2.ZERO if car else Vector2(0, -20))); m.set_shader_parameter("amount", _reveal)
	m.set_shader_parameter("inner", 40.0 if car else 22.0); m.set_shader_parameter("outer", 104.0 if car else 72.0)

func _covers(tex: Texture2D, r: Rect2, p: Vector2, flip: bool) -> bool:
	if not r.has_point(p): return false
	if not _pixels.has(tex):
		var im := tex.get_image()
		if im and im.is_compressed(): im.decompress()
		_pixels[tex] = im
	var img: Image = _pixels[tex]
	if img == null: return false
	var uv := (p - r.position) / r.size
	if flip: uv.x = 1.0 - uv.x
	return img.get_pixel(clampi(int(uv.x * img.get_width()), 0, img.get_width() - 1), clampi(int(uv.y * img.get_height()), 0, img.get_height() - 1)).a > 0.5

## Dik duran bir eşyanın görselleri: [doku, dünyadaki yeri, ayak hizası, aynalı mı]
func shapes_of(item: Dictionary) -> Array:
	var tex: Texture2D
	match item["type"]:
		"building":
			var r := Rect2(item["x"] - 8, item["by"] - 24, item["w"] + 16, item["h"] + 26); var look: Array = _building_look(item["b"]); tex = Catalog.get_sprite(look[0])
			if tex == null: return []
			var out: Array = [[tex, r, r.end.y]]
			if not look[1].is_empty(): var stex: Texture2D = SignPainter.building(look[1], int((item["w"] - 6.0) / 2.0)); out.append([stex, _sign_rect(item["b"], look, stex), r.end.y])
			return out
		"prop":
			tex = Catalog.get_sprite(item["sprite"]); var r := Rect2(item["x"], item["py"], item["w"], item["h"])
			return [] if tex == null else [[tex, r, r.end.y - 2.0]]
		"room_item":
			var it: Dictionary = item["it"]; tex = room._tex(it)
			return [] if tex == null or it.has("flat") or it.has("wall") else [[tex, room.rect(it), room.rect(it).end.y, it.get("flip", false)]]
		"tree":
			tex = Catalog.get_sprite(item["sprite"]); var r := Rect2(float(item["x"]) - 32.0, float(item["ty"]) - 88.0, 96, 128)
			return [] if tex == null else [[tex, r, r.position.y + 122.0]]
		"lamp":
			tex = Catalog.get_sprite(str(scene_def.get("lampArt", "prop_lamp")))
			return [] if tex == null or _ground_art == null else [[tex, Rect2(item["x"] + 5, item["ly"] - 68, 48, 100), item["ly"] + 30.0]]
		"player": return [] if str(GameState.s.get("drivingVehicleUid", "")) != "" else _person(PersonArt.player_look(), player.world_pos, str(GameState.s.get("playerDir", "s")), int(player.walk_anim) if player.is_moving else int(player.idle_anim), player.is_moving)
		"npc": return _person(PersonArt.look_of(item["npc"]), Vector2(item["x"], item["ny"]), str(item["rt"]["dir"]), int(item["rt"]["phase"]), bool(item["rt"]["moving"]))
		"apprentice": return _person(PersonArt.look_of(item["app"]), Vector2(item["x"], item["ay"]), str(item["rt"]["dir"]), int(item["rt"]["phase"]), bool(item["rt"]["moving"]))
		"ped": return _person(item["ped"]["look"], Vector2(item["ped"]["x"], item["ped"]["y"]), str(item["ped"]["dir"]), int(item["ped"]["walkPhase"]), true)
		"fan": return _person(PersonArt.passerby(item["n"]), item["at"], item["dir"], 0, false)
		"pet", "leash":
			var pet: Dictionary = item["pet"] if item["type"] == "pet" else item["ped"]["dog"]
			if float(pet.get("z", 0.0)) > 60.0: return []
			tex = PetArt.tex(str(pet["kind"]), str(pet["coat"]), str(pet.get("mark", "")), str(pet["dir"]) == "left", int(pet["phase"]), str(pet["pose"]) if str(pet.get("pose", "")) != "" else ("sit" if float(pet["sit"]) > 0.0 else "walk"))
			return [[tex, Rect2((Vector2(pet["x"], float(pet["y"]) - float(pet.get("z", 0.0))) - PetArt.FOOT).round(), PetArt.DRAW), float(pet["y"])]]
	return []

func _person(look: Dictionary, at: Vector2, dir: String, frame: int, moving: bool) -> Array:
	return [[PersonArt.tex(look, dir, frame, moving), Rect2((at + Vector2(0, 4) - PersonArt.FOOT).round(), PersonArt.DRAW), at.y + 6.0]]

## Üstten görünen araç: [doku, orta nokta, açı, ölçü]; araç değilse boş.
func car_shape(item: Dictionary) -> Array:
	const S := Vector2(80, 48)
	match item["type"]:
		"player":
			var v: Dictionary = GameState.get_active_vehicle()
			if v.is_empty(): return []
			return [PixelArt.vehicle_tex(v), player.world_pos, float(GameState.s.get("vehicleAngle", 0.0)), Vector2(v["size"][0], v["size"][1]) if v.has("guest") else S]
		"vehicle": return [PixelArt.vehicle_tex(item["v"]), Vector2(item["x"], item["vy"]), 0.0, S]
		"traffic": return [PixelArt.paint(str(item["car"].get("sprite", "v_taxi")), str(item["car"].get("color", ""))), Vector2(item["car"]["x"], item["car"]["y"]), float(item["car"]["angle"]), S]
		"race_car": return [PixelArt.paint(item["car"].sprite, item["car"].paint), item["car"].pos, item["car"].ang, item["car"].size]
	return []

func _draw_entities() -> void: _draw_items(_entity_layer, 0, _split)

func _draw_items(ci: CanvasItem, from: int, to: int) -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var sid: String = str(scene_def.get("id", ""))
	for i in range(from, mini(to, draw_items.size())):
		var item: Dictionary = draw_items[i]
		match item["type"]:
			"building":
				var x: float = item["x"]; var y: float = item["by"]; var bw: float = item["w"]; var bh: float = item["h"]
				var look: Array = _building_look(item["b"])
				var tex: Texture2D = Catalog.get_sprite(look[0])
				if tex: ci.draw_texture_rect(tex, Rect2(x - 8, y - 24, bw + 16, bh + 26), false)
				if look[1].is_empty(): continue
				var stex: Texture2D = SignPainter.building(look[1], int((bw - 6.0) / 2.0))
				var sr := _sign_rect(item["b"], look, stex)
				if look[1]["trade"] == "rent": ci.draw_rect(Rect2(sr.position + Vector2(2, sr.size.y - 2), Vector2(sr.size.x - 4, 6)), Color(0.07, 0.04, 0.05, 0.32))
				ci.draw_texture_rect(stex, sr, false)
				if item["b"].has("businessSlotId"):   # dükkanın seni bekliyor
					var bz := Business.by_id(str(item["b"]["businessSlotId"]))
					if Business.is_mine(bz) and (bz.get("rush", false) or not Business.need(bz).is_empty()):
						ci.draw_texture_rect(UiKit.icon_tex("alert" if not Business.need(bz).is_empty() else "star"), Rect2(roundf(sr.get_center().x) - 16, sr.position.y - 38 - roundf(absf(sin(Time.get_ticks_msec() / 260.0)) * 3.0) * 2.0, 32, 32), false)
			"prop":
				var tex: Texture2D = Catalog.get_sprite(item["sprite"])
				if tex:
					var sway_x: float = sin(_anim_clock * 2.4 + float(item["x"]) * 0.04) * 1.8 if bool(item.get("sway", false)) else 0.0
					ci.draw_texture_rect(tex, Rect2(float(item["x"]) + sway_x, float(item["py"]), float(item["w"]), float(item["h"])), false)
			"cargo_box":
				var ctex: Texture2D = Catalog.get_sprite("i_cargo")
				var cx: float = float(item["x"]); var cy: float = float(item["py"])
				var cw: float = float(item["w"]); var ch: float = float(item["h"])
				ci.draw_rect(Rect2(cx + 4, cy + ch - 4, cw - 8, 6), Color(0.14, 0.08, 0.05, 0.30))
				if ctex:
					ci.draw_texture_rect(ctex, Rect2(cx, cy, cw, ch), false)
				var bob: float = roundf(sin(_anim_clock * 4.5 + cx * 0.05) * 2.0)
				ci.draw_rect(Rect2(cx + cw * 0.5 - 16, cy - 18 + bob, 32, 15), Color("#23150e"))
				ci.draw_rect(Rect2(cx + cw * 0.5 - 14, cy - 16 + bob, 28, 11), Color("#f2b83a"))
				UiKit.draw_text(ci, Vector2(cx + cw * 0.5 - 16, cy - 6 + bob), Loc.t("AÇ!"), 16, Color("#23150e"), HORIZONTAL_ALIGNMENT_CENTER, 32)
			"room_item": room.draw_entity(ci, item["it"], _anim_clock, dyno_anim_timer)
			"tree":
				var tex: Texture2D = Catalog.get_sprite(item["sprite"])
				if tex:
					var at := Vector2(float(item["x"]) - 32.0, float(item["ty"]) - 88.0)
					var sway: float = roundf(sin(_anim_clock * 1.5 + at.x * 0.04 + at.y * 0.02) * 1.4)
					if _ground_art == null: ci.draw_circle(at + Vector2(48, 116), 17.0, Color(0.08, 0.05, 0.04, 0.24))
					ci.draw_texture_rect_region(tex, Rect2(at + Vector2(0, 86), Vector2(96, 42)), Rect2(0, 43, 48, 21))
					ci.draw_texture_rect_region(tex, Rect2(at + Vector2(sway, 0), Vector2(96, 86)), Rect2(0, 0, 48, 43))
			"player":
				var hide_player_for_tow: bool = not _tow.is_empty() and bool(_tow.get("loaded", false)) and bool(_tow.get("driving_it", false))
				if player and not hide_player_for_tow: player.draw_at_world(ci)
				if race_session.is_running() and race_session.is_track and race_session.me.size.x == RaceView.CAR_W: race_view.draw_number(ci, player.world_pos, float(GameState.s.get("vehicleAngle", 0.0)), TrackDay.MY_NUMBER, Color("#36f5ff"))
			"tow_truck":
				_draw_tow_truck(ci)
			"race_car": race_view.draw_car(ci, item["car"], true)
			"race_sign": race_view.draw_sign(ci, item["sign"])
			"race_barrier": race_view.draw_barrier(ci, item["barrier"])
			"race_flag": race_view.draw_flag(ci, item["pos"], _anim_clock)
			"race_tree": race_view.draw_tree(ci, item["pos"])
			"race_organizer": race_view.draw_organizer(ci, item["pos"], _anim_clock)
			"lamp":
				var tex: Texture2D = Catalog.get_sprite(str(scene_def.get("lampArt", "prop_lamp")))
				if tex and _ground_art:
					ci.draw_texture_rect(tex, Rect2(item["x"] + 5, item["ly"] - 68, 48, 100), false)
				elif tex: ci.draw_texture_rect(tex, Rect2(item["x"] + 2, item["ly"] - 26, 28, 56), false)
			"scrap":
				var sx: float = item["x"]; var sy: float = item["sy"]
				var new_art: bool = _ground_art != null
				ci.draw_circle(Vector2(sx + 16, sy + 16), 14.0, Color(0.95, 0.78, 0.25, 0.35))
				var stex: Texture2D = Catalog.get_sprite("z_salvage" if new_art else "prop_scrap_pile")
				if stex: ci.draw_texture_rect(stex, Rect2(sx - 10, sy - 14, 52, 48) if new_art else Rect2(sx - 4, sy - 6, 40, 40), false)
				UiKit.draw_text(ci, Vector2(sx - 10, sy), Loc.f("%%%d", [int(item["cond"])]), 16, Color("#ffe066"), HORIZONTAL_ALIGNMENT_CENTER, 52, Color("#23150e"))
			"used_lot_car":
				var u: Dictionary = item["u"]; var ux: float = item["x"]; var uy: float = item["uy"]
				var utex: Texture2D = PixelArt.paint(PixelArt.get_vehicle_sprite_name(str(u["category"]), str(u["modelId"]), -1), str(u.get("color", "")))
				if utex:
					var cw: float = 80.0; var ch: float = 48.0
					ci.draw_texture_rect(utex, Rect2(ux, uy, cw, ch), false)
					ci.draw_rect(Rect2(ux + 34, uy + 8, 16, 8), Color("#fff5a8"))
					ci.draw_rect(Rect2(ux + 36, uy + 10, 12, 4), Color("#a82424"))
			"vehicle":
				var v: Dictionary = item["v"]; var vx: float = item["x"]; var vy: float = item["vy"]
				if not _tow.is_empty() and bool(_tow.get("loaded", false)) and str(_tow.get("uid", "")) == str(v.get("uid", "")):
					continue
				var tex: Texture2D = PixelArt.vehicle_tex(v)
				if tex:
					var is_scoot: bool = str(v["category"]) == "scooter"
					var vw: float = 80.0
					var vh: float = 48.0
					var tmods: Dictionary = v.get("tunerMods", {})
					ci.draw_set_transform(Vector2(vx, vy), 0.0, Vector2.ONE)
					ci.draw_texture_rect(tex, Rect2(-vw * 0.5, -vh * 0.5, vw, vh), false)
					PixelArt.draw_body_mods(ci, v, Vector2.ZERO, vw, vh, false)
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"traffic":
				var car: Dictionary = item["car"]
				var spr_name: String = str(car.get("sprite", "v_taxi"))
				var tex: Texture2D = PixelArt.paint(spr_name, str(car.get("color", "")))
				if tex:
					var cw: float = 80.0; var ch: float = 48.0
					ci.draw_set_transform(Vector2(float(car["x"]), float(car["y"])), float(car["angle"]), Vector2.ONE)
					ci.draw_texture_rect(tex, Rect2(-cw * 0.5, -ch * 0.5, cw, ch), false)
					ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"npc":
				var npc: Dictionary = item["npc"]; var nx: float = item["x"]; var ny: float = item["ny"]; var rt: Dictionary = item["rt"]
				PersonArt.draw(ci, PersonArt.look_of(npc), Vector2(nx, ny + 4), str(rt["dir"]), int(rt["phase"]) if bool(rt["moving"]) else int(_anim_clock * 1.4 + nx * 0.02), bool(rt["moving"]))
				if story_cast.is_empty() or story_speaker == str(npc["id"]): UiKit.draw_text(ci, Vector2(nx - 90, ny - 56), Loc.t(npc["name"]), 16, Color("#fff3c4"), HORIZONTAL_ALIGNMENT_CENTER, 180, Color("#23150e"))
				if story_cast.is_empty() and not Story.for_npc(str(npc["id"]), sid).is_empty():
					ci.draw_circle(Vector2(nx, ny - 82), 9.0, Color("#f0be3c"))
					UiKit.draw_text(ci, Vector2(nx - 4, ny - 76), "!", 16, Color("#2b1912"), HORIZONTAL_ALIGNMENT_CENTER, 8)
			"apprentice":
				var ap: Dictionary = item["app"]; var ax: float = item["x"]; var ay: float = item["ay"]; var art: Dictionary = item["rt"]
				var is_moving: bool = bool(art.get("moving", false))
				var busy: bool = not GameState.s.get("shopQueue", []).is_empty() and str(art.get("state", "")) == "working"
				var anim_f: int = int(art.get("phase", 0.0)) if is_moving else int(_anim_clock * (4.0 if busy else 1.4))
				PersonArt.draw(ci, PersonArt.look_of(ap), Vector2(ax, ay + 4), str(art.get("dir", "s")), anim_f, is_moving or busy)
				UiKit.draw_text(ci, Vector2(ax - 90, ay - 56), Loc.t(ap["name"]), 16, Color("#a8eb8a"), HORIZONTAL_ALIGNMENT_CENTER, 180, Color("#23150e"))
				if bool(ap.get("teaReady", false)):
					var bob: float = roundf(sin(_anim_clock * 5.0) * 2.0)
					ci.draw_rect(Rect2(ax - 20, ay - 84 + bob, 40, 18), Color("#23150e"))
					ci.draw_rect(Rect2(ax - 18, ay - 82 + bob, 36, 14), Color("#f2b83a"))
					UiKit.draw_text(ci, Vector2(ax - 20, ay - 70 + bob), Loc.t("ÇAY!"), 16, Color("#23150e"), HORIZONTAL_ALIGNMENT_CENTER, 40)
			"fan":
				var beat: float = sin(_anim_clock * (9.0 if race_session.is_running() else 4.5) + float(item["n"]) * 1.7)
				var hop: float = roundf(maxf(0.0, beat) * (5.0 if race_session.is_running() else 2.0)) if int(item["n"]) % 3 != 0 else 0.0
				ci.draw_rect(Rect2(item["at"] + Vector2(-11, -1), Vector2(22, 5)), Color(0.14, 0.06, 0.04, 0.28))
				PersonArt.draw(ci, PersonArt.passerby(item["n"]), item["at"] + Vector2(0, 2.0 - hop), item["dir"])
				if item.get("lantern", false):
					var lp: Vector2 = (item["at"] + Vector2(14, -20.0 - hop)).round()
					_glow(ci, lp + Vector2(0, 4), Vector2(54, 44), Color(1.0, 0.70, 0.30, 0.42))
					var ltex: Texture2D = FxArt.frame("prop_fest_lantern", int(_anim_clock * 5.0 + float(item["n"])))
					if ltex:
						var lsz := ltex.get_size() * 2.0
						ci.draw_texture_rect(ltex, Rect2((lp - Vector2(lsz.x * 0.5, lsz.y * 0.5)).round(), lsz), false)
					else:
						ci.draw_rect(Rect2(lp + Vector2(-5, -4), Vector2(10, 14)), Color("#23150e")); ci.draw_rect(Rect2(lp + Vector2(-3, -2), Vector2(6, 10)), Color("#ffd98a")); ci.draw_rect(Rect2(lp + Vector2(-1, 0), Vector2(2, 6)), Color("#fff6d8"))
			"ped":
				var ped: Dictionary = item["ped"]
				PersonArt.draw(ci, ped["look"], Vector2(float(ped["x"]), float(ped["y"]) + 4), str(ped["dir"]), int(ped["walkPhase"]), not ped.has("dog") or float(ped["dog"]["sit"]) <= 0.0)
				if float(ped.get("panic", 0.0)) > 0.0:
					var px_p: float = float(ped["x"]); var py_p: float = float(ped["y"]) - 52.0 - roundf(absf(sin(_anim_clock * 14.0)) * 4.0)
					ci.draw_rect(Rect2(px_p - 9, py_p - 12, 18, 16), Color("#23150e"))
					ci.draw_rect(Rect2(px_p - 7, py_p - 10, 14, 12), Color("#e0463a"))
					UiKit.draw_text(ci, Vector2(px_p - 9, py_p), "!", 16, Color("#fff3d6"), HORIZONTAL_ALIGNMENT_CENTER, 18)
			"leash":
				var ped: Dictionary = item["ped"]; var dog: Dictionary = ped["dog"]; var side: float = 1.0 if str(dog["dir"]) == "right" else -1.0
				PetArt.draw(ci, dog)
				PetArt.draw_leash(ci, Vector2(float(ped["x"]) + 9.0 * side, float(ped["y"]) - 17.0), Vector2(float(dog["x"]) + (8.0 if float(dog["sit"]) > 0.0 else 11.0) * side, float(dog["y"]) - 17.0))
			"pet":
				PetArt.draw(ci, item["pet"])

## Kapı okları, parçacıklar, böcekler, mevsim yaprakları, yağmur, yerleştirme görüntüsü ve yazılar.
func _draw_top() -> void:
	if scene_def.is_empty() or GameState.s.is_empty(): return
	var ci: CanvasItem = _top_layer; var season: String = _look_season(); var night: bool = GameState.is_night()
	var is_ext: bool = bool(scene_def.get("isExterior", false))
	if is_ext:
		var ppos := player.world_pos
		for pt in scene_def.get("portals", []):
			var dx: float = (float(pt["x"]) + float(pt["w"]) * 0.5) * T; var dy: float = (float(pt["y"]) + float(pt["h"]) * 0.5) * T
			if bool(pt.get("autoTrigger", false)):
				if not race_session.is_running() and ppos.distance_to(Vector2(dx, dy)) < 460.0:
					var lbl_p: String = Loc.t(str(pt.get("label", "")))
					var tw_p: float = PixelFont.width(lbl_p) * 2.0 + 22.0
					var sx_p: float = clampf(dx - tw_p * 0.5, 16.0, float(scene_def.get("width", 40)) * T - tw_p - 16.0)
					var sy_p: float = clampf(dy - 54.0, 14.0, float(scene_def.get("height", 30)) * T - 36.0)
					ci.draw_rect(Rect2(sx_p, sy_p, tw_p, 24.0), Color("#23150e"))
					ci.draw_rect(Rect2(sx_p + 2.0, sy_p + 2.0, tw_p - 4.0, 20.0), Color("#4a2b1a"))
					ci.draw_rect(Rect2(sx_p + 2.0, sy_p + 2.0, tw_p - 4.0, 2.0), Color("#f2b83a"))
					UiKit.draw_text(ci, Vector2(sx_p, sy_p + 18.0), lbl_p, 16, Color("#fff3d6"), HORIZONTAL_ALIGNMENT_CENTER, tw_p, Color("#23150e"))
				continue
			var d_y: float = float(pt["y"]) * T
			if ppos.distance_to(Vector2(dx, d_y)) < 145.0:
				var tip := Vector2(dx, d_y - 6.0 + sin(_anim_clock * 6.5) * 4.5)
				ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 10), tip + Vector2(-10, -2), tip + Vector2(-4, -2), tip + Vector2(-4, -12), tip + Vector2(4, -12), tip + Vector2(4, -2), tip + Vector2(10, -2)]), Color("#2b1912"))
				ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 7), tip + Vector2(-7, -3), tip + Vector2(-2, -3), tip + Vector2(-2, -10), tip + Vector2(2, -10), tip + Vector2(2, -3), tip + Vector2(7, -3)]), Color("#ffe066"))

	if _race_visible and not race_session.is_running() and not race_view.is_transit_only() and race_view.path() != null:
		var sp: Vector2 = race_view.start_pos()
		UiKit.draw_text(ci, sp + Vector2(-150, -78), Loc.t("GECE YARIŞI"), 16, Color("#36f5ff"), HORIZONTAL_ALIGNMENT_CENTER, 300, Color("#23150e"))

	for p in world_particles:
		var a: float = clampf(float(p["life"]) / float(p["maxLife"]), 0.0, 1.0)
		var col: Color = p["color"]
		if p.has("fx"):
			var fid: String = str(p["fx"])
			var ftex: Texture2D = FxArt.frame(fid, int(_anim_clock * 10.0 + float(p.get("phase", 0.0)))) if bool(p.get("loop", false)) else FxArt.frame_at(fid, 1.0 - a)
			if ftex:
				col.a *= minf(1.0, a * 2.4)
				var s: float = float(p["size"])
				ci.draw_texture_rect(ftex, Rect2(roundf(float(p["x"]) - s * 0.5), roundf(float(p["y"]) - s * 0.5), s, s), false, col)
				continue
		col.a *= a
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
		mirror.draw_rain(ci, player.world_pos)

	if arrange_mode:
		room.draw_arrange(ci, selected_arrange_id, selected_arrange_rot, arrange_point(), player.world_pos)
		if Binds.pad: ci.draw_texture_rect(UiKit.icon_tex("hand"), Rect2(arrange_cursor.round() - Vector2(8, 6), Vector2(32, 32)), false)

	_draw_cargo_anims(ci)
	for pop in Juice.popups:
		var a: float = clampf(float(pop["life"]) / 0.35, 0.0, 1.0)
		var col: Color = pop["color"]; col.a = a
		UiKit.draw_text(ci, Vector2(float(pop["x"]) - 150, float(pop["y"])), Loc.t(pop["text"]), 24 if float(pop["scale"]) > 1.4 else 16, col, HORIZONTAL_ALIGNMENT_CENTER, 300, Color(0.14, 0.08, 0.05, col.a))

func _draw_tow_truck(ci: CanvasItem) -> void:
	if _tow.is_empty(): return
	var tp: Vector2 = _tow["truck_pos"]
	var tang: float = float(_tow["truck_ang"])
	var ttex: Texture2D = FxArt.frame("prop_tow_truck", int(_anim_clock * 7.0))
	# Ground shadow under flatbed tow truck
	ci.draw_set_transform(tp + Vector2(0, 6), tang, Vector2.ONE)
	ci.draw_rect(Rect2(-74, -26, 148, 52), Color(0.08, 0.05, 0.04, 0.30))
	if ttex:
		var tsz := ttex.get_size() * 2.0
		ci.draw_set_transform(tp, tang, Vector2.ONE)
		ci.draw_texture_rect(ttex, Rect2(-tsz * 0.5, tsz), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Draw the rescued vehicle winching up onto / riding on the flatbed deck
	if bool(_tow.get("loaded", false)):
		var rv: Dictionary = _tow["veh"]
		var rtex: Texture2D = PixelArt.vehicle_tex(rv)
		if rtex:
			var cp: Vector2 = _tow["car_pos"]
			var cang: float = float(_tow["car_ang"])
			var cs: float = float(_tow["car_scale"])
			var cw: float = 80.0 * cs
			var ch: float = 48.0 * cs
			ci.draw_set_transform(cp, cang, Vector2.ONE)
			ci.draw_texture_rect(rtex, Rect2(-cw * 0.5, -ch * 0.5, cw, ch), false)
			PixelArt.draw_body_mods(ci, rv, Vector2.ZERO, cw, ch, false)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
