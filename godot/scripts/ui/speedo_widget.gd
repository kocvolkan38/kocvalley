extends Control
class_name SpeedoWidget
## Tasarıma uyumlu sürüş göstergesi: analog devir kadranı, hız, vites, analog/dijital km sayacı,
## yakıt çubuğu + yanıp sönen düşük yakıt ikazı ve (varsa) nitro / drift.

const DIAL := preload("res://assets/ui/kit/dial.png")

var speed_kmh: int = 0
var nos_active: bool = false
var nos_level: float = 1.0
var has_nos: bool = false
var is_drifting: bool = false
var drift_score: int = 0
var rpm: float = 0.0
var gear: String = "1"
var fuel: float = 50.0
var max_fuel: float = 50.0
var odometer_km: float = 0.0
var digital_odo: bool = false

var _pop: float = 0.0
var _smooth: float = 0.0
var _wait: float = 0.0
var _blink: float = 0.0
var shown_kmh: int = 0

func set_gear(g: String) -> void:
	if g != gear: gear = g; _pop = 0.22

func _process(delta: float) -> void:
	if not visible: return
	_pop = maxf(0.0, _pop - delta)
	_blink += delta
	_smooth = lerpf(_smooth, float(speed_kmh), 1.0 - exp(-14.0 * delta)); _wait -= delta
	if _wait <= 0.0: _wait = 0.08; shown_kmh = 0 if speed_kmh == 0 and _smooth < 1.0 else int(round(_smooth))
	queue_redraw()

func _draw() -> void:
	draw_style_box(UiKit.box("hud"), Rect2(Vector2.ZERO, size))

	# 1) Sol üst: kompakt 60x60 devir kadranı
	var o := Vector2(10, 10)
	draw_texture_rect(DIAL, Rect2(o, Vector2(60, 60)), false)
	var c := o + Vector2(30, 30)
	var a: float = deg_to_rad(140.0 + 260.0 * clampf(rpm, 0.0, 1.04))
	var v := Vector2(cos(a), sin(a))
	draw_line(c - v * 5.0, c + v * 20.0, Color("#2f1c10"), 4.5)
	draw_line(c - v * 4.0, c + v * 19.0, Color("#2488e8") if nos_active else Color("#d8372a"), 2.2)
	draw_rect(Rect2(c - Vector2(3.5, 3.5), Vector2(7, 7)), Color("#2f1c10"))
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color("#e0b23a"))

	# 2) Sağ üst: hız rakamı + vites kutusu
	var x := 78.0
	var w: float = size.x - x - 12.0
	UiKit.draw_text(self, Vector2(x, 31), str(shown_kmh), 24, UiKit.INK)
	UiKit.draw_text(self, Vector2(x + 48, 31), Loc.t("km/s"), 16, UiKit.SOFT)

	var up: float = 2.0 if _pop > 0.10 else 0.0
	draw_style_box(UiKit.box("inset_dark"), Rect2(x + w - 24, 9 - up, 24, 26))
	if _pop > 0.0: draw_rect(Rect2(x + w - 22, 11 - up, 20, 22), Color(1.0, 0.72, 0.23, 0.45))
	UiKit.draw_text(self, Vector2(x + w - 24, 29 - up), gear, 16, Color("#ffd98a") if _pop <= 0.0 else Color("#fff6dc"), HORIZONTAL_ALIGNMENT_CENTER, 24)

	# 3) Orta satır: KM sayacı (çoğu araçta analog tambur, lüks/modern araçlarda dijital ekran)
	_draw_odometer(x, 42.0, w)

	# 4) Alt satır: Yakıt göstergesi + yanıp sönen düşük yakıt ikazı
	var f_ratio: float = clampf(fuel / maxf(1.0, max_fuel), 0.0, 1.0)
	var f_empty: bool = fuel <= 0.05
	var f_low: bool = f_ratio <= 0.18
	var blink_on: bool = sin(_blink * (12.0 if f_empty else 6.5)) > -0.15

	var fy := 74.0
	var fx := 12.0
	var ftex: Texture2D = UiKit.icon_tex("fuel")
	if f_low:
		# Düşük / bitik yakıtta yanıp sönen kırmızı-kehribar ikaz zemini ve yakıt bidonu simgesi
		var warn_r := Rect2(fx - 2, fy - 2, 22, 22)
		draw_rect(warn_r, Color("#23150e"))
		if blink_on:
			draw_rect(warn_r.grow(-2.0), Color("#e0463a") if f_empty else Color("#f2b83a"))
		if ftex and (blink_on or not f_empty):
			draw_texture_rect(ftex, Rect2(fx + 1, fy + 1, 16, 16), false, Color("#fff3d6") if blink_on else Color("#e0463a"))
	elif ftex:
		draw_texture_rect(ftex, Rect2(fx + 1, fy + 1, 16, 16), false)

	var bx := fx + 24.0
	var bw: float = size.x - bx - 52.0
	draw_style_box(UiKit.box("bar"), Rect2(bx, fy + 3, bw, 14))
	var inner_w: float = maxf(0.0, bw - 4.0)
	var fill_w: float = floorf(inner_w * f_ratio)
	if fill_w >= 2.0:
		var fcol := Color("#58c46a") if f_ratio > 0.35 else (Color("#f2b83a") if not f_low else (Color("#e0463a") if blink_on else Color("#b3301f")))
		draw_rect(Rect2(bx + 2, fy + 5, fill_w, 10), fcol)
		draw_rect(Rect2(bx + 2, fy + 5, fill_w, 2), fcol.lightened(0.28))
	# Çeyrek çizgileri
	for q in [0.25, 0.5, 0.75]:
		draw_rect(Rect2(roundf(bx + 2.0 + inner_w * q), fy + 5, 1, 10), Color(0.14, 0.08, 0.05, 0.45))

	var lbl_x := bx + bw + 4.0
	if f_empty:
		UiKit.draw_text(self, Vector2(lbl_x, fy + 16), Loc.t("BOŞ!"), 16, Color("#e0463a") if blink_on else Color("#6b4727"), HORIZONTAL_ALIGNMENT_LEFT, 46)
	else:
		UiKit.draw_text(self, Vector2(lbl_x, fy + 16), Loc.f("%dL", [int(ceil(fuel))]), 16, Color("#b3301f") if f_low and blink_on else UiKit.INK, HORIZONTAL_ALIGNMENT_LEFT, 46)

	# 5) En altta ince nitro çubuğu ya da drift rozeti (yalnızca aktif/takılıysa)
	if is_drifting or drift_score > 10:
		draw_style_box(UiKit.box("tag_gold"), Rect2(12, 95, size.x - 24, 16))
		UiKit.draw_text(self, Vector2(12, 109), Loc.f("DRIFT +%d", [drift_score]), 16, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, size.x - 24)
	elif has_nos:
		draw_style_box(UiKit.box("bar"), Rect2(12, 96, size.x - 24, 10))
		var nw: float = floorf((size.x - 28.0) * nos_level)
		if nw >= 4.0:
			draw_style_box(UiKit.box("fill_cyan" if nos_active else "fill_orange"), Rect2(14, 98, nw, 6))

func _draw_odometer(x: float, y: float, w: float) -> void:
	var km_clamped: float = clampf(odometer_km, 0.0, 999999.9)
	var whole: int = int(floor(km_clamped))
	var tenth: int = int(floor((km_clamped - float(whole)) * 10.0)) % 10
	if digital_odo:
		# Lüks ve modern spor araçlar: koyu dijital LCD km ekranı
		var box_r := Rect2(x, y, w, 22)
		draw_rect(box_r, Color("#23150e"))
		draw_rect(box_r.grow(-2.0), Color("#111920"))
		draw_rect(Rect2(x + 2, y + 2, w - 4, 2), Color("#1c2d38"))
		var txt := "%06d.%d km" % [whole, tenth]
		UiKit.draw_text(self, Vector2(x + 6, y + 18), txt, 16, Color("#7df9ff"), HORIZONTAL_ALIGNMENT_RIGHT, w - 12)
	else:
		# Klasik ve standart araçlar: analog dönen mekanik tamburlu km sayacı
		var digits_str := "%06d" % whole
		var dw := 14.0
		var total_w: float = dw * 7.0 + 4.0
		var ox := x
		var box_r := Rect2(ox, y, total_w, 22)
		draw_rect(box_r, Color("#23150e"))
		draw_rect(box_r.grow(-2.0), Color("#1a1920"))
		for i in range(6):
			var dx := ox + 2.0 + float(i) * dw
			draw_rect(Rect2(dx, y + 2, dw - 1.0, 18), Color("#26262f"))
			draw_rect(Rect2(dx, y + 2, dw - 1.0, 3), Color("#17181d"))
			draw_rect(Rect2(dx, y + 17, dw - 1.0, 3), Color("#17181d"))
			UiKit.draw_text(self, Vector2(dx, y + 18), digits_str[i], 16, Color("#f4f0e6"), HORIZONTAL_ALIGNMENT_CENTER, dw - 1.0)
		# Sağda onda-bir km tamburu (krem zemin üstüne koyu kırmızı rakam — klasik Tofaş/90'lar detayı)
		var tx := ox + 2.0 + 6.0 * dw
		draw_rect(Rect2(tx, y + 2, dw - 1.0, 18), Color("#efe8d8"))
		draw_rect(Rect2(tx, y + 2, dw - 1.0, 2), Color("#aca290"))
		draw_rect(Rect2(tx, y + 18, dw - 1.0, 2), Color("#aca290"))
		UiKit.draw_text(self, Vector2(tx, y + 18), str(tenth), 16, Color("#b3301f"), HORIZONTAL_ALIGNMENT_CENTER, dw - 1.0)
		UiKit.draw_text(self, Vector2(ox + total_w + 4.0, y + 18), "km", 16, UiKit.SOFT)
