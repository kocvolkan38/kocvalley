class_name Trophies
extends RefCounted
## Kupalar ve dükkândaki kupa rafı. Kupa kazanılınca rafta boş göze konur; raf dolunca oyun daha büyüğünü hediye eder.
## Kayıt: trophies = [{id, kind, tier, place, day}], trophyShelf = {level, slots: [kupa id ya da -1]}

const KINDS := ["street", "track", "rally", "kart", "drag", "prodrag", "mile", "first"]
const CELL := Vector2(14, 18)
## Raf boyları: göz düzeni ve ilk gözün yeri (sanat pikseli)
const SHELVES: Array[Dictionary] = [
	{"name": "Küçük kupa rafı", "cols": 4, "rows": 1, "at": Vector2(5, 4), "step": Vector2(14, 0)},
	{"name": "Camlı vitrin", "cols": 5, "rows": 2, "at": Vector2(5, 4), "step": Vector2(14, 21)},
	{"name": "Işıklı büyük vitrin", "cols": 7, "rows": 3, "at": Vector2(5, 5), "step": Vector2(14, 22)}
]
const PLACES := ["Birincilik", "İkincilik", "Üçüncülük"]

static func list() -> Array: return GameState.s["trophies"]
static func shelf() -> Dictionary: return GameState.s["trophyShelf"]
static func level() -> int: return int(shelf()["level"])
static func capacity(lv: int = -1) -> int:
	var d: Dictionary = SHELVES[level() if lv < 0 else lv]
	return int(d["cols"]) * int(d["rows"])

static func ensure() -> void:
	var s: Dictionary = GameState.s
	if not s.get("trophies") is Array: s["trophies"] = []; s.erase("trophyShelf"); s["trophyShelf"] = {"level": 0, "slots": [-1, -1, -1, -1]}; _from_old_save()
	if not s.get("trophyShelf") is Dictionary: s["trophyShelf"] = {"level": 0, "slots": [-1, -1, -1, -1]}
	var sh: Dictionary = s["trophyShelf"]
	sh["level"] = clampi(int(sh.get("level", 0)), 0, SHELVES.size() - 1)
	var slots: Array = sh.get("slots", []).map(func(v: Variant) -> int: return int(v))
	slots.resize(capacity(int(sh["level"])))
	for i in range(slots.size()): if slots[i] == null or find(int(slots[i])).is_empty(): slots[i] = -1
	sh["slots"] = slots

## Raf gelmeden önce kazanılmış kupalar.
static func _from_old_save() -> void:
	for t in range(StreetLeague.cups()): award("street", t, 1, true)
	for t in range(TrackDay.CUPS.size()): if TrackDay.wins(t) > 0: award("track", t, 1, true)
	for id in MotorLeague.IDS: for t in range(3): if int(MotorLeague.state(id)["titles"][t]) > 0: award(id, t, 1, true)

static func find(id: int) -> Dictionary:
	for t in list(): if int(t["id"]) == id: return t
	return {}

static func count(kind: String) -> int: return list().filter(func(t: Dictionary) -> bool: return t["kind"] == kind).size()

## Yeni kupa. Döner: {trophy, shelf: yeni rafın adı ya da ""}
static func award(kind: String, tier: int, place: int, quiet: bool = false) -> Dictionary:
	var id: int = 1
	for t in list(): id = maxi(id, int(t["id"]) + 1)
	var tr := {"id": id, "kind": kind, "tier": clampi(tier, 0, 2), "place": clampi(place, 1, 3), "day": int(GameState.s.get("totalDays", 1))}
	list().append(tr)
	var got: String = ""
	var slots: Array = shelf()["slots"]
	if not -1 in slots and level() < SHELVES.size() - 1:
		_grow(); slots = shelf()["slots"]
		got = SHELVES[level()]["name"]
	var free: int = slots.find(-1)
	if free >= 0: slots[free] = id
	if not quiet:
		GameState.notify(Loc.f("Yeni kupa: %s", [title(tr)]), "good")
		if got != "": GameState.notify(Loc.f("Rafın doldu! Dükkanına hediye geldi: %s", [Loc.t(got)]), "good")
		elif free < 0: GameState.notify("Vitrin doldu; kupa dolabın alt gözüne kondu.", "info")
	return {"trophy": tr, "shelf": got}

## Raf büyürken kupalar aynı sırayla yeni gözlere geçer.
static func _grow() -> void:
	var old: Array = shelf()["slots"]
	var lv: int = level() + 1
	var slots: Array = []
	slots.resize(capacity(lv)); slots.fill(-1)
	for i in range(old.size()): slots[i] = old[i]
	GameState.s["trophyShelf"] = {"level": lv, "slots": slots}

## Kupayı bir göze koyar; göz doluysa yer değiştirirler. slot < 0: alt göze (depoya) kaldırır.
static func put(id: int, slot: int) -> void:
	var slots: Array = shelf()["slots"]
	var from: int = slots.find(id)
	if slot < 0:
		if from >= 0: slots[from] = -1
	elif slot < slots.size():
		var other: int = slots[slot]
		slots[slot] = id
		if from >= 0 and from != slot: slots[from] = other
	GameState.save_game(); GameState.state_changed.emit()

static func stored() -> Array: return list().filter(func(t: Dictionary) -> bool: return not int(t["id"]) in shelf()["slots"])

static func series_name(tr: Dictionary) -> String:
	var t: int = int(tr["tier"])
	match str(tr["kind"]):
		"street": return Loc.t(StreetLeague.LEAGUES[t]["name"])
		"track": return Loc.t(TrackDay.CUPS[t]["name"])
		"mile": return Loc.t("Çöl Mili")
		"first": return Loc.t("İlk zafer")
	return Loc.f("%s, %s", [Loc.t(MotorLeague.SERIES[tr["kind"]]["name"]), Loc.t(MotorLeague.CLASSES[t])])

static func title(tr: Dictionary) -> String:
	return series_name(tr) if tr["kind"] == "first" else Loc.f("%s, %s", [series_name(tr), Loc.t(PLACES[int(tr["place"]) - 1])])

static func date(tr: Dictionary) -> String:
	var d: int = maxi(0, int(tr["day"]) - 1)
	var n: int = 14
	return Loc.f("%s %d, Yıl %d", [Loc.t(Catalog.SEASON_INFO[["spring", "summer", "autumn", "winter"][(d / n) % 4]]["name"]), d % n + 1, d / (n * 4) + 1])

## Yarış sonucundan kupa çıkarır (Underground.settle_race çağırır).
static func from_race(setup: Dictionary, result: Dictionary, rep: Dictionary) -> Array:
	var out: Array = []
	var won: bool = int(result["place"]) == 1 and not bool(result["dnf"]) and result["rows"].size() > 1
	if won and count("first") == 0 and str(setup.get("kind", "")) != "practice": out.append(award("first", 0, 1))
	var lg: Dictionary = rep["league"]
	match str(lg.get("event", "")):
		"champion", "promoted": out.append(award("street", int(lg["tier"]), 1))
		"title_kept": out.append(award("street", int(lg["tier"]), 1))
		"final_lost": if int(StreetLeague.state().get("finalTries", 1)) == 1: out.append(award("street", int(lg["tier"]), 2))
		"season_over": if int(lg["place"]) in [2, 3]: out.append(award("street", int(lg["tier"]), int(lg["place"])))
	var tr: Dictionary = rep["track"]
	if str(tr.get("event", "")) == "day_over" and int(tr["rank"]) <= 3: out.append(award("track", int(tr["tier"]), int(tr["rank"])))
	var m: Dictionary = rep["motor"]
	if str(m.get("event", "")) == "season" and int(m["rank"]) <= 3: out.append(award(str(m["series"]), int(m["tier"]), int(m["rank"])))
	var mile: Dictionary = rep.get("mile", {})
	if int(mile.get("rank", 9)) <= 3: out.append(award("mile", 2, int(mile["rank"])))
	return out

# --- Çizim -------------------------------------------------------------------
static func region(tr: Dictionary) -> Rect2:
	return Rect2(Vector2(int(tr["tier"]) * 3 + int(tr["place"]) - 1, KINDS.find(str(tr["kind"]))) * CELL, CELL)

static func icon(tr: Dictionary) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = Catalog.get_sprite("trophies"); t.region = region(tr)
	return t

static func slot_rect(i: int, lv: int = -1) -> Rect2:
	var d: Dictionary = SHELVES[level() if lv < 0 else lv]
	return Rect2(d["at"] + Vector2(i % int(d["cols"]), i / int(d["cols"])) * d["step"], CELL)

## Raftaki kupaları basar; at rafın sol üst köşesi, k ölçek.
static func draw(ci: CanvasItem, at: Vector2, k: float, mod: Color = Color.WHITE, skip: int = -1) -> void:
	var tex: Texture2D = Catalog.get_sprite("trophies")
	var slots: Array = shelf()["slots"]
	for i in range(slots.size()):
		if int(slots[i]) < 0 or int(slots[i]) == skip: continue
		var r := slot_rect(i)
		ci.draw_texture_rect_region(tex, Rect2(at + r.position * k, r.size * k), region(find(int(slots[i]))), mod)
