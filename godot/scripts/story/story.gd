class_name Story
extends RefCounted
## Hikaye motoru: ana bölümler, yan hikayeler, mevsim olayları ve kalp sözleri.
## Metinler data/story.json içindedir; o dosya diyalog.md'den tools/build_story.gd ile üretilir.
## Durum GameState.s["story"] içinde durur: done {sahne: bittiği gün}, jobs, perks, hearts, final.

const FILE := "res://data/story.json"
const DOGAN := "veh_dogan_heritage"
const ROUTE := "vadi_cevre"
const VALLEY := "valley_highway"
const YARD := "industrial_zone"
const PLAQUE := Vector2(3.6, 13.2)   ## Altın Anahtar plaketinin yeri (kare)
const REMATCH_PRIZE := 4000

## Konuşan ama kasabada gezmeyen kişiler
const VOICES := {
	"me": {"name": "Sen"},
	"ali_usta": {"name": "Koç Ali Usta", "role": "Kasetteki ses"},
	"stranger": {"name": "Yabancı", "role": "Plakası çamurlu araba"},
}
const PERKS := {
	"lokma": {"name": "Dedenin lokma takımı", "desc": "Müşteri işleri %10 daha az enerji ister.", "icon": "wrench"},
	"hasan": {"name": "Usta Hasan’ın motor sırları", "desc": "Motor ve şanzıman işlerinde 3 yıldızda %15 fazladan bahşiş alırsın.", "icon": "engine"},
	"selim": {"name": "Galerici Selim’in sözü", "desc": "Bütün yedek parçalar kalıcı olarak %10 indirimli.", "icon": "coin"},
	"gece_kusu": {"name": "Gece Kuşu ayarı", "desc": "Doğan SLX’e turbo, nitro ve özel motor haritası takıldı.", "icon": "turbo"},
	"altin_anahtar": {"name": "Vadinin Altın Anahtarı", "desc": "İşletmelerin %25 daha çok kazandırır.", "icon": "trophy"},
}
const MOTOR_JOBS := ["engine_overhaul", "gearbox_repair", "tune_chip", "timing_belt", "clutch_set"]
const GRID := [
	{"id": "s_simsek", "name": "Şimşek Kemal", "modelId": "simsek_gt", "color": "#c8322a", "neon": "#ffd23a", "skill": 0.93, "power": 1.09},
	{"id": "s_emre", "name": "Yarışçı Emre", "modelId": "tuner_rx7", "color": "#22262e", "neon": "#ff4a3a", "skill": 0.88, "power": 0.96},
	{"id": "s_berk", "name": "Driftçi Berk", "modelId": "tuner_s15", "color": "#6a3ac8", "neon": "#b060ff", "skill": 0.84, "power": 0.98},
	{"id": "s_kaan", "name": "Turbo Kaan", "modelId": "tuner_civic", "color": "#f0ece4", "neon": "#ff8a2a", "skill": 0.82, "power": 1.0},
]

static var _data: Dictionary = {}
static var _main: Array = []        ## bütün ana sahneler tek sıra
static var _chapter: Dictionary = {}   ## sahne kodu -> bölüm
static var _beats: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		for kind in ["main", "side", "events"]:
			for c in _data[kind]:
				c["kind"] = kind
				for b in c["beats"]:
					_chapter[b["id"]] = c; _beats[b["id"]] = b
					if kind == "main": _main.append(b)
	return _data

static func beat(id: String) -> Dictionary: data(); return _beats.get(id, {})
static func chapter_of(b: Dictionary) -> Dictionary: data(); return _chapter.get(b.get("id", ""), {})
static func main_beats() -> Array: data(); return _main

# --- Durum --------------------------------------------------------------------
static func state() -> Dictionary:
	if not GameState.s.get("story") is Dictionary: ensure()
	return GameState.s["story"]

## Yeni kariyer ve eski kayıtlar için. Eski kayıtta yapılan iş sayısı bilinmez, seviyeden tahmin edilir.
static func ensure() -> void:
	var s: Dictionary = GameState.s
	var st: Dictionary = s["story"] if s.get("story") is Dictionary else {}
	if not st.has("jobs"): st["jobs"] = maxi(int(s.get("todayStats", {}).get("jobsCompleted", 0)), (int(s.get("level", 1)) - 1) * 4)
	for k in [["done", {}], ["perks", []], ["hearts", {}], ["final", ""], ["rematch", 0]]:
		if not st.has(k[0]): st[k[0]] = k[1].duplicate() if not k[1] is String and not k[1] is int else k[1]
	s["story"] = st

static func today() -> int: return int(GameState.s.get("totalDays", 1))
static func done(id: String) -> bool: return state()["done"].has(id)
static func has_perk(id: String) -> bool: return state()["perks"].has(id)
static func chapter_done(id: String) -> bool:
	data()
	for c in _data["main"]: if c["id"] == id: return done(c["beats"][-1]["id"])
	return false
static func finished() -> bool: return chapter_done(_data_main_last())
static func _data_main_last() -> String: return data()["main"][-1]["id"]

static func main_beat() -> Dictionary:
	for b in main_beats(): if not done(b["id"]): return b
	return {}

## Bir bölümün ya da yan hikayenin sıradaki sahnesi
static func next_of(c: Dictionary) -> Dictionary:
	for b in c["beats"]: if not done(b["id"]): return b
	return {}

static func side_open(c: Dictionary) -> bool:
	return done(c["beats"][0]["id"]) or c.get("open", []).all(func(q: Array) -> bool: return _met(q))

## Mevsim olayı yılda bir gün açıktır ve o gün bir kez oynanır.
static func event_today(c: Dictionary) -> bool:
	if str(GameState.s.get("season", "")) != c["season"] or int(GameState.s.get("day", 0)) != int(c["day"]): return false
	if int(state()["done"].get(c["beats"][0]["id"], -1)) == today(): return false
	return c.get("open", []).all(func(q: Array) -> bool: return _met(q))

## Şu an oynanabilecek ya da beklenen bütün sahneler; önce ana hikaye, sonra bugünün olayı, sonra yan hikayeler.
static func open_beats() -> Array:
	var out: Array = []
	var m := main_beat()
	if not m.is_empty(): out.append(m)
	for c in data()["events"]: if event_today(c): out.append(c["beats"][0])
	for c in _data["side"]:
		if not side_open(c): continue
		var b := next_of(c)
		if not b.is_empty(): out.append(b)
	return out

# --- Koşullar -----------------------------------------------------------------
static func _dogan_stage() -> int: return int(GameState.get_vehicle(DOGAN).get("heritageStage", 0))
static func hearts(npc: String) -> int: return int(GameState.s.get("npcFriendship", {}).get(npc, 0))
static func _tools() -> int: return Workshop.tools().filter(func(t: Dictionary) -> bool: return Workshop.owns(t["id"])).size()
static func npc_name(id: String) -> String: return str(VOICES[id]["name"]) if VOICES.has(id) else str(Catalog.NPC_MAP.get(id, {}).get("name", id))

static func _met(q: Array, b: Dictionary = {}) -> bool:
	var n: int = int(q[2])
	var flags: Dictionary = GameState.s.get("scenarioFlags", {})
	match str(q[0]):
		"jobs": return int(state()["jobs"]) >= n
		"stage": return _dogan_stage() >= n
		"tools": return _tools() >= n
		"hearts": return hearts(str(q[1])) >= n
		"league": return bool(flags.get("raced_league", false)) or StreetLeague.cups() >= 1
		"cups": return StreetLeague.cups() >= n
		"track": return bool(flags.get("raced_track", false))
		"slept": return today() > _prev_day(b)
		"dogan": return str(GameState.s.get("drivingVehicleUid", "")) == DOGAN
		"final": return str(state()["final"]) != ""
		"chapter": return chapter_done(str(q[1]))
	return true

static func _prev_day(b: Dictionary) -> int:
	var list: Array = _main if chapter_of(b).get("kind", "") == "main" else chapter_of(b).get("beats", [])
	var i: int = list.find(b)
	return int(state()["done"].get(list[i - 1]["id"], 0)) if i > 0 else 0

## Eksik koşulun oyuncuya söylenecek hali
static func _lack(q: Array) -> String:
	var n: int = int(q[2])
	match str(q[0]):
		"jobs": return Loc.f("Önce %d müşteri işi bitir (şimdi %d).", [n, int(state()["jobs"])])
		"stage": return Loc.f("Önce garajdaki Doğan SLX’i %d. aşamaya getir (şimdi %d).", [n, _dogan_stage()])
		"tools": return Loc.t("Önce dükkanındaki alet panosundan bir alet al.")
		"hearts": return Loc.f("Önce %s ile %d kalp ol (şimdi %d). Hediyeler kalp kazandırır.", [npc_name(str(q[1])), n, hearts(str(q[1]))])
		"league": return Loc.t("Önce bir lig yarışı bitir: her gece 21:00’de, yeri haritada işaretli.")
		"cups": return Loc.t("Önce sokak liginde ilk kupanı kaldır: ligi üst sırada bitir, sonra lig patronunu geç.")
		"track": return Loc.t("Önce bir pist gününe katıl.")
		"slept": return Loc.t("Bugünlük bu kadar. Evde uyu, yarın devam edersin.")
		"dogan": return Loc.t("Oraya Doğan SLX ile git.")
		"final": return Loc.t("Büyük Gece Yarışı yarım kaldı. Gece 21:00 ile 01:00 arasında Doğan SLX ile vadi yoluna dön.")
	push_error("Hikaye: tanınmayan koşul " + str(q[0]))
	return "?"

## Sahnenin eksiği; boşsa yalnızca yerine gitmek kalmıştır.
static func missing(b: Dictionary) -> String:
	for q in b.get("need", []): if not _met(q, b): return _lack(q)
	for pid in b.get("take", {}):
		var n: int = int(b["take"][pid])
		if int(GameState.s["parts"].get(pid, 0)) < n: return Loc.f("Çantanda olmalı: %s ×%d.", [Catalog.PART_MAP[pid]["name"], n])
	if float(GameState.s["energy"]) < float(b.get("energy", 0)): return Loc.f("Bu iş için %d enerji gerekli. Bir şeyler ye ya da uyu.", [int(b["energy"])])
	return ""

static func in_time(b: Dictionary) -> bool:
	if not b.has("time"): return true
	var m: float = float(GameState.s["timeMinutes"])
	return m >= float(b["time"][0]) and m < float(b["time"][1])

## Görev kutusu ve defter için: ne yapılacak, ne eksik.
static func hint(b: Dictionary) -> String:
	var lack := missing(b)
	if lack == "": return Loc.t(b["goal"])
	# Uyku, yer ve saatten önce söylenir; diğerlerinde hedef de görünsün.
	return lack if b.get("need", []).any(func(q: Array) -> bool: return str(q[0]) in ["slept", "final"] and not _met(q, b)) else Loc.t(b["goal"]) + "\n" + lack

static func _playable(b: Dictionary) -> bool: return in_time(b) and missing(b) == ""

## Bölgeye girince kendiliğinden başlayacak sahne
static func for_scene(scene: String) -> Dictionary:
	for b in open_beats():
		if not b["at"].has("npc") and str(b["at"]["scene"]) == scene and _playable(b): return b
	return {}

## Bu kişiyle konuşunca başlayacak sahne
static func for_npc(npc: String, scene: String) -> Dictionary:
	for b in open_beats():
		if str(b["at"].get("npc", "")) == npc and str(b["at"].get("scene", scene)) == scene and _playable(b): return b
	return {}

static func quests() -> Array:
	var out: Array = []
	for b in open_beats():
		var c := chapter_of(b)
		var main: bool = c["kind"] == "main"
		var id: String = b["id"] if c["kind"] != "events" else "%s_%d" % [b["id"], int(GameState.s.get("year", 1))]
		out.append({"id": "story_" + id, "title": b["title"], "hint": hint(b), "icon": "notebook" if main else (str(GameState.s["season"]) if c["kind"] == "events" else "heart"), "quiet": c["kind"] == "side"})
	return out

# --- Sahne bitti --------------------------------------------------------------
## Seçimlerin etkisi ve sahnenin ödülü verilir. Dönen liste ödül kartında gösterilir.
static func finish(b: Dictionary, picked: Array) -> Array:
	var s: Dictionary = GameState.s
	var show: Array = []
	for pid in b.get("take", {}): s["parts"][pid] = int(s["parts"].get(pid, 0)) - int(b["take"][pid])
	s["energy"] = maxf(0.0, float(s["energy"]) - float(b.get("energy", 0)))
	state()["done"][b["id"]] = today()
	var sum: Dictionary = {}   # aynı türden kazançlar toplanır
	for g in picked + b.get("gain", []):
		var key: String = "%s|%s" % [g[0], g[1]]
		sum[key] = int(sum.get(key, 0)) + int(g[2])
	for key in sum:
		var kind: String = key.get_slice("|", 0); var what: String = key.get_slice("|", 1); var n: int = sum[key]
		if n == 0: continue
		match kind:
			"money":
				n = Economy.earn(n); s["money"] = int(s["money"]) + n
				GameState.record_stat("incomeOther", n)
				show.append(["coin", Loc.f("+%d TL", [n])])
			"xp": Sim.grant_xp(n); show.append(["star", Loc.f("+%d XP", [n])])
			"rep": s["reputation"] = clampi(int(s["reputation"]) + n, 0, 100); show.append(["flag", Loc.f("+%d Ün", [n])])
			"part": s["parts"][what] = int(s["parts"].get(what, 0)) + n; show.append(["box", Loc.f("%s ×%d", [Catalog.PART_MAP[what]["name"], n])])
			"hearts":
				s["npcFriendship"][what] = clampi(hearts(what) + n, 0, 10)
				show.append(["heart" if n > 0 else "heart_off", Loc.f("%s %+d", [npc_name(what), n])])
			"perk": _give_perk(what); show.append([PERKS[what]["icon"], Loc.f("%s: %s", [PERKS[what]["name"], PERKS[what]["desc"]])])
	Sim.check_milestones()
	GameState.save_game()
	GameState.state_changed.emit()
	return show

static func _give_perk(id: String) -> void:
	if has_perk(id): return
	state()["perks"].append(id)
	if id != "gece_kusu": return
	var v := GameState.get_vehicle(DOGAN)
	if v.is_empty(): return
	for item in Catalog.TUNER_ENGINE_CATALOG:
		if not item["key"] in ["turbo", "nos", "coilover"] or v["tunerMods"].get(item["key"], false): continue
		v["tunerMods"][item["key"]] = true
		v["maxSpeed"] = float(v["maxSpeed"]) + float(item.get("speed", 0)); v["accel"] = float(v["accel"]) + float(item.get("accel", 0))
	var t := Underground.ensure_tuning(v)
	t["boostPsi"] = maxf(float(t.get("boostPsi", 8.0)), 14.0); t["ecuMap"] = maxf(float(t.get("ecuMap", 1.0)), 1.15)
	v["fuel"] = float(v["maxFuel"]); v["condition"] = 100.0

static func add_job() -> void: state()["jobs"] = int(state()["jobs"]) + 1

# --- Kalıcı kazançların oyundaki etkisi ----------------------------------------
static func job_energy() -> float: return 0.9 if has_perk("lokma") else 1.0
static func job_tip(service: String) -> float: return 0.15 if has_perk("hasan") and service in MOTOR_JOBS else 0.0
static func part_discount(base: float) -> float: return 1.0 - (1.0 - base) * 0.9 if has_perk("selim") else base
static func business_mult() -> float: return 1.25 if has_perk("altin_anahtar") else 1.0

# --- Kasabalılar --------------------------------------------------------------
## Takvim satırı hikayeye bağlıysa: story = o sahneden sonra, until = o sahneye kadar, app = işe alınınca gelmez.
static func on_schedule(ent: Dictionary) -> bool:
	if ent.has("story") and not done(ent["story"]): return false
	if ent.has("until") and done(ent["until"]): return false
	if ent.has("app") and GameState.s.get("apprentices", []).any(func(a: Dictionary) -> bool: return a["id"] == ent["app"]): return false
	return true

static func hireable() -> Array:
	return Catalog.APPRENTICE_POOL.filter(func(a: Dictionary) -> bool: return not a.has("story") or done(a["story"]))

## Eşiği yeni geçilen kalbin sözü (bir kez); yoksa {}
static func new_heart_line(npc: String) -> Dictionary:
	var seen: Array = state()["hearts"].get_or_add(npc, [])
	for l in data()["hearts"].get(npc, []):
		if hearts(npc) >= int(l["at"]) and not _has_n(seen, int(l["at"])):
			seen.append(int(l["at"])); return l
	return {}

static func _has_n(list: Array, n: int) -> bool: return list.any(func(q) -> bool: return int(q) == n)

## Sıradan konuşmada arada bir eski kalp sözleri de gelir.
static func known_heart_lines(npc: String) -> Array:
	var seen: Array = state()["hearts"].get(npc, [])
	return data()["hearts"].get(npc, []).filter(func(l: Dictionary) -> bool: return _has_n(seen, int(l["at"])))

# --- Büyük Gece Yarışı ---------------------------------------------------------
static func race_hour() -> bool:
	var m: float = float(GameState.s["timeMinutes"])
	return m >= 21 * 60.0 and m < 25 * 60.0

## Yarış yarım kaldıysa ya da ışık yanmadan çıkıldıysa vadide yeniden başlatılabilir.
static func race_waiting() -> bool: return done("c10a") and state()["final"] == ""
static func final_night() -> bool:
	return race_hour() and str(main_beat().get("id", "")) in ["c10a", "c10b"] and (done("c10a") or today() > _prev_day(beat("c10a")))
static func can_rematch() -> bool: return finished() and race_hour() and int(state()["rematch"]) != today()

static func race_setup(rematch: bool = false) -> Dictionary:
	var r: Dictionary = Underground.get_route(ROUTE)
	var path := RacePath.from_tiles(r["loop"], false)
	var spots := path.straight_spots()
	var at: float = spots[0] if not spots.is_empty() else 0.0
	var p: Vector2 = path.point_at(at) / 32.0
	return {"kind": "story", "rematch": rematch, "fog": true, "grid": ["s_simsek", StreetLeague.ME, "s_emre", "s_berk", "s_kaan"], "routeId": ROUTE, "scene": VALLEY, "routeName": "Sisli Viraj", "laps": 5, "reverse": false, "startS": at, "startX": p.x, "startY": p.y,
		"entryFee": 0, "prizeMoney": Economy.earn(REMATCH_PRIZE) if rematch else 0, "rivals": GRID.duplicate(true), "completedTonight": false}

static func race_line(setup: Dictionary) -> String: return Loc.t("Rövanş" if setup.get("rematch", false) else "Büyük Gece Yarışı")

static func settle(setup: Dictionary, result: Dictionary) -> Dictionary:
	var st := state()
	if bool(result["dnf"]): return {"money": 0, "respect": 0, "xp": 0, "note": "Yarış yarım kaldı. İstediğin gece yeniden deneyebilirsin."}
	var won: bool = int(result["place"]) == 1
	if setup.get("rematch", false):
		st["rematch"] = today()
		if won: st["final"] = "won"
		return {"money": int(setup["prizeMoney"]) if won else 0, "respect": 10 if won else 2, "xp": 90 if won else 30, "note": "Şimşek Kemal: “Yarın gece yine buradayım.”" if won else "Şimşek Kemal: “Bu gece bendeydi. Yarın yine gel.”"}
	st["final"] = "won" if won else "lost"
	return {"money": 0, "respect": 40 if won else 20, "xp": 0, "note": "Yarım kalan tur tamamlandı."}
