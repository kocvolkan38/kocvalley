class_name KeyCap
extends Control
## Bir işin tuşu: klavyede harfli kapak, gamepadde düğme simgesi. Alet ya da atama değişince kendini yeniler.

var action: String = ""
var code: int = -2            ## action yerine doğrudan kod (ayar ekranı); -2 kullanılmıyor
var as_pad: bool = false
var _seen: int = -1

static func make(a: String) -> KeyCap:
	var k := KeyCap.new(); k.action = a
	return k
static func fixed(c: int, gamepad: bool) -> KeyCap:
	var k := KeyCap.new(); k.code = c; k.as_pad = gamepad
	return k

static func width_of(a: String) -> float:
	if Binds.pad and int(Binds.pads[a]) >= 0: return 32.0
	return maxf(26.0, PixelFont.width(Binds.key_name(int(Binds.keys[a]))) * 2.0 + 14.0)

## Tuş işaretini verilen yere çizer, genişliğini döndürür. at: sol üst köşe, yükseklik 32
static func paint(ci: CanvasItem, at: Vector2, gamepad: bool, c: int) -> float:
	if gamepad and c >= 0:
		ci.draw_texture_rect(UiKit.icon_tex(Binds.pad_icon(c)), Rect2(at, Vector2(32, 32)), false)
		return 32.0
	var t := Binds.key_name(c); var w: float = maxf(26.0, PixelFont.width(t) * 2.0 + 14.0)
	ci.draw_style_box(UiKit.box("key"), Rect2(at + Vector2(0, 3), Vector2(w, 26)))
	UiKit.draw_text(ci, at + Vector2(0, 22), t, 16, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER, w)
	return w

func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_vertical = Control.SIZE_SHRINK_CENTER
func _ready() -> void: _sync()
func _process(_d: float) -> void: if _seen != Binds.version: _sync()
func _pad() -> bool: return as_pad if code != -2 else Binds.pad and _pad_code() >= 0
## Yürüme işleri gamepadde çubuktadır; işareti yön tuşudur
func _pad_code() -> int: return int({"move_up": 11, "move_down": 12, "move_left": 13, "move_right": 14}.get(action, Binds.pads[action]))
func _code() -> int: return code if code != -2 else (_pad_code() if _pad() else int(Binds.keys[action]))
func _sync() -> void:
	_seen = Binds.version
	custom_minimum_size = Vector2(32.0 if _pad() and _code() >= 0 else maxf(26.0, PixelFont.width(Binds.key_name(_code())) * 2.0 + 14.0), 32)
	queue_redraw()
func _draw() -> void: paint(self, Vector2.ZERO, _pad(), _code())
