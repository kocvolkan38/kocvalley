extends Node
## 1:1 Port of src/state/gameState.ts — full persistent state, initial generators, bonuses, JSON save/load.

signal state_changed
signal time_changed(minutes: int)
signal day_changed(day: int, season: String, year: int)
signal notification_pushed(text: String, kind: String)
signal daily_report_ready(report: Dictionary)
signal fainted(report: Dictionary)

const SAVE_PATH := "user://kocvalley_save_v1.json"
const SAVE_AUTO_PATH := "user://kocvalley_save_v1_auto.json"
const SAVE_MANUAL_PATH := "user://kocvalley_save_v1_manual.json"
const THUMB_AUTO_PATH := "user://kocvalley_thumb_auto.png"
const THUMB_MANUAL_PATH := "user://kocvalley_thumb_manual.png"
const BACKUP_PATH := "user://kocvalley_save_v1.onceki.json"
var pending_thumb_image: Image = null
const TEST_DRIVE_UID := "veh_test_drive"
const TEST_DRIVE_SECONDS := 120.0

var s: Dictionary = {} # Exact 1:1 state dictionary matching TS GameState!
var time_scale: float = 1.6 # in-game minutes per real second
var time_paused: bool = false
var _unfocused: bool = false
var test_drive_vehicle: Dictionary = {}
var test_drive_timer: float = 0.0
var _test_drive_return: Dictionary = {}

func _ready() -> void:
	if not load_game():
		reset_new_game()

func _process(delta: float) -> void:
	if time_paused or s.is_empty() or Underground.is_racing():
		return
	if test_drive_timer > 0.0:
		test_drive_timer = maxf(0.0, test_drive_timer - delta)
		if test_drive_timer <= 0.0:
			end_test_drive("timeout")
			return
	if _unfocused: return
	var step: float = minf(delta, 0.1)   # takılan ya da uykudan dönen bilgisayar saati ileri atlatmasın
	var prev_min: int = int(s["timeMinutes"])
	s["timeMinutes"] = float(s["timeMinutes"]) + step * time_scale
	var today: int = int(s["totalDays"])
	Vitals.tick(step)
	if int(s["totalDays"]) != today: return   # gece bayıldı, yeni gün başladı
	if int(s["timeMinutes"]) != prev_min:
		time_changed.emit(int(s["timeMinutes"]))
		Sim.on_minute_tick()
		if int(s["timeMinutes"]) >= Catalog.PASSOUT_MINUTE:
			Sim.sleep_and_advance_day(false, "dawn")

## Pencere arkadayken saat durur (otomatik kayıt yalnızca uyuduktan sonra yeni gün başlangıcında alınır).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_unfocused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_unfocused = false

func reset_new_game() -> void:
	s = {}
	Catalog.apply_economy(Economy.LEVELS[1])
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
		"odometerKm": 4200.0,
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
		"odometerKm": 148200.0,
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
		"appearance": Wardrobe.FRESH.duplicate(),
		"lookDone": false,
		"trophies": [],
		"trophyShelf": {"level": 0, "slots": [-1, -1, -1, -1]},
		"ownedClothes": Wardrobe.STARTERS.duplicate(),
		"ownedShoes": ["shoe_boot"],
		"businesses": create_initial_businesses(),
		"cargoBoxes": [],
		"placedPositions": {},
		"layoutV": 2,
		"scrapNodes": generate_daily_scrap_nodes(1),
		"usedParts": [],
		"junkDealerStock": generate_junk_dealer_stock(1),
		"phoneTheme": "blue",
		"phoneWallpaper": "sunset",
		"league": StreetLeague.new_state(),
		"track": TrackDay.new_state(),
		"motor": MotorLeague.new_state(),
		"mile": DesertMile.new_state(),
		"nightRace": {},
		"todayStats": empty_today_stats(),
		"lastReport": null,
		"soundMuted": false,
		"musicMuted": false,
		"economy": "normal",
		"highContrastFont": false,
		"questsSeen": []
	}
	Underground.ensure_league()
	Difficulty.ensure()
	Sim.ensure_welcome_customer()
	state_changed.emit()

func empty_today_stats() -> Dictionary:
	return {
		"incomeJobs": 0,
		"incomeSales": 0,
		"incomeRaces": 0,
		"incomeOther": 0,
		"expenseRaces": 0,
		"expenseParts": 0,
		"expenseFoodFuel": 0,
		"expenseVehicles": 0,
		"expenseShop": 0,
		"expenseApprenticeHire": 0,
		"expenseHealth": 0,
		"expenseTow": 0,
		"jobsCompleted": 0
	}

const DIGITAL_ODO_MODELS := [
	"simsek_gt", "tuner_s2000", "tuner_skyline", "tuner_supra",
	"tuner_rx7", "tuner_evo", "tuner_wrx", "tuner_s15", "tuner_e36"
]

func is_digital_odometer(v: Dictionary) -> bool:
	return str(v.get("modelId", "")) in DIGITAL_ODO_MODELS

func ensure_vehicle_odometer(v: Dictionary) -> float:
	if v.is_empty(): return 0.0
	if not v.has("odometerKm"):
		if bool(v.get("isHeritage", false)): v["odometerKm"] = 148200.0
		elif str(v.get("category", "")) == "scooter": v["odometerKm"] = 4200.0
		elif str(v.get("uid", "")).begins_with("veh_used_"): v["odometerKm"] = float(65000 + abs(hash(str(v.get("uid", "")))) % 115000)
		else: v["odometerKm"] = 0.0
	return float(v["odometerKm"])

func low_fuel_vehicle() -> Dictionary:
	if s.is_empty(): return {}
	var active := get_active_vehicle()
	if not active.is_empty() and not bool(active.get("isTestDrive", false)) and not active.has("guest"):
		var mx: float = maxf(1.0, float(active.get("maxFuel", 50.0)))
		if float(active.get("fuel", mx)) <= mx * 0.18:
			return active
	var cur_sc: String = str(s.get("currentScene", ""))
	for v in s.get("vehicles", []):
		if str(v.get("parkedScene", "")) != cur_sc: continue
		if bool(v.get("isHeritage", false)) and int(v.get("heritageStage", 0)) < 5: continue
		var mx: float = maxf(1.0, float(v.get("maxFuel", 50.0)))
		if float(v.get("fuel", mx)) <= 0.05:
			return v
	return {}

func record_stat(key: String, amount: int) -> void:
	if amount <= 0 or s.is_empty(): return
	if not s.has("todayStats") or typeof(s["todayStats"]) != TYPE_DICTIONARY:
		s["todayStats"] = empty_today_stats()
	s["todayStats"][key] = int(s["todayStats"].get(key, 0)) + amount

func create_initial_businesses() -> Array:
	return [
		{"id": "biz_town_west", "name": "Kasaba Meydanı Köşe Dükkan", "district": "town_center", "baseRent": 280, "dailyRent": 280, "buyPrice": 18000, "status": "vacant", "daysVacant": 1},
		{"id": "biz_town_east", "name": "Kasaba Bulvar Dükkanı", "district": "town_center", "baseRent": 320, "dailyRent": 320, "buyPrice": 22000, "status": "ai_open", "aiName": "Papatya Kafe", "daysVacant": 0},
		{"id": "biz_ind_1", "name": "Sanayi Giriş Atölyesi", "district": "industrial_zone", "baseRent": 360, "dailyRent": 360, "buyPrice": 26000, "status": "vacant", "daysVacant": 2},
		{"id": "biz_ind_2", "name": "Sanayi Doğu Garaj Dükkanı", "district": "industrial_zone", "baseRent": 390, "dailyRent": 390, "buyPrice": 29000, "status": "ai_open", "aiName": "Yıldız Elektrik", "daysVacant": 0},
		{"id": "biz_valley_1", "name": "Vadi Yolu İstasyon Yanı", "district": "valley_highway", "baseRent": 300, "dailyRent": 300, "buyPrice": 21000, "status": "vacant", "daysVacant": 1}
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
		"partDiscount": Story.part_discount(part_discount),
		"negatesSeasonPenalty": negates_season,
		"unlocksOnlinePC": unlocks_pc,
		"instantDelivery": instant_delivery,
		"activeFurniture": by_slot.values()
	}

var guest_vehicle: Dictionary = {}   ## Yarış sürerken binilen lig aracı (kart, pro drag); kaydedilmez

func get_vehicle(uid: String) -> Dictionary:
	if uid == MotorGarage.UID: return guest_vehicle
	if uid == TEST_DRIVE_UID: return test_drive_vehicle
	for v in s.get("vehicles", []):
		if v["uid"] == uid:
			return v
	return {}

func is_test_driving() -> bool:
	return test_drive_timer > 0.0 and str(s.get("drivingVehicleUid", "")) == TEST_DRIVE_UID

func start_test_drive(model_id: String, color_hex: String = "", cond: float = 100.0, custom_name: String = "") -> bool:
	if Underground.is_racing():
		notify("Yarış sürerken test sürüşü başlatamazsın!", "warn")
		return false
	var m: Dictionary = Catalog.CAR_MODEL_MAP.get(model_id, {})
	if m.is_empty(): return false
	if is_test_driving():
		end_test_drive("silent")
	var cur_scene: String = str(s.get("currentScene", "industrial_zone"))
	_test_drive_return = {
		"scene": cur_scene,
		"x": float(s.get("playerX", 16.0 * 32.0)),
		"y": float(s.get("playerY", 15.0 * 32.0)),
		"prevUid": str(s.get("drivingVehicleUid", ""))
	}
	var cols: Array = m.get("colors", ["#d9342b"])
	var col: String = color_hex if color_hex != "" else str(cols[0])
	test_drive_vehicle = {
		"uid": TEST_DRIVE_UID,
		"modelId": m["id"],
		"name": custom_name if custom_name != "" else m["name"],
		"category": m["category"],
		"color": col,
		"condition": cond,
		"fuel": float(m["maxFuel"]),
		"maxFuel": float(m["maxFuel"]),
		"maxSpeed": float(m["maxSpeed"]),
		"accel": float(m["accel"]),
		"handling": float(m["handling"]),
		"purchasePrice": 0,
		"investedCost": 0,
		"mods": [],
		"tunerMods": {},
		"tuning": {},
		"forSale": false,
		"askingPrice": 0,
		"daysListed": 0,
		"parkedScene": "",
		"isTestDrive": true
	}
	test_drive_timer = TEST_DRIVE_SECONDS
	s["drivingVehicleUid"] = TEST_DRIVE_UID
	s["vehicleSpeed"] = 0.0
	s["vehicleAngle"] = 0.0
	var sc_def: Dictionary = Catalog.get_scene(cur_scene)
	var target_scene: String = cur_scene if bool(sc_def.get("isExterior", false)) else "industrial_zone"
	var spawn := Vector2(36.0 * 32.0, 15.5 * 32.0) if target_scene == "industrial_zone" else Vector2(float(Catalog.get_scene(target_scene).get("parkSpot", {"x": 16, "y": 16})["x"]) * 32.0, float(Catalog.get_scene(target_scene).get("parkSpot", {"x": 16, "y": 16})["y"]) * 32.0)
	SceneRouter.go_to(target_scene, spawn, true)
	RetroAudio.engine_start()
	notify(Loc.f("%s test sürüşü başladı (2 dk) — hasar ve yakıt ücretsiz!", [test_drive_vehicle["name"]]), "good")
	state_changed.emit()
	return true

func end_test_drive(reason: String = "manual") -> void:
	if test_drive_vehicle.is_empty() and test_drive_timer <= 0.0:
		return
	var vname: String = str(test_drive_vehicle.get("name", ""))
	test_drive_timer = 0.0
	test_drive_vehicle = {}
	if str(s.get("drivingVehicleUid", "")) == TEST_DRIVE_UID:
		s["drivingVehicleUid"] = ""
	s["vehicleSpeed"] = 0.0
	var ret: Dictionary = _test_drive_return
	_test_drive_return = {}
	if not ret.is_empty():
		SceneRouter.go_to(str(ret["scene"]), Vector2(float(ret["x"]), float(ret["y"])), false)
	if reason == "timeout":
		notify(Loc.f("%s test sürüşü süresi (2 dk) doldu, galeriye döndün.", [vname]), "info")
	elif reason == "manual":
		notify(Loc.f("%s test sürüşü sonlandırıldı.", [vname]), "info")
	state_changed.emit()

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

func _now_stamp() -> String:
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	return "%02d.%02d.%04d %02d:%02d" % [int(dt.get("day", 1)), int(dt.get("month", 1)), int(dt.get("year", 2026)), int(dt.get("hour", 0)), int(dt.get("minute", 0))]

func capture_viewport_snapshot() -> void:
	if DisplayServer.get_name() == "headless": return
	var vp := get_viewport()
	if vp == null: return
	var tex := vp.get_texture()
	if tex == null: return
	var im := tex.get_image()
	if im == null or im.is_empty(): return
	im.resize(192, 108, Image.INTERPOLATE_BILINEAR)
	pending_thumb_image = im

func _write_thumb(path: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var im: Image = pending_thumb_image
	if im == null or im.is_empty():
		var vp := get_viewport()
		if vp == null or vp.get_texture() == null: return
		im = vp.get_texture().get_image()
		if im == null or im.is_empty(): return
		im.resize(192, 108, Image.INTERPOLATE_BILINEAR)
	im.save_png(path)

func _slot_path(kind: String) -> String:
	return SAVE_MANUAL_PATH if kind == "manual" else SAVE_AUTO_PATH

func _thumb_path(kind: String) -> String:
	return THUMB_MANUAL_PATH if kind == "manual" else THUMB_AUTO_PATH

func has_any_save() -> bool:
	return FileAccess.file_exists(SAVE_MANUAL_PATH) or FileAccess.file_exists(SAVE_AUTO_PATH) or FileAccess.file_exists(SAVE_PATH)

func get_slot_info(kind: String) -> Dictionary:
	var path: String = _slot_path(kind)
	if not FileAccess.file_exists(path):
		if kind == "auto" and FileAccess.file_exists(SAVE_PATH):
			path = SAVE_PATH
		else:
			return {"exists": false, "kind": kind}
	var f := FileAccess.open(path, FileAccess.READ)
	if not f: return {"exists": false, "kind": kind}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("money"):
		return {"exists": false, "kind": kind}
	var thumb_tex: Texture2D = null
	var tp: String = _thumb_path(kind)
	if FileAccess.file_exists(tp):
		var im := Image.new()
		if im.load(tp) == OK and not im.is_empty():
			thumb_tex = ImageTexture.create_from_image(im)
	var saved_at: String = str(parsed.get("savedAt", ""))
	if saved_at == "":
		var unix_t: int = FileAccess.get_modified_time(path)
		if unix_t > 0:
			var dt: Dictionary = Time.get_datetime_dict_from_unix_time(unix_t)
			saved_at = "%02d.%02d.%04d %02d:%02d" % [int(dt.get("day", 1)), int(dt.get("month", 1)), int(dt.get("year", 2026)), int(dt.get("hour", 0)), int(dt.get("minute", 0))]
	return {
		"exists": true,
		"kind": kind,
		"savedAt": saved_at,
		"day": int(parsed.get("day", 1)),
		"season": str(parsed.get("season", "spring")),
		"year": int(parsed.get("year", 1)),
		"timeMinutes": float(parsed.get("timeMinutes", 420.0)),
		"scene": str(parsed.get("currentScene", "home_interior")),
		"money": int(parsed.get("money", 0)),
		"level": int(parsed.get("level", 1)),
		"thumb": thumb_tex,
	}

func save_game(kind: String = "auto", capture_thumb: bool = true) -> void:
	if s.is_empty(): return
	var prev_uid: String = str(s.get("drivingVehicleUid", ""))
	var restoring := (prev_uid == TEST_DRIVE_UID)
	if restoring: s["drivingVehicleUid"] = ""
	s["savedAt"] = _now_stamp()
	s["savedKind"] = kind
	var payload := JSON.stringify(s)
	for target_path in [SAVE_PATH, _slot_path(kind)]:
		var f := FileAccess.open(target_path, FileAccess.WRITE)
		if f:
			f.store_string(payload)
			f.close()
	if capture_thumb:
		_write_thumb(_thumb_path(kind))
	if restoring: s["drivingVehicleUid"] = prev_uid

func load_slot(kind: String) -> bool:
	var path: String = _slot_path(kind)
	if not FileAccess.file_exists(path):
		if kind == "auto" and FileAccess.file_exists(SAVE_PATH):
			path = SAVE_PATH
		else:
			return false
	return _load_from_path(path)

func load_game() -> bool:
	return _load_from_path(SAVE_PATH)

func _load_from_path(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("money"):
		return false
	s = parsed
	if not s.has("placedPositions") or typeof(s["placedPositions"]) != TYPE_DICTIONARY:
		s["placedPositions"] = {}
	if str(s.get("drivingVehicleUid", "")) in [MotorGarage.UID, TEST_DRIVE_UID]: s["drivingVehicleUid"] = "" # yarış ortasında kapanmış kayıt
	# Dükkan adları koddan gelir; eski kayıtta eski ad kalmasın.
	for def in create_initial_businesses():
		for slot in s.get("businesses", []):
			if slot["id"] != def["id"]: continue
			slot["name"] = def["name"]
			if slot.has("aiName") and def.has("aiName"): slot["aiName"] = def["aiName"]
	# Eski kayıtlarda Arda'nın adındaki "(Çaycı Çırak)" ibaresini temizle
	for app in s.get("apprentices", []):
		if str(app.get("name", "")).contains("(Çaycı Çırak)"):
			app["name"] = str(app["name"]).replace(" (Çaycı Çırak)", "").strip_edges()
	Catalog.apply_economy(Economy.level())
	Underground.ensure_league()
	Wardrobe.ensure()
	Trophies.ensure()
	Story.ensure()
	Business.ensure()
	Difficulty.ensure()
	state_changed.emit()
	return true

## Yeni kariyer: eldeki kaydın bir kopyasını saklar, sonra sıfırlar.
func start_new_career(economy: String = "normal") -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH))
	reset_new_game()
	Economy.set_level(economy)
	save_game()
