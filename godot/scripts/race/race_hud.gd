class_name RaceHud
extends Control
## Yarış içi göstergeler: sıra, tur, süre, sıralama listesi, start ışıkları ve uyarılar.

const CYAN := Color("#36f5ff")
const CREAM := Color("#fff3d6")
const GOLD := Color("#f5c83a")
const DARK_EDGE := Color("#121319")

var session: RaceSession = null
var _go_flash: float = 0.0
var _was_countdown: bool = false

static func fmt(t: float) -> String:
	if t < 0.0: return "--:--.--"
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	visible = session != null and session.is_running()
	if not visible:
		_was_countdown = false
		_go_flash = 0.0
		return
	var counting: bool = session.state == RaceSession.State.COUNTDOWN
	if _was_countdown and not counting: _go_flash = 0.9
	_was_countdown = counting
	_go_flash = maxf(0.0, _go_flash - delta)
	queue_redraw()

func _text(p: Vector2, t: String, sz: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	UiKit.draw_text(self, p, t, sz, col, align, w)

func _draw() -> void:
	if session == null or not session.is_running() or session.me == null: return
	if session.pit != null and session.pit.raining: _draw_rain()
	var order := session.ranking()
	var place: int = order.find(session.me) + 1

	# Sol üst: sıra + tur + süre
	if session.drift != null:
		_draw_drift()
		return
	if session.drag != null:
		_draw_drag(session.drag)
		return
	draw_style_box(UiKit.box("hud_dark"), Rect2(14, 14, 290, 116))
	_text(Vector2(28, 90), str(place), 72, GOLD if place == 1 else CREAM)
	_text(Vector2(78, 90), "/%d" % order.size(), 24, Color(CREAM, 0.7))
	_text(Vector2(140, 44), Loc.f("TUR %d/%d", [session.me.lap, session.laps]), 24, CREAM)
	_text(Vector2(140, 72), fmt(session.elapsed if session.mode != "time" else (maxf(0.0, session.elapsed - session.me.lap_start) if session.me.lap_start >= 0.0 else 0.0)), 24, CYAN)
	_text(Vector2(140, 96), Loc.f("En iyi %s", [fmt(session.me.best_lap if session.me.best_lap > 0.0 else -1.0)]), 16, Color(CREAM, 0.75))
	# Yarışın ilerlemesi
	var ratio: float = clampf(session.me.progress / (session.path.length * float(session.laps)), 0.0, 1.0)
	draw_style_box(UiKit.box("bar"), Rect2(26, 106, 266, 12))
	var fill: float = floorf(262.0 * ratio)
	if fill >= 4.0: draw_style_box(UiKit.box("fill_gold"), Rect2(28, 108, fill, 8))

	if session.pit != null: _draw_pit(session.pit)

	# Sağ üst: sıralama ve farklar
	var x: float = size.x - 284.0
	for i in range(order.size()):
		var c := order[i]
		var y: float = 14.0 + float(i) * 34.0
		draw_style_box(UiKit.box("card_dark", null, Color(0.75, 1.35, 1.5) if c.is_player else Color.WHITE), Rect2(x, y, 270, 32))
		draw_rect(Rect2(x + 4, y + 6, 6, 18), CYAN if c.is_player else c.neon)
		_text(Vector2(x + 18, y + 22), str(i + 1), 16, GOLD if i == 0 else CREAM)
		_text(Vector2(x + 40, y + 22), Loc.t(c.name), 16, CREAM)
		var gap: String = ""
		if session.mode == "time": gap = fmt(c.best_lap if c.best_lap > 0.0 else -1.0)
		elif c.finished: gap = fmt(c.finish_time)
		elif not c.pit_route.is_empty(): gap = Loc.t("PİTTE")
		elif not c.is_player: gap = Loc.f("%+d m", [int(round((c.progress - session.me.progress) / 12.0))])
		_text(Vector2(x + 160, y + 22), gap, 16, Color(CREAM, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 100)

	_draw_center()

func _draw_center() -> void:
	if session.state == RaceSession.State.COUNTDOWN: _draw_lights(size.x * 0.5, false)
	elif _go_flash > 0.0: _draw_lights(size.x * 0.5, true)

	# Uyarılar
	var warn: String = ""
	if session.state == RaceSession.State.RACING:
		if session.wrong_way: warn = Loc.t("TERS YÖN!")
		elif session.off_route: warn = Loc.t("ROTADAN ÇIKTIN!")
	if warn != "" and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.42:
		_center_text(warn, 250.0, 40, Color("#ff4b3e"))
	elif session.message_time > 0.0:
		_center_text(Loc.t(session.message), 210.0, 32, GOLD)
	if session.grace_left >= 0.0 and session.state == RaceSession.State.RACING:
		_center_text(Loc.f("BİTİRMEK İÇİN %d sn", [int(ceil(session.grace_left))]), 160.0, 24, Color("#ff8a5c"))

## Drift gösterisi: solda puan ve seri, sağda geçilecek puanlar.
func _draw_drift() -> void:
	var d := session.drift
	draw_style_box(UiKit.box("hud_dark"), Rect2(14, 14, 290, 116))
	_text(Vector2(28, 40), Loc.t("PUAN"), 16, Color(CREAM, 0.75))
	_text(Vector2(28, 80), str(int(d.total)), 48, GOLD)
	_text(Vector2(170, 40), Loc.f("TUR %d/%d", [session.me.lap, session.laps]), 16, CREAM)
	_text(Vector2(170, 64), fmt(session.elapsed), 16, CYAN)
	var ratio: float = clampf(session.me.progress / (session.path.length * float(session.laps)), 0.0, 1.0)
	draw_style_box(UiKit.box("bar"), Rect2(26, 106, 266, 12))
	if ratio > 0.02: draw_style_box(UiKit.box("fill_gold"), Rect2(28, 108, floorf(262.0 * ratio), 8))
	if d.chain > 5.0:
		_center_text("%d  ×%d" % [int(d.chain), d.mult()], size.y - 190.0, 48, Color("#ff8a5c").lerp(GOLD, float(d.mult()) / DriftScore.MAX_MULT))
		var w: float = 220.0 * clampf(1.0 - d.idle() / DriftScore.HOLD, 0.0, 1.0)
		draw_rect(Rect2(size.x * 0.5 - 112, size.y - 176, 224, 10), DARK_EDGE)
		draw_rect(Rect2(size.x * 0.5 - 110, size.y - 174, w, 6), CYAN)
	var rows: Array = session.setup["targets"].duplicate()
	rows.append({"id": session.me.id, "name": session.me.name, "score": int(d.total)})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	for i in range(rows.size()):
		var y: float = 14.0 + float(i) * 34.0
		var me: bool = rows[i]["id"] == session.me.id
		draw_style_box(UiKit.box("card_dark", null, Color(0.75, 1.35, 1.5) if me else Color.WHITE), Rect2(size.x - 284.0, y, 270, 32))
		_text(Vector2(size.x - 266.0, y + 22), str(i + 1), 16, GOLD if i == 0 else CREAM)
		_text(Vector2(size.x - 244.0, y + 22), Loc.t(rows[i]["name"]), 16, CREAM)
		_text(Vector2(size.x - 124.0, y + 22), str(int(rows[i]["score"])), 16, CYAN if me else Color(CREAM, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 100)
	_draw_center()

## Drag: üstte iki şeridin ilerlemesi, altta ışıklı devir göstergesi ya da lastik ısısı.
func _draw_drag(d: DragRun) -> void:
	var l := d.me
	var cx: float = roundf(size.x * 0.5)
	# İki şerit
	draw_style_box(UiKit.box("hud_dark"), Rect2(cx - 330, 58, 660, 14 + 30 * d.lanes.size()))
	for i in range(d.lanes.size()):
		var c := d.lanes[i].car
		var y: float = 66.0 + i * 30.0
		_text(Vector2(cx - 316, y + 18), Loc.t(c.name), 16, CYAN if c.is_player else CREAM)
		draw_rect(Rect2(cx - 130, y + 8, 360, 8), DARK_EDGE)
		var parts: int = 4 if d.mile else 6
		for m in range(1, parts): draw_rect(Rect2(cx - 130 + m * 360 / parts, y + 6, 2, 12), Color(CREAM, 0.35))
		var x: float = roundf(352.0 * clampf(c.progress / d.dist, 0.0, 1.0))
		draw_rect(Rect2(cx - 128, y + 10, x, 4), CYAN if c.is_player else c.neon)
		draw_rect(Rect2(cx - 130 + x, y + 3, 12, 18), DARK_EDGE); draw_rect(Rect2(cx - 128 + x, y + 5, 8, 14), CYAN if c.is_player else c.neon)
		_text(Vector2(cx + 236, y + 18), "%.2f" % (c.finish_time if c.finished else (d.clock if d.step == DragRun.Step.GO else 0.0)), 16, GOLD if c.finished else CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 80)
	var y0: float = size.y - 232.0
	if d.step == DragRun.Step.BURN:
		draw_style_box(UiKit.box("hud_dark"), Rect2(cx - 230, y0, 460, 78))
		draw_texture_rect(UiKit.icon_tex("tire"), Rect2(cx - 216, y0 + 22, 32, 32), false)
		draw_rect(Rect2(cx - 172, y0 + 30, 388, 20), DARK_EDGE)
		draw_rect(Rect2(cx - 170 + 384.0 * DragRun.HEAT_LO, y0 + 32, 384.0 * (DragRun.HEAT_HI - DragRun.HEAT_LO), 16), Color("#2f8f4a"))
		var hot: float = clampf(l.heat, 0.0, 1.0)
		draw_rect(Rect2(cx - 170, y0 + 36, roundf(384.0 * hot), 8), Color("#ff5a48") if hot > DragRun.HEAT_HI else (Color("#7be07b") if hot >= DragRun.HEAT_LO else GOLD))
		draw_rect(Rect2(cx - 174 + 384.0 * hot, y0 + 26, 6, 28), CREAM)
		_center_text(Loc.t("LASTİĞİ ISIT: GAZA BAS, YEŞİLDE BIRAK"), y0 - 14.0, 24, GOLD)
		_center_text(DesertMile.line_of(session.setup) if d.mile else MotorLeague.line_of(session.setup), 158.0, 24, CREAM)
	else:
		_draw_revs(d, cx, y0)
		if d.mile and d.step == DragRun.Step.GO: _draw_temp(l, cx, y0)
	if d.step == DragRun.Step.STAGE: _center_text(Loc.t("GAZDAN ELİNİ ÇEK, YEŞİLİ BEKLE"), y0 - 14.0, 24, GOLD)
	if d.step in [DragRun.Step.STAGE, DragRun.Step.TREE] or (d.step == DragRun.Step.GO and d.clock < 0.7): _draw_tree(d.lights, cx - 270.0)
	if session.message_time > 0.0: _center_text(Loc.t(session.message), 210.0, 32, GOLD if not session.message in ["KÖTÜ VİTES", "ERKEN ÇIKIŞ!", "DÜZ TUT!", "MOTOR KAYNADI!"] else Color("#ff5a48"))
	if d.pro and d.step == DragRun.Step.GO and not l.car.finished:
		# düz çizgi göstergesi: imleç yeşil bölgede kalmalı
		var off: float = clampf((l.car.lateral - l.car.lane) / 40.0, -1.0, 1.0)
		draw_rect(Rect2(cx - 122, y0 - 30, 244, 14), DARK_EDGE)
		draw_rect(Rect2(cx - 120, y0 - 28, 240, 10), Color("#a83a30")); draw_rect(Rect2(cx - 72, y0 - 28, 144, 10), Color("#2f8f4a"))
		draw_rect(Rect2(cx - 5 + roundf(off * 116.0), y0 - 34, 10, 22), CREAM)

## Devir göstergesi: soldan sağa yanan ışıklar; yeşil bölgede vites atılır.
func _draw_revs(d: DragRun, cx: float, y0: float) -> void:
	var l := d.me
	draw_style_box(UiKit.box("hud_dark"), Rect2(cx - 290, y0, 580, 78))
	_text(Vector2(cx - 278, y0 + 56), str(l.gear + 1), 48, GOLD)
	var r: float = d.rpm(l)
	var win: Vector2 = d.window(l)
	var n: int = 30
	for i in range(n):
		var a: float = lerpf(0.30, 1.03, float(i) / float(n - 1))
		var col: Color = Color("#3eff6b") if a >= win.x and a <= win.y else (Color("#ff3b30") if a > win.y else (GOLD if a >= 0.80 else CYAN))
		var h: float = 22.0 + float(i) * 0.7
		draw_rect(Rect2(cx - 232 + i * 14, y0 + 56 - h, 10, h), col if l.shown >= a else Color(col, 0.20))
	_text(Vector2(cx + 196, y0 + 34), "%d" % CarPhysics.kmh(l.v, d.kind), 24, CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 80)
	_text(Vector2(cx + 196, y0 + 54), Loc.t("km/s"), 16, Color(CREAM, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 80)
	var last: bool = l.gear >= d.gears() - 1
	var keys: String = Loc.t("SON VİTES") if last else (Loc.t("VİTES: EL FRENİ DÜĞMESİ") if UiPrefs.is_touch() else Loc.t("VİTES: BOŞLUK"))
	_text(Vector2(cx - 232, y0 + 72), keys, 16, Color("#3eff6b") if not last and r >= win.x and r <= win.y else Color(CREAM, 0.75))
	if l.car.has_nitro or d.pro:
		draw_rect(Rect2(cx + 60, y0 + 62, 124, 8), DARK_EDGE)
		draw_rect(Rect2(cx + 62, y0 + 64, roundf(120.0 * clampf(l.nos / (DragRun.MILE_NOS if d.mile else 1.5), 0.0, 1.0)), 4), CYAN)
		draw_texture_rect(UiKit.icon_tex("nos"), Rect2(cx + 36, y0 + 56, 16, 16), false)

## Çöl mili: motor harareti. Kırmızıya girmeden nitroyu bırak.
func _draw_temp(l: DragRun.Lane, cx: float, y0: float) -> void:
	var blink: bool = l.cooked and fmod(Time.get_ticks_msec() / 1000.0, 0.4) < 0.2
	draw_style_box(UiKit.box("hud_dark"), Rect2(cx - 290, y0 - 44, 580, 38))
	_text(Vector2(cx - 276, y0 - 19), Loc.t("HARARET"), 16, Color("#ff5a48") if l.temp >= DragRun.HOT else CREAM)
	draw_rect(Rect2(cx - 176, y0 - 34, 448, 18), DARK_EDGE)
	draw_rect(Rect2(cx - 174 + 444.0 * DragRun.HOT, y0 - 32, 444.0 * (1.0 - DragRun.HOT), 14), Color("#7a2620"))
	var col: Color = Color("#ffffff") if blink else (Color("#ff3b30") if l.temp >= DragRun.HOT else (GOLD if l.temp >= 0.6 else CYAN))
	draw_rect(Rect2(cx - 174, y0 - 30, roundf(444.0 * clampf(l.temp, 0.0, 1.0)), 10), col)

## Ekrandaki start ağacı: dünyadaki küçük ağacın büyüğü.
func _draw_tree(n: int, cx: float) -> void:
	draw_style_box(UiKit.box("hud_dark"), Rect2(cx - 52, 140, 104, 196))
	for r in range(5):
		for k in range(2):
			var on: bool = (r == 0 and n == 1) or (r in [1, 2, 3] and n == r + 1) or (r == 4 and (n == 5 or (n == 6 and k == 0)))
			var col: Color = [Color("#ffffff"), Color("#ffc83a"), Color("#ffc83a"), Color("#ffc83a"), Color("#3eff6b") if n != 6 else Color("#ff3b30")][r]
			var c := Vector2(cx - 22.0 + k * 44.0, 162.0 + r * 38.0)
			if on: _lamp(c, 20, Color(col, 0.25))
			_lamp(c, 15, Color("#0e0f14")); _lamp(c, 12, col if on else Color("#33363f"))

## Lastik, yakıt ve hasar göstergesi; ihtiyaç doğunca pit çağrısı.
func _draw_pit(p: PitStop) -> void:
	var me := session.me
	draw_style_box(UiKit.box("hud_dark"), Rect2(14, 134, 290, 62))
	var vals: Array = [["tire", me.tire, me.tire < PitStop.LOW or (p.raining and not me.wet)], ["fuel", me.fuel, me.fuel < 1.15 / p.fuel_laps], ["wrench", 1.0 - me.damage, me.damage > 0.5]]
	var blink: bool = fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.36
	for i in range(3):
		var x: float = 26.0 + i * 90.0
		draw_texture_rect(UiKit.icon_tex(vals[i][0]), Rect2(x, 141, 32, 32), false, Color.WHITE if not vals[i][2] or blink else Color(1.6, 0.6, 0.5))
		var v: float = clampf(vals[i][1], 0.0, 1.0)
		draw_rect(Rect2(x, 177, 80, 10), DARK_EDGE)
		draw_rect(Rect2(x + 2, 179, floorf(76.0 * v), 6), Color("#ff5a48") if v < 0.32 else (GOLD if v < 0.6 else Color("#7be07b")))
		_text(Vector2(x + 36, 166), "%d" % int(ceilf(v * 100.0)), 16, CREAM)
	if session.state != RaceSession.State.RACING or p.busy(): return
	var need := p.needs(me)
	if p.phase == PitStop.Phase.LEAVE: return
	if PitStop.LANE.has_point(me.pos): _center_text(Loc.t("KUTUNA GİR"), size.y - 176.0, 24, CYAN)
	elif not need.is_empty() and p.laps_left(me) > 0.5 and blink: _center_text(Loc.f("PİTE GİR: %s", [PitStop.need_text(need[0])]), size.y - 176.0, 24, Color("#ff8a5c"))

func _draw_rain() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.16, 0.30, 0.20))
	var t: float = Time.get_ticks_msec() / 1000.0
	for i in range(130):
		var a: float = fposmod(sin(i * 12.9898) * 43758.5453, 1.0); var b: float = fposmod(sin(i * 78.233) * 12543.123, 1.0)
		var y: float = fposmod(b * size.y + t * (820.0 + a * 260.0), size.y + 60.0) - 30.0
		var x: float = fposmod(a * size.x * 1.3 - t * 150.0 - y * 0.18, size.x + 40.0) - 20.0
		draw_rect(Rect2(roundf(x), roundf(y), 2, 10 + int(a * 8.0)), Color(0.75, 0.88, 1.0, 0.42))
		draw_rect(Rect2(roundf(x) + 2, roundf(y) - 8.0, 2, 8), Color(0.75, 0.88, 1.0, 0.24))

func _center_text(t: String, y: float, sz: int, col: Color) -> void:
	UiKit.draw_text(self, Vector2(0, y), t, sz, col, HORIZONTAL_ALIGNMENT_CENTER, size.x, DARK_EDGE)

func _draw_lights(cx: float, go: bool) -> void:
	cx = roundf(cx)
	draw_style_box(UiKit.box("hud_dark"), Rect2(cx - 124, 56, 248, 88))
	var lit: int = 4 - int(ceil(session.countdown)) if not go else 3
	for i in range(3):
		var c := Vector2(cx - 76.0 + float(i) * 76.0, 100)
		var on: bool = i < lit
		var col: Color = Color("#3eff6b") if go else Color("#ff3b30")
		if on: _lamp(c, 36, Color(col, 0.2))
		_lamp(c, 30, Color("#0e0f14"))
		_lamp(c, 26, col if on else Color("#33363f"))
		if on: draw_rect(Rect2(c + Vector2(-14, -16), Vector2(12, 6)), Color(1, 1, 1, 0.55))
	if go:
		if session.message_time <= 0.0: _center_text(Loc.t("BAS!"), 200.0, 48, Color("#3eff6b"))
	else:
		_center_text(str(clampi(int(ceil(session.countdown)), 1, 3)), 200.0, 48, CREAM)
		if session.is_track: _center_text(MotorLeague.line_of(session.setup) if str(session.setup["kind"]) == "motor" or session.setup.has("ride") else TrackDay.setup_line(session.setup), size.y - 150.0, 24, GOLD)
		elif str(session.setup.get("kind", "")) == "story": _center_text(Story.race_line(session.setup), size.y - 150.0, 24, GOLD)
		elif session.setup.has("kind"): _center_text(StreetLeague.race_line(session.setup), size.y - 150.0, 24, GOLD)

## Köşeleri kırık piksel lamba
func _lamp(c: Vector2, r: float, col: Color) -> void:
	for q in [[r, r * 0.4], [r * 0.8, r * 0.7], [r * 0.6, r * 0.85], [r * 0.4, r]]: draw_rect(Rect2(c - Vector2(q[0], q[1]), Vector2(q[0], q[1]) * 2.0), col) if col.a > 0.9 else null
	if col.a <= 0.9: draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), col)
