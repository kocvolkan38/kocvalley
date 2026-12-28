class_name TunerPreviewWidget
extends VBoxContainer
## Modifiye dükkanları (Boya, Bodykit, Neon & Ses, Motor & Turbo) için canlı "satın almadan önce dene" önizleme paneli.
## Aracın hem yandan hem üstten görünümünü gece garaj asfaltı üzerinde neon, xenon, bodykit, kanat,
## karbon kaput, boya, vinil ve performans farklarıyla birlikte canlı gösterir.

var _base_v: Dictionary = {}
var _preview_v: Dictionary = {}
var _preview_label: String = ""
var _kind: String = "paint"
var _clock: float = 0.0
var _stage: Control
var _info_lbl: Label
var _stats_lbl: Label
var _reset_btn: Button
var _on_reset: Callable

func setup(v: Dictionary, kind: String, on_reset: Callable = Callable()) -> void:
	_base_v = v
	_preview_v = v.duplicate(true)
	_preview_label = ""
	_kind = kind
	_on_reset = on_reset
	add_theme_constant_override("separation", 6)
	_build()

func _build() -> void:
	UiKit.clear(self)
	var frame := UiKit.panel("inset_dark", [8, 8])
	add_child(frame)
	var col := UiKit.col(6)
	frame.add_child(col)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(720, 152)
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.draw.connect(_draw_stage)
	col.add_child(_stage)

	var bar := UiKit.row(10)
	col.add_child(bar)
	var txt_col := UiKit.col(2)
	txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(txt_col)
	_info_lbl = UiKit.label("", UiKit.F, Color("#f2b83a"))
	_stats_lbl = UiKit.label("", UiKit.F, UiKit.CREAM)
	txt_col.add_child(_info_lbl)
	txt_col.add_child(_stats_lbl)

	_reset_btn = UiKit.button("Mevcut Hali", "cream", func():
		clear_preview()
		if _on_reset.is_valid(): _on_reset.call()
	)
	_reset_btn.visible = false
	bar.add_child(_reset_btn)
	_refresh_labels()

func _process(delta: float) -> void:
	_clock += delta
	if _stage and is_visible_in_tree():
		_stage.queue_redraw()

func clear_preview() -> void:
	_preview_v = _base_v.duplicate(true)
	_preview_label = ""
	_refresh_labels()
	if _stage: _stage.queue_redraw()

func preview_item(item: Dictionary) -> void:
	_preview_v = _base_v.duplicate(true)
	if not _preview_v.has("tunerMods") or typeof(_preview_v["tunerMods"]) != TYPE_DICTIONARY:
		_preview_v["tunerMods"] = {}
	var tm: Dictionary = _preview_v["tunerMods"]
	match _kind:
		"paint":
			tm["paintColor"] = item["color"]
			tm["stripeColor"] = item.get("stripe", null)
			_preview_v["color"] = item["color"]
		"neon":
			tm[item["key"]] = item["value"]
		"body":
			tm[item["key"]] = item["value"]
		"engine":
			var k: String = str(item["key"])
			if not bool(tm.get(k, false)):
				tm[k] = true
				_preview_v["maxSpeed"] = float(_preview_v.get("maxSpeed", 240.0)) + float(item.get("speed", 0))
				_preview_v["accel"] = float(_preview_v.get("accel", 320.0)) + float(item.get("accel", 0))
	_preview_label = str(item.get("name", ""))
	_refresh_labels()
	if _stage: _stage.queue_redraw()

func _refresh_labels() -> void:
	if _info_lbl == null: return
	if _preview_label == "":
		_info_lbl.text = Loc.f("MEVCUT ARAÇ: %s — Denemek için aşağıdan bir parça seç", [str(_base_v.get("name", ""))])
		_info_lbl.add_theme_color_override("font_color", UiKit.CREAM)
		_reset_btn.visible = false
	else:
		_info_lbl.text = Loc.f("ÖNİZLEME (Henüz alınmadı): %s", [_preview_label])
		_info_lbl.add_theme_color_override("font_color", Color("#f2b83a"))
		_reset_btn.visible = true

	var st0: Dictionary = Underground.drive_stats(_base_v)
	var st1: Dictionary = Underground.drive_stats(_preview_v)
	var hp0: int = int(Underground.calc_dyno(_base_v)["hp"])
	var hp1: int = int(Underground.calc_dyno(_preview_v)["hp"])
	var spd0: int = CarPhysics.kmh(float(st0["maxSpeed"]), "valley_highway")
	var spd1: int = CarPhysics.kmh(float(st1["maxSpeed"]), "valley_highway")
	var hnd0: float = float(st0["handling"])
	var hnd1: float = float(st1["handling"])
	var parts: Array[String] = []
	parts.append(Loc.f("Güç: %d HP%s", [hp1, (" (+%d)" % [hp1 - hp0]) if hp1 > hp0 else ""]))
	parts.append(Loc.f("Son Hız: %d km/s%s", [spd1, (" (+%d)" % [spd1 - spd0]) if spd1 > spd0 else ""]))
	parts.append(Loc.f("Yol Tutuş: %.1f%s", [hnd1, (" (+%.2f)" % [hnd1 - hnd0]) if hnd1 > hnd0 + 0.01 else ""]))
	_stats_lbl.text = "   •   ".join(parts)
	_stats_lbl.add_theme_color_override("font_color", Color("#63e6be") if (hp1 > hp0 or spd1 > spd0 or hnd1 > hnd0 + 0.01) else Color("#c9c2b2"))

func _draw_stage() -> void:
	var w: float = _stage.size.x
	var h: float = _stage.size.y
	# Koyu gece modifiye atölyesi zemini (neon ve boyalar net parlasın)
	_stage.draw_rect(Rect2(0, 0, w, h), Color("#171820"))
	_stage.draw_rect(Rect2(0, h * 0.66, w, h * 0.34), Color("#20222c"))
	_stage.draw_line(Vector2(0, h * 0.66), Vector2(w, h * 0.66), Color("#363a4a"), 2.0)
	for gx in range(28, int(w), 32):
		_stage.draw_line(Vector2(gx, 0), Vector2(gx, h), Color(1, 1, 1, 0.04), 1.0)
	for gy in range(24, int(h), 24):
		_stage.draw_line(Vector2(0, gy), Vector2(w, gy), Color(1, 1, 1, 0.04), 1.0)
	# Ortada bölme çizgisi
	var mid_x: float = roundf(w * 0.52)
	_stage.draw_line(Vector2(mid_x, 12), Vector2(mid_x, h - 12), Color(1, 1, 1, 0.12), 1.0)

	if _preview_v.is_empty(): return
	var tm: Dictionary = _preview_v.get("tunerMods", {})
	var ug_raw = tm.get("underglow", null)
	var ug_hex: String = str(ug_raw) if ug_raw != null and str(ug_raw) != "" and str(ug_raw) != "<null>" else ""
	var has_ug: bool = ug_hex != "" and Color.html_is_valid(ug_hex)
	var has_xenon: bool = bool(tm.get("xenon", false))
	var has_sub: bool = bool(tm.get("subwoofer", false))
	var has_coil: bool = bool(tm.get("coilover", false))
	var has_nos: bool = bool(tm.get("nos", false))
	var has_exh: bool = bool(tm.get("exhaust", false))

	# --- SOL: YANDAN CANLI ÖNİZLEME (3x = 240x108) ---
	var scx: float = roundf(mid_x * 0.48)
	var drop_y: float = 4.0 if has_coil else 0.0
	var scy: float = roundf(h * 0.56 + drop_y)
	var sw: float = 240.0; var sh: float = 108.0
	var ground_y: float = h * 0.56 + sh * 0.5 - 4.0

	# Yerde gölge
	_stage.draw_rect(Rect2(scx - sw * 0.42, ground_y - 4.0, sw * 0.84, 9.0), Color(0.04, 0.04, 0.06, 0.72))
	# Yandan neon (art_style.md: yalnızca iki teker arasında, şasi altında düz parıltı!)
	if has_ug:
		var nc := Color(ug_hex)
		var pulse: float = 0.85 + 0.15 * sin(_clock * 4.2)
		_stage.draw_rect(Rect2(scx - sw * 0.28, ground_y - 3.0, sw * 0.56, 12.0), Color(nc.r, nc.g, nc.b, 0.28 * pulse))
		_stage.draw_rect(Rect2(scx - sw * 0.22, ground_y - 2.0, sw * 0.44, 6.0), Color(nc.r, nc.g, nc.b, 0.62 * pulse))
		_stage.draw_rect(Rect2(scx - sw * 0.19, ground_y - 1.0, sw * 0.38, 2.0), Color(1.0, 1.0, 1.0, 0.78 * pulse))
	# Xenon far hüzmesi (sağa doğru)
	if has_xenon:
		var fx: float = scx + sw * 0.45
		var fy: float = scy + 4.0
		_stage.draw_colored_polygon(PackedVector2Array([
			Vector2(fx, fy - 4), Vector2(fx + 96, fy - 24), Vector2(fx + 96, fy + 28), Vector2(fx, fy + 6)
		]), Color(0.70, 0.94, 1.0, 0.26))
		_stage.draw_colored_polygon(PackedVector2Array([
			Vector2(fx, fy - 2), Vector2(fx + 52, fy - 11), Vector2(fx + 52, fy + 13), Vector2(fx, fy + 3)
		]), Color(0.90, 0.98, 1.0, 0.44))
	# NOS veya spor egzoz alev/duman önizlemesi (sol arka egzozdan)
	if has_nos and _kind == "engine":
		FxArt.draw_exhaust_fx(_stage, Vector2(scx - sw * 0.45, ground_y - 12.0), true, -1.0, _clock)
	elif has_exh and _kind == "engine":
		var bf: float = fposmod(_clock * 0.8, 1.6)
		if bf < 0.35:
			FxArt.draw_exhaust_fx(_stage, Vector2(scx - sw * 0.45, ground_y - 12.0), false, bf / 0.35, _clock)
	# Yandan araç görseli + gövde kitleri
	var tex_side: Texture2D = PixelArt.vehicle_tex(_preview_v, true)
	if tex_side:
		_stage.draw_texture_rect(tex_side, Rect2(scx - sw * 0.5, scy - sh * 0.5, sw, sh), false)
		PixelArt.draw_body_mods(_stage, _preview_v, Vector2(scx, scy), sw, sh, true)
	# Subwoofer ses dalgası (bagaj bölgesinde nabız atan halka)
	if has_sub:
		var rp: float = fposmod(_clock * 1.4, 1.0)
		var sub_c := Vector2(scx - sw * 0.32, scy - 6.0)
		_stage.draw_arc(sub_c, 8.0 + rp * 26.0, 0.0, TAU, 20, Color(0.21, 0.88, 0.93, (1.0 - rp) * 0.72), 2.0)
		_stage.draw_arc(sub_c, 4.0 + fposmod(rp + 0.5, 1.0) * 26.0, 0.0, TAU, 20, Color(0.94, 0.31, 0.69, (1.0 - fposmod(rp + 0.5, 1.0)) * 0.65), 2.0)

	# --- SAĞ: ÜSTTEN CANLI ÖNİZLEME (2.25x = 180x108) ---
	var tcx: float = roundf(mid_x + (w - mid_x) * 0.48)
	var tcy: float = roundf(h * 0.56)
	var tw: float = 180.0; var th: float = 108.0
	if has_ug:
		var nc := Color(ug_hex)
		var pulse: float = 0.85 + 0.15 * sin(_clock * 4.2)
		_stage.draw_rect(Rect2(tcx - tw * 0.52, tcy - th * 0.46, tw * 1.04, th * 0.92), Color(nc.r, nc.g, nc.b, 0.24 * pulse))
		_stage.draw_rect(Rect2(tcx - tw * 0.46, tcy - th * 0.40, tw * 0.92, th * 0.80), Color(nc.r, nc.g, nc.b, 0.42 * pulse))
	if has_xenon:
		for sd in [-1.0, 1.0]:
			var fx: float = tcx + tw * 0.44
			var fy: float = tcy + sd * 18.0
			_stage.draw_colored_polygon(PackedVector2Array([
				Vector2(fx, fy - 4), Vector2(fx + 62, fy - 18), Vector2(fx + 62, fy + 18), Vector2(fx, fy + 4)
			]), Color(0.75, 0.95, 1.0, 0.26))
	var tex_top: Texture2D = PixelArt.vehicle_tex(_preview_v, false)
	if tex_top:
		_stage.draw_texture_rect(tex_top, Rect2(tcx - tw * 0.5, tcy - th * 0.5, tw, th), false)
		PixelArt.draw_body_mods(_stage, _preview_v, Vector2(tcx, tcy), tw, th, false)

	UiKit.draw_text(_stage, Vector2(scx - 90, 14), Loc.t("Yandan Önizleme"), 16, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 180, Color("#23150e"))
	UiKit.draw_text(_stage, Vector2(tcx - 90, 14), Loc.t("Üstten Önizleme"), 16, UiKit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 180, Color("#23150e"))
