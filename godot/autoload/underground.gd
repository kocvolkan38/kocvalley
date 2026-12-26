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
		"rival_speed": 275.0,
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
		"rival_speed": 315.0,
		"scene": "industrial_zone",
		"color": "#ff42e2",
		"desc": "Sanayi gecelerinin rotary canavarları. Yüksek bahisli kapışmalar!"
	},
	{
		"id": "crew_gece_krallari",
		"name": "Gece Kralları (Underground Kings)",
		"boss": "Efsane GT-R R34",
		"car_model": "tuner_skyline",
		"car_name": "Kral'ın Bayside R34 GT-R",
		"min_respect": 90,
		"pink_slip_respect": 120,
		"bet_min": 2000,
		"bet_max": 7500,
		"rival_speed": 355.0,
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
	var t := ensure_tuning(v)
	var parts: Array = t["parts"]
	if parts.has(part_id):
		GameState.notify("Bu motor parçası zaten takılı!", "info")
		return false
	for p in SLRR_PARTS:
		if p["id"] == part_id:
			if int(GameState.s["money"]) < int(p["price"]):
				GameState.notify("Yetersiz bakiye! (%d TL)" % int(p["price"]), "bad")
				return false
			GameState.s["money"] = int(GameState.s["money"]) - int(p["price"])
			parts.append(part_id)
			RetroAudio.wrench()
			GameState.notify("%s takıldı! (+%d HP — Dyno'da test et!)" % [p["name"], int(p["hp"])], "good")
			GameState.state_changed.emit()
			return true
	return false

func calc_dyno(v: Dictionary) -> Dictionary:
	var base_hp: float = 95.0
	match str(v.get("category", "sedan")):
		"scooter": base_hp = 14.0
		"economy": base_hp = 88.0
		"classic": base_hp = 115.0
		"sedan": base_hp = 135.0
		"commercial": base_hp = 145.0
		"suv": base_hp = 175.0
		"sport": base_hp = 265.0
		"tuner": base_hp = 290.0

	var t := ensure_tuning(v)
	var extra_hp := 0.0
	for pid in t.get("parts", []):
		for sp in SLRR_PARTS:
			if sp["id"] == pid:
				extra_hp += float(sp["hp"])
	var tm: Dictionary = v.get("tunerMods", {})
	if bool(tm.get("exhaust", false)): extra_hp += 18.0
	if bool(tm.get("turbo", false)): extra_hp += 65.0
	if bool(tm.get("nos", false)): extra_hp += 40.0

	var boost: float = float(t.get("boostPsi", 8.0))
	var ecu: float = float(t.get("ecuMap", 1.0))
	var gear: float = float(t.get("gearRatio", 1.0))

	var peak_hp: float = (base_hp + extra_hp) * (1.0 + boost * 0.018) * ecu
	var peak_nm: float = peak_hp * 1.24
	var top_kmh: int = int(round((float(v.get("maxSpeed", 250.0)) * 0.62 * (1.0 + boost * 0.01)) / clampf(gear, 0.85, 1.2)))
	var zero_to_100: float = clampf(12.5 - (peak_hp / 52.0) * clampf(gear, 0.85, 1.2), 2.4, 14.0)
	return {
		"hp": int(round(peak_hp)),
		"torque": int(round(peak_nm)),
		"topKmh": top_kmh,
		"zeroTo100": snappedf(zero_to_100, 0.1)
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
				GameState.notify("Bu kapak için en az %.1f★ Görsel Puan gerekli! (Şu an: %.1f★)" % [float(mag["min_stars"]), stars], "warn")
				return false
			flags["done_" + mag_id] = true
			GameState.s["money"] = int(GameState.s["money"]) + int(mag["reward_money"])
			GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + 8)
			add_respect(int(mag["reward_respect"]))
			RetroAudio.cash()
			Sim.grant_xp(140)
			GameState.notify("DERGİ KAPAĞI ÇEKİLDİ: %s! +%d TL, +%d Saygı!" % [mag["title"], int(mag["reward_money"]), int(mag["reward_respect"])], "good")
			GameState.save_game()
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
	GameState.notify("RUHSATI ALDIN!! %s artık senin garajında!" % crew["car_name"], "good")
	GameState.save_game()
	GameState.state_changed.emit()
