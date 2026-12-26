class_name QuickButton
extends Button
## Küçük kısayol düğmesi: tek simge, köşede tuş harfi (yalnızca klavyede) ve isteğe bağlı bildirim balonu.

var icon_name: String = ""
var action: String = ""       ## Kısayolun işi; harfi Binds verir
var _seen: int = -1
var badge: int = 0: set = _set_badge
var _hover: float = 0.0

static func make(ic: String, tip: String, key: String, cb: Callable, px: int = 44) -> QuickButton:
	var b := QuickButton.new()
	b.icon_name = ic; b.action = key
	b.tooltip_text = Loc.t(tip)
	b.custom_minimum_size = Vector2(px, px)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(func(): RetroAudio.click(); cb.call())
	return b

func _set_badge(n: int) -> void:
	if n != badge: badge = n; queue_redraw()

func _process(delta: float) -> void:
	if _seen != Binds.version: _seen = Binds.version; queue_redraw()
	var to: float = 1.0 if is_hovered() and not UiPrefs.is_touch() else 0.0
	if is_equal_approx(_hover, to): return
	_hover = move_toward(_hover, to, delta * 8.0)
	queue_redraw()

func _draw() -> void:
	var down: bool = is_pressed()
	draw_style_box(UiKit.box("quick_down" if down else ("quick_hover" if _hover > 0.5 else "quick")), Rect2(Vector2.ZERO, size))
	var px: float = 32.0
	var at: Vector2 = ((size - Vector2(px, px)) * 0.5 + Vector2(0, 2.0 if down else -2.0 * _hover)).round()
	var tex := UiKit.icon_tex(icon_name)
	if tex: draw_texture_rect(tex, Rect2(at, Vector2(px, px)), false)
	if action != "" and Binds.pad:
		draw_texture_rect(UiKit.icon_tex(Binds.pad_icon(int(Binds.pads[action]))), Rect2(roundf((size.x - 32.0) * 0.5), size.y - 2.0, 32, 32), false)
	elif action != "" and not UiPrefs.is_touch():
		var key_text := Binds.key_name(int(Binds.keys[action]))
		var w: float = PixelFont.width(key_text, "small") * 2.0 + 6.0
		draw_rect(Rect2(size.x - w, size.y - 14, w, 14), Color("#23150e"))
		draw_rect(Rect2(size.x - w + 2, size.y - 12, w - 4, 10), UiKit.CREAM)
		UiKit.draw_text(self, Vector2(size.x - w + 3, size.y - 2), key_text, 16, UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, -1, Color.TRANSPARENT, "small")
	if badge > 0:
		var t := str(badge)
		var bw: float = maxf(20.0, PixelFont.width(t) * 2.0 + 10.0)
		draw_style_box(UiKit.box("badge"), Rect2(size.x - bw + 6, -8, bw, 20))
		UiKit.draw_text(self, Vector2(size.x - bw + 6, 9), t, 16, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, bw)
