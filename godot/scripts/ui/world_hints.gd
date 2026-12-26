class_name WorldHints
extends Control
## Nesnenin üstünde beliren etkileşim balonları: klavyede tuş kapağı, dokunmatikte işin simgesi.
## Dokunmatikte asıl düğmeler ekranda sabittir; balon neyle etkileşileceğini gösterir, balona dokunmak da işe yarar.

const ICONS := {
	"use_portal": "door", "closed": "cross", "tea_house": "food", "talk": "chat", "pet": "heart", "salvage": "wrench", "cargo": "box", "race": "flag", "vehicle": "car", "exit_vehicle": "exit",
	"sleep": "home", "cook": "food", "fridge": "food", "market_shop": "food", "restaurant_menu": "food", "gas_shop": "food", "fuel_pump": "fuel", "barber_shop": "scissors",
	"clothes_shop": "shirt", "race_wear_shop": "helmet", "wardrobe": "wardrobe", "shoes_shop": "shoe", "shop_workbay": "wrench", "home_workbench": "wrench", "heritage_car": "wrench", "parts_store": "box", "junk_dealer": "scrap",
	"tuner_paint": "paint", "vinyl_studio": "paint", "tuner_engine": "turbo", "dyno_bay": "chart", "tuner_neon": "neon", "tuner_body": "car", "open_map": "map", "track_desk": "track",
	"apprentice_board": "worker", "business_slot": "shop", "furniture_store": "sofa", "appliances_store": "winter", "used_car_market": "car", "shop_customize": "tools", "shop_desk": "report",
	"fishing": "fish", "read_plaque": "trophy", "rival_prices_hasan": "report", "rival_prices_simsek": "report"
}

var stage: WorldStage
var _bubbles: Dictionary = {}   ## "interact" / "toggle_vehicle" -> Bubble
var _hints: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for a in ["interact", "toggle_vehicle"]:
		var b := Bubble.new()
		b.action = a
		b.pressed.connect(func():
			if a == "interact": stage.trigger_interact()
			else: stage.trigger_toggle_vehicle())
		_bubbles[a] = b
		add_child(b)

## hints: [{action: "interact"|"toggle_vehicle", kind, label, pos}]
func show_hints(hints: Array) -> void:
	_hints.clear()
	for h in hints: _hints[h["action"]] = h
	for a in _bubbles: _bubbles[a].show_hint(_hints.get(a, {}))

func current(action: String) -> Dictionary: return _hints.get(action, {})
static func icon_of(kind: String) -> String: return ICONS.get(kind, "hand")

func _process(_delta: float) -> void:
	if not stage: return
	var view: Transform2D = get_viewport().canvas_transform
	var used: Array[Rect2] = []
	for a in _bubbles:
		var b: Bubble = _bubbles[a]
		if not b.visible: continue
		b.scale = Vector2.ONE * UiPrefs.scale
		var sz: Vector2 = b.size * UiPrefs.scale
		var at: Vector2 = view * b.target - Vector2(sz.x * 0.5, sz.y + b.lift)
		at.x = clampf(at.x, 8.0, maxf(8.0, size.x - sz.x - 8.0)); at.y = clampf(at.y, 64.0, maxf(64.0, size.y - sz.y - 24.0))
		for r in used:
			if r.intersects(Rect2(at, sz)): at.y = r.position.y - sz.y - 6.0
		b.position = at.round()
		used.append(Rect2(b.position, sz))

class Bubble extends Button:
	var action: String = ""
	var hint: Dictionary = {}
	var target: Vector2 = Vector2.ZERO
	var lift: float = 0.0
	var _t: float = 0.0
	var _seen: int = -1
	func _init() -> void:
		visible = false
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(st, StyleBoxEmpty.new())
	func show_hint(h: Dictionary) -> void:
		visible = not h.is_empty()
		if h.is_empty(): hint = {}; return
		target = h["pos"]
		if h.get("label") == hint.get("label") and h["kind"] == hint.get("kind") and _seen == Binds.version: return
		_seen = Binds.version
		hint = h.duplicate(); _t = 0.0
		var w: float = KeyCap.width_of(action) + 18.0 + PixelFont.width(str(h["label"])) * 2.0 + 14.0
		custom_minimum_size = Vector2(w, 40); size = custom_minimum_size
		queue_redraw()
	func _process(delta: float) -> void:
		if not visible: return
		_t += delta
		# Hızlı zıplayıp yerine oturur, sonra hafifçe salınır
		lift = 10.0 + sin(minf(_t, 0.22) / 0.22 * PI) * 8.0 + sin(_t * 3.0) * 2.0
	func _draw() -> void:
		if hint.is_empty(): return
		draw_style_box(UiKit.box("bubble"), Rect2(Vector2.ZERO, size))
		draw_texture_rect(UiKit.part_tex("bubble_tail"), Rect2(floorf(size.x * 0.5) - 8, size.y - 4, 16, 12), false)
		if UiPrefs.is_touch():
			draw_texture_rect(UiKit.icon_tex(WorldHints.icon_of(hint["kind"])), Rect2(7, 4, 32, 32), false)
		else:
			KeyCap.paint(self, Vector2(8, 4), Binds.pad and int(Binds.pads[action]) >= 0, int(Binds.pads[action] if Binds.pad else Binds.keys[action]))
		UiKit.draw_text(self, Vector2(KeyCap.width_of(action) + 18.0, 26), str(hint["label"]), 16, UiKit.CREAM)
