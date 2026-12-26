extends Node2D
class_name PlayerController
## Stardew Valley 3/4 Top-Down Controller + 2D Arcade-Tuner Drift Physics
## Supports 8-direction walking, SHIFT sprint, drift skidmarks, NOS flames, custom paint & layered vinyls!

const BASE_WALK_SPEED: float = 152.0

signal skidmark_emitted(from_pos: Vector2, to_pos: Vector2, alpha: float)
signal drift_smoke_emitted(pos: Vector2, is_nos: bool)

var world_pos: Vector2 = Vector2(352.0, 352.0)
var walk_anim: float = 0.0
var idle_anim: float = 0.0
var is_moving: bool = false
var is_sprinting: bool = false
var is_braking: bool = false
var input_blocked: bool = false
var nos_active: bool = false
var is_drifting: bool = false
var current_speed_kmh: int = 0
var drift_score_chain: float = 0.0
var touch_vector: Vector2 = Vector2.ZERO

var _look_offset: Vector2 = Vector2.ZERO
var _vel: Vector2 = Vector2.ZERO
var _prev_rear_l: Vector2 = Vector2.ZERO
var _prev_rear_r: Vector2 = Vector2.ZERO
var _has_prev_tires: bool = false
var _smoke_timer: float = 0.0

@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	z_index = 0
	visible = true

func set_world_pos(wpos: Vector2) -> void:
	world_pos = wpos
	global_position = wpos

func set_camera_limits(cols: int, rows: int) -> void:
	if not camera:
		return
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = maxi(cols * 32, 640)
	camera.limit_bottom = maxi(rows * 32, 360)

func _physics_process(delta: float) -> void:
	if input_blocked or GameState.s.is_empty():
		is_moving = false
		is_drifting = false
		return

	var scene: Dictionary = Catalog.get_scene(str(GameState.s["currentScene"]))
	var active_veh: Dictionary = GameState.get_active_vehicle()
	var vel := Vector2.ZERO

	if active_veh.is_empty():
		vel = _update_walking(delta, scene)
		current_speed_kmh = 0
		is_drifting = false
		_has_prev_tires = false
		_vel = Vector2.ZERO
	else:
		vel = _update_driving(delta, scene, active_veh)

	GameState.s["playerX"] = world_pos.x
	GameState.s["playerY"] = world_pos.y
	global_position = world_pos

	if camera:
		var desired_look := Vector2(clampf(vel.x * 0.24, -84.0, 84.0), clampf(vel.y * 0.24, -60.0, 60.0))
		_look_offset = _look_offset.lerp(desired_look, 1.0 - exp(-4.8 * delta))
		camera.offset = _look_offset + Juice.get_shake_offset()

		var speed_ratio: float = clampf(vel.length() / 420.0, 0.0, 1.0)
		var is_ext: bool = bool(scene.get("isExterior", false))
		var base_zoom: float = 1.50 if is_ext else 1.62
		var target_zoom: float = lerpf(base_zoom, 1.12, speed_ratio) if not active_veh.is_empty() else base_zoom
		var cz: float = lerpf(camera.zoom.x, target_zoom, 1.0 - exp(-3.5 * delta))
		camera.zoom = Vector2(cz, cz)

func _update_walking(delta: float, scene: Dictionary) -> Vector2:
	nos_active = false
	is_braking = false
	idle_anim += delta * 1.4
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_vector.length() > 0.1:
		dir = touch_vector
	is_moving = dir.length() > 0.05
	if not is_moving:
		is_sprinting = false
		walk_anim = 0.0
		return Vector2.ZERO

	GameState.s["playerDir"] = PixelArt.dir8_from_vec(dir)
	is_sprinting = Input.is_action_pressed("nitro") or Input.is_key_pressed(KEY_SHIFT)
	walk_anim += delta * (18.0 if is_sprinting else 12.0)
	if is_sprinting:
		_smoke_timer -= delta
		if _smoke_timer <= 0.0:
			_smoke_timer = 0.14
			drift_smoke_emitted.emit(world_pos, false)

	var app: Dictionary = GameState.s.get("appearance", {})
	var spd: float = (BASE_WALK_SPEED + float(app.get("walkSpeedBonus", 0))) * (1.58 if is_sprinting else 1.0)
	var vel: Vector2 = dir.normalized() * spd
	var step: Vector2 = vel * delta

	var nx: float = world_pos.x + step.x
	var stage_walk := get_parent()
	var hit_x := Catalog.is_point_solid(scene, nx, world_pos.y, 9.0)
	if not hit_x and stage_walk and stage_walk.has_method("check_vehicle_collision"):
		hit_x = bool(stage_walk.call("check_vehicle_collision", Vector2(nx, world_pos.y), 10.0, true)["hit"])
	if not hit_x:
		world_pos.x = nx
	var ny: float = world_pos.y + step.y
	var hit_y := Catalog.is_point_solid(scene, world_pos.x, ny, 9.0)
	if not hit_y and stage_walk and stage_walk.has_method("check_vehicle_collision"):
		hit_y = bool(stage_walk.call("check_vehicle_collision", Vector2(world_pos.x, ny), 10.0, true)["hit"])
	if not hit_y:
		world_pos.y = ny
	return vel

func _update_driving(delta: float, scene: Dictionary, v: Dictionary) -> Vector2:
	var throttle := Input.get_axis("move_down", "move_up")
	var steer := Input.get_axis("move_left", "move_right")
	if touch_vector.length() > 0.1:
		throttle = -touch_vector.y
		steer = touch_vector.x

	var handbrake: bool = Input.is_key_pressed(KEY_SPACE)

	var max_spd: float = float(v.get("maxSpeed", 240.0))
	var accel: float = float(v.get("accel", 320.0))
	var handling: float = float(v.get("handling", 3.8))
	var fuel: float = float(v.get("fuel", 0.0))
	var cond: float = float(v.get("condition", 100.0))

	var dyno: Dictionary = v.get("engineTuning", {})
	if not dyno.is_empty():
		var boost: float = float(dyno.get("boostPsi", 0.0))
		var gear: float = float(dyno.get("gearRatio", 1.0))
		var ecu: float = float(dyno.get("ecuMap", 1.0))
		max_spd *= (1.0 + boost * 0.012 + (ecu - 1.0) * 0.25) / clampf(gear, 0.82, 1.22)
		accel *= (1.0 + boost * 0.018 + (ecu - 1.0) * 0.35) * clampf(gear, 0.82, 1.22)

	if cond < 40.0: max_spd *= 0.72
	if fuel <= 0.05: max_spd = 52.0

	var tmods: Dictionary = v.get("tunerMods", {})
	var has_nos: bool = bool(tmods.get("nos", false))
	nos_active = Input.is_action_pressed("nitro") and throttle > 0.0 and fuel > 0.2 and (has_nos or v.get("category", "") in ["tuner", "sport"])
	if nos_active:
		max_spd *= 1.38
		accel *= 1.65

	var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
	var fwd := Vector2.RIGHT.rotated(ang)
	var right := Vector2(-fwd.y, fwd.x)

	var fwd_spd: float = _vel.dot(fwd)
	var lat_spd: float = _vel.dot(right)

	if _vel.length() > 12.0:
		var dir_sign := 1.0 if fwd_spd >= -5.0 else -1.0
		var steer_mult := 1.48 if handbrake else 1.0
		ang += steer * handling * steer_mult * delta * dir_sign
		fwd = Vector2.RIGHT.rotated(ang)
		right = Vector2(-fwd.y, fwd.x)
		fwd_spd = _vel.dot(fwd)
		lat_spd = _vel.dot(right)

	is_braking = handbrake or (throttle < -0.1 and fwd_spd > 20.0)
	if handbrake:
		fwd_spd = move_toward(fwd_spd, 0.0, accel * 0.55 * delta)
	elif absf(throttle) > 0.05:
		fwd_spd = clampf(fwd_spd + throttle * accel * delta, -max_spd * 0.42, max_spd)
	else:
		fwd_spd = move_toward(fwd_spd, 0.0, accel * 0.75 * delta)

	var grip: float = 2.6 if handbrake else (5.0 if absf(steer) > 0.5 and absf(fwd_spd) > 190.0 else 10.5)
	lat_spd = move_toward(lat_spd, 0.0, absf(lat_spd) * minf(1.0, grip * delta))

	_vel = fwd * fwd_spd + right * lat_spd
	if _vel.length() > max_spd * 1.12:
		_vel = _vel.normalized() * (max_spd * 1.12)

	is_drifting = (absf(lat_spd) > 38.0 or (handbrake and _vel.length() > 95.0))
	if is_drifting:
		drift_score_chain += absf(lat_spd) * delta * 0.85
		var rear_l := world_pos + (-fwd * 20.0) + (-right * 11.0)
		var rear_r := world_pos + (-fwd * 20.0) + (right * 11.0)
		if _has_prev_tires:
			var a := clampf(absf(lat_spd) / 140.0, 0.25, 0.65)
			skidmark_emitted.emit(_prev_rear_l, rear_l, a)
			skidmark_emitted.emit(_prev_rear_r, rear_r, a)
		_prev_rear_l = rear_l
		_prev_rear_r = rear_r
		_has_prev_tires = true
		_smoke_timer -= delta
		if _smoke_timer <= 0.0:
			_smoke_timer = 0.05
			drift_smoke_emitted.emit(rear_l, false)
			drift_smoke_emitted.emit(rear_r, false)
	else:
		_has_prev_tires = false
		drift_score_chain = maxf(0.0, drift_score_chain - delta * 60.0)

	var dist: float = _vel.length() * delta
	if dist > 0.2:
		var model: Dictionary = Catalog.CAR_MODEL_MAP.get(v.get("modelId", "scooter_50"), {})
		var burn: float = float(model.get("fuelBurn", 0.7))
		v["fuel"] = maxf(0.0, fuel - (dist / 100.0) * burn * (0.28 if nos_active else 0.16))

	var nx: float = world_pos.x + _vel.x * delta
	var ny: float = world_pos.y + _vel.y * delta
	var collided := false
	var stage := get_parent()
	if not Catalog.is_point_solid(scene, nx, world_pos.y, 14.0):
		world_pos.x = nx
	else:
		_vel.x *= -0.25
		collided = true
	if not Catalog.is_point_solid(scene, world_pos.x, ny, 14.0):
		world_pos.y = ny
	else:
		_vel.y *= -0.25
		collided = true

	# Solid vehicle-to-vehicle collision against traffic cars, parked cars, used lot & race cars!
	if stage and stage.has_method("check_vehicle_collision"):
		var veh_rad: float = 14.0 if str(v.get("category", "")) == "scooter" else 22.0
		var vcol: Dictionary = stage.call("check_vehicle_collision", world_pos, veh_rad, false)
		if bool(vcol.get("hit", false)):
			var push: Vector2 = vcol.get("push", Vector2.ZERO)
			var normal: Vector2 = vcol.get("normal", Vector2.RIGHT)
			var pushed_pos: Vector2 = world_pos + push
			if not Catalog.is_point_solid(scene, pushed_pos.x, pushed_pos.y, 12.0):
				world_pos = pushed_pos
			var vn: float = _vel.dot(normal)
			if vn < 0.0:
				_vel -= normal * vn * 1.45
			_vel *= 0.62
			collided = true

	if collided and _vel.length() > 35.0:
		v["condition"] = maxf(10.0, float(v.get("condition", 80.0)) - 2.0)
		RetroAudio.crash()
		Juice.feedback("medium")
		Juice.spawn_popup(world_pos.x, world_pos.y - 24.0, "HASAR!", Color("#ff6b6b"), 1.0)

	GameState.s["vehicleSpeed"] = fwd_spd
	GameState.s["vehicleAngle"] = ang
	current_speed_kmh = int(round(_vel.length() * 0.52))
	is_moving = _vel.length() > 5.0
	return _vel

func _draw() -> void:
	pass

func draw_at_world(ci: CanvasItem) -> void:
	if GameState.s.is_empty(): return
	var ppos := world_pos
	var v: Dictionary = GameState.get_active_vehicle()
	if not v.is_empty():
		var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
		var tmods: Dictionary = v.get("tunerMods", {})
		ci.draw_set_transform(ppos, ang, Vector2.ONE)
		if nos_active:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-30, -5), Vector2(-56 - randf() * 16.0, 0), Vector2(-30, 5)]), Color("#36f5ff"))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-30, -2), Vector2(-42, 0), Vector2(-30, 2)]), Color("#ffffff"))
		var sname: String = PixelArt.get_vehicle_sprite_name(str(v["category"]), str(v["modelId"]), int(v.get("heritageStage", -1)))
		var tex: Texture2D = Catalog.get_sprite(sname)
		var is_scoot: bool = str(v["category"]) == "scooter"
		var is_big: bool = str(v["category"]) in ["suv", "commercial"]
		var w: float = 46.0 if is_scoot else (74.0 if is_big else 68.0)
		var h: float = 28.0 if is_scoot else (44.0 if is_big else 40.0)
		var tint: Color = Color.WHITE
		if tmods.has("paintColor") and str(tmods["paintColor"]) != "":
			tint = Color.WHITE.lerp(Color(str(tmods["paintColor"])), 0.60)
		elif str(v.get("color", "")) != "" and v["category"] != "tuner" and not bool(v.get("isHeritage", false)):
			tint = Color.WHITE.lerp(Color(str(v["color"])), 0.44)
		if tex:
			ci.draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false, tint)
		# Custom Layered Vinyls drawn directly onto the live car!
		var vlayers: Array = tmods.get("vinylLayers", [])
		if not vlayers.is_empty():
			VinylStudioWidget.draw_vinyl_layers(ci, vlayers, w, h)
		if bool(tmods.get("carbonHood", false)):
			ci.draw_rect(Rect2(6, -h * 0.30, 16, h * 0.60), Color(0.12, 0.14, 0.18, 0.85))
		if tmods.has("stripeColor") and tmods["stripeColor"] != null and str(tmods["stripeColor"]) != "":
			ci.draw_rect(Rect2(-w * 0.42, -3, w * 0.84, 2), Color(str(tmods["stripeColor"])))
			ci.draw_rect(Rect2(-w * 0.42, 1, w * 0.84, 2), Color(str(tmods["stripeColor"])))
		if str(tmods.get("wing", "none")) == "gt_wing":
			ci.draw_rect(Rect2(-w * 0.48, -h * 0.44, 5, h * 0.88), Color("#181a20"))
		elif str(tmods.get("wing", "none")) == "lip":
			ci.draw_rect(Rect2(-w * 0.46, -h * 0.36, 3, h * 0.72), Color("#222630"))
		if is_braking:
			ci.draw_rect(Rect2(-w * 0.50, -h * 0.34, 4, 7), Color("#ff2424"))
			ci.draw_rect(Rect2(-w * 0.50, h * 0.34 - 7, 4, 7), Color("#ff2424"))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	var app: Dictionary = GameState.s.get("appearance", {})
	var tex: Texture2D = PixelArt.get_character_texture({
		"shirt": app.get("shirtColor", "#2c6da8"), "pants": app.get("pantsColor", "#1f2d3d"),
		"shoe": app.get("shoeColor", "#693d22"), "hat": app.get("hatStyle", "cap_red"),
		"hair_style": app.get("hairStyle", "short"), "hair": app.get("hairColor", "#2e2017"),
		"beard": app.get("beardStyle", "none"), "dir": GameState.s.get("playerDir", "s"),
		"frame": int(walk_anim) % 8, "idle_frame": int(idle_anim) % 4, "moving": is_moving, "is_player": true
	})
	ci.draw_texture_rect(tex, Rect2(ppos.x - 16, ppos.y - 34, 32, 41), false)
