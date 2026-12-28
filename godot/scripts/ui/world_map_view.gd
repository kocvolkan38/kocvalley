class_name WorldMapView
extends VBoxContainer
## M ile açılan dünya haritası: mevsime göre çizilmiş vadi, üstünde canlı ayrıntılar (yolda arabalar, bulut gölgesi, gece ışıkları)
## ve bölge iğneleri. İğneye basınca altta bölgenin kartı açılır, aynı iğneye ikinci kez basmak ya da "Git" yola çıkarır.

signal travel(node: Dictionary)
signal race_info

const Plan := preload("res://scripts/ui/world_map_data.gd")
const DOTS := ["#d3422f", "#36c5d8", "#f0b932", "#f4f0e6", "#5fae4b"]
## İğnenin yer işaretine göre kayması ve adın iğnenin hangi yanında durduğu
const PIN := {"home_yard": [0, -26], "town_center": [0, -36], "industrial_zone": [0, -26], "valley_highway": [-4, -20], "hurdalik": [0, -20], "koc_pist": [0, -26], "drag_strip": [0, -20], "sarikum": [6, -22]}

class Pin extends Button:
	var node: Dictionary = {}
	var here := false
	var picked := false
	var shut := false
	var race := false
	var quest := false
	var label := ""
	var t: float = randf() * 6.0
	func _init() -> void:
		focus_mode = Control.FOCUS_NONE; mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(st, StyleBoxEmpty.new())
	func setup(n: Dictionary) -> void:
		node = n; label = Loc.t(str(n["name"]))
		custom_minimum_size = Vector2(maxf(56.0, PixelFont.width(label) * 2.0 + 16.0), 86); size = custom_minimum_size
	func _process(d: float) -> void: t += d; queue_redraw()
	func _draw() -> void:
		var up: float = roundf((2.0 + sin(t * 4.0) * 2.0) / 2.0) * 2.0 if here or picked or is_hovered() else 0.0
		var at := Vector2(floorf(size.x * 0.5) - 24.0, -up)
		draw_texture_rect(UiKit.part_tex("map_pin_here" if here else ("map_pin_on" if picked or is_hovered() else ("map_pin_off" if shut else "map_pin"))), Rect2(at, Vector2(48, 60)), false)
		draw_texture_rect(UiKit.icon_tex("lock" if shut else str(node.get("icon", "pin"))), Rect2(at + Vector2(8, 8), Vector2(32, 32)), false)
		draw_style_box(UiKit.box("tag_red" if here else ("tag_gold" if picked else "inset_dark")), Rect2(0, 62, size.x, 24))
		UiKit.draw_text(self, Vector2(0, 80), label, 16, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		if race: draw_texture_rect(UiKit.icon_tex("flag"), Rect2(at + Vector2(34, -10), Vector2(32, 32)), false)
		if quest: draw_texture_rect(UiKit.icon_tex("alert"), Rect2(at + Vector2(-18, -10), Vector2(32, 32)), false)

var _pic: Control
var _card: HBoxContainer
var _pins: Dictionary = {}
var _sel: String = ""
var _t: float = 0.0
var _cars: Array = []

func setup() -> WorldMapView:
	add_theme_constant_override("separation", 8); size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var px := Vector2(Plan.SIZE) * 2.0
	var fr := UiKit.panel("inset", [4, 4]); fr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; add_child(fr)
	_pic = Control.new(); _pic.custom_minimum_size = px; _pic.clip_contents = true; _pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pic.draw.connect(_paint); fr.add_child(_pic)
	for i in range(Plan.ROADS.size()):
		var c := Plan.curve(Plan.ROADS[i])
		for k in range(2 if c.size() > 90 else 1): _cars.append([c, randf() * c.size(), (1.0 if (i + k) % 2 == 0 else -1.0) * randf_range(7.0, 11.0), Color(DOTS[(i + k * 2) % DOTS.size()])])
	var nr: Dictionary = GameState.s.get("nightRace", {}); var goals: Array = Story.open_beats().map(func(b): return str(b["at"].get("scene", "")))
	for n in Catalog.WORLD_MAP_NODES:
		var id: String = n["scene"]
		if not Plan.SPOTS.has(id): continue
		var p := Pin.new(); p.setup(n); _pic.add_child(p); _pins[id] = p
		p.here = _district() == id; p.shut = id == DesertMile.SCENE and not DesertMile.road_open()
		p.race = Underground.is_meetup_live() and str(nr.get("scene", "")) == id; p.quest = id in goals
		var spot: Vector2 = (Vector2(Plan.SPOTS[id]) + Vector2(PIN[id][0], PIN[id][1])) * 2.0
		p.position = Vector2(clampf(spot.x - p.size.x * 0.5, 12.0, px.x - p.size.x - 12.0), clampf(spot.y - 30.0, 14.0, px.y - 100.0)).floor()
		p.pressed.connect(_tap.bind(id))
	if _pins.has(_district()): _pins[_district()].set_meta("start", true)
	var card := UiKit.panel("card"); card.custom_minimum_size.y = 96; add_child(card)
	_card = UiKit.row(12); card.add_child(_card)
	_select(_district() if _pins.has(_district()) else "home_yard")
	return self

## İç mekandaysan binanın bulunduğu bölge
static func _district() -> String:
	var sc: String = str(GameState.s["currentScene"])
	if Plan.SPOTS.has(sc): return sc
	for p in Catalog.get_scene(sc).get("portals", []): if Plan.SPOTS.has(str(p.get("targetScene", ""))): return str(p["targetScene"])
	return sc

func _tap(id: String) -> void:
	RetroAudio.click()
	if _sel == id and not _pins[id].here: _leave(id); return
	_select(id)

func _leave(id: String) -> void:
	if _pins[id].shut: GameState.notify(DesertMile.closed_text(), "info"); return
	travel.emit(_pins[id].node)

func _select(id: String) -> void:
	_sel = id
	for k in _pins: _pins[k].picked = k == id
	_pic.move_child(_pins[id], -1)
	var p: Pin = _pins[id]; var nr: Dictionary = GameState.s.get("nightRace", {})
	UiKit.clear(_card)
	var ic := UiKit.panel("inset", [8, 8]); ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ic.add_child(UiKit.icon(str(p.node.get("icon", "pin")), 64)); _card.add_child(ic)
	var v := UiKit.col(4); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _card.add_child(v)
	v.add_child(UiKit.label(p.label, UiKit.F_BIG)); v.add_child(UiKit.body(str(p.node.get("desc", ""))))
	var f := UiKit.flow(6); v.add_child(f)
	if p.quest: f.add_child(UiKit.tag("Görev burada", "red"))
	if p.shut: f.add_child(UiKit.tag("Yol kapalı", "gray"))
	if ShopHours.is_late() and id in ["town_center", "industrial_zone"]: f.add_child(UiKit.tag("Dükkanlar kapalı", "gray"))
	var race: bool = not nr.is_empty() and str(nr.get("scene", "")) == id
	if race: f.add_child(UiKit.tag(Loc.f("Gece yarışı: %s", [Loc.t(nr.get("routeName", ""))]), "gold"))
	var b := UiKit.col(6); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _card.add_child(b)
	if p.here: b.add_child(UiKit.tag("BURADASIN", "red"))
	else:
		var go := UiKit.button("Git", "green", func(): _leave(id), "right"); go.custom_minimum_size.x = 130; go.disabled = p.shut; b.add_child(go)
	if race: b.add_child(UiKit.button("Yarış bilgisi", "gold", func(): race_info.emit(), "flag"))

func _process(delta: float) -> void:
	_t += delta
	for c in _cars: c[1] = fposmod(c[1] + c[2] * delta, float(c[0].size() - 1))
	_pic.queue_redraw()

func _paint() -> void:
	var px := Vector2(Plan.SIZE) * 2.0; var hr: float = float(GameState.s["timeMinutes"]) / 60.0
	var dark: float = clampf((hr - 18.5) / 2.0, 0.0, 1.0) if hr > 12.0 else clampf(7.0 - hr, 0.0, 1.0)
	var tint := Color.WHITE.lerp(Color(0.40, 0.46, 0.74), dark * 0.9)
	if dark < 0.05 and hr > 17.0: tint = Color(1.0, 0.90, 0.78)
	if Weather.wet() > 0.0 and dark < 0.5: tint = tint * Color(0.82, 0.88, 0.95)
	_pic.draw_texture_rect(UiKit._held("res://assets/sprites/world_map_%s.png" % str(GameState.s["season"])), Rect2(Vector2.ZERO, px), false, tint)
	for c in _cars: # yollarda minik arabalar
		var q: Vector2 = (c[0][int(c[1])] * 2.0 / 2.0).round() * 2.0
		_pic.draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 6)), Color("#23150e")); _pic.draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 2)), Color(c[3]) * tint)
		if dark > 0.4: _pic.draw_rect(Rect2(q + Vector2(4.0 if c[2] > 0.0 else -6.0, -2), Vector2(2, 2)), Color("#fff2b0"))
	if dark > 0.15: _pic.draw_texture_rect(UiKit._held("res://assets/sprites/world_map_lights.png"), Rect2(Vector2.ZERO, px), false, Color(1, 1, 1, dark))
	for k in range(4): # süzülen bulut gölgeleri
		var x: float = fposmod(_t * (5.0 + k) + k * 260.0, px.x + 260.0) - 180.0; var y: float = 60.0 + k * 92.0
		for e in [[0, 8, 96, 14], [16, 0, 56, 30], [40, 14, 88, 14]]: _pic.draw_rect(Rect2((Vector2(x + e[0], y + e[1]) / 2.0).round() * 2.0, Vector2(e[2], e[3])), Color(0.05, 0.08, 0.15, 0.10))
	if Weather.is_raining():
		for k in range(70): var r := Vector2(fposmod(k * 97.0 - _t * 60.0, px.x), fposmod(k * 53.0 + _t * 420.0, px.y)).round(); _pic.draw_line(r, r + Vector2(-2, 8), Color(0.75, 0.88, 1.0, 0.45), 2.0)
	for q in [[334, 56], [340, 62]]: # fabrika bacalarının dumanı
		for k in range(4):
			var a: float = fposmod(_t * 0.35 + k * 0.25 + q[0] * 0.1, 1.0)
			var s: float = 4.0 + roundf(a * 4.0) * 2.0; _pic.draw_rect(Rect2((Vector2(q[0] * 2.0 + 4.0 + a * 22.0, q[1] * 2.0 - 6.0 - a * 34.0) / 2.0).round() * 2.0, Vector2(s, s)), Color(0.92, 0.92, 0.94, 0.55 * (1.0 - a)) * tint)
	if _pins.has(_district()): # oyuncunun portreli kompakt konum işareti
		var p: Pin = _pins[_district()]
		var tip := p.position + Vector2(p.size.x * 0.5 + 34.0, 42.0)
		if tip.x + 22.0 > px.x: tip.x = p.position.x + p.size.x * 0.5 - 34.0
		tip.y = clampf(tip.y, 44.0, px.y - 10.0)
		LocalMapView.draw_player_pin(_pic, tip, PersonArt.portrait(PersonArt.from_appearance(GameState.s["appearance"])), _t)
