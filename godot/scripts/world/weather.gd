class_name Weather
extends RefCounted
## Günün havası. Her gün kendi tohumundan aynı havayı üretir; kayda bir şey yazılmaz.
## rain() yağmurun şiddeti, wet() yerin ıslaklığıdır: yağmur dindikten sonra su birikintileri yavaşça kurur.

const CHANCE := {"spring": 0.42, "summer": 0.14, "autumn": 0.50, "winter": 0.22}
const RAMP := 25.0          ## Yağmurun açılıp kapanma süresi, oyun dakikası
const DRY := 150.0          ## Birikintilerin kuruma süresi
static var force: float = -1.0   ## Deneme için: 0..1 arası değer havayı sabitler

static var _key: String = ""
static var _spells: Array = []   ## [başlangıç, bitiş, şiddet]

static func spells() -> Array:
	var s: Dictionary = GameState.s
	var key: String = "%s_%s" % [s.get("totalDays", 1), s.get("season", "spring")]
	if key == _key: return _spells
	_key = key; _spells = []
	for c in Story.data()["events"]:   # yağmurlu olay günü hava da yağmurludur
		if c["id"] == "e_yagmur" and c["season"] == s.get("season") and int(c["day"]) == int(s.get("day", 0)): _spells.append([380.0, 780.0, 0.8]); return _spells
	var rng := RandomNumberGenerator.new(); rng.seed = hash("hava" + key)
	if int(s.get("totalDays", 1)) > 1 and rng.randf() < float(CHANCE.get(str(s.get("season", "spring")), 0.3)):
		var at: float = rng.randf_range(420.0, 1150.0)
		_spells.append([at, at + rng.randf_range(110.0, 330.0), rng.randf_range(0.55, 1.0)])
		if rng.randf() < 0.3: at = _spells[0][1] + rng.randf_range(120.0, 260.0); _spells.append([at, at + rng.randf_range(80.0, 200.0), rng.randf_range(0.4, 0.8)])
	return _spells

static func _now() -> float: return float(GameState.s.get("timeMinutes", 420.0))

static func rain() -> float:
	if force >= 0.0: return force
	var best := 0.0; var m := _now()
	for q in spells(): best = maxf(best, float(q[2]) * clampf(minf(m - float(q[0]), float(q[1]) - m) / RAMP, 0.0, 1.0))
	return best

static func wet() -> float:
	if force >= 0.0: return force
	var best := 0.0; var m := _now()
	for q in spells():
		if m < float(q[0]): continue
		best = maxf(best, minf(1.0, (m - float(q[0])) / 45.0) if m <= float(q[1]) else 1.0 - (m - float(q[1])) / DRY)
	return clampf(best, 0.0, 1.0)

static func is_raining() -> bool: return rain() > 0.05
static func rainy_day() -> bool: return not spells().is_empty()
