class_name WorldMirror
extends RefCounted
## Suya ve yağmur birikintilerine düşen görüntüler, birikintilerin yeri, damla halkaları ve yağmur çizgileri.
## Dere: su en altta çizilir, yansıma onun üstüne gelir, pişmiş zemin en üste biner; kıyı biçimini zemindeki boşluk keser.
## Birikinti: birikinti görselleri kendi içine kırpan bir katmanda durur (clip_children); yansıma o katmanın çocuğudur.

const T := 32.0
const PAVED := ["road", "sidewalk", "concrete", "dirt"]
const NEAR := Vector2(720, 460)
const SHAPES := 8

var stage: WorldStage
var water := Node2D.new()        ## suyun kendisi
var water_img := Node2D.new()    ## suya düşen görüntüler
var pools := Node2D.new()        ## birikintiler
var pools_img := Node2D.new()    ## birikintiye düşen görüntüler
var rings := Node2D.new()        ## birikintideki damla halkaları
var cells: Dictionary = {}       ## su kareleri
var puddles: Array[Dictionary] = []   ## {rect, tex, at, rows}
var dry: bool = false                 ## çöle ve içeriye yağmur düşmez
var _seen: Array[Dictionary] = []     ## ekrandaki, görünür birikintiler
static var _rows: Array = []          ## her şeklin satır satır dolu aralığı (dünya pikseli)

func setup(s: WorldStage) -> void:
	stage = s
	water.z_index = -2; water_img.z_index = -1
	water_img.material = _ripple(2.0, 1.0, 1.0, Color(0.17, 0.48, 0.64, 0.24))
	pools.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	pools_img.material = _ripple(0.9, 0.8, 0.45, Color(0.44, 0.54, 0.63, 0.12))
	for n in [water, water_img, pools]: s.add_child(n)
	pools.add_child(pools_img); pools.add_child(rings)
	water.draw.connect(func() -> void: s._draw_soft_water(water, s.player.world_pos))
	water_img.draw.connect(func() -> void: _draw_images(water_img, _on_water))
	pools.draw.connect(_draw_pools)
	pools_img.draw.connect(func() -> void: if not _seen.is_empty(): _draw_images(pools_img, _on_pool))
	rings.draw.connect(_draw_rings)

static func _ripple(strength: float, speed: float, gaps: float, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://assets/shaders/ripple.gdshader")
	m.set_shader_parameter("strength", strength); m.set_shader_parameter("speed", speed); m.set_shader_parameter("gaps", gaps); m.set_shader_parameter("water", tint)
	return m

func load_scene(def: Dictionary) -> void:
	cells.clear(); puddles.clear(); _seen.clear()
	dry = not bool(def.get("isExterior", false)) or str(def.get("climate", "")) == "desert"
	if not bool(def.get("isExterior", false)): return
	for wt in stage._water_cache: cells[Vector2i(wt["x"], wt["y"])] = true
	if not dry: _place(def)

func rain() -> float: return 0.0 if dry else Weather.rain()
func wet() -> float: return 0.0 if dry else Weather.wet()

func redraw() -> void:
	var here := stage.player.world_pos / T; var by_water := false
	for c in cells: if absf(c.x - here.x) < 23.0 and absf(c.y - here.y) < 16.0: by_water = true; break
	for n in [water, water_img]: n.visible = by_water; n.queue_redraw()
	pools.visible = not puddles.is_empty() and wet() > 0.02
	if not pools.visible: _seen.clear(); return
	var cam := stage.player.world_pos; _seen.clear()
	for p in puddles:
		var c: Vector2 = p["rect"].get_center()
		if absf(c.x - cam.x) < NEAR.x and absf(c.y - cam.y) < NEAR.y and _alpha(p) > 0.03: _seen.append(p)
	pools_img.material.set_shader_parameter("strength", 0.9 + 0.9 * rain())
	for n in [pools, pools_img, rings]: n.queue_redraw()

# --- Birikintilerin yeri ------------------------------------------------------
## Yerler bölgeye göre sabittir: hep aynı çukurlar dolar. Lamba dibinde ve dükkan önünde daha sıktır; ışıkları orada görünsün.
func _place(def: Dictionary) -> void:
	var tiles: Array = def["tiles"]; var rng := RandomNumberGenerator.new(); rng.seed = hash("birikinti" + str(def["id"]))
	for lp in def.get("lamps", []): _try(def, tiles, rng, (Vector2(lp["x"], lp["y"]) + Vector2(1.2, 2.9 + rng.randf() * 0.6)) * T, 0.12)
	for b in def.get("buildings", []): _try(def, tiles, rng, Vector2(float(b["x"]) + float(b["w"]) * (0.25 + 0.5 * rng.randf()), float(b["y"]) + float(b["h"]) + 1.5 + rng.randf()) * T, 0.10)
	for y in range(tiles.size()):
		for x in range(tiles[y].size()):
			if str(tiles[y][x]) in PAVED and rng.randf() < (0.07 if str(tiles[y][x]) != "dirt" else 0.04): _try(def, tiles, rng, Vector2(x + rng.randf(), y + rng.randf()) * T, rng.randf_range(0.1, 0.6))

func _try(def: Dictionary, tiles: Array, rng: RandomNumberGenerator, mid: Vector2, at: float) -> void:
	_load_rows()
	for go in range(3): # sığmazsa daha küçüğü denenir
		var k: int = rng.randi() % SHAPES if go == 0 else [2, 5][go - 1]
		var tex: Texture2D = Catalog.get_sprite("pud_%d" % k); var s: Vector2 = tex.get_size() * 2.0
		var r := Rect2(((mid - s * 0.5) / 2.0).round() * 2.0, s); var ok := true
		for q in [Vector2(0.06, 0.2), Vector2(0.5, 0.05), Vector2(0.94, 0.2), Vector2(0.06, 0.8), Vector2(0.5, 0.95), Vector2(0.94, 0.8), Vector2(0.5, 0.5)]:
			var p: Vector2 = r.position + s * q; var c := Vector2i((p / T).floor())
			if c.y < 0 or c.y >= tiles.size() or c.x < 0 or c.x >= tiles[0].size() or not str(tiles[c.y][c.x]) in PAVED or Catalog.is_point_solid(def, p.x, p.y, 6.0): ok = false; break
		for o in puddles: if ok and o["rect"].grow(38.0).intersects(r): ok = false
		if ok: puddles.append({"rect": r, "tex": tex, "at": at, "rows": _rows[k]}); return

static func _load_rows() -> void:
	if not _rows.is_empty(): return
	for k in range(SHAPES):
		var img: Image = Catalog.get_sprite("pud_%d" % k).get_image(); var out: Array = []
		for y in range(img.get_height()):
			var a := -1; var b := -1
			for x in range(img.get_width()): if img.get_pixel(x, y).a > 0.5: b = x; if a < 0: a = x
			out.append(Vector2(a, b + 1) * 2.0)
		_rows.append(out)

func _alpha(p: Dictionary) -> float: return clampf((wet() - float(p["at"])) / 0.22, 0.0, 1.0)

## Verilen noktada dolu birikinti var mı (araç geçince su sıçrar).
func wet_at(p: Vector2) -> bool:
	for q in _seen: if q["rect"].grow(-6.0).has_point(p) and _alpha(q) > 0.5: return true
	return false

## Büyük su birikintisi mi? (RWD/FWD hafif kayma & hız düşüşü, AWD rahat geçer)
func big_puddle_at(p: Vector2) -> bool:
	for q in _seen:
		var r: Rect2 = q["rect"]
		if r.size.x >= 76.0 and r.grow(-6.0).has_point(p) and _alpha(q) > 0.45:
			return true
	return false

func _draw_pools() -> void:
	var hr: float = float(GameState.s.get("timeMinutes", 720.0)) / 60.0
	var sky := Color(1.0, 1.0, 1.0) if hr < 17.0 else Color(1.0, 1.0, 1.0).lerp(Color(0.98, 0.76, 0.66), clampf((hr - 17.0) / 2.0, 0.0, 1.0))
	if hr >= 20.0: sky = Color(0.66, 0.74, 0.98)
	for p in _seen: pools.draw_texture_rect(p["tex"], p["rect"], false, Color(sky, _alpha(p)))

# --- Yansıyan eşyalar ---------------------------------------------------------
func _on_water(r: Rect2) -> bool:
	var a := Vector2i((r.position / T).floor()); var b := Vector2i((r.end / T).floor())
	for y in range(a.y, b.y + 1): for x in range(a.x, b.x + 1): if cells.has(Vector2i(x, y)): return true
	return false

func _on_pool(r: Rect2) -> bool:
	for p in _seen: if p["rect"].intersects(r): return true
	return false

## Kıyıda duranın görüntüsü ayağından değil suyun başladığı yerden aşağı iner.
func _shore(x: float, foot: float) -> float:
	for k in range(3):
		if cells.has(Vector2i(int(floorf(x / T)), int(floorf(foot / T)) + k)): return maxf(foot, (floorf(foot / T) + k) * T - 2.0)
	return foot

func _draw_images(ci: CanvasItem, hit: Callable) -> void:
	var on_water: bool = ci == water_img
	for item in stage.draw_items:
		var car: Array = stage.car_shape(item)
		if not car.is_empty():
			var at: Vector2 = car[1]; var m: float = at.y + 16.0 + 14.0 * absf(sin(float(car[2])))
			if not hit.call(Rect2(at.x - 40.0, m - 10.0, 80.0, 54.0)): continue
			ci.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2(0, m * 2.0)) * Transform2D(float(car[2]), at))
			ci.draw_texture_rect(car[0], Rect2(-Vector2(car[3]) * 0.5, car[3]), false, Color(1, 0, 1, 1)); ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			continue
		for g in stage.shapes_of(item): # [doku, yer, ayak hizası]
			var r: Rect2 = g[1]; var foot: float = g[2]
			var line: float = _shore(r.get_center().x, foot) if on_water else foot
			var down := Rect2(r.position.x, line + foot - r.end.y, r.size.x, r.size.y)
			if hit.call(down): ci.draw_texture_rect(g[0], Rect2(down.position, Vector2(r.size.x, -r.size.y)), false)

# --- Yağmur -------------------------------------------------------------------
static func _h(n: int) -> float: return fposmod(sin(float(n) * 12.9898) * 43758.547, 1.0)

static func _ring(ci: CanvasItem, at: Vector2, k: float, col: Color) -> void:
	var w: float = 4.0 + floorf(k * 5.0) * 4.0; var h: float = 2.0 + floorf(k * 3.0) * 2.0; var c := Color(col, col.a * (1.0 - k))
	ci.draw_rect(Rect2(at + Vector2(-w * 0.5, -h), Vector2(w, 2)), c); ci.draw_rect(Rect2(at + Vector2(-w * 0.5, h), Vector2(w, 2)), c)
	ci.draw_rect(Rect2(at + Vector2(-w * 0.5 - 2.0, -h + 2.0), Vector2(2, h * 2.0 - 2.0)), c); ci.draw_rect(Rect2(at + Vector2(w * 0.5, -h + 2.0), Vector2(2, h * 2.0 - 2.0)), c)

func _draw_rings() -> void:
	var amount: float = rain()
	if amount < 0.05: return
	for i in range(_seen.size()):
		var r: Rect2 = _seen[i]["rect"]
		for k in range(1 + int(r.size.x / 34.0)):
			var t: float = stage._anim_clock * 1.5 + _h(i * 7 + k * 31); var n: int = int(floorf(t)) * 13 + i * 5 + k * 3
			_ring(rings, (r.position + r.size * Vector2(0.12 + 0.76 * _h(n), 0.18 + 0.64 * _h(n + 1))).snapped(Vector2(2, 2)), fposmod(t, 1.0), Color(0.86, 0.95, 1.0, 0.75 * amount))

func water_rings(ci: CanvasItem, r: Rect2, tx: int, ty: int) -> void:
	var amount: float = rain()
	if amount < 0.05: return
	var t: float = stage._anim_clock * 1.4 + _h(tx * 17 + ty * 5); var n: int = int(floorf(t)) * 11 + tx * 3 + ty * 7
	_ring(ci, (r.position + r.size * Vector2(_h(n), _h(n + 2))).snapped(Vector2(2, 2)), fposmod(t, 1.0), Color(0.86, 0.96, 1.0, 0.6 * amount))

## Yağmur: her damlanın düşeceği yer bellidir, oraya iner ve orada küçük bir sıçrama bırakır.
func draw_rain(ci: CanvasItem, cam: Vector2) -> void:
	var amount: float = rain()
	if amount < 0.03: return
	const AREA := Vector2(1500, 940)
	for i in range(int(270.0 * amount)):
		var t: float = stage._anim_clock * (1.75 + 0.5 * _h(i)) + _h(i + 400); var n: int = int(floorf(t)) * 37 + i; var p: float = fposmod(t, 1.0)
		var at := (cam + (Vector2(_h(n), _h(n + 9)) - Vector2(0.5, 0.45)) * AREA).snapped(Vector2(2, 2))
		if p < 0.82:
			var fall: float = (0.82 - p) * 620.0; var q := (at + Vector2(fall * 0.20, -fall)).snapped(Vector2(2, 2))
			ci.draw_rect(Rect2(q, Vector2(2, 10)), Color(0.82, 0.91, 1.0, 0.66)); ci.draw_rect(Rect2(q + Vector2(2, -8), Vector2(2, 8)), Color(0.82, 0.91, 1.0, 0.38))
		elif p < 0.91: ci.draw_rect(Rect2(at + Vector2(-2, -4), Vector2(2, 2)), Color(0.88, 0.95, 1.0, 0.6)); ci.draw_rect(Rect2(at + Vector2(2, -4), Vector2(2, 2)), Color(0.88, 0.95, 1.0, 0.6)); ci.draw_rect(Rect2(at, Vector2(2, 2)), Color(0.88, 0.95, 1.0, 0.6))
		else: ci.draw_rect(Rect2(at + Vector2(-4, -2), Vector2(2, 2)), Color(0.88, 0.95, 1.0, 0.35)); ci.draw_rect(Rect2(at + Vector2(4, -2), Vector2(2, 2)), Color(0.88, 0.95, 1.0, 0.35))

# --- Gece ışıklarının sudaki izi ----------------------------------------------
## Karanlık örtüsünün üstüne, toplamalı katmana çizilir. at: ışığın yeri, foot: bastığı hiza, half: genişliğinin yarısı.
func streak(ci: CanvasItem, at: Vector2, foot: float, half: float, col: Color) -> void:
	var deep: float = foot * 2.0 - at.y; var zone := Rect2(at.x - half * 1.5, foot + 2.0, half * 3.0, deep - foot + 46.0)
	for p in _seen:
		var r: Rect2 = p["rect"]
		if not r.intersects(zone): continue
		var rows: Array = p["rows"]
		for k in range(1, rows.size() - 1): _streak_row(ci, at.x, r.position.y + k * 2.0, half, deep, r.position.x + rows[k].x + 2.0, r.position.x + rows[k].y - 2.0, Color(col, col.a * _alpha(p)))
	if cells.is_empty(): return
	var cx: int = int(floorf(at.x / T))
	for cy in range(int(floorf(zone.position.y / T)), int(floorf((zone.end.y + 40.0) / T)) + 1):
		if not cells.has(Vector2i(cx, cy)): continue
		var top: float = cy * T + (0.0 if cells.has(Vector2i(cx, cy - 1)) else 10.0); var low: float = (cy + 1) * T - (0.0 if cells.has(Vector2i(cx, cy + 1)) else 8.0)
		for k in range(int((low - top) / 4.0)): _streak_row(ci, at.x, top + k * 4.0, half, deep, cx * T + (-T if cells.has(Vector2i(cx - 1, cy)) else 4.0), (cx + 1) * T + (T if cells.has(Vector2i(cx + 1, cy)) else -4.0), col)

func _streak_row(ci: CanvasItem, x: float, y: float, half: float, deep: float, x0: float, x1: float, col: Color) -> void:
	var clock: float = stage._anim_clock; var row: float = floorf(y / 2.0)
	var k: float = exp(-pow((y - deep) / 58.0, 2.0)); var w: float = half * (0.80 + 0.26 * sin(row * 1.9 - clock * 2.6)); var off: float = roundf(sin(row * 0.8 - clock * 2.1) * 1.2) * 2.0
	var a: float = maxf(x0, snappedf(x + off - w, 2.0)); var b: float = minf(x1, snappedf(x + off + w, 2.0))
	if k < 0.04 or b <= a: return
	if fposmod(row + floorf(clock * 1.5), 5.0) < 1.0: k *= 0.45   # akıntının kopardığı satırlar
	ci.draw_rect(Rect2(a, y, b - a, 2.0), Color(col, col.a * k * 0.55))
	var ca: float = maxf(a, x + off - w * 0.5); var cb: float = minf(b, x + off + w * 0.5)
	if cb > ca: ci.draw_rect(Rect2(snappedf(ca, 2.0), y, snappedf(cb - ca, 2.0), 2.0), Color(col, col.a * k * 0.6))
