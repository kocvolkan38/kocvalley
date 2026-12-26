extends Control
class_name DynoGraphWidget
## Dyno ekranı: güç ve tork eğrileri canlı çizilir.

const HP_COL := Color("#36f5ff")
const NM_COL := Color("#ff9f43")

var peak_hp: float = 120.0
var peak_nm: float = 150.0
var _progress: float = 1.0
var _running: bool = false

func run_test(hp: float, nm: float) -> void:
	peak_hp = hp
	peak_nm = nm
	_progress = 0.0
	_running = true
	RetroAudio.play_dyno_rev()
	queue_redraw()

func _process(delta: float) -> void:
	if _running:
		_progress = minf(1.0, _progress + delta * 0.72)
		if _progress >= 1.0:
			_running = false
		queue_redraw()

func _draw() -> void:
	draw_style_box(UiKit.box("inset_dark"), Rect2(Vector2.ZERO, size))
	var area := Rect2(16, 36, size.x - 32.0, size.y - 64.0)
	for i in range(5): draw_rect(Rect2(area.position.x, roundf(area.position.y + area.size.y * i / 4.0), area.size.x, 2), Color(1, 1, 1, 0.07))
	for j in range(8): draw_rect(Rect2(roundf(area.position.x + area.size.x * j / 7.0), area.position.y, 2, area.size.y), Color(1, 1, 1, 0.07))
	# Eğriler 4 piksellik basamaklarla çizilir
	var max_val := maxf(300.0, maxf(peak_hp, peak_nm) * 1.15)
	var cols: int = int(area.size.x / 4.0)
	for i in range(int(cols * _progress)):
		var t: float = float(i) / cols
		for q in [[sin(clampf(t * 1.35 + 0.15, 0.0, 1.0) * PI * 0.65) * peak_nm, NM_COL], [sin(clampf(t * 1.18, 0.0, 1.0) * PI * 0.62) * peak_hp, HP_COL]]:
			var y: float = area.end.y - roundf(q[0] / max_val * area.size.y / 4.0) * 4.0
			draw_rect(Rect2(area.position.x + i * 4.0, y, 4, 4), q[1])
			draw_rect(Rect2(area.position.x + i * 4.0, y + 4, 4, area.end.y - y - 4), Color(q[1], 0.06))
	draw_rect(Rect2(16, 14, 12, 12), HP_COL)
	var hp_text: String = Loc.f("%d HP", [int(peak_hp)])
	UiKit.draw_text(self, Vector2(36, 27), hp_text, 16, HP_COL)
	var nx: float = maxf(136.0, 36.0 + PixelFont.width(hp_text) * 2 + 18.0)
	draw_rect(Rect2(nx, 14, 12, 12), NM_COL)
	UiKit.draw_text(self, Vector2(nx + 20, 27), Loc.f("%d Nm", [int(peak_nm)]), 16, NM_COL)
	UiKit.draw_text(self, Vector2(16, size.y - 10), Loc.f("%d dev/dk", [1000]), 16, UiKit.NIGHT_SOFT)
	UiKit.draw_text(self, Vector2(16, size.y - 10), Loc.f("%d dev/dk", [8000]), 16, UiKit.NIGHT_SOFT, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 32)
