class_name IntroPlayer
extends Control
## Hızlı kurgulu oyun-içi piksel sanat açılış fragmanı (trailer):
## Oto Tamir -> Gece Sokak Yarışı -> KoçVadisi Pisti -> Pit Stop -> Karting -> Pro Drag -> Rallikros -> Sarıkum Mili Çöl
## Tüm sahneler oyunun gerçek piksel sanat görselleriyle 60 FPS canlı çizilir, 144 BPM epik aksiyon müziğiyle senkron akar
## ve 14.58 sn'de KOÇVADİSİ logosu ortaya vurup sola kayarak menüyü sahneye alır.

signal logo_reveal_started
signal finished

const OUT := Color("#23150e")
const BAR_H := 42.0
const DROP_TIME := 14.58
const TOTAL_DUR := 17.40

const CUTS: Array = [
	{"id": "repair", "start": 0.00, "end": 2.08, "badge": "OTO TAMİR • KOÇ OTO", "sub": "SÖK, ONAR, YÜKSELT", "accent": Color("#f2b83a")},
	{"id": "street", "start": 2.08, "end": 4.16, "badge": "GECE SOKAK YARIŞI", "sub": "NEON • DRİFT • NİTRO", "accent": Color("#36e0ee")},
	{"id": "track",  "start": 4.16, "end": 5.83, "badge": "KOÇVADİSİ PİSTİ", "sub": "PİST GÜNÜ • KUPA MÜCADELESİ", "accent": Color("#c43c30")},
	{"id": "pit",    "start": 5.83, "end": 7.50, "badge": "PİT STOP", "sub": "SANİYELERLE YARIŞ", "accent": Color("#44b856")},
	{"id": "kart",   "start": 7.50, "end": 9.16, "badge": "KARTİNG", "sub": "TEKER TEKERE VİRAJ", "accent": Color("#2f7bbd")},
	{"id": "drag",   "start": 9.16, "end": 10.83, "badge": "PRO DRAG", "sub": "KALK, VİTES AT, PARAŞÜT AÇ", "accent": Color("#8a5ac2")},
	{"id": "rally",  "start": 10.83, "end": 12.50, "badge": "RALLİKROS", "sub": "ASFALTTAN TOPRAĞA YANLA", "accent": Color("#c9743a")},
	{"id": "desert", "start": 12.50, "end": 14.58, "badge": "SARIKUM MİLİ • ÇÖL", "sub": "300 KM/S • BÜYÜK ŞENLİK", "accent": Color("#f2b83a")},
]

var _playing: bool = false
var _t: float = 0.0
var _cur_idx: int = -1
var _drop_emitted: bool = false
var _prev_music_muted: bool = false
var _saved_mute: bool = false

var _audio: AudioStreamPlayer
var _stage: Control
var _badge_panel: PanelContainer
var _badge_title: Label
var _badge_sub: Label
var _skip_btn: Button
var _hint_lbl: Label

var _tex: Dictionary = {}
var _sparks: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_load_assets()
	_init_sparks()
	_build_ui()

func _load_assets() -> void:
	_audio = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/intro/intro_music.ogg"):
		_audio.stream = load("res://assets/intro/intro_music.ogg")
	_audio.volume_db = -3.0
	add_child(_audio)

	for sname in [
		"room_repair_shop", "ind_ground", "pist_ground", "strip_ground", "desert_ground",
		"tr_fans1_a", "tr_balloon", "tr_hangar",
		"ds_arch", "ds_balloon", "ds_cactus1", "ds_palm", "ds_banner",
		"v_kart_a", "v_kart_b", "v_kart_c", "v_kart_d", "v_kart_e",
		"v_drag_dogan", "v_drag_skyline"
	]:
		var sn: String = str(sname)
		_tex[sn] = Catalog.get_sprite(sn)
	for mname in ["bg_pit", "pitcar", "pitwheel", "gun", "nozzle", "nut", "nut_done", "wrench", "bolt_hot"]:
		var mn: String = str(mname)
		var mp: String = "res://assets/ui/mini/" + mn + ".png"
		if ResourceLoader.exists(mp):
			_tex["mini_" + mn] = load(mp)
	if ResourceLoader.exists("res://assets/ui/neon_pool.png"):
		_tex["neon_pool"] = load("res://assets/ui/neon_pool.png")
	if ResourceLoader.exists("res://assets/ui/car_shadow.png"):
		_tex["car_shadow"] = load("res://assets/ui/car_shadow.png")

func _car(sprite: String, hex: String = "") -> Texture2D:
	var k := "car|" + sprite + "|" + hex
	if not _tex.has(k):
		_tex[k] = PixelArt.paint(sprite, hex)
	return _tex[k]

func _init_sparks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in range(42):
		_sparks.append({
			"ang": rng.randf() * TAU,
			"spd": rng.randf_range(60.0, 210.0),
			"sz": rng.randf_range(3.0, 6.0),
			"ph": rng.randf() * TAU
		})

func _build_ui() -> void:
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	add_child(_stage)

	# Sol alt aksiyon sahne rozeti (UiKit hud_dark)
	_badge_panel = UiKit.panel("hud_dark", [16, 8])
	_badge_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_badge_panel.offset_left = 26
	_badge_panel.offset_bottom = -BAR_H - 18
	_badge_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_badge_panel)
	var bv := UiKit.col(2)
	_badge_panel.add_child(bv)
	_badge_title = UiKit.label("", UiKit.F_BIG, UiKit.CREAM)
	_badge_sub = UiKit.label("", UiKit.F, UiKit.CYAN)
	bv.add_child(_badge_title)
	bv.add_child(_badge_sub)

	# Sağ üst atla düğmesi
	_skip_btn = UiKit.button("Jeneriği Geç", "dark", skip, "right")
	_skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip_btn.offset_right = -18
	_skip_btn.offset_top = 4
	add_child(_skip_btn)

	_hint_lbl = UiKit.label("ESC / Boşluk: Geç", 16, Color("#b9b9cc"))
	_hint_lbl.position = Vector2(20, 12)
	add_child(_hint_lbl)

func play_intro() -> void:
	_t = 0.0
	_cur_idx = -1
	_drop_emitted = false
	_playing = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_badge_panel.visible = true
	_skip_btn.visible = true
	_hint_lbl.visible = true
	if not _saved_mute:
		_prev_music_muted = RetroAudio.music_muted
		_saved_mute = true
	RetroAudio.music_muted = true
	if _audio and _audio.stream and not _prev_music_muted and not RetroAudio.muted:
		_audio.play(0.0)
	_sync_badge(0)
	_stage.queue_redraw()

func skip() -> void:
	if not _playing: return
	_finish_intro()

func _finish_intro() -> void:
	_playing = false
	visible = false
	if _audio and _audio.playing:
		_audio.stop()
	if _saved_mute:
		RetroAudio.music_muted = _prev_music_muted
		_saved_mute = false
	finished.emit()

func _input(event: InputEvent) -> void:
	if not _playing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			skip()
			get_viewport().set_input_as_handled()

	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]:
		skip()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not _playing: return
	_t += delta
	if _t >= TOTAL_DUR:
		_finish_intro()
		return

	if _t >= DROP_TIME and not _drop_emitted:
		_drop_emitted = true
		_badge_panel.visible = false
		_skip_btn.visible = false
		_hint_lbl.visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_reveal_started.emit()

	if not _drop_emitted:
		var idx: int = _cut_index_at(_t)
		if idx != _cur_idx:
			_cur_idx = idx
			_sync_badge(idx)
		var c: Dictionary = CUTS[idx]
		var lt: float = _t - float(c["start"])
		var pop_x: float = lerpf(-34.0, 0.0, ease(clampf(lt / 0.16, 0.0, 1.0), 0.3))
		_badge_panel.offset_left = 26.0 + pop_x
		_badge_panel.modulate.a = clampf(lt / 0.12, 0.0, 1.0)

	_stage.queue_redraw()

func _cut_index_at(t_val: float) -> int:
	for i in range(CUTS.size()):
		if t_val < float(CUTS[i]["end"]):
			return i
	return CUTS.size() - 1

func _sync_badge(idx: int) -> void:
	var c: Dictionary = CUTS[idx]
	_badge_title.text = Loc.t(str(c["badge"]))
	_badge_sub.text = Loc.t(str(c["sub"]))
	_badge_sub.add_theme_color_override("font_color", c["accent"])

# ---------------------------------------------------------------------------
# CANLI OYUN-İÇİ PİKSEL SANAT SAHNELERİ
# ---------------------------------------------------------------------------
func _draw_stage() -> void:
	var w: float = _stage.size.x
	var h: float = _stage.size.y
	if w <= 1.0 or h <= 1.0: return

	# 14.58s sonrası: logo parlaması & arka plan şeffaflaşarak gerçek ana menüyü açığa çıkarır!
	if _t >= DROP_TIME:
		var dt: float = _t - DROP_TIME
		var fl: float = clampf(1.0 - dt / 0.38, 0.0, 1.0)
		if fl > 0.01:
			_stage.draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.94, 0.78, fl * 0.82))
		var bar_a: float = clampf(1.0 - dt / 0.65, 0.0, 1.0)
		if bar_a > 0.01:
			var bh: float = BAR_H * bar_a
			_stage.draw_rect(Rect2(0, 0, w, bh), Color(0.07, 0.04, 0.05, bar_a))
			_stage.draw_rect(Rect2(0, h - bh, w, bh), Color(0.07, 0.04, 0.05, bar_a))
		return

	var idx: int = _cut_index_at(_t)
	var c: Dictionary = CUTS[idx]
	var lt: float = _t - float(c["start"])
	var dur: float = maxf(0.1, float(c["end"]) - float(c["start"]))
	var u: float = clampf(lt / dur, 0.0, 1.0)

	# Her sahne geçişinde keskin piksel kamera vuruşu
	var punch := Vector2.ZERO
	if lt < 0.14 and not Juice.reduce_motion:
		var m: float = (1.0 - lt / 0.14) * 7.0
		punch = Vector2(sin(_t * 85.0) * m, cos(_t * 72.0) * m * 0.7)

	_stage.draw_set_transform(punch, 0.0, Vector2.ONE)
	match str(c["id"]):
		"repair": _draw_repair_scene(w, h, lt, u)
		"street": _draw_street_scene(w, h, lt, u)
		"track":  _draw_track_scene(w, h, lt, u)
		"pit":    _draw_pit_scene(w, h, lt, u)
		"kart":   _draw_kart_scene(w, h, lt, u)
		"drag":   _draw_drag_scene(w, h, lt, u)
		"rally":  _draw_rally_scene(w, h, lt, u)
		"desert": _draw_desert_scene(w, h, lt, u)
	_stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Hızlı geçiş parlaması (smash cut flash!)
	if idx > 0 and lt < 0.12:
		var fl: float = (1.0 - lt / 0.12) * 0.55
		_stage.draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.96, 0.86, fl))
	elif _t < 0.25:
		_stage.draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.04, 0.05, 1.0 - _t / 0.25))

	# Üst ve alt sinema şeritleri + ilerleme çubuğu
	_stage.draw_rect(Rect2(0, 0, w, BAR_H), Color("#120b0c"))
	_stage.draw_rect(Rect2(0, h - BAR_H, w, BAR_H), Color("#120b0c"))
	_stage.draw_rect(Rect2(0, BAR_H, w, 2.0), Color("#4a2b1a"))
	_stage.draw_rect(Rect2(0, h - BAR_H - 2.0, w, 2.0), Color("#4a2b1a"))
	var prog: float = clampf(_t / DROP_TIME, 0.0, 1.0)
	_stage.draw_rect(Rect2(0, h - 4.0, w, 4.0), Color("#2a1911"))
	_stage.draw_rect(Rect2(0, h - 4.0, w * prog, 4.0), c["accent"])

func _draw_ground_crop(gname: String, src_center: Vector2, zoom: float, w: float, h: float, tint: Color = Color.WHITE) -> void:
	var gtex: Texture2D = _tex.get(gname, null)
	if gtex == null:
		_stage.draw_rect(Rect2(0, 0, w, h), Color("#2b2930"))
		return
	var gw: float = float(gtex.get_width())
	var gh: float = float(gtex.get_height())
	var sw: float = w / zoom
	var sh: float = h / zoom
	var sx: float = clampf(src_center.x - sw * 0.5, 0.0, maxf(0.0, gw - sw))
	var sy: float = clampf(src_center.y - sh * 0.5, 0.0, maxf(0.0, gh - sh))
	_stage.draw_texture_rect_region(gtex, Rect2(0, 0, w, h), Rect2(sx, sy, minf(sw, gw), minf(sh, gh)), tint)

func _draw_world_car(tex: Texture2D, pos: Vector2, ang: float, sc: float = 2.6, neon: Color = Color.TRANSPARENT, nitro: bool = false, roof_num: String = "") -> void:
	if tex == null: return
	var cw: float = float(tex.get_width()) * sc
	var ch: float = float(tex.get_height()) * sc
	if _tex.has("car_shadow"):
		_stage.draw_set_transform(pos + Vector2(3, 5), ang, Vector2.ONE)
		_stage.draw_texture_rect(_tex["car_shadow"], Rect2(-cw * 0.56, -ch * 0.58, cw * 1.12, ch * 1.16), false)
	if neon.a > 0.05 and _tex.has("neon_pool"):
		_stage.draw_set_transform(pos, ang, Vector2.ONE)
		_stage.draw_texture_rect(_tex["neon_pool"], Rect2(-cw * 0.70, -ch * 0.80, cw * 1.40, ch * 1.60), false, neon)
	_stage.draw_set_transform(pos, ang, Vector2.ONE)
	if nitro:
		var fl: float = 42.0 + sin(_t * 65.0) * 14.0
		_stage.draw_colored_polygon(PackedVector2Array([Vector2(-cw * 0.44, -9), Vector2(-cw * 0.44 - fl, 0), Vector2(-cw * 0.44, 9)]), Color("#36e0ee"))
		_stage.draw_colored_polygon(PackedVector2Array([Vector2(-cw * 0.44, -4), Vector2(-cw * 0.44 - fl * 0.65, 0), Vector2(-cw * 0.44, 4)]), Color("#fff3d6"))
	_stage.draw_texture_rect(tex, Rect2(-cw * 0.5, -ch * 0.5, cw, ch), false)
	_stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if roof_num != "":
		_stage.draw_circle(pos, 11.0, Color("#f4f0e6"))
		_stage.draw_arc(pos, 11.0, 0, TAU, 16, OUT, 1.5)
		_stage.draw_string(PixelFont.font(), pos + Vector2(-12, 5), roof_num, HORIZONTAL_ALIGNMENT_CENTER, 24, 14, OUT)

func _draw_burst(origin: Vector2, age: float, col: Color, count: int = 16) -> void:
	if age < 0.0 or age > 0.45: return
	var a: float = clampf(1.0 - age / 0.45, 0.0, 1.0)
	for i in range(mini(count, _sparks.size())):
		var sp: Dictionary = _sparks[i]
		var p: Vector2 = origin + Vector2(cos(float(sp["ang"])), sin(float(sp["ang"]))) * float(sp["spd"]) * age
		var sz: float = float(sp["sz"]) * a + 2.0
		_stage.draw_rect(Rect2(p, Vector2(sz, sz)), Color(col.r, col.g, col.b, a))

# --- 1. DÜKKANDA OTO TAMİR ---
func _draw_repair_scene(w: float, h: float, lt: float, u: float) -> void:
	var z: float = lerpf(3.0, 3.45, u)
	_draw_ground_crop("room_repair_shop", Vector2(210.0, 128.0), z, w, h)
	var center := Vector2(w * 0.52, h * 0.53)
	# Sarı tamir alanı çerçevesi & Doğan SLX
	_stage.draw_rect(Rect2(center - Vector2(145, 84), Vector2(290, 168)), Color("#f2b83a"), false, 4.0)
	_draw_world_car(_car("v_dogan_mint", "#9c2228"), center, 0.0, 3.0)
	# Dönen anahtar ve parlayan cıvata + kıvılcım vuruşları!
	var wr: Texture2D = _tex.get("mini_wrench", null)
	var bt: Texture2D = _tex.get("mini_bolt_hot", null)
	var hit_pos := center + Vector2(68, -28)
	if bt:
		_stage.draw_texture_rect(bt, Rect2(hit_pos - Vector2(18, 18), Vector2(36, 36)), false)
	if wr:
		var wang: float = sin(lt * 16.0) * 0.55 - 0.4
		_stage.draw_set_transform(hit_pos + Vector2(18, -14), wang, Vector2.ONE)
		_stage.draw_texture_rect(wr, Rect2(-32, -32, 64, 64), false)
		_stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for ht in [0.35, 0.95, 1.55]:
		_draw_burst(hit_pos, lt - ht, Color("#f2b83a"), 18)
	if lt > 1.05:
		var py: float = center.y - 95.0 - (lt - 1.05) * 34.0
		_stage.draw_string(PixelFont.font(), Vector2(center.x - 100, py), "+1.450 TL!", HORIZONTAL_ALIGNMENT_CENTER, 200, 28, Color("#44e064"))

# --- 2. GECE SOKAK YARIŞI ---
func _draw_street_scene(w: float, h: float, lt: float, u: float) -> void:
	_draw_ground_crop("ind_ground", Vector2(lerpf(360.0, 740.0, u), 248.0), 3.1, w, h, Color(0.36, 0.42, 0.64))
	# Islak asfalt neon yansımalı drift arabaları!
	var y_mid: float = h * 0.54
	var x1: float = lerpf(w * 0.24, w * 0.74, u)
	var x2: float = lerpf(w * 0.14, w * 0.58, u)
	var x3: float = lerpf(w * 0.06, w * 0.44, u)
	# Far konileri
	for cp in [[Vector2(x1, y_mid - 16), -0.14], [Vector2(x2, y_mid + 38), -0.10], [Vector2(x3, y_mid - 58), -0.06]]:
		_stage.draw_set_transform(cp[0], cp[1], Vector2.ONE)
		_stage.draw_colored_polygon(PackedVector2Array([Vector2(65, -18), Vector2(270, -68), Vector2(270, 68), Vector2(65, 18)]), Color(0.75, 0.92, 1.0, 0.18))
		_stage.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Lastik dumanı
	for i in range(12):
		var a: float = clampf(1.0 - float(i) / 12.0, 0.0, 1.0) * 0.45
		_stage.draw_circle(Vector2(x1 - 75.0 - i * 24.0, y_mid - 8.0 + sin(lt * 8.0 + i) * 12.0), 14.0 + i * 2.0, Color(0.92, 0.90, 0.86, a))
	_draw_world_car(_car("v_tuner_rx7", "#d9342b"), Vector2(x3, y_mid - 58), -0.06, 2.5, Color(0.94, 0.31, 0.69, 0.65), false)
	_draw_world_car(_car("v_tuner_skyline", "#2b6ef0"), Vector2(x2, y_mid + 38), -0.10, 2.5, Color(0.21, 0.88, 0.93, 0.65), true)
	_draw_world_car(_car("v_dogan_mint", "#9c2228"), Vector2(x1, y_mid - 16), -0.18 + sin(lt * 5.0) * 0.05, 2.65, Color(0.21, 0.88, 0.93, 0.78), true)

# --- 3. KOÇVADİSİ PİSTİ ---
func _draw_track_scene(w: float, h: float, lt: float, u: float) -> void:
	_draw_ground_crop("pist_ground", Vector2(lerpf(420.0, 680.0, u), 242.0), 2.7, w, h)
	if _tex.get("tr_fans1_a"):
		_stage.draw_texture_rect(_tex["tr_fans1_a"], Rect2(w * 0.16, BAR_H + 14, 180, 96), false)
	if _tex.get("tr_balloon"):
		_stage.draw_texture_rect(_tex["tr_balloon"], Rect2(w * 0.78, BAR_H + 20 + sin(lt * 4.0) * 8.0, 68, 96), false)
	var base_y: float = h * 0.56
	_draw_world_car(_car("v_tuner_s2000", "#f5cc2e"), Vector2(lerpf(w * 0.10, w * 0.52, u), base_y - 68), 0.04, 2.4, Color.TRANSPARENT, false, "88")
	_draw_world_car(_car("v_peugeot_206", "#2c6eb5"), Vector2(lerpf(w * 0.18, w * 0.64, u), base_y + 44), -0.03, 2.4, Color.TRANSPARENT, false, "22")
	_draw_world_car(_car("v_tuner_civic", "#f2f4f8"), Vector2(lerpf(w * 0.26, w * 0.72, u), base_y - 18), 0.02, 2.45, Color.TRANSPARENT, false, "14")
	_draw_world_car(_car("v_tuner_e36", "#d9342b"), Vector2(lerpf(w * 0.34, w * 0.82, u), base_y + 12), -0.02, 2.55, Color.TRANSPARENT, false, "07")

# --- 4. PİT STOP ---
func _draw_pit_scene(w: float, h: float, lt: float, u: float) -> void:
	var bg: Texture2D = _tex.get("mini_bg_pit", null)
	if bg:
		_stage.draw_texture_rect(bg, Rect2(0, BAR_H, w, h - BAR_H * 2.0), false)
	var car_t: Texture2D = _tex.get("mini_pitcar", null)
	var slide_x: float = lerpf(-340.0, w * 0.50, ease(clampf(lt / 0.28, 0.0, 1.0), 0.3))
	if car_t:
		var cw: float = float(car_t.get_width()) * 3.1
		var ch: float = float(car_t.get_height()) * 3.1
		_stage.draw_texture_rect(car_t, Rect2(slide_x - cw * 0.5, h * 0.52 - ch * 0.5, cw, ch), false)
	# 4 bijon somunu hızlı tabanca değişimi!
	var wheel_c := Vector2(slide_x + 150.0, h * 0.56)
	var nut_offs := [Vector2(-24, -24), Vector2(24, -24), Vector2(24, 24), Vector2(-24, 24)]
	var done_cnt := 0
	for k in range(4):
		var done: bool = lt >= (0.22 + k * 0.32)
		if done: done_cnt += 1
		var nt: Texture2D = _tex.get("mini_nut_done" if done else "mini_nut", null)
		if nt:
			_stage.draw_texture_rect(nt, Rect2(wheel_c + nut_offs[k] - Vector2(14, 14), Vector2(28, 28)), false)
		_draw_burst(wheel_c + nut_offs[k], lt - (0.22 + k * 0.32), Color("#f2b83a"), 12)
	var gun_t: Texture2D = _tex.get("mini_gun", null)
	if gun_t and done_cnt < 4:
		var gp: Vector2 = wheel_c + nut_offs[mini(3, done_cnt)] + Vector2(30, 14)
		_stage.draw_texture_rect(gun_t, Rect2(gp - Vector2(24, 24), Vector2(68, 56)), false)
	if done_cnt >= 4:
		_stage.draw_rect(Rect2(w * 0.5 - 160, h * 0.22, 320, 48), Color("#1f6f34"))
		_stage.draw_rect(Rect2(w * 0.5 - 160, h * 0.22, 320, 48), OUT, false, 3.0)
		_stage.draw_string(PixelFont.font(), Vector2(w * 0.5 - 150, h * 0.22 + 32), Loc.t("PİT TAMAM! 2.1 sn"), HORIZONTAL_ALIGNMENT_CENTER, 300, 24, UiKit.CREAM)

# --- 5. KARTİNG (GO-KART) ---
func _draw_kart_scene(w: float, h: float, lt: float, u: float) -> void:
	_draw_ground_crop("pist_ground", Vector2(lerpf(210.0, 390.0, u), 975.0), 3.3, w, h)
	var karts := ["v_kart_a", "v_kart_b", "v_kart_c", "v_kart_d", "v_kart_e"]
	for i in range(5):
		var kx: float = lerpf(w * (0.12 + i * 0.07), w * (0.56 + i * 0.08), u)
		var ky: float = h * 0.52 + sin(u * 5.0 + float(i) * 1.1) * 58.0 + (float(i) - 2.0) * 28.0
		var ang: float = cos(u * 5.0 + float(i) * 1.1) * 0.28
		_draw_world_car(_tex.get(karts[i], null), Vector2(kx, ky), ang, 2.3)

# --- 6. PRO DRAG ---
func _draw_drag_scene(w: float, h: float, lt: float, u: float) -> void:
	var launch_u: float = clampf((lt - 0.66) / 1.0, 0.0, 1.0)
	var cam_x: float = lerpf(320.0, 1480.0, launch_u * launch_u)
	_draw_ground_crop("strip_ground", Vector2(cam_x, 224.0), 2.75, w, h)
	if _tex.get("tr_hangar") and launch_u < 0.45:
		_stage.draw_texture_rect(_tex["tr_hangar"], Rect2(80.0 - launch_u * 600.0, BAR_H + 14, 240, 130), false)
	# Drag Start Ağacı (SARI -> SARI -> YEŞİL!)
	var tx: float = w * 0.14 - launch_u * 420.0
	if tx > -80.0:
		_stage.draw_rect(Rect2(tx, h * 0.22, 34, 118), Color("#1a1b22"))
		_stage.draw_rect(Rect2(tx, h * 0.22, 34, 118), OUT, false, 3.0)
		var l1: Color = Color("#f5d138") if lt >= 0.06 else Color("#3c3830")
		var l2: Color = Color("#f5d138") if lt >= 0.36 else Color("#3c3830")
		var l3: Color = Color("#3ee864") if lt >= 0.66 else Color("#243b2a")
		_stage.draw_circle(Vector2(tx + 17, h * 0.22 + 24), 10.0, l1)
		_stage.draw_circle(Vector2(tx + 17, h * 0.22 + 58), 10.0, l2)
		_stage.draw_circle(Vector2(tx + 17, h * 0.22 + 92), 10.0, l3)

	var dx1: float = lerpf(w * 0.26, w * 0.78, pow(launch_u, 1.35))
	var dx2: float = lerpf(w * 0.26, w * 0.68, pow(launch_u, 1.45))
	# Kalkış lastik dumanı!
	if launch_u > 0.01 and launch_u < 0.75:
		for i in range(10):
			_stage.draw_circle(Vector2(dx1 - 80.0 - i * 24.0, h * 0.44 + sin(i * 2.0) * 10.0), 16.0 + i * 2.5, Color(0.95, 0.93, 0.88, 0.45 * (1.0 - float(i) / 10.0)))
	# Bitişte kırmızı-beyaz çizgili paraşüt!
	if launch_u > 0.72:
		var pch := Vector2(dx1 - 145.0, h * 0.44)
		_stage.draw_line(Vector2(dx1 - 80.0, h * 0.44), pch + Vector2(0, -24), Color("#efe8d8"), 2.0)
		_stage.draw_line(Vector2(dx1 - 80.0, h * 0.44), pch + Vector2(0, 24), Color("#efe8d8"), 2.0)
		_stage.draw_colored_polygon(PackedVector2Array([pch + Vector2(14, -26), pch + Vector2(-28, -18), pch + Vector2(-34, 0), pch + Vector2(-28, 18), pch + Vector2(14, 26)]), Color("#c43c30"))
		_stage.draw_rect(Rect2(pch + Vector2(-26, -8), Vector2(36, 16)), Color("#efe8d8"))

	_draw_world_car(_tex.get("v_drag_skyline", null), Vector2(dx2, h * 0.62), 0.0, 2.55, Color.TRANSPARENT, launch_u > 0.05)
	_draw_world_car(_tex.get("v_drag_dogan", null), Vector2(dx1, h * 0.44), 0.0, 2.70, Color.TRANSPARENT, launch_u > 0.05)

# --- 7. RALLİKROS ---
func _draw_rally_scene(w: float, h: float, lt: float, u: float) -> void:
	_draw_ground_crop("pist_ground", Vector2(lerpf(940.0, 1090.0, u), 875.0), 2.9, w, h)
	var rx1: float = lerpf(w * 0.22, w * 0.78, u)
	var ry1: float = lerpf(h * 0.40, h * 0.62, u)
	var rx2: float = lerpf(w * 0.10, w * 0.62, u)
	var ry2: float = lerpf(h * 0.56, h * 0.44, u)
	# Toprakta kahverengi toz bulutları (art_style.md §9)!
	for i in range(16):
		var a: float = clampf(1.0 - float(i) / 16.0, 0.0, 1.0) * 0.55
		_stage.draw_circle(Vector2(rx1 - 60.0 - i * 18.0, ry1 - 12.0 + sin(lt * 9.0 + i) * 14.0), 15.0 + i * 2.2, Color(0.58, 0.47, 0.35, a))
		_stage.draw_circle(Vector2(rx2 - 60.0 - i * 16.0, ry2 + 12.0 + cos(lt * 8.0 + i) * 12.0), 13.0 + i * 2.0, Color(0.66, 0.55, 0.40, a))
	_draw_world_car(_car("v_tuner_evo", "#f2f4f8"), Vector2(rx2, ry2), -0.32, 2.45)
	_draw_world_car(_car("v_tuner_wrx", "#2455b8"), Vector2(rx1, ry1), 0.38, 2.60)

# --- 8. SARIKUM MİLİ • ÇÖL YARIŞI ---
func _draw_desert_scene(w: float, h: float, lt: float, u: float) -> void:
	var cam_x: float = lerpf(620.0, 2650.0, u)
	_draw_ground_crop("desert_ground", Vector2(cam_x, 272.0), 2.55, w, h)
	# Çöl şenliği sıcak günbatımı parıltısı + kaktüs/palmiye/balon paralaksı!
	_stage.draw_rect(Rect2(0, 0, w, h), Color(0.96, 0.58, 0.22, 0.14))
	var px_off: float = fmod(lt * 460.0, w + 320.0)
	if _tex.get("ds_balloon"):
		_stage.draw_texture_rect(_tex["ds_balloon"], Rect2(w - px_off * 0.35, BAR_H + 14 + sin(lt * 3.0) * 8.0, 74, 100), false)
	if _tex.get("ds_palm"):
		_stage.draw_texture_rect(_tex["ds_palm"], Rect2(w * 1.1 - px_off, BAR_H + 34, 88, 110), false)
	if _tex.get("ds_cactus1"):
		_stage.draw_texture_rect(_tex["ds_cactus1"], Rect2(w * 0.65 - fmod(lt * 520.0, w + 240.0), h - BAR_H - 122, 54, 72), false)
	# Hız çizgileri (300 KM/S!)
	for i in range(14):
		var lx: float = fmod(w - lt * 1250.0 + float(i * 137), w + 180.0) - 90.0
		var ly: float = BAR_H + 30.0 + float((i * 53) % int(h - BAR_H * 2.0 - 60.0))
		_stage.draw_line(Vector2(lx, ly), Vector2(lx + 75.0, ly), Color(1.0, 0.94, 0.78, 0.26), 2.0)

	var cx1: float = lerpf(w * 0.26, w * 0.76, u)
	var cx2: float = lerpf(w * 0.18, w * 0.64, u)
	var cx3: float = lerpf(w * 0.12, w * 0.54, u)
	_draw_world_car(_car("v_tuner_charger", "#262a34"), Vector2(cx3, h * 0.41), 0.0, 2.5, Color.TRANSPARENT, true)
	_draw_world_car(_car("v_tuner_supra", "#f06c24"), Vector2(cx2, h * 0.61), 0.0, 2.55, Color.TRANSPARENT, true)
	_draw_world_car(_car("v_dogan_mint", "#9c2228"), Vector2(cx1, h * 0.50), 0.0, 2.68, Color(0.21, 0.88, 0.93, 0.45), true)
	# Sağ üstte canlı 300 KM/S hız etiketi!
	var spd_v: int = int(lerpf(218.0, 304.0, u))
	_stage.draw_string(PixelFont.font(), Vector2(w - 230, BAR_H + 46), "%d KM/S" % spd_v, HORIZONTAL_ALIGNMENT_RIGHT, 200, 28, Color("#fff3d6"))
