extends Node2D
class_name PlayerController
## Stardew Valley 3/4 Top-Down Controller + 2D Arcade-Tuner Drift Physics
## Supports 8-direction walking, SHIFT sprint, drift skidmarks, NOS flames, custom paint & layered vinyls!

const BASE_WALK_SPEED: float = 152.0
const NITRO_SPEED: float = 1.22
const NITRO_ACCEL: float = 1.45
const NITRO_DRAIN: float = 0.42   ## Dolu depo ~2,4 sn yeter
const NITRO_REFILL: float = 0.075 ## ~13 sn'de dolar
const RACE_FUEL_MULT: float = 0.15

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

# Yarış oturumunun yönettiği durumlar
var velocity: Vector2 = Vector2.ZERO
var throttle_input: float = 0.0
var drive_locked: bool = false     ## Geri sayım: gaz okunur ama araç gitmez
var auto_brake: bool = false       ## Bitişten sonra araç kendi durur
var surface_mult: float = 1.0      ## Yol dışında hız tavanı düşer
var speed_cap: float = INF         ## Pit yolundaki hız sınırı
var grip_mult: float = 1.0         ## Lastik, yağmur ve toprak zeminin yol tutuşa etkisi
var loose: float = 0.0              ## 1 = toprak zemin
var on_rails: bool = false         ## Drag: hızı ve yeri DragRun verir
var free_fuel: bool = false        ## Pit stoplu yarışta yakıtı takım taşır, depodan gitmez
var last_impact: float = 0.0
var nitro_level: float = 1.0
var slip: float = 0.0              ## Yana kayma hızı
var hit_count: int = 0             ## Hasar yazan çarpmalar

var gearbox := Gearbox.new()
var _gear_uid: String = ""
var _flame: float = 0.0             ## Vites geçişinde ve turbo blow-off'ta egzozdan çıkan alev
var _flame_max: float = 0.22
var _drift_rest: float = 0.0
var _was_nos: bool = false

var _look_offset: Vector2 = Vector2.ZERO
var _wheelspin: float = 0.0
var _impact_cooldown: float = 0.0
var _prev_rear_l: Vector2 = Vector2.ZERO
var _prev_rear_r: Vector2 = Vector2.ZERO
var _has_prev_tires: bool = false
var _smoke_timer: float = 0.0
var _horn_was_down: bool = false
var _last_steer: float = 0.0
var _steer_cur: float = 0.0
var _turbo_boost: float = 0.0
var _prev_throttle: float = 0.0
var _bov_cd: float = 0.0
var _backfire_cd: float = 0.0
var _high_rpm_hold: float = 0.0
var _low_fuel_warned_uid: String = ""
var _empty_fuel_warned_uid: String = ""
var _empty_gas_cd: float = 0.0
var _puddle_yaw_side: float = 1.0
var _puddle_splash_cd: float = 0.0

const ROOM_ZOOM := 1.62
@onready var camera: Camera2D = $Camera2D
var scene_lift: float = 0.0   ## hikaye sahnesinde kamera bu kadar aşağı bakar
var _lift: float = 0.0
var _limit_bottom: int = 10000000

func _ready() -> void:
	z_index = 0
	visible = true

func set_world_pos(wpos: Vector2) -> void:
	world_pos = wpos
	global_position = wpos

func enter_grid(pos: Vector2, ang: float) -> void:
	set_world_pos(pos)
	velocity = Vector2.ZERO
	GameState.s["vehicleAngle"] = ang
	GameState.s["vehicleSpeed"] = 0.0
	current_speed_kmh = 0
	gearbox.reset(gearbox.single)
	drive_locked = true
	auto_brake = false
	surface_mult = 1.0
	nitro_level = 1.0
	_wheelspin = 0.0
	_steer_cur = 0.0
	_has_prev_tires = false

func leave_race() -> void:
	drive_locked = false
	speed_cap = INF
	grip_mult = 1.0
	free_fuel = false
	loose = 0.0
	on_rails = false
	auto_brake = false
	surface_mult = 1.0

func spin_wheels(sec: float) -> void:
	_wheelspin = sec

func boost_launch(speed: float) -> void:
	velocity += Vector2.RIGHT.rotated(float(GameState.s.get("vehicleAngle", 0.0))) * speed

## Çarpma hasarı şiddete göre değişir; tek bir temas her karede hasar yazmaz.
func take_impact(strength: float) -> void:
	if strength < 45.0 or _impact_cooldown > 0.0: return
	_impact_cooldown = 0.4
	hit_count += 1
	last_impact = strength
	var v: Dictionary = GameState.get_active_vehicle()
	if v.is_empty(): return
	if bool(v.get("isTestDrive", false)):
		RetroAudio.crash()
		Juice.feedback("small")
		return
	if not v.has("guest") and UiPrefs.damage_affects_condition:
		v["condition"] = maxf(10.0, float(v.get("condition", 80.0)) - clampf(strength * 0.016, 0.8, 4.5))
		GameState.state_changed.emit()
	RetroAudio.crash()
	Juice.feedback("medium" if strength > 130.0 else "small")
	if strength > 130.0:
		Juice.spawn_popup(world_pos.x, world_pos.y - 24.0, "HASAR!", Color("#ff6b6b"), 1.0)

func set_camera_limits(cols: int, rows: int, room: bool = false) -> void:
	if not camera:
		return
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = maxi(cols * 32, 640)
	camera.limit_bottom = maxi(rows * 32, 360)
	_limit_bottom = camera.limit_bottom
	if not room: return
	# Oda ekrana sığıyorsa ortalanır, sığmıyorsa duvar payıyla birlikte kaydırılır.
	camera.zoom = Vector2(ROOM_ZOOM, ROOM_ZOOM)
	var view: Vector2 = get_viewport_rect().size / ROOM_ZOOM
	var gx: int = maxi(32, ceili((view.x - cols * 32.0) * 0.5)); var gy: int = maxi(32, ceili((view.y - rows * 32.0) * 0.5))
	var low: int = mini(gy - 14, 34) if cols * 32.0 > view.x * 0.7 else 0   # geniş oda biraz aşağı iner, üst köşedeki paneller duvarı örtmez
	camera.limit_left = -gx
	camera.limit_right = cols * 32 + gx
	camera.limit_top = -gy - low
	camera.limit_bottom = rows * 32 + gy - low
	_limit_bottom = camera.limit_bottom

func _lift_camera(delta: float) -> void:
	if not camera: return
	_lift = lerpf(_lift, scene_lift, 1.0 - exp(-5.0 * delta))
	if scene_lift == 0.0 and _lift < 0.5: _lift = 0.0
	camera.limit_bottom = _limit_bottom + int(_lift)
	camera.offset = _look_offset + Juice.get_shake_offset() + Vector2(0, _lift)

func _physics_process(delta: float) -> void:
	if input_blocked or GameState.s.is_empty():
		if _horn_was_down:
			_horn_was_down = false
			RetroAudio.stop_horn()
		is_moving = false
		is_drifting = false
		_lift_camera(delta)
		return

	var scene: Dictionary = Catalog.get_scene(str(GameState.s["currentScene"]))
	var active_veh: Dictionary = GameState.get_active_vehicle()
	var vel := Vector2.ZERO

	if active_veh.is_empty():
		if _horn_was_down:
			_horn_was_down = false
			RetroAudio.stop_horn()
		_turbo_boost = 0.0
		_prev_throttle = 0.0
		_steer_cur = 0.0
		vel = _update_walking(delta, scene)
		current_speed_kmh = 0
		is_drifting = false
		_gear_uid = ""
		_has_prev_tires = false
		velocity = Vector2.ZERO
	else:
		vel = _update_driving(delta, scene, active_veh)

	GameState.s["playerX"] = world_pos.x
	GameState.s["playerY"] = world_pos.y
	global_position = world_pos

	if camera:
		var desired_look := Vector2(clampf(vel.x * 0.24, -84.0, 84.0), clampf(vel.y * 0.24, -60.0, 60.0))
		_look_offset = _look_offset.lerp(desired_look, 1.0 - exp(-4.8 * delta))
		_lift_camera(delta)

		var speed_ratio: float = clampf(vel.length() / 420.0, 0.0, 1.0)
		var is_ext: bool = bool(scene.get("isExterior", false))
		var base_zoom: float = 1.50 if is_ext else ROOM_ZOOM
		var target_zoom: float = lerpf(base_zoom, 1.12, speed_ratio) - (0.06 if nos_active else 0.0) if not active_veh.is_empty() else base_zoom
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
	is_sprinting = Input.is_action_pressed("nitro")
	walk_anim += delta * (18.0 if is_sprinting else 12.0)
	var stage_walk := get_parent()
	if stage_walk and stage_walk.has_method("is_dirt_ground") and bool(stage_walk.call("is_dirt_ground", world_pos)):
		_smoke_timer -= delta
		if _smoke_timer <= 0.0:
			_smoke_timer = 0.13 if is_sprinting else 0.30
			drift_smoke_emitted.emit(world_pos, false)

	var app: Dictionary = GameState.s.get("appearance", {})
	var spd: float = (BASE_WALK_SPEED + float(app.get("walkSpeedBonus", 0))) * (1.58 if is_sprinting else 1.0)
	var vel: Vector2 = dir.normalized() * spd
	var step: Vector2 = vel * delta

	var nx: float = world_pos.x + step.x
	var hit_x := Catalog.is_point_solid(scene, nx, world_pos.y, 9.0)
	if not hit_x and stage_walk and stage_walk.has_method("check_vehicle_collision"):
		hit_x = _walks_into_car(stage_walk.call("check_vehicle_collision", Vector2(nx, world_pos.y), 10.0, true), Vector2(step.x, 0.0))
	if not hit_x:
		world_pos.x = nx
	var ny: float = world_pos.y + step.y
	var hit_y := Catalog.is_point_solid(scene, world_pos.x, ny, 9.0)
	if not hit_y and stage_walk and stage_walk.has_method("check_vehicle_collision"):
		hit_y = _walks_into_car(stage_walk.call("check_vehicle_collision", Vector2(world_pos.x, ny), 10.0, true), Vector2(0.0, step.y))
	if not hit_y:
		world_pos.y = ny
	return vel

## Aracın içinde kalan yaya dışarı yürüyebilsin: yalnızca araca doğru atılan adım engellenir.
func _walks_into_car(col: Dictionary, step: Vector2) -> bool:
	return bool(col["hit"]) and step.dot(col["normal"]) < 0.0

func _update_driving(delta: float, scene: Dictionary, v: Dictionary) -> Vector2:
	_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	_wheelspin = maxf(0.0, _wheelspin - delta)
	var throttle := Binds.throttle()
	var steer := Binds.steer()
	if touch_vector.length() > 0.1:
		throttle = -touch_vector.y
		steer = touch_vector.x
	_last_steer = lerpf(_last_steer, steer, minf(1.0, delta * 12.0))
	var horn_down: bool = Input.is_action_pressed("horn")
	if horn_down and not _horn_was_down:
		_horn_was_down = true
		var label_h: String = RetroAudio.start_horn(v)
		Juice.spawn_popup(world_pos.x, world_pos.y - 26.0, label_h, Color("#ffe066"), 0.95)
	elif not horn_down and _horn_was_down:
		_horn_was_down = false
		RetroAudio.stop_horn()
	var handbrake: bool = Input.is_action_pressed("handbrake")
	throttle_input = throttle
	var fuel: float = float(v.get("fuel", 0.0))
	var ang: float = float(GameState.s.get("vehicleAngle", 0.0))
	var racing: bool = Underground.is_racing()
	_flame = maxf(0.0, _flame - delta)
	if _gear_uid != str(v.get("uid", v.get("sprite", ""))):
		_gear_uid = str(v.get("uid", v.get("sprite", "")))
		gearbox.reset(str(v.get("category", "")) == "scooter" or (v.has("guest") and float(v["size"][0]) < 60.0))

	if on_rails:
		current_speed_kmh = CarPhysics.kmh(velocity.length(), Underground.session.drag.kind if Underground.session.drag != null else "")
		GameState.s["vehicleSpeed"] = velocity.length()
		is_moving = velocity.length() > 5.0
		is_braking = auto_brake; is_drifting = false; nos_active = Underground.session.me.nitro_on
		_feel_nitro(ang)
		return velocity
	if drive_locked:
		velocity = Vector2.ZERO
		nos_active = false
		is_braking = throttle < 0.3
		is_drifting = false
		is_moving = false
		current_speed_kmh = 0
		gearbox.rev(throttle, delta)
		RetroAudio.engine(gearbox.rpm, maxf(0.0, throttle))
		if throttle > 0.3: _emit_tire_smoke(delta, ang)
		return Vector2.ZERO
	if auto_brake:
		_steer_cur = 0.0
		steer = 0.0
		handbrake = false
		throttle = -1.0 if velocity.length() > 25.0 else 0.0

	var sens: float = clampf(UiPrefs.steer_sens, 0.30, 1.15)
	var sens_t: float = clampf((sens - 0.30) / 0.70, 0.0, 1.0)
	var ramp: float = lerpf(4.8, 26.0, sens_t * sens_t) if absf(steer) > 0.05 else 18.0
	_steer_cur = move_toward(_steer_cur, steer, ramp * delta)
	var steer_scale: float = lerpf(0.45, 1.0, sens_t) if sens <= 1.0 else lerpf(1.0, 1.15, (sens - 1.0) / 0.15)
	var eff_steer: float = clampf(_steer_cur, -1.0, 1.0) * steer_scale

	var stats: Dictionary = Underground.drive_stats(v)
	var max_spd: float = float(stats["maxSpeed"])
	var accel: float = float(stats["accel"])
	var cond: float = float(v.get("condition", 100.0))
	if UiPrefs.damage_affects_condition and cond < 60.0:
		var c_fac: float = lerpf(0.70, 1.0, clampf((cond - 10.0) / 50.0, 0.0, 1.0))
		max_spd *= c_fac
		accel *= lerpf(0.76, 1.0, clampf((cond - 10.0) / 50.0, 0.0, 1.0))
	elif cond < 40.0:
		max_spd *= 0.72
	if _wheelspin > 0.0:
		accel *= 0.35
		_emit_tire_smoke(delta, ang)

	nos_active = Input.is_action_pressed("nitro") and throttle > 0.0 and fuel > 0.2 and Underground.has_nitro(v) and nitro_level > (0.0 if nos_active else 0.08)
	if nos_active:
		nitro_level = maxf(0.0, nitro_level - NITRO_DRAIN * delta)
		max_spd *= NITRO_SPEED
		accel *= NITRO_ACCEL
	else:
		nitro_level = minf(1.0, nitro_level + NITRO_REFILL * delta)
	_empty_gas_cd = maxf(0.0, _empty_gas_cd - delta)
	var uid_cur: String = str(v.get("uid", ""))
	var mx_fuel: float = maxf(1.0, float(v.get("maxFuel", 50.0)))
	var is_unlimited: bool = free_fuel or bool(v.get("isTestDrive", false)) or v.has("guest")
	var out_of_fuel: bool = (not is_unlimited) and fuel <= 0.05
	if not is_unlimited:
		if fuel > mx_fuel * 0.22:
			if _low_fuel_warned_uid == uid_cur: _low_fuel_warned_uid = ""
			if _empty_fuel_warned_uid == uid_cur: _empty_fuel_warned_uid = ""
		elif fuel <= mx_fuel * 0.18 and _low_fuel_warned_uid != uid_cur and not out_of_fuel:
			_low_fuel_warned_uid = uid_cur
			RetroAudio.fuel_beep()
			GameState.notify("Yakıtın bitiyor! En kısa sürede Vadi Petrol'den yakıt almalısın.", "warn")
			GameState.state_changed.emit()
		if out_of_fuel and _empty_fuel_warned_uid != uid_cur:
			_empty_fuel_warned_uid = uid_cur
			_low_fuel_warned_uid = uid_cur
			RetroAudio.fuel_beep()
			GameState.notify("Yakıt bitti! Araç yolda kaldı — telefondan Çekici çağır.", "bad")
			GameState.state_changed.emit()
	if out_of_fuel:
		if absf(throttle) > 0.25 and velocity.length() < 12.0 and _empty_gas_cd <= 0.0:
			_empty_gas_cd = 4.0
			RetroAudio.fuel_beep()
			GameState.notify("Yakıt bitti! Telefondan Çekici çağırabilirsin.", "bad")
		throttle = 0.0
		nos_active = false

	max_spd = minf(max_spd * surface_mult, speed_cap)

	# Büyük su birikintisi fiziği: AWD rahat geçer, RWD hafif arkadan kayar (spin atmaz), FWD hafif önden kayar (spin atmaz)
	_puddle_splash_cd = maxf(0.0, _puddle_splash_cd - delta)
	var stage_p := get_parent()
	var in_big_puddle: bool = stage_p != null and stage_p.get("mirror") != null and stage_p.mirror.big_puddle_at(world_pos)
	var puddle_steer: float = eff_steer
	var puddle_grip: float = grip_mult
	var puddle_loose: float = loose
	if in_big_puddle and velocity.length() > 75.0:
		var dt_type: String = Catalog.drivetrain_of(v)
		if _puddle_splash_cd <= 0.0:
			_puddle_splash_cd = 0.09
			if stage_p.has_method("emit_water_splash"):
				stage_p.call("emit_water_splash", world_pos, velocity)
		if dt_type == "AWD":
			# 4 çeker: neredeyse hiç kaymadan, çok hafif su direnciyle rahat geçer
			velocity *= exp(-0.45 * delta)
		elif dt_type == "RWD":
			# Arka itiş: hafif hız düşüşü + kontrollü küçük arka kayma (asla spin atmaz!)
			velocity *= exp(-1.55 * delta)
			puddle_grip *= 0.86
			if absf(steer) > 0.08: _puddle_yaw_side = signf(steer)
			var tail_kick: float = _puddle_yaw_side * clampf(velocity.length() / 320.0, 0.25, 0.85) * 0.42 * delta
			ang += tail_kick
			var side_n := Vector2(-sin(ang), cos(ang))
			var cur_lat: float = velocity.dot(side_n)
			if absf(cur_lat) < 52.0:
				velocity += side_n * (-_puddle_yaw_side) * 48.0 * delta
		else:
			# Önden çekiş (FWD): hafif hız düşüşü + hafif önden kayma (understeer — direksiyon tepkisi azalır, spin atmaz!)
			velocity *= exp(-1.55 * delta)
			puddle_steer *= 0.56
			puddle_grip *= 0.90

	var pull: float = gearbox.tick(velocity.dot(Vector2.RIGHT.rotated(ang)), float(stats["maxSpeed"]), throttle, is_drifting, delta)
	var r := CarPhysics.step(velocity, ang, throttle, puddle_steer, handbrake, max_spd, accel, float(stats["handling"]) * puddle_grip, delta, puddle_loose, pull)
	velocity = r["vel"]
	ang = r["ang"]
	var fwd_spd: float = r["fwd"]
	var lat_spd: float = r["lat"]
	slip = lat_spd
	var fwd := Vector2.RIGHT.rotated(ang)
	var right := Vector2(-fwd.y, fwd.x)
	is_braking = handbrake or (throttle < -0.1 and fwd_spd > 20.0)

	is_drifting = (absf(lat_spd) > 38.0 or (handbrake and velocity.length() > 95.0))
	_feel_drive(ang, throttle, delta)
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
		_emit_tire_smoke(delta, ang)
	else:
		_has_prev_tires = false
		drift_score_chain = maxf(0.0, drift_score_chain - delta * 60.0)

	var dist: float = velocity.length() * delta
	if dist > 0.2:
		var model: Dictionary = Catalog.CAR_MODEL_MAP.get(v.get("modelId", "scooter_50"), {})
		var burn: float = float(model.get("fuelBurn", 0.7)) * (RACE_FUEL_MULT if racing else 1.0)
		if not is_unlimited:
			v["fuel"] = maxf(0.0, fuel - (dist / 100.0) * burn * (0.28 if nos_active else 0.16))
			v["odometerKm"] = GameState.ensure_vehicle_odometer(v) + dist / 7500.0

	var nx: float = world_pos.x + velocity.x * delta
	var ny: float = world_pos.y + velocity.y * delta
	if not Catalog.is_point_solid(scene, nx, world_pos.y, 14.0):
		world_pos.x = nx
	else:
		take_impact(absf(velocity.x))
		velocity.x *= -0.25
	if not Catalog.is_point_solid(scene, world_pos.x, ny, 14.0):
		world_pos.y = ny
	else:
		take_impact(absf(velocity.y))
		velocity.y *= -0.25

	# Trafik, park halindeki araçlar ve bekleyen yarışçılar. (Yarış içi temasları RaceSession çözer.)
	var stage := get_parent()
	if stage and stage.has_method("check_vehicle_collision"):
		var veh_rad: float = 14.0 if str(v.get("category", "")) == "scooter" else 20.0
		var vcol: Dictionary = stage.call("check_vehicle_collision", world_pos, veh_rad, false)
		if bool(vcol["hit"]):
			var normal: Vector2 = vcol["normal"]
			var pushed_pos: Vector2 = world_pos + vcol["push"]
			if not Catalog.is_point_solid(scene, pushed_pos.x, pushed_pos.y, 12.0):
				world_pos = pushed_pos
			var vn: float = velocity.dot(normal)
			if vn < 0.0:
				take_impact(-vn)
				velocity -= normal * vn * 1.35
				velocity *= 0.85

	GameState.s["vehicleSpeed"] = fwd_spd
	GameState.s["vehicleAngle"] = ang
	current_speed_kmh = CarPhysics.kmh(velocity.length(), str(GameState.s["currentScene"]))
	is_moving = velocity.length() > 5.0
	return velocity

## Vites, nitro, turbo ve driftin kamerada ve seste hissedilmesi.
func _feel_drive(ang: float, throttle: float, delta: float) -> void:
	var fwd := Vector2.RIGHT.rotated(ang)
	var v: Dictionary = GameState.get_active_vehicle()
	var has_t: bool = Underground.has_turbo(v)
	var mod_lvl: int = Underground.exhaust_mod_level(v)
	_bov_cd = maxf(0.0, _bov_cd - delta)
	_backfire_cd = maxf(0.0, _backfire_cd - delta)
	if throttle > 0.42 and gearbox.rpm >= 0.70:
		_high_rpm_hold = minf(1.5, _high_rpm_hold + delta)
	else:
		_high_rpm_hold = maxf(0.0, _high_rpm_hold - delta * 2.2)

	var lift_off: bool = _prev_throttle > 0.38 and throttle <= 0.12
	if has_t:
		var target_boost: float = clampf((gearbox.rpm - 0.30) / 0.65, 0.0, 1.0) * maxf(0.0, throttle) if gearbox.cut <= 0.0 else 0.0
		if nos_active: target_boost = minf(1.0, target_boost + 0.25)
		_turbo_boost = move_toward(_turbo_boost, target_boost, delta * (2.6 if target_boost > _turbo_boost else 3.4))
		RetroAudio.turbo(_turbo_boost, maxf(0.0, throttle))
		# Yüksek devirde/basınçta gazı bırakınca blow-off / turbo flutter sesi
		if lift_off and _turbo_boost >= 0.38 and _bov_cd <= 0.0:
			RetroAudio.turbo_bov(_turbo_boost, false)
			_turbo_boost *= 0.22
			_bov_cd = 0.36
	else:
		_turbo_boost = 0.0

	# Yüksek devirdeyken gazı bırakınca (yalnızca motoru modifiyeli araçlarda!) egzoz patlaması & olası alev
	if lift_off and mod_lvl > 0 and gearbox.rpm >= 0.68 and (_high_rpm_hold >= 0.20 or velocity.length() > 110.0):
		_maybe_exhaust_backfire(mod_lvl, false, fwd)
	_prev_throttle = throttle

	if gearbox.shifted > 0:
		feel_shift(fwd, 1.0, gearbox.gear)
		if has_t and _turbo_boost >= 0.26 and _bov_cd <= 0.0:
			RetroAudio.turbo_bov(_turbo_boost, true)
			_turbo_boost *= 0.30
			_bov_cd = 0.24
	elif gearbox.shifted < 0:
		RetroAudio.gear(false, gearbox.gear)
		Juice.kick(fwd * 1.6)
	_feel_nitro(ang)
	if is_drifting:
		if _drift_rest <= 0.0: Juice.kick(Vector2(-fwd.y, fwd.x) * signf(slip) * 3.2)
		_drift_rest = 0.6
		Juice.rumble(clampf(absf(slip) / 120.0, 0.25, 1.0) * 1.3)
	else: _drift_rest = maxf(0.0, _drift_rest - delta)
	if loose > 0.5 and velocity.length() > 140.0: Juice.rumble(0.7)
	var no_fuel: bool = (not free_fuel) and (not bool(v.get("isTestDrive", false))) and (not v.has("guest")) and float(v.get("fuel", 0.0)) <= 0.05
	if no_fuel:
		RetroAudio.engine(0.0, 0.0, 0)
	else:
		RetroAudio.engine(gearbox.rpm, maxf(0.0, throttle) if gearbox.cut <= 0.0 else 0.0, gearbox.gear)

## Stok motorda asla patlama/alev çıkmaz; modifiye düzeyi arttıkça olasılık ve alev ihtimali yükselir.
## Her vites geçişinde patlama olmaz, her patlamada da ateş çıkmaz.
func _maybe_exhaust_backfire(mod_lvl: int, is_shift: bool, fwd: Vector2) -> void:
	if mod_lvl <= 0 or _backfire_cd > 0.0: return
	var pop_chance: float
	var flame_chance: float
	if is_shift:
		pop_chance = clampf(0.14 + float(mod_lvl) * 0.14, 0.22, 0.72)
		flame_chance = clampf(0.10 + float(mod_lvl) * 0.15, 0.20, 0.68)
	else:
		# Yüksek devirde gaz bırakma (overrun burble / pop & bang)
		pop_chance = clampf(0.24 + float(mod_lvl) * 0.15, 0.32, 0.86)
		flame_chance = clampf(0.14 + float(mod_lvl) * 0.14, 0.22, 0.70)
	if nos_active:
		pop_chance = minf(0.92, pop_chance + 0.18)
		flame_chance = minf(0.85, flame_chance + 0.18)
	if randf() > pop_chance:
		return
	var double_pop: bool = mod_lvl >= 2 and randf() < (0.45 if not is_shift else 0.25)
	RetroAudio.exhaust_pop(clampf(0.45 + float(mod_lvl) * 0.14, 0.45, 1.0), double_pop)
	_backfire_cd = randf_range(0.55, 0.95)
	if randf() <= flame_chance:
		_flame_max = randf_range(0.16, 0.24)
		_flame = _flame_max
		Juice.kick(fwd * -1.8)

func feel_shift(fwd: Vector2, power: float, gear_no: int = 1) -> void:
	RetroAudio.gear(true, gear_no)
	Juice.kick(fwd * -4.5 * power)
	var v: Dictionary = GameState.get_active_vehicle()
	var mod_lvl: int = Underground.exhaust_mod_level(v)
	if mod_lvl > 0 and (throttle_input > 0.35 or nos_active or power >= 1.1):
		_maybe_exhaust_backfire(mod_lvl, true, fwd)

func _feel_nitro(ang: float) -> void:
	if nos_active:
		if not _was_nos: Juice.kick(Vector2.RIGHT.rotated(ang) * -7.0); RetroAudio.nitro_hiss()
		Juice.rumble(1.2)
	_was_nos = nos_active

func _emit_tire_smoke(delta: float, ang: float) -> void:
	_smoke_timer -= delta
	if _smoke_timer > 0.0: return
	_smoke_timer = 0.05
	var fwd := Vector2.RIGHT.rotated(ang)
	var right := Vector2(-fwd.y, fwd.x)
	drift_smoke_emitted.emit(world_pos - fwd * 20.0 - right * 11.0, false)
	drift_smoke_emitted.emit(world_pos - fwd * 20.0 + right * 11.0, false)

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
		var bf_u: float = (1.0 - _flame / maxf(0.01, _flame_max)) if (_flame > 0.0 and str(v.get("category", "")) != "scooter") else -1.0
		FxArt.draw_exhaust_fx(ci, Vector2(-34.0, 0.0), nos_active, bf_u, Time.get_ticks_msec() * 0.001)
		var tex: Texture2D = PixelArt.vehicle_tex(v)
		var w: float = 80.0
		var h: float = 48.0
		if v.has("guest"): w = float(v["size"][0]); h = float(v["size"][1])
		if tex:
			ci.draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false)
		# Motosiklet/Scooter üstünde sürücü üstten eli kolu belli olacak şekilde çizilir!
		if str(v.get("category", "")) == "scooter":
			_draw_scooter_rider(ci)
		# Bodykit, spoyler/GT kanat ve spor egzoz (vinil/şerit/karbon kaput PixelArt.vehicle_tex içinde cam maskeli çizilir!)
		PixelArt.draw_body_mods(ci, v, Vector2.ZERO, w, h, false)
		if is_braking:
			ci.draw_rect(Rect2(-w * 0.50, -h * 0.34, 4, 7), Color("#ff2424"))
			ci.draw_rect(Rect2(-w * 0.50, h * 0.34 - 7, 4, 7), Color("#ff2424"))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	PersonArt.draw(ci, PersonArt.player_look(), ppos + Vector2(0, 4), str(GameState.s.get("playerDir", "s")), int(walk_anim) if is_moving else int(idle_anim), is_moving)

## Üstten görünüşte motosiklet / scooter sürücüsü (bacaklar, omuzlar, gidona uzanan kollar, eller ve baş/şapka)
func _draw_scooter_rider(ci: CanvasItem) -> void:
	var look: Dictionary = PersonArt.player_look()
	var out := Color("#23150e")
	var shirt := Color(str(look.get("shirt", "#2c6da8")))
	var pants := Color(str(look.get("pants", "#1f2d3d")))
	var skin := Color(str(look.get("skin", "#ecc39e")))
	var hair := Color(str(look.get("hair", "#2e2017")))
	var hat: String = str(look.get("hat", "none"))
	var st_off: float = _last_steer * 2.5

	# Selede iki yana açılan bacaklar & dizler
	ci.draw_rect(Rect2(-6, -11, 13, 5), out)
	ci.draw_rect(Rect2(-5, -10, 11, 3), pants)
	ci.draw_rect(Rect2(-6, 6, 13, 5), out)
	ci.draw_rect(Rect2(-5, 7, 11, 3), pants)

	# Gidona öne doğru uzanan sol ve sağ kol + eller!
	var lh := Vector2(12.0 - st_off * 0.6, -9.0 + st_off * 0.4)
	var rh := Vector2(12.0 + st_off * 0.6, 9.0 + st_off * 0.4)
	var ls := Vector2(-3.0, -8.5)
	var rs := Vector2(-3.0, 8.5)
	ci.draw_line(ls, lh, out, 6.5)
	ci.draw_line(ls, lh, shirt, 3.8)
	ci.draw_line(rs, rh, out, 6.5)
	ci.draw_line(rs, rh, shirt, 3.8)
	# Gidonu kavrayan eller (ten rengi + koyu çerçeve)
	ci.draw_circle(lh, 3.2, out); ci.draw_circle(lh, 2.0, skin)
	ci.draw_circle(rh, 3.2, out); ci.draw_circle(rh, 2.0, skin)

	# Gövde ve omuzlar
	ci.draw_rect(Rect2(-11, -10, 13, 20), out)
	ci.draw_rect(Rect2(-10, -9, 11, 18), shirt)
	ci.draw_rect(Rect2(-10, -9, 3, 18), shirt.lerp(Color("#1d1420"), 0.25)) # Sırt gölgesi
	ci.draw_rect(Rect2(-2, -8, 3, 16), shirt.lerp(Color("#fff0cf"), 0.20))  # Omuz ışığı

	# Baş, saç ve varsa şapka (üstten görünüş)
	var hc := Vector2(-3.5, 0.0)
	ci.draw_circle(hc, 7.6, out)
	ci.draw_circle(hc + Vector2(1.4, 0.0), 6.2, skin)
	if hat in ["cap_red", "cap_black", "beanie"]:
		var hcol := Color("#c4382c") if hat == "cap_red" else (Color("#242830") if hat == "cap_black" else Color("#4a5c75"))
		ci.draw_circle(hc, 6.4, hcol)
		if hat != "beanie":
			# Şapka siperliği öne bakar
			ci.draw_rect(Rect2(hc.x + 3.0, hc.y - 4.5, 5.5, 9.0), out)
			ci.draw_rect(Rect2(hc.x + 3.0, hc.y - 3.5, 4.5, 7.0), hcol.darkened(0.18))
	else:
		ci.draw_circle(hc - Vector2(0.8, 0.0), 6.2, hair)
		ci.draw_circle(hc - Vector2(2.2, 2.0), 2.0, hair.lerp(Color("#fff0cf"), 0.22))
