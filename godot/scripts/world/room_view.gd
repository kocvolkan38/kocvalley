class_name RoomView
extends RefCounted
## İç mekanlar: eşyalar scenes.json "props" listesinden gelir, burada yerleşir, çizilir ve katı alanları hesaplanır.
##  sprite,x,y : görsel ve sol üst köşe (karo)          id,label : [B] ile taşınabilen eşya
##  wall : duvarda asılı      flat : yerde yatan (halı, lift)      on : başka eşyanın üstünde duran
##  solid : katı alanın derinliği (px)      night : gece "_night" görseli      if / not : "home:x", "shop:x", "shelf:1-3" şartı
##  host : üstünde durduğu eşya (o taşınınca birlikte gider)      key : sabit ama etkileşim yerinin izlediği eşya
##  car : v_* görseli; "heritage" dededen kalan Doğan, "job" sıradaki müşteri aracı

const T := 32.0
const PAD := 32.0                      ## oda görselinin duvar dışına taşan payı
const CAR := Vector2(160, 72)
const DOOR_FREE := 1.6                 ## kapı önünde boş kalacak derinlik (karo)
const NEON := "tuner_neon_interior"
## Işık veren eşyalar: merkez (görselin oranı), yarıçap (px), renk
const GLOW := {
	"i_nightstand": [0.45, 0.25, 74, 58, "#ffc46a", 0.34], "i_floorlamp": [0.48, 0.18, 88, 70, "#ffc46a", 0.36],
	"i_soba": [0.5, 0.66, 70, 46, "#ff7a30", 0.34], "i_bigtv": [0.5, 0.35, 92, 60, "#5aa6e0", 0.26],
	"i_tv": [0.42, 0.42, 54, 40, "#8fc8d0", 0.24], "i_aquarium": [0.5, 0.4, 84, 56, "#48b8e8", 0.32],
	"i_cooler": [0.5, 0.5, 70, 74, "#bfe8ff", 0.22], "i_neoncorner": [0.5, 0.4, 96, 74, "#ff42e2", 0.34],
	"i_djbooth": [0.5, 0.6, 120, 62, "#ff42e2", 0.30], "i_neontubes": [0.5, 0.45, 80, 78, "#8a6aff", 0.32],
	"i_subs": [0.5, 0.4, 78, 60, "#5df4ff", 0.24], "i_oven": [0.5, 0.65, 44, 30, "#ff9a3c", 0.22],
	"i_dynopc": [0.5, 0.3, 58, 44, "#5df4ff", 0.24], "i_doner": [0.25, 0.4, 52, 56, "#ff8a3c", 0.30], "i_benmari": [0.42, 0.35, 110, 44, "#ffc46a", 0.24],
	"i_w_tvs": [0.45, 0.4, 96, 50, "#7ab4e8", 0.24], "i_w_vinyl": [0.5, 0.5, 84, 40, "#ff42e2", 0.30]
}

var scene: Dictionary = {}
var sid: String = ""
var items: Array[Dictionary] = []
var _walk_key: String = ""             ## yol denetimi yalnızca yerleşim değişince yapılır
var _walk_ok: bool = true

static func is_room(def: Dictionary) -> bool: return def.has("room")

func load_scene(def: Dictionary) -> void:
	scene = def; sid = str(def.get("id", "")); items.clear()
	if is_room(def): refresh()

# --- Eşya listesi ------------------------------------------------------------
func _has(cond: String) -> bool:
	var p := cond.split(":")
	if p[0] == "home": return GameState.s.get("ownedHomeItems", []).has(p[1])
	if p[0] == "shelf": return Trophies.level() + 1 == int(p[1])
	if p[0] == "motor": return MotorLeague.titles(p[1]) > 0 if p[1] != "any" else MotorLeague.IDS.any(func(id: String) -> bool: return MotorLeague.titles(id) > 0)
	if p[0] == "track": return TrackDay.trophies() >= int(p[1])
	for f in GameState.get_shop_bonuses()["activeFurniture"]:
		if str(f["id"]) == p[1]: return true
	return false

func _shown(pr: Dictionary) -> bool:
	for c in pr.get("if", []):
		if not _has(str(c)): return false
	for c in pr.get("not", []):
		if _has(str(c)): return false
	return true

## Sahiplik, yerleşim ya da sıradaki iş değişince çağrılır.
func refresh() -> void:
	if not is_room(scene): return
	items.clear()
	for pr in scene.get("props", []):
		if not _shown(pr): continue
		var it: Dictionary = pr.duplicate(); it["rot"] = 0; it["tint"] = Color.WHITE
		if pr.has("car"):
			if not _load_car(it): continue
			it["size"] = CAR
		else:
			var tex: Texture2D = Catalog.get_sprite(str(pr["sprite"]))
			if tex == null: continue
			it["size"] = tex.get_size() * 2.0
		var at := Vector2(float(pr["x"]), float(pr["y"])) * T
		if pr.has("id"):
			var pp: Dictionary = GameState.s.get("placedPositions", {}).get(str(pr["id"]), {})
			if str(pp.get("scene", "")) == sid:
				at = clamp_pos(it, Vector2(float(pp["x"]), float(pp["y"])) * T); it["rot"] = int(pp.get("rot", 0)); it["moved"] = true
		it["pos"] = at
		it["block"] = block_rect(it, at)
		items.append(it)
	_make_room()
	_follow_hosts()
	_sync_zones()
	_apply_solids(items)
	var key := str(scene["solidRects"], scene["interactables"])
	if key != _walk_key: _walk_key = key; _walk_ok = _all_reachable()
	if not _walk_ok: # kayıttaki yerleşim yolu kapatıyorsa taşınan eşyaların içinden geçilebilir
		for it in items: if it.get("moved", false): it["block"] = Rect2()
		_apply_solids(items)

func _load_car(it: Dictionary) -> bool:
	match str(it["sprite"]):
		"heritage":
			var d: Dictionary = GameState.get_vehicle("veh_dogan_heritage")
			if d.is_empty(): return false
			var st := int(d.get("heritageStage", 0))
			it["sprite"] = PixelArt.side_of(PixelArt.get_vehicle_sprite_name("classic", "dogan_slx", st)); it["paint"] = PixelArt.vehicle_hex(d)
			var glow = d.get("tunerMods", {}).get("underglow", null)
			if glow != null and str(glow) != "": it["neon"] = str(glow)
			it["name"] = Loc.f("DOĞAN SLX %d/6", [st])
		"job":
			var q: Array = GameState.s.get("shopQueue", [])
			if q.is_empty(): return false
			var spr: String = Sim.get_job_car_sprite(q[0]); var col := str(q[0].get("carColor", ""))
			if Catalog.get_sprite(spr) == null: return false
			it["sprite"] = PixelArt.side_of(spr); it["paint"] = col; it["name"] = Loc.t(q[0].get("carName", ""))
		_: it["sprite"] = PixelArt.side_of(str(it["sprite"])) # vitrindeki arabalar
	return true

## Eşyanın yürünemeyen tabanı. Duvardakiler, halılar ve masa üstündekiler yer kaplamaz.
func block_rect(it: Dictionary, at: Vector2) -> Rect2:
	if it.has("wall") or it.has("flat") or it.has("on"): return Rect2()
	var s: Vector2 = it["size"]
	if it.has("car"): return Rect2(at + Vector2(12, 40), Vector2(136, 28))
	var d: float = float(it.get("solid", minf(28.0, s.y * 0.6)))
	return Rect2(at + Vector2(6, s.y - 4.0 - d), Vector2(s.x - 14.0, d))

func clamp_pos(it: Dictionary, at: Vector2) -> Vector2:
	var s: Vector2 = it["size"]; var w: float = float(scene["width"]) * T; var h: float = float(scene["height"]) * T
	var low: float = 2.0 * T if it.has("flat") else minf(2.0 * T, 3.1 * T - s.y)
	return Vector2(clampf(at.x, T, w - T - s.x + 2.0), clampf(at.y, low, h - T - s.y + 2.0))

## Oyuncunun taşıdığı eşya yerinde kalır; onunla çakışan diğer eşya en yakın boş yere kayar.
func _make_room() -> void:
	for it in items:
		if it.get("moved", false) or it.has("car") or not _clash(it, it["pos"], true): continue
		var best := INF; var home: Vector2 = it["pos"]; var to := home
		for dy in range(-6, 13):
			for dx in range(-24, 25):
				var d := Vector2(dx, dy) * 16.0; var cost: float = absf(d.x) + absf(d.y) * 1.5
				if cost >= best: continue
				var at := clamp_pos(it, home + d)
				if at.is_equal_approx(home + d) and not _in_keep(it, at) and not _clash(it, at, false): best = cost; to = at
		it["pos"] = to; it["block"] = block_rect(it, to)

## Kendiliğinden kayan eşya odanın "keep" alanına (lift ve müşteri aracı) girmez; oyuncu isterse oraya koyabilir.
func _in_keep(it: Dictionary, at: Vector2) -> bool:
	var k: Array = scene["room"].get("keep", [])
	return not k.is_empty() and Rect2(at, it["size"]).intersects(Rect2(k[0] * T, k[1] * T, k[2] * T, k[3] * T))

## Masadaki bilgisayar, tezgahtaki tost makinesi: altındaki eşya nereye giderse onunla gider.
func _follow_hosts() -> void:
	for it in items:
		if not it.has("host") or it.get("moved", false): continue
		for h in it["host"]:
			var o := find(str(h))
			if not o.is_empty(): it["pos"] += o["pos"] - Vector2(float(o["x"]), float(o["y"])) * T; break

func _clash(it: Dictionary, at: Vector2, only_moved: bool) -> bool:
	var b := block_rect(it, at)
	if not b.has_area(): return false
	var d := door()
	if b.intersects(Rect2(d.x - 24.0, d.y - DOOR_FREE * T + 24.0, 48.0, DOOR_FREE * T)): return true
	for o in items:
		if o == it or (only_moved and not o.get("moved", false)): continue
		if b.grow(5.0).intersects(o["block"]): return true
	return false

func _apply_solids(list: Array[Dictionary]) -> void:
	var out: Array = []
	for it in list:
		var b: Rect2 = it["block"]
		if b.has_area(): out.append({"x": b.position.x, "y": b.position.y, "w": b.size.x, "h": b.size.y})
	scene["solidRects"] = out

## "item" alanı olan etkileşim yeri, eşyası nereye taşınırsa oraya gider.
func _sync_zones() -> void:
	for iz in scene.get("interactables", []):
		if not iz.has("item"): continue
		if not iz.has("x0"): iz["x0"] = iz["x"]; iz["y0"] = iz["y"]
		iz["x"] = iz["x0"]; iz["y"] = iz["y0"]
		for it in items:
			if str(it.get("id", it.get("key", ""))) in iz["item"]:
				var home := Vector2(float(it["x"]), float(it["y"])); var d: Vector2 = it["pos"] / T - home
				iz["x"] = float(iz["x0"]) + d.x; iz["y"] = float(iz["y0"]) + d.y

func door() -> Vector2:
	var pt: Dictionary = scene["portals"][0]
	return Vector2((float(pt["x"]) + 0.5) * T, (float(scene["height"]) - 1.6) * T)

## Kapıdan bütün etkileşim yerlerine yürünebiliyor mu?
func _all_reachable() -> bool:
	var seen := reach(door())
	for iz in scene.get("interactables", []):
		var r := Rect2(float(iz["x"]) * T, float(iz["y"]) * T, float(iz["w"]) * T, float(iz["h"]) * T).grow(16.0); var ok := false
		for c in seen: if r.has_point(Vector2(c) * 8.0): ok = true; break
		if not ok: return false
	return true

func reach(from: Vector2) -> Dictionary:
	var start := Vector2i((from / 8.0).round()); var seen := {start: true}; var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not seen.has(n) and not Catalog.is_point_solid(scene, n.x * 8.0, n.y * 8.0, 9.0): seen[n] = true; todo.append(n)
	return seen

## Yeni konan bir eşyanın içinde kalan oyuncuyu en yakın boş yere alır.
func free_spot(p: Vector2) -> Vector2:
	if not Catalog.is_point_solid(scene, p.x, p.y, 9.0): return p
	for r in range(1, 30):
		for a in range(16):
			var q := p + Vector2.from_angle(a * TAU / 16.0) * r * 8.0
			if not Catalog.is_point_solid(scene, q.x, q.y, 9.0): return q
	return p

# --- Yerleştirme modu --------------------------------------------------------
func movable() -> Array[Dictionary]: return items.filter(func(i): return i.has("id"))

func find(id: String) -> Dictionary:
	for it in items: if it.has("id") and str(it["id"]) == id: return it
	return {}

func rect(it: Dictionary) -> Rect2: return Rect2(it["pos"], it["size"])

## Fare altındaki eşya; üst üste binenlerde öndeki, halı en son.
func pick(m: Vector2) -> Dictionary:
	var best: Dictionary = {}
	for it in movable():
		if rect(it).grow(4.0).has_point(m) and (best.is_empty() or _depth(it) > _depth(best)): best = it
	return best

func _depth(it: Dictionary) -> float:
	return (-9999.0 if it.has("flat") else 0.0) + it["pos"].y + it["size"].y + float(it.get("on", -4.0))

## Eşyanın fareyle gideceği yer: yarım karoya oturur, odadan taşmaz.
func target(it: Dictionary, m: Vector2) -> Vector2:
	var s: Vector2 = it["size"]
	return clamp_pos(it, ((m - Vector2(s.x * 0.5, s.y * 0.7)) / 16.0).round() * 16.0)

## Boş metin: konabilir. Dolu metin: neden konamadığı.
func problem(it: Dictionary, at: Vector2, player_pos: Vector2) -> String:
	var b := block_rect(it, at)
	if not b.has_area(): return ""
	if b.grow(9.0).has_point(player_pos): return "Kendi üstüne koyamazsın, biraz kenara çekil!"
	var d := door()
	if b.intersects(Rect2(d.x - 24.0, d.y - DOOR_FREE * T + 24.0, 48.0, DOOR_FREE * T)): return "Kapının önü açık kalmalı!"
	for o in items:
		if o != it and b.grow(-3.0).intersects(o["block"]): return "Orada başka bir eşya var!"
	var old_pos: Vector2 = it["pos"]; var old: Rect2 = it["block"]
	it["pos"] = at; it["block"] = b; _sync_zones(); _apply_solids(items)
	var ok := _all_reachable()
	it["pos"] = old_pos; it["block"] = old; _sync_zones(); _apply_solids(items)
	return "" if ok else "Burası yolu kapatıyor!"

# --- Çizim -------------------------------------------------------------------
func _tex(it: Dictionary) -> Texture2D:
	if it.has("car"): return PixelArt.paint(str(it["sprite"]), str(it.get("paint", "")))
	return Catalog.get_sprite(str(it["sprite"]) + ("_night" if it.has("night") and GameState.is_night() else ""))

func draw_item(ci: CanvasItem, it: Dictionary, at: Vector2, rot: int, mod: Color = Color.WHITE) -> void:
	var tex := _tex(it)
	if tex == null: return
	var s: Vector2 = it["size"]; var col: Color = it["tint"] * mod
	if it.has("flat") and rot != 0: # halı ve lift gerçekten döner
		ci.draw_set_transform(at + s * 0.5, deg_to_rad(float(rot)), Vector2.ONE)
		ci.draw_texture_rect(tex, Rect2(-s * 0.5, s), false, col)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else: ci.draw_texture_rect(tex, Rect2(at, Vector2(-s.x, s.y) if int(rot / 90) % 2 == 1 else s), false, col)

## Zemin katmanı: duvardakiler, yerde yatanlar, eşya gölgeleri.
func draw_ground(ci: CanvasItem, clock: float, dyno: float) -> void:
	for it in items: if it.has("wall"): draw_item(ci, it, it["pos"], 0)
	if sid == NEON: _draw_equalizer(ci, clock)
	if sid == "tuner_engine_interior": _draw_rollers(ci, clock, dyno)
	for it in items: if it.has("flat"): draw_item(ci, it, it["pos"], it["rot"])
	for it in items:
		if it.has("wall") or it.has("flat") or it.has("on"): continue
		var s: Vector2 = it["size"]; var p: Vector2 = it["pos"]
		if it.has("car"): ci.draw_rect(Rect2(p + Vector2(18, 72), Vector2(124, 12)), Color(0.07, 0.04, 0.06, 0.34)); ci.draw_rect(Rect2(p + Vector2(26, 84), Vector2(108, 4)), Color(0.07, 0.04, 0.06, 0.22))
		else: ci.draw_rect(Rect2(p + Vector2(4, s.y - 8), Vector2(s.x - 8, 8)), Color(0.07, 0.04, 0.06, 0.30)); ci.draw_rect(Rect2(p + Vector2(8, s.y), Vector2(s.x - 16, 2)), Color(0.07, 0.04, 0.06, 0.18))

func _draw_equalizer(ci: CanvasItem, clock: float) -> void:
	for it in items:
		if it["sprite"] != "i_w_eq": continue
		for k in range(11):
			var n: int = 1 + int((0.5 + 0.5 * sin(clock * (4.0 + k % 3) + k * 1.3)) * 6.0)
			for q in range(n): ci.draw_rect(Rect2(it["pos"] + Vector2(12 + k * 8, 34 - q * 4), Vector2(6, 2)), Color("#5df4ff") if q < 3 else (Color("#ff42e2") if q < 5 else Color("#ffe04a")))

func _draw_rollers(ci: CanvasItem, clock: float, dyno: float) -> void:
	for it in items:
		if not it.has("car"): continue
		var p: Vector2 = it["pos"]
		ci.draw_rect(Rect2(p + Vector2(4, 10), Vector2(152, 86)), Color("#23150e")); ci.draw_rect(Rect2(p + Vector2(6, 12), Vector2(148, 82)), Color("#3a4150"))
		for k in range(0, 148, 12):
			for y in [12, 90]: ci.draw_rect(Rect2(p + Vector2(6 + k, y), Vector2(6, 4)), Color("#e6b83c"))
		var off: float = fmod(clock * (90.0 if dyno > 0.0 else 3.0), 8.0)
		for x in [22, 108]:
			ci.draw_rect(Rect2(p + Vector2(x, 18), Vector2(30, 70)), Color("#7d8796")); ci.draw_rect(Rect2(p + Vector2(x, 18), Vector2(4, 70)), Color("#aab4c0"))
			for q in range(8): ci.draw_rect(Rect2(p + Vector2(x, 18 + snappedf(q * 8.0 + off, 2.0)), Vector2(30, 2)), Color("#4a525e"))

## Ayakta duran eşyaları derinlik sırasına ekler.
func add_entities(list: Array) -> void:
	for it in items:
		if not it.has("wall") and not it.has("flat"): list.append({"y": _depth(it) if not it.has("car") else it["pos"].y + 78.0, "type": "room_item", "it": it})

func draw_entity(ci: CanvasItem, it: Dictionary, clock: float, dyno: float) -> void:
	var at: Vector2 = it["pos"]
	if it.has("car") and dyno > 0.0 and sid == "tuner_engine_interior": at += Vector2(roundf(sin(clock * 45.0)) * 2.0, 0)
	draw_item(ci, it, at, it["rot"])
	if str(it.get("id", "")) == "s_trophies": Trophies.draw(ci, at, 2.0)
	if it.has("name"):
		var w: float = PixelFont.width(str(it["name"])) * 2.0 + 20.0; var r := Rect2(at.x + 80.0 - w * 0.5, at.y - 14.0, w, 22.0)
		ci.draw_rect(r, Color("#23150e")); ci.draw_rect(r.grow(-2.0), Color("#4a2e1c"))
		UiKit.draw_text(ci, Vector2(r.position.x, r.position.y + 16.0), str(it["name"]), 16, Color("#ffe599"), HORIZONTAL_ALIGNMENT_CENTER, w, Color("#23150e"))

func draw_arrange(ci: CanvasItem, sel: String, rot: int, m: Vector2, player_pos: Vector2) -> void:
	for it in movable(): ci.draw_rect(rect(it).grow(2.0), Color("#36f5ff") if str(it["id"]) == sel else Color(1.0, 0.83, 0.23, 0.55), false, 2.0)
	var it := find(sel)
	if it.is_empty(): return
	var at := target(it, m); var ok := problem(it, at, player_pos) == ""
	draw_item(ci, it, at, rot, Color(0.75, 1.0, 0.85, 0.75) if ok else Color(1.0, 0.5, 0.45, 0.65))
	ci.draw_rect(Rect2(at, it["size"]).grow(2.0), Color("#58ff8a") if ok else Color("#ff5a4a"), false, 2.0)

## Yandan görünen araçların gövde altı neonu: [sol üst köşe, renk]. Sergi aracında hep yanar, Doğan'da takılıysa.
func side_neons() -> Array:
	var out: Array = []
	for it in items:
		if not it.has("car"): continue
		var hex: String = str(it.get("neon", "#00f2ff" if sid == NEON else ""))
		if hex != "": out.append([it["pos"], Color(hex)])
	return out

## Işık yalnızca eşiğin altında ve yerdedir: tekerlerin arasında parlak, uçlara doğru söner. Gövdeyi sarmaz.
static func draw_side_neon(ci: CanvasItem, soft: Texture2D, at: Vector2, col: Color, add: bool) -> void:
	if not add:
		for q in [[4, 70, 152, 8, 0.20], [12, 74, 136, 10, 0.34], [26, 78, 108, 8, 0.30]]: ci.draw_rect(Rect2(at + Vector2(q[0], q[1]), Vector2(q[2], q[3])), Color(col, q[4]))
		return
	ci.draw_texture_rect(soft, Rect2(at + Vector2(-4, 58), Vector2(168, 38)), false, Color(col, 0.55))
	ci.draw_rect(Rect2(at + Vector2(46, 62), Vector2(68, 4)), Color(col.lightened(0.45), 0.85)) # tüpün kendisi
	ci.draw_rect(Rect2(at + Vector2(42, 66), Vector2(76, 4)), Color(col, 0.45))

## Toplamalı katman: gündüz pencereden süzülen ışık, her zaman yanan ekran ve lambalar.
func draw_lights(ci: CanvasItem, soft: Texture2D, clock: float) -> void:
	var night := GameState.is_night(); var m: float = float(GameState.s["timeMinutes"]) / 60.0
	var sun: float = clampf(minf(m - 6.5, 18.5 - m) / 2.5, 0.0, 1.0)
	for it in items:
		var p: Vector2 = it["pos"]; var s: Vector2 = it["size"]
		if it.has("night") and sun > 0.0:
			var lean: float = (m - 12.5) * -9.0; var x0: float = p.x + 8.0; var x1: float = p.x + s.x - 8.0
			for k in range(2):
				var g: float = k * 10.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x0 + g, 68), Vector2(x1 - g, 68), Vector2(x1 - g + lean + 14.0, 176), Vector2(x0 + g + lean - 14.0, 176)]), Color(1.0, 0.86, 0.55, 0.075 * sun))
		if not GLOW.has(it["sprite"]): continue
		var gl: Array = GLOW[it["sprite"]]; var c := Color(str(gl[4])); c.a = float(gl[5]) * (1.0 if night or sid == NEON else 0.45)
		if it["sprite"] == "i_soba": c.a *= 0.85 + 0.15 * sin(clock * 7.0)
		var half := Vector2(float(gl[2]), float(gl[3])); var at := p + s * Vector2(float(gl[0]), float(gl[1]))
		ci.draw_texture_rect(soft, Rect2(at - half, half * 2.0), false, c)
