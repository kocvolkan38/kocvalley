class_name RaceView
extends RefCounted
## Yarışın dünyadaki görüntüsü: start çizgisi, asfalt okları, viraj levhaları, bekleyen ve yarışan araçlar.
## WorldStage kendi çizim katmanlarında bu fonksiyonları çağırır.

const CAR_W: float = 80.0
const CAR_H: float = 48.0

enum AmbPhase { GRID_WAIT, RACING, PARKED }

var _key: String = ""
var _path: RacePath = null
var _start_s: float = 0.0
var _arrows: Array[Dictionary] = []   ## {pos, ang}
var _signs: Array[Dictionary] = []    ## {pos, turn}
var _meetup: Array[RaceCar] = []
var _track := false                    ## Pist: çizgi, bordür ve levhalar zeminde hazır
var _slots: int = 4
var _ses: RaceSession = null
var _painted := true                  ## Start çizgisi zemine boyalı mı?

# Gece kendi aralarında yarışan CPU araçları için serbest yarış döngüsü
var _amb_scene: String = ""
var _amb_main_route: String = ""
var _amb_route_id: String = ""
var _amb_path: RacePath = null
var _amb_start_s: float = 0.0
var _amb_laps: int = 2
var _amb_phase: AmbPhase = AmbPhase.GRID_WAIT
var _amb_timer: float = 0.0
var _amb_park_count: int = 0
var _amb_park_s: Dictionary = {}      ## instance_id -> bitiş sonrası hedef park mesafesi
var _amb_park_lat: Dictionary = {}    ## instance_id -> hedef park kenar ofseti

## Sahnede gösterilecek yarışı hazırlar; yoksa false döner.
func sync(session: RaceSession, scene_id: String) -> bool:
	var race: Dictionary = {}
	_ses = session if session.is_running() else null
	if session.is_running(): race = session.setup
	elif Underground.is_meetup_live(scene_id): race = GameState.s["nightRace"]
	if race.is_empty():
		_key = ""
		_path = null
		_amb_path = null
		_amb_route_id = ""
		_meetup.clear()
		return false
	var key: String = "%s|%s|%s|%s|%s" % [race["scene"], race["routeId"], race.get("reverse", false), race["startS"], GameState.s["totalDays"]]
	if key != _key:
		_key = key
		_amb_scene = str(race["scene"])
		_amb_main_route = str(race["routeId"])
		_start_s = float(race["startS"])
		_path = session.path if session.is_running() else RacePath.of_route(Underground.get_route(_amb_main_route), bool(race.get("reverse", false)))
		_track = str(race.get("kind", "")) in ["track", "practice", "motor"]
		_slots = (race["rivals"].size() + 1 if str(race["mode"]) == "race" else 0) if _track else 4
		_painted = _track and _amb_main_route != "pist_dogu"
		_build_marks()
		_meetup = RaceSession.make_rivals(race)
		if session.is_running() or _track:
			_amb_path = null
			RaceSession.place_on_grid(_meetup, _path, _start_s)
		else:
			_start_next_ambient_heat(true)
	return true

## Sahnedeki kapalı döngü rotalardan rastgele birini seçer (maks. 3 tur) ve araçları start çizgisine dizer.
func _start_next_ambient_heat(first_heat: bool = false) -> void:
	if _meetup.is_empty() or _path == null: return
	var pool: Array[Dictionary] = []
	for r in Catalog.RACE_ROUTES:
		if str(r.get("scene", "")) == _amb_scene and not bool(r.get("open", false)):
			pool.append(r)
	var pick: Dictionary = {}
	if not pool.is_empty():
		var choices: Array[Dictionary] = []
		for r in pool:
			if str(r["id"]) != _amb_route_id:
				choices.append(r)
		if choices.is_empty(): choices = pool
		pick = choices[randi() % choices.size()]
	var rid: String = str(pick.get("id", _amb_main_route))
	_amb_route_id = rid
	if rid == _amb_main_route or pick.is_empty():
		_amb_path = _path
		_amb_start_s = _start_s
	else:
		_amb_path = RacePath.of_route(pick, randf() < 0.35)
		var spots: Array[float] = _amb_path.straight_spots()
		_amb_start_s = spots[randi() % spots.size()] if not spots.is_empty() else 0.0
	_amb_laps = randi_range(2, 3)
	_amb_phase = AmbPhase.GRID_WAIT
	_amb_timer = 3.0 if first_heat else randf_range(6.0, 8.5)
	_amb_park_count = 0
	_amb_park_s.clear()
	_amb_park_lat.clear()
	RaceSession.place_on_grid(_meetup, _amb_path, _amb_start_s)
	for c in _meetup:
		c.finished = false
		c.lap = 0
		c.nitro = 1.0
		c.nitro_on = false
		c.braking = false
		c.stuck_time = 0.0
		c.gears.reset(c.is_kart())

func _amb_others(c: RaceCar) -> Array[RaceCar]:
	var out: Array[RaceCar] = []
	for o in _meetup:
		if o == c: continue
		var g := RaceCar.new()
		g.progress = _amb_start_s + o.progress
		g.lateral = o.lateral
		g.vel = o.vel
		out.append(g)
	return out

func _amb_is_wall(p: Vector2) -> bool:
	return Catalog.is_point_solid(Catalog.get_scene(_amb_scene), p.x, p.y, 13.0)

func step_ambient(delta: float) -> void:
	if _amb_path == null or _meetup.is_empty() or _track or _ses != null: return
	var dt: float = minf(delta, 0.05)

	# 1) Start çizgisinde dizilip kalkışı bekleme
	if _amb_phase == AmbPhase.GRID_WAIT:
		_amb_timer -= dt
		for c in _meetup:
			c.vel = Vector2.ZERO
			c.braking = false
			c.nitro_on = false
		if _amb_timer <= 0.0:
			_amb_phase = AmbPhase.RACING
			_amb_timer = 0.0
		return

	# 2) Yarış bitti: uygun kenara park etmiş araçlar bir süre dinlenir, sonra yeni rotanın çizgisine geçer
	if _amb_phase == AmbPhase.PARKED:
		_amb_timer -= dt
		for c in _meetup:
			c.vel = c.vel.move_toward(Vector2.ZERO, 240.0 * dt)
			c.braking = false
			c.nitro_on = false
		if _amb_timer <= 0.0:
			_start_next_ambient_heat(false)
		return

	# 3) Aktif kısa CPU yarışı (2-3 tur) + bitirenlerin yavaşlayıp yol kenarına park etmesi
	_amb_timer += dt
	var finish_dist: float = float(_amb_laps) * _amb_path.length
	var all_parked: bool = true

	for c in _meetup:
		var s_abs: float = _amb_start_s + c.progress
		var proj: Vector2 = _amb_path.project(c.pos, s_abs)
		c.progress += proj.x
		s_abs = _amb_start_s + c.progress
		c.lateral = (c.pos - _amb_path.point_at(s_abs)).dot(_amb_path.normal_at(s_abs))

		if not c.finished and c.progress >= finish_dist:
			c.finished = true
			var slot: int = _amb_park_count
			_amb_park_count += 1
			var cid: int = c.get_instance_id()
			# Organizatörün durduğu kenarın karşısına, bitişten sonra sırayla park etsinler
			var org_side: float = 1.0 if _amb_path.normal_at(_amb_start_s).y <= 0.0 else -1.0
			var side: float = -org_side if (slot % 2 == 0) else org_side
			_amb_park_lat[cid] = side * (_amb_path.half - 16.0)
			_amb_park_s[cid] = finish_dist + 95.0 + float(slot) * 96.0

		if not c.finished:
			all_parked = false
			var saved: float = c.progress
			c.progress = s_abs
			var ai: Dictionary = RaceAI.decide(c, _amb_path, _amb_others(c), dt)
			c.progress = saved

			var throttle: float = float(ai.get("throttle", 1.0))
			var steer: float = float(ai.get("steer", 0.0))
			if _amb_timer < c.reaction:
				throttle = 0.0
			var want_nos: bool = bool(ai.get("nitro", false)) and c.has_nitro and c.nitro > 0.2
			c.nitro_on = want_nos
			if want_nos: c.nitro = maxf(0.0, c.nitro - PlayerController.NITRO_DRAIN * dt)
			else: c.nitro = minf(1.0, c.nitro + PlayerController.NITRO_REFILL * dt)

			var top_spd: float = c.max_speed * lerpf(0.88, 0.96, c.skill) * (PlayerController.NITRO_SPEED if want_nos else 1.0)
			var acc: float = c.accel * (PlayerController.NITRO_ACCEL if want_nos else 0.94)
			if absf(c.lateral) > _amb_path.half + 10.0: top_spd *= 0.72
			var pull: float = c.gears.tick(c.vel.dot(Vector2.RIGHT.rotated(c.ang)), c.max_speed, throttle, false, dt)
			var res: Dictionary = CarPhysics.step(c.vel, c.ang, throttle, steer, false, top_spd, acc, c.handling, dt, 0.0, pull)
			c.vel = res["vel"]
			c.ang = res["ang"]
			c.braking = throttle < -0.12
			_amb_move_car(c, c.vel * dt)

			# Sıkışma koruması
			c.stuck_time = c.stuck_time + dt if (_amb_timer > 1.2 and c.vel.length() < 20.0) else 0.0
			if c.stuck_time >= 2.0:
				c.stuck_time = 0.0
				c.pos = _amb_path.point_at(s_abs)
				c.ang = _amb_path.tangent_at(s_abs).angle()
				c.vel = Vector2.RIGHT.rotated(c.ang) * 70.0
		else:
			# Yarışı bitiren araç yavaşlayarak uygun kenar cebine yanaşıp park eder
			var cid: int = c.get_instance_id()
			var target_s: float = float(_amb_park_s.get(cid, finish_dist + 120.0))
			var target_lat: float = float(_amb_park_lat.get(cid, _amb_path.half - 16.0))
			var rem: float = target_s - c.progress
			c.nitro_on = false
			if (rem <= 18.0 and c.vel.length() < 26.0) or rem < -40.0:
				c.vel = c.vel.move_toward(Vector2.ZERO, 260.0 * dt)
				c.ang = lerp_angle(c.ang, _amb_path.tangent_at(s_abs).angle(), minf(1.0, 6.0 * dt))
				c.braking = c.vel.length() > 5.0
				if c.vel.length() > 12.0:
					all_parked = false
			else:
				all_parked = false
				var look_s: float = _amb_start_s + minf(c.progress + 95.0, target_s)
				var aim: Vector2 = _amb_path.point_at(look_s) + _amb_path.normal_at(look_s) * target_lat
				var ang_err: float = wrapf((aim - c.pos).angle() - c.ang, -PI, PI)
				var fwd: float = c.vel.dot(Vector2.RIGHT.rotated(c.ang))
				var want_spd: float = clampf(rem * 0.85, 30.0, 145.0)
				var throttle: float = clampf((want_spd - fwd) / 70.0, -0.8, 0.5)
				var steer: float = clampf(ang_err / 0.45, -1.0, 1.0)
				var res: Dictionary = CarPhysics.step(c.vel, c.ang, throttle, steer, false, 160.0, c.accel * 0.65, c.handling, dt, 0.0, 1.0)
				c.vel = res["vel"]
				c.ang = res["ang"]
				c.braking = throttle < -0.1
				_amb_move_car(c, c.vel * dt)

	# Araçların birbirinin içinden geçmemesi için yumuşak ayırma
	for i in range(_meetup.size()):
		for j in range(i + 1, _meetup.size()):
			var a := _meetup[i]; var b := _meetup[j]
			if a.finished and b.finished and a.vel.length() < 8.0 and b.vel.length() < 8.0: continue
			var hit := CarPhysics.contact(a.pos, a.ang, a.half_len, a.half_wid, b.pos, b.ang, b.half_len, b.half_wid)
			if bool(hit["hit"]):
				var push: Vector2 = hit["normal"] * (float(hit["depth"]) * 0.52)
				a.pos += push; b.pos -= push

	if all_parked or _amb_timer > 180.0:
		_amb_phase = AmbPhase.PARKED
		_amb_timer = randf_range(9.0, 13.0)

func _amb_move_car(c: RaceCar, step: Vector2) -> void:
	if absf(c.lateral) < _amb_path.half - 20.0:
		c.pos += step
		return
	if not _amb_is_wall(Vector2(c.pos.x + step.x, c.pos.y)): c.pos.x += step.x
	else: c.vel.x *= -0.25
	if not _amb_is_wall(Vector2(c.pos.x, c.pos.y + step.y)): c.pos.y += step.y
	else: c.vel.y *= -0.25

func organizer_pos() -> Vector2:
	if _path == null: return Vector2.ZERO
	var n: Vector2 = _path.normal_at(_start_s)
	var side: Vector2 = n if n.y <= 0.0 else -n
	return start_pos() + side * (_path.half + 28.0)

static func organizer_look() -> Dictionary:
	return {
		"skin": "#d6a47c", "hair": "#1d181a", "style": "short",
		"beard": "goatee", "hat": "cap", "hatc": "#e0463a", "glasses": "shades",
		"top": "racing", "shirt": "#262a38", "accent": "#f2c230",
		"pants": "#223044", "shoe": "#e84a3c"
	}

func path() -> RacePath:
	return _path

func start_pos() -> Vector2:
	return _path.point_at(_start_s)

func meetup_cars() -> Array[RaceCar]:
	return _meetup

func _build_marks() -> void:
	_arrows.clear()
	_signs.clear()
	if _track: return
	var s: float = 0.0
	var in_turn := false
	while s < _path.length:
		var k: float = _path.curve_at(s)
		var turning: bool = absf(k) > 0.003
		if turning and not in_turn:
			for back in [150.0, 215.0]:
				_arrows.append({"pos": _path.point_at(s - back), "ang": _path.tangent_at(s - back).angle(), "turn": signf(k)})
			# Levhalar virajın dış kenarına dizilir.
			for f in [0.2, 0.5, 0.8]:
				var sp: float = s + f * PI * 0.5 * RacePath.CORNER_RADIUS
				_signs.append({"pos": _path.point_at(sp) - _path.normal_at(sp) * signf(k) * 84.0, "turn": signf(k), "ang": _path.tangent_at(sp).angle()})
		in_turn = turning
		s += 8.0

func draw_ground(ci: CanvasItem) -> void:
	# Damalı start/bitiş çizgisi
	if _ses != null and _ses.drag != null:
		_draw_strip(ci, _ses.drag)
		return
	ci.draw_set_transform(start_pos(), _path.tangent_at(_start_s).angle(), Vector2.ONE)
	for col in range(0 if _painted else 2):
		for row in range(int(_path.half / 4.0)):
			ci.draw_rect(Rect2(-8.0 + col * 8.0, -_path.half + row * 8.0, 8.0, 8.0), Color("#f4f0e6") if (col + row) % 2 == 0 else Color("#17181d"))
	# Grid kutuları
	for i in range(_slots):
		var x: float = 40.0 - RaceSession.grid_back(i)
		var y: float = RaceSession.grid_side(i, _path)
		ci.draw_rect(Rect2(x - 4.0, y - 22.0, 3.0, 44.0), Color(0.96, 0.94, 0.88, 0.75))
		ci.draw_rect(Rect2(x - 22.0, y - 22.0, 18.0, 3.0), Color(0.96, 0.94, 0.88, 0.75))
		ci.draw_rect(Rect2(x - 22.0, y + 19.0, 18.0, 3.0), Color(0.96, 0.94, 0.88, 0.75))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Viraj öncesi yön okları
	for a in _arrows:
		ci.draw_set_transform(a["pos"], a["ang"], Vector2(1.0, float(a["turn"])))
		var c := Color(0.98, 0.80, 0.24, 0.72)
		ci.draw_rect(Rect2(-22.0, -4.0, 26.0, 7.0), c)
		ci.draw_rect(Rect2(-3.0, 3.0, 7.0, 11.0), c)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-9.0, 14.0), Vector2(10.0, 14.0), Vector2(0.5, 25.0)]), c)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _ses != null and _ses.pit != null: _draw_box(ci, _ses.pit)

## Oyuncunun pit kutusu: köşeleri işaretli yer; pit gerekince girişte oklar yanar.
func _draw_box(ci: CanvasItem, p: PitStop) -> void:
	var c: Vector2 = PitStop.box_pos(p.ses.me.box)
	var hot: bool = not p.needs(p.ses.me).is_empty()
	var on: bool = fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.42
	var col := Color("#36f5ff") if not hot or on else Color("#f5c83a")
	ci.draw_rect(Rect2(c - Vector2(50, 26), Vector2(100, 52)), Color(col, 0.16))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var k: Vector2 = c + Vector2(50.0 * sx, 26.0 * sy)
			ci.draw_rect(Rect2(k - Vector2(16.0 if sx > 0.0 else 0.0, 4.0 if sy > 0.0 else 0.0), Vector2(16, 4)), col)
			ci.draw_rect(Rect2(k - Vector2(4.0 if sx > 0.0 else 0.0, 14.0 if sy > 0.0 else 0.0), Vector2(4, 14)), col)
	if not hot: return
	var way: PackedVector2Array = p.entry_arrows()
	for i in range(way.size() - 1):
		if int(Time.get_ticks_msec() / 160) % way.size() == i: continue
		ci.draw_set_transform(way[i], (way[i + 1] - way[i]).angle(), Vector2.ONE)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-10, -13), Vector2(-2, -13), Vector2(11, 0), Vector2(-2, 13), Vector2(-10, 13), Vector2(3, 0)]), Color("#f5c83a"))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Drag şeritleri: start çizgisi, bitiş daması ve her 60 metrede bir işaret.
func _draw_strip(ci: CanvasItem, d: DragRun) -> void:
	var o: Vector2 = start_pos()
	var h: float = _path.half - 10.0
	for lane in [-1.0, 1.0]:
		var y: float = o.y + lane * float(DragRun.STRIPS[d.kind]["lane"])
		ci.draw_rect(Rect2(o.x + 30.0, y - 24.0, 4, 48), Color("#f4f0e6"))
		ci.draw_rect(Rect2(o.x + 38.0, y - 24.0, 2, 48), Color("#f4f0e6"))
		for k in range(5): ci.draw_rect(Rect2(o.x - 64.0 + k * 14.0, y - 13.0, 9, 4), Color(0.06, 0.05, 0.08, 0.35)); ci.draw_rect(Rect2(o.x - 64.0 + k * 14.0, y + 9.0, 9, 4), Color(0.06, 0.05, 0.08, 0.35))
	var x: float = 0.0
	while x < d.dist: ci.draw_rect(Rect2(roundf(o.x + 40.0 + x), o.y - 1.0, 22, 3), Color(0.96, 0.82, 0.24, 0.75)); x += 44.0
	var every: float = d.dist / 4.0 if d.mile else 720.0 # milin çeyrekleri ya da her 60 metre
	for m in range(1, int(d.dist / every) + 1):
		for s in [-1.0, 1.0]: ci.draw_rect(Rect2(o.x + 34.0 + m * every, o.y + s * h - 6.0, 4, 12), Color("#e0463a"))
	for col in range(2):
		for row in range(int(h * 2.0 / 8.0)): ci.draw_rect(Rect2(o.x + 34.0 + d.dist + col * 8.0, o.y - h + row * 8.0, 8, 8), Color("#f4f0e6") if (col + row) % 2 == 0 else Color("#17181d"))

## Start ağacı: yanan lambalar DragRun.lights ile gelir.
func draw_tree(ci: CanvasItem, p: Vector2) -> void:
	var tex: Texture2D = Catalog.get_sprite("tr_xmas")
	var o: Vector2 = p - Vector2(24, 120)
	if tex: ci.draw_texture_rect(tex, Rect2(o, Vector2(48, 124)), false)
	if _ses == null or _ses.drag == null: return
	var n: int = _ses.drag.lights
	for r in range(6):
		var on: bool = (r == 0 and n >= 1 and n < 5) or (r in [1, 2, 3] and n == r + 1) or (r == 4 and n >= 5) or (r == 5 and n == 6)
		if not on: continue
		for k in range(2):
			if r == 5 and k == 0: continue
			if r == 4 and n == 6 and k == 1: continue
			var c: Color = [Color("#ffffff"), Color("#ffc83a"), Color("#ffc83a"), Color("#ffc83a"), Color("#3eff6b"), Color("#ff3b30")][r]
			var q: Vector2 = o + Vector2(14.0 + k * 20.0, 18.0 + r * 14.4)
			ci.draw_rect(Rect2(q - Vector2(9, 9), Vector2(18, 18)), Color(c, 0.28)); ci.draw_rect(Rect2(q - Vector2(4, 6), Vector2(8, 12)), c); ci.draw_rect(Rect2(q - Vector2(6, 4), Vector2(12, 8)), c)

func add_signs(draw_list: Array) -> void:
	if _ses != null and _ses.drag != null:
		draw_list.append({"y": start_pos().y + 4.0, "type": "race_tree", "pos": start_pos() + Vector2(78, 4)})
		for s in [-1.0, 1.0]:
			var q: Vector2 = start_pos() + Vector2(42.0 + _ses.drag.dist, s * (_path.half - 2.0))
			draw_list.append({"y": q.y + 6.0, "type": "race_flag", "pos": q})
		return
	for sg in _signs:
		draw_list.append({"y": float(sg["pos"].y) + 6.0, "type": "race_sign", "sign": sg})
	for d in [-1.0, 1.0]:
		var side: Vector2 = _path.normal_at(_start_s) * d
		# Ekranın altındaki direk uzun olduğu için yolu kapatmasın diye dışarı alınır.
		var p: Vector2 = start_pos() + side * (_path.half + (72.0 if side.y > 0.5 else 16.0))
		draw_list.append({"y": p.y + 6.0, "type": "race_flag", "pos": p})
	if _ses == null and not _track and _path != null:
		var op: Vector2 = organizer_pos()
		draw_list.append({"y": op.y + 4.0, "type": "race_organizer", "pos": op})

func draw_organizer(ci: CanvasItem, pos: Vector2, clock: float) -> void:
	ci.draw_circle(pos + Vector2(0, 4), 10.0, Color(0.08, 0.05, 0.04, 0.34))
	var tex: Texture2D = PersonArt.tex(organizer_look(), "s", int(clock * 2.0), false)
	if tex: ci.draw_texture_rect(tex, Rect2((pos + Vector2(0, 4) - PersonArt.FOOT).round(), PersonArt.DRAW), false)
	# Elinde sallanan küçük damalı start bayrağı
	var wave: float = sin(clock * 5.0) * 2.0
	var fx: float = pos.x + 11.0; var fy: float = pos.y - 26.0 + wave
	ci.draw_line(Vector2(fx, pos.y - 8.0), Vector2(fx, fy), Color("#d9d5c8"), 2.0)
	for cx in range(3):
		for cy in range(2):
			ci.draw_rect(Rect2(fx + 1.0 + cx * 4.0, fy + cy * 4.0, 4.0, 4.0), Color("#f4f0e6") if (cx + cy) % 2 == 0 else Color("#17181d"))
	UiKit.draw_text(ci, pos + Vector2(-90.0, -52.0), Loc.t("Yarış Organizatörü"), 16, Color("#ffd98a"), HORIZONTAL_ALIGNMENT_CENTER, 180, Color("#17181d"))

## Dönülecek yönü gösteren sarı-siyah ok levhası. Okun yönü ekrandaki gidişe göre seçilir.
func draw_sign(ci: CanvasItem, sg: Dictionary) -> void:
	var p: Vector2 = sg["pos"]
	ci.draw_rect(Rect2(p.x - 2.0, p.y - 10.0, 4.0, 16.0), Color("#4a4e58"))
	ci.draw_rect(Rect2(p.x - 14.0, p.y - 32.0, 28.0, 22.0), Color("#17181d"))
	ci.draw_rect(Rect2(p.x - 12.0, p.y - 30.0, 24.0, 18.0), Color("#f2c22e"))
	var c := p + Vector2(0.0, -21.0)
	var dir := Vector2.RIGHT.rotated(snappedf(float(sg["ang"]) + float(sg["turn"]) * PI * 0.25, PI * 0.25))
	var up := Vector2(-dir.y, dir.x)
	for off in [-5.0, 2.0]:
		var o: Vector2 = c + dir * off
		ci.draw_polyline(PackedVector2Array([o - dir * 2.0 + up * 6.0, o + dir * 4.0, o - dir * 2.0 - up * 6.0]), Color("#17181d"), 3.0)

func draw_flag(ci: CanvasItem, p: Vector2, clock: float) -> void:
	ci.draw_rect(Rect2(p.x - 6.0, p.y - 2.0, 12.0, 7.0), Color("#2a2d36"))
	ci.draw_rect(Rect2(p.x - 1.5, p.y - 62.0, 3.0, 62.0), Color("#c9ced8"))
	for cx in range(5):
		var wave: float = roundf(sin(clock * 5.0 + float(cx) * 0.9) * 2.0)
		for cy in range(4):
			ci.draw_rect(Rect2(p.x + 2.0 + cx * 5.0, p.y - 62.0 + cy * 5.0 + wave, 5.0, 5.0), Color("#f4f0e6") if (cx + cy) % 2 == 0 else Color("#17181d"))

## Pro drag paraşütü: arabanın arkasında, ipli ve çizgili.
static func draw_chute(ci: CanvasItem, car_w: float) -> void:
	var x: float = -car_w * 0.5
	var puff: float = sin(Time.get_ticks_msec() * 0.02) * 2.0
	for s in [-1.0, 0.0, 1.0]: ci.draw_line(Vector2(x, 0), Vector2(x - 42.0, s * 14.0), Color("#f4f0e6"), 2.0)
	for k in range(6): ci.draw_rect(Rect2(x - 54.0 - absf(float(k) - 2.5) * -2.0, -21.0 - puff + float(k) * (7.0 + puff / 3.0), 14, 7.0 + puff / 3.0), Color("#e0463a") if k % 2 == 0 else Color("#f4f0e6"))

func draw_car(ci: CanvasItem, c: RaceCar, label: bool) -> void:
	var tex: Texture2D = PixelArt.paint(c.sprite, c.paint)
	if tex == null: return
	ci.draw_set_transform(c.pos, c.ang, Vector2.ONE)
	if c.nitro_on:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-30, -5), Vector2(-54 - randf() * 14.0, 0), Vector2(-30, 5)]), Color("#36f5ff"))
	if c.chute: draw_chute(ci, c.size.x)
	ci.draw_texture_rect(tex, Rect2(-c.size * 0.5, c.size), false)
	if c.braking and c.size.x == CAR_W and c.hook == 0.55:
		ci.draw_rect(Rect2(-CAR_W * 0.5, -13.0, 4, 7), Color("#ff2424"))
		ci.draw_rect(Rect2(-CAR_W * 0.5, 6.0, 4, 7), Color("#ff2424"))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if c.number > 0 and c.size.x == CAR_W and c.hook == 0.55: draw_number(ci, c.pos, c.ang, c.number, c.neon)
	if label:
		var dy: float = -30.0
		# Yatay grid'de arka sıranın adı öndekinin adına binmesin.
		if _path != null and c.progress < -100.0 and absf(_path.tangent_at(_start_s).x) > 0.7:
			dy = 38.0 if _path.normal_at(_start_s).y * c.lateral > 0.0 else -48.0
		UiKit.draw_text(ci, c.pos + Vector2(-100, dy), Loc.t(c.name), 16, c.neon.lightened(0.35), HORIZONTAL_ALIGNMENT_CENTER, 200, Color("#17181d"))

## Kapı numarası: tavanda beyaz yuvarlak ve takım renginde şerit.
static var _plates: Dictionary = {}
func draw_number(ci: CanvasItem, pos: Vector2, ang: float, n: int, team: Color) -> void:
	if not _plates.has(n):
		var im := Image.create(13, 13, false, Image.FORMAT_RGBA8)
		for y in range(13):
			for x in range(13):
				var d: float = Vector2(x - 6, y - 6).length()
				if d <= 6.3: im.set_pixel(x, y, Color("#17181d") if d > 5.2 else Color("#f7f4ea"))
		var t := str(n)
		PixelFont.blit(im, t, 7 - PixelFont.width(t, "small") / 2, 4, Color("#17181d"), "small")
		_plates[n] = ImageTexture.create_from_image(im)
	ci.draw_set_transform(pos, ang, Vector2.ONE)
	ci.draw_rect(Rect2(-29, -3, 14, 6), team); ci.draw_rect(Rect2(20, -3, 11, 6), team)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_texture_rect(_plates[n], Rect2(pos.round() - Vector2(13, 13), Vector2(26, 26)), false) # numara hep dik okunur
