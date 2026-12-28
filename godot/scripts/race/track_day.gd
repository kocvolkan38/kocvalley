class_name TrackDay
extends RefCounted
## Pist günleri: KoçVadisi Pisti'nde gündüz, bir güne sığan yarış programı.
## Üç gün vardır (Halk Günü, Kulüp Kupası, Vadi Pro Serisi). Her günün programı birkaç etaptan oluşur:
## tur yarışı, drift gösterisi, grid yarışı. Etap puanları toplanır; günü birinci bitiren sıradaki günü açar.
## Durum GameState.s["track"] içinde saklanır. Sokak liginden (StreetLeague) bağımsızdır.

const SCENE := "koc_pist"
const ME := StreetLeague.ME
const MY_NUMBER: int = 38
const EVERY: int = 3                    ## Üç günde bir pist günü
const OPEN_MINUTE: int = 9 * 60
const CLOSE_MINUTE: int = 16 * 60       ## Son kayıt
const DUSK_MINUTE: int = 20 * 60        ## Program bundan sonra yürümez
const PRACTICE_FEE: int = 150
const POINTS: Array[int] = [10, 7, 5, 3, 2, 1]
const FINAL_MULT: int = 2

## Bir takım lastiğin ve bir deponun yarışın ne kadarına yettiği.
const PIT_ONE := {"tire": 0.80, "fuel": 0.78}
const PIT_TWO := {"tire": 0.54, "fuel": 0.56}

## Etabın pisti "pool" içinden güne göre seçilir: [rota, ters yön, tur]. Art arda iki pist günü aynı yarış çıkmaz.
const CUPS: Array[Dictionary] = [
	{
		"id": "halk", "name": "Halk Günü", "badge": "track_1", "color": "#58b0e0",
		"desc": "Aile arabasıyla gelen de var, kaskını dün alan da.",
		"entry": 500, "prizes": [3500, 1700, 800], "first_bonus": 2000, "respect": 15, "xp": 160,
		"events": [
			{"mode": "time", "pool": [["pist_kisa", false, 3], ["pist_dogu", false, 3], ["pist_kisa", true, 3], ["pist_hizli", false, 2]]},
			{"mode": "drift", "pool": [["pist_kisa", false, 1], ["pist_kisa", true, 1], ["pist_dogu", false, 1]]},
			{"mode": "race", "pool": [["pist_kisa", false, 6], ["pist_hizli", false, 4], ["pist_kisa", true, 6]], "pit": PIT_ONE}
		],
		"drift_base": 800,
		"drivers": [
			{"id": "t_suat", "name": "Emekli Pilot Suat", "modelId": "yildiz_78", "color": "#266343", "neon": "#7be07b", "number": 7, "skill": 0.84, "drift": 0.80, "star": true, "quote": "Ben bu pistte koşarken burası tarlaydı."},
			{"id": "t_orhan", "name": "Kasap Orhan", "modelId": "dogan_slx", "color": "#b82925", "neon": "#ff6b5e", "number": 42, "skill": 0.82, "drift": 1.0},
			{"id": "t_ece", "name": "Öğrenci Ece", "modelId": "breeze_sedan", "color": "#2b3a4a", "neon": "#8fc6ef", "number": 19, "skill": 0.86, "drift": 0.55},
			{"id": "t_nazmi", "name": "Şoför Nazmi", "modelId": "dogan_slx", "color": "#d9d9d9", "neon": "#f5d138", "number": 55, "skill": 0.76, "drift": 0.72},
			{"id": "t_can", "name": "Fotoğrafçı Can", "modelId": "breeze_sedan", "color": "#8c2d2d", "neon": "#ff9be0", "number": 24, "skill": 0.72, "drift": 0.42}
		]
	},
	{
		"id": "kulup", "name": "Kulüp Kupası", "badge": "track_2", "color": "#f0a030",
		"desc": "Tulumlu, telsizli, kronometreli. Hata yapan geri düşer.",
		"entry": 1200, "prizes": [8000, 3800, 1800], "first_bonus": 5000, "respect": 25, "xp": 280,
		"events": [
			{"mode": "time", "pool": [["pist_tam", false, 2], ["pist_dogu", true, 3], ["pist_hizli", true, 2]]},
			{"mode": "drift", "pool": [["pist_kisa", true, 1], ["pist_dogu", true, 1], ["pist_kisa", false, 1]]},
			{"mode": "race", "pool": [["pist_dogu", false, 4], ["pist_kisa", true, 4], ["pist_hizli", false, 3]]},
			{"mode": "race", "pool": [["pist_tam", false, 5], ["pist_kisa", false, 8], ["pist_hizli", true, 6]], "pit": PIT_ONE, "rain": 0.35, "final": true}
		],
		"drift_base": 1350,
		"drivers": [
			{"id": "t_haluk", "name": "Kronometre Haluk", "modelId": "tuner_e36", "color": "", "neon": "#b98cff", "number": 3, "skill": 0.93, "drift": 0.85, "star": true, "quote": "Benim saatim yanılmaz. Seninki geri kalacak."},
			{"id": "t_melis", "name": "Doktor Melis", "modelId": "tuner_civic", "color": "", "neon": "#ff6b5e", "number": 12, "skill": 0.92, "drift": 0.50},
			{"id": "t_onur", "name": "Telemetri Onur", "modelId": "peugeot_206", "color": "", "neon": "#58b0e0", "number": 64, "skill": 0.90, "drift": 0.66},
			{"id": "t_burcu", "name": "Duman Burcu", "modelId": "tuner_s15", "color": "", "neon": "#f5d138", "number": 27, "skill": 0.80, "drift": 1.0},
			{"id": "t_arda", "name": "Çaylak Tuna", "modelId": "simsek_gt", "color": "#1d65d1", "neon": "#7be07b", "number": 90, "skill": 0.80, "drift": 0.58}
		]
	},
	{
		"id": "pro", "name": "Vadi Pro Serisi", "badge": "track_3", "color": "#e0463a",
		"desc": "Fabrika takımları, dolu tribün, canlı yayın. Burada herkes kazanmaya gelir.",
		"entry": 3000, "prizes": [16000, 7500, 3500], "first_bonus": 12000, "respect": 40, "xp": 450,
		"events": [
			{"mode": "time", "pool": [["pist_tam", true, 2], ["pist_hizli", false, 2], ["pist_dogu", false, 3]]},
			{"mode": "drift", "pool": [["pist_kisa", false, 2], ["pist_dogu", false, 1], ["pist_kisa", true, 2]]},
			{"mode": "race", "pool": [["pist_hizli", true, 5], ["pist_kisa", false, 7], ["pist_tam", false, 4]], "pit": PIT_ONE, "rain": 0.35},
			{"mode": "race", "pool": [["pist_tam", true, 7], ["pist_hizli", false, 8], ["pist_tam", false, 7]], "pit": PIT_TWO, "rain": 0.45, "final": true}
		],
		"drift_base": 2850,
		"drivers": [
			{"id": "t_vural", "name": "Baron Vural", "modelId": "tuner_skyline", "color": "", "neon": "#f2b83a", "number": 1, "skill": 0.97, "drift": 0.86, "star": true, "quote": "Bir numarayı boşuna taşımıyorum. Aynanda değil, önünde göreceksin."},
			{"id": "t_deniz", "name": "Apeks Deniz", "modelId": "tuner_evo", "color": "", "neon": "#58b0e0", "number": 8, "skill": 0.97, "drift": 0.60},
			{"id": "t_esra", "name": "Titanyum Esra", "modelId": "tuner_supra", "color": "", "neon": "#ff9be0", "number": 21, "skill": 0.94, "drift": 0.74},
			{"id": "t_kaan", "name": "Yanlayan Kaan", "modelId": "tuner_rx7", "color": "", "neon": "#ff6b5e", "number": 13, "skill": 0.91, "drift": 1.0},
			{"id": "t_sarp", "name": "Son Fren Sarp", "modelId": "tuner_s15", "color": "", "neon": "#7be07b", "number": 77, "skill": 0.95, "drift": 0.68}
		]
	}
]

# --- Durum -------------------------------------------------------------------
static func new_state() -> Dictionary: return {"wins": [0, 0, 0], "best": {}, "drift": 0, "day": {}}

static func is_valid(st: Variant) -> bool:
	return st is Dictionary and st.get("wins") is Array and st["wins"].size() == CUPS.size() and st.get("best") is Dictionary and st.get("day") is Dictionary

static func ensure() -> void:
	if not is_valid(GameState.s.get("track")): GameState.s["track"] = new_state()
	var d: Dictionary = GameState.s["track"]["day"]
	if not d.is_empty() and not (d.has_all(["date", "tier", "step", "points", "last", "places", "events"]) and int(d["tier"]) < CUPS.size()): GameState.s["track"]["day"] = {}

static func state() -> Dictionary:
	if not is_valid(GameState.s.get("track")): ensure()
	return GameState.s["track"]

static func wins(tier: int) -> int: return int(state()["wins"][tier])
static func is_king() -> bool: return wins(CUPS.size() - 1) > 0

## Kazanılmış farklı kupa sayısı (0-3). Vitrin ve hedefler bunu kullanır.
static func trophies() -> int:
	var n: int = 0
	for t in range(CUPS.size()):
		if wins(t) > 0: n += 1
	return n

static func is_open_tier(tier: int) -> bool: return tier == 0 or wins(tier - 1) > 0

## En yeni açılan gün; ekran bununla açılır.
static func top_tier() -> int:
	for t in range(CUPS.size() - 1, 0, -1):
		if is_open_tier(t): return t
	return 0

# --- Takvim ------------------------------------------------------------------
static func today() -> int: return int(GameState.s.get("totalDays", 1))
static func now() -> float: return float(GameState.s.get("timeMinutes", 0.0))
static func is_race_day(day: int = today()) -> bool: return day % EVERY == 0
static func days_left(day: int = today()) -> int: return posmod(-day, EVERY)

## Tribünler dolu, pit hareketli mi?
static func is_crowded() -> bool: return is_race_day() and now() >= OPEN_MINUTE - 60 and now() < DUSK_MINUTE

## Bugünün programı; kayıt yoksa boş.
static func day() -> Dictionary:
	var d: Dictionary = state()["day"]
	return d if not d.is_empty() and int(d["date"]) == today() else {}

## Günün etapları: havuzdan o güne düşen pistler, yönler ve tur sayıları.
static func roll_events(tier: int, date: int) -> Array:
	var out: Array = []
	for i in range(CUPS[tier]["events"].size()):
		var ev: Dictionary = CUPS[tier]["events"][i].duplicate(true)
		var pick: Array = ev["pool"][(date / EVERY + i) % ev["pool"].size()]
		ev.erase("pool")
		ev["route"] = pick[0]; ev["reverse"] = pick[1]; ev["laps"] = pick[2]
		if ev.has("rain") and randf() > float(ev["rain"]): ev.erase("rain")
		out.append(ev)
	return out

static func events_of(d: Dictionary) -> Array: return d["events"]
static func is_over(d: Dictionary) -> bool: return int(d["step"]) >= events_of(d).size()

## Kayıt neden yapılamaz? Boş metin = yapılabilir.
static func register_problem(tier: int) -> String:
	if not is_race_day(): return "Bugün pist günü değil."
	if not day().is_empty(): return "Bugünkü kaydını kullandın."
	if now() < OPEN_MINUTE: return "Kayıt 09:00'da açılır."
	if now() >= CLOSE_MINUTE: return "Kayıt 16:00'da kapandı."
	if not is_open_tier(tier): return Loc.f("Önce şunu kazan: %s", [CUPS[tier - 1]["name"]])
	if int(GameState.s["money"]) < Economy.cost(CUPS[tier]["entry"]): return Loc.f("Giriş için %d TL gerekli!", [Economy.cost(CUPS[tier]["entry"])])
	return ""

static func register(tier: int) -> bool:
	var why := register_problem(tier)
	if why != "":
		GameState.notify(why, "warn")
		return false
	var t_fee: int = Economy.cost(CUPS[tier]["entry"])
	GameState.s["money"] = int(GameState.s["money"]) - t_fee
	GameState.record_stat("expenseRaces", t_fee)
	var points := {ME: 0}
	for d in CUPS[tier]["drivers"]: points[d["id"]] = 0
	state()["day"] = {"date": today(), "tier": tier, "step": 0, "points": points, "last": [], "places": [], "events": roll_events(tier, today())}
	RetroAudio.cash()
	GameState.save_game()
	GameState.state_changed.emit()
	return true

# --- Etaplar -----------------------------------------------------------------
static func mode_name(mode: String) -> String: return {"time": "Tur Yarışı", "drift": "Drift Gösterisi", "race": "Grid Yarışı"}[mode]
static func mode_icon(mode: String) -> String: return {"time": "clock", "drift": "tire", "race": "flag"}[mode]
static func mode_hint(mode: String) -> String:
	return {
		"time": "En iyi tek turun sayılır. Çizgiden geçince kronometre başlar.",
		"drift": "El freniyle virajda yan git. Seri uzadıkça çarpan büyür; pistten çıkarsan seri yanar.",
		"race": "Bitişi ilk gören kazanır. Grid sırası bir önceki etaptan gelir."
	}[mode]

static func event_hint(ev: Dictionary) -> String:
	if not ev.has("pit"): return mode_hint(ev["mode"])
	return Loc.t("Uzun yarış: lastik ve yakıt sona kadar yetmez. Garajların önünden pite gir, kutunda işi hızlı bitir.") + (" " + Loc.t("Yağmur bekleniyor.") if ev.has("rain") else "")

static func event_name(ev: Dictionary) -> String: return "Günün Finali" if bool(ev.get("final", false)) else mode_name(ev["mode"])

static func route_line(ev: Dictionary) -> String:
	var nm: String = Underground.get_route(str(ev["route"]))["routeName"]
	return Loc.f("%s (Ters), %d tur" if bool(ev.get("reverse", false)) else "%s, %d tur", [nm, int(ev["laps"])])

static func driver(tier: int, id: String) -> Dictionary:
	for d in CUPS[tier]["drivers"]:
		if d["id"] == id: return d
	return {}

static func _start(route_id: String, reverse: bool) -> float:
	var r: Dictionary = Underground.get_route(route_id)
	return RacePath.of_route(r, reverse).nearest_s(Vector2(float(r["start"][0]), float(r["start"][1])) * 32.0)

static func _base_setup(route_id: String, reverse: bool, laps: int, mode: String) -> Dictionary:
	var r: Dictionary = Underground.get_route(route_id)
	return {
		"mode": mode, "routeId": route_id, "scene": str(r["scene"]), "routeName": Loc.f("%s (Ters)", [r["routeName"]]) if reverse else str(r["routeName"]),
		"laps": laps, "reverse": reverse, "startS": _start(route_id, reverse), "entryFee": 0, "prizeMoney": 0, "rivals": []
	}

## Sıradaki etabın yarış kurulumu.
static func next_setup() -> Dictionary:
	var d := day()
	if d.is_empty() or is_over(d): return {}
	var tier: int = int(d["tier"])
	var ev: Dictionary = events_of(d)[int(d["step"])]
	var setup := _base_setup(ev["route"], bool(ev.get("reverse", false)), int(ev["laps"]), ev["mode"])
	setup["kind"] = "track"
	setup["tier"] = tier
	setup["step"] = int(d["step"])
	if ev.has("pit"):
		setup["pit"] = {"tire": float(ev["pit"]["tire"]) * float(ev["laps"]), "fuel": float(ev["pit"]["fuel"]) * float(ev["laps"])}
		if ev.has("rain"): setup["pit"]["rain"] = float(ev["laps"]) * randf_range(0.22, 0.5)
	if ev["mode"] == "drift":
		setup["targets"] = drift_targets(tier)
		return setup
	for q in CUPS[tier]["drivers"]: setup["rivals"].append({"id": q["id"], "name": q["name"], "modelId": q["modelId"], "color": q["color"], "neon": q["neon"], "skill": q["skill"], "number": q["number"], "power": float(q.get("power", 1.0))})
	if ev["mode"] == "race": setup["grid"] = grid_order(d)
	return setup

## Grid: son etabın sırası; final gridi puan sırasına göre dizilir.
static func grid_order(d: Dictionary) -> Array:
	var ev: Dictionary = events_of(d)[int(d["step"])]
	if bool(ev.get("final", false)): return standings(d).map(func(r: Dictionary) -> String: return r["id"])
	return d["last"].duplicate()

## Rakiplerin drift puanları: ustalıkları belli, günü belli olmaz.
static func drift_targets(tier: int) -> Array:
	var out: Array = []
	for q in CUPS[tier]["drivers"]: out.append({"id": q["id"], "name": q["name"], "score": int(round(float(CUPS[tier]["drift_base"]) * float(q["drift"]) * randf_range(0.92, 1.08) / 10.0)) * 10})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	return out

static func practice_setup(route_id: String, reverse: bool) -> Dictionary:
	var setup := _base_setup(route_id, reverse, 3, "time")
	setup["kind"] = "practice"
	setup["entryFee"] = Economy.cost(PRACTICE_FEE)
	return setup

static func setup_line(setup: Dictionary) -> String:
	if str(setup["kind"]) == "practice": return Loc.f("Antrenman • %s", [setup["routeName"]])
	var cup: Dictionary = CUPS[int(setup["tier"])]
	return Loc.f("%s • Etap %d/%d: %s", [cup["name"], int(setup["step"]) + 1, cup["events"].size(), event_name(cup["events"][int(setup["step"])])])

# --- Puan --------------------------------------------------------------------
static func points_for(place: int, final: bool = false) -> int:
	return 0 if place < 1 or place > POINTS.size() else POINTS[place - 1] * (FINAL_MULT if final else 1)

## Günün puan tablosu; eşitlikte son etapta önde olan üsttedir.
static func standings(d: Dictionary) -> Array:
	var tier: int = int(d["tier"])
	var last: Array = d["last"]
	var out: Array = []
	for id in d["points"]:
		var me: bool = id == ME
		var q: Dictionary = {"name": "SEN", "modelId": "", "color": "", "neon": "#36f5ff", "number": MY_NUMBER} if me else driver(tier, id)
		if q.is_empty(): continue
		out.append({"id": id, "is_me": me, "name": q["name"], "modelId": q["modelId"], "color": q["color"], "neon": q["neon"], "number": int(q["number"]), "points": int(d["points"][id]),
			"places": d["places"].map(func(p: Array) -> int: return p.find(id) + 1)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["points"] != b["points"]: return a["points"] > b["points"]
		return last.find(a["id"]) < last.find(b["id"]))
	return out

static func my_place(d: Dictionary) -> int:
	var t := standings(d)
	for i in range(t.size()):
		if t[i]["is_me"]: return i + 1
	return t.size()

static func best_key(setup: Dictionary) -> String: return str(setup["routeId"]) + ("_r" if bool(setup.get("reverse", false)) else "")
static func best_time(route_id: String, reverse: bool) -> float: return float(state()["best"].get(route_id + ("_r" if reverse else ""), 0.0))

## Biten etabı işler. result yerinde tamamlanır (drift tablosu burada kurulur).
## Döner: {money, respect, xp, note, track: {event, place, points, record, table, ...}}
static func settle(setup: Dictionary, result: Dictionary) -> Dictionary:
	var st := state()
	var s: Dictionary = GameState.s
	var dnf: bool = bool(result["dnf"])
	var out: Dictionary = {"event": "practice", "record": false, "points": 0, "tier": int(setup.get("tier", 0)), "unlocked": false}
	var money: int = 0
	var respect: int = 0
	var xp: int = 0
	if str(setup["mode"]) == "drift": _rank_drift(setup, result)
	for r in result["rows"]:
		if not bool(r["is_player"]) or float(r["best"]) <= 0.0 or str(setup["mode"]) == "drift": continue
		var key := best_key(setup)
		if float(st["best"].get(key, 0.0)) <= 0.0 or float(r["best"]) < float(st["best"][key]):
			st["best"][key] = snappedf(float(r["best"]), 0.01)
			out["record"] = true
	if str(setup["kind"]) == "practice":
		xp = 0 if dnf else 15
	else:
		var d: Dictionary = st["day"]
		var tier: int = int(d["tier"])
		var cup: Dictionary = CUPS[tier]
		var final: bool = bool(cup["events"][int(d["step"])].get("final", false))
		var order: Array = result["rows"].map(func(r: Dictionary) -> String: return str(r["id"]))
		var place: int = int(result["place"])
		for i in range(order.size()):
			if order[i] == ME and dnf: continue
			d["points"][order[i]] = int(d["points"].get(order[i], 0)) + points_for(i + 1, final)
		d["last"] = order
		d["places"].append(order)
		d["step"] = int(d["step"]) + 1
		s["scenarioFlags"]["raced_track"] = true
		out["event"] = "stage"
		out["points"] = 0 if dnf else points_for(place, final)
		out["final"] = final
		xp = 25
		respect = 4 if place == 1 and not dnf else 0
		if is_over(d):
			var rank: int = my_place(d)
			out["event"] = "day_over"
			out["rank"] = rank
			if rank <= 3: money = Economy.earn(cup["prizes"][rank - 1])
			if rank == 1:
				if wins(tier) == 0:
					money += Economy.earn(cup["first_bonus"])
					out["unlocked"] = true
				st["wins"][tier] = wins(tier) + 1
			respect += [0, int(cup["respect"]), int(cup["respect"]) / 2, int(cup["respect"]) / 4, 0, 0, 0][clampi(rank, 0, 6)]
			xp += int(cup["xp"]) / rank
		out["table"] = standings(d)
	return {"money": money, "respect": respect, "xp": xp, "note": "", "league": {}, "track": out}

static func _rank_drift(setup: Dictionary, result: Dictionary) -> void:
	var rows: Array = []
	for r in result["rows"]:
		if bool(r["is_player"]):
			rows.append(r)
			state()["drift"] = maxi(int(state().get("drift", 0)), int(r["score"]))
	for q in setup["targets"]:
		var d := driver(int(setup["tier"]), q["id"])
		var m: Dictionary = Catalog.CAR_MODEL_MAP[d["modelId"]]
		rows.append({"id": d["id"], "name": d["name"], "car": m["name"], "sprite": PixelArt.get_vehicle_sprite_name(str(m["category"]), str(m["id"]), -1),
			"paint": str(d["color"]), "time": 0.0, "best": 0.0, "is_player": false, "score": int(q["score"])})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]) if a["score"] != b["score"] else bool(b["is_player"]))
	if bool(result["dnf"]):
		var mine: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["is_player"])[0]
		rows.erase(mine)
		rows.append(mine)
	result["rows"] = rows
	for i in range(rows.size()):
		if bool(rows[i]["is_player"]): result["place"] = i + 1

# --- Pit servisi -------------------------------------------------------------
## Etap arasında yakıt ve tamir; fiyatlar benzinlik ve sanayiyle aynıdır.
static func service_cost(v: Dictionary) -> int:
	if v.is_empty(): return 0
	var fuel: float = float(v["maxFuel"]) - float(v["fuel"])
	var worn: float = 100.0 - float(v.get("condition", 100.0))
	return int(round((fuel * float(GameState.s.get("fuelPricePerLiter", 44)) * 0.35 if fuel > 0.5 else 0.0) + (Economy.cost(worn * 28.0) if worn >= 1.0 else 0.0)))

static func service(v: Dictionary) -> bool:
	var cost := service_cost(v)
	if cost <= 0: return false
	if int(GameState.s["money"]) < cost:
		GameState.notify(Loc.f("Yetersiz bakiye! (%d TL)", [cost]), "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - cost
	v["fuel"] = v["maxFuel"]
	v["condition"] = maxf(float(v.get("condition", 100.0)), 100.0)
	GameState.s["todayStats"]["expenseFoodFuel"] = int(GameState.s["todayStats"]["expenseFoodFuel"]) + cost
	RetroAudio.wrench()
	GameState.notify(Loc.f("Pit ekibi arabayı hazırladı. (-%d TL)", [cost]), "good")
	GameState.save_game()
	GameState.state_changed.emit()
	return true
