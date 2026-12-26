class_name Workshop
extends RefCounted
## Dükkanın alet düzeni: hangi iş hangi alet ya da makineyi ister.
##  - Aletler catalog.json FURNITURE içinde "kind": "tool" olanlardır; satın alma, kargo ve yerleştirme öbür eşyalarla aynıdır.
##  - İşin istediği aletler SERVICES içindeki "tools" listesindedir; liste yoksa iş elde yapılır.
##  - Seviyesi yeten ama aleti eksik işin müşterisi sıraya girmez, geri döner. Cezası yoktur; kaçan iş alete yazılır.

const TURN_AWAY_CHANCE: float = 0.16

static func tools() -> Array:
	return Catalog.FURNITURE.filter(func(f: Dictionary) -> bool: return is_machine(f))

static func is_machine(f: Dictionary) -> bool:
	return str(f.get("kind", "")) == "tool"

static func owns(tool_id: String) -> bool:
	return GameState.s.get("ownedFurniture", []).has(tool_id)

static func missing(sv: Dictionary) -> Array:
	return sv.get("tools", []).filter(func(t: String) -> bool: return not owns(t))

static func level_ok(sv: Dictionary) -> bool:
	return int(sv["minLevel"]) <= int(GameState.s["level"])

static func can_offer(sv: Dictionary) -> bool:
	return level_ok(sv) and missing(sv).is_empty()

## Yapılabilen işler.
static func open_jobs() -> Array:
	return Catalog.SERVICES.filter(func(sv: Dictionary) -> bool: return can_offer(sv))

## Ustalığın yettiği ama aletin olmadığı işler.
static func locked_jobs() -> Array:
	return Catalog.SERVICES.filter(func(sv: Dictionary) -> bool: return level_ok(sv) and not missing(sv).is_empty())

## Bu aletin kullanıldığı işler.
static func jobs_of(tool_id: String) -> Array:
	return Catalog.SERVICES.filter(func(sv: Dictionary) -> bool: return sv.get("tools", []).has(tool_id))

static func names(ids: Array) -> String:
	return ", ".join(ids.map(func(t: String) -> String: return Loc.t(Catalog.FURNITURE_MAP[t]["name"])))

static func job_names(jobs: Array) -> String:
	return ", ".join(jobs.map(func(sv: Dictionary) -> String: return Loc.t(sv["name"])))

## Aleti olmayan bir işin müşterisi geri döner. Döndüyse true.
static func maybe_turn_away(customer: String) -> bool:
	var locked := locked_jobs()
	if locked.is_empty() or randf() >= TURN_AWAY_CHANCE: return false
	var sv: Dictionary = locked[randi() % locked.size()]
	var tool_id: String = missing(sv)[0]
	var log: Dictionary = GameState.s.get_or_add("missedJobs", {})
	var row: Dictionary = log.get_or_add(tool_id, {"count": 0, "value": 0})
	row["count"] = int(row["count"]) + 1
	row["value"] = int(row["value"]) + int(sv["marketPrice"])
	GameState.notify(Loc.f("%s geri döndü: %s için şu alet gerekiyor: %s.", [customer, sv["name"], Catalog.FURNITURE_MAP[tool_id]["name"]]), "info")
	GameState.state_changed.emit()
	return true

static func missed(tool_id: String) -> Dictionary:
	return GameState.s.get("missedJobs", {}).get(tool_id, {"count": 0, "value": 0})

## Alet kurulunca çağrılır: defteri kapatır, şimdi yapılabilen yeni işleri söyler.
static func on_installed(tool_id: String) -> void:
	if not is_machine(Catalog.FURNITURE_MAP.get(tool_id, {})): return
	GameState.s.get("missedJobs", {}).erase(tool_id)
	var fresh: Array = jobs_of(tool_id).filter(func(sv: Dictionary) -> bool: return can_offer(sv))
	if not fresh.is_empty(): GameState.notify(Loc.f("Artık yapabildiğin işler: %s", [job_names(fresh)]), "good")
