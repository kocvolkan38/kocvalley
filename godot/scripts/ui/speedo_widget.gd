extends Control
class_name SpeedoWidget
## Kompakt sürüş göstergesi: küçük analog devir kadranı, hız rakamı, vites kutusu ve yalnızca takılıysa nitro / drift.

const DIAL := preload("res://assets/ui/kit/dial.png")

var speed_kmh: int = 0
var nos_active: bool = false
var nos_level: float = 1.0
var has_nos: bool = false
var is_drifting: bool = false
var drift_score: int = 0
var rpm: float = 0.0
var gear: String = "1"
var _pop: float = 0.0
var _smooth: float = 0.0
var _wait: float = 0.0
var shown_kmh: int = 0

func set_gear(g: String) -> void:
	if g != gear: gear = g; _pop = 0.22

func _process(delta: float) -> void:
	if not visible: return
	_pop = maxf(0.0, _pop - delta)
	_smooth = lerpf(_smooth, float(speed_kmh), 1.0 - exp(-14.0 * delta)); _wait -= delta
	if _wait <= 0.0: _wait = 0.08; shown_kmh = 0 if speed_kmh == 0 and _smooth < 1.0 else int(round(_smooth))
	queue_redraw()

func _draw() -> void:
	draw_style_box(UiKit.box("hud"), Rect2(Vector2.ZERO, size))
	# Kompakt 60x60 devir kadranı (göze batmayan ölçülü boyut)
	var o := Vector2(10, 10)
	draw_texture_rect(DIAL, Rect2(o, Vector2(60, 60)), false)
	var c := o + Vector2(30, 30)
	var a: float = deg_to_rad(140.0 + 260.0 * clampf(rpm, 0.0, 1.04))
	var v := Vector2(cos(a), sin(a))
	draw_line(c - v * 5.0, c + v * 20.0, Color("#2f1c10"), 4.5)
	draw_line(c - v * 4.0, c + v * 19.0, Color("#2488e8") if nos_active else Color("#d8372a"), 2.2)
	draw_rect(Rect2(c - Vector2(3.5, 3.5), Vector2(7, 7)), Color("#2f1c10"))
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color("#e0b23a"))

	var x := 78.0
	var w: float = size.x - x - 12.0
	UiKit.draw_text(self, Vector2(x, 33), str(shown_kmh), 24, UiKit.INK)
	UiKit.draw_text(self, Vector2(x + 48, 33), Loc.t("km/s"), 16, UiKit.SOFT)

	# Kompakt vites kutusu
	var up: float = 2.0 if _pop > 0.10 else 0.0
	draw_style_box(UiKit.box("inset_dark"), Rect2(x + w - 22, 11 - up, 22, 26))
	if _pop > 0.0: draw_rect(Rect2(x + w - 20, 13 - up, 18, 22), Color(1.0, 0.72, 0.23, 0.45))
	UiKit.draw_text(self, Vector2(x + w - 22, 31 - up), gear, 16, Color("#ffd98a") if _pop <= 0.0 else Color("#fff6dc"), HORIZONTAL_ALIGNMENT_CENTER, 22)

	# Alt satır: drift varsa drift rozeti, yoksa ve nitro takılıysa ince nitro çubuğu
	if is_drifting or drift_score > 10:
		draw_style_box(UiKit.box("tag_gold"), Rect2(x, 46, w, 20))
		UiKit.draw_text(self, Vector2(x, 62), Loc.f("DRIFT +%d", [drift_score]), 16, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, w)
	elif has_nos:
		draw_style_box(UiKit.box("bar"), Rect2(x, 50, w, 12))
		var fill: float = floorf((w - 4.0) * nos_level)
		if fill >= 4.0:
			draw_style_box(UiKit.box("fill_cyan" if nos_active else "fill_orange"), Rect2(x + 2, 52, fill, 8))
