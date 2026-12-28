class_name Difficulty
extends RefCounted
## Tamir görevleri ve yarış türleri için seviye ölçekli + uyarlanabilir zorluk yöneticisi,
## ayrıca CPU yarışçı rastgele kaza sıklığı ayarları.

const REPAIR_TIERS := ["Kolay", "Normal", "Zor", "Usta"]
const RACE_TIERS := ["Kolay", "Normal", "Zor", "Efsane"]
const CRASH_FREQS := [
	["off", "Kapalı"],
	["rare", "Nadir"],
	["normal", "Orta"],
	["often", "Sık"]
]
const RACE_CATS := [
	["street", "Sokak Yarışı"],
	["track", "Pist Yarışı"],
	["rally", "Rallikros"],
	["kart", "Karting"],
	["drag", "Drag Yarışı"]
]
const RACE_CAT_NAMES := {
	"street": "Sokak Yarışı",
	"track": "Pist Yarışı",
	"rally": "Rallikros",
	"kart": "Karting",
	"drag": "Drag Yarışı"
}

const STREAK_TRIGGER: int = 3

static func ensure() -> void:
	if GameState.s.is_empty(): return
	if not GameState.s.has("repairDifficulty"):
		GameState.s["repairDifficulty"] = 1
	if not GameState.s.has("repairStreak") or typeof(GameState.s["repairStreak"]) != TYPE_DICTIONARY:
		GameState.s["repairStreak"] = {"hard": 0, "easy": 0}
	if not GameState.s.has("raceDifficulty") or typeof(GameState.s["raceDifficulty"]) != TYPE_DICTIONARY:
		GameState.s["raceDifficulty"] = {}
	var rd: Dictionary = GameState.s["raceDifficulty"]
	for q in RACE_CATS:
		if not rd.has(q[0]): rd[q[0]] = 1
	if not GameState.s.has("raceStreaks") or typeof(GameState.s["raceStreaks"]) != TYPE_DICTIONARY:
		GameState.s["raceStreaks"] = {}
	var rs: Dictionary = GameState.s["raceStreaks"]
	for q in RACE_CATS:
		if not rs.has(q[0]) or typeof(rs[q[0]]) != TYPE_DICTIONARY:
			rs[q[0]] = {"hard": 0, "easy": 0}
	if not GameState.s.has("cpuCrashFreq"):
		GameState.s["cpuCrashFreq"] = "rare"

# --- Tamir Zorluğu -----------------------------------------------------------
static func repair_tier() -> int:
	ensure()
	return clampi(int(GameState.s.get("repairDifficulty", 1)), 0, 3)

static func set_repair_tier(t: int) -> void:
	ensure()
	GameState.s["repairDifficulty"] = clampi(t, 0, 3)
	GameState.s["repairStreak"] = {"hard": 0, "easy": 0}
	GameState.save_game()

## Seviye + seçili tamir zorluğuna göre birleşik katsayı (~0.35 çok kolay .. 1.0 orta .. 1.85 çok zor).
static func repair_factor() -> float:
	ensure()
	var lvl: int = maxi(1, int(GameState.s.get("level", 1)))
	var lvl_bonus: float = clampf(float(lvl - 1) * 0.085, 0.0, 0.85)
	var tier_off: float = [-0.35, 0.0, 0.32, 0.65][repair_tier()]
	return clampf(0.55 + lvl_bonus + tier_off, 0.35, 1.95)

## Tamir görevi bitince seriyi günceller; öneri doğarsa {kind, dir, title, text} döner.
static func record_repair(score: float) -> Dictionary:
	ensure()
	var st: Dictionary = GameState.s["repairStreak"]
	var tier: int = repair_tier()
	if score < 0.52:
		st["hard"] = int(st.get("hard", 0)) + 1
		st["easy"] = 0
	elif score >= 0.86:
		st["easy"] = int(st.get("easy", 0)) + 1
		st["hard"] = 0
	else:
		st["hard"] = 0
		st["easy"] = 0
	if int(st["hard"]) >= STREAK_TRIGGER and tier > 0:
		st["hard"] = 0
		return {
			"kind": "repair", "cat": "repair", "dir": -1,
			"title": "Tamir Zorluğu Önerisi",
			"text": Loc.f("Son tamir görevlerinde üst üste zorlandın. Tamir zorluğunu '%s' seviyesine düşürmek ister misin?", [REPAIR_TIERS[tier - 1]])
		}
	if int(st["easy"]) >= STREAK_TRIGGER and tier < 3:
		st["easy"] = 0
		return {
			"kind": "repair", "cat": "repair", "dir": 1,
			"title": "Tamir Zorluğu Önerisi",
			"text": Loc.f("Tamir görevlerini üst üste çok rahat geçtin! Tamir zorluğunu '%s' seviyesine artırmak ister misin?", [REPAIR_TIERS[tier + 1]])
		}
	return {}

# --- Yarış Zorluğu & CPU Kazaları -------------------------------------------
static func race_category(setup: Dictionary) -> String:
	var mode: String = str(setup.get("mode", "race"))
	if mode == "drag": return "drag"
	var rid: String = str(setup.get("routeId", ""))
	if rid.begins_with("kart"): return "kart"
	if rid.begins_with("rally"): return "rally"
	var kind: String = str(setup.get("kind", ""))
	if kind == "track" or str(setup.get("scene", "")) == TrackDay.SCENE:
		return "track"
	return "street"

static func race_cat_name(cat: String) -> String:
	return str(RACE_CAT_NAMES.get(cat, "Sokak Yarışı"))

static func race_tier(cat: String) -> int:
	ensure()
	return clampi(int(GameState.s["raceDifficulty"].get(cat, 1)), 0, 3)

static func set_race_tier(cat: String, t: int) -> void:
	ensure()
	GameState.s["raceDifficulty"][cat] = clampi(t, 0, 3)
	GameState.s["raceStreaks"][cat] = {"hard": 0, "easy": 0}
	GameState.save_game()

## Yarış başlangıcını daha dengeli yapan kategori bazlı hız katsayısı.
static func race_speed_mult(cat: String) -> float:
	return [0.85, 0.93, 1.02, 1.10][race_tier(cat)]

static func crash_freq() -> String:
	ensure()
	var f: String = str(GameState.s.get("cpuCrashFreq", "rare"))
	return f if f in ["off", "rare", "normal", "often"] else "rare"

static func set_crash_freq(f: String) -> void:
	ensure()
	GameState.s["cpuCrashFreq"] = f if f in ["off", "rare", "normal", "often"] else "rare"
	GameState.save_game()

## Bir yarışta en az bir CPU yarışçısının virajda kayıp kaza yapma olasılığı (her yarışta olmaz).
static func crash_chance() -> float:
	match crash_freq():
		"off": return 0.0
		"rare": return 0.28
		"normal": return 0.52
		"often": return 0.80
	return 0.28

static func max_crashes_per_race() -> int:
	return 2 if crash_freq() == "often" else 1

## Yarış bitince ilgili türün serisini günceller; öneri doğarsa {kind, cat, dir, title, text} döner.
static func record_race(setup: Dictionary, result: Dictionary) -> Dictionary:
	ensure()
	var kind: String = str(setup.get("kind", ""))
	if kind == "practice" or str(setup.get("mode", "race")) == "drift":
		return {}
	var cat: String = race_category(setup)
	var st: Dictionary = GameState.s["raceStreaks"][cat]
	var tier: int = race_tier(cat)
	var place: int = int(result.get("place", 99))
	var dnf: bool = bool(result.get("dnf", false))
	var rows: Array = result.get("rows", [])
	var duel: bool = rows.size() <= 2
	var lost: bool = dnf or (place > 1 if duel else place > 2)
	var easy_win: bool = (not dnf) and place == 1
	if easy_win and rows.size() >= 2:
		var t0: float = float(rows[0].get("time", 0.0))
		var t1: float = float(rows[1].get("time", 0.0))
		# İkinciyle arada belirgin fark varsa ya da 1. olduysa rahat galibiyet say
		if t1 > 0.0 and t0 > 0.0 and (t1 - t0) < 0.65 and not duel:
			easy_win = false
	if lost:
		st["hard"] = int(st.get("hard", 0)) + 1
		st["easy"] = 0
	elif easy_win:
		st["easy"] = int(st.get("easy", 0)) + 1
		st["hard"] = 0
	else:
		st["hard"] = 0
		st["easy"] = 0
	var cname: String = race_cat_name(cat)
	if int(st["hard"]) >= STREAK_TRIGGER and tier > 0:
		st["hard"] = 0
		return {
			"kind": "race", "cat": cat, "dir": -1,
			"title": Loc.f("%s Zorluğu Önerisi", [cname]),
			"text": Loc.f("Üst üste %s yarışlarında zorlandın. %s zorluğunu '%s' seviyesine düşürmek ister misin?", [cname, cname, RACE_TIERS[tier - 1]])
		}
	if int(st["easy"]) >= STREAK_TRIGGER and tier < 3:
		st["easy"] = 0
		return {
			"kind": "race", "cat": cat, "dir": 1,
			"title": Loc.f("%s Zorluğu Önerisi", [cname]),
			"text": Loc.f("Üst üste %s yarışlarını çok rahat kazandın! %s zorluğunu '%s' seviyesine artırmak ister misin?", [cname, cname, RACE_TIERS[tier + 1]])
		}
	return {}
