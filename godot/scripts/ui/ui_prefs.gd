class_name UiPrefs
extends RefCounted
## Cihaza ait arayüz ayarları (kayıt dosyasından bağımsız): boyut, dinamik gizleme, dokunmatik düzen.

const FILE := "user://settings.cfg"
const SCALES := [["0.8", "Küçük"], ["1.0", "Normal"], ["1.15", "Büyük"], ["1.3", "Çok büyük"]]

static var scale: float = 1.0
static var dynamic: bool = true
static var force_touch: bool = false
static var steer_sens: float = 0.65    ## 0.30 (Düşük) .. 1.00 (eski Yüksek) .. 1.15 (Çok yüksek)
static var damage_affects_condition: bool = true  ## Çarpma hasarı araç kondisyonunu düşürsün mü?
static var touch: Dictionary = {}      ## düğme kimliği -> [dx, dy, boyut]; köşeden uzaklık

static func setup() -> void:
	var cfg := ConfigFile.new()
	var found: bool = cfg.load(FILE) == OK
	Binds.setup(cfg)
	if not found: return
	scale = clampf(float(cfg.get_value("ui", "scale", 1.0)), 0.8, 1.3)
	dynamic = bool(cfg.get_value("ui", "dynamic", true))
	force_touch = bool(cfg.get_value("ui", "force_touch", false))
	steer_sens = clampf(float(cfg.get_value("drive", "steer_sens", 0.65)), 0.30, 1.15)
	damage_affects_condition = bool(cfg.get_value("drive", "damage_affects_condition", true))
	touch = cfg.get_value("ui", "touch", {})

static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("ui", "scale", scale)
	cfg.set_value("ui", "dynamic", dynamic)
	cfg.set_value("ui", "force_touch", force_touch)
	cfg.set_value("drive", "steer_sens", steer_sens)
	cfg.set_value("drive", "damage_affects_condition", damage_affects_condition)
	cfg.set_value("ui", "touch", touch)
	Binds.store(cfg)
	cfg.save(FILE)

static func steer_tier(v: float = steer_sens) -> String:
	if v <= 0.45: return Loc.t("Düşük")
	if v <= 0.75: return Loc.t("Orta")
	if v <= 1.02: return Loc.t("Yüksek")
	return Loc.t("Çok yüksek")

static func has_touch_screen() -> bool: return DisplayServer.is_touchscreen_available()
static func is_touch() -> bool: return force_touch or has_touch_screen()
