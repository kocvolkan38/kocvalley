extends Node
## 1:1 Port of src/engine/simulation.ts — Economy, Milestones, Scenarios, Cargo Boxes,
## Car Selling & Offers, Used Parts, Apprentices, Gifting, Tuner, Businesses, Sleep & Daily Report.

const CUSTOMER_NAMES := ["Mehmet Bey", "Zeynep Hanım", "Kadir Abi", "Selin", "Ömer Usta", "Turgut", "Derya", "Hakan", "Furkan", "İsmail Dayı"]
const CUSTOMER_CARS := [
	{"name": "Vadi Star", "color": "#4b86b4", "sprite": "v_hatchback"},
	{"name": "Rüzgar 1.6", "color": "#8f2d2d", "sprite": "v_sedan"},
	{"name": "Anadolu Pikap", "color": "#c48f35", "sprite": "v_pickup"},
	{"name": "Doğan L", "color": "#d9d9d9", "sprite": "v_dogan_mint"},
	{"name": "Toros 4x4", "color": "#355c3c", "sprite": "v_suv"},
	{"name": "Şahin S", "color": "#2b4d8a", "sprite": "v_dogan_mint"},
	{"name": "Şimşek GT", "color": "#d93636", "sprite": "v_sport"},
	{"name": "Peugeot 206 GTI", "color": "#2c6eb5", "sprite": "v_peugeot_206"}
]

func get_job_car_sprite(job: Dictionary) -> String:
	var explicit_spr: String = str(job.get("carSprite", ""))
	if explicit_spr != "":
		return explicit_spr
	var cname: String = str(job.get("carName", ""))
	if "Skyline" in cname: return "v_tuner_skyline"
	if "Supra" in cname: return "v_tuner_supra"
	if "RX-7" in cname: return "v_tuner_rx7"
	if "206" in cname or "Peugeot" in cname: return "v_peugeot_206"
	if "Vadi" in cname: return "v_hatchback"
	if "Doğan" in cname or "Şahin" in cname: return "v_dogan_mint"
	if "Pikap" in cname: return "v_pickup"
	if "Toros" in cname: return "v_suv"
	if "Şimşek" in cname: return "v_sport"
	return "v_sedan"

const MILESTONES: Array[Dictionary] = [
	{"id": "m_visit_garage", "title": "Dedenin Garajına Bak", "hint": "Ev Garajına gir ve hurda Doğan SLX'i incele.", "targetScene": "home_garage", "rewardMoney": 200, "rewardXp": 25},
	{"id": "m_ride_scooter", "title": "Scooterla Sanayiye Git", "hint": "Bahçede F ile Scooter'a bin, Sanayi Bölgesine sür!", "targetScene": "industrial_zone", "rewardMoney": 250, "rewardXp": 30},
	{"id": "m_first_repair", "title": "İlk Müşterini Tamir Et", "hint": "Koç Oto Tamir'e gir, tamir alanında E ile ilk işi tamamla!", "targetScene": "repair_shop", "rewardMoney": 400, "rewardXp": 45},
	{"id": "m_meet_muhtar", "title": "Muhtar Kemal ile Tanış", "hint": "Kasaba Merkezine git ve Muhtar Kemal ile konuş (!).", "targetScene": "town_center", "rewardMoney": 300, "rewardXp": 35},
	{"id": "m_dogan_stage1", "title": "Doğan SLX: İlk Restorasyon", "hint": "Ev Garajında Doğan SLX'in 1. aşamasını tamamla!", "targetScene": "home_garage", "rewardMoney": 500, "rewardXp": 65},
	{"id": "m_customize_shop", "title": "Dükkanını Özelleştir", "hint": "Dükkanında masa, bilgisayar veya ekipman satın al.", "targetScene": "repair_shop", "rewardMoney": 450, "rewardXp": 55},
	{"id": "m_hire_apprentice", "title": "İlk Çırağını İşe Al", "hint": "Sanayi İlan Panosundan veya telefondan çırak tut!", "targetScene": "industrial_zone", "rewardMoney": 600, "rewardXp": 80},
	{"id": "m_dogan_drive", "title": "Efsaneyi Dirilt (Doğan SLX 5/6)", "hint": "Doğan SLX'i 5. aşamaya getirip yola çıkar!", "targetScene": "home_garage", "rewardMoney": 2500, "rewardXp": 200}
]

func on_minute_tick() -> void:
	check_pending_orders()
	tick_customer_patience()
	maybe_spawn_customer()
	tick_apprentices()
	check_milestones()

func get_shop_momentum() -> float:
	return float(GameState.s.get("scenarioFlags", {}).get("shop_momentum", 50.0))

func adjust_shop_momentum(delta_val: float) -> void:
	var flags: Dictionary = GameState.s["scenarioFlags"]
	flags["shop_momentum"] = clampf(float(flags.get("shop_momentum", 50.0)) + delta_val, 5.0, 100.0)

func tick_customer_patience() -> void:
	var now_m: int = int(GameState.s["timeMinutes"])
	if now_m < 480 or now_m > 1200: return
	var in_shop: bool = str(GameState.s["currentScene"]) == "repair_shop"
	var has_app: bool = GameState.s.get("apprentices", []).size() > 0
	var q: Array = GameState.s["shopQueue"]

	# Neglecting open shop during peak hours (09:00-17:00) slowly reduces customer flow momentum
	if bool(GameState.s.get("shopOpen", true)) and not in_shop and not has_app and now_m >= 540 and now_m <= 1020:
		adjust_shop_momentum(-0.22)

	if q.is_empty(): return
	var drain: float = 0.25 if in_shop else (0.35 if has_app else 1.45)
	for i in range(q.size() - 1, -1, -1):
		var job: Dictionary = q[i]
		if bool(job.get("started", false)): continue
		job["patience"] = float(job.get("patience", 100.0)) - drain
		if float(job["patience"]) <= 0.0:
			var cname: String = str(job["customerName"])
			q.remove_at(i)
			GameState.s["reputation"] = maxi(0, int(GameState.s["reputation"]) - 4)
			adjust_shop_momentum(-14.0)
			GameState.notify("%s dükkanda beklemekten sıkılıp rakip servise gitti! (-4 Ün, müşteri akışı düştü)" % cname, "bad")
			GameState.state_changed.emit()

func _is_milestone_met(mid: String) -> bool:
	var s: Dictionary = GameState.s
	var flags: Dictionary = s.get("scenarioFlags", {})
	var dogan: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
	var d_stage: int = int(dogan.get("heritageStage", 0))
	match mid:
		"m_visit_garage": return str(s["currentScene"]) == "home_garage" or bool(flags.get("visited_garage", false))
		"m_ride_scooter": return str(s["currentScene"]) in ["industrial_zone", "repair_shop"]
		"m_first_repair": return int(s["todayStats"]["jobsCompleted"]) >= 1 or int(s["level"]) >= 2
		"m_meet_muhtar": return s.get("completedScenarios", []).has("intro_welcome")
		"m_dogan_stage1": return d_stage >= 1
		"m_customize_shop": return s.get("ownedFurniture", []).size() >= 1
		"m_hire_apprentice": return s.get("apprentices", []).size() >= 1
		"m_dogan_drive": return d_stage >= 5
	return false

func get_active_milestone() -> Dictionary:
	var flags: Dictionary = GameState.s.get("scenarioFlags", {})
	for m in MILESTONES:
		if not bool(flags.get("done_" + str(m["id"]), false)):
			return m
	return {}

func check_milestones() -> void:
	if GameState.s.is_empty(): return
	var flags: Dictionary = GameState.s.get("scenarioFlags", {})
	if str(GameState.s["currentScene"]) == "home_garage":
		flags["visited_garage"] = true
	for m in MILESTONES:
		var k: String = "done_" + str(m["id"])
		if bool(flags.get(k, false)): continue
		if _is_milestone_met(str(m["id"])):
			flags[k] = true
			GameState.s["money"] = int(GameState.s["money"]) + int(m["rewardMoney"])
			grant_xp(int(m["rewardXp"]))
			RetroAudio.cash()
			Juice.spawn_popup(float(GameState.s["playerX"]), float(GameState.s["playerY"]) - 36.0, "+%d TL HEDEF!" % int(m["rewardMoney"]), Color("#63e6be"), 1.2)
			GameState.notify("HEDEF TAMAMLANDI: %s (+%d TL, +%d XP)" % [m["title"], int(m["rewardMoney"]), int(m["rewardXp"])], "good")
			GameState.state_changed.emit()

func get_pending_scenario_for_npc(npc_id: String) -> Dictionary:
	var comp: Array = GameState.s.get("completedScenarios", [])
	for sc in Catalog.SCENARIOS:
		if str(sc["giverNpcId"]) != npc_id: continue
		if comp.has(sc["id"]): continue
		if int(GameState.s["level"]) < int(sc.get("triggerMinLevel", 1)): continue
		if int(GameState.s["totalDays"]) < int(sc.get("triggerDay", 1)): continue
		return sc
	return {}

func complete_scenario(sc: Dictionary) -> void:
	var comp: Array = GameState.s.get("completedScenarios", [])
	if comp.has(sc["id"]): return
	comp.append(sc["id"])
	var rm: int = int(sc.get("rewardMoney", 0))
	var rx: int = int(sc.get("rewardXp", 0))
	if rm > 0:
		GameState.s["money"] = int(GameState.s["money"]) + rm
		RetroAudio.cash()
	if rx > 0:
		grant_xp(rx)
	GameState.notify("Görev Tamamlandı: %s (+%d TL, +%d XP)" % [sc["title"], rm, rx], "good")
	check_milestones()
	GameState.state_changed.emit()

func grant_xp(amount: int) -> void:
	var book_bonus: float = 1.1 if GameState.s.get("ownedHomeItems", []).has("home_bookshelf") else 1.0
	GameState.s["xp"] = int(GameState.s["xp"]) + int(round(float(amount) * book_bonus))
	while int(GameState.s["xp"]) >= Catalog.xp_for_next_level(int(GameState.s["level"])):
		GameState.s["xp"] = int(GameState.s["xp"]) - Catalog.xp_for_next_level(int(GameState.s["level"]))
		GameState.s["level"] = int(GameState.s["level"]) + 1
		GameState.s["maxEnergy"] = minf(200.0, 100.0 + float(int(GameState.s["level"]) - 1) * 5.0 + get_home_max_energy_bonus())
		GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + 25.0)
		RetroAudio.level_up()
		Juice.feedback("medium")
		Juice.spawn_popup(float(GameState.s["playerX"]), float(GameState.s["playerY"]) - 42.0, "SEVİYE %d!" % int(GameState.s["level"]), Color("#ffe066"), 1.35)
		GameState.notify("TEBRİKLER! Seviye %d oldun! Yeni işler & özellikler açıldı!" % int(GameState.s["level"]), "good")
	GameState.state_changed.emit()

func get_home_max_energy_bonus() -> float:
	var b := 0.0
	for id in GameState.s.get("ownedHomeItems", []):
		if Catalog.HOME_ITEM_MAP.has(id):
			b += float(Catalog.HOME_ITEM_MAP[id].get("maxEnergyBonus", 0.0))
	return b

func ensure_welcome_customer() -> void:
	var q: Array = GameState.s["shopQueue"]
	if q.is_empty() and GameState.s["activeJob"] == null:
		q.append({
			"id": "job_welcome_%d" % randi(),
			"customerName": "Mehmet Bey",
			"carName": "Vadi Star",
			"carColor": "#4b86b4",
			"carSprite": "v_hatchback",
			"serviceId": "oil_change",
			"quotedPrice": int(GameState.s["servicePrices"].get("oil_change", 520)),
			"patience": 100.0,
			"maxPatience": 100.0,
			"progress": 0.0,
			"requiredMinutes": 35,
			"started": false
		})

func maybe_spawn_customer() -> void:
	if not bool(GameState.s.get("shopOpen", true)): return
	var now_m: int = int(GameState.s["timeMinutes"])
	if now_m < 480 or now_m > 1200: return
	var q: Array = GameState.s["shopQueue"]
	if q.size() >= 4: return
	var cd: int = int(GameState.s.get("dailyCustomerCooldown", 20)) - 1
	GameState.s["dailyCustomerCooldown"] = cd
	if cd > 0: return

	var unlocked: Array = []
	for sv in Catalog.SERVICES:
		if int(sv["minLevel"]) <= int(GameState.s["level"]):
			unlocked.append(sv)
	if unlocked.is_empty(): return

	# Determine customer wealth tier dynamically from Reputation + Shop Momentum + Prestige!
	var rep: float = float(GameState.s["reputation"])
	var mom: float = get_shop_momentum()
	var bonuses: Dictionary = GameState.get_shop_bonuses()
	var clout: float = rep * 0.65 + mom * 0.35 + float(bonuses["prestigeBonus"]) * 40.0

	var tier: String = "budget"
	var tier_label: String = "Ekonomik"
	var price_mult: float = 0.90
	var roll := randf() * 100.0
	if clout >= 62.0 and roll < clampf((clout - 45.0) * 1.15, 15.0, 68.0):
		tier = "vip"
		tier_label = "VIP Paralı"
		price_mult = 1.32
	elif clout >= 28.0 and roll < clampf(clout * 1.1, 25.0, 82.0):
		tier = "standard"
		tier_label = "Standart"
		price_mult = 1.0

	# Budget customers pick cheaper jobs; VIP customers pick the most profitable jobs!
	unlocked.sort_custom(func(a, b): return int(a["marketPrice"]) < int(b["marketPrice"]))
	var sv: Dictionary = unlocked[0]
	if tier == "budget":
		sv = unlocked[randi() % mini(unlocked.size(), 3)]
	elif tier == "vip":
		var hi_start := maxi(0, unlocked.size() - 3)
		sv = unlocked[hi_start + (randi() % (unlocked.size() - hi_start))]
	else:
		sv = unlocked[randi() % unlocked.size()]

	var my_price: int = int(GameState.s["servicePrices"].get(sv["id"], sv["marketPrice"]))
	var quoted: int = int(round(float(my_price) * price_mult / 10.0) * 10)
	var market: float = float(sv["marketPrice"])
	var fair_ratio: float = (market * (1.0 + float(bonuses["prestigeBonus"]) + rep / 220.0)) / maxf(1.0, float(my_price))
	var spawn_prob: float = clampf(fair_ratio * (0.42 + mom / 165.0), 0.10, 0.96)

	if randf() > spawn_prob:
		GameState.s["dailyCustomerCooldown"] = randi_range(28, 52)
		return

	var car: Dictionary = CUSTOMER_CARS[randi() % CUSTOMER_CARS.size()]
	if tier == "vip":
		var vip_cars := [
			{"name": "Skyline GT-R R34", "color": "#2b6ef0", "sprite": "v_tuner_skyline"},
			{"name": "Supra MK4 2JZ", "color": "#f06c24", "sprite": "v_tuner_supra"},
			{"name": "Mazda RX-7 FD3S", "color": "#d9342b", "sprite": "v_tuner_rx7"},
			{"name": "Şimşek GT Coupe", "color": "#f0b829", "sprite": "v_sport"}
		]
		car = vip_cars[randi() % vip_cars.size()]

	q.append({
		"id": "job_%d_%d" % [now_m, randi() % 9999],
		"customerName": CUSTOMER_NAMES[randi() % CUSTOMER_NAMES.size()],
		"carName": car["name"],
		"carColor": car["color"],
		"carSprite": car.get("sprite", "v_sedan"),
		"serviceId": sv["id"],
		"tier": tier,
		"tierLabel": tier_label,
		"quotedPrice": quoted,
		"patience": 100.0,
		"maxPatience": 100.0,
		"progress": 0.0,
		"requiredMinutes": int(sv["baseMinutes"]),
		"started": false
	})
	# Higher momentum = faster customer arrivals!
	var base_cd: int = int(lerpf(68.0, 26.0, mom / 100.0))
	GameState.s["dailyCustomerCooldown"] = randi_range(maxi(18, base_cd - 10), base_cd + 14)
	if str(GameState.s["currentScene"]) != "repair_shop":
		GameState.notify("Dükkana yeni %s müşteri geldi (%s) — bekletme!" % [tier_label, sv["name"]], "info")
	GameState.state_changed.emit()

func tick_apprentices() -> void:
	var apps: Array = GameState.s.get("apprentices", [])
	if apps.is_empty(): return
	var q: Array = GameState.s["shopQueue"]
	if q.is_empty(): return
	var job: Dictionary = q[0]
	var sv: Dictionary = Catalog.SERVICE_MAP.get(job["serviceId"], {})
	if sv.is_empty(): return
	if not bool(job.get("started", false)):
		for pid in sv["parts"].keys():
			if int(GameState.s["parts"].get(pid, 0)) < int(sv["parts"][pid]):
				return
		for pid in sv["parts"].keys():
			GameState.s["parts"][pid] = int(GameState.s["parts"][pid]) - int(sv["parts"][pid])
		job["started"] = true
	var total_spd := 0.0
	for a in apps:
		total_spd += float(a.get("speed", 5)) * 0.35
	job["progress"] = float(job.get("progress", 0.0)) + total_spd
	if float(job["progress"]) >= 100.0:
		q.remove_at(0)
		var earned: int = int(job["quotedPrice"])
		GameState.s["money"] = int(GameState.s["money"]) + earned
		GameState.s["todayStats"]["incomeJobs"] = int(GameState.s["todayStats"]["incomeJobs"]) + earned
		GameState.s["todayStats"]["jobsCompleted"] = int(GameState.s["todayStats"]["jobsCompleted"]) + 1
		RetroAudio.cash()
		grant_xp(int(sv["xpReward"]) / 2)
		GameState.notify("Çırak %s işini bitirdi! +%d TL" % [sv["name"], earned], "good")
		GameState.state_changed.emit()

func can_start_player_job(job_id: String) -> Dictionary:
	var q: Array = GameState.s["shopQueue"]
	var job: Dictionary = {}
	for item in q:
		if str(item.get("id", "")) == job_id:
			job = item
			break
	if job.is_empty():
		return {"ok": false, "reason": "Bu müşteri işi artık kuyrukta değil."}
	var sv: Dictionary = Catalog.SERVICE_MAP.get(job["serviceId"], {})
	if sv.is_empty():
		return {"ok": false, "reason": "Hizmet tanımı bulunamadı."}
	if not bool(job.get("started", false)):
		for pid in sv["parts"].keys():
			var need: int = int(sv["parts"][pid])
			var have: int = int(GameState.s["parts"].get(pid, 0))
			if have < need:
				return {"ok": false, "reason": "Eksik parça: %s (%d/%d)! Parçacı Tarık'tan veya telefondan al." % [Catalog.PART_MAP[pid]["name"], have, need]}
	var s_info: Dictionary = Catalog.SEASON_INFO[GameState.s["season"]]
	var bonuses: Dictionary = GameState.get_shop_bonuses()
	var e_mult: float = 1.0 if bool(bonuses["negatesSeasonPenalty"]) else float(s_info["energyMult"])
	var e_cost: float = float(sv["energyCost"]) * e_mult
	if float(GameState.s["energy"]) < e_cost:
		return {"ok": false, "reason": "Yeterli enerjin yok! (%d gerekli) Yemek ye veya uyu." % int(ceil(e_cost))}
	return {"ok": true, "reason": ""}

func complete_player_job_by_id(job_id: String, quality_mult: float = 1.0) -> bool:
	var q: Array = GameState.s["shopQueue"]
	for i in range(q.size()):
		if str(q[i].get("id", "")) == job_id:
			return complete_player_job(i, quality_mult)
	GameState.notify("Müşteri işi tamamlanamadı (kuyruk güncellenmiş).", "warn")
	return false

func complete_player_job(job_idx: int, quality_mult: float = 1.0) -> bool:
	var q: Array = GameState.s["shopQueue"]
	if job_idx < 0 or job_idx >= q.size(): return false
	var job: Dictionary = q[job_idx]
	var sv: Dictionary = Catalog.SERVICE_MAP.get(job["serviceId"], {})
	if sv.is_empty(): return false
	if not bool(job.get("started", false)):
		for pid in sv["parts"].keys():
			if int(GameState.s["parts"].get(pid, 0)) < int(sv["parts"][pid]):
				GameState.notify("Eksik parça: %s!" % Catalog.PART_MAP[pid]["name"], "warn")
				return false
	var s_info: Dictionary = Catalog.SEASON_INFO[GameState.s["season"]]
	var bonuses: Dictionary = GameState.get_shop_bonuses()
	var e_mult: float = 1.0 if bool(bonuses["negatesSeasonPenalty"]) else float(s_info["energyMult"])
	var e_cost: float = float(sv["energyCost"]) * e_mult
	if float(GameState.s["energy"]) < e_cost:
		GameState.notify("Yeterli enerjin yok! Yemek ye veya uyu.", "warn")
		return false

	if not bool(job.get("started", false)):
		for pid in sv["parts"].keys():
			GameState.s["parts"][pid] = int(GameState.s["parts"][pid]) - int(sv["parts"][pid])
	GameState.s["energy"] = maxf(0.0, float(GameState.s["energy"]) - e_cost)
	var spd_mult: float = (1.0 + float(bonuses["speedBonus"])) * (1.0 if bool(bonuses["negatesSeasonPenalty"]) else float(s_info["speedMult"]))
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + float(sv["baseMinutes"]) / maxf(0.5, spd_mult)

	q.remove_at(job_idx)
	var tip: int = int(round(float(job["quotedPrice"]) * maxf(0.0, quality_mult - 1.0)))
	var total: int = int(job["quotedPrice"]) + tip
	GameState.s["money"] = int(GameState.s["money"]) + total
	var rep_gain: int = 3 if quality_mult >= 1.15 else (2 if quality_mult >= 1.0 else 1)
	GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + rep_gain)
	adjust_shop_momentum(14.0 if quality_mult >= 1.1 else 8.0)
	GameState.s["todayStats"]["incomeJobs"] = int(GameState.s["todayStats"]["incomeJobs"]) + total
	GameState.s["todayStats"]["jobsCompleted"] = int(GameState.s["todayStats"]["jobsCompleted"]) + 1
	RetroAudio.wrench()
	RetroAudio.cash()
	Juice.feedback("small")
	Juice.spawn_popup(float(GameState.s["playerX"]), float(GameState.s["playerY"]) - 30.0, "+%d TL" % total, Color("#63e6be"), 1.2)
	grant_xp(int(round(float(sv["xpReward"]) * quality_mult)))
	GameState.notify("%s tamamlandı! +%d TL %s" % [sv["name"], total, ("(+%d TL bahşiş!)" % tip) if tip > 0 else ""], "good")
	check_milestones()
	GameState.save_game()
	GameState.state_changed.emit()
	return true

func order_part(part_id: String, qty: int, mode: String = "online") -> bool:
	var part: Dictionary = Catalog.PART_MAP.get(part_id, {})
	if part.is_empty() or qty <= 0: return false
	var bonuses: Dictionary = GameState.get_shop_bonuses()
	var unit: int = int(round(float(part["basePrice"]) * (1.0 - float(bonuses["partDiscount"]))))
	var cost: int = unit * qty
	if int(GameState.s["money"]) < cost:
		GameState.notify("Yetersiz bakiye! (%d TL)" % cost, "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - cost
	GameState.s["todayStats"]["expenseParts"] = int(GameState.s["todayStats"]["expenseParts"]) + cost
	RetroAudio.cash()
	if mode == "instant" or bool(bonuses["instantDelivery"]):
		GameState.s["parts"][part_id] = int(GameState.s["parts"].get(part_id, 0)) + qty
		GameState.notify("%dx %s anında alındı! (-%d TL)" % [qty, part["name"], cost], "good")
	else:
		var delay: int = 15 if mode == "apprentice" else 50
		var arr_min: int = int(GameState.s["timeMinutes"]) + delay
		var arr_day: int = int(GameState.s["totalDays"])
		if arr_min >= Catalog.PASSOUT_MINUTE:
			arr_day += 1
			arr_min = Catalog.START_DAY_MINUTE + 30
		GameState.s["pendingOrders"].append({
			"id": "ord_%d_%d" % [arr_min, randi() % 999],
			"partId": part_id,
			"qty": qty,
			"cost": cost,
			"arrivalDay": arr_day,
			"arrivalMinute": arr_min
		})
		GameState.notify("%dx %s sipariş edildi (~%d dk kargo)." % [qty, part["name"], delay], "info")
	GameState.state_changed.emit()
	return true

func check_pending_orders() -> void:
	var orders: Array = GameState.s.get("pendingOrders", [])
	if orders.is_empty(): return
	var remaining: Array = []
	var changed := false
	for ord in orders:
		if int(GameState.s["totalDays"]) > int(ord["arrivalDay"]) or (int(GameState.s["totalDays"]) == int(ord["arrivalDay"]) and int(GameState.s["timeMinutes"]) >= int(ord["arrivalMinute"])):
			var pid: String = ord["partId"]
			GameState.s["parts"][pid] = int(GameState.s["parts"].get(pid, 0)) + int(ord["qty"])
			GameState.notify("Kargo geldi: %dx %s!" % [int(ord["qty"]), Catalog.PART_MAP[pid]["name"]], "good")
			changed = true
		else:
			remaining.append(ord)
	if changed:
		GameState.s["pendingOrders"] = remaining
		GameState.state_changed.emit()

func buy_food(food_id: String) -> bool:
	var f: Dictionary = Catalog.FOOD_MAP.get(food_id, {})
	if f.is_empty(): return false
	var price: int = int(f.get("price", 0))
	if price > 0 and int(GameState.s["money"]) < price:
		GameState.notify("Yetersiz bakiye!", "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - price
	GameState.s["todayStats"]["expenseFoodFuel"] = int(GameState.s["todayStats"]["expenseFoodFuel"]) + price
	if f["source"] == "market" and int(f["energy"]) == 0:
		GameState.s["pantry"][food_id] = int(GameState.s["pantry"].get(food_id, 0)) + 1
		RetroAudio.cash()
		GameState.notify("%s kiler/buzdolabına eklendi!" % f["name"], "good")
	else:
		GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + float(f["energy"]))
		GameState.s["hunger"] = minf(100.0, float(GameState.s["hunger"]) + float(f["hunger"]))
		RetroAudio.eat()
		GameState.notify("%s yedin! (+%d Enerji, +%d Tokluk)" % [f["name"], int(f["energy"]), int(f["hunger"])], "good")
	GameState.state_changed.emit()
	return true

func cook_recipe(recipe_id: String) -> bool:
	var f: Dictionary = Catalog.FOOD_MAP.get(recipe_id, {})
	if f.is_empty() or not f.has("ingredients"): return false
	var app_req: String = str(f.get("appliance", "stove"))
	if app_req != "stove":
		var need_item := "home_" + app_req
		if not GameState.s.get("ownedHomeItems", []).has(need_item):
			GameState.notify("Bu tarif için %s satın almalısın!" % Catalog.HOME_ITEM_MAP[need_item]["name"], "warn")
			return false
	var ings: Dictionary = f["ingredients"]
	for iid in ings.keys():
		if int(GameState.s["pantry"].get(iid, 0)) < int(ings[iid]):
			GameState.notify("Eksik malzeme: %s!" % Catalog.FOOD_MAP[iid]["name"], "warn")
			return false
	for iid in ings.keys():
		GameState.s["pantry"][iid] = int(GameState.s["pantry"][iid]) - int(ings[iid])
	GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + float(f["energy"]))
	GameState.s["hunger"] = minf(100.0, float(GameState.s["hunger"]) + float(f["hunger"]))
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + 15.0
	RetroAudio.eat()
	GameState.notify("%s pişirip yedin! (+%d Enerji, +%d Tokluk)" % [f["name"], int(f["energy"]), int(f["hunger"])], "good")
	GameState.state_changed.emit()
	return true

func restore_heritage_next_stage() -> bool:
	var dogan: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
	if dogan.is_empty(): return false
	var st: int = int(dogan.get("heritageStage", 0))
	if st >= 6:
		GameState.notify("Doğan SLX zaten 6/6 tamamen restore edildi!", "info")
		return false
	var def: Dictionary = Catalog.HERITAGE_STAGES[st]
	if int(GameState.s["level"]) < int(def["minLevel"]):
		GameState.notify("Bu aşama için Seviye %d gerekli!" % int(def["minLevel"]), "warn")
		return false
	for pid in def["parts"].keys():
		if int(GameState.s["parts"].get(pid, 0)) < int(def["parts"][pid]):
			GameState.notify("Eksik parça: %s" % Catalog.PART_MAP[pid]["name"], "warn")
			return false
	if float(GameState.s["energy"]) < float(def["energyCost"]):
		GameState.notify("Yeterli enerjin yok!", "warn")
		return false
	for pid in def["parts"].keys():
		GameState.s["parts"][pid] = int(GameState.s["parts"][pid]) - int(def["parts"][pid])
	GameState.s["energy"] = maxf(0.0, float(GameState.s["energy"]) - float(def["energyCost"]))
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + float(def["minutes"])
	dogan["heritageStage"] = st + 1
	dogan["condition"] = minf(100.0, 12.0 + float(st + 1) * 14.8)
	RetroAudio.wrench()
	Juice.feedback("medium")
	grant_xp(int(def["xpReward"]))
	GameState.notify("Doğan SLX Aşama %d/6 tamamlandı!" % (st + 1), "good")
	if st + 1 == 5:
		dogan["parkedScene"] = "home_yard"
		RetroAudio.engine_start()
		GameState.notify("EFSANE DOĞAN SLX ÇALIŞTI! Artık bahçede sürülebilir!", "good")
	check_milestones()
	GameState.save_game()
	GameState.state_changed.emit()
	return true

func salvage_scrap_node(node_id: String) -> bool:
	for sn in GameState.s.get("scrapNodes", []):
		if sn["id"] == node_id and not bool(sn.get("salvaged", false)):
			if float(GameState.s["energy"]) < 10.0:
				GameState.notify("Çok yorgunsun!", "warn")
				return false
			GameState.s["energy"] = maxf(0.0, float(GameState.s["energy"]) - 10.0)
			sn["salvaged"] = true
			var pid: String = sn["partId"]
			var cond: int = int(sn["condition"])
			GameState.s["usedParts"].append({"uid": "up_%d" % randi(), "partId": pid, "condition": cond})
			RetroAudio.wrench()
			grant_xp(18)
			GameState.notify("Hurdalıktan %s (%%%d kondisyon) söktün!" % [Catalog.PART_MAP[pid]["name"], cond], "good")
			GameState.state_changed.emit()
			return true
	return false

func sell_used_part(uid: String, mult: float = 0.45) -> bool:
	var list: Array = GameState.s.get("usedParts", [])
	for i in range(list.size()):
		if list[i]["uid"] == uid:
			var up: Dictionary = list[i]
			var base: float = float(Catalog.PART_MAP[up["partId"]]["basePrice"])
			var price: int = maxi(25, int(round(base * (float(up["condition"]) / 100.0) * mult)))
			list.remove_at(i)
			GameState.s["money"] = int(GameState.s["money"]) + price
			GameState.s["todayStats"]["incomeSales"] = int(GameState.s["todayStats"]["incomeSales"]) + price
			RetroAudio.cash()
			GameState.notify("Çıkma parça satıldı! +%d TL" % price, "good")
			GameState.state_changed.emit()
			return true
	return false

func buy_furniture(fid: String, source: String = "store") -> bool:
	var f: Dictionary = Catalog.FURNITURE_MAP.get(fid, {})
	if f.is_empty(): return false
	if GameState.s["ownedFurniture"].has(fid):
		GameState.notify("Bu ekipmana zaten sahipsin!", "info")
		return false
	if int(GameState.s["level"]) < int(f["minLevel"]):
		GameState.notify("Seviye %d gerekli!" % int(f["minLevel"]), "warn")
		return false
	if int(GameState.s["money"]) < int(f["price"]):
		GameState.notify("Yetersiz bakiye!", "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - int(f["price"])
	RetroAudio.cash()
	if source == "online":
		GameState.s["cargoBoxes"].append({
			"id": "cargo_%d" % randi(),
			"itemKind": "shop",
			"itemId": fid,
			"name": f["name"],
			"arrivalDay": int(GameState.s["totalDays"]) + 2,
			"delivered": false,
			"opened": false,
			"source": "online"
		})
		GameState.notify("%s sipariş edildi! 2 gün içinde kargo kutusuyla gelecek." % f["name"], "info")
	else:
		GameState.s["ownedFurniture"].append(fid)
		GameState.notify("%s dükkanına kuruldu!" % f["name"], "good")
	check_milestones()
	GameState.state_changed.emit()
	return true

func buy_home_item(hid: String, source: String = "store") -> bool:
	var hi: Dictionary = Catalog.HOME_ITEM_MAP.get(hid, {})
	if hi.is_empty(): return false
	if GameState.s["ownedHomeItems"].has(hid):
		GameState.notify("Bu eşyaya zaten sahipsin!", "info")
		return false
	if int(GameState.s["money"]) < int(hi["price"]):
		GameState.notify("Yetersiz bakiye!", "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - int(hi["price"])
	RetroAudio.cash()
	var heavy: bool = bool(hi.get("isHeavy", false))
	if source == "online" or heavy:
		var days: int = 2 if source == "online" else 1
		GameState.s["cargoBoxes"].append({
			"id": "cargo_%d" % randi(),
			"itemKind": "home",
			"itemId": hid,
			"name": hi["name"],
			"arrivalDay": int(GameState.s["totalDays"]) + days,
			"delivered": false,
			"opened": false,
			"source": "online" if source == "online" else "store_heavy"
		})
		GameState.notify("%s kargoya verildi! (%d gün sonra kapı önüne gelecek)" % [hi["name"], days], "info")
	else:
		GameState.s["ownedHomeItems"].append(hid)
		GameState.s["maxEnergy"] = minf(200.0, 100.0 + float(int(GameState.s["level"]) - 1) * 5.0 + get_home_max_energy_bonus())
		GameState.notify("%s evine kuruldu!" % hi["name"], "good")
	GameState.state_changed.emit()
	return true

func open_cargo_box(cargo_id: String) -> bool:
	for cb in GameState.s.get("cargoBoxes", []):
		if cb["id"] == cargo_id and bool(cb["delivered"]) and not bool(cb["opened"]):
			cb["opened"] = true
			if cb["itemKind"] == "home":
				if not GameState.s["ownedHomeItems"].has(cb["itemId"]):
					GameState.s["ownedHomeItems"].append(cb["itemId"])
				GameState.s["maxEnergy"] = minf(200.0, 100.0 + float(int(GameState.s["level"]) - 1) * 5.0 + get_home_max_energy_bonus())
			else:
				if not GameState.s["ownedFurniture"].has(cb["itemId"]):
					GameState.s["ownedFurniture"].append(cb["itemId"])
			RetroAudio.wrench()
			GameState.notify("Kargo açıldı: %s kuruldu! (B tuşuyla yerini değiştirebilirsin)" % cb["name"], "good")
			check_milestones()
			GameState.state_changed.emit()
			return true
	return false

func hire_apprentice(app_id: String) -> bool:
	for a in GameState.s["apprentices"]:
		if a["id"] == app_id:
			GameState.notify("Bu çırak zaten sende çalışıyor!", "info")
			return false
	for tpl in Catalog.APPRENTICE_POOL:
		if tpl["id"] == app_id:
			if int(GameState.s["money"]) < int(tpl["hireFee"]):
				GameState.notify("Yetersiz bakiye!", "bad")
				return false
			GameState.s["money"] = int(GameState.s["money"]) - int(tpl["hireFee"])
			var hired: Dictionary = tpl.duplicate(true)
			hired["level"] = 1
			hired["xp"] = 0
			hired["hiredDay"] = int(GameState.s["totalDays"])
			hired["morale"] = 90
			hired["x"] = 6 * 32
			hired["y"] = 7 * 32
			GameState.s["apprentices"].append(hired)
			RetroAudio.cash()
			GameState.notify("%s işe alındı!" % tpl["name"], "good")
			check_milestones()
			GameState.state_changed.emit()
			return true
	return false

func buy_car_new(model_id: String, chosen_color: String = "") -> bool:
	var m: Dictionary = Catalog.CAR_MODEL_MAP.get(model_id, {})
	if m.is_empty(): return false
	if int(GameState.s["money"]) < int(m["newPrice"]):
		GameState.notify("Yetersiz bakiye!", "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - int(m["newPrice"])
	var colors: Array = m["colors"]
	var final_color: String = chosen_color if chosen_color != "" else str(colors[randi() % colors.size()])
	GameState.s["vehicles"].append({
		"uid": "veh_%d_%d" % [int(GameState.s["totalDays"]), randi() % 9999],
		"modelId": m["id"],
		"name": m["name"],
		"category": m["category"],
		"color": final_color,
		"condition": 100.0,
		"fuel": float(m["maxFuel"]),
		"maxFuel": float(m["maxFuel"]),
		"maxSpeed": float(m["maxSpeed"]),
		"accel": float(m["accel"]),
		"handling": float(m["handling"]),
		"purchasePrice": int(m["newPrice"]),
		"investedCost": 0,
		"mods": [],
		"tunerMods": {},
		"forSale": false,
		"askingPrice": 0,
		"daysListed": 0,
		"parkedScene": "home_yard"
	})
	RetroAudio.cash()
	GameState.notify("Yeni %s bahçene teslim edildi!" % m["name"], "good")
	GameState.state_changed.emit()
	return true

func buy_used_car(listing_id: String) -> bool:
	var list: Array = GameState.s["usedMarket"]
	for i in range(list.size()):
		if list[i]["id"] == listing_id:
			var l: Dictionary = list[i]
			if int(GameState.s["money"]) < int(l["price"]):
				GameState.notify("Yetersiz bakiye!", "bad")
				return false
			var m: Dictionary = Catalog.CAR_MODEL_MAP[l["modelId"]]
			GameState.s["money"] = int(GameState.s["money"]) - int(l["price"])
			GameState.s["vehicles"].append({
				"uid": "veh_used_%d" % randi(),
				"modelId": m["id"],
				"name": l["name"],
				"category": m["category"],
				"color": l["color"],
				"condition": float(l["condition"]),
				"fuel": float(m["maxFuel"]) * 0.5,
				"maxFuel": float(m["maxFuel"]),
				"maxSpeed": float(m["maxSpeed"]),
				"accel": float(m["accel"]),
				"handling": float(m["handling"]),
				"purchasePrice": int(l["price"]),
				"investedCost": 0,
				"mods": [],
				"tunerMods": {},
				"forSale": false,
				"askingPrice": 0,
				"daysListed": 0,
				"parkedScene": "industrial_zone"
			})
			list.remove_at(i)
			RetroAudio.cash()
			GameState.notify("%s satın alındı! Sanayi önüne park edildi." % l["name"], "good")
			GameState.state_changed.emit()
			return true
	return false

func repair_own_vehicle(uid: String) -> bool:
	var v: Dictionary = GameState.get_vehicle(uid)
	if v.is_empty() or float(v["condition"]) >= 99.0: return false
	var missing: float = 100.0 - float(v["condition"])
	var cost: int = maxi(150, int(round(missing * 28.0)))
	if int(GameState.s["money"]) < cost:
		GameState.notify("Tamir için %d TL gerekli!" % cost, "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - cost
	v["condition"] = 100.0
	v["investedCost"] = int(v.get("investedCost", 0)) + cost
	RetroAudio.wrench()
	GameState.notify("%s %100 kondisyona onarıldı! (-%d TL)" % [v["name"], cost], "good")
	GameState.state_changed.emit()
	return true

func toggle_car_for_sale(uid: String, asking_price: int) -> void:
	var v: Dictionary = GameState.get_vehicle(uid)
	if v.is_empty() or bool(v.get("isHeritage", false)):
		GameState.notify("Dede mirası Doğan SLX satılamaz!", "warn")
		return
	v["forSale"] = not bool(v.get("forSale", false))
	if bool(v["forSale"]):
		v["askingPrice"] = asking_price
		v["daysListed"] = 0
		GameState.notify("%s %d TL fiyatla ilana konuldu!" % [v["name"], asking_price], "info")
	else:
		v.erase("pendingOffer")
		GameState.notify("%s ilandan kaldırıldı." % v["name"], "info")
	GameState.state_changed.emit()

func accept_car_offer(uid: String) -> bool:
	var list: Array = GameState.s["vehicles"]
	for i in range(list.size()):
		if list[i]["uid"] == uid and list[i].has("pendingOffer"):
			var offer: Dictionary = list[i]["pendingOffer"]
			var amt: int = int(offer["amount"])
			var vname: String = str(list[i]["name"])
			if str(GameState.s["drivingVehicleUid"]) == uid:
				GameState.s["drivingVehicleUid"] = ""
			list.remove_at(i)
			GameState.s["money"] = int(GameState.s["money"]) + amt
			GameState.s["todayStats"]["incomeSales"] = int(GameState.s["todayStats"]["incomeSales"]) + amt
			RetroAudio.cash()
			GameState.notify("%s %d TL'ye satıldı!" % [vname, amt], "good")
			GameState.state_changed.emit()
			return true
	return false

func give_gift_to_npc(npc: Dictionary, item_id: String) -> bool:
	var nid: String = str(npc["id"])
	if bool(GameState.s["npcGiftedToday"].get(nid, false)):
		GameState.notify("Bugün bu kişiye zaten hediye verdin!", "info")
		return false
	var is_part := Catalog.PART_MAP.has(item_id)
	if is_part:
		if int(GameState.s["parts"].get(item_id, 0)) < 1:
			GameState.notify("Bu parçadan çantanda yok!", "warn")
			return false
		GameState.s["parts"][item_id] = int(GameState.s["parts"][item_id]) - 1
	else:
		if int(GameState.s["pantry"].get(item_id, 0)) < 1:
			GameState.notify("Bu üründen kilerinde yok!", "warn")
			return false
		GameState.s["pantry"][item_id] = int(GameState.s["pantry"][item_id]) - 1

	GameState.s["npcGiftedToday"][nid] = true
	var delta := 1
	var msg := "%s hediyeni beğendi! (+1 Kalp)" % npc["name"]
	if npc.get("lovedGifts", []).has(item_id):
		delta = 3
		msg = "%s bu hediyeye BAYILDI! (+3 Kalp, +2 Ün)" % npc["name"]
		GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + 2)
	elif npc.get("likedGifts", []).has(item_id):
		delta = 2
		msg = "%s hediyene çok sevindi! (+2 Kalp, +1 Ün)" % npc["name"]
		GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + 1)
	elif npc.get("dislikedGifts", []).has(item_id):
		delta = -1
		msg = "%s bu hediyeden pek hoşlanmadı... (-1 Kalp)" % npc["name"]

	GameState.s["npcFriendship"][nid] = maxi(0, int(GameState.s["npcFriendship"].get(nid, 0)) + delta)
	RetroAudio.cash()
	GameState.notify(msg, "good" if delta > 0 else "warn")
	GameState.state_changed.emit()
	return true

func rent_or_buy_business(slot_id: String, biz_type: String, buy_outright: bool) -> bool:
	var binfo: Dictionary = Catalog.BUSINESS_TYPE_INFO.get(biz_type, {})
	if binfo.is_empty(): return false
	for slot in GameState.s["businesses"]:
		if slot["id"] == slot_id:
			var cost: int = int(binfo["setupCost"]) + (int(slot["buyPrice"]) if buy_outright else int(slot["dailyRent"]))
			if int(GameState.s["money"]) < cost:
				GameState.notify("Yetersiz bakiye! (%d TL)" % cost, "bad")
				return false
			GameState.s["money"] = int(GameState.s["money"]) - cost
			slot["status"] = "player_owned" if buy_outright else "player_rented"
			slot["businessType"] = biz_type
			slot["buildingLabelKey"] = binfo["name"].to_upper()
			RetroAudio.cash()
			GameState.notify("%s açıldı! (-%d TL)" % [binfo["name"], cost], "good")
			GameState.state_changed.emit()
			return true
	return false

func refuel_active_vehicle() -> void:
	var v: Dictionary = GameState.get_active_vehicle()
	if v.is_empty():
		GameState.notify("Yakıt doldurmak için aracın içinde olmalısın!", "warn")
		return
	var missing: float = float(v["maxFuel"]) - float(v["fuel"])
	if missing <= 0.5:
		GameState.notify("Depo zaten dolu!", "info")
		return
	var cost: int = maxi(20, int(round(missing * float(GameState.s.get("fuelPricePerLiter", 44)) * 0.35)))
	if int(GameState.s["money"]) < cost:
		GameState.notify("Yetersiz bakiye! (%d TL)" % cost, "bad")
		return
	GameState.s["money"] = int(GameState.s["money"]) - cost
	v["fuel"] = v["maxFuel"]
	GameState.s["todayStats"]["expenseFoodFuel"] = int(GameState.s["todayStats"]["expenseFoodFuel"]) + cost
	RetroAudio.cash()
	GameState.notify("Depo fullendi! (-%d TL)" % cost, "good")
	GameState.state_changed.emit()

func sleep_and_advance_day(passed_out: bool = false) -> void:
	var s: Dictionary = GameState.s
	var rent_exp: int = Catalog.SHOP_DAILY_RENT + Catalog.SHOP_DAILY_UTILITIES
	var app_exp: int = 0
	for a in s.get("apprentices", []):
		app_exp += int(a["dailyWage"]) + int(a["dailyFoodCost"])

	var biz_income: int = 0
	for slot in s.get("businesses", []):
		if slot["status"] == "vacant":
			slot["daysVacant"] = int(slot.get("daysVacant", 0)) + 1
			slot["dailyRent"] = maxi(int(slot["baseRent"]) / 2, int(slot["dailyRent"]) - 15)
		elif slot["status"] == "player_rented" or slot["status"] == "player_owned":
			var bt: String = str(slot.get("businessType", "kafe_tost"))
			var info: Dictionary = Catalog.BUSINESS_TYPE_INFO.get(bt, {})
			var syn: float = float(info.get("synergy", {}).get(slot["district"], 1.0))
			var rev: int = int(round(float(info.get("baseRevenue", 700)) * syn * randf_range(0.85, 1.18)))
			var r_cost: int = int(slot["dailyRent"]) if slot["status"] == "player_rented" else 0
			var profit: int = rev - r_cost
			slot["lastDailyProfit"] = profit
			biz_income += profit

	s["money"] = int(s["money"]) + biz_income - rent_exp - app_exp
	if passed_out:
		s["money"] = maxi(0, int(s["money"]) - 250)

	var report := {
		"day": int(s["day"]),
		"season": str(s["season"]),
		"year": int(s["year"]),
		"incomeJobs": int(s["todayStats"]["incomeJobs"]),
		"incomeSales": int(s["todayStats"]["incomeSales"]),
		"incomeRaces": int(s["todayStats"]["incomeRaces"]),
		"incomeBusinesses": biz_income,
		"expenseParts": int(s["todayStats"]["expenseParts"]),
		"expenseRent": rent_exp,
		"expenseApprentices": app_exp,
		"expenseFoodFuel": int(s["todayStats"]["expenseFoodFuel"]),
		"jobsCompleted": int(s["todayStats"]["jobsCompleted"]),
		"passedOut": passed_out
	}
	s["lastReport"] = report

	s["day"] = int(s["day"]) + 1
	s["totalDays"] = int(s["totalDays"]) + 1
	if int(s["day"]) > Catalog.DAYS_PER_SEASON:
		s["day"] = 1
		var idx: int = Catalog.SEASON_ORDER.find(s["season"])
		s["season"] = Catalog.SEASON_ORDER[(idx + 1) % 4]
		if s["season"] == "spring":
			s["year"] = int(s["year"]) + 1

	# Deliver arriving cargo boxes
	for cb in s.get("cargoBoxes", []):
		if not bool(cb["delivered"]) and int(s["totalDays"]) >= int(cb["arrivalDay"]):
			cb["delivered"] = true
			GameState.notify("Kargo geldi: %s (Kapı önünden açabilirsin!)" % cb["name"], "good")

	# Generate buyer offers for vehicles listed for sale
	for v in s.get("vehicles", []):
		if bool(v.get("forSale", false)) and not v.has("pendingOffer"):
			v["daysListed"] = int(v.get("daysListed", 0)) + 1
			var m: Dictionary = Catalog.CAR_MODEL_MAP.get(v["modelId"], {})
			var dem: float = float(s["carDemand"].get(v["category"], 1.0))
			var fair: float = float(m.get("baseUsedPrice", 15000)) * (0.5 + float(v["condition"]) / 160.0) * dem
			if randf() < clampf((fair / maxf(1.0, float(v["askingPrice"]))) * 0.65, 0.15, 0.88):
				var bid: int = int(round((minf(float(v["askingPrice"]), fair * randf_range(0.92, 1.08))) / 100.0) * 100)
				v["pendingOffer"] = {"buyerName": CUSTOMER_NAMES[randi() % CUSTOMER_NAMES.size()], "amount": bid, "message": "Aracını çok beğendim, nakit bu fiyata anlaşalım!"}

	s["timeMinutes"] = float(Catalog.START_DAY_MINUTE)
	s["energy"] = float(s["maxEnergy"]) * (0.65 if passed_out else 1.0)
	s["hunger"] = maxf(float(s["hunger"]), 55.0)
	s["npcGiftedToday"] = {}
	s["scrapNodes"] = GameState.generate_daily_scrap_nodes(int(s["totalDays"]))
	s["junkDealerStock"] = GameState.generate_junk_dealer_stock(int(s["totalDays"]))
	s["nightRace"] = GameState.roll_night_race()
	if int(s["totalDays"]) % 2 == 0:
		s["carDemand"] = GameState.roll_car_demand(str(s["season"]))
		s["usedMarket"] = GameState.generate_used_market(int(s["totalDays"]))
		s["rivalPrices"] = GameState.roll_rival_prices()
	s["todayStats"] = {"incomeJobs": 0, "incomeSales": 0, "incomeRaces": 0, "expenseParts": 0, "expenseFoodFuel": 0, "jobsCompleted": 0}
	ensure_welcome_customer()

	if passed_out:
		s["drivingVehicleUid"] = ""
		SceneRouter.go_to("home_interior", Vector2(7 * 32, 6 * 32), false)

	GameState.save_game()
	GameState.day_changed.emit(int(s["day"]), str(s["season"]), int(s["year"]))
	GameState.daily_report_ready.emit(report)
	GameState.state_changed.emit()
