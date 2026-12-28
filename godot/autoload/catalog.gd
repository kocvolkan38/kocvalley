extends Node
## 1:1 Data Loader for KocValley — loads exact exported catalog.json & scenes.json from the web prototype.

const TILE: int = 32

var DAYS_PER_SEASON: int = 14
var festival: bool = false     ## Çöl şenliği kuruluysa "fest" işaretli eşyalar da yolu kapatır
var START_DAY_MINUTE: int = 420
var PASSOUT_MINUTE: int = 1560
var SHOP_DAILY_RENT: int = 320
var SHOP_DAILY_UTILITIES: int = 110

var SEASON_INFO: Dictionary = {}
var PARTS: Array = []
var PART_MAP: Dictionary = {}
var SERVICES: Array = []
var SERVICE_MAP: Dictionary = {}
var FURNITURE: Array = []
var FURNITURE_MAP: Dictionary = {}
var HOME_ITEMS: Array = []
var HOME_ITEM_MAP: Dictionary = {}
var FOODS: Array = []
var FOOD_MAP: Dictionary = {}
var APPRENTICE_POOL: Array = []
var CAR_MODELS: Array = []
var CAR_MODEL_MAP: Dictionary = {}
var CAR_CATEGORY_LABELS: Dictionary = {}
var TUNER_PAINT_CATALOG: Array = []
var TUNER_BODY_CATALOG: Array = []
var TUNER_NEON_CATALOG: Array = []
var TUNER_ENGINE_CATALOG: Array = []
var CLOTHES_CATALOG: Array = []
var SHOES_CATALOG: Array = []
var BARBER_HAIR_STYLES: Array = []
var BARBER_HAIR_COLORS: Array = []
var BARBER_BEARD_STYLES: Array = []
var BUSINESS_TYPE_INFO: Dictionary = {}
var GIFT_CATALOG: Array = []
var HERITAGE_STAGES: Array = []
var NPCS: Array = []
var NPC_MAP: Dictionary = {}
var RACE_ROUTES: Array = []

var SCENES: Dictionary = {}
var WORLD_MAP_NODES: Array = []

const SEASON_ORDER: Array[String] = ["spring", "summer", "autumn", "winter"]

var _tex_cache: Dictionary = {}

func _ready() -> void:
	UpdateChecker.apply_saved_patch()
	reload_all()

func reload_all() -> void:
	_tex_cache.clear()
	PART_MAP.clear(); SERVICE_MAP.clear(); FURNITURE_MAP.clear(); HOME_ITEM_MAP.clear()
	FOOD_MAP.clear(); CAR_MODEL_MAP.clear(); NPC_MAP.clear()
	_load_catalog_json()
	_load_scenes_json()

func _load_catalog_json() -> void:
	var f := FileAccess.open("res://data/catalog.json", FileAccess.READ)
	if not f:
		push_error("Missing res://data/catalog.json")
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()

	DAYS_PER_SEASON = int(data.get("DAYS_PER_SEASON", 14))
	START_DAY_MINUTE = int(data.get("START_DAY_MINUTE", 420))
	PASSOUT_MINUTE = int(data.get("PASSOUT_MINUTE", 1560))
	SHOP_DAILY_RENT = int(data.get("SHOP_DAILY_RENT", 320))
	SHOP_DAILY_UTILITIES = int(data.get("SHOP_DAILY_UTILITIES", 110))

	SEASON_INFO = data.get("SEASON_INFO", {})
	PARTS = data.get("PARTS", [])
	for p in PARTS: PART_MAP[p["id"]] = p

	SERVICES = data.get("SERVICES", [])
	for s in SERVICES: SERVICE_MAP[s["id"]] = s

	FURNITURE = data.get("FURNITURE", [])
	for fu in FURNITURE: FURNITURE_MAP[fu["id"]] = fu

	HOME_ITEMS = data.get("HOME_ITEMS", [])
	for hi in HOME_ITEMS: HOME_ITEM_MAP[hi["id"]] = hi

	FOODS = data.get("FOODS", [])
	for fo in FOODS: FOOD_MAP[fo["id"]] = fo

	APPRENTICE_POOL = data.get("APPRENTICE_POOL", [])
	CAR_MODELS = data.get("CAR_MODELS", [])
	for cm in CAR_MODELS: CAR_MODEL_MAP[cm["id"]] = cm

	CAR_CATEGORY_LABELS = data.get("CAR_CATEGORY_LABELS", {})
	TUNER_PAINT_CATALOG = data.get("TUNER_PAINT_CATALOG", [])
	TUNER_BODY_CATALOG = data.get("TUNER_BODY_CATALOG", [])
	TUNER_NEON_CATALOG = data.get("TUNER_NEON_CATALOG", [])
	TUNER_ENGINE_CATALOG = data.get("TUNER_ENGINE_CATALOG", [])
	CLOTHES_CATALOG = data.get("CLOTHES_CATALOG", [])
	SHOES_CATALOG = data.get("SHOES_CATALOG", [])
	BARBER_HAIR_STYLES = data.get("BARBER_HAIR_STYLES", [])
	BARBER_HAIR_COLORS = data.get("BARBER_HAIR_COLORS", [])
	BARBER_BEARD_STYLES = data.get("BARBER_BEARD_STYLES", [])
	BUSINESS_TYPE_INFO = data.get("BUSINESS_TYPE_INFO", {})
	GIFT_CATALOG = data.get("GIFT_CATALOG", [])
	HERITAGE_STAGES = data.get("HERITAGE_STAGES", [])
	NPCS = data.get("NPCS", [])
	for n in NPCS: NPC_MAP[n["id"]] = n
	RACE_ROUTES = data.get("RACE_ROUTES", [])

## Katalogdaki asıl fiyatlar burada saklanır, zorluk değişince her kalem bunlardan yeniden hesaplanır.
var _raw_prices: Array = []

func apply_economy(lv: Dictionary) -> void:
	if _raw_prices.is_empty(): _collect_prices()
	for r in _raw_prices:
		var k: float = float(lv[r[3]])
		r[0][r[1]] = int(r[2]) if is_equal_approx(k, 1.0) else Economy._round(float(r[2]) * k)
	SHOP_DAILY_RENT = int(round(_raw_rent.x * float(lv["cost"]))); SHOP_DAILY_UTILITIES = int(round(_raw_rent.y * float(lv["cost"])))
	for sv in SERVICES:
		var parts: float = 0.0
		for pid in sv["parts"]: parts += float(PART_MAP[pid]["rawPrice"]) * float(sv["parts"][pid])
		sv["marketPrice"] = Economy.job_price(float(sv["rawPrice"]), parts, lv)

var _raw_rent: Vector2 = Vector2.ZERO
func _collect_prices() -> void:
	_raw_rent = Vector2(SHOP_DAILY_RENT, SHOP_DAILY_UTILITIES)
	for sv in SERVICES: sv["rawPrice"] = sv["marketPrice"]
	for p in PARTS: p["rawPrice"] = p["basePrice"]
	for list in [PARTS, FURNITURE, HOME_ITEMS, FOODS, TUNER_PAINT_CATALOG, TUNER_BODY_CATALOG, TUNER_NEON_CATALOG, TUNER_ENGINE_CATALOG, CLOTHES_CATALOG, SHOES_CATALOG, BARBER_HAIR_STYLES, BARBER_BEARD_STYLES, APPRENTICE_POOL, CAR_MODELS, BUSINESS_TYPE_INFO.values()]:
		for it in list:
			for key in ["price", "basePrice", "newPrice", "baseUsedPrice", "setupCost", "dailyWage", "dailyFoodCost", "hireFee"]:
				if it.has(key): _raw_prices.append([it, key, it[key], "cost"])
	for b in BUSINESS_TYPE_INFO.values(): _raw_prices.append([b, "baseRevenue", b["baseRevenue"], "earn"])

func _load_scenes_json() -> void:
	var f := FileAccess.open("res://data/scenes.json", FileAccess.READ)
	if not f:
		push_error("Missing res://data/scenes.json")
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	SCENES = data.get("scenes", {})
	WORLD_MAP_NODES = data.get("worldMapNodes", [])

## Uyanınca durulan yer: yatağın yanı
func wake_spot() -> Vector2:
	var q: Dictionary = SCENES["home_interior"].get("wakeSpot", {"x": 7, "y": 6})
	return Vector2(float(q["x"]), float(q["y"])) * TILE

func get_scene(scene_id: String) -> Dictionary:
	return SCENES.get(scene_id, SCENES.get("home_yard", {}))

func is_point_solid(scene: Dictionary, px: float, py: float, radius: float = 9.0) -> bool:
	var w: int = int(scene.get("width", 1))
	var h: int = int(scene.get("height", 1))
	var solid_grid: Array = scene.get("solid", [])
	var solid_rects: Array = scene.get("solidRects", [])
	var offsets := [
		Vector2(-radius, -radius),
		Vector2(radius, -radius),
		Vector2(-radius, radius),
		Vector2(radius, radius)
	]
	for off in offsets:
		var cx: float = px + off.x
		var cy: float = py + off.y
		var tx: int = int(floor(cx / float(TILE)))
		var ty: int = int(floor(cy / float(TILE)))
		if tx < 0 or ty < 0 or tx >= w or ty >= h:
			return true
		if ty < solid_grid.size() and tx < solid_grid[ty].size() and bool(solid_grid[ty][tx]):
			return true
		for r in solid_rects:
			if r.has("fest") and not festival: continue
			if r.has("story") and not Story.has_perk(str(r["story"])): continue
			var rx: float = float(r["x"])
			var ry: float = float(r["y"])
			var rw: float = float(r["w"])
			var rh: float = float(r["h"])
			if cx >= rx and cx <= rx + rw and cy >= ry and cy <= ry + rh:
				return true
	return false

func get_sprite(sprite_name: String) -> Texture2D:
	if sprite_name == "":
		return null
	if _tex_cache.has(sprite_name):
		return _tex_cache[sprite_name]
	var path := "res://assets/sprites/%s.png" % sprite_name
	if ResourceLoader.exists(path):
		var tex: Texture2D = SignPainter.localize(sprite_name, load(path))
		_tex_cache[sprite_name] = tex
		return tex
	return null

## Dil değişince üzerinde yazı olan görseller yeniden basılır.
func clear_localized_sprites() -> void:
	SignPainter.clear()
	_tex_cache.clear()

func xp_for_next_level(lvl: int) -> int:
	return int(floor(110.0 * pow(float(lvl), 1.45)))

func get_district_name(scene_id: String) -> String:
	var sc: Dictionary = SCENES.get(scene_id, {})
	return str(sc.get("name", scene_id))

func drivetrain_of(v: Dictionary) -> String:
	if v.is_empty(): return "RWD"
	var m: Dictionary = CAR_MODEL_MAP.get(str(v.get("modelId", "")), {})
	var dt: String = str(m.get("drivetrain", ""))
	if dt in ["AWD", "FWD", "RWD"]: return dt
	var cat: String = str(v.get("category", "sedan"))
	if cat == "suv": return "AWD"
	if cat in ["economy", "sedan"]: return "FWD"
	return "RWD"
