class_name DragRun
extends RefCounted
## Drag kalkışı: lastik ısıtma, start ağacı, tepki, vites ve düz çizgi. RaceSession "drag" modunda bunu çalıştırır.
## Oyuncu da rakip de aynı hesabı kullanır; fark arabada, tepkide ve vites zamanlamasındadır.

const T: float = 32.0
const STAGE_S: float = 160.0
const STRIPS := {
	"drag": {"from": [20.0, 14.0], "to": [86.0, 14.0], "half": 80.0, "lane": 34.0, "dist": 1440.0},
	"prodrag": {"from": [13.0, 14.0], "to": [148.0, 14.0], "half": 96.0, "lane": 46.0, "dist": 3600.0},
	"mile": {"from": [16.0, 17.0], "to": [250.0, 17.0], "half": 112.0, "lane": 44.0, "dist": 6720.0}
}
const RATIOS := {"drag": [0.26, 0.45, 0.64, 0.83, 1.03], "prodrag": [0.34, 0.58, 0.80, 1.03], "mile": [0.22, 0.38, 0.55, 0.72, 0.90, 1.14]}
const PULL := {"drag": [1.0, 0.80, 0.64, 0.52, 0.43], "prodrag": [1.0, 0.78, 0.62, 0.50], "mile": [1.0, 0.82, 0.68, 0.56, 0.48, 0.42]}
const BURN_SEC: float = 4.2
const HEAT_LO: float = 0.58
const HEAT_HI: float = 0.86
const WALL: float = 24.0     ## Pro arabada çizgiden bu kadar sapınca hız düşer

const MILE_NOS: float = 5.0   ## Çöl mili: tüpte beş saniyelik nitro var
const HOT: float = 0.80       ## Hararet uyarısı
const AIR: float = 0.26       ## Uzun yolda hava direnci: son hızı güç ve nitro belirler

enum Step { BURN, STAGE, TREE, GO }

class Lane:
	var car: RaceCar
	var v: float = 0.0
	var gear: int = 0
	var shown: float = 0.0     ## Göstergedeki devir: vitesten sonra ibre hızla iner
	var heat: float = 0.12
	var hook: float = 0.55
	var box: float = 0.0
	var a0: float = 200.0
	var vmax: float = 300.0
	var lag: float = 0.0
	var react: float = -1.0
	var foul: bool = false
	var nos: float = 0.0
	var nos_on: bool = false
	var goal: float = 0.94
	var wander: float = 0.0
	var side_v: float = 0.0
	var spin: float = 0.0
	var shifts: Array = []
	var temp: float = 0.35     ## Çöl mili: motor ısısı, 1.0 olunca motor kaynar
	var cooked: bool = false

var ses: RaceSession
var kind: String
var dist: float
var step: Step = Step.BURN
var clock: float = 0.0
var lights: int = 0            ## 0 sönük, 1 hazır, 2-4 sarı, 5 yeşil, 6 kırmızı
var lanes: Array[Lane] = []
var me: Lane
var pro: bool = false
var mile: bool = false
var _tree_wait: float = 0.9

static func make_path(id: String) -> RacePath:
	var q: Dictionary = STRIPS[id]
	return RacePath.straight(Vector2(q["from"][0], q["from"][1]) * T, Vector2(q["to"][0], q["to"][1]) * T, q["half"])

func _init(session: RaceSession, id: String) -> void:
	ses = session; kind = id; dist = STRIPS[id]["dist"]; pro = id == "prodrag"; mile = id == "mile"
	_tree_wait = randf_range(0.7, 1.5)
	var drag_mult: float = Difficulty.race_speed_mult("drag")
	for c in ses.cars:
		var l := Lane.new()
		l.car = c
		l.a0 = c.accel * (0.62 if not pro else 0.92); l.vmax = c.max_speed * (1.10 if not pro else 1.0)
		l.nos = (MILE_NOS if mile else 1.5) if c.has_nitro else 0.0
		if mile: l.a0 = c.accel * 0.44; l.temp = randf_range(0.30, 0.38)
		if pro: l.hook = c.hook; l.box = c.gearbox; l.nos = 1.2
		if not c.is_player:
			l.a0 *= drag_mult
			l.vmax *= lerpf(0.92, 1.04, clampf((drag_mult - 0.85) / 0.25, 0.0, 1.0))
			c.reaction += lerpf(0.18, 0.0, clampf((drag_mult - 0.85) / 0.25, 0.0, 1.0))
		c.progress = 0.0; c.lateral = float(STRIPS[id]["lane"]) * (1.0 if c.is_player else -1.0); c.lane = c.lateral
		l.goal = _next_goal(c)
		if c.is_player: me = l
		lanes.append(l)
	_place()

func _next_goal(c: RaceCar) -> float: return minf(0.99, 0.94 + randf_range(-1.0, 1.0) * lerpf(0.16, 0.02, clampf((c.skill - 0.55) / 0.42, 0.0, 1.0)))

func rpm(l: Lane) -> float: return clampf(l.v / (l.vmax * float(RATIOS[kind][l.gear])), 0.0, 1.06)
func gears() -> int: return RATIOS[kind].size()
## Kusursuz vites aralığı; şanzıman geliştikçe genişler.
func window(l: Lane) -> Vector2: return Vector2(0.895 - l.box * 0.012, 0.985)
static func heat_quality(h: float) -> float:
	if h < HEAT_LO: return h / HEAT_LO
	return 1.0 if h <= HEAT_HI else maxf(0.35, 1.0 - (h - HEAT_HI) * 3.0)

func tick(delta: float) -> void:
	clock += delta
	var gas: bool = ses.player.throttle_input > 0.3
	match step:
		Step.BURN:
			me.heat = clampf(me.heat + (0.30 if gas else -0.10) * delta, 0.0, 1.1)
			me.spin = 1.0 if gas else 0.0
			me.shown = lerpf(me.shown, 0.78 if gas else 0.18, 1.0 - exp(-7.0 * delta)); RetroAudio.engine(me.shown, 1.0 if gas else 0.0)
			if gas: Juice.rumble(0.9)
			for l in lanes: if l != me: l.heat = move_toward(l.heat, lerpf(0.42, 0.72, l.car.skill), 0.17 * delta); l.spin = 1.0 if clock < BURN_SEC * 0.7 else 0.0
			if clock >= BURN_SEC: step = Step.STAGE; clock = 0.0; lights = 1; for l in lanes: l.spin = 0.0
		Step.STAGE:
			if clock >= _tree_wait + 0.5: step = Step.TREE; clock = 0.0; lights = 2; RetroAudio.race_beep(false)
		Step.TREE:
			var n: int = 2 + int(clock / 0.5)
			if n > lights and n < 5: lights = n; RetroAudio.race_beep(false)
			if gas and not me.foul:
				me.foul = true; ses.say("ERKEN ÇIKIŞ!", 1.6)
			if clock >= 1.5:
				step = Step.GO; clock = 0.0; lights = 6 if me.foul else 5
				ses.go_green(); RetroAudio.race_beep(true)
		Step.GO:
			for l in lanes: _run(l, delta)
	_place()

func _run(l: Lane, delta: float) -> void:
	var c := l.car
	var mine: bool = c.is_player
	if c.finished:
		l.v = maxf(0.0, l.v - (820.0 if pro else 640.0) * delta)
		l.nos_on = false; c.braking = true
		c.progress += l.v * delta
		_steer(l, delta)
		return
	if l.react < 0.0:
		var go: bool = (ses.player.throttle_input > 0.3 and (not l.foul or clock > 0.75)) if mine else clock >= c.reaction
		if not go: return
		l.react = clock
		if mine and not l.foul: ses.say("KUSURSUZ KALKIŞ!" if clock < 0.20 else Loc.f("Tepki %.2f sn", [clock]), 1.3)
		if mine: l.v = 26.0 if clock < 0.20 and not l.foul else 0.0
	l.lag = maxf(0.0, l.lag - delta)
	var r := rpm(l)
	l.shown = r if r >= l.shown else maxf(r, lerpf(l.shown, r - 0.05, 1.0 - exp(-16.0 * delta)))
	var gas: float = clampf(ses.player.throttle_input, 0.0, 1.0) if mine else 1.0
	if mine:
		if Input.is_action_just_pressed("handbrake") or Input.is_action_just_pressed("interact"): shift(l)
		l.nos_on = l.nos > 0.0 and Input.is_action_pressed("nitro") and gas > 0.3
	else:
		# Rastgele drag rakip hatası (patinaj / vites kaçırma)
		if c.crash_armed and c.progress >= c.crash_min_prog and l.gear >= 1:
			c.crash_armed = false
			l.lag = 0.72
			l.spin = 1.0
			l.v *= 0.84
			RetroAudio.crash()
			ses.say(Loc.f("%s patinaja düştü!", [c.name]), 2.0)
		if r >= l.goal: shift(l)
		var cool: float = lerpf(0.70, 0.93, c.skill)
		l.nos_on = l.nos > 0.0 and l.gear >= 2 and c.skill > 0.66 and (not mile or l.temp < (cool if l.nos_on else cool - 0.16))
	if mine: RetroAudio.engine(l.shown, gas if l.lag <= 0.0 else 0.0, l.gear)
	var a: float = 0.0
	if l.lag <= 0.0 and r < 1.0:
		a = l.a0 * float(PULL[kind][l.gear]) * (0.72 + 0.28 * sin(clampf(r, 0.0, 1.0) * PI * 0.62)) * (1.0 - 0.30 * pow(l.v / l.vmax, 2.0)) * gas
		if l.gear == 0:
			var grip: float = clampf(l.hook + 0.36 * heat_quality(l.heat), 0.4, 1.0)
			a *= lerpf(0.42, 1.0, grip); l.spin = 1.0 - grip
		else: l.spin = 0.0
	if mile: a = _heat_up(l, a, gas, r, delta)
	if l.nos_on:
		a *= 1.38; l.nos = maxf(0.0, l.nos - delta)
	if mile: a -= l.a0 * AIR * pow(l.v / l.vmax, 2.0)
	if r >= 1.0: l.v -= 20.0 * delta # devir kesici
	if gas < 0.1: l.v -= 60.0 * delta
	l.v = maxf(0.0, l.v + a * delta)
	c.nitro_on = l.nos_on
	_steer(l, delta)
	c.progress += l.v * delta
	if c.progress >= dist:
		c.finished = true
		c.finish_time = clock - (c.progress - dist) / maxf(l.v, 1.0)
		c.best_lap = c.finish_time - l.react
		c.trap = l.v

## Çöl sıcağı: nitro ve kesicide bağıran motor ısınır. Kaynayan motor soğuyana kadar gücünün yarısını verir.
func _heat_up(l: Lane, a: float, gas: float, r: float, delta: float) -> float:
	if l.cooked: l.nos_on = false
	l.temp += (0.215 if l.nos_on else (0.13 if r > 0.985 else (0.012 if gas > 0.3 else -0.16) - 0.052 * l.temp)) * delta
	l.temp = maxf(0.2, l.temp)
	if not l.cooked and l.temp >= 1.0:
		l.cooked = true
		if l.car.is_player: ses.say("MOTOR KAYNADI!", 1.6); RetroAudio.race_beep(false)
	elif l.cooked and l.temp < 0.82: l.cooked = false
	if l.cooked: l.nos_on = false; l.temp -= 0.06 * delta; return a * 0.45
	return a

func shift(l: Lane) -> void:
	if l.gear >= gears() - 1 or l.lag > 0.0: return
	var r := rpm(l)
	var w := window(l)
	var q: int = 2 if r >= w.x and r <= w.y else (1 if r >= 0.80 else 0)
	l.gear += 1
	l.lag = float([0.38, 0.22, 0.12][q]) * (1.0 - 0.12 * l.box)
	if q == 2: l.v += 9.0 if pro else 5.0
	l.shifts.append(q)
	if l.car.is_player:
		ses.player.feel_shift(Vector2.RIGHT, [0.7, 1.1, 1.5][q], l.gear)
		ses.say(["KÖTÜ VİTES", "İYİ VİTES", "KUSURSUZ VİTES!"][q], 0.7)
	else: l.goal = _next_goal(l.car)

## Pro araba düz durmak istemez: burnu gezer, oyuncu direksiyonla toplar.
func _steer(l: Lane, delta: float) -> void:
	if not pro: return
	var c := l.car
	l.wander += delta
	var push: float = (sin(l.wander * 2.3 + float(c.number)) + 0.6 * sin(l.wander * 4.1)) * lerpf(150.0, 70.0, clampf(l.hook + float(l.gear) * 0.08, 0.0, 1.0)) * clampf(l.v / 240.0, 0.0, 1.0)
	var hand: float = 0.0
	if c.is_player: hand = clampf(Binds.steer() + ses.player.touch_vector.x, -1.0, 1.0) * 330.0
	else: hand = clampf((c.lane - c.lateral) * 9.0 - l.side_v * 2.0, -260.0, 260.0)
	l.side_v = (l.side_v + (push + hand) * delta) * (1.0 - 2.2 * delta)
	c.lateral = clampf(c.lateral + l.side_v * delta, c.lane - 40.0, c.lane + 40.0)
	if absf(c.lateral - c.lane) > WALL and not c.finished:
		l.v *= 1.0 - 0.34 * delta
		if c.is_player and ses.message_time <= 0.0: ses.say("DÜZ TUT!", 0.4)

func _place() -> void:
	for l in lanes:
		var c := l.car
		c.pos = ses.path.point_at(ses.start_s + c.progress) + ses.path.normal_at(ses.start_s) * c.lateral
		c.ang = clampf(l.side_v * 0.0022, -0.12, 0.12)
		c.vel = Vector2(l.v, l.side_v)
		c.spin = l.spin
		c.chute = pro and c.finished and l.v > 60.0
		if mile and l.v > 170.0 and Engine.get_physics_frames() % 4 == 0: ses.player.drift_smoke_emitted.emit(c.pos + Vector2(-34.0, randf_range(-16.0, 16.0)), true)
		if mile and l.cooked and Engine.get_physics_frames() % 5 == 0: ses.player.drift_smoke_emitted.emit(c.pos + Vector2(24.0, randf_range(-8.0, 8.0)), false)
		if l.spin > 0.25 and Engine.get_physics_frames() % 3 == 0: ses.player.drift_smoke_emitted.emit(c.pos + Vector2(-26.0, randf_range(-12.0, 12.0)), false)

## Rakip de bitirsin diye kısa süre beklenir; bitiremeyenin derecesi hızından hesaplanır.
func over() -> bool:
	if not me.car.finished and clock < (45.0 if mile else 25.0): return false
	var all: bool = lanes.all(func(l: Lane) -> bool: return l.car.finished)
	if not all and clock < me.car.finish_time + 1.8: return false
	for l in lanes:
		if l.car.finished or l == me: continue
		l.car.finished = true
		l.car.finish_time = clock + (dist - l.car.progress) / maxf(l.v, 120.0)
		l.car.best_lap = l.car.finish_time - maxf(l.react, 0.0)
		l.car.trap = l.v
	return true
