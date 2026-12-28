class_name Traffic
extends RefCounted
## Bölge trafiği: şeritler, saate göre araba sayısı, takip mesafesi ve kavşakta yol verme.
## Arabalar yollarını birkaç metre önden okur. Karşı karşıya kalan ikiliden biri mutlaka geçer, köşede kilitlenmezler.

const T := 32.0
## Yoldaki arabalar: çoğu aile arabası, arada bir tuner.
const SPRITES := ["v_dogan_mint", "v_sahin", "v_kartal", "v_sahin", "v_taxi", "v_dolmus", "v_pickup", "v_van", "v_hatchback", "v_hatchback", "v_sedan", "v_sedan", "v_suv", "v_classic_coupe", "v_sport",
	"v_peugeot_206", "v_tuner_golf", "v_tuner_civic", "v_tuner_e36", "v_tuner_integra", "v_tuner_ae86", "v_tuner_s15", "v_tuner_eclipse", "v_tuner_supra", "v_tuner_skyline", "v_tuner_charger"]
const COLORS := ["#d9342b", "#2466c4", "#f0be28", "#2f8a4c", "#f0ece4", "#262a34", "#8a36c4", "#e8641c", "#2aa8a8", "#9aa4b2", "#d85488", "#48648c"]
## Şeritler, karo olarak. "L" sol/üst dışarı, "R" sağ/alt dışarı: yol haritanın dışından başlar ve dışında biter.
const LANES := {
	"home_yard": [[[20.9, 99], [20.9, 14.8], [99, 14.8]], [[99, 13.1], [19.1, 13.1], [19.1, 99]]],
	"town_center": [[[-9, 22.8], [99, 22.8]], [[99, 21.1], [-9, 21.1]], [[-9, 22.8], [31.1, 22.8], [31.1, 99]]],
	"industrial_zone": [[[-9, 15.8], [99, 15.8]], [[99, 14.1], [-9, 14.1]], [[-9, 15.8], [7.1, 15.8], [7.1, 29.8], [31.1, 29.8], [31.1, 99]], [[32.9, 99], [32.9, 28.1], [8.9, 28.1], [8.9, 14.1], [-9, 14.1]]],
	"valley_highway": [[[7.1, -9], [7.1, 18.8], [99, 18.8]], [[99, 17.1], [8.9, 17.1], [8.9, -9]], [[26.1, -9], [26.1, 18.8], [54.9, 18.8], [54.9, -9]]]
}
const PER_LANE := {"home_yard": 1, "town_center": 2, "industrial_zone": 2, "valley_highway": 2}
const BODY := 22.0          ## araba gövdesi: ön ve arkada birer daire (80x48 araç ölçüsü)
const CLEAR := 32.0         ## yolumdaki bir gövdeye bundan yakınsa dururum (karşı şerit 54 px olduğundan çakışmaz)
const SEP_LEN := 32.0       ## çarpışma kapsülü yarı uzunluğu
const SEP_WID := 16.0       ## çarpışma kapsülü yarı genişliği
const TURN_R := 44.0        ## köşe yumuşatma payı

var cars: Array[Dictionary] = []
var stage: WorldStage
var _lanes: Array = []
var _next_id: int = 0
var _fill_t: float = 0.0
var _max: int = 0

func _init(s: WorldStage) -> void: stage = s

## Saate göre yolun kalabalığı: akşam seyrelir, gece yarısından sonra neredeyse boşalır.
static func rush(minute: float) -> float:
	var h: float = minute / 60.0
	if h < 7.5: return 0.6
	if h < 19.0: return 1.0
	if h < 21.0: return 0.7
	if h < 24.0: return 0.4
	return 0.2

func target() -> int: return maxi(1, roundi(_max * rush(float(GameState.s["timeMinutes"])))) if _max > 0 else 0

static func color_for(spr: String) -> String:
	if spr in ["v_taxi", "v_dolmus"] or (spr.begins_with("v_tuner_") and randf() < 0.5): return ""   # taksi ve dolmuş kendi renginde kalır
	return COLORS[randi() % COLORS.size()]

func setup(def: Dictionary) -> void:
	cars.clear(); _lanes.clear()
	var edge := Vector2(float(def.get("width", 40)), float(def.get("height", 30))) * T
	for ln in LANES.get(str(def.get("id", "")), []):
		var raw: Array[Vector2] = []
		for q in ln: raw.append(Vector2(-80.0 if q[0] < -5 else (edge.x + 80.0 if q[0] > 90 else q[0] * T), -80.0 if q[1] < -5 else (edge.y + 80.0 if q[1] > 90 else q[1] * T)))
		_lanes.append(_round(raw))
	_max = _lanes.size() * int(PER_LANE.get(str(def.get("id", "")), 0))

## Verilen konuma en yakın gerçek trafik şeridini ve o şerit üstündeki mesafeyi döndürür (çekici vb. için).
func find_nearest_lane(pos: Vector2) -> Dictionary:
	var best := {}
	var best_d2 := INF
	for pts in _lanes:
		if pts.size() < 2: continue
		var cum: Array[float] = [0.0]
		for i in range(pts.size() - 1):
			cum.append(cum[i] + pts[i].distance_to(pts[i + 1]))
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var ab: Vector2 = b - a
			var l2: float = ab.length_squared()
			if l2 < 0.001: continue
			var t: float = clampf((pos - a).dot(ab) / l2, 0.0, 1.0)
			var proj: Vector2 = a + ab * t
			var d2: float = pos.distance_squared_to(proj)
			if d2 < best_d2:
				best_d2 = d2
				best = {"pts": pts, "cum": cum, "s": cum[i] + ab.length() * t, "dist": sqrt(d2)}
	return best

static func sample_lane(pts: Array, cum: Array, s: float) -> Dictionary:
	if pts.size() < 2:
		return {"pos": Vector2.ZERO, "ang": 0.0, "dir": Vector2.RIGHT}
	var total: float = float(cum[cum.size() - 1])
	if s <= 0.0:
		var d0: Vector2 = (pts[1] - pts[0]).normalized()
		return {"pos": pts[0] + d0 * s, "ang": d0.angle(), "dir": d0}
	if s >= total:
		var dn: Vector2 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
		return {"pos": pts[pts.size() - 1] + dn * (s - total), "ang": dn.angle(), "dir": dn}
	for i in range(cum.size() - 1):
		if s <= float(cum[i + 1]) + 0.001:
			var seg: float = maxf(0.001, float(cum[i + 1]) - float(cum[i]))
			var u: float = clampf((s - float(cum[i])) / seg, 0.0, 1.0)
			var d: Vector2 = (pts[i + 1] - pts[i]).normalized()
			return {"pos": pts[i].lerp(pts[i + 1], u), "ang": d.angle(), "dir": d}
	var dl: Vector2 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
	return {"pos": pts[pts.size() - 1], "ang": dl.angle(), "dir": dl}

## Keskin köşeleri yay yapar.
func _round(raw: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = [raw[0]]
	for i in range(1, raw.size() - 1):
		var a := raw[i] + (raw[i - 1] - raw[i]).limit_length(TURN_R); var b := raw[i] + (raw[i + 1] - raw[i]).limit_length(TURN_R)
		for k in range(6):
			var u: float = k / 5.0
			out.append(a.lerp(raw[i], u).lerp(raw[i].lerp(b, u), u))
	out.append(raw[-1])
	return out

## Bölgeye girince yol zaten doludur; araba oyuncunun gözünün önünde belirmez.
func populate(away_from_player: bool = false) -> void:
	cars.clear()
	var gap: float = 700.0 if away_from_player else 170.0
	for n in range(target()):
		var pts: Array[Vector2] = _lanes[n % _lanes.size()]
		for attempt in range(12):
			var seg: int = 1 + randi() % (pts.size() - 1)
			if attempt < 6: seg = [1, pts.size() - 1][attempt % 2]
			var at := pts[seg - 1].lerp(pts[seg], randf_range(0.05, 0.9))
			if at.distance_to(stage.player.world_pos) < gap or not _free(at, 165.0): continue
			_add(pts, seg, at); break

func _free(at: Vector2, gap: float) -> bool:
	for c in cars: if at.distance_to(Vector2(c["x"], c["y"])) < gap: return false
	return true

func _add(pts: Array[Vector2], seg: int, at: Vector2) -> void:
	_next_id += 1
	var spr: String = SPRITES[randi() % SPRITES.size()]; var top: float = randf_range(84.0, 122.0)
	cars.append({"id": _next_id, "pts": pts, "seg": seg, "x": at.x, "y": at.y, "angle": (pts[seg] - pts[seg - 1]).angle(), "speed": top * 0.9, "maxSpeed": top, "sprite": spr, "color": color_for(spr), "wait": 0.0, "pass": 0.0})

## Yolun önümdeki parçası: 14 px aralıkla noktalar.
func _ahead(c: Dictionary, reach: float) -> PackedVector2Array:
	var out := PackedVector2Array(); var pts: Array = c["pts"]; var at := Vector2(c["x"], c["y"]); var seg: int = c["seg"]; var left: float = reach
	while left > 0.0 and seg < pts.size():
		var d: Vector2 = pts[seg] - at; var n: float = d.length()
		if n < 14.0: seg += 1; continue
		at += d / n * 14.0; left -= 14.0; out.append(at)
	return out

static func _body_gap(c: Dictionary, p: Vector2) -> float:
	var at := Vector2(c["x"], c["y"]); var f := Vector2.RIGHT.rotated(c["angle"]) * BODY
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, at - f, at + f))

func step(delta: float) -> void:
	if _lanes.is_empty(): return
	_fill(delta)
	var me: Vector2 = stage.player.world_pos; var driving: bool = str(GameState.s.get("drivingVehicleUid", "")) != ""
	var wet: float = lerpf(1.0, 0.82, Weather.rain())
	var paths: Array[PackedVector2Array] = []
	for c in cars: paths.append(_ahead(c, 84.0 + float(c["speed"]) * 0.55))
	for i in range(cars.size() - 1, -1, -1):
		var c: Dictionary = cars[i]; var pts: Array = c["pts"]; var seg: int = c["seg"]; var at := Vector2(c["x"], c["y"])
		while seg < pts.size() and at.distance_to(pts[seg]) < 10.0: seg += 1
		if seg >= pts.size():   # haritadan çıktı: ya yeniden girer ya da akşam seyrelen trafikten düşer
			cars.remove_at(i); paths.remove_at(i); continue
		c["seg"] = seg
		var fwd: Vector2 = (pts[seg] - at).normalized()
		c["angle"] = lerp_angle(float(c["angle"]), fwd.angle(), minf(1.0, delta * 8.0))
		var near: float = at.distance_to(me)
		if near < 130.0 and float(c["speed"]) > 30.0: RetroAudio.play_traffic_pass(1.0 - near / 130.0)
		var stop: bool = near < (82.0 if driving else 56.0) and ((me - at).normalized().dot(fwd) > 0.25 or near < 48.0)
		c["pass"] = maxf(0.0, float(c["pass"]) - delta)
		# Önündeki aynı şerit aracına çarpma; karşı şerit veya kesişen kavşak kilitlenmesi öncelik sırasıyla çözülür
		var front_block: bool = _car_in_front(i, paths)
		var cross_wait: bool = false
		if not stop and not front_block and float(c["pass"]) <= 0.0:
			cross_wait = _crossing_wait(i, paths)
		var by_car: bool = front_block or cross_wait
		c["wait"] = float(c["wait"]) + delta if by_car else 0.0
		if float(c["wait"]) > 2.0 and not stop:
			# İki araç kavşakta ya da karşı karşıya takılı kaldıysa küçük id öncelik alır, diğeri bekler
			if not front_block or _is_headon_stuck(i):
				c["pass"] = 2.0; c["wait"] = 0.0
				front_block = false; cross_wait = false; by_car = false
		var bend: float = 1.0
		if paths[i].size() > 2: bend = clampf(1.0 - absf(fwd.angle_to(paths[i][-1] - paths[i][-2])) * 0.35, 0.5, 1.0)
		var brake_rate: float = 520.0 if front_block else 320.0
		c["speed"] = move_toward(float(c["speed"]), 0.0 if stop or by_car else float(c["maxSpeed"]) * bend * wet, delta * (brake_rate if stop or by_car else 130.0))
		var nx: float = at.x + fwd.x * float(c["speed"]) * delta
		var ny: float = at.y + fwd.y * float(c["speed"]) * delta
		# Sert çakışma koruması: ileri adım başka bir aracın gövdesine giriyorsa dur (kilitlenmeyi aşma anı hariç)
		if float(c["pass"]) <= 0.0 and _overlaps_any(i, Vector2(nx, ny), float(c["angle"])):
			c["speed"] = 0.0
		else:
			c["x"] = nx; c["y"] = ny

## Aynı şeritte önümde giden veya doğrudan yolumu kapatan bir araç var mı?
## Paralel karşı şeritteki araçlar (yan mesafe >= 34 px) birbirini asla durdurmaz.
func _car_in_front(i: int, paths: Array[PackedVector2Array]) -> bool:
	var c: Dictionary = cars[i]; var at := Vector2(c["x"], c["y"]); var f := Vector2.RIGHT.rotated(float(c["angle"]))
	for j in range(cars.size()):
		if j == i: continue
		var o: Dictionary = cars[j]; var opos := Vector2(o["x"], o["y"])
		var d_center: float = at.distance_to(opos)
		if d_center > 220.0: continue
		var to_o := opos - at
		var ofwd := Vector2.RIGHT.rotated(float(o["angle"]))
		var dir_dot: float = f.dot(ofwd)
		var ahead: float = to_o.dot(f)
		var side: float = absf(to_o.cross(f))
		# Karşı yönden kendi paralel şeridinde gelen araç (şerit aralığı ~54 px) beni ilgilendirmez
		if dir_dot < -0.45 and side >= 34.0:
			continue
		# Aynı yönde hemen önümdeki araç
		if dir_dot > 0.45 and ahead > 4.0 and side < 30.0 and d_center < 96.0:
			return true
		# Kafa kafaya tam aynı çizgide çakışma (yan mesafe < 34 px)
		if dir_dot <= -0.45 and ahead > 4.0 and side < 34.0 and d_center < 86.0:
			return true
		# Aynı yön veya dar dönüşte önümdeki yol çizgisi diğer gövdeye çok yaklaşıyorsa
		if dir_dot > 0.25:
			for k in range(paths[i].size()):
				if _body_gap(o, paths[i][k]) < CLEAR:
					return true
	return false

## İki araç karşılıklı/çapraz takılıp kaldıysa küçük id'li olana geçiş izni verir.
func _is_headon_stuck(i: int) -> bool:
	var c: Dictionary = cars[i]; var at := Vector2(c["x"], c["y"]); var f := Vector2.RIGHT.rotated(float(c["angle"]))
	for j in range(cars.size()):
		if j == i: continue
		var o: Dictionary = cars[j]; var opos := Vector2(o["x"], o["y"])
		if at.distance_to(opos) > 120.0: continue
		var dir_dot: float = f.dot(Vector2.RIGHT.rotated(float(o["angle"])))
		if dir_dot <= 0.25 and float(o["speed"]) < 15.0 and int(c["id"]) < int(o["id"]):
			return true
	return false

## Kesişen kavşakta başka bir araca öncelik vermem gerekiyor mu?
func _crossing_wait(i: int, paths: Array[PackedVector2Array]) -> bool:
	var c: Dictionary = cars[i]; var at := Vector2(c["x"], c["y"]); var f := Vector2.RIGHT.rotated(float(c["angle"]))
	for j in range(cars.size()):
		if j == i: continue
		var o: Dictionary = cars[j]; var opos := Vector2(o["x"], o["y"])
		if at.distance_to(opos) > 220.0: continue
		var ofwd := Vector2.RIGHT.rotated(float(o["angle"]))
		var dir_dot: float = f.dot(ofwd)
		# Aynı yöndeki veya paralel karşı şeritteki araçlar kavşak beklemesine girmez
		if dir_dot > 0.75: continue
		if dir_dot < -0.45 and absf((opos - at).cross(f)) >= 34.0: continue
		if float(o["pass"]) <= 0.0 and int(o["id"]) > int(c["id"]): continue
		for k in range(paths[i].size()):
			for m in range(paths[j].size()):
				if paths[i][k].distance_to(paths[j][m]) < CLEAR: return true
	return false

## İki trafik aracının gövdesi fiziksel olarak üst üste biniyor mu?
func _overlaps_any(i: int, pos: Vector2, ang: float) -> bool:
	var cur := Vector2(cars[i]["x"], cars[i]["y"])
	for j in range(cars.size()):
		if j == i: continue
		var o: Dictionary = cars[j]; var opos := Vector2(o["x"], o["y"])
		if pos.distance_to(opos) > 96.0: continue
		var hit_next := CarPhysics.contact(pos, ang, SEP_LEN, SEP_WID, opos, float(o["angle"]), SEP_LEN, SEP_WID)
		if bool(hit_next["hit"]):
			var hit_cur := CarPhysics.contact(cur, ang, SEP_LEN, SEP_WID, opos, float(o["angle"]), SEP_LEN, SEP_WID)
			# Yeni temas oluşuyorsa veya mevcut iç içe geçme derinleşiyorsa adımı engelle
			if not bool(hit_cur["hit"]) or float(hit_next["depth"]) >= float(hit_cur["depth"]) - 0.1:
				return true
	return false

func _fill(delta: float) -> void:
	_fill_t -= delta
	if _fill_t > 0.0 or cars.size() >= target(): return
	_fill_t = randf_range(1.2, 3.5)
	var pts: Array[Vector2] = _lanes[randi() % _lanes.size()]
	if pts[0].distance_to(stage.player.world_pos) > 110.0 and _free(pts[0], 175.0): _add(pts, 1, pts[0])
