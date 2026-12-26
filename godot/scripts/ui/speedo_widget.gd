extends Control
class_name SpeedoWidget
## Stardew Valley × Classic 90s Analog Tuner Gauge Cluster!
## Warm carved-walnut casing, brass dial bezel, vintage cream-parchment speedometer face
## with sweeping classic crimson needle, wooden gear window, warm NOS bar & golden Drift badge.

var speed_kmh: int = 0
var nos_active: bool = false
var is_drifting: bool = false
var drift_score: int = 0
var _smooth_ratio: float = 0.0

func _process(delta: float) -> void:
	if not visible: return
	var target: float = clampf(float(speed_kmh) / 220.0, 0.0, 1.0)
	_smooth_ratio = lerpf(_smooth_ratio, target, 1.0 - exp(-11.0 * delta))
	queue_redraw()

func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = size.x
	var h: float = size.y

	# 1. Soft drop shadow + Carved Walnut outer frame + Warm Parchment dashboard face
	draw_rect(Rect2(3, 4, w, h), Color(0.08, 0.04, 0.02, 0.42))
	draw_rect(Rect2(0, 0, w, h), Color("#3b2112"))
	draw_rect(Rect2(3, 3, w - 6, h - 6), Color("#8c552b"))
	draw_rect(Rect2(6, 6, w - 12, h - 12), Color("#f4e5c3"))
	draw_rect(Rect2(6, 6, w - 12, h - 12), Color("#c29b62"), false, 1.5)

	# 2. Classic Vintage Analog Speedometer Dial on the Left
	var center := Vector2(52.0, h * 0.50)
	var rad: float = 36.0
	draw_circle(center, rad + 4.0, Color("#3b2112")) # Dark walnut bezel ring
	draw_circle(center, rad + 2.0, Color("#c99944")) # Brushed brass ring
	draw_circle(center, rad, Color("#faf3e0"))       # Vintage ivory dial face

	var start_a: float = deg_to_rad(140.0)
	var sweep: float = deg_to_rad(260.0)
	# Subtle warm dial arc + crimson redline band (170..220 km/h)
	draw_arc(center, rad - 5.0, start_a, start_a + sweep, 28, Color("#dcc9a3"), 3.0)
	draw_arc(center, rad - 5.0, start_a + sweep * 0.78, start_a + sweep, 10, Color("#c9382b"), 3.5)

	# Crisp radial gauge ticks (0..220 km/h)
	for i in range(12):
		var t: float = float(i) / 11.0
		var a: float = start_a + sweep * t
		var p_out: Vector2 = center + Vector2(cos(a), sin(a)) * (rad - 2.0)
		var p_in: Vector2 = center + Vector2(cos(a), sin(a)) * (rad - (8.0 if i % 2 == 0 else 5.0))
		var tcol: Color = Color("#b82b23") if t >= 0.78 else Color("#4a2c16")
		draw_line(p_in, p_out, tcol, 1.8 if i % 2 == 0 else 1.2)

	# Sweeping Classic Crimson Analog Needle
	var needle_a: float = start_a + sweep * _smooth_ratio
	var tip: Vector2 = center + Vector2(cos(needle_a), sin(needle_a)) * (rad - 8.0)
	var tail: Vector2 = center - Vector2(cos(needle_a), sin(needle_a)) * 8.0
	draw_line(tail, tip, Color("#3b2112"), 3.2)
	draw_line(tail, tip, Color("#e03c28") if not nos_active else Color("#2488e8"), 1.8)
	draw_circle(center, 4.5, Color("#3b2112"))
	draw_circle(center, 2.8, Color("#d9a848"))

	# Crisp Vintage Odometer Digital Speed Box at bottom of dial
	draw_rect(Rect2(center.x - 19, center.y + 11, 38, 15), Color("#3b2112"))
	draw_rect(Rect2(center.x - 18, center.y + 12, 36, 13), Color("#26170e"))
	draw_string(font, Vector2(center.x - 18, center.y + 22), "%d" % speed_kmh, HORIZONTAL_ALIGNMENT_CENTER, 36, 11, Color("#ffe8a3"))
	draw_string(font, Vector2(center.x - 20, center.y + 34), "KM/H", HORIZONTAL_ALIGNMENT_CENTER, 40, 8, Color("#5c3a1f"))

	# 3. Right Side: Vintage Gear Badge + Warm NOS Gauge + Drift Indicator
	var rx: float = 100.0
	var rw: float = w - rx - 14.0
	var gear: int = clampi(1 + speed_kmh / 36, 1, 6)

	# Gear pill (recessed warm oak box)
	draw_rect(Rect2(rx, 13, rw, 22), Color("#e6d1a5"))
	draw_rect(Rect2(rx, 13, rw, 22), Color("#8c552b"), false, 1.5)
	draw_string(font, Vector2(rx + 8, 28), "VİTES", HORIZONTAL_ALIGNMENT_LEFT, 60, 10, Color("#5c3a1f"))
	draw_rect(Rect2(rx + rw - 28, 15, 24, 18), Color("#4d2c15"))
	draw_string(font, Vector2(rx + rw - 28, 28), "%d" % gear, HORIZONTAL_ALIGNMENT_CENTER, 24, 12, Color("#ffdf73"))

	# NOS Bar (warm walnut trough, golden-amber idle -> bright azure when boosting!)
	draw_string(font, Vector2(rx, 48), "NOS NİTRO AKTİF!" if nos_active else "NOS BASINCI [SHIFT]", HORIZONTAL_ALIGNMENT_LEFT, rw + 4.0, 9, Color("#1b6ec2") if nos_active else Color("#5c3a1f"))
	draw_rect(Rect2(rx, 52, rw, 10), Color("#3b2112"))
	draw_rect(Rect2(rx + 2, 54, rw - 4, 6), Color("#26160d"))
	var nos_fill: float = 1.0 if nos_active else clampf(0.28 + _smooth_ratio * 0.65, 0.28, 0.94)
	var nos_col: Color = Color("#2aa8f0") if nos_active else Color("#d98a26")
	draw_rect(Rect2(rx + 2, 54, (rw - 4) * nos_fill, 6), nos_col)

	# Drift Combo Pill OR subtle sepia key hint
	if is_drifting or drift_score > 10:
		draw_rect(Rect2(rx, 68, rw, 20), Color("#d9821e"))
		draw_rect(Rect2(rx, 68, rw, 20), Color("#4d280c"), false, 1.5)
		draw_string(font, Vector2(rx, 82), "DRIFT +%d" % drift_score, HORIZONTAL_ALIGNMENT_CENTER, rw, 11, Color("#fff7db"))
	else:
		draw_string(font, Vector2(rx, 81), "[SPACE] El Freni Drifti", HORIZONTAL_ALIGNMENT_LEFT, rw + 6.0, 9, Color("#734f30"))
