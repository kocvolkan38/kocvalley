class_name ShopHours
extends RefCounted
## Dükkanların kapanış saati. Evin, kendi dükkanın ve benzinlik gece de açıktır.

const CLOSE := 1260.0        ## 21:00
const ALWAYS := ["home_interior", "home_garage", "repair_shop", "gas_station_shop"]
const OUTDOOR := ["used_car_market", "apprentice_board", "tea_house"]   ## Açık havada kapanan işler

static func is_late() -> bool: return float(GameState.s["timeMinutes"]) >= CLOSE

static func is_open(scene: String) -> bool:
	if not is_late() or scene in ALWAYS or bool(Catalog.get_scene(scene).get("isExterior", false)): return true
	for b in Story.open_beats():   # o gece içeride geçecek bir hikaye varsa kapı açıktır
		if str(b["at"].get("scene", "")) == scene and Story.in_time(b): return true
	return false

static func action_open(action: String) -> bool: return not is_late() or action not in OUTDOOR
static func text() -> String: return "Kapalı. Sabah 07:00’de açılır."
