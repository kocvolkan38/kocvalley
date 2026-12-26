class_name Economy
extends RefCounted
## Ekonomi zorluğu. Bütün fiyat ve kazançlar buradan geçer:
##   earn(n)   oyuncunun kazandığı para (iş, ödül, görev, işletme cirosu)
##   cost(n)   oyuncunun ödediği para (katalog fiyatları zaten çarpılmış gelir)
##   resale(n) katalogdaki bir fiyattan satış değeri (araç, çıkma parça)
## Katalog, zorluk değişince Catalog.apply_economy() ile yeniden fiyatlanır.

const LEVELS: Array[Dictionary] = [
	{"id": "easy", "name": "Kolay", "earn": 1.5, "cost": 1.0, "resale": 1.2, "icon": "eco_1",
		"desc": "İşler, ödüller ve satışlar daha çok kazandırır. Fiyatlar normaldir."},
	{"id": "normal", "name": "Orta", "earn": 1.0, "cost": 1.0, "resale": 1.0, "icon": "eco_2",
		"desc": "Dengeli ekonomi. Oyunun asıl ayarı budur."},
	{"id": "hard", "name": "Zor", "earn": 0.65, "cost": 1.0, "resale": 0.88, "icon": "eco_3",
		"desc": "İşçilik, ödül ve satış gelirleri düşer. Fiyatlar normaldir."},
	{"id": "very_hard", "name": "Çok zor", "earn": 0.65, "cost": 1.35, "resale": 0.88, "icon": "eco_4",
		"desc": "Kazançlar Zor ile aynı. Kira, market, parça, araç ve alet fiyatları da yüksektir."}
]

static func level() -> Dictionary: return by_id(str(GameState.s.get("economy", "normal")))
static func by_id(id: String) -> Dictionary:
	for l in LEVELS: if l["id"] == id: return l
	return LEVELS[1]

static func _round(n: float) -> int:
	if n <= 0.0: return 0
	return maxi(1, int(round(n / 10.0)) * 10 if n >= 200.0 else int(round(n)))

static func earn(n: Variant) -> int: return _scale(n, float(level()["earn"]))
static func cost(n: Variant) -> int: return _scale(n, float(level()["cost"]))
static func resale(n: Variant) -> float: return float(n) / float(level()["cost"]) * float(level()["resale"])
static func earn_all(list: Array) -> Array: return list.map(func(n): return earn(n))
static func _scale(n: Variant, k: float) -> int: return int(n) if is_equal_approx(k, 1.0) else _round(float(n) * k)

## Tamir işi: parça bedeli müşteriye yansır, işçilik zorluğa göre değişir.
## Çok zorda parça zammının yarısını usta öder.
static func job_price(market: float, parts: float, l: Dictionary) -> int:
	if l["id"] == "normal": return int(market)
	return _round(parts * (1.0 + (float(l["cost"]) - 1.0) * 0.5) + maxf(0.0, market - parts) * float(l["earn"]))

## Zorluğu değiştirir; dünyadaki eski fiyatları (ilan, kira, tarifen) yeni düzeye taşır.
static func set_level(id: String) -> void:
	var s: Dictionary = GameState.s
	var old := level()
	var new := by_id(id)
	var before: Dictionary = {}
	for sv in Catalog.SERVICES: before[sv["id"]] = float(sv["marketPrice"])
	s["economy"] = new["id"]
	Catalog.apply_economy(new)
	if old["id"] == new["id"]: return
	var k: float = float(new["cost"]) / float(old["cost"])
	for sv in Catalog.SERVICES:
		var r: float = float(sv["marketPrice"]) / maxf(1.0, float(before[sv["id"]]))
		for book in [s.get("servicePrices", {}), s.get("rivalPrices", {}).get("hasan", {}), s.get("rivalPrices", {}).get("simsek", {})]:
			if book.has(sv["id"]): book[sv["id"]] = int(round(float(book[sv["id"]]) * r / 10.0)) * 10
	if not is_equal_approx(k, 1.0):
		for key in ["usedMarket", "junkDealerStock"]:
			for it in s.get(key, []): it["price"] = _round(float(it["price"]) * k)
		for b in s.get("businesses", []):
			for key in ["baseRent", "dailyRent", "buyPrice"]: if b.has(key): b[key] = _round(float(b[key]) * k)
		for a in s.get("apprentices", []):
			for key in ["dailyWage", "dailyFoodCost"]: if a.has(key): a[key] = _round(float(a[key]) * k)
		s["fuelPricePerLiter"] = int(round(44.0 * float(new["cost"])))
	GameState.state_changed.emit()
