extends Node
## NFSU2 × SLRR × SRS × Juiced Underground Core System:
## 1) SLRR Engine Internals + Live Dyno HP/Torque/0-100 Calculator
## 2) NFSU2 Visual Star Rating (0.0★ - 10.0★) + Magazine Cover Shoots
## 3) Juiced / SRS Rival Street Crews, Respect, Cash Betting & Pink Slip (Ruhsatına!) Races

const SLRR_PARTS: Array[Dictionary] = [
	{"id": "cold_air_intake", "name": "Karbon Soğuk Hava Girişi", "price": 1400, "hp": 14, "desc": "Motorun nefes almasını açar (+14 HP)."},
	{"id": "race_camshaft", "name": "Yarış Eksantrik Mili", "price": 2800, "hp": 24, "desc": "Üst devirlerde agresif güç artışı (+24 HP)."},
	{"id": "forged_pistons", "name": "Dövme Piston & Çelik Kol", "price": 4600, "hp": 32, "desc": "Yüksek turbo basıncına dayanıklı blok (+32 HP)."},
	{"id": "ecu_standalone", "name": "Standalone Yarış ECU Beyni", "price": 5200, "hp": 38, "desc": "İnce yakıt/avans haritası & launch control (+38 HP)."},
	{"id": "big_intercooler", "name": "Büyük Intercooler & Wastegate", "price": 6400, "hp": 45, "desc": "24 PSI'a kadar güvenli yüksek basınç (+45 HP)."}
]

const MAGAZINES: Array[Dictionary] = [
	{"id": "mag_sokak", "title": "Sokak Drift Dergisi Kapağı", "min_stars": 3.0, "reward_money": 1800, "reward_respect": 20, "desc": "Aracın 3.0★ görsel puana ulaşınca yerel tuner dergisine kapak olur!"},
	{"id": "mag_turbomag", "title": "TurboMag TR Özel Sayı", "min_stars": 6.0, "reward_money": 4800, "reward_respect": 40, "desc": "6.0★ görsel puanla ulusal modifiye dergisinde tam sayfa çekim!"},
	{"id": "mag_underground", "title": "Underground Legend Dünya Kapağı", "min_stars": 8.5, "reward_money": 11000, "reward_respect": 70, "desc": "8.5★ üzeri tam donanımlı efsane araçlar için zirve kapak çekimi!"}
]

const CREWS: Array[Dictionary] = [
	{
		"id": "crew_vadi_drift",
		"name": "Vadi Drift Team",
		"boss": "Kaan (Silvia S15)",
		"car_model": "tuner_s15",
		"car_name": "Kaan'ın Drift S15 Spec-R",
		"min_respect": 0,
		"pink_slip_respect": 30,
		"bet_min": 500,
		"bet_max": 2500,
		"boss_power": 1.0, "boss_skill": 0.84,
		"scene": "valley_highway",
		"color": "#f5d138",
		"desc": "Vadi otoyolunun drift ekibi. İlk saygını burada kazan!"
	},
	{
		"id": "crew_sanayi_redline",
		"name": "Sanayi Redline",
		"boss": "Emre (RX-7 FD3S)",
		"car_model": "tuner_rx7",
		"car_name": "Emre'nin Twin-Turbo RX-7",
		"min_respect": 40,
		"pink_slip_respect": 75,
		"bet_min": 1000,
		"bet_max": 4500,
		"boss_power": 1.06, "boss_skill": 0.92,
		"scene": "industrial_zone",
		"color": "#ff42e2",
		"desc": "Sanayi gecelerinin rotary canavarları. Yüksek bahisli kapışmalar!"
	},
	{
		"id": "crew_gece_krallari",
		"name": "Gece Kralları",
		"boss": "Efsane GT-R R34",
		"car_model": "tuner_skyline",
		"car_name": "Kral'ın Bayside R34 GT-R",
		"min_respect": 90,
		"pink_slip_respect": 120,
		"bet_min": 2000,
		"bet_max": 7500,
		"boss_power": 1.12, "boss_skill": 0.97,
		"scene": "town_center",
		"color": "#36f5ff",
		"desc": "KoçVadisi yeraltı sahnesinin zirvesi. Ruhsatına yarışta R34'ü kap!"
	}
]

func get_respect() -> int:
	return int(GameState.s.get("scenarioFlags", {}).get("street_respect", 0))

func add_respect(amt: int) -> void:
	var flags: Dictionary = GameState.s["scenarioFlags"]
	flags["street_respect"] = maxi(0, int(flags.get("street_respect", 0)) + amt)
	GameState.state_changed.emit()

func ensure_tuning(v: Dictionary) -> Dictionary:
	if not v.has("engineTuning") or typeof(v["engineTuning"]) != TYPE_DICTIONARY:
		v["engineTuning"] = {"parts": [], "boostPsi": 8.0, "ecuMap": 1.0, "gearRatio": 1.0}
	return v["engineTuning"]

func install_slrr_part(v: Dictionary, part_id: String) -> bool:
	if str(v.get("category", "")) == "scooter":
		GameState.notify("Yarış motoru parçaları scooter'a takılmaz!", "warn")
		return false
	var t := ensure_tuning(v)
	var parts: Array = t["parts"]
	if parts.has(part_id):
		GameState.notify("Bu motor parçası zaten takılı!", "info")
		return false
	for p in SLRR_PARTS:
		if p["id"] == part_id:
			if int(GameState.s["money"]) < Economy.cost(p["price"]):
				GameState.notify(Loc.f("Yetersiz bakiye! (%d TL)", [Economy.cost(p["price"])]), "bad")
				return false
			var pcost: int = Economy.cost(p["price"])
			GameState.s["money"] = int(GameState.s["money"]) - pcost
			GameState.record_stat("expenseParts", pcost)
			parts.append(part_id)
			RetroAudio.wrench()
			GameState.notify(Loc.f("%s takıldı! (+%d HP — Dyno'da test et!)", [p["name"], int(p["hp"])]), "good")
			GameState.state_changed.emit()
			return true
	return false

func _stock_hp(v: Dictionary) -> float:
	var hp: float = 95.0
	match str(v.get("category", "sedan")):
		"scooter": hp = 14.0
		"economy": hp = 88.0
		"classic": hp = 115.0
		"sedan": hp = 135.0
		"commercial": hp = 145.0
		"suv": hp = 175.0
		"sport": hp = 265.0
		"tuner": hp = 290.0
	var tm: Dictionary = v.get("tunerMods", {})
	if bool(tm.get("exhaust", false)): hp += 18.0
	if bool(tm.get("turbo", false)): hp += 65.0
	if bool(tm.get("nos", false)): hp += 40.0
	return hp

func _parts_hp(v: Dictionary) -> float:
	var hp: float = 0.0
	for pid in ensure_tuning(v).get("parts", []):
		for sp in SLRR_PARTS:
			if sp["id"] == pid: hp += float(sp["hp"])
	return hp

## Süspansiyon ve gövde kitlerinin yol tutuşa katkısı.
func _handling_bonus(v: Dictionary) -> float:
	var tm: Dictionary = v.get("tunerMods", {})
	var bonus: float = 0.0
	for item in Catalog.TUNER_BODY_CATALOG:
		if tm.has(item["key"]) and tm[item["key"]] == item["value"]:
			bonus += float(item.get("handlingBonus", 0.0))
	for item in Catalog.TUNER_ENGINE_CATALOG:
		if bool(tm.get(item["key"], false)): bonus += float(item.get("handling", 0.0))
	return bonus

## Aracın yoldaki gerçek değerleri. Sürüş, rakipler ve dyno aynı yerden okur.
## (Egzoz/turbo/NOS satın alınırken maxSpeed ve accel'e zaten işleniyor.)
func drive_stats(v: Dictionary) -> Dictionary:
	if v.has("guest"): return {"maxSpeed": float(v["maxSpeed"]), "accel": float(v["accel"]), "handling": float(v["handling"])}
	var t := ensure_tuning(v)
	var stock: float = _stock_hp(v)
	var ratio: float = clampf((stock + _parts_hp(v)) / stock, 1.0, 2.0)
	var boost: float = float(t.get("boostPsi", 8.0))
	var ecu: float = float(t.get("ecuMap", 1.0))
	var gear: float = clampf(float(t.get("gearRatio", 1.0)), 0.82, 1.22)
	return {
		"maxSpeed": float(v.get("maxSpeed", 240.0)) * pow(ratio, 0.32) * (1.0 + boost * 0.012 + (ecu - 1.0) * 0.25) / gear,
		"accel": float(v.get("accel", 320.0)) * pow(ratio, 0.70) * (1.0 + boost * 0.018 + (ecu - 1.0) * 0.35) * gear,
		"handling": float(v.get("handling", 3.8)) + _handling_bonus(v)
	}

func has_nitro(v: Dictionary) -> bool:
	return bool(v.get("tunerMods", {}).get("nos", false)) or str(v.get("category", "")) in ["tuner", "sport"]

func has_turbo(v: Dictionary) -> bool:
	if v.is_empty(): return false
	if bool(v.get("tunerMods", {}).get("turbo", false)): return true
	for m in v.get("mods", []):
		if "turbo" in str(m).to_lower(): return true
	for pid in v.get("engineTuning", {}).get("parts", []):
		if "turbo" in str(pid).to_lower() or "intercooler" in str(pid).to_lower(): return true
	return false

## Motor/egzoz modifiye düzeyi (0 = stok motor: asla egzoz patlaması ve alev olmaz; 1..5 = modifiye arttıkça artar).
func exhaust_mod_level(v: Dictionary) -> int:
	if v.is_empty(): return 0
	if str(v.get("category", "")) == "scooter": return 0
	if v.has("guest") and float(v.get("size", [80, 48])[0]) < 60.0: return 0 # karting
	var lvl: int = 0
	var tm: Dictionary = v.get("tunerMods", {})
	if bool(tm.get("exhaust", false)): lvl += 1
	if bool(tm.get("turbo", false)): lvl += 2
	if bool(tm.get("nos", false)): lvl += 1
	var et: Dictionary = v.get("engineTuning", {})
	var parts: Array = et.get("parts", [])
	if parts.size() >= 1: lvl += 1
	if parts.size() >= 3: lvl += 1
	if float(et.get("ecuMap", 1.0)) >= 1.12 or float(et.get("boostPsi", 8.0)) >= 13.0: lvl += 1
	return lvl

func calc_dyno(v: Dictionary) -> Dictionary:
	var t := ensure_tuning(v)
	var gear: float = clampf(float(t.get("gearRatio", 1.0)), 0.85, 1.2)
	var peak_hp: float = (_stock_hp(v) + _parts_hp(v)) * (1.0 + float(t.get("boostPsi", 8.0)) * 0.018) * float(t.get("ecuMap", 1.0))
	return {
		"hp": int(round(peak_hp)),
		"torque": int(round(peak_hp * 1.24)),
		"topKmh": int(round(float(drive_stats(v)["maxSpeed"]) * CarPhysics.KMH)),
		"zeroTo100": snappedf(clampf(12.5 - (peak_hp / 52.0) * gear, 2.4, 14.0), 0.1)
	}

func calc_visual_rating(v: Dictionary) -> float:
	if v.is_empty(): return 0.0
	var stars: float = 0.5 if float(v.get("condition", 50.0)) >= 80.0 else 0.2
	if str(v.get("category", "")) in ["tuner", "sport"]: stars += 1.0
	if bool(v.get("isHeritage", false)) and int(v.get("heritageStage", 0)) >= 6: stars += 1.8
	var tm: Dictionary = v.get("tunerMods", {})
	if tm.has("paintColor") and str(tm["paintColor"]) != "": stars += 1.2
	if tm.has("stripeColor") and tm["stripeColor"] != null and str(tm["stripeColor"]) != "": stars += 0.8
	var bk: String = str(tm.get("bodykit", "none"))
	if bk == "street": stars += 1.4
	elif bk == "widebody": stars += 2.3
	if bool(tm.get("carbonHood", false)): stars += 1.1
	var wg: String = str(tm.get("wing", "none"))
	if wg == "lip": stars += 0.7
	elif wg == "gt_wing": stars += 1.3
	if tm.has("underglow") and tm["underglow"] != null and str(tm["underglow"]) != "": stars += 1.3
	if bool(tm.get("xenon", false)): stars += 0.7
	if bool(tm.get("subwoofer", false)): stars += 0.9
	return snappedf(clampf(stars, 0.0, 10.0), 0.1)

func shoot_magazine_cover(mag_id: String, v: Dictionary) -> bool:
	var flags: Dictionary = GameState.s["scenarioFlags"]
	if bool(flags.get("done_" + mag_id, false)):
		GameState.notify("Bu dergi kapağını zaten çektin!", "info")
		return false
	var stars := calc_visual_rating(v)
	for mag in MAGAZINES:
		if mag["id"] == mag_id:
			if stars < float(mag["min_stars"]):
				GameState.notify(Loc.f("Bu kapak için en az %.1f★ Görsel Puan gerekli! (Şu an: %.1f★)", [float(mag["min_stars"]), stars]), "warn")
				return false
			flags["done_" + mag_id] = true
			var mag_earn: int = Economy.earn(mag["reward_money"])
			GameState.s["money"] = int(GameState.s["money"]) + mag_earn
			GameState.record_stat("incomeOther", mag_earn)
			GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + 8)
			add_respect(int(mag["reward_respect"]))
			RetroAudio.cash()
			Sim.grant_xp(140)
			GameState.notify(Loc.f("DERGİ KAPAĞI ÇEKİLDİ: %s! +%d TL, +%d Saygı!", [mag["title"], Economy.earn(mag["reward_money"]), int(mag["reward_respect"])]), "good")
			return true
	return false

func award_crew_boss_car(crew: Dictionary) -> void:
	var mid: String = str(crew["car_model"])
	var m: Dictionary = Catalog.CAR_MODEL_MAP.get(mid, {})
	if m.is_empty(): return
	GameState.s["vehicles"].append({
		"uid": "veh_pinkslip_%d" % randi(),
		"modelId": mid,
		"name": str(crew["car_name"]) + " (Ruhsat)",
		"category": "tuner",
		"color": str(crew["color"]),
		"condition": 96.0,
		"fuel": float(m["maxFuel"]),
		"maxFuel": float(m["maxFuel"]),
		"maxSpeed": float(m["maxSpeed"]) + 28.0,
		"accel": float(m["accel"]) + 40.0,
		"handling": float(m["handling"]) + 0.3,
		"purchasePrice": 0,
		"investedCost": 0,
		"mods": [],
		"tunerMods": {"underglow": str(crew["color"]), "xenon": true, "wing": "gt_wing", "turbo": true, "nos": true},
		"forSale": false,
		"askingPrice": 0,
		"daysListed": 0,
		"parkedScene": "home_yard"
	})
	GameState.notify(Loc.f("RUHSATI ALDIN!! %s artık senin garajında!", [crew["car_name"]]), "good")
	GameState.state_changed.emit()

# ---------------------------------------------------------------------------
# GECE YARIŞLARI: kadro, gecenin yarışı ve ödüller
# ---------------------------------------------------------------------------
const RACE_OPEN_MINUTE: int = 21 * 60
const RACE_CLOSE_MINUTE: int = 25 * 60 + 15  ## 01:15'ten sonra kimse kalmaz
const RACE_DURATION_MINUTES: float = 30.0

var session: RaceSession = null

func is_racing() -> bool:
	return session != null and session.is_running()

func get_route(route_id: String) -> Dictionary:
	for r in Catalog.RACE_ROUTES:
		if str(r["id"]) == route_id: return r
	return {}

## Bu gecenin yarışını lig takvimi belirler (StreetLeague).
func roll_night_race() -> Dictionary:
	return StreetLeague.night_race(StreetLeague.state())

## Lig öncesi ya da bozuk kayıtları lig düzenine geçirir; o gece yarışıldıysa öyle kalır.
func ensure_league() -> void:
	var s: Dictionary = GameState.s
	var fresh: bool = not StreetLeague.is_valid(s.get("league"))
	if fresh: s["league"] = StreetLeague.new_state(StreetLeague.tier_for_respect(get_respect()))
	var nr: Dictionary = s.get("nightRace", {})
	if fresh or not nr.has("kind") or get_route(str(nr.get("routeId", ""))).is_empty():
		var done: bool = bool(nr.get("completedTonight", false))
		s["nightRace"] = roll_night_race()
		s["nightRace"]["completedTonight"] = done
	TrackDay.ensure()
	MotorLeague.ensure()
	DesertMile.ensure()

func is_race_hour() -> bool:
	var m: float = float(GameState.s.get("timeMinutes", 0.0))
	return m >= RACE_OPEN_MINUTE and m < RACE_CLOSE_MINUTE

## Bu gecenin sokak yarışı şu an o bölgede toplanmış mı?
func is_meetup_live(scene_id: String = "") -> bool:
	var nr: Dictionary = GameState.s.get("nightRace", {})
	if not nr.has("routeId") or bool(nr.get("completedTonight", false)) or not is_race_hour(): return false
	return scene_id == "" or str(nr["scene"]) == scene_id

## Rakibin sanal aracı; oyuncunun aracıyla aynı formüllerden geçer.
func rival_vehicle(rv: Dictionary) -> Dictionary:
	var m: Dictionary = Catalog.CAR_MODEL_MAP[str(rv["modelId"])]
	return {"modelId": m["id"], "category": m["category"], "maxSpeed": float(m["maxSpeed"]) * float(rv.get("power", 1.0)),
		"accel": float(m["accel"]) * float(rv.get("power", 1.0)), "handling": float(m["handling"]), "tunerMods": {}}

## Araçları kabaca kıyaslamak için tek sayı.
func pace(v: Dictionary) -> float:
	var st := drive_stats(v)
	var top: float = float(st["maxSpeed"]) * (0.72 if float(v.get("condition", 100.0)) < 40.0 else 1.0)
	return top * 0.55 + float(st["accel"]) * 0.30 + float(st["handling"]) * 22.0 + (18.0 if has_nitro(v) else 0.0)

func best_drivable_vehicle() -> Dictionary:
	var best: Dictionary = {}
	for v in GameState.s.get("vehicles", []):
		if GameState.is_vehicle_drivable(v) and (best.is_empty() or pace(v) > pace(best)): best = v
	return best

func crew_race_setup(crew: Dictionary, bet: int, pink_slip: bool) -> Dictionary:
	var route: Dictionary = {}
	for r in Catalog.RACE_ROUTES:
		if str(r["scene"]) == str(crew["scene"]): route = r; break
	var path := RacePath.from_tiles(route["loop"])
	var spots := path.straight_spots()
	return {
		"routeId": str(route["id"]), "scene": str(route["scene"]), "routeName": str(crew["name"]), "laps": int(route["laps"]), "reverse": false,
		"startS": spots[spots.size() / 2] if not spots.is_empty() else 0.0, "entryFee": bet, "prizeMoney": bet * 2,
		"rivals": [{"name": str(crew["boss"]), "modelId": str(crew["car_model"]), "neon": str(crew["color"]), "color": "", "skill": float(crew["boss_skill"]), "power": float(crew["boss_power"])}],
		"crew": crew, "pinkSlip": pink_slip
	}

## Çete yarışı şu an neden yapılamaz? Boş metin = yapılabilir.
func crew_block_reason(crew: Dictionary, pink_slip: bool) -> String:
	var flags: Dictionary = GameState.s["scenarioFlags"]
	if not is_race_hour(): return "Ekipler yalnız 21:00 - 01:15 arası sokakta!"
	if int(flags.get("raced_" + str(crew["id"]), 0)) == int(GameState.s["totalDays"]): return "Bu gece bu ekiple yarıştın, yarın gel!"
	if pink_slip and bool(flags.get("won_car_" + str(crew["id"]), false)): return "Bu patronun ruhsatını zaten aldın!"
	return ""

## Yarış bitince para, saygı, deneyim ve lig puanını işler. Sonuç ekranında gösterilecekleri döndürür.
## result: RaceSession'ın verdiği {place, rows, dnf}
func settle_race(setup: Dictionary, result: Dictionary) -> Dictionary:
	var place: int = int(result["place"])
	var league: Dictionary = {}
	var s: Dictionary = GameState.s
	var money: int = 0
	var respect: int = 0
	var xp: int = 0
	var note: String = ""
	var track: Dictionary = {}
	var motor: Dictionary = {}
	var mile: Dictionary = {}
	if str(setup.get("kind", "")) == "motor" or setup.has("ride"):
		var got: Dictionary = MotorLeague.settle(setup, result)
		money = got["money"]; respect = got["respect"]; xp = got["xp"]; motor = got["motor"]
	elif str(setup.get("kind", "")) == "mile":
		var got: Dictionary = DesertMile.settle(setup, result)
		money = got["money"]; respect = got["respect"]; xp = got["xp"]; mile = got["mile"]
	elif str(setup.get("kind", "")) in ["track", "practice"]:
		var got: Dictionary = TrackDay.settle(setup, result)
		money = got["money"]; respect = got["respect"]; xp = got["xp"]; track = got["track"]
	elif str(setup.get("kind", "")) == "story":
		var got: Dictionary = Story.settle(setup, result)
		money = got["money"]; respect = got["respect"]; xp = got["xp"]; note = got["note"]
	elif setup.has("crew"):
		var crew: Dictionary = setup["crew"]
		var pink: bool = bool(setup["pinkSlip"])
		s["scenarioFlags"]["raced_" + str(crew["id"])] = int(s["totalDays"])
		if place == 1:
			respect = 25 if pink else 12
			xp = 180 if pink else 95
			if pink:
				s["scenarioFlags"]["won_car_" + str(crew["id"])] = true
				award_crew_boss_car(crew)
				note = Loc.f("%s artık senin!", [crew["car_name"]])
			else: money = int(setup["prizeMoney"])
		elif pink:
			var lost_uid: String = str(s["drivingVehicleUid"])
			note = Loc.f("%s ruhsatını %s aldı.", [str(GameState.get_vehicle(lost_uid).get("name", "Aracının")), crew["boss"]])
			s["drivingVehicleUid"] = ""
			for i in range(s["vehicles"].size()):
				if s["vehicles"][i]["uid"] == lost_uid: s["vehicles"].remove_at(i); break
	else:
		var prize: int = int(setup["prizeMoney"])
		league = StreetLeague.settle(setup, result["rows"].map(func(r: Dictionary) -> String: return str(r["id"])), bool(result["dnf"]))
		if str(setup["kind"]) == "final":
			var won: bool = place == 1 and not bool(result["dnf"])
			money = prize if won else 0
			respect = int(StreetLeague.LEAGUES[int(setup["tier"])]["final_respect"]) if won else 0
			xp = 300 if won else 40
		else:
			money = [0, prize, int(prize * 0.45), int(prize * 0.15), 0][clampi(place, 0, 4)]
			respect = [0, 15, 6, 3, 0][clampi(place, 0, 4)]
			xp = [0, 120, 60, 40, 20][clampi(place, 0, 4)]
		money += int(league["money"])
		s["nightRace"]["completedTonight"] = true
		if not bool(result["dnf"]): s["scenarioFlags"]["raced_league"] = true
		DesertMile.after_league(league)
	s["money"] = int(s["money"]) + money
	s["todayStats"]["incomeRaces"] = int(s["todayStats"]["incomeRaces"]) + money
	s["timeMinutes"] = float(s["timeMinutes"]) + (12.0 if str(setup.get("mode", "")) == "drag" else RACE_DURATION_MINUTES)
	add_respect(respect)
	if xp > 0: Sim.grant_xp(xp)
	if money > 0: RetroAudio.cash()
	var rep := {"money": money, "respect": respect, "xp": xp, "note": note, "league": league, "track": track, "motor": motor, "mile": mile}
	rep["trophies"] = Trophies.from_race(setup, result, rep)
	return rep
