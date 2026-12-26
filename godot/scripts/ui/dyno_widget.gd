extends Control
class_name DynoGraphWidget
## Live animated SLRR-style Dyno HP & Torque RPM graph widget!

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
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color("#12161f"))
	draw_rect(r, Color("#36f5ff"), false, 2.0)

	# Grid lines
	for i in range(1, 5):
		var y := size.y * float(i) / 5.0
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.09), 1.0)
	for j in range(1, 8):
		var x := size.x * float(j) / 8.0
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.09), 1.0)

	# Draw HP (cyan) and Torque (orange) curves up to _progress
	var steps := 24
	var max_val := maxf(300.0, maxf(peak_hp, peak_nm) * 1.15)
	var hp_pts := PackedVector2Array()
	var nm_pts := PackedVector2Array()
	var max_idx := maxi(1, int(round(float(steps) * _progress)))
	for i in range(max_idx + 1):
		var t: float = float(i) / float(steps) # 0..1 RPM (1000..8000)
		var hp_curve: float = sin(clampf(t * 1.18, 0.0, 1.0) * PI * 0.62) * peak_hp
		var nm_curve: float = sin(clampf(t * 1.35 + 0.15, 0.0, 1.0) * PI * 0.65) * peak_nm
		var px: float = 16.0 + t * (size.x - 32.0)
		var py_hp: float = size.y - 18.0 - (hp_curve / max_val) * (size.y - 36.0)
		var py_nm: float = size.y - 18.0 - (nm_curve / max_val) * (size.y - 36.0)
		hp_pts.append(Vector2(px, py_hp))
		nm_pts.append(Vector2(px, py_nm))

	if hp_pts.size() >= 2:
		draw_polyline(hp_pts, Color("#36f5ff"), 3.0)
		draw_polyline(nm_pts, Color("#ff9f43"), 2.5)

	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(12, 18), "DYNO: %d HP (Mavi)  |  %d Nm (Turuncu)" % [int(peak_hp), int(peak_nm)], HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 12, Color("#e6f7ff"))
	draw_string(f, Vector2(12, size.y - 5), "1000 RPM                                                 8000 RPM", HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 10, Color("#8ea2b8"))
