class_name RaceSession
extends Node
## Bir yarışın tamamı: grid, geri sayım, turlar, sıralama, temaslar ve bitiş.
## WorldStage'in çocuğudur ve oyuncudan sonra çalışır.

signal race_over(setup: Dictionary, result: Dictionary)

enum State { IDLE, COUNTDOWN, RACING, COASTING }

const COUNTDOWN_SEC: float = 3.6
const OFF_ROUTE_MARGIN: float = 56.0
const SHOULDER: float = 10.0          ## Yol kenarından bu kadar taşınca zemin yavaşlatır
const GRACE_AFTER_RIVALS: float = 30.0

var state: State = State.IDLE
var setup: Dictionary = {}
var path: RacePath = null
var start_s: float = 0.0
var laps: int = 3
var cars: Array[RaceCar] = []
var me: RaceCar = null
var countdown: float = 0.0
var elapsed: float = 0.0
var message: String = ""       ## Ekran ortasındaki uyarı
var message_time: float = 0.0
var off_route: bool = false
var wrong_way: bool = false
var grace_left: float = -1.0

## "race" sıralama yarışı; "time" en iyi tur yarışı; "drift" tek başına drift gösterisi
var mode: String = "race"
var is_track: bool = false
var drift: DriftScore = null
var pit: PitStop = null        ## Pit stoplu yarışlarda dolu

signal pit_called(game: String, title: String)

var player: PlayerController = null
var drag: DragRun = null       ## Drag modunda dolu
var dirt_y: float = INF        ## Rallikros: bu çizginin altı toprak
var _last_beep: int = 99
var _wrong_time: float = 0.0
var _off_time: float = 0.0
var _coast: float = 0.0
var _throttle_held: float = 0.0
var _launch_done: bool = false

func is_running() -> bool:
	return state != State.IDLE

## Kart ve pro drag gibi özel araçların boyu, tutunması ve şanzımanı.
static func fit_ride(c: RaceCar, v: Dictionary) -> void:
	c.sprite = str(v["sprite"])
	c.car_name = str(v["name"])
	c.size = Vector2(v["size"][0], v["size"][1])
	if c.is_kart(): c.half_len = 8.0; c.half_wid = 10.0; c.gears.reset(true)
	c.hook = float(v.get("hook", 0.55)); c.gearbox = float(v.get("box", 0.0))

static func make_rivals(race: Dictionary) -> Array[RaceCar]:
	var out: Array[RaceCar] = []
	for rv in race.get("rivals", []):
		var v: Dictionary = rv["ride"] if rv.has("ride") else Underground.rival_vehicle(rv)
		var st: Dictionary = Underground.drive_stats(v)
		var c := RaceCar.new()
		c.id = str(rv.get("id", ""))
		c.name = str(rv["name"])
		if rv.has("ride"): fit_ride(c, v)
		else:
			c.model_id = str(rv["modelId"])
			c.car_name = str(Catalog.CAR_MODEL_MAP[c.model_id]["name"])
			c.sprite = PixelArt.get_vehicle_sprite_name(str(v["category"]), c.model_id, -1)
		if not rv.has("ride"): c.paint = str(rv.get("color", ""))
		c.neon = Color(str(rv.get("neon", "#ff38d8")))
		c.max_speed = float(st["maxSpeed"])
		c.accel = float(st["accel"])
		c.handling = float(st["handling"])
		c.skill = float(rv.get("skill", 0.85))
		c.has_nitro = Underground.has_nitro(v)
		c.reaction = lerpf(0.55, 0.10, c.skill) + randf_range(0.0, 0.12)
		c.number = int(rv.get("number", 0))
		out.append(c)
	return out

static func grid_back(i: int) -> float: return 34.0 + float(i / 2) * 84.0 + (14.0 if i % 2 == 1 else 0.0)
static func grid_side(i: int, p: RacePath) -> float: return (27.0 if p.half < 70.0 else 34.0) * (-1.0 if i % 2 == 0 else 1.0)

## Grid: ikişerli, çizginin gerisinde; listedeki ilk araç en önde başlar.
static func place_on_grid(list: Array[RaceCar], p: RacePath, s0: float) -> void:
	for i in range(list.size()):
		var c := list[i]
		c.progress = -grid_back(i)
		c.lateral = grid_side(i, p)
		c.lane = c.lateral
		c.base_lane = clampf(c.lateral * 0.7 + randf_range(-8.0, 8.0), -30.0, 30.0)
		c.pos = p.point_at(s0 + c.progress) + p.normal_at(s0 + c.progress) * c.lateral
		c.ang = p.tangent_at(s0 + c.progress).angle()
		c.vel = Vector2.ZERO

## Tur yarışı: herkes piste aralıklı yayılır, kronometre çizgiden ilk geçişte başlar.
static func _spread_out(list: Array[RaceCar], p: RacePath, s0: float) -> void:
	place_on_grid(list, p, s0)
	var k: int = 0
	for c in list:
		c.lap_start = -1.0
		if c.is_player:
			c.progress = -34.0
			c.lateral = 0.0
		else:
			k += 1
			c.progress = -p.length * float(k) / float(list.size())
			c.lateral = 0.0
			c.lane = 0.0
			c.vel = p.tangent_at(s0 + c.progress) * 190.0
		c.pos = p.point_at(s0 + c.progress)
		c.ang = p.tangent_at(s0 + c.progress).angle()

func begin(p_setup: Dictionary, p_player: PlayerController) -> void:
	setup = p_setup
	player = p_player
	mode = str(setup.get("mode", "race"))
	var route: Dictionary = Underground.get_route(str(setup["routeId"]))
	path = DragRun.make_path(str(setup["strip"])) if mode == "drag" else RacePath.of_route(route, bool(setup.get("reverse", false)))
	dirt_y = float(route.get("dirt", INF)) * 32.0
	is_track = str(setup.get("kind", "")) in ["track", "practice", "motor", "mile"]
	drift = DriftScore.new() if mode == "drift" else null
	start_s = float(setup["startS"])
	laps = int(setup["laps"])
	cars = make_rivals(setup)
	me = RaceCar.new()
	me.is_player = true
	me.id = StreetLeague.ME
	me.name = "SEN"
	me.car_name = str(GameState.get_active_vehicle().get("name", "-"))
	var mine: Dictionary = GameState.get_active_vehicle()
	me.sprite = PixelArt.get_vehicle_sprite_name(str(mine["category"]), str(mine["modelId"]), int(mine.get("heritageStage", -1)))
	me.paint = PixelArt.vehicle_hex(mine)
	me.number = TrackDay.MY_NUMBER if is_track else 0
	var st: Dictionary = Underground.drive_stats(mine)
	me.max_speed = float(st["maxSpeed"]); me.accel = float(st["accel"]); me.handling = float(st["handling"]); me.has_nitro = Underground.has_nitro(mine)
	if mine.has("guest"): fit_ride(me, mine)
	cars.append(me)
	drag = null
	if mode == "time": _spread_out(cars, path, start_s)
	elif mode != "drag":
		var order: Array = setup.get("grid", [])
		if not order.is_empty(): cars.sort_custom(func(a: RaceCar, b: RaceCar) -> bool: return order.find(a.id) < order.find(b.id))
		place_on_grid(cars, path, start_s)
	if mode == "drag": drag = DragRun.new(self, str(setup["strip"]))
	_arm_cpu_crashes()
	player.enter_grid(me.pos, me.ang)
	player.on_rails = drag != null
	player.auto_brake = false
	pit = null
	if setup.has("pit"):
		pit = PitStop.new(self, setup["pit"])
		pit.called.connect(func(game: String, title: String) -> void: pit_called.emit(game, title))
		player.free_fuel = true
	countdown = COUNTDOWN_SEC
	elapsed = 0.0
	grace_left = -1.0
	_last_beep = 99
	_wrong_time = 0.0
	_off_time = 0.0
	_throttle_held = 0.0
	_launch_done = false
	message = ""
	message_time = 0.0
	off_route = false
	wrong_way = false
	state = State.COUNTDOWN
	Underground.session = self
	RetroAudio.engine_start()

func _exit_tree() -> void:
	if Underground.session == self: Underground.session = null

func _physics_process(delta: float) -> void:
	if state == State.IDLE or player == null or (player.input_blocked and not (pit != null and pit.busy())): return
	if get_parent() is WorldStage and get_parent().paused: return
	message_time = maxf(0.0, message_time - delta)
	if drag != null:
		_tick_drag(delta)
		return
	match state:
		State.COUNTDOWN: _tick_countdown(delta)
		State.RACING: _tick_racing(delta)
		State.COASTING:
			elapsed += delta
			_drive_rivals(delta)
			for c in cars: _check_laps(c)
			_resolve_contacts()
			_coast -= delta
			if _coast <= 0.0: _close()

func say(text: String, sec: float = 1.4) -> void: _say(text, sec)

func _say(text: String, sec: float = 1.4) -> void:
	message = text
	message_time = sec

func go_green() -> void:
	state = State.RACING
	elapsed = 0.0

func _tick_drag(delta: float) -> void:
	if state != State.COUNTDOWN: elapsed += delta
	player.throttle_input = maxf(Binds.throttle(), -player.touch_vector.y)
	drag.tick(delta)
	player.set_world_pos(me.pos)
	player.velocity = me.vel
	player.auto_brake = me.finished
	GameState.s["vehicleAngle"] = me.ang; GameState.s["playerX"] = me.pos.x; GameState.s["playerY"] = me.pos.y
	if state == State.RACING and drag.over():
		_finish(not me.finished)
		_coast = 1.8
	elif state == State.COASTING:
		_coast -= delta
		if _coast <= 0.0: _close()

func is_dirt(p: Vector2) -> bool: return p.y > dirt_y

func _tick_countdown(delta: float) -> void:
	countdown -= delta
	_throttle_held = _throttle_held + delta if player.throttle_input > 0.3 else 0.0
	var sec: int = int(ceil(countdown))
	if sec < _last_beep and sec >= 1 and sec <= 3:
		_last_beep = sec
		RetroAudio.race_beep(false)
	if countdown <= 0.0:
		state = State.RACING
		player.drive_locked = false
		RetroAudio.race_beep(true)
		# Kalkış: gaza yeşilden hemen önce basan fırlar, baştan beri basan patinaj yapar.
		if _throttle_held > 0.9:
			_launch_done = true
			player.spin_wheels(0.8)
			_say("PATİNAJ!")
		elif _throttle_held > 0.0:
			_launch_done = true
			player.boost_launch(110.0)
			_say("MÜKEMMEL KALKIŞ!")

func _tick_racing(delta: float) -> void:
	elapsed += delta
	if not _launch_done:
		if elapsed > 0.22: _launch_done = true
		elif player.throttle_input > 0.3:
			_launch_done = true
			player.boost_launch(70.0)
			_say("İYİ KALKIŞ!")
	if pit != null: pit.tick(delta)
	_drive_rivals(delta)
	_resolve_contacts()
	_track_player(delta)
	if pit != null: pit.tick_player(delta)
	if drift != null:
		var note: String = drift.tick(delta, player, me, absf(me.lateral) <= path.half + SHOULDER and not off_route)
		if note != "": _say(note, 1.2)
	for c in cars: _check_laps(c)
	if me.finished:
		_finish(false)
		return
	# Herkes bitirdiyse geride kalan sonsuza kadar beklemesin.
	if mode == "race" and grace_left < 0.0 and cars.size() > 1 and cars.all(func(c: RaceCar) -> bool: return c.finished or c.is_player):
		grace_left = GRACE_AFTER_RIVALS
	if grace_left >= 0.0:
		grace_left -= delta
		if grace_left <= 0.0: _finish(true)

func _arm_cpu_crashes() -> void:
	var rivals: Array[RaceCar] = []
	for c in cars:
		c.crash_armed = false
		c.crash_timer = 0.0
		if not c.is_player:
			rivals.append(c)
	if rivals.is_empty(): return
	var chance: float = Difficulty.crash_chance()
	if chance <= 0.0 or randf() > chance: return
	var total_len: float = drag.dist if drag != null else (path.length * float(maxi(1, laps)))
	rivals.shuffle()
	var count: int = 1
	if Difficulty.max_crashes_per_race() >= 2 and rivals.size() >= 2 and randf() < 0.35:
		count = 2
	for i in range(mini(count, rivals.size())):
		rivals[i].crash_armed = true
		rivals[i].crash_min_prog = total_len * randf_range(0.18, 0.72)

func _drive_rivals(delta: float) -> void:
	var cat: String = Difficulty.race_category(setup)
	var diff_mult: float = Difficulty.race_speed_mult(cat)
	var diff_tier: int = Difficulty.race_tier(cat)
	for c in cars:
		if c.is_player: continue
		if elapsed < c.reaction and state == State.RACING: continue
		var ab := start_s + c.progress
		var proj := path.project(c.pos, ab)
		c.progress += proj.x
		c.lateral = (c.pos - path.point_at(ab + proj.x)).dot(path.normal_at(ab + proj.x))

		if dirt_y < INF: c.grip = 0.80 if is_dirt(c.pos) else 1.0
		if pit != null:
			pit.wear(c, delta)
			if pit.drive_rival(c, delta): continue

		# Rastgele CPU yarışçı kazası / virajda kayıp spin atma olayı
		if c.crash_armed and not c.finished and state == State.RACING and c.progress >= c.crash_min_prog and c.vel.length() > 120.0:
			var k_ahead: float = path.curve_at(ab + 85.0)
			if absf(k_ahead) > 0.0036:
				c.crash_armed = false
				c.crash_timer = randf_range(2.2, 3.4)
				c.crash_spin_dir = -signf(k_ahead)
				c.nitro_on = false
				if c.pos.distance_to(player.world_pos) < 680.0:
					RetroAudio.crash()
				player.drift_smoke_emitted.emit(c.pos, false)
				_say(Loc.f("%s virajda kaydı!", [c.name]), 2.2)

		if c.crash_timer > 0.0:
			c.crash_timer -= delta
			c.nitro_on = false
			c.braking = true
			if c.crash_timer > 1.4:
				c.ang = wrapf(c.ang + c.crash_spin_dir * 3.6 * delta, -PI, PI)
			else:
				c.ang = lerp_angle(c.ang, path.tangent_at(ab).angle(), minf(1.0, 4.5 * delta))
			c.vel = c.vel.move_toward(Vector2.ZERO, 240.0 * delta)
			if Engine.get_physics_frames() % 4 == 0:
				player.drift_smoke_emitted.emit(c.pos, false)
			_move_rival(c, c.vel * delta)
			continue

		var saved: float = c.progress
		c.progress = start_s + saved  # RaceAI rotayı mutlak konumla okur
		var cmd := RaceAI.decide(c, path, _absolute_others(c), delta)
		c.progress = saved

		# Başlangıçta daha adil CPU temposu + kategori zorluğu + yumuşak dengeleme
		var gap: float = c.progress - me.progress
		var mult: float = lerpf(0.84, 0.92, c.skill) * diff_mult
		if mode == "time": pass
		elif gap > 400.0: mult *= 0.92
		elif gap < -480.0 and diff_tier >= 1: mult *= 1.02
		mult *= c.top
		if c.finished: mult *= 0.6
		c.nitro_on = bool(cmd["nitro"]) and not c.finished and diff_tier >= 1
		var top: float = c.max_speed * mult
		var acc: float = c.accel * lerpf(0.88, 1.04, clampf(float(diff_tier) / 3.0, 0.0, 1.0))
		if c.nitro_on:
			c.nitro = maxf(0.0, c.nitro - PlayerController.NITRO_DRAIN * delta)
			top *= PlayerController.NITRO_SPEED
			acc *= PlayerController.NITRO_ACCEL
		else: c.nitro = minf(1.0, c.nitro + PlayerController.NITRO_REFILL * delta)
		c.braking = float(cmd["throttle"]) < -0.1
		if absf(c.lateral) > path.half + SHOULDER: top *= 0.72

		var pull: float = c.gears.tick(c.vel.dot(Vector2.RIGHT.rotated(c.ang)), c.max_speed, float(cmd["throttle"]), false, delta)
		var r := CarPhysics.step(c.vel, c.ang, float(cmd["throttle"]), float(cmd["steer"]), false, top, acc, c.handling * c.grip, delta, 1.0 if is_dirt(c.pos) else 0.0, pull)
		c.vel = r["vel"]
		c.ang = r["ang"]
		c.slip = float(r["lat"])
		if is_track and (absf(c.slip) > 26.0 or (is_dirt(c.pos) and c.vel.length() > 120.0)) and Engine.get_physics_frames() % 5 == 0: player.drift_smoke_emitted.emit(c.pos - Vector2.RIGHT.rotated(c.ang) * 20.0, false)
		_move_rival(c, c.vel * delta)
		_unstick(c, delta)

func _absolute_others(c: RaceCar) -> Array[RaceCar]:
	var out: Array[RaceCar] = []
	for o in cars:
		if o == c: continue
		var g := RaceCar.new()
		g.progress = start_s + o.progress
		g.lateral = o.lateral
		g.vel = o.vel
		out.append(g)
	return out

func _is_wall(p: Vector2) -> bool:
	return Catalog.is_point_solid(Catalog.get_scene(str(setup["scene"])), p.x, p.y, 13.0)

func _move_rival(c: RaceCar, step: Vector2) -> void:
	# Asfaltın üstünde duvar yok; pahalı duvar sorgusu yalnızca yol dışında gerekir.
	if absf(c.lateral) < path.half - 24.0:
		c.pos += step
		return
	if not _is_wall(Vector2(c.pos.x + step.x, c.pos.y)): c.pos.x += step.x
	else: c.vel.x *= -0.25
	if not _is_wall(Vector2(c.pos.x, c.pos.y + step.y)): c.pos.y += step.y
	else: c.vel.y *= -0.25

func _unstick(c: RaceCar, delta: float) -> void:
	c.stuck_time = c.stuck_time + delta if c.vel.length() < 22.0 else 0.0
	if c.stuck_time < 1.8: return
	c.stuck_time = 0.0
	c.pos = path.point_at(start_s + c.progress)
	c.ang = path.tangent_at(start_s + c.progress).angle()
	c.vel = Vector2.RIGHT.rotated(c.ang) * 60.0

func _resolve_contacts() -> void:
	me.pos = player.world_pos
	me.ang = float(GameState.s.get("vehicleAngle", 0.0))
	me.vel = player.velocity
	for i in range(cars.size()):
		for j in range(i + 1, cars.size()):
			var a := cars[i]
			var b := cars[j]
			# Pit yolundaki rakip raydan gider; çarpışırsa oyuncuyu duvara sıkıştırır.
			if not a.pit_route.is_empty() or not b.pit_route.is_empty(): continue
			var hit := CarPhysics.contact(a.pos, a.ang, a.half_len, a.half_wid, b.pos, b.ang, b.half_len, b.half_wid)
			if not hit["hit"]: continue
			var n: Vector2 = hit["normal"]
			var push: Vector2 = n * (float(hit["depth"]) * 0.5 + 0.3)
			_shove(a, push)
			_shove(b, -push)
			var closing: float = (a.vel - b.vel).dot(n)
			if closing < 0.0:
				var imp: Vector2 = n * (-closing * 0.62)
				a.vel += imp
				b.vel -= imp
				if a.is_player or b.is_player: player.take_impact(-closing * 0.45)
	player.world_pos = me.pos
	player.global_position = me.pos
	player.velocity = me.vel

func _shove(c: RaceCar, push: Vector2) -> void:
	if not _is_wall(c.pos + push): c.pos += push

func _track_player(delta: float) -> void:
	var proj := path.project(me.pos, start_s + me.progress)
	var apron: bool = pit != null and PitStop.APRON.has_point(me.pos)
	off_route = proj.y > path.half + OFF_ROUTE_MARGIN and not apron
	if not off_route:
		me.progress += proj.x
		_off_time = 0.0
	else: _off_time += delta
	var ab := start_s + me.progress
	me.lateral = (me.pos - path.point_at(ab)).dot(path.normal_at(ab))
	me.slip = player.slip
	me.nitro_on = player.nos_active
	var track_off: bool = (absf(me.lateral) > path.half + (6.0 if is_track else SHOULDER) or off_route) and not apron
	var on_rally_dirt: bool = dirt_y < INF and is_dirt(me.pos)
	if is_track and track_off and not on_rally_dirt:
		# Pist dışına (çim/çakıl kaçış alanına) çıkınca belirgin yavaşlama ve hafif toz
		player.surface_mult = 0.46 * me.top
		player.grip_mult = 0.72
		if me.vel.length() > 140.0:
			me.vel *= exp(-1.9 * delta)
			player.velocity = me.vel
		if me.vel.length() > 65.0 and Engine.get_physics_frames() % 5 == 0:
			player.drift_smoke_emitted.emit(me.pos - Vector2.RIGHT.rotated(me.ang) * 20.0, false)
	else:
		player.surface_mult = (0.70 if track_off else 1.0) * me.top
		if dirt_y >= INF:
			player.grip_mult = 1.0
	if dirt_y < INF:
		player.loose = 1.0 if on_rally_dirt else 0.0
		if not (is_track and track_off and not on_rally_dirt):
			player.grip_mult = 0.80 if on_rally_dirt else 1.0
		if player.loose > 0.0 and me.vel.length() > 120.0 and Engine.get_physics_frames() % 4 == 0: player.drift_smoke_emitted.emit(me.pos - Vector2.RIGHT.rotated(me.ang) * 20.0, false)
	_wrong_time = _wrong_time + delta if me.vel.dot(path.tangent_at(ab)) < -40.0 else 0.0
	wrong_way = _wrong_time > 0.7
	# Uzun süre kaybolan oyuncu çekiciyle yola döner.
	if _off_time > 6.0:
		_off_time = 0.0
		me.pos = path.point_at(ab)
		player.enter_grid(me.pos, path.tangent_at(ab).angle())
		player.drive_locked = false
		_say("YOLA ALINDIN")

func _check_laps(c: RaceCar) -> void:
	if c.lap_start < 0.0: # tur yarışında kronometre çizgide başlar
		if c.progress >= 0.0: c.lap_start = elapsed
		return
	if c.finished or c.progress < float(c.lap) * path.length: return
	var lap_time: float = elapsed - c.lap_start
	var before: float = c.best_lap
	if c.best_lap <= 0.0 or lap_time < c.best_lap: c.best_lap = lap_time
	c.lap_start = elapsed
	c.lap += 1
	if mode == "time" and not c.is_player: return # rakipler oyuncu bitirene kadar tur atar
	if c.lap > laps:
		c.lap = laps
		c.finished = true
		c.finish_time = elapsed
	elif c.is_player:
		RetroAudio.click()
		if mode == "time" and before > 0.0:
			_say(Loc.f("EN İYİ TURUN!  %+.2f sn" if lap_time < before else "%+.2f sn", [lap_time - before]), 1.8)
		else: _say("SON TUR!" if c.lap == laps and mode != "time" else Loc.f("TUR %d  -  %.2f sn", [c.lap, lap_time]), 1.8)

func ranking() -> Array[RaceCar]:
	var list: Array[RaceCar] = cars.duplicate()
	list.sort_custom(func(a: RaceCar, b: RaceCar) -> bool:
		if mode == "time" and a.best_lap != b.best_lap:
			return b.best_lap <= 0.0 or (a.best_lap > 0.0 and a.best_lap < b.best_lap)
		if a.finished != b.finished: return a.finished
		if a.finished: return a.finish_time < b.finish_time
		return a.progress > b.progress)
	return list

func player_place() -> int:
	return ranking().find(me) + 1

func _finish(dnf: bool) -> void:
	if drift != null: drift.bank()
	if dnf: me.finish_time = -1.0
	state = State.COASTING
	_coast = 1.6
	player.surface_mult = 1.0
	player.speed_cap = INF
	player.drive_locked = false
	player.auto_brake = true
	RetroAudio.level_up() if player_place() == 1 and not dnf else RetroAudio.race_beep(true)
	if drift != null: _say(Loc.f("GÖSTERİ BİTTİ!  %d PUAN", [int(drift.total)]), 2.0)
	elif drag != null and cars.size() > 1: _say("KAZANDIN!" if player_place() == 1 and not dnf else "RAKİP GEÇTİ", 2.4)
	else: _say(Loc.f("BİTİRDİN!  %d. SIRA", [player_place()]) if not dnf else "SÜRE DOLDU", 2.0)

## Oyuncu yarışı bırakırsa: sonuncu sayılır.
func forfeit() -> void:
	if state == State.IDLE: return
	if state == State.COASTING:
		_close()
		return
	me.finished = false
	me.finish_time = -1.0
	me.progress = -INF
	me.best_lap = 0.0
	if drift != null: drift.total = 0.0
	_close()

## Sahne değişti ya da oyun sıfırlandı: ödül ve ceza işlemeden kapat.
func abort() -> void:
	if state == State.IDLE: return
	drag = null
	state = State.IDLE
	player.leave_race()
	Underground.session = null

func _close() -> void:
	var total: float = float(laps) * path.length if drag == null else drag.dist
	drag = null
	var rows: Array[Dictionary] = []
	for c in ranking():
		var t: float = c.finish_time
		if not c.finished and not c.is_player:
			# Henüz bitirmeyenlerin süresi, ortalama hızlarından kestirilir.
			var avg: float = maxf(120.0, c.progress / maxf(1.0, elapsed))
			t = elapsed + maxf(0.0, total - c.progress) / avg
		if mode == "time": t = c.best_lap if c.best_lap > 0.0 else -1.0
		rows.append({"id": c.id, "name": c.name, "car": c.car_name, "sprite": c.sprite, "paint": c.paint, "time": t, "best": c.best_lap, "is_player": c.is_player, "score": int(drift.total) if drift != null else 0, "stops": c.stops, "trap": c.trap})
	var place: int = player_place()
	state = State.IDLE
	player.leave_race()
	Underground.session = null
	race_over.emit(setup, {"place": place, "rows": rows, "dnf": not me.finished})
