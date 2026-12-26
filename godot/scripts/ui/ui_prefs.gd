class_name UiPrefs
extends RefCounted
## Cihaza ait arayüz ayarları (kayıt dosyasından bağımsız): boyut, dinamik gizleme, dokunmatik düzen.

const FILE := "user://settings.cfg"
const SCALES := [["0.8", "Küçük"], ["1.0", "Normal"], ["1.15", "Büyük"], ["1.3", "Çok büyük"]]

static var scale: float = 1.0
static var dynamic: bool = true
static var force_touch: bool = false
static var touch: Dictionary = {}      ## düğme kimliği -> [dx, dy, boyut]; köşeden uzaklık

static func setup() -> void:
	if not InputMap.has_action("handbrake"):
		InputMap.add_action("handbrake")
		var k := InputEventKey.new()
		k.physical_keycode = KEY_SPACE
		InputMap.action_add_event("handbrake", k)
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK: return
	scale = clampf(float(cfg.get_value("ui", "scale", 1.0)), 0.8, 1.3)
	dynamic = bool(cfg.get_value("ui", "dynamic", true))
	force_touch = bool(cfg.get_value("ui", "force_touch", false))
	touch = cfg.get_value("ui", "touch", {})

static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("ui", "scale", scale)
	cfg.set_value("ui", "dynamic", dynamic)
	cfg.set_value("ui", "force_touch", force_touch)
	cfg.set_value("ui", "touch", touch)
	cfg.save(FILE)

static func has_touch_screen() -> bool: return DisplayServer.is_touchscreen_available()
static func is_touch() -> bool: return force_touch or has_touch_screen()
