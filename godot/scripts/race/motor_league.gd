class_name MotorLeague
extends RefCounted
## Pist kompleksinin dört ayrı ligi: rallikros, karting, düzlük dragı ve pro drag.
## Her ligin üç klası vardır. Bir sezon birkaç ayaktır; sezonu ilk ikide bitiren üst klasa çıkar, birinci kupayı alır.
## Durum GameState.s["motor"] içindedir. Sokak ligi (StreetLeague) ve pist günlerinden (TrackDay) bağımsızdır.

const ME := StreetLeague.ME
const STRIP := "drag_strip"
const IDS: Array[String] = ["rally", "kart", "drag", "prodrag"]
const CLASSES: Array[String] = ["C Klası", "B Klası", "A Klası"]
const POINTS: Array[int] = [10, 7, 5, 3, 2, 1]
const DUEL_POINTS: Array[int] = [2, 4, 7, 10]        ## çeyrek final, yarı final, final, şampiyon
const DUEL_NAMES: Array[String] = ["Çeyrek final", "Yarı final", "Final"]
const PROMOTE: int = 2

const SERIES := {
	"rally": {
		"name": "Vadi Rallikros Ligi", "icon": "rally", "color": "#c9743a", "ride": "own", "rounds": 4, "open": [540, 1200],
		"desc": "Yarısı asfalt, yarısı toprak. Kendi arabanla girersin; toprakta araba kayar, gazı erken kes.",
		"entry": [300, 700, 1500], "prizes": [[2200, 1100, 500], [5000, 2400, 1100], [10000, 4800, 2200]], "title": [4000, 9000, 20000],
		"routes": [["rally_kisa", false, 5], ["rally_tam", false, 4], ["rally_kisa", true, 5], ["rally_tam", true, 4]],
		"cars": [["dogan_slx", "yildiz_78", "breeze_sedan", "anadolu_pikap", "dogan_slx"], ["peugeot_206", "simsek_gt", "tuner_civic", "yildiz_78", "tuner_e36"], ["tuner_evo", "tuner_skyline", "tuner_s15", "tuner_rx7", "tuner_supra"]],
		"drivers": [
			{"id": "r_hakki", "name": "Çamur Hakkı", "color": "#7a4a26", "neon": "#e0a060", "number": 11, "skill": 0.88},
			{"id": "r_sena", "name": "Tozlu Sena", "color": "#d3392d", "neon": "#ff6b5e", "number": 34, "skill": 0.86},
			{"id": "r_defne", "name": "Kayan Defne", "color": "#2f7bbd", "neon": "#58b0e0", "number": 5, "skill": 0.83},
			{"id": "r_rifat", "name": "Keçi Rıfat", "color": "#e8e2d4", "neon": "#f4f0e6", "number": 71, "skill": 0.79},
			{"id": "r_cemal", "name": "Traktör Cemal", "color": "#3f8f5a", "neon": "#7be07b", "number": 60, "skill": 0.74}
		]
	},
	"kart": {
		"name": "KoçVadisi Karting Ligi", "icon": "kart", "color": "#2f7bbd", "ride": "kart", "rounds": 5, "open": [540, 1200],
		"desc": "Küçük kart, dar pist, bol temas. Kiralık kartla başlarsın, istersen kendi kartını kurarsın.",
		"entry": [120, 300, 700], "prizes": [[900, 450, 200], [2200, 1100, 500], [5000, 2400, 1100]], "title": [2000, 5000, 11000],
		"routes": [["kart_kisa", false, 6], ["kart_tam", false, 5], ["kart_kisa", true, 6], ["kart_tam", true, 5], ["kart_tam", false, 7]],
		"drivers": [
			{"id": "k_ada", "name": "Minik Ada", "sprite": "e", "neon": "#b98cff", "number": 9, "skill": 0.92},
			{"id": "k_selim", "name": "Postacı Selami", "sprite": "c", "neon": "#f0a030", "number": 17, "skill": 0.87},
			{"id": "k_nalan", "name": "Hızlı Nalan", "sprite": "a", "neon": "#ff6b5e", "number": 23, "skill": 0.85},
			{"id": "k_kerem", "name": "Gözlüklü Kerem", "sprite": "d", "neon": "#7be07b", "number": 46, "skill": 0.80},
			{"id": "k_dede", "name": "Turbo Dede", "sprite": "f", "neon": "#36d8e8", "number": 70, "skill": 0.76}
		]
	},
	"drag": {
		"name": "Düzlük Drag Ligi", "icon": "xmas", "color": "#e0463a", "ride": "own", "rounds": 4, "open": [540, 1200],
		"desc": "Pistin ilk düzlüğünde ikili kalkış yarışı. Sekiz sürücü, eleme usulü, sokak arabaları.",
		"entry": [250, 600, 1300], "prizes": [[1800, 900, 400], [4200, 2000, 900], [9000, 4200, 1900]], "title": [3500, 8000, 17000],
		"cars": [["dogan_slx", "breeze_sedan", "yildiz_78", "anadol_city", "dogan_slx", "breeze_sedan", "anadolu_pikap"], ["tuner_civic", "peugeot_206", "simsek_gt", "yildiz_78", "tuner_e36", "tuner_civic", "peugeot_206"], ["tuner_skyline", "tuner_supra", "tuner_evo", "tuner_rx7", "tuner_s15", "tuner_supra", "tuner_e36"]],
		"drivers": [
			{"id": "d_levent", "name": "Yeşil Işık Levent", "color": "#3f8f5a", "neon": "#7be07b", "number": 2, "skill": 0.90},
			{"id": "d_gamze", "name": "Vitesçi Gamze", "color": "#8a5ac2", "neon": "#b98cff", "number": 6, "skill": 0.87},
			{"id": "d_esma", "name": "Çeyrek Mil Esma", "color": "#d3392d", "neon": "#ff6b5e", "number": 14, "skill": 0.84},
			{"id": "d_okan", "name": "Duble Egzoz Okan", "color": "#2f7bbd", "neon": "#58b0e0", "number": 29, "skill": 0.78},
			{"id": "d_idris", "name": "Patinaj İdris", "color": "#e0a92f", "neon": "#f5d138", "number": 33, "skill": 0.72},
			{"id": "d_perihan", "name": "Sessiz Perihan", "color": "#c9ced8", "neon": "#f4f0e6", "number": 48, "skill": 0.68},
			{"id": "d_sahin", "name": "Toprak Şahin", "color": "#7a4a26", "neon": "#e0a060", "number": 80, "skill": 0.62}
		]
	},
	"prodrag": {
		"name": "Pro Drag Ligi", "icon": "prodrag", "color": "#8a5ac2", "ride": "prodrag", "rounds": 4, "open": [720, 1440],
		"desc": "Eski havaalanında 300 metre. Arkada dev lastik, önde ince lastik, kaputta kompresör, arkada paraşüt.",
		"entry": [800, 1800, 4000], "prizes": [[5000, 2400, 1100], [12000, 5800, 2600], [26000, 12000, 5500]], "title": [9000, 20000, 45000],
		"drivers": [
			{"id": "p_zafer", "name": "Alev Topu Zafer", "sprite": "dogan", "neon": "#ff6b5e", "number": 1, "skill": 0.92},
			{"id": "p_nermin", "name": "Roket Nermin", "sprite": "skyline", "neon": "#58b0e0", "number": 4, "skill": 0.89},
			{"id": "p_songul", "name": "Demir Bilek Songül", "sprite": "supra", "neon": "#f0a030", "number": 10, "skill": 0.85},
			{"id": "p_tevfik", "name": "Uzay Mekiği Tevfik", "sprite": "rx7", "neon": "#f5d138", "number": 25, "skill": 0.80},
			{"id": "p_bulent", "name": "Paraşüt Bülent", "sprite": "e36", "neon": "#f2b83a", "number": 37, "skill": 0.74},
			{"id": "p_ilhan", "name": "Kaptan Pilot İlhan", "sprite": "yildiz", "neon": "#36d8a8", "number": 52, "skill": 0.69},
			{"id": "p_sukran", "name": "Nitro Şükran", "sprite": "civic", "neon": "#ff9be0", "number": 88, "skill": 0.63}
		]
	}
}

# --- Durum -------------------------------------------------------------------
static func _new_series(tier: int) -> Dictionary: return {"tier": tier, "round": 0, "points": {}, "titles": [0, 0, 0], "last_day": 0, "event": {}, "last": {}}
static func new_state() -> Dictionary:
	var out := {"kart": MotorGarage.new_kart(), "strip": MotorGarage.new_strip()}
	for id in IDS: out["l_" + id] = _new_series(0)
	return out

static func is_valid(st: Variant) -> bool:
	if not (st is Dictionary) or not (st.get("kart") is Dictionary) or not (st.get("strip") is Dictionary): return false
	for id in IDS: if not (st.get("l_" + id) is Dictionary) or not st["l_" + id].has_all(["tier", "round", "points", "titles", "last_day", "event", "last"]): return false
	return true

static func ensure() -> void: if not is_valid(GameState.s.get("motor")): GameState.s["motor"] = new_state()
static func root() -> Dictionary:
	ensure()
	return GameState.s["motor"]
static func state(id: String) -> Dictionary: return root()["l_" + id]
static func tier_of(id: String) -> int: return clampi(int(state(id)["tier"]), 0, 2)
static func titles(id: String) -> int:
	var n: int = 0
	for t in state(id)["titles"]: if int(t) > 0: n += 1
	return n
static func is_champion(id: String) -> bool: return int(state(id)["titles"][2]) > 0
static func is_duel(id: String) -> bool: return id in ["drag", "prodrag"]

# --- Takvim ------------------------------------------------------------------
## Pist üç günlük bir düzenle paylaşılır: pist günü, rallikros, düzlük dragı. Karting ve havaalanı kendi yerinde koşulur.
static func is_open_day(id: String, day: int = TrackDay.today()) -> bool:
	match id:
		"rally": return day % 3 == 1
		"drag": return day % 3 == 2
	return true

static func date_text(id: String) -> String:
	if int(state(id)["last_day"]) == TrackDay.today() and state(id)["event"].is_empty(): return "Bugünkü ayak koşuldu."
	if is_open_day(id): return "Bugün yarış var." if TrackDay.now() < float(SERIES[id]["open"][1]) else "Bugünün yarışı bitti."
	for k in [1, 2]: if is_open_day(id, TrackDay.today() + k): return "Sıradaki ayak yarın." if k == 1 else "Sıradaki ayak 2 gün sonra."
	return ""

## Ayak neden koşulamaz? Boş metin = koşulabilir.
static func problem(id: String) -> String:
	var se: Dictionary = SERIES[id]
	if not state(id)["event"].is_empty() and int(state(id)["event"]["day"]) == TrackDay.today(): return "" if TrackDay.now() < float(se["open"][1]) + 120.0 else "Hava karardı, program bitti."
	if int(state(id)["last_day"]) == TrackDay.today(): return "Bugünkü ayağı koştun. Sıradaki yarışı bekle."
	if not is_open_day(id): return date_text(id)
	if TrackDay.now() < float(se["open"][0]): return Loc.f("Yarışlar %s'da başlar.", [GameState.format_time(float(se["open"][0]))])
	if TrackDay.now() >= float(se["open"][1]): return "Bugünün yarışı bitti."
	if str(se["ride"]) == "prodrag" and not MotorGarage.has_strip_car(): return "Önce atölyeden bir pro drag arabası kur."
	var fee: int = entry(id)
	if int(GameState.s["money"]) < fee: return Loc.f("Giriş için %d TL gerekli!", [fee])
	return ""

static func entry(id: String) -> int: return Economy.cost(SERIES[id]["entry"][tier_of(id)])
static func prizes(id: String) -> Array: return Economy.earn_all(SERIES[id]["prizes"][tier_of(id)])
static func title_prize(id: String) -> int: return Economy.earn(SERIES[id]["title"][tier_of(id)])

# --- Yarış kurulumu ----------------------------------------------------------
## Rakip listesi: aynı sürücüler, klas yükseldikçe daha iyi araba ve daha temiz sürüş.
static func rivals(id: String, only: String = "") -> Array:
	var se: Dictionary = SERIES[id]
	var t: int = tier_of(id)
	var out: Array = []
	for i in range(se["drivers"].size()):
		var q: Dictionary = se["drivers"][i]
		if only != "" and q["id"] != only: continue
		var rv := {"id": q["id"], "name": q["name"], "color": q.get("color", ""), "neon": q["neon"], "number": q["number"], "skill": minf(0.985, float(q["skill"]) + 0.035 * t), "power": 1.0}
		match str(se["ride"]):
			"own": rv["modelId"] = se["cars"][t][i]
			"kart": rv["ride"] = MotorGarage.rival_kart(t, str(q["sprite"]), float(q["skill"]))
			"prodrag": rv["ride"] = MotorGarage.rival_strip(t, str(q["sprite"]), float(q["skill"]))
		out.append(rv)
	return out

static func driver(id: String, who: String) -> Dictionary:
	for q in SERIES[id]["drivers"]: if q["id"] == who: return q
	return {"id": ME, "name": "SEN", "neon": "#36f5ff", "number": TrackDay.MY_NUMBER}

static func round_route(id: String, n: int) -> Array: return SERIES[id]["routes"][(n + tier_of(id)) % SERIES[id]["routes"].size()]

static func round_line(id: String) -> String:
	if is_duel(id): return Loc.f("Eleme: %s", [DUEL_NAMES[int(state(id)["event"].get("stage", 0))]])
	var r := round_route(id, int(state(id)["round"]))
	return Loc.f("%s (Ters), %d tur" if r[1] else "%s, %d tur", [Underground.get_route(r[0])["routeName"], r[2]])

static func next_setup(id: String) -> Dictionary:
	if problem(id) != "": return {}
	var st := state(id)
	var setup: Dictionary
	if is_duel(id):
		var fresh: bool = st["event"].is_empty() or int(st["event"]["day"]) != TrackDay.today()
		var evt: Dictionary = _new_bracket(id) if fresh else st["event"]
		setup = {"mode": "drag", "strip": id, "routeId": "", "scene": STRIP if id == "prodrag" else TrackDay.SCENE, "routeName": SERIES[id]["name"], "laps": 1, "reverse": false, "startS": DragRun.STAGE_S,
			"entryFee": entry(id) if fresh else 0, "prizeMoney": 0, "rivals": rivals(id, _foe(evt)), "event": evt}
	else:
		var r := round_route(id, int(st["round"]))
		setup = TrackDay._base_setup(r[0], r[1], r[2], "race")
		setup["entryFee"] = entry(id)
		setup["rivals"] = rivals(id)
		var order: Array = setup["rivals"].map(func(q: Dictionary) -> String: return q["id"])
		order.shuffle()
		order.insert(mini(2, order.size()), ME)
		setup["grid"] = order
	setup["kind"] = "motor"
	setup["series"] = id
	setup["tier"] = tier_of(id)
	if str(SERIES[id]["ride"]) == "kart": setup["ride"] = MotorGarage.my_kart()
	elif str(SERIES[id]["ride"]) == "prodrag": setup["ride"] = MotorGarage.my_strip()
	return setup

## Karting ve pro drag antrenmanı: rakipsiz, puansız.
static func practice_setup(id: String) -> Dictionary:
	var setup: Dictionary
	if id == "kart":
		var r := round_route(id, int(state(id)["round"]))
		setup = TrackDay._base_setup(r[0], r[1], 3, "time")
		setup["ride"] = MotorGarage.my_kart()
	else: setup = {"mode": "drag", "strip": id, "routeId": "", "scene": STRIP, "routeName": "Deneme kalkışı", "laps": 1, "reverse": false, "startS": DragRun.STAGE_S, "entryFee": 0, "prizeMoney": 0, "rivals": [], "ride": MotorGarage.my_strip()}
	setup["kind"] = "practice"
	setup["entryFee"] = Economy.cost(60 if id == "kart" else 100)
	return setup

static func line_of(setup: Dictionary) -> String:
	if str(setup["kind"]) == "practice": return Loc.f("Antrenman • %s", [setup["routeName"]])
	var id: String = setup["series"]
	if is_duel(id): return Loc.f("%s • %s", [CLASSES[int(setup["tier"])], DUEL_NAMES[int(setup["event"]["stage"])]])
	return Loc.f("%s • Ayak %d/%d", [CLASSES[int(setup["tier"])], int(state(id)["round"]) + 1, int(SERIES[id]["rounds"])])

# --- Eleme -------------------------------------------------------------------
static func _new_bracket(id: String) -> Dictionary:
	var ids: Array = SERIES[id]["drivers"].map(func(q: Dictionary) -> String: return q["id"])
	ids.shuffle()
	ids.push_front(ME)
	return {"day": TrackDay.today(), "stage": 0, "left": ids, "out": []}

static func _foe(evt: Dictionary) -> String:
	var i: int = evt["left"].find(ME)
	return evt["left"][i ^ 1]

## Bu turun düellolarını bitirir. out: elenenler, ilk elenen başta.
static func _advance(id: String, evt: Dictionary, i_won: bool) -> void:
	var next: Array = []
	var gone: Array = []
	for k in range(0, evt["left"].size(), 2):
		var a: String = evt["left"][k]
		var b: String = evt["left"][k + 1]
		var a_wins: bool
		if a == ME or b == ME: a_wins = i_won == (a == ME)
		else:
			var pa: float = pow(float(driver(id, a)["skill"]), 5.0); var pb: float = pow(float(driver(id, b)["skill"]), 5.0)
			a_wins = randf() < pa / (pa + pb)
		next.append(a if a_wins else b); gone.append(b if a_wins else a)
	gone.sort_custom(func(x: String, y: String) -> bool: return float(driver(id, x).get("skill", 1.0)) < float(driver(id, y).get("skill", 1.0)))
	evt["out"].append_array(gone)
	evt["left"] = next
	evt["stage"] = int(evt["stage"]) + 1

# --- Sonuç -------------------------------------------------------------------
static func standings(id: String) -> Array:
	var pts: Dictionary = state(id)["points"]
	var out: Array = []
	var all: Array = [ME]
	for q in SERIES[id]["drivers"]: all.append(q["id"])
	for who in all:
		var q := driver(id, who)
		out.append({"id": who, "is_me": who == ME, "name": q["name"], "number": int(q["number"]), "neon": q["neon"], "points": int(pts.get(who, 0)), "last": int(state(id)["last"].get(who, 0)), "places": []})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["points"] != b["points"]: return a["points"] > b["points"]
		return a["last"] < b["last"] if a["last"] != b["last"] else a["number"] < b["number"])
	return out

static func my_place(id: String) -> int:
	var t := standings(id)
	for i in range(t.size()): if t[i]["is_me"]: return i + 1
	return t.size()

## Biten yarışı işler. Döner: settle_race ile aynı alanlar; ayrıntı "motor" içindedir.
static func settle(setup: Dictionary, result: Dictionary) -> Dictionary:
	if str(setup["kind"]) == "practice":
		var who: String = "kart" if str(setup["mode"]) != "drag" else str(setup["strip"])
		return {"money": 0, "respect": 0, "xp": 5, "note": "", "league": {}, "track": {}, "motor": {"series": who, "event": "practice", "points": 0, "record": _keep_best(who, setup, result)}}
	var id: String = setup["series"]
	_keep_best(id, setup, result)
	var st := state(id)
	var dnf: bool = bool(result["dnf"])
	var place: int = int(result["place"])
	var out := {"series": id, "event": "round", "points": 0, "rank": 0, "tier": tier_of(id), "place": place}
	var money: int = 0
	var respect: int = 0
	var xp: int = 20
	var order: Array = []
	if is_duel(id):
		var evt: Dictionary = setup["event"]
		var won: bool = place == 1 and not dnf
		_advance(id, evt, won)
		if won and evt["left"].size() > 1:
			st["event"] = evt
			out["event"] = "duel"
			out["next"] = DUEL_NAMES[int(evt["stage"])]
			out["foe"] = driver(id, _foe(evt))["name"]
			return {"money": 0, "respect": 2, "xp": xp, "note": "", "league": {}, "track": {}, "motor": out}
		while evt["left"].size() > 1: _advance(id, evt, false)
		order = evt["left"].duplicate()
		var gone: Array = evt["out"].duplicate()
		gone.reverse()
		order.append_array(gone)
		st["event"] = {}
		place = order.find(ME) + 1
		for i in range(order.size()): _give(st, order[i], DUEL_POINTS[3 if i == 0 else (2 if i == 1 else (1 if i < 4 else 0))], i + 1)
		out["points"] = DUEL_POINTS[3 if place == 1 else (2 if place == 2 else (1 if place < 5 else 0))]
	else:
		order = result["rows"].map(func(r: Dictionary) -> String: return str(r["id"]))
		for i in range(order.size()):
			var p: int = 0 if order[i] == ME and dnf else POINTS[mini(i, POINTS.size() - 1)]
			_give(st, order[i], p, i + 1)
			if order[i] == ME: out["points"] = p
	st["last_day"] = TrackDay.today()
	st["round"] = int(st["round"]) + 1
	out["place"] = place
	GameState.s["scenarioFlags"]["raced_" + id] = true
	if place <= 3 and not dnf: money = prizes(id)[place - 1]
	respect = [0, 8, 4, 2][place] if place <= 3 and not dnf else 0
	xp = [0, 90, 60, 45][place] if place <= 3 else 30
	if int(st["round"]) >= int(SERIES[id]["rounds"]):
		var rank: int = my_place(id)
		out["event"] = "season"
		out["rank"] = rank
		out["table"] = standings(id)
		if rank == 1:
			money += title_prize(id)
			respect += [15, 25, 40][tier_of(id)]
			xp += 150
			st["titles"][tier_of(id)] = int(st["titles"][tier_of(id)]) + 1
		out["up"] = rank <= PROMOTE and tier_of(id) < 2
		if out["up"]: st["tier"] = tier_of(id) + 1
		st["round"] = 0; st["points"] = {}; st["last"] = {}
	else: out["table"] = standings(id)
	return {"money": money, "respect": respect, "xp": xp, "note": "", "league": {}, "track": {}, "motor": out}

static func best_key(setup: Dictionary) -> String: return "strip" if str(setup["mode"]) == "drag" else str(setup["routeId"]) + ("_r" if bool(setup["reverse"]) else "")
static func best(id: String, key: String) -> float: return float(state(id).get("best", {}).get(key, 0.0))

## En iyi tur ya da en iyi drag derecesi.
static func _keep_best(id: String, setup: Dictionary, result: Dictionary) -> bool:
	var st := state(id)
	if not st.has("best"): st["best"] = {}
	var key := best_key(setup)
	for r in result["rows"]:
		if not bool(r["is_player"]) or float(r["best"]) <= 0.0: continue
		if best(id, key) <= 0.0 or float(r["best"]) < best(id, key):
			st["best"][key] = snappedf(float(r["best"]), 0.001)
			return true
	return false

static func _give(st: Dictionary, who: String, p: int, place: int) -> void:
	st["points"][who] = int(st["points"].get(who, 0)) + p
	st["last"][who] = place
