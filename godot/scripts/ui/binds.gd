class_name Binds
extends Node
## Tuş atamaları ve gamepad. Klavye ve gamepad atamaları cihazda saklanır (UiPrefs.FILE), InputMap buradan kurulur.
## En son hangi aletten girdi geldiyse ekrandaki işaretler ona döner: klavyede tuş kapağı, gamepadde düğme simgesi.
## Bağlanan gamepad adından ve üretici numarasından tanınır: "ps" (DualShock, DualSense) ya da "xbox".

signal changed

## kimlik: [ad, simge, klavye tuşu, gamepad kodu, grup]. Kod: düğme numarası, tetik için 100 + eksen, -1 yok.
const ACTIONS := {
	"move_up": ["Yukarı / gaz", "gas", KEY_W, -1, "Hareket"], "move_down": ["Aşağı / fren", "brake", KEY_S, -1, "Hareket"],
	"move_left": ["Sol", "left", KEY_A, -1, "Hareket"], "move_right": ["Sağ", "right", KEY_D, -1, "Hareket"],
	"gas": ["Gaz", "gas", 0, 105, "Sürüş"], "brake": ["Fren / geri", "brake", 0, 104, "Sürüş"],
	"nitro": ["Koş / nitro", "nos", KEY_SHIFT, 2, "Sürüş"], "handbrake": ["El freni / vites", "drift", KEY_SPACE, 10, "Sürüş"], "horn": ["Korna", "sound", KEY_H, 7, "Sürüş"],
	"interact": ["Etkileşim", "hand", KEY_E, 0, "Dünya"], "toggle_vehicle": ["Araca bin / in", "car", KEY_F, 3, "Dünya"],
	"arrange_mode": ["Eşya düzenle", "sofa", KEY_B, 14, "Dünya"], "rotate_item": ["Eşyayı döndür", "rotate", KEY_R, 9, "Dünya"],
	"open_phone": ["Telefon", "phone", KEY_P, 11, "Pencereler"], "open_map": ["Harita", "map", KEY_M, 4, "Pencereler"], "open_bag": ["Çanta", "bag", KEY_I, 13, "Pencereler"],
	"quick_save": ["Hızlı kayıt", "save", KEY_F5, 12, "Pencereler"], "pause": ["Menü", "gear", KEY_ESCAPE, 6, "Pencereler"]
}
const FIXED := ["pause"]     ## Klavyede değişmez: ESC her zaman menüdür
const ARROWS := {"move_up": KEY_UP, "move_down": KEY_DOWN, "move_left": KEY_LEFT, "move_right": KEY_RIGHT}
const STICK := {"move_up": [1, -1.0], "move_down": [1, 1.0], "move_left": [0, -1.0], "move_right": [0, 1.0]}
const GLYPH := {
	"xbox": {0: "xb_a", 1: "xb_b", 2: "xb_x", 3: "xb_y", 4: "view", 6: "menu", 9: "xb_lb", 10: "xb_rb", 104: "xb_lt", 105: "xb_rt"},
	"ps": {0: "ps_cross", 1: "ps_circle", 2: "ps_square", 3: "ps_triangle", 4: "share", 6: "menu", 9: "ps_l1", 10: "ps_r1", 104: "ps_l2", 105: "ps_r2"},
	"both": {7: "l3", 8: "r3", 11: "dup", 12: "ddown", 13: "dleft", 14: "dright"}
}
const NAMES := {KEY_SPACE: "BOŞLUK", KEY_SHIFT: "SHIFT", KEY_CTRL: "CTRL", KEY_ALT: "ALT", KEY_META: "CMD", KEY_ESCAPE: "ESC", KEY_ENTER: "ENTER", KEY_TAB: "TAB", KEY_BACKSPACE: "SİL", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→"}

static var keys: Dictionary = {}       ## işlem -> fiziksel tuş
static var pads: Dictionary = {}       ## işlem -> gamepad kodu
static var pad: bool = false           ## Son girdi gamepadden geldi
static var brand: String = "xbox"
static var device: int = 0
static var vibrate: bool = true
static var version: int = 0            ## Her değişimde artar; çizilen tuş işaretleri buna bakar
static var node: Binds
static var capturing: bool = false      ## Ayar ekranı yeni tuş bekliyor
static var brand_pick: String = "auto"  ## auto, xbox, ps

func _ready() -> void:
	node = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy)
	if not Input.get_connected_joypads().is_empty(): _use(Input.get_connected_joypads()[0])

# --- Atamalar -------------------------------------------------------------------
static func setup(cfg: ConfigFile) -> void:
	for a in ACTIONS: keys[a] = int(ACTIONS[a][2]); pads[a] = int(ACTIONS[a][3])
	var k: Dictionary = cfg.get_value("input", "keys", {}); var p: Dictionary = cfg.get_value("input", "pads", {})
	for a in ACTIONS:
		if k.has(a) and a not in FIXED: keys[a] = int(k[a])
		if p.has(a): pads[a] = int(p[a])
	vibrate = bool(cfg.get_value("input", "vibrate", true)); brand_pick = str(cfg.get_value("input", "brand", "auto"))
	if brand_pick != "auto": brand = brand_pick
	apply()

static func store(cfg: ConfigFile) -> void:
	cfg.set_value("input", "keys", keys); cfg.set_value("input", "pads", pads); cfg.set_value("input", "vibrate", vibrate); cfg.set_value("input", "brand", brand_pick)

static func reset(gamepad: bool) -> void:
	for a in ACTIONS:
		if gamepad: pads[a] = int(ACTIONS[a][3])
		else: keys[a] = int(ACTIONS[a][2])
	apply(); UiPrefs.save()

## Tuş başka bir işteyse ikisi yer değiştirir; hiçbir iş tuşsuz kalmaz. Yer değiştiren işin kimliği döner.
static func assign(action: String, code: int, gamepad: bool) -> String:
	var map: Dictionary = pads if gamepad else keys
	var swapped := ""
	for a in map:
		if a != action and int(map[a]) == code: map[a] = map[action]; swapped = a
	map[action] = code
	apply(); UiPrefs.save()
	return swapped

static func apply() -> void:
	for a in ACTIONS:
		if InputMap.has_action(a): InputMap.action_erase_events(a)
		else: InputMap.add_action(a)
		InputMap.action_set_deadzone(a, 0.25)
		for code in [int(keys[a]), int(ARROWS.get(a, 0))]: if code > 0: _add_key(a, code)
		var p: int = int(pads[a])
		if p >= 100: _add_axis(a, p - 100, 1.0)
		elif p >= 0: _add_button(a, p)
		if STICK.has(a): _add_axis(a, STICK[a][0], STICK[a][1])
	# Pencerelerde A seçer, B geri gider; bunlar değişmez
	for q in [["ui_accept", 0], ["ui_cancel", 1]]:
		for e in InputMap.action_get_events(q[0]): if e is InputEventJoypadButton: InputMap.action_erase_event(q[0], e)
		_add_button(q[0], q[1])
	version += 1
	if node: node.changed.emit()

static func _add_key(a: String, code: int) -> void:
	var e := InputEventKey.new(); e.physical_keycode = code as Key; InputMap.action_add_event(a, e)
static func _add_button(a: String, b: int) -> void:
	var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; e.device = -1; InputMap.action_add_event(a, e)
static func _add_axis(a: String, axis: int, v: float) -> void:
	var e := InputEventJoypadMotion.new(); e.axis = axis as JoyAxis; e.axis_value = v; e.device = -1; InputMap.action_add_event(a, e)

# --- Sürüş ----------------------------------------------------------------------
## Gamepadde gaz ve fren tetiktedir; çubuk yalnızca direksiyon olur, yukarı itince araba kendiliğinden gitmez.
static func throttle() -> float:
	var t: float = Input.get_axis("brake", "gas")
	return t if pad else clampf(t + Input.get_axis("move_down", "move_up"), -1.0, 1.0)
static func steer() -> float:
	var v: float = Input.get_axis("move_left", "move_right")
	return signf(v) * pow(absf(v), 1.35) if pad else v

# --- Adlar ve simgeler -------------------------------------------------------------
static func key_name(code: int) -> String:
	if code <= 0: return "-"
	if NAMES.has(code): return Loc.t(NAMES[code])
	var real: int = DisplayServer.keyboard_get_keycode_from_physical(code as Key) if DisplayServer.get_name() != "headless" and not OS.has_feature("web") else code
	return OS.get_keycode_string(real as Key).to_upper()

static func pad_icon(code: int) -> String:
	var g: Dictionary = GLYPH[brand]
	return "pad_" + str(g.get(code, GLYPH["both"].get(code, "menu")))

static func pad_name(code: int) -> String:
	var ps: bool = brand == "ps"
	return {0: "×" if ps else "A", 1: "○" if ps else "B", 2: "□" if ps else "X", 3: "△" if ps else "Y", 4: "Share" if ps else "View", 6: "Options" if ps else "Menu", 7: "L3", 8: "R3",
		9: "L1" if ps else "LB", 10: "R1" if ps else "RB", 11: "↑", 12: "↓", 13: "←", 14: "→", 104: "L2" if ps else "LT", 105: "R2" if ps else "RT"}.get(code, str(code))

## Cümle içinde geçen tuş adı
static func word(action: String) -> String: return "[" + (pad_name(int(pads[action])) if pad and int(pads[action]) >= 0 else key_name(int(keys[action]))) + "]"

# --- Alet algılama -------------------------------------------------------------------
static func brand_of(joy_name: String, vendor: int) -> String:
	var n := joy_name.to_lower()
	if vendor == 0x054c: return "ps"
	for w in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"]: if w in n: return "ps"
	return "ps" if n == "wireless controller" else "xbox"

static func connected() -> bool: return not Input.get_connected_joypads().is_empty()
static func device_name() -> String: return Input.get_joy_name(device) if connected() else ""

func _on_joy(dev: int, on: bool) -> void:
	if on:
		_use(dev)
		GameState.notify(Loc.f("Gamepad bağlandı: %s", ["DualShock / DualSense" if brand == "ps" else "Xbox"]), "good")
		return
	if dev != device: return
	_switch(false)
	GameState.notify("Gamepad bağlantısı koptu, klavyeye dönüldü.", "warn")

func _use(dev: int) -> void:
	device = dev
	brand = brand_of(Input.get_joy_name(dev), int(Input.get_joy_info(dev).get("vendor_id", 0)))
	if brand_pick != "auto": brand = brand_pick
	version += 1; changed.emit()

static func pick_brand(id: String) -> void:
	brand_pick = id; UiPrefs.save()
	if id != "auto": brand = id
	if connected(): node._use(device)
	else: version += 1; node.changed.emit()

## Yön tuşlarının o anki yönü (mini oyunlar için)
static func dpad() -> Vector2:
	if not pad: return Vector2.ZERO
	return Vector2(float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT)), float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP)))

func _switch(to_pad: bool) -> void:
	if pad == to_pad: return
	pad = to_pad; version += 1; changed.emit()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		if e.device >= 0 and e.device != device and e.device in Input.get_connected_joypads(): _use(e.device)
		_switch(true)
	elif e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch: _switch(false)

## Ekran sarsıntısı gamepadde titreşim olur.
func _process(_delta: float) -> void:
	if not pad or not vibrate or not connected() or GameState.time_paused: return
	var k: float = clampf(Juice.trauma * 0.8 + Juice.felt() * 0.10, 0.0, 1.0)
	if k > 0.06: Input.start_joy_vibration(device, k * 0.6, k * 0.5, 0.08)
