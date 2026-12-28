class_name RaceView
extends RefCounted
## Yarışın dünyadaki görüntüsü: start çizgisi, asfalt okları, viraj levhaları,
## diğer sahnelerden yarış sokağına doğru süren gece konvoyu ve yol kenarına sıralı park eden araçlar.
## WorldStage kendi çizim katmanlarında bu fonksiyonları çağırır.

const CAR_W: float = 80.0
const CAR_H: float = 48.0
const T: float = 32.0
const TURN_R: float = 44.0

## Yarışın yapılmadığı çevre sahnelerde (20:35-21:12) yarışçıların yarış bölgesine sürüş rotaları (karo).
const TRANSIT_LANES := {
	"home_yard->valley_highway": [[45.0, 13.1], [19.1, 13.1], [19.1, 31.0]],
	"home_yard->town_center": [[20.9, 31.0], [20.9, 14.8], [45.0, 14.8]],
	"home_yard->industrial_zone": [[20.9, 31.0], [20.9, 14.8], [45.0, 14.8]],
	"town_center->valley_highway": [[-3.0, 22.8], [31.1, 22.8], [31.1, 47.0]],
	"town_center->industrial_zone": [[-3.0, 22.8], [67.0, 22.8]],
	"industrial_zone->valley_highway": [[-3.0, 15.8], [7.1, 15.8], [7.1, 29.8], [31.1, 29.8], [31.1, 47.0]],
	"industrial_zone->town_center": [[69.0, 14.1], [-3.0, 14.1]],
	"valley_highway->town_center": [[61.0, 17.1], [26.1, 17.1], [26.1, -3.0]],
	"valley_highway->industrial_zone": [[7.1, -3.0], [7.1, 18.8], [54.9, 18.8], [54.9, -3.0]],
	"hurdalik->industrial_zone": [[55.0, 15.0], [-3.0, 15.0]],
	"hurdalik->town_center": [[55.0, 15.0], [-3.0, 15.0]],
	"hurdalik->valley_highway": [[55.0, 15.0], [-3.0, 15.0]]
}

## Yarış sahnesine komşu sahnelerden giriş yolları (harita dışından asfalta bağlanır; sahnede pat diye spawn olmaz).
const ARRIVAL_ENTRIES := {
	"valley_highway": [
		[[7.1, -3.0], [7.1, 9.0]],
		[[26.1, -3.0], [26.1, 9.0]],
		[[54.9, -3.0], [54.9, 18.0], [50.0, 18.0]]
	],
	"industrial_zone": [
		[[-3.0, 15.8], [8.0, 15.8]],
		[[32.9, 47.0], [32.9, 29.0]],
		[[69.0, 14.1], [58.0, 14.1]]
	],
	"town_center": [
		[[-3.0, 22.8], [8.0, 22.8]],
		[[31.1, 47.0], [31.1, 22.0]],
		[[67.0, 21.1], [56.0, 21.1]]
	]
}

var _key: String = ""
var _path: RacePath = null
var _start_s: float = 0.0
var _arrows: Array[Dictionary] = []   ## {pos, ang}
var _signs: Array[Dictionary] = []    ## {pos, turn, ang, red_white}
var _barriers: Array[Dictionary] = [] ## {pos, ang, len}: pist layout dallarını kapatan kırmızı-beyaz bariyerler
var _route_id: String = ""
var _scene_id: String = ""
var _meetup: Array[RaceCar] = []
var _track := false                    ## Pist: çizgi, bordür ve levhalar zeminde hazır
var _slots: int = 4
var _ses: RaceSession = null
var _painted := true                  ## Start çizgisi zemine boyalı mı?
var _transit_only := false            ## Komşu sahneden yarış bölgesine konvoy geçişi

## Her gece aracının geliş/park/konvoy durumu: [{car, pts, seg, delay, active, done, park_ang, speed}]
var _convoy: Array[Dictionary] = []

## Sahnede gösterilecek yarışı ya da komşu sahne yarış konvoyunu hazırlar; yoksa false döner.
func sync(session: RaceSession, scene_id: String) -> bool:
	var race: Dictionary = {}
	_ses = session if session.is_running() else null
	_transit_only = false

	if session.is_running():
		race = session.setup
	elif Underground.is_meetup_live(scene_id):
		race = GameState.s["nightRace"]
	else:
		# Diğer sahnelerde akşam 20:35-21:12 arasında yarışçılar yarış sokağına doğru sürerek geçer
		var nr: Dictionary = GameState.s.get("nightRace", {})
		var target_scene: String = str(nr.get("scene", ""))
		var mins: float = float(GameState.s.get("timeMinutes", 0.0))
		var tkey: String = "%s->%s" % [scene_id, target_scene]
		if not nr.is_empty() and not bool(nr.get("completedTonight", false)) and target_scene != "" and target_scene != scene_id and TRANSIT_LANES.has(tkey) and mins >= 20.0 * 60.0 + 35.0 and mins <= 21.0 * 60.0 + 12.0:
			_transit_only = true
			var key_t: String = "transit|%s|%s|%d" % [scene_id, target_scene, int(GameState.s["totalDays"])]
			if key_t != _key:
				_key = key_t
				_path = null
				_track = false
				_arrows.clear()
				_signs.clear()
				_barriers.clear()
				_meetup = RaceSession.make_rivals(nr)
				_setup_transit_convoy(tkey)
			return true

	if race.is_empty():
		_key = ""
		_path = null
		_meetup.clear()
		_convoy.clear()
		return false

	var key: String = "%s|%s|%s|%s|%s|%s" % [race["scene"], race["routeId"], race.get("reverse", false), race["startS"], GameState.s["totalDays"], "run" if session.is_running() else "meet"]
	if key != _key:
		_key = key
		_route_id = str(race["routeId"])
		_scene_id = str(race["scene"])
		_start_s = float(race["startS"])
		_path = session.path if session.is_running() else RacePath.of_route(Underground.get_route(_route_id), bool(race.get("reverse", false)))
		_track = str(race.get("kind", "")) in ["track", "practice", "motor"]
		_slots = (race["rivals"].size() + 1 if str(race["mode"]) == "race" else 0) if _track else 4
		_painted = _track and _route_id != "pist_dogu"
		_build_marks()
		_meetup = RaceSession.make_rivals(race)
		_convoy.clear()
		if session.is_running() or _track:
			RaceSession.place_on_grid(_meetup, _path, _start_s)
		else:
			_setup_arrival_and_parking(str(race["scene"]), str(race["routeId"]))
	return true

func is_transit_only() -> bool:
	return _transit_only

## Keskin yol dönüşlerini yumuşak yay yapar (Traffic._round ile aynı yöntem).
static func _round_poly(raw: Array[Vector2]) -> Array[Vector2]:
	if raw.size() < 3: return raw
	var out: Array[Vector2] = [raw[0]]
	for i in range(1, raw.size() - 1):
		var a := raw[i] + (raw[i - 1] - raw[i]).limit_length(TURN_R)
		var b := raw[i] + (raw[i + 1] - raw[i]).limit_length(TURN_R)
		for k in range(6):
			var u: float = float(k) / 5.0
			out.append(a.lerp(raw[i], u).lerp(raw[i].lerp(b, u), u))
	out.append(raw[-1])
	return out

## Komşu sahnede harita dışından girip yarış sokağının portalına doğru süren konvoy.
func _setup_transit_convoy(tkey: String) -> void:
	_convoy.clear()
	var raw: Array[Vector2] = []
	for q in TRANSIT_LANES[tkey]:
		raw.append(Vector2(float(q[0]), float(q[1])) * T)
	var pts: Array[Vector2] = _round_poly(raw)
	if pts.size() < 2: return
	var start_ang: float = (pts[1] - pts[0]).angle()
	for i in range(_meetup.size()):
		var c := _meetup[i]
		c.pos = pts[0]
		c.ang = start_ang
		c.vel = Vector2.ZERO
		c.braking = false
		c.nitro_on = false
		c.finished = false
		_convoy.append({
			"car": c, "pts": pts, "seg": 1,
			"delay": 1.0 + float(i) * 2.4,
			"active": false, "done": false,
			"is_transit": true,
			"park_ang": start_ang,
			"speed": 152.0 + float(i % 2) * 12.0
		})

## Yarış sahnesinde araçlar komşu sahne girişlerinden sürüp gelir ve yol kenarına tek sıra park eder.
func _setup_arrival_and_parking(scene_id: String, route_id: String) -> void:
	_convoy.clear()
	if _path == null or _meetup.is_empty(): return

	# Park sırası: organizatörün durduğu kenarın karşısında, yolun kenarına düzgün tek sıra
	var n0: Vector2 = _path.normal_at(_start_s)
	var org_side: float = 1.0 if n0.y <= 0.0 else -1.0
	var park_side: float = -org_side
	var park_lat: float = park_side * (_path.half - 18.0)

	var entries: Array = ARRIVAL_ENTRIES.get(scene_id, [])
	# Vadi alt rotalarında yalnızca o rotaya doğrudan bağlanan girişleri kullan
	if scene_id == "valley_highway" and route_id == "vadi_bati":
		entries = [ARRIVAL_ENTRIES["valley_highway"][0], ARRIVAL_ENTRIES["valley_highway"][1]]
	elif scene_id == "valley_highway" and route_id == "vadi_dogu":
		entries = [ARRIVAL_ENTRIES["valley_highway"][1], ARRIVAL_ENTRIES["valley_highway"][2]]

	# Oyuncu 21:10'dan sonra sahneye girdiyse araçlar zaten gelip kenara park etmiş durumda olur
	var already_arrived: bool = float(GameState.s.get("timeMinutes", 0.0)) >= float(Underground.RACE_OPEN_MINUTE) + 10.0

	for i in range(_meetup.size()):
		var c := _meetup[i]
		# Düz start çizgisi çevresinde yol kenarına düzenli tek sıra dizil (viraja taşmaz)
		var park_s: float = fposmod(_start_s + 40.0 - float(i) * 92.0, _path.length)
		var park_pos: Vector2 = _path.point_at(park_s) + _path.normal_at(park_s) * park_lat
		var park_ang: float = _path.tangent_at(park_s).angle()

		if already_arrived or entries.is_empty():
			c.pos = park_pos
			c.ang = park_ang
			c.vel = Vector2.ZERO
			c.braking = false
			c.nitro_on = false
			c.finished = true
			_convoy.append({
				"car": c, "pts": [park_pos], "seg": 1,
				"delay": 0.0, "active": true, "done": true,
				"is_transit": false, "park_ang": park_ang, "speed": 0.0
			})
			continue

		# 1) Komşu sahne girişini yumuşak yayla ana yola bağla (_round_poly SADECE seyrek giriş köşelerine uygulanır!)
		var ent_raw: Array[Vector2] = []
		var ent: Array = entries[i % entries.size()]
		for q in ent:
			ent_raw.append(Vector2(float(q[0]), float(q[1])) * T)
		var join_pt: Vector2 = ent_raw[-1]
		var join_s: float = _path.nearest_s(join_pt)
		var arc: float = fposmod(park_s - join_s, _path.length)
		if arc < 140.0:
			arc += _path.length
		# Girişin son noktası ile yola birleşim köşesini tek hamlede yumuşat
		var merge_s: float = join_s + 64.0
		var merge_pt: Vector2 = _path.point_at(merge_s)
		ent_raw.append(merge_pt)
		var pts: Array[Vector2] = _round_poly(ent_raw)

		# 2) Ana yolun kendisi zaten yumuşak yaylıdır; doğrudan örnekle (asla yeniden _round_poly yapma!)
		var d: float = 96.0
		while d < arc - 28.0:
			var s_cur: float = join_s + d
			var rem: float = arc - d
			# Son 240 px'te şerit ortasından yol kenarına yumuşak S eğrisiyle yanaş
			var lat_u: float = clampf(1.0 - rem / 240.0, 0.0, 1.0)
			lat_u = lat_u * lat_u * (3.0 - 2.0 * lat_u)
			var p_on: Vector2 = _path.point_at(s_cur) + _path.normal_at(s_cur) * (park_lat * lat_u)
			if pts.is_empty() or pts[-1].distance_to(p_on) > 22.0:
				pts.append(p_on)
			d += 40.0
		pts.append(park_pos)

		c.pos = pts[0]
		c.ang = (pts[1] - pts[0]).angle() if pts.size() > 1 else park_ang
		c.vel = Vector2.ZERO
		c.braking = false
		c.nitro_on = false
		c.finished = false
		_convoy.append({
			"car": c, "pts": pts, "seg": 1,
			"delay": 0.8 + float(i) * 2.8,
			"active": false, "done": false,
			"is_transit": false, "park_ang": park_ang,
			"speed": 146.0 + float(i % 2) * 8.0
		})

func _remaining_dist(pts: Array[Vector2], seg: int, pos: Vector2) -> float:
	if seg >= pts.size(): return 0.0
	var total: float = pos.distance_to(pts[seg])
	for k in range(seg, pts.size() - 1):
		total += pts[k].distance_to(pts[k + 1])
	return total

## İleri bakış noktası: araç burnunu yolun ~56 px ilerisine çevirerek gerçekçi ve sarsıntısız döner.
func _lookahead_point(pts: Array[Vector2], seg: int, pos: Vector2, look: float) -> Vector2:
	if seg >= pts.size(): return pts[-1]
	var cur := pos
	var left: float = look
	for k in range(seg, pts.size()):
		var d: float = cur.distance_to(pts[k])
		if d >= left and d > 0.01:
			return cur.lerp(pts[k], left / d)
		left -= d
		cur = pts[k]
	return pts[-1]

func step_ambient(delta: float) -> void:
	if _convoy.is_empty() or _track or _ses != null: return
	var dt: float = minf(delta, 0.05)

	for st in _convoy:
		var c: RaceCar = st["car"]
		if bool(st["done"]):
			c.vel = Vector2.ZERO
			c.braking = false
			c.nitro_on = false
			continue
		if not bool(st["active"]):
			st["delay"] = float(st["delay"]) - dt
			if float(st["delay"]) > 0.0: continue
			st["active"] = true

		var pts: Array[Vector2] = st["pts"]
		var seg: int = int(st["seg"])
		while seg < pts.size() - 1 and c.pos.distance_to(pts[seg]) < 26.0:
			seg += 1
		st["seg"] = seg
		var rem: float = _remaining_dist(pts, seg, c.pos)
		if seg >= pts.size() or rem < 10.0:
			st["done"] = true
			c.vel = Vector2.ZERO
			c.braking = false
			c.finished = true
			if not bool(st["is_transit"]):
				c.pos = pts[-1]
				c.ang = float(st["park_ang"])
			continue

		var aim_pt: Vector2 = _lookahead_point(pts, seg, c.pos, 52.0 if rem > 70.0 else maxf(16.0, rem))
		var to_aim: Vector2 = aim_pt - c.pos
		var want_ang: float = to_aim.angle() if to_aim.length_squared() > 1.0 else c.ang
		var turn_err: float = absf(wrapf(want_ang - c.ang, -PI, PI))

		var cruise: float = float(st["speed"])
		# Keskin dönüşte gerçek araba gibi yavaşla
		var corner_mul: float = clampf(1.0 - turn_err * 0.45, 0.48, 1.0)
		var want_spd: float = cruise * corner_mul

		var fwd: Vector2 = Vector2.RIGHT.rotated(c.ang)
		# Öndeki başka bir hareketli konvoy aracına yaklaşırken takip mesafesini koru
		var stuck_t: float = float(st.get("stuck", 0.0))
		if stuck_t < 2.2:
			for other in _convoy:
				if other == st or not bool(other["active"]) or bool(other["done"]): continue
				var oc: RaceCar = other["car"]
				var rel: Vector2 = oc.pos - c.pos
				var dist: float = rel.length()
				var ahead: float = rel.dot(fwd)
				var side: float = absf(rel.cross(fwd))
				if dist < 105.0 and ahead > 20.0 and side < 28.0:
					if Vector2.RIGHT.rotated(oc.ang).dot(fwd) < -0.3: continue
					var ahead_spd: float = oc.vel.length()
					want_spd = minf(want_spd, maxf(0.0, ahead_spd if dist > 76.0 else 0.0))
		st["stuck"] = (stuck_t + dt) if c.vel.length() < 6.0 else 0.0
		if stuck_t > 3.5: st["stuck"] = 0.0

		if not bool(st["is_transit"]) and rem < 220.0:
			want_spd = minf(want_spd, clampf(rem * 0.72, 24.0, cruise))

		var cur_spd: float = c.vel.length()
		var accel_rate: float = 210.0 if want_spd < cur_spd else 145.0
		var new_spd: float = move_toward(cur_spd, want_spd, accel_rate * dt)
		c.braking = (want_spd + 12.0 < cur_spd) and cur_spd > 18.0
		# Araç yalnızca direksiyonun döndüğü hızla döner ve hep burnunun baktığı yöne gider (asla yan/ters kaymaz!)
		var max_turn: float = clampf(new_spd / 32.0, 1.8, 5.2) * dt
		var ang_diff: float = wrapf(want_ang - c.ang, -PI, PI)
		c.ang += clampf(ang_diff, -max_turn, max_turn)
		if not bool(st["is_transit"]) and rem < 45.0:
			c.ang = lerp_angle(c.ang, float(st["park_ang"]), minf(1.0, dt * 4.0))
		var move_dir: Vector2 = Vector2.RIGHT.rotated(c.ang)
		c.vel = move_dir * new_spd
		c.pos += c.vel * dt

func organizer_pos() -> Vector2:
	if _path == null or _transit_only: return Vector2.ZERO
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
	return _path.point_at(_start_s) if _path != null else Vector2.ZERO

## Yalnızca sahneye giriş yapmış (harita dışında beklemeyen ve transit'ten çıkmamış) araçları döndürür.
func meetup_cars() -> Array[RaceCar]:
	if _convoy.is_empty(): return _meetup
	var out: Array[RaceCar] = []
	for st in _convoy:
		if not bool(st["active"]): continue
		if bool(st["is_transit"]) and bool(st["done"]): continue
		out.append(st["car"])
	return out

func _build_marks() -> void:
	_arrows.clear()
	_signs.clear()
	_barriers.clear()
	if _path == null: return
	if _ses != null and _ses.drag != null: return
	var s: float = 0.0
	var in_turn := false
	var turn_thresh: float = 0.0028 if _track else 0.003
	var sign_off: float = (_path.half + 24.0) if _track else 84.0
	while s < _path.length:
		var k: float = _path.curve_at(s)
		var turning: bool = absf(k) > turn_thresh
		if turning and not in_turn:
			if not _track:
				for back in [150.0, 215.0]:
					_arrows.append({"pos": _path.point_at(s - back), "ang": _path.tangent_at(s - back).angle(), "turn": signf(k)})
			# Levhalar virajın dış kenarına dizilir (pistte kırmızı-beyaz yönlendirme tabelası!).
			for f in [0.18, 0.5, 0.82]:
				var sp: float = s + f * PI * 0.5 * RacePath.CORNER_RADIUS
				_signs.append({"pos": _path.point_at(sp) - _path.normal_at(sp) * signf(k) * sign_off, "turn": signf(k), "ang": _path.tangent_at(sp).angle(), "red_white": _track})
		in_turn = turning
		s += 8.0
	if _track:
		_build_track_barriers()

## Aktif pist layout'unun kullanmadığı yan bağlantıları gerçek pistlerdeki gibi kırmızı-beyaz bariyerlerle kapatır.
func _build_track_barriers() -> void:
	var fam: String = _route_id.split("_")[0]
	for r in Catalog.RACE_ROUTES:
		if str(r.get("scene", "")) != _scene_id: continue
		var rid: String = str(r.get("id", ""))
		if rid == _route_id or rid.split("_")[0] != fam: continue
		var other := RacePath.of_route(r)
		var n: int = other.pts.size()
		if n < 8: continue
		for i in range(0, n, 2):
			var p_cur: Vector2 = other.pts[i]
			var p_prev: Vector2 = other.pts[posmod(i - 4, n)]
			var d_cur: float = _min_dist_to_active(p_cur)
			var d_prev: float = _min_dist_to_active(p_prev)
			# Bir ucu aktif pistin içinde, diğer ucu kullanılmayan yan kola çıkıyorsa o kavşak ağzına bariyer koy!
			var crossing_out: bool = d_prev < _path.half * 0.72 and d_cur >= _path.half + 26.0 and d_cur <= _path.half + 125.0
			var crossing_in: bool = d_cur < _path.half * 0.72 and d_prev >= _path.half + 26.0 and d_prev <= _path.half + 125.0
			if not (crossing_out or crossing_in): continue
			var bpos: Vector2 = p_prev.lerp(p_cur, 0.52)
			# Aktif pistin içine taşmasın, tam kenar ağzında dursun
			if _min_dist_to_active(bpos) < _path.half + 8.0:
				bpos = p_cur if crossing_out else p_prev
			var too_close := false
			for ex in _barriers:
				if (ex["pos"] as Vector2).distance_to(bpos) < 120.0:
					too_close = true; break
			if too_close: continue
			var branch_dir: Vector2 = (p_cur - p_prev).normalized()
			var perp_ang: float = Vector2(-branch_dir.y, branch_dir.x).angle()
			_barriers.append({"pos": bpos, "ang": perp_ang, "len": minf(152.0, _path.half * 1.9)})

func _min_dist_to_active(pt: Vector2) -> float:
	var best: float = INF
	var pts: Array[Vector2] = _path.pts
	for i in range(0, pts.size(), 3):
		var d: float = pt.distance_squared_to(pts[i])
		if d < best: best = d
	return sqrt(best)

func draw_ground(ci: CanvasItem) -> void:
	if _transit_only or _path == null: return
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
	if _transit_only or _path == null: return
	if _ses != null and _ses.drag != null:
		draw_list.append({"y": start_pos().y + 4.0, "type": "race_tree", "pos": start_pos() + Vector2(78, 4)})
		for s in [-1.0, 1.0]:
			var q: Vector2 = start_pos() + Vector2(42.0 + _ses.drag.dist, s * (_path.half - 2.0))
			draw_list.append({"y": q.y + 6.0, "type": "race_flag", "pos": q})
		return
	for br in _barriers:
		draw_list.append({"y": float(br["pos"].y) + 8.0, "type": "race_barrier", "barrier": br})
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
	# Elinde sallanan piksel sanat damalı start bayrağı
	var hflag: Texture2D = FxArt.frame("prop_hand_flag", int(clock * 6.0))
	if hflag:
		var hsz := hflag.get_size() * 2.0
		var bob: float = roundf(sin(clock * 5.0) * 1.5)
		ci.draw_texture_rect(hflag, Rect2((pos + Vector2(8.0, -34.0 + bob)).round(), hsz), false)
	else:
		var wave: float = sin(clock * 5.0) * 2.0
		var fx: float = pos.x + 11.0; var fy: float = pos.y - 26.0 + wave
		ci.draw_line(Vector2(fx, pos.y - 8.0), Vector2(fx, fy), Color("#d9d5c8"), 2.0)
		for cx in range(3):
			for cy in range(2):
				ci.draw_rect(Rect2(fx + 1.0 + cx * 4.0, fy + cy * 4.0, 4.0, 4.0), Color("#f4f0e6") if (cx + cy) % 2 == 0 else Color("#17181d"))
	UiKit.draw_text(ci, pos + Vector2(-90.0, -52.0), Loc.t("Yarış Organizatörü"), 16, Color("#ffd98a"), HORIZONTAL_ALIGNMENT_CENTER, 180, Color("#17181d"))

## Dönülecek yönü gösteren levha: sokakta sarı-siyah, pistte kırmızı-beyaz yönlendirme tabelası.
func draw_sign(ci: CanvasItem, sg: Dictionary) -> void:
	var p: Vector2 = sg["pos"]
	var rw: bool = bool(sg.get("red_white", false))
	ci.draw_rect(Rect2(p.x - 2.0, p.y - 10.0, 4.0, 16.0), Color("#4a4e58"))
	if rw:
		ci.draw_rect(Rect2(p.x - 18.0, p.y - 34.0, 36.0, 24.0), Color("#23150e"))
		ci.draw_rect(Rect2(p.x - 16.0, p.y - 32.0, 32.0, 20.0), Color("#c43c30"))
		var c := p + Vector2(0.0, -22.0)
		var dir := Vector2.RIGHT.rotated(snappedf(float(sg["ang"]) + float(sg["turn"]) * PI * 0.25, PI * 0.25))
		var up := Vector2(-dir.y, dir.x)
		for off in [-7.0, 0.0, 7.0]:
			var o: Vector2 = c + dir * off
			ci.draw_polyline(PackedVector2Array([o - dir * 3.0 + up * 6.5, o + dir * 3.5, o - dir * 3.0 - up * 6.5]), Color("#efe8d8"), 3.0)
		return
	ci.draw_rect(Rect2(p.x - 14.0, p.y - 32.0, 28.0, 22.0), Color("#17181d"))
	ci.draw_rect(Rect2(p.x - 12.0, p.y - 30.0, 24.0, 18.0), Color("#f2c22e"))
	var c := p + Vector2(0.0, -21.0)
	var dir := Vector2.RIGHT.rotated(snappedf(float(sg["ang"]) + float(sg["turn"]) * PI * 0.25, PI * 0.25))
	var up := Vector2(-dir.y, dir.x)
	for off in [-5.0, 2.0]:
		var o: Vector2 = c + dir * off
		ci.draw_polyline(PackedVector2Array([o - dir * 2.0 + up * 6.0, o + dir * 4.0, o - dir * 2.0 - up * 6.0]), Color("#17181d"), 3.0)

## Kullanılmayan pist kolunu kapatan kırmızı-beyaz çizgili yarış bariyerleri.
func draw_barrier(ci: CanvasItem, br: Dictionary) -> void:
	var pos: Vector2 = br["pos"]
	var ang: float = float(br["ang"])
	var blen: float = float(br.get("len", 136.0))
	var segs: int = maxi(4, int(round(blen / 22.0)))
	var seg_w: float = blen / float(segs)
	ci.draw_set_transform(pos, ang, Vector2.ONE)
	# Yere düşen gölge
	ci.draw_rect(Rect2(-blen * 0.5, -2.0, blen, 12.0), Color(0.08, 0.05, 0.04, 0.34))
	# Kırmızı-beyaz modüler pist bariyer blokları
	for i in range(segs):
		var x0: float = -blen * 0.5 + float(i) * seg_w
		var col: Color = Color("#c43c30") if i % 2 == 0 else Color("#efe8d8")
		ci.draw_rect(Rect2(x0, -10.0, seg_w, 16.0), Color("#23150e"))
		ci.draw_rect(Rect2(x0 + 1.5, -8.5, seg_w - 3.0, 13.0), col)
		ci.draw_rect(Rect2(x0 + 1.5, -8.5, seg_w - 3.0, 3.0), col.lightened(0.18))
		ci.draw_rect(Rect2(x0 + 1.5, 1.5, seg_w - 3.0, 3.0), col.darkened(0.22))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func draw_flag(ci: CanvasItem, p: Vector2, clock: float) -> void:
	var ftex: Texture2D = FxArt.frame("prop_race_flag", int(clock * 6.5))
	if ftex:
		var fsz := ftex.get_size() * 2.0
		ci.draw_texture_rect(ftex, Rect2((p + Vector2(-8.0, 4.0 - fsz.y)).round(), fsz), false)
		return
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
		FxArt.draw_exhaust_fx(ci, Vector2(-c.size.x * 0.42, 0.0), true, -1.0, Time.get_ticks_msec() * 0.001)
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
