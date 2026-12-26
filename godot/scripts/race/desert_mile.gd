class_name DesertMile
extends RefCounted
## Sarıkum Mili: çölde kapatılmış asfaltta 1 millik yasal drag. Oyunun en büyük yarışı.
##  - İlkbahar ve yazın, mevsimin 13. gününde tek günde koşulur; 12'si hazırlık günüdür. Sonbahar ve kışın yol kapalıdır.
##  - Davetiye: Gece Ligi sezonunu ilk üçte bitiren alır. Davetiye yarışa girince kullanılır; şampiyon sonrakine kendiliğinden çağrılır.
##  - Kasabanın en iyi 15 sürücüsü ve oyuncu: 16'lı eleme, dört düello.
## Durum GameState.s["mile"] içindedir.

const ME := StreetLeague.ME
const SCENE := "sarikum"
const OPEN_SEASONS: Array[String] = ["spring", "summer"]
const PREP_DAY: int = 12
const RACE_DAY: int = 13
const OPEN_MINUTE: float = 600.0
const CLOSE_MINUTE: float = 1320.0
const ENTRY: int = 5000
const PRIZES: Array[int] = [250000, 90000, 35000, 12000]   ## şampiyon, finalist, yarı finalist, çeyrek finalist
const RESPECT: Array[int] = [120, 60, 35, 15]
const STAGES: Array[String] = ["Son 16", "Çeyrek final", "Yarı final", "Final"]
const BASE: float = 1.096     ## Underground.drive_stats'ın standart araca verdiği son hız payı

## top: arabanın son hızı (px/sn). Sıra, güçsüzden güçlüye.
const DRIVERS: Array[Dictionary] = [
	{"id": "c_halil", "name": "Uzun Yol Halil", "modelId": "simsek_gt", "color": "#c9ced8", "neon": "#f4f0e6", "skill": 0.80, "top": 440.0},
	{"id": "d_esma", "name": "Çeyrek Mil Esma", "modelId": "tuner_integra", "color": "#d3392d", "neon": "#ff6b5e", "skill": 0.90, "top": 442.0},
	{"id": "duman_zeki", "name": "Duman Zeki", "modelId": "tuner_s15", "color": "", "neon": "#f5d138", "skill": 0.84, "top": 446.0},
	{"id": "c_nevin", "name": "Kum Saati Nevin", "modelId": "tuner_eclipse", "color": "#3f8f5a", "neon": "#7be07b", "skill": 0.86, "top": 450.0},
	{"id": "nitro_baris", "name": "Nitro Barış", "modelId": "tuner_supra", "color": "", "neon": "#f5d138", "skill": 0.85, "top": 456.0},
	{"id": "firtina_nil", "name": "Fırtına Nil", "modelId": "tuner_wrx", "color": "", "neon": "#3eff6b", "skill": 0.87, "top": 458.0},
	{"id": "d_levent", "name": "Yeşil Işık Levent", "modelId": "tuner_s2000", "color": "#e8e2d4", "neon": "#7be07b", "skill": 0.94, "top": 462.0},
	{"id": "baykus_ersin", "name": "Baykuş Ersin", "modelId": "tuner_skyline", "color": "", "neon": "#36f5ff", "skill": 0.88, "top": 468.0},
	{"id": "neon_ceren", "name": "Neon Ceren", "modelId": "tuner_s15", "color": "", "neon": "#ff42e2", "skill": 0.90, "top": 470.0},
	{"id": "golge_selin", "name": "Gölge Selin", "modelId": "tuner_rx7", "color": "", "neon": "#b038ff", "skill": 0.92, "top": 476.0},
	{"id": "jilet_tekin", "name": "Jilet Tekin", "modelId": "tuner_evo", "color": "", "neon": "#ff3838", "skill": 0.93, "top": 478.0},
	{"id": "makas_leyla", "name": "Makas Leyla", "modelId": "tuner_rx7", "color": "#7d2ae8", "neon": "#b038ff", "skill": 0.94, "top": 484.0},
	{"id": "c_orhan", "name": "Sekiz Silindir Orhan", "modelId": "tuner_charger", "color": "#17181d", "neon": "#f0a030", "skill": 0.90, "top": 490.0},
	{"id": "karayel", "name": "Karayel", "modelId": "tuner_supra", "color": "", "neon": "#36f5ff", "skill": 0.96, "top": 500.0},
	{"id": "c_serap", "name": "Serap", "modelId": "tuner_skyline", "color": "#d9a441", "neon": "#ffd24a", "skill": 0.97, "top": 507.0}
]
const KING := "c_serap"

# --- Durum -------------------------------------------------------------------
static func new_state() -> Dictionary: return {"invite": false, "event": {}, "last_day": 0, "runs": 0, "wins": 0, "best": 0.0, "told": 0}

static func ensure() -> void:
	var st: Variant = GameState.s.get("mile")
	if st is Dictionary and st.has_all(["invite", "event", "last_day", "runs", "wins", "best", "told"]): return
	GameState.s["mile"] = new_state()
	# Davetiye gelmeden önceki kayıtlar: Gece Ligi'nde finale kalan ya da kazanan çağrılıdır.
	var lg: Dictionary = GameState.s.get("league", {})
	if bool(lg.get("champion", false)) or (int(lg.get("tier", 0)) == 2 and str(lg.get("phase", "")) == "final"): GameState.s["mile"]["invite"] = true

static func state() -> Dictionary:
	ensure()
	return GameState.s["mile"]

static func invited() -> bool: return bool(state()["invite"])
static func wins() -> int: return int(state()["wins"])
static func driver(who: String) -> Dictionary:
	for q in DRIVERS: if q["id"] == who: return q
	return {"id": ME, "name": "SEN", "neon": "#36f5ff", "skill": 1.0, "top": 500.0}

## Gece Ligi sonucu: ilk üç davetiye alır. Yeni verildiyse doğru döner.
static func after_league(lg: Dictionary) -> bool:
	if lg.is_empty() or int(lg["tier"]) != 2 or invited(): return false
	var ev: String = str(lg["event"])
	if not (ev in ["final_open", "title_kept", "champion"] or (ev == "season_over" and int(lg["place"]) <= 3)): return false
	state()["invite"] = true
	GameState.notify(Loc.f("Çöl davetiyen geldi! %s", [when_text()]), "good")
	return true

# --- Takvim ------------------------------------------------------------------
static func season() -> String: return str(GameState.s.get("season", "spring"))
static func day() -> int: return int(GameState.s.get("day", 1))
static func road_open() -> bool: return season() in OPEN_SEASONS
static func is_race_day() -> bool: return road_open() and day() == RACE_DAY
static func is_festival() -> bool: return road_open() and day() in [PREP_DAY, RACE_DAY]
## Kalabalık sabah toplanır, gece yarısına kadar dağılmaz.
static func is_crowded() -> bool: return is_festival() and TrackDay.now() >= 480.0 and TrackDay.now() < 1440.0
static func running() -> bool: return not state()["event"].is_empty() and int(state()["event"]["day"]) == TrackDay.today()

## Bugün dahil sıradaki yarış gününe kalan gün.
static func days_left() -> int:
	var n: int = Catalog.DAYS_PER_SEASON
	var at: int = ["spring", "summer", "autumn", "winter"].find(season()) * n + day()
	for k in [0, 1, 4]:
		var d: int = k * n + RACE_DAY - at
		if d > 0 or (d == 0 and int(state()["last_day"]) != TrackDay.today()): return d
	return 0

static func when_text() -> String:
	var n: int = days_left()
	if n == 0: return Loc.t("Sarıkum Mili bugün koşuluyor, 10:00 - 22:00.")
	return Loc.t("Sarıkum Mili yarın koşuluyor.") if n == 1 else Loc.f("Sarıkum Mili'ne %d gün var.", [n])

static func closed_text() -> String: return "Çöl yolu kum fırtınaları yüzünden ilkbahara kadar kapalı."

## Yeni günün duyurusu. Boş metin = duyuru yok.
static func notice() -> String:
	if not road_open(): return ""
	var n: int = days_left()
	if n == 0: return "Bugün büyük gün: Sarıkum Mili! 10:00 - 22:00 arası çöl yolunda."
	if n == 1: return "Çölde kamp kuruldu. Sarıkum Mili yarın; bugün deneme sürüşü yapabilirsin."
	if n in [7, 3] and invited(): return Loc.f("Sarıkum Mili'ne %d gün kaldı. Arabanı hazırla.", [n])
	return ""

# --- Kayıt -------------------------------------------------------------------
static func entry() -> int: return Economy.cost(ENTRY)
static func prizes() -> Array: return Economy.earn_all(PRIZES)

static func problem() -> String:
	if not road_open(): return closed_text()
	if running(): return "" if TrackDay.now() < CLOSE_MINUTE + 120.0 else "Işıklar söndü, program bitti."
	if int(state()["last_day"]) == TrackDay.today(): return "Bu mevsimin mili koşuldu."
	if not invited(): return "Davetiyen yok. Gece Ligi sezonunu ilk üçte bitiren çağrılır."
	if day() != RACE_DAY: return when_text()
	if TrackDay.now() < OPEN_MINUTE: return "Yarışlar 10:00'da başlar."
	if TrackDay.now() >= CLOSE_MINUTE: return "Bugünün yarışı bitti."
	if int(GameState.s["money"]) < entry(): return Loc.f("Giriş için %d TL gerekli!", [entry()])
	return ""

static func practice_problem() -> String:
	if not road_open(): return closed_text()
	if is_race_day() and (running() or int(state()["last_day"]) != TrackDay.today()): return "Yarış günü deneme yok; pist elemelere ayrıldı."
	return "" if TrackDay.now() >= 480.0 and TrackDay.now() < CLOSE_MINUTE else "Deneme sürüşü 08:00 - 22:00 arası yapılır."

## Hazırlık listesi: [başlık, durum yazısı, tamam mı]
static func checklist(v: Dictionary) -> Array:
	if v.is_empty(): return []
	var st: Dictionary = Underground.drive_stats(v)
	var kmh: int = int(float(st["maxSpeed"]) * CarPhysics.KMH)
	var need: int = int(495.0 * CarPhysics.KMH)
	var fuel: float = float(v.get("fuel", 0.0))
	var cond: int = int(v.get("condition", 100.0))
	return [
		["Son hız", Loc.f("%d km/s, finale en az %d gerekir", [kmh, need]), kmh >= need],
		["Hızlanma", Loc.t("Güçlü") if float(st["accel"]) >= 680.0 else Loc.t("Motor ve turbo parçaları tak"), float(st["accel"]) >= 680.0],
		["Nitro", Loc.t("Takılı") if Underground.has_nitro(v) else Loc.t("Takılı değil, bir millik yolda şart"), Underground.has_nitro(v)],
		["Bakım", Loc.f("Durum %%%d, yakıt %d L", [cond, int(fuel)]), cond >= 70 and fuel >= 20.0]
	]

# --- Yarış kurulumu ----------------------------------------------------------
static func _rival(who: String) -> Dictionary:
	var q := driver(who)
	return {"id": q["id"], "name": q["name"], "modelId": q["modelId"], "color": q["color"], "neon": q["neon"], "skill": q["skill"], "number": 10 + DRIVERS.find(q),
		"power": float(q["top"]) / (float(Catalog.CAR_MODEL_MAP[q["modelId"]]["maxSpeed"]) * BASE)}

## Kura: ilk turda oyuncuya listenin alt yarısından biri düşer; Karayel ve Serap tablonun uzak uçlarındadır.
static func new_bracket() -> Dictionary:
	var low: Array = DRIVERS.slice(0, 6).map(func(q: Dictionary) -> String: return q["id"])
	low.shuffle()
	var rest: Array = low.slice(1)
	for q in DRIVERS.slice(6): if not q["id"] in ["karayel", KING]: rest.append(q["id"])
	rest.shuffle()
	var ids: Array = [ME, low[0]] + rest
	ids.insert(6, "karayel")
	ids.append(KING)
	return {"day": TrackDay.today(), "stage": 0, "left": ids, "out": [], "log": []}

static func foe(evt: Dictionary) -> String: return evt["left"][evt["left"].find(ME) ^ 1]

static func next_setup() -> Dictionary:
	if problem() != "": return {}
	var fresh: bool = not running()
	var evt: Dictionary = new_bracket() if fresh else state()["event"]
	return _setup([_rival(foe(evt))], evt, entry() if fresh else 0)

static func practice_setup() -> Dictionary: return _setup([], {}, Economy.cost(300))

static func _setup(rivals: Array, evt: Dictionary, fee: int) -> Dictionary:
	return {"mode": "drag", "strip": "mile", "kind": "mile", "routeId": "", "scene": SCENE, "routeName": "Sarıkum Mili", "laps": 1, "reverse": false,
		"startS": DragRun.STAGE_S, "entryFee": fee, "prizeMoney": 0, "rivals": rivals, "event": evt}

static func line_of(setup: Dictionary) -> String:
	return "Deneme sürüşü" if setup["event"].is_empty() else STAGES[int(setup["event"]["stage"])]

# --- Sonuç -------------------------------------------------------------------
static func strength(who: String) -> float:
	var q := driver(who)
	return pow(float(q["top"]) / 460.0, 14.0) * pow(float(q["skill"]), 4.0)

static func _advance(evt: Dictionary, i_won: bool) -> void:
	var next: Array = []
	var gone: Array = []
	for k in range(0, evt["left"].size(), 2):
		var a: String = evt["left"][k]
		var b: String = evt["left"][k + 1]
		var a_wins: bool = i_won == (a == ME) if ME in [a, b] else randf() < strength(a) / (strength(a) + strength(b))
		next.append(a if a_wins else b); gone.append(b if a_wins else a)
	evt["out"].append(gone)
	evt["left"] = next
	evt["stage"] = int(evt["stage"]) + 1

## Döner: settle_race ile aynı alanlar; ayrıntı "mile" içindedir. rank: 1 şampiyon, 2 finalist, 3 yarı finalist, 4 çeyrek finalist, 5 son 16
static func settle(setup: Dictionary, result: Dictionary) -> Dictionary:
	var st := state()
	var out := {"event": "practice", "record": false, "rank": 9}
	for r in result["rows"]:
		if not bool(r["is_player"]) or float(r["best"]) <= 0.0: continue
		if float(st["best"]) <= 0.0 or float(r["best"]) < float(st["best"]): st["best"] = snappedf(float(r["best"]), 0.001); out["record"] = true
	if setup["event"].is_empty(): return {"money": 0, "respect": 0, "xp": 5, "mile": out}
	var evt: Dictionary = setup["event"]
	var won: bool = int(result["place"]) == 1 and not bool(result["dnf"])
	var stage: int = int(evt["stage"])
	if stage == 0: st["runs"] = int(st["runs"]) + 1; st["invite"] = false
	GameState.s["scenarioFlags"]["raced_mile"] = true
	_advance(evt, won)
	if won and evt["left"].size() > 1:
		st["event"] = evt
		out["event"] = "duel"; out["next"] = STAGES[int(evt["stage"])]; out["foe"] = driver(foe(evt))["name"]; out["bracket"] = evt
		return {"money": 0, "respect": 6, "xp": 40, "mile": out}
	while evt["left"].size() > 1: _advance(evt, false)
	var rank: int = 1 if won else 5 - stage
	out["event"] = "over"; out["rank"] = rank; out["winner"] = driver(evt["left"][0])["name"]; out["bracket"] = evt
	st["event"] = {}; st["last_day"] = TrackDay.today()
	if rank == 1: st["wins"] = int(st["wins"]) + 1; st["invite"] = true
	return {"money": prizes()[rank - 1] if rank <= 4 else 0, "respect": RESPECT[rank - 1] if rank <= 4 else 5, "xp": [900, 450, 260, 140, 60][rank - 1], "mile": out}
