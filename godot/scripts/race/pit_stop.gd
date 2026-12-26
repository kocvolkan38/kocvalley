class_name PitStop
extends RefCounted
## Uzun pist yarışlarının pit kuralları: lastik, yakıt, hasar ve yağmur; pit yolu, kutular ve ekibin işi.
## Oyuncu kutusuna girince called sinyali bir mini oyun ister; oyun ne kadar kısa sürerse araba o kadar çabuk çıkar.
## Rakipler aynı kurallarla yıpranır ve ihtiyaç duyunca kendi kutularına girer.

signal called(game: String, title: String)

const T: float = 32.0
const LANE := Rect2(20.9 * T, 6.9 * T, 25.2 * T, 3.8 * T)     ## hız sınırı olan yol
const APRON := Rect2(16.4 * T, 6.6 * T, 38.2 * T, 5.2 * T)    ## giriş ve çıkış dahil: burada pistten çıkmış sayılmaz
const LIMIT: float = 150.0
const BOX_X: float = 23.2
const BOX_STEP: float = 4.125
const BOXES: int = 6
const LOW: float = 0.32       ## Bu seviyenin altında ekip pite çağırır

enum Phase { DRIVE, GLIDE, WORK, LEAVE }

var ses: RaceSession
var east: bool = true          ## Yarış yönü: ana düzlükte sağa mı gidiliyor?
var tire_laps: float = 4.0
var fuel_laps: float = 5.0
var rain_at: float = -1.0      ## Yağmurun başlayacağı an (lider turu); -1 = kuru yarış
var raining: bool = false
var phase: Phase = Phase.DRIVE
var last_stop: float = 0.0
var _entry_s: float = 0.0
var _timer: float = 0.0
var _from := Vector2.ZERO
var _from_ang: float = 0.0
var _hits: int = 0
var _warned: Dictionary = {}

static func box_pos(i: int) -> Vector2: return Vector2(BOX_X + BOX_STEP * i, 8.75) * T

func _init(session: RaceSession, rules: Dictionary) -> void:
	ses = session
	tire_laps = float(rules.get("tire", 4.0)); fuel_laps = float(rules.get("fuel", 5.0)); rain_at = float(rules.get("rain", -1.0))
	east = ses.path.tangent_at(ses.start_s).x > 0.0
	var i: int = 0
	for c in ses.cars:
		c.box = BOXES - 1 if c.is_player else i
		if not c.is_player:
			i += 1
			c.pit_at = randf_range(0.20, 0.36)
	_entry_s = ses.path.nearest_s(_lane_points(0)[0])
	_hits = ses.player.hit_count

# --- Yıpranma ----------------------------------------------------------------
func wear(c: RaceCar, delta: float) -> void:
	var laps: float = c.vel.length() * delta / ses.path.length
	var hard: float = 1.0 + clampf((absf(c.slip) - 40.0) / 140.0, 0.0, 0.8)
	if raining and not c.wet: hard *= 1.25
	c.tire = maxf(0.0, c.tire - laps / tire_laps * hard)
	c.fuel = maxf(0.0, c.fuel - laps / fuel_laps * (1.35 if c.nitro_on else 1.0))
	var g: float = lerpf(0.60, 1.0, smoothstep(0.0, 0.40, c.tire)) * (1.0 - 0.22 * c.damage)
	var top: float = lerpf(0.82, 1.0, smoothstep(0.0, 0.30, c.tire)) * (1.0 - 0.20 * c.damage)
	if c.tire <= 0.0: top *= 0.72
	if c.fuel <= 0.0: top *= 0.42
	if raining and not c.wet: g *= 0.70; top *= 0.93
	c.grip = g; c.top = top

func needs(c: RaceCar) -> Array[String]:
	var out: Array[String] = []
	if c.tire < LOW: out.append("tire")
	if c.fuel < 1.15 / fuel_laps: out.append("fuel")
	if c.damage > 0.5: out.append("damage")
	if raining and not c.wet: out.append("rain")
	return out

static func need_text(id: String) -> String:
	return {"tire": "LASTİK BİTİYOR", "fuel": "YAKIT AZALDI", "damage": "ARABA HASARLI", "rain": "YAĞMUR LASTİĞİ GEREK"}[id]

func laps_left(c: RaceCar) -> float: return float(ses.laps) - c.progress / ses.path.length

func serve(c: RaceCar) -> void:
	c.tire = 1.0; c.fuel = 1.0; c.damage = 0.0; c.wet = raining; c.stops += 1

func tick(_delta: float) -> void:
	if rain_at < 0.0 or raining: return
	var lead: float = 0.0
	for c in ses.cars: lead = maxf(lead, c.progress)
	if lead / ses.path.length < rain_at: return
	raining = true
	ses.say("YAĞMUR BAŞLADI!", 2.4)
	RetroAudio.race_beep(false)

# --- Pit yolu ----------------------------------------------------------------
func _lane_points(box: int) -> PackedVector2Array:
	var bx: float = BOX_X + BOX_STEP * box
	var raw: Array = [[17.7, 16.2], [18.7, 12.6], [20.4, 10.5], [21.6, 9.95], [bx - 2.2, 9.9], [bx - 1.0, 9.1], [bx, 8.75], [bx + 1.0, 9.1], [bx + 2.2, 9.9], [46.6, 9.95], [49.3, 11.0], [54.0, 13.2]]
	if not east: raw = [[54.0, 13.2], [49.4, 11.2], [46.6, 9.95], [bx + 2.2, 9.9], [bx + 1.0, 9.1], [bx, 8.75], [bx - 1.0, 9.1], [bx - 2.2, 9.9], [21.6, 9.95], [20.2, 10.7], [18.6, 12.8], [17.6, 17.0]]
	var out := PackedVector2Array()
	for q in raw:
		var p := Vector2(q[0], q[1]) * T
		if out.size() > 0 and out.size() < 9 and (p.x - out[-1].x) * (1.0 if east else -1.0) <= 0.0: continue
		out.append(p)
	return out

func entry_arrows() -> PackedVector2Array:
	var pts := _lane_points(0 if east else BOXES - 1).slice(0, 4)
	var out := PackedVector2Array()
	for i in range(pts.size() - 1): out.append(pts[i]); out.append(pts[i].lerp(pts[i + 1], 0.5))
	out.append(pts[-1])
	return out

## Köşeleri yumuşatılmış pit çizgisi.
func route_for(c: RaceCar) -> PackedVector2Array:
	var pts := _lane_points(c.box)
	pts.insert(0, c.pos)
	for k in range(2):
		var q := PackedVector2Array([pts[0]])
		for i in range(pts.size() - 1): q.append(pts[i].lerp(pts[i + 1], 0.25)); q.append(pts[i].lerp(pts[i + 1], 0.75))
		q.append(pts[-1])
		pts = q
	return pts

func at_entry(c: RaceCar) -> bool:
	return fposmod(ses.start_s + c.progress - _entry_s + 60.0, ses.path.length) < 60.0

## Rakip pitteyse onu pit çizgisinde yürütür ve true döner.
func drive_rival(c: RaceCar, delta: float) -> bool:
	if c.pit_route.is_empty():
		if c.finished or laps_left(c) < 0.9 or not at_entry(c): return false
		if c.tire > c.pit_at and c.fuel > 1.1 / fuel_laps and not (raining and not c.wet and laps_left(c) > 1.6): return false
		c.pit_route = route_for(c); c.pit_i = 0; c.pit_wait = -1.0; c.pit_hold = 0.0
	if c.pit_wait > 0.0:
		c.vel = Vector2.ZERO
		c.pit_wait -= delta
		if c.pit_wait <= 0.0: c.pit_wait = 0.0; serve(c)
		return true
	var limit: float = LIMIT if LANE.has_point(c.pos) else 210.0
	var spd: float = move_toward(c.vel.length(), limit, c.accel * 1.1 * delta)
	var bp: Vector2 = box_pos(c.box)
	if c.pit_wait < 0.0: spd = minf(spd, maxf(26.0, c.pos.distance_to(bp) * 2.4)) if c.pos.distance_to(bp) < 70.0 else spd
	# Öndekine yanaşmaz; ama yol açılmazsa sonsuza dek de beklemez.
	if c.pit_hold < 1.6:
		for o in ses.cars:
			var gap: Vector2 = o.pos - c.pos
			if o != c and gap.length() < 76.0 and gap.normalized().dot(Vector2.RIGHT.rotated(c.ang)) > 0.86:
				spd = minf(spd, o.vel.length() * 0.9); c.pit_hold += delta; break
	var left: float = spd * delta
	var was := c.pos
	while left > 0.0 and c.pit_i < c.pit_route.size():
		var to: Vector2 = c.pit_route[c.pit_i]
		var d: float = c.pos.distance_to(to)
		if d > left: c.pos = c.pos.move_toward(to, left); left = 0.0
		else: c.pos = to; left -= d; c.pit_i += 1
	var step := c.pos - was
	c.vel = step / maxf(delta, 0.0001)
	if step.length() > 0.05: c.ang = lerp_angle(c.ang, step.angle(), 1.0 - exp(-12.0 * delta))
	if c.pit_wait < 0.0 and c.pos.distance_to(bp) < 9.0: c.pit_wait = lerpf(7.5, 3.6, c.skill) * randf_range(0.85, 1.25)
	if c.pit_i >= c.pit_route.size():
		c.pit_route = PackedVector2Array(); c.lane = c.lateral
	return true

# --- Oyuncu ------------------------------------------------------------------
func busy() -> bool: return phase == Phase.GLIDE or phase == Phase.WORK

func tick_player(delta: float) -> void:
	var me := ses.me
	var pl := ses.player
	if pl.hit_count != _hits:
		_hits = pl.hit_count
		me.damage = minf(1.0, me.damage + clampf(pl.last_impact * 0.0011, 0.05, 0.28))
	var before: float = me.tire
	wear(me, delta)
	if before > 0.0 and me.tire <= 0.0: ses.say("LASTİK PATLADI!", 2.0); RetroAudio.crash()
	for n in needs(me):
		if not _warned.has(n) and laps_left(me) > 0.8:
			_warned[n] = true
			ses.say(need_text(n), 1.8); RetroAudio.race_beep(false)
	var inside: bool = LANE.has_point(me.pos)
	pl.speed_cap = LIMIT if inside else INF
	pl.grip_mult = me.grip
	match phase:
		Phase.DRIVE:
			if inside and not me.finished and absf(me.pos.x - box_pos(me.box).x) < 30.0:
				phase = Phase.GLIDE; _timer = 0.0; _from = me.pos; _from_ang = me.ang
				pl.drive_locked = true; pl.velocity = Vector2.ZERO
		Phase.GLIDE:
			_timer += delta
			var k: float = smoothstep(0.0, 0.45, _timer)
			me.pos = _from.lerp(box_pos(me.box), k)
			me.ang = lerp_angle(_from_ang, 0.0 if east else PI, k)
			pl.set_world_pos(me.pos)
			GameState.s["vehicleAngle"] = me.ang; GameState.s["playerX"] = me.pos.x; GameState.s["playerY"] = me.pos.y
			if k >= 1.0:
				phase = Phase.WORK; _timer = 0.0
				RetroAudio.wrench()
				called.emit(_pick_game(), "Pit stop")
		Phase.WORK: _timer += delta
		Phase.LEAVE:
			if not APRON.has_point(me.pos): phase = Phase.DRIVE

## İhtiyaca uyan işlerden biri; bir önceki pitte gelen oyun tekrar gelmez.
func _pick_game() -> String:
	var me := ses.me
	var pool: Array = []
	if me.tire < 0.6 or (raining and not me.wet): pool.append_array(MiniGames.PIT_TIRE)
	if me.fuel < 0.5: pool.append_array(MiniGames.PIT_FUEL)
	if me.damage > 0.25: pool.append_array(MiniGames.PIT_DAMAGE)
	if pool.size() < 2: pool.append_array(MiniGames.PIT_ANY)
	return MiniGames.pick_from("pit", pool)

## Ekibin işi bitti: araba kutudan fırlar.
func done() -> void:
	if phase != Phase.WORK: return
	last_stop = _timer
	serve(ses.me)
	_warned.clear()
	phase = Phase.LEAVE
	ses.player.drive_locked = false
	ses.player.boost_launch(80.0)
	ses.say(Loc.f("PİT %.1f sn!", [last_stop]), 1.8)
	RetroAudio.race_beep(true)
