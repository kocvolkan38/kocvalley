class_name Business
extends RefCounted
## Oyuncunun işlettiği dükkanlar. Para iki yoldan gelir:
##   mesai  - oyuncu dükkanda çalışır, mini oyun oynar, kasa hemen dolar ve itibar artar
##   gece   - dükkan gün boyu kendi başına satar; itibar, malzeme ve arıza cirosunu belirler
## İlgilenilmeyen dükkanın itibarı ve malzemesi erir: önce başabaşa iner, sonra zarar yazar.
## Dükkan kaydı GameState.s["businesses"] içindedir; bu sınıf alanlarını tamamlar ve hesabını yapar.

const START_REP := 45.0
const MAX_STOCK := 4
const SHIFTS := 2                 ## Dükkan başına günlük mesai
const SHIFT_MIN := 60.0
const SHIFT_ENERGY := 9.0
const OPEN_MIN := 480.0
const CLOSE_MIN := 1260.0
const BILLS := 60                 ## Elektrik, su
const WAGE := 190                 ## Eleman gündeliği
const REPAIR := 260               ## Ustaya yaptırılan arıza
const NIGHT_LO := 0.30            ## İtibar 0 iken kendi başına ciro oranı
const NIGHT_HI := 0.62            ## İtibar 100 iken
const SHIFT_PAY := 0.42           ## Kusursuza yakın bir mesainin ciroya oranı
const BUYBACK := 0.85
const REP_FLOOR := 15.0           ## İlgisizlik itibarı buraya kadar indirir; altına kötü mesai iner
const NO_STOCK := 0.62            ## Malzeme yokken ciro
const BROKEN := 0.75              ## Arıza varken ciro

## games: mesai oyunları, fix: arıza oyunu
const KINDS := {
	"oto_yikama": {"games": ["wash", "wipe"], "work": "Arabaları yıka", "goods": "Şampuan ve cila", "fix": "bolts", "trouble": "Basınçlı pompa bozuldu."},
	"oto_elektrik": {"games": ["circuit", "wire"], "work": "Elektrik arızalarını bul", "goods": "Akü ve sigorta", "fix": "spark", "trouble": "Test cihazı açılmıyor."},
	"kafe_tost": {"games": ["toast", "order_cafe"], "work": "Tezgaha geç", "goods": "Ekmek, kaşar ve çay", "fix": "wire", "trouble": "Tost makinesi ısınmıyor."},
	"market_bufe": {"games": ["change", "order_kiosk"], "work": "Kasaya geç", "goods": "Raf malzemesi", "fix": "bolts", "trouble": "Kepenk yarıda takıldı."},
	"modifiye_studyo": {"games": ["foil", "spray"], "work": "Folyo kapla", "goods": "Folyo ve boya", "fix": "belt", "trouble": "Kesim makinesinin kayışı koptu."},
	"oto_galeri": {"games": ["deal", "wipe"], "work": "Müşteriyle pazarlık et", "goods": "Bakım ve ilan masrafı", "fix": "bolts", "trouble": "Vitrindeki arabanın kaputu açılmıyor."}
}

# --- Kayıt ---------------------------------------------------------------------
static func is_mine(b: Dictionary) -> bool: return str(b.get("status", "")).begins_with("player")
static func mine() -> Array: return GameState.s.get("businesses", []).filter(is_mine)
static func by_id(id: String) -> Dictionary:
	for b in GameState.s.get("businesses", []): if b["id"] == id: return b
	return {}
static func kind(b: Dictionary) -> Dictionary: return KINDS.get(str(b.get("businessType", "")), KINDS["kafe_tost"])
static func info(b: Dictionary) -> Dictionary: return Catalog.BUSINESS_TYPE_INFO.get(str(b.get("businessType", "")), Catalog.BUSINESS_TYPE_INFO["kafe_tost"])

## Kapıdaki etiket: senin dükkanınsa işin adı, kiracılıysa kiracının adı
static func door_label(id: String, vacant: String) -> String:
	var b := by_id(id)
	if is_mine(b): return str(info(b)["name"])
	return str(b["aiName"]) if str(b.get("status", "")) == "ai_open" and str(b.get("aiName", "")) != "" else vacant

## Eksik alanları doldurur; eski kayıttaki dükkanlar da çalışmaya devam eder.
static func ensure() -> void:
	for b in mine():
		for q in [["rep", START_REP], ["stock", 2], ["staff", false], ["trouble", false], ["rush", false], ["shifts", 0], ["today", 0], ["week", []], ["age", 0]]:
			if not b.has(q[0]): b[q[0]] = q[1]

static func open(b: Dictionary, type: String, bought: bool) -> void:
	b["status"] = "player_owned" if bought else "player_rented"
	b["businessType"] = type
	for k in ["rep", "stock", "staff", "trouble", "rush", "shifts", "today", "week", "age", "lastDailyProfit"]: b.erase(k)
	ensure()

# --- Hesap ----------------------------------------------------------------------
## Yerine göre tam kapasite günlük ciro
static func potential(type: String, district: String) -> float:
	var i: Dictionary = Catalog.BUSINESS_TYPE_INFO[type]
	return float(i["baseRevenue"]) * float(i["synergy"].get(district, 1.0)) * Story.business_mult()
static func rent(b: Dictionary) -> int: return int(b["dailyRent"]) if b["status"] == "player_rented" else 0
static func bills() -> int: return Economy.cost(BILLS)
static func wage() -> int: return Economy.cost(WAGE)
static func repair_cost() -> int: return Economy.cost(REPAIR)
## Bir günlük malzeme
static func goods_cost(type: String) -> int: return Economy.cost(maxi(80, int(float(Catalog.BUSINESS_TYPE_INFO[type]["setupCost"]) * 0.055)))
static func restock_cost(b: Dictionary, delivered: bool = false) -> int: return int(round((MAX_STOCK - int(b["stock"])) * goods_cost(str(b["businessType"])) * (1.2 if delivered else 1.0)))

static func night_revenue(b: Dictionary, luck: float = 1.0) -> int:
	var r: float = potential(str(b["businessType"]), str(b["district"])) * lerpf(NIGHT_LO, NIGHT_HI, float(b["rep"]) / 100.0) * luck
	if int(b["stock"]) <= 0: r *= NO_STOCK
	if bool(b["trouble"]): r *= BROKEN
	if bool(b["staff"]): r *= 1.2
	if bool(b["rush"]): r *= 1.3
	return int(round(r))

static func shift_pay(b: Dictionary, score: float) -> int:
	var r: float = potential(str(b["businessType"]), str(b["district"])) * SHIFT_PAY * lerpf(0.35, 1.2, score)
	if int(b["shifts"]) >= 1: r *= 0.65
	if bool(b["rush"]): r *= 1.4
	return int(round(r))

## Kiralamadan önce gösterilen beklenti: [ilgilenirsen, ilgilenmezsen] günlük TL
static func outlook(type: String, slot: Dictionary, bought: bool) -> Array:
	var b := {"businessType": type, "district": slot["district"], "rep": 85.0, "stock": 2, "staff": false, "trouble": false, "rush": false, "shifts": 0}
	var fixed: int = bills() + (0 if bought else int(slot["dailyRent"]))
	var good: int = night_revenue(b) + shift_pay(b, 0.8) - goods_cost(type)
	b["shifts"] = 1; good += shift_pay(b, 0.8)
	b["rep"] = REP_FLOOR; b["stock"] = 0
	return [good - fixed, night_revenue(b) - fixed]

# --- Oyuncunun işleri -------------------------------------------------------------
static func _money(b: Dictionary, n: int) -> void:
	GameState.s["money"] = int(GameState.s["money"]) + n
	b["today"] = int(b["today"]) + n

static func _pay(b: Dictionary, n: int) -> bool:
	if int(GameState.s["money"]) < n: GameState.notify(Loc.f("Yetersiz bakiye! (%d TL)", [n]), "bad"); return false
	_money(b, -n); RetroAudio.cash()
	return true

## Mesaiye engel varsa sebebi, yoksa boş metin
static func shift_block(b: Dictionary) -> String:
	var m: float = float(GameState.s["timeMinutes"])
	if bool(b["trouble"]): return "Önce arızayı gider."
	if int(b["stock"]) <= 0: return "Malzeme bitti."
	if int(b["shifts"]) >= SHIFTS: return "Bugünkü mesailer tamam."
	if m < OPEN_MIN or m > CLOSE_MIN: return "Dükkan 08:00 ile 21:00 arası açık."
	if float(GameState.s["energy"]) < SHIFT_ENERGY: return "Çok yorgunsun!"
	return ""

static func work(b: Dictionary, score: float) -> int:
	if shift_block(b) != "": return 0
	var pay: int = shift_pay(b, score)
	_money(b, pay)
	b["shifts"] = int(b["shifts"]) + 1
	b["rep"] = clampf(float(b["rep"]) + roundf(lerpf(-3.0, 10.0, score)), 0.0, 100.0)
	GameState.s["energy"] = maxf(0.0, float(GameState.s["energy"]) - SHIFT_ENERGY)
	GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + SHIFT_MIN
	Sim.grant_xp(8 + int(score * 12.0))
	RetroAudio.cash()
	GameState.notify(Loc.f("%s: kasaya %d TL girdi.", [info(b)["name"], pay]), "good" if score >= 0.5 else "info")
	GameState.state_changed.emit()
	return pay

static func restock(b: Dictionary, delivered: bool = false) -> bool:
	if int(b["stock"]) >= MAX_STOCK or not _pay(b, restock_cost(b, delivered)): return false
	b["stock"] = MAX_STOCK
	GameState.notify(Loc.f("%s için malzeme geldi.", [info(b)["name"]]), "good")
	GameState.state_changed.emit()
	return true

## Arıza: ustaya para verilir ya da mini oyunla kendin yaparsın
static func fix(b: Dictionary, paid: bool) -> bool:
	if not bool(b["trouble"]): return false
	if paid and not _pay(b, repair_cost()): return false
	if not paid: GameState.s["timeMinutes"] = float(GameState.s["timeMinutes"]) + 30.0; Sim.grant_xp(12)
	b["trouble"] = false
	GameState.notify("Arıza giderildi, dükkan yine tam çalışıyor.", "good")
	GameState.state_changed.emit()
	return true

static func toggle_staff(b: Dictionary) -> void:
	b["staff"] = not bool(b["staff"])
	GameState.notify("Eleman işe başladı." if b["staff"] else "Elemanla yollar ayrıldı.", "info")
	GameState.state_changed.emit()

static func close_value(b: Dictionary) -> int: return int(float(b["buyPrice"]) * BUYBACK) if b["status"] == "player_owned" else 0
static func close(b: Dictionary) -> void:
	var back := close_value(b)
	GameState.s["money"] = int(GameState.s["money"]) + back
	if back > 0: GameState.record_stat("incomeSales", back)
	var mid_day := int(b.get("today", 0))
	if mid_day > 0: GameState.record_stat("incomeOther", mid_day)
	elif mid_day < 0: GameState.record_stat("expenseShop", -mid_day)
	GameState.notify(Loc.f("%s kapandı.", [info(b)["name"]]) if back == 0 else Loc.f("%s satıldı. (+%d TL)", [info(b)["name"], back]), "info")
	b["status"] = "vacant"; b["daysVacant"] = 0
	for k in ["businessType", "rep", "stock", "staff", "trouble", "rush", "shifts", "today", "week", "age", "lastDailyProfit"]: b.erase(k)
	GameState.state_changed.emit()

# --- Gece hesabı --------------------------------------------------------------------
## Bütün dükkanların gününü kapatır. Dönen: {"night": kasaya şimdi eklenecek tutar, "total": günün tamamı, "rows": [[ad, tutar]]}
static func settle() -> Dictionary:
	var out := {"night": 0, "total": 0, "rows": []}
	ensure()
	for b in mine():
		var type: String = str(b["businessType"])
		if bool(b["staff"]) and int(b["stock"]) <= 1:   # eleman rafı boş bırakmaz
			var n: int = 2 - int(b["stock"]); b["stock"] = 2; out["night"] -= n * goods_cost(type); b["today"] = int(b["today"]) - n * goods_cost(type)
		var night: int = night_revenue(b, randf_range(0.88, 1.12)) - rent(b) - bills() - (wage() if b["staff"] else 0)
		var day: int = night + int(b["today"])
		out["night"] += night; out["total"] += day; out["rows"].append([info(b)["name"], day])
		b["lastDailyProfit"] = day
		b["week"].append(day)
		while b["week"].size() > 7: b["week"].pop_front()
		_age(b)
	return out

static func _age(b: Dictionary) -> void:
	var rep: float = float(b["rep"])
	if int(b["shifts"]) == 0:
		if b["staff"]: rep = move_toward(rep, 50.0, 3.0)
		else: rep -= 7.0
	if int(b["stock"]) <= 0: rep -= 6.0
	if b["trouble"]: rep -= 5.0
	b["rep"] = maxf(rep, minf(REP_FLOOR, float(b["rep"])))
	b["stock"] = maxi(0, int(b["stock"]) - 1)
	b["age"] = int(b["age"]) + 1; b["shifts"] = 0; b["today"] = 0
	if not b["trouble"] and int(b["age"]) >= 2: b["trouble"] = randf() < (0.16 if rep < 35.0 else 0.09)
	b["rush"] = not b["trouble"] and randf() < 0.13

# --- Durum ---------------------------------------------------------------------------
## Dükkanın istediği en önemli şey: [simge, metin]; sorun yoksa boş
static func need(b: Dictionary) -> Array:
	if bool(b.get("trouble", false)): return ["wrench", kind(b)["trouble"]]
	if int(b.get("stock", 1)) <= 0: return ["box", "Malzeme bitti."]
	return []

## Zarar eden, durmuş ya da kalabalık dükkanlar için sabah haberi
static func morning_news() -> void:
	for b in mine():
		var q := need(b)
		var bad: bool = b["week"].size() >= 3 and b["week"].slice(-3).all(func(n: Variant) -> bool: return int(n) < 0)
		if not q.is_empty(): GameState.notify(Loc.f("%s: %s", [info(b)["name"], q[1]]), "warn")
		elif bad: GameState.notify(Loc.f("%s üç gündür zarar ediyor.", [info(b)["name"]]), "warn")
		elif b["rush"]: GameState.notify(Loc.f("%s bugün çok kalabalık, mesaiye uğra!", [info(b)["name"]]), "good")
