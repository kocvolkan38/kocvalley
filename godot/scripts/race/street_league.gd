class_name StreetLeague
extends RefCounted
## Sokak ligi: üç lig, her birinde yedi sabit rakip ve bir lig ağası.
##  - Sezon 5-7 yarış sürer. Tablo yalnız oyuncu yarışınca ilerler; kaçırılan gece bekler.
##  - Her yarışta oyuncu üç rakiple koşar, kalan dördü aynı gece kendi aralarında yarışır.
##  - Sezonu ilk üçte bitiren, ligin ağasıyla teke tek yarışır; kazanan üst lige çıkar.
##    Kaybeden hakkını yitirmez, ertesi gece yeniden dener.
##  - Ligden düşme yoktur. Son ligin ağası yenilince oyuncu şampiyon olur. Bu ligi ilk üçte bitiren Sarıkum Mili'ne (DesertMile) çağrılır.
## Durum GameState.s["league"] içinde saklanır.

const ME := "me"
const POINTS: Array[int] = [10, 6, 3, 1]
const PROMOTE_PLACES: int = 3

const LEAGUES: Array[Dictionary] = [
	{
		"id": "mahalle", "name": "Mahalle Ligi", "badge": "league_1", "color": "#e0935a",
		"desc": "Komşunun sedanı, amcanın pikabı. Herkes buradan başlar.",
		"rounds": 5, "routes": ["kasaba_bulvari", "sanayi_turu", "vadi_bati"], "home": "kasaba_bulvari",
		"entry": 250, "prize": 1200, "season_prizes": [2000, 1000, 500], "final_entry": 500, "final_prize": 3500, "final_respect": 25,
		"boss": {"id": "pala_riza", "name": "Pala Rıza", "modelId": "yildiz_78", "color": "", "neon": "#ff3838", "skill": 0.85, "power": 1.0, "quote": "Bu mahallede farı en son ben söndürürüm."},
		"drivers": [
			{"id": "balata_kerem", "name": "Balata Kerem", "modelId": "dogan_slx", "color": "#b82925", "neon": "#ff3838", "skill": 0.79},
			{"id": "mars_elif", "name": "Marş Elif", "modelId": "breeze_sedan", "color": "#8c2d2d", "neon": "#ff42e2", "skill": 0.77},
			{"id": "debriyaj_ugur", "name": "Debriyaj Uğur", "modelId": "breeze_sedan", "color": "#9ea7ad", "neon": "#36f5ff", "skill": 0.72},
			{"id": "egzoz_cihan", "name": "Egzoz Cihan", "modelId": "dogan_slx", "color": "#246b42", "neon": "#3eff6b", "skill": 0.74},
			{"id": "stepne_aysel", "name": "Stepne Aysel", "modelId": "toros_suv", "color": "#355c3c", "neon": "#f5d138", "skill": 0.76},
			{"id": "dizel_murat", "name": "Dizel Murat", "modelId": "anadolu_pikap", "color": "#c95a32", "neon": "#f5d138", "skill": 0.73},
			{"id": "rampa_sinan", "name": "Rampa Sinan", "modelId": "anadol_city", "color": "#4b86b4", "neon": "#b038ff", "skill": 0.76}
		]
	},
	{
		"id": "sanayi", "name": "Sanayi Ligi", "badge": "league_2", "color": "#b9c6d6",
		"desc": "Atölyelerin gece mesaisi. Modifiyesiz gelen toz yutar.",
		"rounds": 6, "routes": ["sanayi_turu", "vadi_dogu", "vadi_bati", "kasaba_bulvari"], "home": "sanayi_turu",
		"entry": 450, "prize": 2300, "season_prizes": [4500, 2200, 1100], "final_entry": 1000, "final_prize": 8000, "final_respect": 35,
		"boss": {"id": "makas_leyla", "name": "Makas Leyla", "modelId": "simsek_gt", "color": "#7d2ae8", "neon": "#b038ff", "skill": 0.95, "power": 1.06, "quote": "Sanayide çizgiyi ben çizerim, sen de üstünden geçersin."},
		"drivers": [
			{"id": "krank_derya", "name": "Krank Derya", "modelId": "tuner_civic", "color": "", "neon": "#ff3838", "skill": 0.87},
			{"id": "viraj_tolga", "name": "Viraj Tolga", "modelId": "peugeot_206", "color": "", "neon": "#36f5ff", "skill": 0.86},
			{"id": "sanziman_nuri", "name": "Şanzıman Nusret", "modelId": "tuner_e36", "color": "", "neon": "#b038ff", "skill": 0.84},
			{"id": "pas_serkan", "name": "Pas Serkan", "modelId": "yildiz_78", "color": "#d99e2b", "neon": "#f5d138", "skill": 0.88},
			{"id": "gazci_ferhat", "name": "Gazcı Ferhat", "modelId": "simsek_gt", "color": "#f0b829", "neon": "#3eff6b", "skill": 0.79},
			{"id": "kontak_vedat", "name": "Kontak Vedat", "modelId": "tuner_civic", "color": "", "neon": "#3eff6b", "skill": 0.81},
			{"id": "lastik_okan", "name": "Lastik Okan", "modelId": "peugeot_206", "color": "", "neon": "#ff42e2", "skill": 0.80}
		]
	},
	{
		"id": "gece", "name": "Gece Ligi", "badge": "league_3", "color": "#ffd24a",
		"desc": "Vadinin en hızlıları. Gündüz kimse adlarını söylemez.",
		"rounds": 7, "routes": ["vadi_cevre", "vadi_dogu", "sanayi_turu", "vadi_bati", "kasaba_bulvari"], "home": "vadi_cevre",
		"entry": 800, "prize": 4200, "season_prizes": [9000, 4500, 2200], "final_entry": 2000, "final_prize": 20000, "final_respect": 50,
		"boss": {"id": "karayel", "name": "Karayel", "modelId": "tuner_supra", "color": "", "neon": "#36f5ff", "skill": 0.97, "power": 1.07, "quote": "Yüzümü gören olmadı. Stop lambamı herkes bilir."},
		"drivers": [
			{"id": "baykus_ersin", "name": "Baykuş Ersin", "modelId": "tuner_skyline", "color": "", "neon": "#36f5ff", "skill": 0.90},
			{"id": "jilet_tekin", "name": "Jilet Tekin", "modelId": "tuner_evo", "color": "", "neon": "#ff3838", "skill": 0.95},
			{"id": "golge_selin", "name": "Gölge Selin", "modelId": "tuner_rx7", "color": "", "neon": "#b038ff", "skill": 0.94},
			{"id": "nitro_baris", "name": "Nitro Barış", "modelId": "tuner_supra", "color": "", "neon": "#f5d138", "skill": 0.88},
			{"id": "neon_ceren", "name": "Neon Ceren", "modelId": "tuner_s15", "color": "", "neon": "#ff42e2", "skill": 0.93},
			{"id": "firtina_nil", "name": "Fırtına Nil", "modelId": "tuner_evo", "color": "", "neon": "#3eff6b", "skill": 0.89},
			{"id": "duman_zeki", "name": "Duman Zeki", "modelId": "tuner_s15", "color": "", "neon": "#f5d138", "skill": 0.87}
		]
	}
]

# --- Durum -------------------------------------------------------------------
static func new_state(tier: int = 0) -> Dictionary:
	var st: Dictionary = {"tier": clampi(tier, 0, LEAGUES.size() - 1), "season": 0, "champion": false, "finalTries": 0}
	begin_season(st)
	return st

static func begin_season(st: Dictionary) -> void:
	var lg := league_of(st)
	st["season"] = int(st.get("season", 0)) + 1
	st["round"] = 0
	st["phase"] = "season"
	st["finalTries"] = 0
	st["points"] = {ME: 0}
	st["wins"] = {ME: 0}
	st["gain"] = {}
	st["met"] = {}
	for d in lg["drivers"]:
		st["points"][d["id"]] = 0
		st["wins"][d["id"]] = 0
		st["met"][d["id"]] = 0
	st["calendar"] = _roll_calendar(lg)

## Aynı rota iki yarış üst üste gelmez.
static func _roll_calendar(lg: Dictionary) -> Array:
	var out: Array = []
	var bag: Array = []
	while out.size() < int(lg["rounds"]):
		if bag.is_empty():
			bag = lg["routes"].duplicate()
			bag.shuffle()
			if not out.is_empty() and str(bag[0]) == str(out[-1]["routeId"]): bag.push_back(bag.pop_front())
		out.append({"routeId": str(bag.pop_front()), "reverse": randf() < 0.5, "place": 0})
	return out

static func state() -> Dictionary:
	return GameState.s["league"]

static func league_of(st: Dictionary) -> Dictionary:
	return LEAGUES[clampi(int(st["tier"]), 0, LEAGUES.size() - 1)]

static func current() -> Dictionary:
	return league_of(state())

static func is_final(st: Dictionary) -> bool:
	return str(st.get("phase", "")) == "final"

static func is_champion() -> bool:
	return bool(GameState.s.get("league", {}).get("champion", false))

## Kazanılan lig sayısı (0-3); kupa rafı ve hedefler bunu okur.
static func cups() -> int:
	var st: Dictionary = GameState.s.get("league", {})
	return int(st.get("tier", 0)) + (1 if bool(st.get("champion", false)) else 0)

## Kayıttaki lig bilgisi bu sürümün kadrosu ve rotalarıyla uyuşuyor mu?
static func is_valid(st: Variant) -> bool:
	if not st is Dictionary or not st.has("tier") or not st.has("phase") or not st.get("calendar") is Array or not st.get("points") is Dictionary: return false
	var lg := league_of(st)
	if st["calendar"].size() != int(lg["rounds"]) or not int(st.get("round", -1)) in range(int(lg["rounds"]) + 1): return false
	for c in st["calendar"]:
		if Underground.get_route(str(c["routeId"])).is_empty(): return false
	for d in lg["drivers"]:
		if not st["points"].has(d["id"]): return false
	return st["points"].has(ME)

## Lig gelmeden önceki kayıtlar: kadroyu saygınlık belirliyordu, oyuncu aynı kadroda kalsın.
static func tier_for_respect(respect: int) -> int:
	return 2 if respect >= 90 else (1 if respect >= 40 else 0)

# --- Tablo -------------------------------------------------------------------
## Sıralama: puan, galibiyet, eşitlikte oyuncu önde.
static func standings(st: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"id": ME, "name": "SEN", "modelId": "", "color": "", "neon": "#36f5ff", "is_me": true}]
	for d in league_of(st)["drivers"]:
		out.append({"id": d["id"], "name": d["name"], "modelId": d["modelId"], "color": d["color"], "neon": d["neon"], "is_me": false})
	for i in range(out.size()):
		var id: String = out[i]["id"]
		out[i]["points"] = int(st["points"].get(id, 0))
		out[i]["wins"] = int(st["wins"].get(id, 0))
		out[i]["gain"] = int(st["gain"].get(id, 0))
		out[i]["idx"] = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["points"] != b["points"]: return a["points"] > b["points"]
		if a["wins"] != b["wins"]: return a["wins"] > b["wins"]
		return a["idx"] < b["idx"])
	return out

static func my_place(st: Dictionary) -> int:
	var t := standings(st)
	for i in range(t.size()):
		if t[i]["is_me"]: return i + 1
	return t.size()

# --- Gecenin yarışı ------------------------------------------------------------
static func night_race(st: Dictionary) -> Dictionary:
	var lg := league_of(st)
	var final: bool = is_final(st)
	var slot: Dictionary = {"routeId": lg["home"], "reverse": false}
	if not final: slot = st["calendar"][clampi(int(st["round"]), 0, st["calendar"].size() - 1)]
	var r: Dictionary = Underground.get_route(str(slot["routeId"]))
	var reverse: bool = bool(slot["reverse"])
	var path := RacePath.from_tiles(r["loop"], reverse)
	var spots := path.straight_spots()
	var start_s: float = spots[randi() % spots.size()] if not spots.is_empty() else 0.0
	var start: Vector2 = path.point_at(start_s) / 32.0
	var rivals: Array = []
	if final: rivals.append(_rival(lg["boss"]))
	else:
		for d in _pick_rivals(st, lg): rivals.append(_rival(d))
	return {
		"kind": "final" if final else "league", "tier": int(st["tier"]), "season": int(st["season"]), "round": int(st["round"]), "rounds": int(lg["rounds"]),
		"routeId": str(r["id"]), "scene": str(r["scene"]), "routeName": str(r["routeName"]) + (" (Ters)" if reverse else ""),
		"laps": int(r["laps"]), "reverse": reverse, "startS": start_s, "startX": start.x, "startY": start.y,
		"entryFee": Economy.cost(lg["final_entry"] if final else lg["entry"]), "prizeMoney": Economy.earn(lg["final_prize"] if final else lg["prize"]),
		"rivals": rivals, "completedTonight": false
	}

static func _rival(d: Dictionary) -> Dictionary:
	return {"id": d["id"], "name": d["name"], "modelId": d["modelId"], "neon": d["neon"], "color": d["color"], "skill": d["skill"], "power": float(d.get("power", 1.0))}

## Sezon boyunca herkesle dengeli karşılaşılsın diye en az yarışılan üç rakip gelir.
static func _pick_rivals(st: Dictionary, lg: Dictionary) -> Array:
	var pool: Array = lg["drivers"].duplicate()
	pool.shuffle()
	var met: Dictionary = st["met"]
	var out: Array = []
	while out.size() < 3:
		var best: int = 0
		for i in range(1, pool.size()):
			if int(met.get(pool[i]["id"], 0)) < int(met.get(pool[best]["id"], 0)): best = i
		out.append(pool.pop_at(best))
	return out

## Ekranlarda yarışın adı.
static func race_title(nr: Dictionary) -> String:
	if str(nr.get("kind", "")) != "final": return "Lig Yarışı"
	return "Şampiyonluk Yarışı" if int(nr["tier"]) == LEAGUES.size() - 1 else "Yükselme Yarışı"

static func race_line(nr: Dictionary) -> String:
	var lg: Dictionary = LEAGUES[int(nr["tier"])]
	if str(nr["kind"]) == "final": return Loc.f("%s • %s", [lg["name"], race_title(nr)])
	return Loc.f("%s • Yarış %d/%d", [lg["name"], int(nr["round"]) + 1, int(nr["rounds"])])

# --- Sonuç -------------------------------------------------------------------
## order: bitiş sırasıyla sürücü kimlikleri (oyuncu ME). Tabloyu işler, olanları döndürür:
##  event: "" | "season_over" | "final_open" | "title_kept" | "promoted" | "champion" | "final_lost"
static func settle(setup: Dictionary, order: Array, dnf: bool) -> Dictionary:
	var st := state()
	var lg := league_of(st)
	var out: Dictionary = {"tier": int(st["tier"]), "event": "", "points": 0, "money": 0, "table": [], "place": 0, "before": my_place(st), "round": int(st["round"]) + 1, "rounds": int(lg["rounds"])}
	if str(setup["kind"]) == "final":
		out["round"] = int(lg["rounds"])
		if order[0] == ME and not dnf:
			if int(st["tier"]) >= LEAGUES.size() - 1:
				st["champion"] = true
				out["event"] = "champion"
			else:
				st["tier"] = int(st["tier"]) + 1
				st["season"] = 0
				out["event"] = "promoted"
			begin_season(st)
		else:
			st["finalTries"] = int(st.get("finalTries", 0)) + 1
			out["event"] = "final_lost"
		return out

	st["gain"] = {}
	_award(st, order, dnf)
	_award(st, _simulate_others(lg, order), false)
	for id in order:
		if id != ME: st["met"][id] = int(st["met"].get(id, 0)) + 1
	st["calendar"][int(st["round"])]["place"] = order.size() + 1 if dnf else order.find(ME) + 1
	st["round"] = int(st["round"]) + 1
	out["points"] = int(st["gain"].get(ME, 0))
	out["table"] = standings(st)
	out["place"] = my_place(st)
	if int(st["round"]) < int(lg["rounds"]): return out

	# Sezon bitti
	var place: int = out["place"]
	if place <= PROMOTE_PLACES: out["money"] = Economy.earn(lg["season_prizes"][place - 1])
	if bool(st["champion"]):
		out["event"] = "title_kept" if place == 1 else "season_over"
		begin_season(st)
	elif place <= PROMOTE_PLACES:
		out["event"] = "final_open"
		st["phase"] = "final"
	else:
		out["event"] = "season_over"
		begin_season(st)
	return out

static func _award(st: Dictionary, order: Array, dnf: bool) -> void:
	for i in range(order.size()):
		var id: String = str(order[i])
		var p: int = 0 if dnf and id == ME else POINTS[mini(i, POINTS.size() - 1)]
		st["gain"][id] = p
		st["points"][id] = int(st["points"].get(id, 0)) + p
		if i == 0: st["wins"][id] = int(st["wins"].get(id, 0)) + 1

## Oyuncuyla yarışmayan dört rakibin aynı geceki yarışı: araç ve beceri belirler, biraz da şans.
static func _simulate_others(lg: Dictionary, order: Array) -> Array:
	var field: Array = []
	for d in lg["drivers"]:
		if d["id"] in order: continue
		field.append([Underground.pace(Underground.rival_vehicle(d)) * lerpf(0.90, 1.0, float(d["skill"])) + randfn(0.0, 16.0), d["id"]])
	field.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return field.map(func(f: Array) -> String: return str(f[1]))
