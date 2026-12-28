extends Node
## 1:1 Port of src/engine/simulation.ts — Economy, Milestones, Scenarios, Cargo Boxes,
## Car Selling & Offers, Used Parts, Apprentices, Gifting, Tuner, Businesses, Sleep & Daily Report.

signal cargo_box_opened(cargo_id: String, items: Array, scene_id: String)

const CUSTOMER_NAMES := ["Mehmet Bey", "Zeynep Hanım", "Kadir Abi", "Selin", "Ömer Usta", "Turgut", "Derya", "Hakan", "Furkan", "İsmail Dayı", "Bülent", "Aylin", "Cemil", "Serkan", "Merve", "Recep Amca"]
const CUSTOMER_COLORS := ["#d9342b", "#2466c4", "#e9e6dc", "#2a2d36", "#2f8a4c", "#f0be28", "#7a8a5a", "#9aa8b8", "#a8242c", "#e8641c", "#6b3ea8", "#48648c", "#c48f35", "#2aa8a8"]
var _last_customer_model: String = ""

## Müşteri kademesine göre Catalog.CAR_MODELS içinden geniş ve tekrarsız araç seçer.
func _pick_customer_car(tier: String) -> Dictionary:
	var pool: Array[Dictionary] = []
	var vip_ids := ["simsek_gt", "tuner_skyline", "tuner_supra", "tuner_rx7", "tuner_evo", "tuner_wrx", "tuner_s2000", "tuner_s15", "tuner_charger", "tuner_e36", "yildiz_78"]
	var budget_cats := ["classic", "economy", "sedan", "commercial"]
	for m in Catalog.CAR_MODELS:
		var mid: String = str(m.get("id", ""))
		var cat: String = str(m.get("category", ""))
		if cat == "scooter": continue
		if tier == "vip" and not (mid in vip_ids): continue
		if tier == "budget" and not (cat in budget_cats): continue
		var spr: String = PixelArt.get_vehicle_sprite_name(cat, mid, 6 if mid == "dogan_slx" else -1)
		var cols: Array = m.get("colors", [])
		var col: String = str(cols[randi() % cols.size()]) if not cols.is_empty() else CUSTOMER_COLORS[randi() % CUSTOMER_COLORS.size()]
		pool.append({"id": mid, "name": str(m.get("name", "Araç")), "color": col, "sprite": spr})
	# Kasaba taksisi de ekonomik/standart müşteri olarak gelebilir
	if tier != "vip":
		pool.append({"id": "taxi", "name": "Vadi Taksi", "color": "#f2bd2a", "sprite": "v_taxi"})
	if pool.is_empty():
		return {"id": "sedan", "name": "Rüzgar 1.6 Sedan", "color": "#8f2d2d", "sprite": "v_sedan"}
	# Kuyrukta zaten bekleyen veya bir önceki müşterinin getirdiği modeli mümkünse tekrarlama
	var recent: Array[String] = [_last_customer_model]
	for j in GameState.s.get("shopQueue", []):
		recent.append(str(j.get("carSprite", "")))
	var fresh: Array[Dictionary] = []
	for item in pool:
		if not recent.has(str(item["id"])) and not recent.has(str(item["sprite"])):
			fresh.append(item)
	var pick_from: Array[Dictionary] = fresh if not fresh.is_empty() else pool
	var chosen: Dictionary = pick_from[randi() % pick_from.size()]
	_last_customer_model = str(chosen["id"])
	return chosen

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
	if "Şahin" in cname: return "v_sahin"
	if "Kartal" in cname: return "v_kartal"
	if "Golf" in cname: return "v_tuner_golf"
	if "Doğan" in cname: return "v_dogan_mint"
	if "Pikap" in cname: return "v_pickup"
	if "Toros" in cname: return "v_suv"
	if "Şimşek" in cname: return "v_sport"
	return "v_sedan"

const MILESTONES: Array[Dictionary] = [
	{"id": "m_visit_garage", "title": "Dedenin Garajına Bak", "hint": "Ev Garajına gir ve hurda Doğan SLX'i incele.", "targetScene": "home_garage", "rewardMoney": 200, "rewardXp": 25},
	{"id": "m_ride_scooter", "title": "Scooterla Sanayiye Git", "hint": "Bahçedeki Scooter'a bin, Sanayi Bölgesine sür!", "targetScene": "industrial_zone", "rewardMoney": 250, "rewardXp": 30},
	{"id": "m_first_repair", "title": "İlk Müşterini Tamir Et", "hint": "Koç Oto Tamir'e gir, tamir alanında ilk işi tamamla!", "targetScene": "repair_shop", "rewardMoney": 400, "rewardXp": 45},
	{"id": "m_meet_muhtar", "title": "Muhtar Kemal ile Tanış", "hint": "Dükkanının kepengini aç, Muhtar Kemal seni bekliyor.", "targetScene": "repair_shop", "rewardMoney": 300, "rewardXp": 35},
	{"id": "m_dogan_stage1", "title": "Doğan SLX: İlk Restorasyon", "hint": "Ev Garajında Doğan SLX'in 1. aşamasını tamamla!", "targetScene": "home_garage", "rewardMoney": 500, "rewardXp": 65},
	{"id": "m_customize_shop", "title": "Dükkanını Özelleştir", "hint": "Dükkanında masa, bilgisayar veya ekipman satın al.", "targetScene": "repair_shop", "rewardMoney": 450, "rewardXp": 55},
	{"id": "m_hire_apprentice", "title": "İlk Çırağını İşe Al", "hint": "Sanayi İlan Panosundan veya telefondan çırak tut!", "targetScene": "industrial_zone", "rewardMoney": 600, "rewardXp": 80},
	{"id": "m_first_tool", "title": "İlk Makineni Kur", "hint": "Dükkanındaki alet panosundan bir alet ya da makine al, yeni iş aç.", "targetScene": "repair_shop", "rewardMoney": 500, "rewardXp": 60},
	{"id": "m_dogan_drive", "title": "Efsaneyi Dirilt (Doğan SLX 5/6)", "hint": "Doğan SLX'i 5. aşamaya getirip yola çıkar!", "targetScene": "home_garage", "rewardMoney": 2500, "rewardXp": 200},
	{"id": "m_first_league_race", "title": "İlk Lig Yarışı", "hint": "Gece 21:00'den sonra Mahalle Ligi buluşmasına git ve bir yarış bitir.", "targetScene": "", "rewardMoney": 500, "rewardXp": 60},
	{"id": "m_first_track", "title": "Piste Çık", "hint": "Üç günde bir pist günü var. Vadi yolunun kuzeyindeki piste arabanla git ve bir etap bitir.", "targetScene": "koc_pist", "rewardMoney": 700, "rewardXp": 80},
	{"id": "m_first_motor", "title": "Direksiyonu Küçült", "hint": "Pistin güneyindeki karting masasından bir lig yarışına çık. Kart kiralık, araban gerekmez.", "targetScene": "koc_pist", "rewardMoney": 600, "rewardXp": 80},
	{"id": "m_league_2", "title": "Sanayi Ligi'ne Yüksel", "hint": "Mahalle Ligi'ni ilk üçte bitir, sonra Pala Rıza'yı geç.", "targetScene": "", "rewardMoney": 1500, "rewardXp": 150},
	{"id": "m_league_3", "title": "Gece Ligi'ne Yüksel", "hint": "Sanayi Ligi'ni ilk üçte bitir, sonra Makas Leyla'yı geç.", "targetScene": "", "rewardMoney": 3500, "rewardXp": 250},
	{"id": "m_full_workshop", "title": "Tam Donanımlı Usta", "hint": "Dükkanına bütün aletleri ve makineleri kur.", "targetScene": "repair_shop", "rewardMoney": 6000, "rewardXp": 400},
	{"id": "m_prodrag", "title": "Üç Yüz Metre", "hint": "Eski Havaalanı'ndaki atölyede bir pro drag arabası kur ve lig ayağına çık.", "targetScene": "drag_strip", "rewardMoney": 5000, "rewardXp": 300},
	{"id": "m_track_king", "title": "Pist Kralı", "hint": "Üç pist gününü de kazan. Sonuncusu Vadi Pro Serisi.", "targetScene": "koc_pist", "rewardMoney": 8000, "rewardXp": 500},
	{"id": "m_league_champion", "title": "Vadi Şampiyonu", "hint": "Gece Ligi'ni ilk üçte bitir, sonra Karayel'i geç.", "targetScene": "", "rewardMoney": 8000, "rewardXp": 500},
	{"id": "m_mile", "title": "Sarıkum Mili", "hint": "Gece Ligi'ni ilk üçte bitir, davetiyeyi al. İlkbahar ya da yazın 13. günü çölde 1 mil yarış.", "targetScene": "sarikum", "rewardMoney": 10000, "rewardXp": 400},
	{"id": "m_mile_king", "title": "Çölün Hakimi", "hint": "Sarıkum Mili'nin dört düellosunu da kazan.", "targetScene": "sarikum", "rewardMoney": 25000, "rewardXp": 1000}
]

const SHOP_OPEN_MIN: int = 540   ## 09:00
const SHOP_CLOSE_MIN: int = 1080 ## 18:00

func is_shop_hours(now_m: int = -1) -> bool:
	var m: int = int(GameState.s["timeMinutes"]) if now_m < 0 else now_m
	return m >= SHOP_OPEN_MIN and m < SHOP_CLOSE_MIN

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
	var q: Array = GameState.s["shopQueue"]
	var in_shop: bool = str(GameState.s["currentScene"]) == "repair_shop"
	var has_app: bool = GameState.s.get("apprentices", []).size() > 0

	# Mesai saatlerinde (09:00-18:00) açık dükkana uğramazsan müşteri akışı yavaşça düşer
	if is_shop_hours(now_m) and bool(GameState.s.get("shopOpen", true)) and not in_shop and not has_app:
		adjust_shop_momentum(-0.22)

	# 18:00 sonrası yeni müşteri gelmez ama içeride bekleyenler kendi sabırları bitene kadar kalır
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
			GameState.notify(Loc.f("%s dükkanda beklemekten sıkılıp rakip servise gitti! (-4 Ün, müşteri akışı düştü)", [cname]), "bad")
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
		"m_meet_muhtar": return Story.done("c1a")
		"m_dogan_stage1": return d_stage >= 1
		"m_customize_shop": return s.get("ownedFurniture", []).size() >= 1
		"m_hire_apprentice": return s.get("apprentices", []).size() >= 1
		"m_dogan_drive": return d_stage >= 5
		"m_first_tool": return Workshop.tools().any(func(t: Dictionary) -> bool: return Workshop.owns(t["id"]))
		"m_full_workshop": return Workshop.tools().all(func(t: Dictionary) -> bool: return Workshop.owns(t["id"]))
		"m_first_league_race": return bool(flags.get("raced_league", false)) or StreetLeague.cups() >= 1
		"m_first_track": return bool(flags.get("raced_track", false))
		"m_first_motor": return MotorLeague.IDS.any(func(id: String) -> bool: return bool(flags.get("raced_" + id, false)))
		"m_prodrag": return bool(flags.get("raced_prodrag", false))
		"m_track_king": return TrackDay.is_king()
		"m_league_2": return StreetLeague.cups() >= 1
		"m_league_3": return StreetLeague.cups() >= 2
		"m_mile": return bool(flags.get("raced_mile", false))
		"m_mile_king": return DesertMile.wins() > 0
		"m_league_champion": return StreetLeague.cups() >= 3
	return false

func get_active_milestone() -> Dictionary:
	var flags: Dictionary = GameState.s.get("scenarioFlags", {})
	for m in MILESTONES:
		if not bool(flags.get("done_" + str(m["id"]), false)):
			return m
	return {}

## Görev kutusunda görünen işler: hikaye, ana hedef ve bekleyen durumlar.
## quiet: kartı kendiliğinden açılmaz, yalnızca sayıya eklenir.
func active_quests() -> Array:
	var out: Array = []
	var lf: Dictionary = GameState.low_fuel_vehicle()
	if not lf.is_empty():
		var empty_f: bool = float(lf.get("fuel", 0.0)) <= 0.05
		out.append({
			"id": "low_fuel",
			"title": "Yakıt bitti!" if empty_f else "Yakıtın bitiyor!",
			"hint": "Aracın yolda kaldı. Telefondan Çekici çağırarak Vadi Petrol'e gidebilirsin." if empty_f else "Yakıtın azaldı, en kısa sürede Vadi Petrol'den yakıt almalısın.",
			"icon": "fuel"
		})
	out.append_array(Story.quests())
	var m := get_active_milestone()
	if not m.is_empty(): out.append({"id": m["id"], "title": m["title"], "hint": m["hint"], "icon": "quest", "quiet": not Story.finished()})
	var d: Dictionary = TrackDay.day()
	if not d.is_empty() and not TrackDay.is_over(d):
		out.append({"id": "track_%d" % TrackDay.today(), "title": "Pist günü", "hint": Loc.f("Kaydın var, sıradaki etap: %s. Pist masasına git.", [TrackDay.event_name(TrackDay.events_of(d)[int(d["step"])])]), "icon": "track", "quiet": true})
	if DesertMile.running(): out.append({"id": "mile_%d" % TrackDay.today(), "title": "Sarıkum Mili", "hint": Loc.f("Sıradaki düello: %s. Çöldeki kayıt çadırına git.", [DesertMile.STAGES[int(DesertMile.state()["event"]["stage"])]]), "icon": "desert"})
	elif DesertMile.invited() and DesertMile.road_open() and DesertMile.days_left() <= 7: out.append({"id": "mile_invite", "title": "Çöl davetiyesi", "hint": DesertMile.when_text(), "icon": "desert", "quiet": true})
	var cars: int = GameState.s.get("shopQueue", []).size()
	if cars > 0: out.append({"id": "customers", "title": "Dükkanda müşteri var", "hint": Loc.f("%d araç tamir bekliyor.", [cars]), "icon": "wrench", "quiet": true})
	for b in Business.mine():
		var need := Business.need(b)
		if not need.is_empty(): out.append({"id": "biz_" + str(b["id"]), "title": Business.info(b)["name"], "hint": need[1], "icon": need[0], "quiet": true})
	for cb in GameState.s.get("cargoBoxes", []):
		if bool(cb["delivered"]) and not bool(cb["opened"]):
			out.append({"id": "cargo", "title": "Kargon kapıda", "hint": "Kutuyu açıp içindekini al.", "icon": "box", "quiet": true}); break
	return out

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
			var m_earn: int = Economy.earn(m["rewardMoney"])
			GameState.s["money"] = int(GameState.s["money"]) + m_earn
			GameState.record_stat("incomeOther", m_earn)
			grant_xp(int(m["rewardXp"]))
			RetroAudio.cash()
			Juice.spawn_popup(float(GameState.s["playerX"]), float(GameState.s["playerY"]) - 36.0, Loc.f("+%d TL HEDEF!", [Economy.earn(m["rewardMoney"])]), Color("#63e6be"), 1.2)
			GameState.notify(Loc.f("HEDEF TAMAMLANDI: %s (+%d TL, +%d XP)", [m["title"], Economy.earn(m["rewardMoney"]), int(m["rewardXp"])]), "good")
			GameState.state_changed.emit()

func grant_xp(amount: int) -> void:
	var book_bonus: float = 1.0
	for id in GameState.s.get("ownedHomeItems", []): book_bonus += float(Catalog.HOME_ITEM_MAP.get(id, {}).get("xpBonusPct", 0.0)) / 100.0
	GameState.s["xp"] = int(GameState.s["xp"]) + int(round(float(amount) * book_bonus))
	while int(GameState.s["xp"]) >= Catalog.xp_for_next_level(int(GameState.s["level"])):
		GameState.s["xp"] = int(GameState.s["xp"]) - Catalog.xp_for_next_level(int(GameState.s["level"]))
		GameState.s["level"] = int(GameState.s["level"]) + 1
		GameState.s["maxEnergy"] = minf(200.0, 100.0 + float(int(GameState.s["level"]) - 1) * 5.0 + get_home_max_energy_bonus())
		GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + 25.0)
		RetroAudio.level_up()
		Juice.feedback("medium")
		Juice.spawn_popup(float(GameState.s["playerX"]), float(GameState.s["playerY"]) - 42.0, Loc.f("SEVİYE %d!", [int(GameState.s["level"])]), Color("#ffe066"), 1.35)
		GameState.notify(Loc.f("TEBRİKLER! Seviye %d oldun! Yeni işler & özellikler açıldı!", [int(GameState.s["level"])]), "good")
	GameState.state_changed.emit()

func get_home_max_energy_bonus() -> float:
	var b := 0.0
	for id in GameState.s.get("ownedHomeItems", []):
		if Catalog.HOME_ITEM_MAP.has(id):
			b += float(Catalog.HOME_ITEM_MAP[id].get("maxEnergyBonus", 0.0))
	return b

func ensure_welcome_customer() -> void:
	if not is_shop_hours(): return
	var q: Array = GameState.s["shopQueue"]
	if q.is_empty() and GameState.s["activeJob"] == null:
		var car := _pick_customer_car("standard" if int(GameState.s.get("totalDays", 1)) > 1 else "budget")
		var unlocked: Array = Workshop.open_jobs()
		var sv_id: String = "oil_change"
		var sv_min: int = 35
		if int(GameState.s.get("totalDays", 1)) > 1 and not unlocked.is_empty():
			var sv: Dictionary = unlocked[randi() % unlocked.size()]
			sv_id = str(sv["id"]); sv_min = int(sv["baseMinutes"])
		q.append({
			"id": "job_welcome_%d" % randi(),
			"customerName": "Mehmet Bey" if int(GameState.s.get("totalDays", 1)) == 1 else CUSTOMER_NAMES[randi() % CUSTOMER_NAMES.size()],
			"carName": car["name"],
			"carColor": car["color"],
			"carSprite": car["sprite"],
			"serviceId": sv_id,
			"quotedPrice": int(GameState.s["servicePrices"].get(sv_id, 520)),
			"patience": 100.0,
			"maxPatience": 100.0,
			"progress": 0.0,
			"requiredMinutes": sv_min,
			"started": false
		})

func maybe_spawn_customer() -> void:
	if not bool(GameState.s.get("shopOpen", true)): return
	var now_m: int = int(GameState.s["timeMinutes"])
	if now_m < SHOP_OPEN_MIN or now_m >= SHOP_CLOSE_MIN: return
	var flags: Dictionary = GameState.s.get("scenarioFlags", {})
	if not bool(flags.get("welcome_customer_done", false)):
		flags["welcome_customer_done"] = true
		ensure_welcome_customer()
		return
	var q: Array = GameState.s["shopQueue"]
	if q.size() >= 4: return
	var cd: int = int(GameState.s.get("dailyCustomerCooldown", 20)) - 1
	GameState.s["dailyCustomerCooldown"] = cd
	if cd > 0: return

	var unlocked: Array = Workshop.open_jobs()
	if unlocked.is_empty(): return
	if Workshop.maybe_turn_away(CUSTOMER_NAMES[randi() % CUSTOMER_NAMES.size()]):
		GameState.s["dailyCustomerCooldown"] = randi_range(10, 20)
		return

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

	var car: Dictionary = _pick_customer_car(tier)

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
		GameState.notify(Loc.f("Dükkana yeni %s müşteri geldi (%s) — bekletme!", [tier_label, sv["name"]]), "info")
	GameState.state_changed.emit()

const APPRENTICE_LINES := [
	"Usta, anahtar takımı pırıl pırıl. Sıradaki aracı alalım!",
	"Bugün sanayide işler hareketli görünüyor, elimiz boş kalmaz.",
	"Şu lokma takımını yeni dizdim, ne zaman lazım olursa hazır.",
	"Bir çay söylersen ikimizin de keyfi yerine gelir usta!",
	"Dükkanın adı kasabada yayılıyor, müşteriler hep bizi soruyor."
]

func apprentice_tea_left(app: Dictionary) -> int:
	var until: float = float(app.get("teaUntil", 0.0))
	var now_m: float = float(GameState.s.get("timeMinutes", 0.0))
	return maxi(0, int(ceil(until - now_m)))

func apprentice_parts_left(app: Dictionary) -> int:
	var until: float = float(app.get("partsUntil", 0.0))
	var now_m: float = float(GameState.s.get("timeMinutes", 0.0))
	return maxi(0, int(ceil(until - now_m)))

func send_apprentice_for_tea(app_id: String) -> bool:
	var now_m: float = float(GameState.s.get("timeMinutes", 0.0))
	if not is_shop_hours(int(now_m)):
		GameState.notify("Çırak mesai dışında, sabah 09:00'da dükkanda olur.", "info")
		return false
	for a in GameState.s.get("apprentices", []):
		if str(a.get("id", "")) != app_id: continue
		if float(a.get("teaUntil", 0.0)) > now_m:
			GameState.notify(Loc.f("%s zaten çay almaya gitti (%d dk kaldı).", [a["name"], apprentice_tea_left(a)]), "info")
			return false
		if bool(a.get("teaReady", false)):
			return collect_apprentice_tea(app_id)
		a["teaUntil"] = now_m + 15.0
		a["teaReady"] = false
		a["teaLeaving"] = true
		a["teaReturning"] = false
		GameState.notify(Loc.f("%s: “Hemen iki tavşan kanı kapıp geliyorum usta!” (15 dk)", [a["name"]]), "info")
		GameState.state_changed.emit()
		return true
	return false

func collect_apprentice_tea(app_id: String) -> bool:
	for a in GameState.s.get("apprentices", []):
		if str(a.get("id", "")) != app_id: continue
		a["teaUntil"] = 0.0
		a["teaReady"] = false
		a["teaLeaving"] = false
		a["teaReturning"] = false
		a["morale"] = mini(100, int(a.get("morale", 90)) + 2)
		var e_gain: float = 22.0
		var h_gain: float = 12.0
		GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + e_gain)
		GameState.s["hunger"] = minf(100.0, float(GameState.s["hunger"]) + h_gain)
		RetroAudio.eat()
		Juice.spawn_popup(float(GameState.s["playerX"]), float(GameState.s["playerY"]) - 36.0, "+22 ENERJİ • +12 TOKLUK", Color("#ffd98a"), 1.1)
		GameState.notify(Loc.f("%s taze demlenmiş çay getirdi! (+%d Enerji, +%d Tokluk)", [a["name"], int(e_gain), int(h_gain)]), "good")
		GameState.state_changed.emit()
		return true
	return false

func chat_with_apprentice(app_id: String) -> String:
	for a in GameState.s.get("apprentices", []):
		if str(a.get("id", "")) != app_id: continue
		var day_n: int = int(GameState.s.get("totalDays", 1))
		if int(a.get("chattedDay", -1)) != day_n:
			a["chattedDay"] = day_n
			a["morale"] = mini(100, int(a.get("morale", 90)) + 2)
			GameState.state_changed.emit()
		var idx: int = int(a.get("chatIdx", 0))
		a["chatIdx"] = (idx + 1) % APPRENTICE_LINES.size()
		return APPRENTICE_LINES[idx]
	return APPRENTICE_LINES[0]

func tick_apprentices() -> void:
	var apps: Array = GameState.s.get("apprentices", [])
	if apps.is_empty(): return
	var now_m: float = float(GameState.s.get("timeMinutes", 0.0))
	var in_shop: bool = str(GameState.s.get("currentScene", "")) == "repair_shop"
	var in_hours: bool = is_shop_hours(int(now_m))
	var working_apps: Array = []
	for a in apps:
		var until: float = float(a.get("teaUntil", 0.0))
		if until > 0.0:
			if now_m >= until:
				a["teaUntil"] = 0.0
				a["teaLeaving"] = false
				a["teaReady"] = true
				if in_shop:
					a["teaReturning"] = true
					GameState.state_changed.emit()
				else:
					a["teaReturning"] = false
					RetroAudio.click()
					GameState.notify(Loc.f("%s taze çayla döndü, dükkanda seni bekliyor!", [a["name"]]), "good")
					GameState.state_changed.emit()
			else:
				continue # çay almaya gitti, o sırada tamir yapmaz
		if float(a.get("partsUntil", 0.0)) > now_m:
			continue # parça almaya gitti, o sırada tamir yapmaz
		if in_hours:
			working_apps.append(a)
	if working_apps.is_empty(): return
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
	for a in working_apps:
		total_spd += float(a.get("speed", 5)) * 0.35
	job["progress"] = float(job.get("progress", 0.0)) + total_spd
	if float(job["progress"]) >= 100.0:
		q.remove_at(0)
		var earned: int = int(job["quotedPrice"])
		GameState.s["money"] = int(GameState.s["money"]) + earned
		GameState.s["todayStats"]["incomeJobs"] = int(GameState.s["todayStats"]["incomeJobs"]) + earned
		GameState.s["todayStats"]["jobsCompleted"] = int(GameState.s["todayStats"]["jobsCompleted"]) + 1
		Story.add_job()
		RetroAudio.cash()
		grant_xp(int(sv["xpReward"]) / 2)
		GameState.notify(Loc.f("Çırak %s işini bitirdi! +%d TL", [sv["name"], earned]), "good")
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
				return {"ok": false, "reason": Loc.f("Eksik parça: %s (%d/%d)! Parçacı Tarık'tan veya telefondan al.", [Catalog.PART_MAP[pid]["name"], have, need])}
	var s_info: Dictionary = Catalog.SEASON_INFO[GameState.s["season"]]
	var bonuses: Dictionary = GameState.get_shop_bonuses()
	var e_mult: float = Story.job_energy() * (1.0 if bool(bonuses["negatesSeasonPenalty"]) else float(s_info["energyMult"]))
	var e_cost: float = float(sv["energyCost"]) * e_mult
	if float(GameState.s["energy"]) < e_cost:
		return {"ok": false, "reason": Loc.f("Yeterli enerjin yok! (%d gerekli) Yemek ye veya uyu.", [int(ceil(e_cost))])}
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
				GameState.notify(Loc.f("Eksik parça: %s!", [Catalog.PART_MAP[pid]["name"]]), "warn")
				return false
	var s_info: Dictionary = Catalog.SEASON_INFO[GameState.s["season"]]
	var bonuses: Dictionary = GameState.get_shop_bonuses()
	var e_mult: float = Story.job_energy() * (1.0 if bool(bonuses["negatesSeasonPenalty"]) else float(s_info["energyMult"]))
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
	var is_three_star: bool = RepairMinigame.stars_of(quality_mult) >= 3
	var tip: int = int(round(float(job["quotedPrice"]) * (maxf(0.0, quality_mult - 1.0) + Story.job_tip(str(job["serviceId"]))))) if is_three_star else 0
	var total: int = int(job["quotedPrice"]) + tip
	GameState.s["money"] = int(GameState.s["money"]) + total
	var rep_gain: int = 3 if quality_mult >= 1.15 else (2 if quality_mult >= 1.0 else 1)
	GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + rep_gain)
	adjust_shop_momentum(14.0 if quality_mult >= 1.1 else 8.0)
	GameState.s["todayStats"]["incomeJobs"] = int(GameState.s["todayStats"]["incomeJobs"]) + total
	GameState.s["todayStats"]["jobsCompleted"] = int(GameState.s["todayStats"]["jobsCompleted"]) + 1
	Story.add_job()
	RetroAudio.wrench()
	RetroAudio.cash()
	Juice.feedback("small")
	Juice.spawn_popup(float(GameState.s["playerX"]), float(GameState.s["playerY"]) - 30.0, Loc.f("+%d TL", [total]), Color("#63e6be"), 1.2)
	grant_xp(int(round(float(sv["xpReward"]) * quality_mult)))
	GameState.notify(Loc.f("%s tamamlandı! +%d TL %s", [sv["name"], total, (Loc.f("(+%d TL bahşiş!)", [tip])) if tip > 0 else ""]), "good")
	check_milestones()
	GameState.state_changed.emit()
	return true

## Raf ve Selim indirimi düşülmüş birim fiyat
func part_price(part_id: String) -> int:
	return int(round(float(Catalog.PART_MAP[part_id]["basePrice"]) * (1.0 - float(GameState.get_shop_bonuses()["partDiscount"]))))

func _pick_apprentice_for_parts(now_m: float) -> Dictionary:
	var apps: Array = GameState.s.get("apprentices", [])
	if apps.is_empty(): return {}
	# Halihazırda parça almaya çıkmış/çıkacak bir çırak varsa tüm siparişleri ona toplu ekle
	for a in apps:
		if float(a.get("partsUntil", 0.0)) > now_m:
			return a
	# Çay almaya gitmemiş boşta bir çırak seç
	for a in apps:
		if float(a.get("teaUntil", 0.0)) <= now_m:
			return a
	return apps[0]

func order_part(part_id: String, qty: int, mode: String = "online") -> bool:
	var part: Dictionary = Catalog.PART_MAP.get(part_id, {})
	if part.is_empty() or qty <= 0: return false
	var bonuses: Dictionary = GameState.get_shop_bonuses()
	var unit: int = part_price(part_id)
	var cost: int = unit * qty
	if mode == "apprentice":
		if GameState.s.get("apprentices", []).is_empty():
			GameState.notify("Malzeme almaya gönderecek çırağın yok!", "warn")
			return false
		if not is_shop_hours():
			GameState.notify("Çırak mesai dışında (09:00-18:00), malzeme almaya sabah gidebilir.", "info")
			return false
	if int(GameState.s["money"]) < cost:
		GameState.notify(Loc.f("Yetersiz bakiye! (%d TL)", [cost]), "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - cost
	GameState.s["todayStats"]["expenseParts"] = int(GameState.s["todayStats"]["expenseParts"]) + cost
	RetroAudio.cash()
	if mode == "instant":
		GameState.s["parts"][part_id] = int(GameState.s["parts"].get(part_id, 0)) + qty
		GameState.notify(Loc.f("%dx %s anında alındı! (-%d TL)", [qty, part["name"], cost]), "good")
	elif mode == "apprentice":
		var now_m: float = float(GameState.s["timeMinutes"])
		var app: Dictionary = _pick_apprentice_for_parts(now_m)
		var aid: String = str(app.get("id", ""))
		var already_going: bool = float(app.get("partsUntil", 0.0)) > now_m
		var arr_min: int = int(ceil(float(app["partsUntil"]))) if already_going else int(ceil(now_m + 15.0))
		var arr_day: int = int(GameState.s["totalDays"])
		if not already_going:
			app["partsUntil"] = float(arr_min)
			app["partsLeaving"] = true
			app["partsReturning"] = false
		GameState.s["pendingOrders"].append({
			"id": "ord_%d_%d" % [arr_min, randi() % 999],
			"partId": part_id,
			"qty": qty,
			"cost": cost,
			"mode": "apprentice",
			"apprenticeId": aid,
			"arrivalDay": arr_day,
			"arrivalMinute": arr_min
		})
		if already_going:
			GameState.notify(Loc.f("%dx %s çırağın listesine eklendi! (%s hepsini birlikte getiriyor)", [qty, part["name"], app["name"]]), "info")
		else:
			GameState.notify(Loc.f("%s malzeme almaya çıktı: %dx %s (15 dk).", [app["name"], qty, part["name"]]), "info")
	else:
		var delay: int = 5 if bool(bonuses["instantDelivery"]) else 50
		var arr_min: int = int(GameState.s["timeMinutes"]) + delay
		var arr_day: int = int(GameState.s["totalDays"])
		if arr_min >= Catalog.PASSOUT_MINUTE:
			arr_day += 1
			arr_min = Catalog.START_DAY_MINUTE + 30
		# Aynı anda verilen online siparişleri tek kargo kutusunda birleştir
		for ex in GameState.s.get("pendingOrders", []):
			if str(ex.get("mode", "online")) == "online" and int(ex["arrivalDay"]) == arr_day and absi(int(ex["arrivalMinute"]) - arr_min) <= 2:
				arr_min = int(ex["arrivalMinute"])
				break
		GameState.s["pendingOrders"].append({
			"id": "ord_%d_%d" % [arr_min, randi() % 999],
			"partId": part_id,
			"qty": qty,
			"cost": cost,
			"mode": "online",
			"arrivalDay": arr_day,
			"arrivalMinute": arr_min
		})
		GameState.notify(Loc.f("%dx %s sipariş edildi (~%d dk kargo, dükkan girişine gelecek).", [qty, part["name"], delay]), "info")
	GameState.state_changed.emit()
	return true

func check_pending_orders() -> void:
	var orders: Array = GameState.s.get("pendingOrders", [])
	if orders.is_empty(): return
	var remaining: Array = []
	var arrived_batches: Dictionary = {}
	var now_day: int = int(GameState.s["totalDays"])
	var now_min: float = float(GameState.s["timeMinutes"])
	for ord in orders:
		if now_day > int(ord["arrivalDay"]) or (now_day == int(ord["arrivalDay"]) and now_min >= float(ord["arrivalMinute"])):
			var mode: String = str(ord.get("mode", "online"))
			var aid: String = str(ord.get("apprenticeId", ""))
			var bkey: String = ("app:" + aid) if mode == "apprentice" else "online"
			if not arrived_batches.has(bkey):
				arrived_batches[bkey] = {"mode": mode, "aid": aid, "counts": {}}
			var pid: String = str(ord["partId"])
			var counts: Dictionary = arrived_batches[bkey]["counts"]
			counts[pid] = int(counts.get(pid, 0)) + int(ord["qty"])
		else:
			remaining.append(ord)
	if arrived_batches.is_empty(): return
	GameState.s["pendingOrders"] = remaining
	var in_shop: bool = str(GameState.s.get("currentScene", "")) == "repair_shop"
	for bkey in arrived_batches.keys():
		var batch: Dictionary = arrived_batches[bkey]
		var counts: Dictionary = batch["counts"]
		var items: Array = []
		var total_qty: int = 0
		for pid in counts.keys():
			var q: int = int(counts[pid])
			var pname: String = str(Catalog.PART_MAP.get(pid, {}).get("name", pid))
			items.append({"partId": pid, "name": pname, "qty": q})
			total_qty += q
		var summary_name: String = Loc.f("%dx %s", [int(items[0]["qty"]), items[0]["name"]]) if items.size() == 1 else Loc.f("Parça Kolisi (%d çeşit, %d adet)", [items.size(), total_qty])
		GameState.s["cargoBoxes"].append({
			"id": "cargo_parts_%d_%d" % [int(now_min), randi() % 9999],
			"itemKind": "parts",
			"itemId": "",
			"items": items,
			"name": summary_name,
			"arrivalDay": now_day,
			"delivered": true,
			"opened": false,
			"source": str(batch["mode"])
		})
		if str(batch["mode"]) == "apprentice":
			var app_name: String = "Çırak"
			for a in GameState.s.get("apprentices", []):
				if str(a.get("id", "")) == str(batch["aid"]):
					a["partsUntil"] = 0.0
					a["partsLeaving"] = false
					a["partsReturning"] = in_shop
					app_name = str(a.get("name", "Çırak"))
					break
			RetroAudio.click()
			GameState.notify(Loc.f("%s malzemeleri getirdi! Dükkan girişindeki kutuya dokunup aç.", [app_name]), "good")
		else:
			RetroAudio.click()
			GameState.notify(Loc.f("Kargo dükkan girişine bırakıldı: %s (Dokunup aç!)", [summary_name]), "good")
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
	if f["source"] == "market":
		GameState.s["pantry"][food_id] = int(GameState.s["pantry"].get(food_id, 0)) + 1
		RetroAudio.cash()
		GameState.notify(Loc.f("%s çantana/kilerine eklendi!", [f["name"]]), "good")
	else:
		GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + float(f["energy"]))
		GameState.s["hunger"] = minf(100.0, float(GameState.s["hunger"]) + float(f["hunger"]))
		RetroAudio.eat()
		GameState.notify(Loc.f("%s içtin! (+%d Enerji, +%d Tokluk)" if f.has("drink") else "%s yedin! (+%d Enerji, +%d Tokluk)", [f["name"], int(f["energy"]), int(f["hunger"])]), "good")
	GameState.state_changed.emit()
	return true

func can_eat_directly(food_id: String) -> bool:
	var f: Dictionary = Catalog.FOOD_MAP.get(food_id, {})
	if f.is_empty(): return false
	return int(f.get("energy", 0)) > 0 or int(f.get("hunger", 0)) > 0

func eat_from_pantry(food_id: String) -> bool:
	var f: Dictionary = Catalog.FOOD_MAP.get(food_id, {})
	if f.is_empty() or not can_eat_directly(food_id):
		GameState.notify("Bu ürün doğrudan yenmez, evde ocak/fırında pişirmelisin!", "info")
		return false
	var have: int = int(GameState.s.get("pantry", {}).get(food_id, 0))
	if have <= 0:
		GameState.notify("Çantanda bu üründen kalmadı!", "warn")
		return false
	GameState.s["pantry"][food_id] = have - 1
	GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + float(f["energy"]))
	GameState.s["hunger"] = minf(100.0, float(GameState.s["hunger"]) + float(f["hunger"]))
	RetroAudio.eat()
	GameState.notify(Loc.f("%s içtin! (+%d Enerji, +%d Tokluk)" if f.has("drink") else "%s yedin! (+%d Enerji, +%d Tokluk)", [f["name"], int(f["energy"]), int(f["hunger"])]), "good")
	GameState.state_changed.emit()
	return true

func cook_recipe(recipe_id: String) -> bool:
	var f: Dictionary = Catalog.FOOD_MAP.get(recipe_id, {})
	if f.is_empty() or not f.has("ingredients"): return false
	var app_req: String = str(f.get("appliance", "stove"))
	if app_req != "stove":
		var need_item := "home_" + app_req
		if not GameState.s.get("ownedHomeItems", []).has(need_item):
			GameState.notify(Loc.f("Bu tarif için %s satın almalısın!", [Catalog.HOME_ITEM_MAP[need_item]["name"]]), "warn")
			return false
	var ings: Dictionary = f["ingredients"]
	for iid in ings.keys():
		if int(GameState.s["pantry"].get(iid, 0)) < int(ings[iid]):
			GameState.notify(Loc.f("Eksik malzeme: %s!", [Catalog.FOOD_MAP[iid]["name"]]), "warn")
			return false
	for iid in ings.keys():
		GameState.s["pantry"][iid] = int(GameState.s["pantry"][iid]) - int(ings[iid])
	GameState.s["energy"] = minf(float(GameState.s["maxEnergy"]), float(GameState.s["energy"]) + float(f["energy"]))
	GameState.s["hunger"] = minf(100.0, float(GameState.s["hunger"]) + float(f["hunger"]))
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + 15.0
	RetroAudio.eat()
	GameState.notify(Loc.f("%s pişirip yedin! (+%d Enerji, +%d Tokluk)", [f["name"], int(f["energy"]), int(f["hunger"])]), "good")
	GameState.state_changed.emit()
	return true

const FISH_PER_DAY := 6
const FISH := [["Dere alabalığı", 45], ["Sazan", 80], ["Vadi turnası", 160]]
func can_fish() -> bool:
	var st: Dictionary = GameState.s.get_or_add("fishing", {"day": -1, "n": 0, "total": 0})
	var today: int = TrackDay.today()
	if int(st["day"]) != today: st["day"] = today; st["n"] = 0
	if int(st["n"]) >= FISH_PER_DAY: GameState.notify("Göl bugünlük sakin. Yarın yine gel.", "info"); return false
	if float(GameState.s["energy"]) < 5.0: GameState.notify("Çok yorgunsun!", "warn"); return false
	return true
## kind 1..3; 0 kaçan balık
func finish_fishing(kind: int) -> void:
	var st: Dictionary = GameState.s["fishing"]
	st["n"] = int(st["n"]) + 1
	GameState.s["energy"] = maxf(0.0, float(GameState.s["energy"]) - 4.0)
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + 20.0
	if kind > 0:
		var f: Array = FISH[clampi(kind, 1, 3) - 1]; var money: int = Economy.earn(f[1])
		st["total"] = int(st["total"]) + 1
		GameState.s["money"] = int(GameState.s["money"]) + money
		GameState.s["todayStats"]["incomeSales"] = int(GameState.s["todayStats"]["incomeSales"]) + money
		grant_xp(6 + kind * 4)
		GameState.notify(Loc.f("%s tuttun, lokantaya sattın! +%d TL", [f[0], money]), "good")
	else: GameState.notify("Balık bu sefer kaçtı.", "info")
	GameState.state_changed.emit()

func can_restore_heritage() -> bool:
	var dogan: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
	if dogan.is_empty(): return false
	var st: int = int(dogan.get("heritageStage", 0))
	if st >= 6:
		GameState.notify("Doğan SLX zaten 6/6 tamamen restore edildi!", "info")
		return false
	var def: Dictionary = Catalog.HERITAGE_STAGES[st]
	if int(GameState.s["level"]) < int(def["minLevel"]):
		GameState.notify(Loc.f("Bu aşama için Seviye %d gerekli!", [int(def["minLevel"])]), "warn")
		return false
	for pid in def["parts"].keys():
		if int(GameState.s["parts"].get(pid, 0)) < int(def["parts"][pid]):
			GameState.notify(Loc.f("Eksik parça: %s", [Catalog.PART_MAP[pid]["name"]]), "warn")
			return false
	if float(GameState.s["energy"]) < float(def["energyCost"]):
		GameState.notify("Yeterli enerjin yok!", "warn")
		return false
	return true

func restore_heritage_next_stage() -> bool:
	if not can_restore_heritage(): return false
	var dogan: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
	var st: int = int(dogan.get("heritageStage", 0))
	var def: Dictionary = Catalog.HERITAGE_STAGES[st]
	for pid in def["parts"].keys():
		GameState.s["parts"][pid] = int(GameState.s["parts"][pid]) - int(def["parts"][pid])
	GameState.s["energy"] = maxf(0.0, float(GameState.s["energy"]) - float(def["energyCost"]))
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + float(def["minutes"])
	dogan["heritageStage"] = st + 1
	dogan["condition"] = minf(100.0, 12.0 + float(st + 1) * 14.8)
	RetroAudio.wrench()
	Juice.feedback("medium")
	grant_xp(int(def["xpReward"]))
	GameState.notify(Loc.f("Doğan SLX Aşama %d/6 tamamlandı!", [st + 1]), "good")
	if st + 1 == 5:
		dogan["parkedScene"] = "home_yard"
		RetroAudio.engine_start()
		GameState.notify("EFSANE DOĞAN SLX ÇALIŞTI! Artık bahçede sürülebilir!", "good")
	check_milestones()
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
			GameState.notify(Loc.f("Hurdalıktan %s (%%%d kondisyon) söktün!", [Catalog.PART_MAP[pid]["name"], cond]), "good")
			GameState.state_changed.emit()
			return true
	return false

func sell_used_part(uid: String, mult: float = 0.45) -> bool:
	var list: Array = GameState.s.get("usedParts", [])
	for i in range(list.size()):
		if list[i]["uid"] == uid:
			var up: Dictionary = list[i]
			var base: float = Economy.resale(Catalog.PART_MAP[up["partId"]]["basePrice"])
			var price: int = maxi(25, int(round(base * (float(up["condition"]) / 100.0) * mult)))
			list.remove_at(i)
			GameState.s["money"] = int(GameState.s["money"]) + price
			GameState.s["todayStats"]["incomeSales"] = int(GameState.s["todayStats"]["incomeSales"]) + price
			RetroAudio.cash()
			GameState.notify(Loc.f("Çıkma parça satıldı! +%d TL", [price]), "good")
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
		GameState.notify(Loc.f("Seviye %d gerekli!", [int(f["minLevel"])]), "warn")
		return false
	if int(GameState.s["money"]) < int(f["price"]):
		GameState.notify("Yetersiz bakiye!", "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - int(f["price"])
	GameState.record_stat("expenseShop", int(f["price"]))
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
		GameState.notify(Loc.f("%s sipariş edildi! 2 gün içinde kargo kutusuyla gelecek.", [f["name"]]), "info")
	else:
		GameState.s["ownedFurniture"].append(fid)
		GameState.notify(Loc.f("%s dükkanına kuruldu!", [f["name"]]), "good")
		Workshop.on_installed(fid)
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
	GameState.record_stat("expenseShop", int(hi["price"]))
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
		GameState.notify(Loc.f("%s kargoya verildi! (%d gün sonra kapı önüne gelecek)", [hi["name"], days]), "info")
	else:
		GameState.s["ownedHomeItems"].append(hid)
		GameState.s["maxEnergy"] = minf(200.0, 100.0 + float(int(GameState.s["level"]) - 1) * 5.0 + get_home_max_energy_bonus())
		GameState.notify(Loc.f("%s evine kuruldu!", [hi["name"]]), "good")
	GameState.state_changed.emit()
	return true

func open_cargo_box(cargo_id: String) -> bool:
	for cb in GameState.s.get("cargoBoxes", []):
		if cb["id"] == cargo_id and bool(cb["delivered"]) and not bool(cb["opened"]):
			cb["opened"] = true
			var kind: String = str(cb.get("itemKind", "shop"))
			var popup_items: Array = []
			var target_scene: String = "home_yard" if kind == "home" else "repair_shop"
			if kind == "parts":
				for it in cb.get("items", []):
					var pid: String = str(it.get("partId", ""))
					var q: int = int(it.get("qty", 1))
					var pname: String = str(it.get("name", Catalog.PART_MAP.get(pid, {}).get("name", pid)))
					GameState.s["parts"][pid] = int(GameState.s["parts"].get(pid, 0)) + q
					popup_items.append({"label": Loc.f("+%d %s", [q, pname]), "color": "#ffe066"})
				RetroAudio.wrench()
				GameState.notify(Loc.f("Kutu açıldı: %s envanterine eklendi!", [cb["name"]]), "good")
			elif kind == "home":
				if not GameState.s["ownedHomeItems"].has(cb["itemId"]):
					GameState.s["ownedHomeItems"].append(cb["itemId"])
				GameState.s["maxEnergy"] = minf(200.0, 100.0 + float(int(GameState.s["level"]) - 1) * 5.0 + get_home_max_energy_bonus())
				popup_items.append({"label": Loc.f("+1 %s", [cb["name"]]), "color": "#63e6be"})
				RetroAudio.wrench()
				GameState.notify(Loc.f("Kargo açıldı: %s kuruldu! (%s ile yerini değiştirebilirsin)", [cb["name"], Binds.word("arrange_mode")]), "good")
			else:
				if not GameState.s["ownedFurniture"].has(cb["itemId"]):
					GameState.s["ownedFurniture"].append(cb["itemId"])
				popup_items.append({"label": Loc.f("+1 %s", [cb["name"]]), "color": "#63e6be"})
				RetroAudio.wrench()
				GameState.notify(Loc.f("Kargo açıldı: %s kuruldu! (%s ile yerini değiştirebilirsin)", [cb["name"], Binds.word("arrange_mode")]), "good")
				Workshop.on_installed(str(cb["itemId"]))
			cargo_box_opened.emit(cargo_id, popup_items, target_scene)
			check_milestones()
			GameState.state_changed.emit()
			return true
	return false

func hire_apprentice(app_id: String) -> bool:
	for a in GameState.s["apprentices"]:
		if a["id"] == app_id:
			GameState.notify("Bu çırak zaten sende çalışıyor!", "info")
			return false
	for tpl in Story.hireable():
		if tpl["id"] == app_id:
			if int(GameState.s["money"]) < int(tpl["hireFee"]):
				GameState.notify("Yetersiz bakiye!", "bad")
				return false
			GameState.s["money"] = int(GameState.s["money"]) - int(tpl["hireFee"])
			GameState.record_stat("expenseApprenticeHire", int(tpl["hireFee"]))
			var hired: Dictionary = tpl.duplicate(true)
			hired["level"] = 1
			hired["xp"] = 0
			hired["hiredDay"] = int(GameState.s["totalDays"])
			hired["morale"] = 90
			hired["x"] = 6 * 32
			hired["y"] = 7 * 32
			GameState.s["apprentices"].append(hired)
			RetroAudio.cash()
			GameState.notify(Loc.f("%s işe alındı!", [tpl["name"]]), "good")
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
	GameState.record_stat("expenseVehicles", int(m["newPrice"]))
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
		"odometerKm": 0.0,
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
	GameState.notify(Loc.f("Yeni %s bahçene teslim edildi!", [m["name"]]), "good")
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
			GameState.record_stat("expenseVehicles", int(l["price"]))
			GameState.s["vehicles"].append({
				"uid": "veh_used_%d" % randi(),
				"modelId": m["id"],
				"name": l["name"],
				"category": m["category"],
				"color": l["color"],
				"condition": float(l["condition"]),
				"fuel": float(m["maxFuel"]) * 0.5,
				"maxFuel": float(m["maxFuel"]),
				"odometerKm": float(68000 + randi() % 112000),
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
			GameState.notify(Loc.f("%s satın alındı! Sanayi önüne park edildi.", [l["name"]]), "good")
			GameState.state_changed.emit()
			return true
	return false

func repair_own_vehicle(uid: String) -> bool:
	var v: Dictionary = GameState.get_vehicle(uid)
	if v.is_empty() or float(v["condition"]) >= 99.0: return false
	var missing: float = 100.0 - float(v["condition"])
	var cost: int = Economy.cost(maxi(150, int(round(missing * 28.0))))
	if int(GameState.s["money"]) < cost:
		GameState.notify(Loc.f("Tamir için %d TL gerekli!", [cost]), "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - cost
	GameState.record_stat("expenseParts", cost)
	v["condition"] = 100.0
	v["investedCost"] = int(v.get("investedCost", 0)) + cost
	RetroAudio.wrench()
	GameState.notify(Loc.f("%s %%100 kondisyona onarıldı! (-%d TL)", [v["name"], cost]), "good")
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
		GameState.notify(Loc.f("%s %d TL fiyatla ilana konuldu!", [v["name"], asking_price]), "info")
	else:
		v.erase("pendingOffer")
		GameState.notify(Loc.f("%s ilandan kaldırıldı.", [v["name"]]), "info")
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
			GameState.notify(Loc.f("%s %d TL'ye satıldı!", [vname, amt]), "good")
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
	var msg := Loc.f("%s hediyeni beğendi! (+1 Kalp)", [npc["name"]])
	if npc.get("lovedGifts", []).has(item_id):
		delta = 3
		msg = Loc.f("%s bu hediyeye BAYILDI! (+3 Kalp, +2 Ün)", [npc["name"]])
		GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + 2)
	elif npc.get("likedGifts", []).has(item_id):
		delta = 2
		msg = Loc.f("%s hediyene çok sevindi! (+2 Kalp, +1 Ün)", [npc["name"]])
		GameState.s["reputation"] = mini(100, int(GameState.s["reputation"]) + 1)
	elif npc.get("dislikedGifts", []).has(item_id):
		delta = -1
		msg = Loc.f("%s bu hediyeden pek hoşlanmadı... (-1 Kalp)", [npc["name"]])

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
				GameState.notify(Loc.f("Yetersiz bakiye! (%d TL)", [cost]), "bad")
				return false
			GameState.s["money"] = int(GameState.s["money"]) - cost
			GameState.record_stat("expenseShop", cost)
			Business.open(slot, biz_type, buy_outright)
			RetroAudio.cash()
			GameState.notify(Loc.f("%s açıldı! (-%d TL)", [binfo["name"], cost]), "good")
			GameState.state_changed.emit()
			return true
	return false

func fuel_unit_price() -> float:
	return float(GameState.s.get("fuelPricePerLiter", 44)) * 0.35

func commit_refuel(v: Dictionary, added_liters: float, cost: int) -> void:
	if v.is_empty() or added_liters <= 0.01: return
	var pay: int = mini(int(GameState.s["money"]), maxi(0, cost))
	GameState.s["money"] = int(GameState.s["money"]) - pay
	if pay > 0:
		GameState.record_stat("expenseFoodFuel", pay)
	v["fuel"] = clampf(float(v.get("fuel", 0.0)), 0.0, float(v.get("maxFuel", 50.0)))
	if float(v["fuel"]) > float(v.get("maxFuel", 50.0)) * 0.22:
		var seen: Array = GameState.s.get("questsSeen", [])
		seen.erase("low_fuel")
	RetroAudio.cash()
	GameState.notify(Loc.f("%.1f L yakıt alındı (-%d TL).", [added_liters, pay]), "good")
	GameState.state_changed.emit()

func park_vehicle_in_garage(uid: String) -> bool:
	var v: Dictionary = GameState.get_vehicle(uid)
	if v.is_empty(): return false
	if str(v.get("uid", "")) == "veh_dogan_heritage" and int(v.get("heritageStage", 0)) < 5:
		GameState.notify("Doğan SLX zaten garajda restorasyonda.", "info")
		return false
	# Başka bir araç zaten garajdaysa onu bahçeye çıkar
	for other in GameState.s.get("vehicles", []):
		if str(other.get("uid", "")) != uid and str(other.get("uid", "")) != "veh_dogan_heritage" and str(other.get("parkedScene", "")) == "home_garage":
			other["parkedScene"] = "home_yard"
	if str(GameState.s.get("drivingVehicleUid", "")) == uid:
		GameState.s["drivingVehicleUid"] = ""
		GameState.s["vehicleSpeed"] = 0.0
	v["parkedScene"] = "home_garage"
	RetroAudio.door()
	GameState.notify(Loc.f("%s ev garajına park edildi!", [v["name"]]), "good")
	GameState.state_changed.emit()
	return true

func unpark_vehicle_from_garage(uid: String) -> bool:
	var v: Dictionary = GameState.get_vehicle(uid)
	if v.is_empty(): return false
	if str(v.get("uid", "")) == "veh_dogan_heritage" and int(v.get("heritageStage", 0)) < 5:
		GameState.notify("Doğan SLX en az 5. aşamaya gelince garajdan çıkabilir!", "warn")
		return false
	v["parkedScene"] = "home_yard"
	RetroAudio.door()
	GameState.notify(Loc.f("%s garajdan bahçeye çıkarıldı!", [v["name"]]), "good")
	GameState.state_changed.emit()
	return true

func service_own_vehicle(uid: String, kind: String, quality_mult: float = 1.0) -> bool:
	var v: Dictionary = GameState.get_vehicle(uid)
	if v.is_empty(): return false
	var energy_cost: float = 10.0 if kind == "repair" else 8.0
	if float(GameState.s["energy"]) < energy_cost:
		GameState.notify("Yeterli enerjin yok!", "warn")
		return false
	if kind == "maintenance":
		if int(GameState.s["parts"].get("motor_oil", 0)) < 1:
			GameState.notify("Bakım için 1 adet Motor Yağı (4L) gerekli!", "warn")
			return false
		GameState.s["parts"]["motor_oil"] = int(GameState.s["parts"]["motor_oil"]) - 1
		v["condition"] = minf(100.0, float(v.get("condition", 80.0)) + 28.0 * quality_mult)
		GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + 25.0
		GameState.notify(Loc.f("%s bakımı yapıldı! Kondisyon: %%%d", [v["name"], int(v["condition"])]), "good")
	elif kind == "repair":
		var gain: float = clampf(45.0 * quality_mult, 30.0, 100.0)
		v["condition"] = minf(100.0, float(v.get("condition", 80.0)) + gain)
		GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + 30.0
		GameState.notify(Loc.f("%s tamir edildi! Kondisyon: %%%d", [v["name"], int(v["condition"])]), "good")
	elif kind == "install_stock_part":
		pass
	GameState.s["energy"] = maxf(0.0, float(GameState.s["energy"]) - energy_cost)
	RetroAudio.wrench()
	grant_xp(14)
	GameState.state_changed.emit()
	return true

func install_shop_part_on_own_car(uid: String, part_id: String) -> bool:
	var v: Dictionary = GameState.get_vehicle(uid)
	if v.is_empty(): return false
	if int(GameState.s["parts"].get(part_id, 0)) < 1:
		GameState.notify("Stokta bu parçadan yok!", "warn")
		return false
	var installed: Array = v.get("mods", [])
	if installed.has(part_id):
		GameState.notify("Bu parça aracında zaten takılı!", "info")
		return false
	GameState.s["parts"][part_id] = int(GameState.s["parts"][part_id]) - 1
	installed.append(part_id)
	v["mods"] = installed
	match part_id:
		"brake_pad": v["handling"] = float(v.get("handling", 3.5)) + 0.25
		"tire_set": v["handling"] = float(v.get("handling", 3.5)) + 0.35
		"suspension_kit": v["handling"] = float(v.get("handling", 3.5)) + 0.45
		"clutch_kit": v["accel"] = float(v.get("accel", 300.0)) + 22.0
		"timing_kit": v["maxSpeed"] = float(v.get("maxSpeed", 240.0)) + 12.0; v["accel"] = float(v.get("accel", 300.0)) + 14.0
		"engine_parts": v["maxSpeed"] = float(v.get("maxSpeed", 240.0)) + 20.0; v["accel"] = float(v.get("accel", 300.0)) + 28.0
		"gearbox_parts": v["maxSpeed"] = float(v.get("maxSpeed", 240.0)) + 18.0; v["accel"] = float(v.get("accel", 300.0)) + 20.0
		"tuning_kit": v["maxSpeed"] = float(v.get("maxSpeed", 240.0)) + 24.0; v["accel"] = float(v.get("accel", 300.0)) + 32.0; v["handling"] = float(v.get("handling", 3.5)) + 0.30
		"body_kit_parts": v["condition"] = 100.0; v["handling"] = float(v.get("handling", 3.5)) + 0.15
		_: v["condition"] = minf(100.0, float(v.get("condition", 80.0)) + 15.0)
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + 20.0
	RetroAudio.wrench()
	grant_xp(24)
	GameState.notify(Loc.f("%s kendi aracına (%s) takıldı!", [Catalog.PART_MAP[part_id]["name"], v["name"]]), "good")
	GameState.state_changed.emit()
	return true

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
		GameState.notify(Loc.f("Yetersiz bakiye! (%d TL)", [cost]), "bad")
		return
	GameState.s["money"] = int(GameState.s["money"]) - cost
	GameState.record_stat("expenseFoodFuel", cost)
	v["fuel"] = v["maxFuel"]
	var seen: Array = GameState.s.get("questsSeen", [])
	seen.erase("low_fuel")
	RetroAudio.cash()
	GameState.notify(Loc.f("Depo fullendi! (-%d TL)", [cost]), "good")
	GameState.state_changed.emit()

func tow_fee() -> int:
	return Economy.cost(350)

const NAP_MINUTES := 90.0
const NAP_ENERGY := 30.0
func nap() -> void:
	var s: Dictionary = GameState.s
	s["timeMinutes"] = float(s["timeMinutes"]) + NAP_MINUTES
	s["energy"] = minf(float(s["maxEnergy"]), float(s["energy"]) + NAP_ENERGY)
	s["hunger"] = maxf(4.0, float(s["hunger"]) - 6.0)
	Juice.trigger_fade()
	GameState.notify("Biraz kestirdin, kendine geldin.", "good")
	GameState.state_changed.emit()

## Bayılma. Gece olursa ertesi sabaha geçilir ve bir şey kaybedilmez.
## Gündüz olursa birkaç saat gider: bekleyen müşteri kaçar, işletmeler sahipsiz kalır.
func faint(cause: String) -> void:
	var s: Dictionary = GameState.s
	Juice.trigger_fade(); RetroAudio.crash()
	if GameState.is_test_driving(): GameState.end_test_drive("timeout")
	if float(s["timeMinutes"]) >= Vitals.NIGHT:
		sleep_and_advance_day(true, "faint_" + cause)
		return
	var from: float = float(s["timeMinutes"])
	var lost: float = minf(float(randi_range(8, 20)) * 15.0, 1410.0 - from)   # 2 ile 5 saat
	var rep := {"cause": cause, "from": from, "to": from + lost, "rows": []}
	s["timeMinutes"] = from + lost

	var left: Array = s["shopQueue"].filter(func(j: Dictionary) -> bool: return bool(j.get("started", false)))
	var gone: int = s["shopQueue"].size() - left.size()
	if bool(s.get("shopOpen", true)):
		var rep_loss: int = mini(12, gone * 3 + 2)
		s["shopQueue"] = left
		s["reputation"] = maxi(0, int(s["reputation"]) - rep_loss)
		adjust_shop_momentum(-18.0)
		if gone > 0: rep["rows"].append(["wrench", Loc.f("%d müşteri beklemekten sıkılıp gitti.", [gone])])
		rep["rows"].append(["star", Loc.f("Dükkanın başında kimse yoktu: Ün -%d, müşteri akışı düştü.", [rep_loss])])
	for b in Business.mine():
		if bool(b["staff"]): continue
		b["rep"] = maxf(5.0, float(b["rep"]) - 8.0); b["stock"] = maxi(0, int(b["stock"]) - 1)
		rep["rows"].append(["shop", Loc.f("%s sahipsiz kaldı: itibarı ve malzemesi azaldı.", [Business.info(b)["name"]])])
	var bill: int = mini(int(s["money"]), Economy.cost(180))
	if bill > 0:
		s["money"] = int(s["money"]) - bill
		GameState.record_stat("expenseHealth", bill)
		rep["rows"].append(["coin", Loc.f("Sağlık ocağı masrafı: %d TL", [bill])])
	s["energy"] = maxf(float(s["energy"]), float(s["maxEnergy"]) * 0.4)
	s["hunger"] = maxf(float(s["hunger"]), 40.0)
	s["vitalWarn"] = {}
	check_pending_orders()
	_wake_at_home()
	GameState.fainted.emit(rep)
	GameState.state_changed.emit()

func _wake_at_home() -> void:
	GameState.s["drivingVehicleUid"] = ""; GameState.s["vehicleSpeed"] = 0.0
	var at: Vector2 = Catalog.wake_spot()
	SceneRouter.go_to("home_interior", at, false)

## reason: sleep yattı, dawn sabaha kadar ayaktaydı, faint_energy / faint_hunger gece bayıldı
func sleep_and_advance_day(passed_out: bool = false, reason: String = "sleep") -> void:
	var s: Dictionary = GameState.s
	var rent_exp: int = Catalog.SHOP_DAILY_RENT + Catalog.SHOP_DAILY_UTILITIES
	var app_exp: int = 0
	for a in s.get("apprentices", []):
		app_exp += int(a["dailyWage"]) + int(a["dailyFoodCost"])

	for slot in s.get("businesses", []):
		if slot["status"] == "vacant":
			slot["daysVacant"] = int(slot.get("daysVacant", 0)) + 1
			slot["dailyRent"] = maxi(int(slot["baseRent"]) / 2, int(slot["dailyRent"]) - 15)
	var biz: Dictionary = Business.settle()

	s["money"] = int(s["money"]) + int(biz["night"]) - rent_exp - app_exp

	var ts: Dictionary = s.get("todayStats", {})
	var report := {
		"day": int(s["day"]),
		"season": str(s["season"]),
		"year": int(s["year"]),
		"incomeJobs": int(ts.get("incomeJobs", 0)),
		"incomeSales": int(ts.get("incomeSales", 0)),
		"incomeRaces": int(ts.get("incomeRaces", 0)),
		"incomeOther": int(ts.get("incomeOther", 0)),
		"incomeBusinesses": int(biz["total"]),
		"businessRows": biz["rows"],
		"expenseRaces": int(ts.get("expenseRaces", 0)),
		"expenseParts": int(ts.get("expenseParts", 0)),
		"expenseRent": rent_exp,
		"expenseApprentices": app_exp + int(ts.get("expenseApprenticeHire", 0)),
		"expenseFoodFuel": int(ts.get("expenseFoodFuel", 0)),
		"expenseVehicles": int(ts.get("expenseVehicles", 0)),
		"expenseShop": int(ts.get("expenseShop", 0)),
		"expenseHealth": int(ts.get("expenseHealth", 0)),
		"expenseTow": int(ts.get("expenseTow", 0)),
		"jobsCompleted": int(ts.get("jobsCompleted", 0)),
		"passedOut": passed_out,
		"reason": reason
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
			GameState.notify(Loc.f("Kargo geldi: %s (Kapı önünden açabilirsin!)", [cb["name"]]), "good")

	# Generate buyer offers for vehicles listed for sale
	for v in s.get("vehicles", []):
		if bool(v.get("forSale", false)) and not v.has("pendingOffer"):
			v["daysListed"] = int(v.get("daysListed", 0)) + 1
			var m: Dictionary = Catalog.CAR_MODEL_MAP.get(v["modelId"], {})
			var dem: float = float(s["carDemand"].get(v["category"], 1.0))
			var fair: float = Economy.resale(m.get("baseUsedPrice", 15000)) * (0.5 + float(v["condition"]) / 160.0) * dem
			if randf() < clampf((fair / maxf(1.0, float(v["askingPrice"]))) * 0.65, 0.15, 0.88):
				var bid: int = int(round((minf(float(v["askingPrice"]), fair * randf_range(0.92, 1.08))) / 100.0) * 100)
				v["pendingOffer"] = {"buyerName": CUSTOMER_NAMES[randi() % CUSTOMER_NAMES.size()], "amount": bid, "message": "Aracını çok beğendim, nakit bu fiyata anlaşalım!"}

	s["timeMinutes"] = float(Catalog.START_DAY_MINUTE)
	s["energy"] = float(s["maxEnergy"]) * (0.8 if passed_out or reason == "dawn" else 1.0)
	s["vitalWarn"] = {}; s["faintLeft"] = Vitals.GRACE
	s["hunger"] = maxf(float(s["hunger"]), 55.0)
	s["npcGiftedToday"] = {}
	s["scrapNodes"] = GameState.generate_daily_scrap_nodes(int(s["totalDays"]))
	s["junkDealerStock"] = GameState.generate_junk_dealer_stock(int(s["totalDays"]))
	s["nightRace"] = Underground.roll_night_race()
	if int(s["totalDays"]) % 2 == 0:
		s["carDemand"] = GameState.roll_car_demand(str(s["season"]))
		s["usedMarket"] = GameState.generate_used_market(int(s["totalDays"]))
		s["rivalPrices"] = GameState.roll_rival_prices()
	s["todayStats"] = GameState.empty_today_stats()
	ensure_welcome_customer()
	Business.morning_news()
	if DesertMile.notice() != "": GameState.notify(DesertMile.notice(), "good")
	if TrackDay.is_race_day(): GameState.notify("Bugün pist günü! Kayıt 09:00 - 21:00 arası, KoçVadisi Pisti'nde.", "info")
	elif MotorLeague.is_open_day("rally"): GameState.notify("Bugün pistte rallikros var, 09:00 - 20:00 arası.", "info")
	else: GameState.notify("Bugün pistin düzlüğünde drag var, 09:00 - 20:00 arası.", "info")

	for a in s.get("apprentices", []):
		a["teaUntil"] = 0.0
		a["teaReady"] = false
		a["teaLeaving"] = false
		a["teaReturning"] = false
		a["partsUntil"] = 0.0
		a["partsLeaving"] = false
		a["partsReturning"] = false
	if passed_out or reason == "dawn":
		_wake_at_home()

	GameState.save_game("auto", false)
	GameState.day_changed.emit(int(s["day"]), str(s["season"]), int(s["year"]))
	GameState.daily_report_ready.emit(report)
	GameState.state_changed.emit()
