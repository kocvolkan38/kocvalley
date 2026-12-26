extends Node
## 1:1 Port of src/state/gameState.ts — full persistent state, initial generators, bonuses, JSON save/load.

signal state_changed
signal time_changed(minutes: int)
signal day_changed(day: int, season: String, year: int)
signal notification_pushed(text: String, kind: String)
signal daily_report_ready(report: Dictionary)

const SAVE_PATH := "user://kocvalley_save_v1.json"

var s: Dictionary = {} # Exact 1:1 state dictionary matching TS GameState!
var time_scale: float = 1.6 # in-game minutes per real second
var time_paused: bool = false

func _ready() -> void:
	if not load_game():
		reset_new_game()

func _process(delta: float) -> void:
	if time_paused or s.is_empty():
		return
	var prev_min: int = int(s["timeMinutes"])
	s["timeMinutes"] = float(s["timeMinutes"]) + delta * time_scale
	# Gentle hunger & energy simulation matching web prototype
	s["hunger"] = maxf(0.0, float(s["hunger"]) - delta * 0.09)
	if int(s["timeMinutes"]) != prev_min:
		time_changed.emit(int(s["timeMinutes"]))
		Sim.on_minute_tick()
		if int(s["timeMinutes"]) >= Catalog.PASSOUT_MINUTE:
			Sim.sleep_and_advance_day(true)

func reset_new_game() -> void:
	var service_prices: Dictionary = {}
	for sv in Catalog.SERVICES:
		service_prices[sv["id"]] = int(sv["marketPrice"])

	var scooter_m: Dictionary = Catalog.CAR_MODEL_MAP["scooter_50"]
	var dogan_m: Dictionary = Catalog.CAR_MODEL_MAP["dogan_slx"]

	var scooter := {
		"uid": "veh_scooter_1",
		"modelId": scooter_m["id"],
		"name": scooter_m["name"],
		"category": "scooter",
		"color": "#d94a38",
		"condition": 92.0,
		"fuel": 24.0,
		"maxFuel": float(scooter_m["maxFuel"]),
		"maxSpeed": float(scooter_m["maxSpeed"]),
		"accel": float(scooter_m["accel"]),
		"handling": float(scooter_m["handling"]),
		"purchasePrice": 0,
		"investedCost": 0,
		"mods": [],
		"tunerMods": {},
		"forSale": false,
		"askingPrice": 0,
		"daysListed": 0,
		"parkedScene": "home_yard"
	}

	var dogan := {
		"uid": "veh_dogan_heritage",
		"modelId": dogan_m["id"],
		"name": "Tofaş Doğan SLX (Dede Mirası)",
		"category": "classic",
		"color": "#b82925",
		"isHeritage": true,
		"heritageStage": 0,
		"condition": 12.0,
		"fuel": 5.0,
		"maxFuel": float(dogan_m["maxFuel"]),
		"maxSpeed": float(dogan_m["maxSpeed"]),
		"accel": float(dogan_m["accel"]),
		"handling": float(dogan_m["handling"]),
		"purchasePrice": 0,
		"investedCost": 0,
		"mods": [],
		"tunerMods": {},
		"forSale": false,
		"askingPrice": 0,
		"daysListed": 0,
		"parkedScene": "home_garage"
	}

	s = {
		"version": 1,
		"playerName": "Genç Usta",
		"shopName": "Koç Oto Tamir",
		"money": 3500,
		"level": 1,
		"xp": 0,
		"reputation": 15,
		"energy": 100.0,
		"maxEnergy": 100.0,
		"hunger": 85.0,
		"day": 1,
		"totalDays": 1,
		"season": "spring",
		"year": 1,
		"timeMinutes": float(Catalog.START_DAY_MINUTE),
		"currentScene": "home_yard",
		"playerX": 11.0 * 32.0,
		"playerY": 11.0 * 32.0,
		"playerDir": "down",
		"drivingVehicleUid": "",
		"vehicleAngle": 0.0,
		"vehicleSpeed": 0.0,
		"parts": {"motor_oil": 2, "filter_kit": 2, "brake_pad": 1, "antifreeze_can": 2},
		"pantry": {"egg": 2, "tomato": 2, "bread": 2, "water": 2},
		"pendingOrders": [],
		"servicePrices": service_prices,
		"rivalPrices": roll_rival_prices(),
		"ownedFurniture": [],
		"ownedHomeItems": [],
		"shopQueue": [],
		"activeJob": null,
		"apprentices": [],
		"dailyCustomerCooldown": 20,
		"shopOpen": true,
		"vehicles": [scooter, dogan],
		"usedMarket": generate_used_market(1),
		"carDemand": roll_car_demand("spring"),
		"fuelPricePerLiter": 44,
		"npcFriendship": {},
		"npcGiftedToday": {},
		"completedScenarios": [],
		"activeScenarioId": "",
		"scenarioFlags": {},
		"appearance": {
			"shirtColor": "#2c6da8",
			"pantsColor": "#1f2d3d",
			"shoeColor": "#693d22",
			"hatStyle": "cap_red",
			"hairStyle": "short",
			"hairColor": "#2e2017",
			"beardStyle": "none",
			"walkSpeedBonus": 0
		},
		"ownedClothes": ["outfit_mechanic"],
		"ownedShoes": ["shoe_boot"],
		"businesses": create_initial_businesses(),
		"cargoBoxes": [],
		"placedPositions": {},
		"scrapNodes": generate_daily_scrap_nodes(1),
		"usedParts": [],
		"junkDealerStock": generate_junk_dealer_stock(1),
		"phoneTheme": "blue",
		"phoneWallpaper": "sunset",
		"nightRace": roll_night_race(),
		"todayStats": {
			"incomeJobs": 0,
			"incomeSales": 0,
			"incomeRaces": 0,
			"expenseParts": 0,
			"expenseFoodFuel": 0,
			"jobsCompleted": 0
		},
		"lastReport": null,
		"soundMuted": false,
		"musicMuted": false,
		"highContrastFont": false,
		"forceTouchControls": false
	}
	Sim.ensure_welcome_customer()
	state_changed.emit()

func create_initial_businesses() -> Array:
	return [
		{"id": "biz_town_west", "name": "Kasaba Meydanı Köşe Dükkan", "district": "town_center", "buildingLabelKey": "KİRALIK DÜKKAN #1", "baseRent": 280, "dailyRent": 280, "buyPrice": 18000, "status": "vacant", "daysVacant": 1},
		{"id": "biz_town_east", "name": "Kasaba Bulvar Dükkanı", "district": "town_center", "buildingLabelKey": "ÇİÇEK KAFE", "baseRent": 320, "dailyRent": 320, "buyPrice": 22000, "status": "ai_open", "aiName": "Çiçek Kafe (Esnaf)", "daysVacant": 0},
		{"id": "biz_ind_1", "name": "Sanayi Giriş Atölyesi", "district": "industrial_zone", "buildingLabelKey": "KİRALIK ATÖLYE #1", "baseRent": 360, "dailyRent": 360, "buyPrice": 26000, "status": "vacant", "daysVacant": 2},
		{"id": "biz_ind_2", "name": "Sanayi Doğu Garaj Dükkanı", "district": "industrial_zone", "buildingLabelKey": "YILDIZ ELEKTRİK", "baseRent": 390, "dailyRent": 390, "buyPrice": 29000, "status": "ai_open", "aiName": "Yıldız Oto Elektrik (Esnaf)", "daysVacant": 0},
		{"id": "biz_valley_1", "name": "Vadi Yolu İstasyon Yanı", "district": "valley_highway", "buildingLabelKey": "KİRALIK YOL DÜKKANI", "baseRent": 300, "dailyRent": 300, "buyPrice": 21000, "status": "vacant", "daysVacant": 1}
	]

func roll_rival_prices() -> Dictionary:
	var hasan: Dictionary = {}
	var simsek: Dictionary = {}
	for sv in Catalog.SERVICES:
		var mp: float = float(sv["marketPrice"])
		hasan[sv["id"]] = int(round((mp * randf_range(0.94, 1.08)) / 10.0) * 10)
		simsek[sv["id"]] = int(round((mp * randf_range(1.02, 1.18)) / 10.0) * 10)
	return {"hasan": hasan, "simsek": simsek}

func roll_car_demand(season: String) -> Dictionary:
	var base := {
		"scooter": snappedf(randf_range(0.85, 1.15), 0.01),
		"classic": snappedf(randf_range(0.65, 1.38), 0.01),
		"economy": snappedf(randf_range(0.8, 1.25), 0.01),
		"sedan": snappedf(randf_range(0.7, 1.3), 0.01),
		"suv": snappedf(randf_range(0.6, 1.3), 0.01),
		"sport": snappedf(randf_range(0.55, 1.42), 0.01),
		"commercial": snappedf(randf_range(0.75, 1.32), 0.01),
		"tuner": snappedf(randf_range(0.8, 1.45), 0.01)
	}
	if season == "winter":
		base["suv"] = minf(1.45, base["suv"] + 0.25)
		base["sport"] = maxf(0.55, base["sport"] - 0.18)
	elif season == "summer":
		base["sport"] = minf(1.45, base["sport"] + 0.2)
		base["tuner"] = minf(1.48, base["tuner"] + 0.22)
	return base

func generate_used_market(day_num: int) -> Array:
	var sellables: Array = []
	for m in Catalog.CAR_MODELS:
		if m["category"] != "scooter":
			sellables.append(m)
	var notes := [
		"İlk sahibinden, ufak tefek masraflı.",
		"Motor yürür iyi, kaporta boya ister.",
		"Acil nakit ihtiyacı nedeniyle satılık!",
		"Garaj arabası ama uzun süredir yatıyor.",
		"Hasar kayıtlı, ustasına kelepir!"
	]
	var listings: Array = []
	var count := 4 + (day_num % 2)
	for i in range(count):
		var model: Dictionary = sellables[randi() % sellables.size()]
		var cond: int = randi_range(22, 85)
		var cond_f: float = 0.48 + (float(cond) / 100.0) * 0.65
		var price: int = int(round((float(model["baseUsedPrice"]) * cond_f * randf_range(0.85, 1.17)) / 100.0) * 100)
		var colors: Array = model["colors"]
		listings.append({
			"id": "used_%d_%d_%d" % [day_num, i, randi() % 9999],
			"modelId": model["id"],
			"name": model["name"],
			"category": model["category"],
			"color": colors[randi() % colors.size()],
			"condition": cond,
			"km": randi_range(65, 275) * 1000,
			"price": price,
			"sellerNote": notes[randi() % notes.size()]
		})
	return listings

func generate_daily_scrap_nodes(day_num: int) -> Array:
	var part_ids := ["motor_oil", "filter_kit", "brake_pad", "antifreeze_can", "battery_plugs", "tire_set", "clutch_kit", "suspension_kit", "body_kit_parts", "engine_parts"]
	var spots := [
		Vector2i(10, 18), Vector2i(18, 24), Vector2i(26, 12), Vector2i(33, 20),
		Vector2i(39, 26), Vector2i(42, 11), Vector2i(15, 28), Vector2i(29, 28)
	]
	spots.shuffle()
	var out: Array = []
	for i in range(3):
		out.append({
			"id": "scrap_%d_%d" % [day_num, i],
			"x": spots[i].x,
			"y": spots[i].y,
			"partId": part_ids[randi() % part_ids.size()],
			"condition": randi_range(20, 95),
			"salvaged": false
		})
	return out

func generate_junk_dealer_stock(day_num: int) -> Array:
	var part_ids := ["motor_oil", "filter_kit", "brake_pad", "antifreeze_can", "battery_plugs", "tire_set", "clutch_kit", "suspension_kit", "body_kit_parts", "engine_parts"]
	var out: Array = []
	for i in range(6):
		var pid: String = part_ids[randi() % part_ids.size()]
		var cond: int = randi_range(22, 94)
		var base: float = float(Catalog.PART_MAP[pid]["basePrice"])
		var price: int = maxi(45, int(round((base * (0.28 + (float(cond) / 100.0) * 0.52)) / 5.0) * 5))
		out.append({"id": "junk_%d_%d" % [day_num, i], "partId": pid, "condition": cond, "price": price})
	return out

func roll_night_race() -> Dictionary:
	if Catalog.RACE_ROUTES.is_empty():
		return {"active": false}
	var r: Dictionary = Catalog.RACE_ROUTES[randi() % Catalog.RACE_ROUTES.size()]
	return {
		"active": false,
		"scene": r["scene"],
		"routeName": r["routeName"],
		"entryFee": int(r["entryFee"]),
		"prizeMoney": int(r["prizeMoney"]),
		"startX": int(r["startX"]),
		"startY": int(r["startY"]),
		"checkpoints": r["checkpoints"].duplicate(true),
		"finishX": int(r["finishX"]),
		"finishY": int(r["finishY"]),
		"completedTonight": false
	}

func get_shop_bonuses() -> Dictionary:
	var speed_bonus := 0.0
	var prestige_bonus := 0.0
	var part_discount := 0.0
	var negates_season := false
	var unlocks_pc := false
	var instant_delivery := false
	var by_slot: Dictionary = {}
	for fid in s.get("ownedFurniture", []):
		if not Catalog.FURNITURE_MAP.has(fid): continue
		var def: Dictionary = Catalog.FURNITURE_MAP[fid]
		var sl: String = def["slot"]
		if not by_slot.has(sl) or int(def["tier"]) > int(by_slot[sl]["tier"]):
			by_slot[sl] = def
	for def in by_slot.values():
		speed_bonus += float(def.get("speedBonus", 0.0))
		prestige_bonus += float(def.get("prestigeBonus", 0.0))
		part_discount = maxf(part_discount, float(def.get("partDiscount", 0.0)))
		if def.get("negatesSeasonPenalty", false): negates_season = true
		if def.get("unlocksOnlinePC", false): unlocks_pc = true
		if def.get("instantDelivery", false): instant_delivery = true
	return {
		"speedBonus": speed_bonus,
		"prestigeBonus": prestige_bonus,
		"partDiscount": part_discount,
		"negatesSeasonPenalty": negates_season,
		"unlocksOnlinePC": unlocks_pc,
		"instantDelivery": instant_delivery,
		"activeFurniture": by_slot.values()
	}

func get_vehicle(uid: String) -> Dictionary:
	for v in s.get("vehicles", []):
		if v["uid"] == uid:
			return v
	return {}

func get_active_vehicle() -> Dictionary:
	var uid: String = str(s.get("drivingVehicleUid", ""))
	return get_vehicle(uid) if uid != "" else {}

func is_vehicle_drivable(v: Dictionary) -> bool:
	if v.is_empty(): return false
	if v.get("isHeritage", false) and int(v.get("heritageStage", 0)) < 5: return false
	return true

func format_time(minutes: float = -1.0) -> String:
	var m: int = int(s["timeMinutes"] if minutes < 0.0 else minutes) % (24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]

func is_night() -> bool:
	return float(s.get("timeMinutes", 420)) >= 20 * 60

func notify(text: String, kind: String = "info") -> void:
	notification_pushed.emit(text, kind)

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(s))
		f.close()

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("money"):
		return false
	s = parsed
	state_changed.emit()
	return true
