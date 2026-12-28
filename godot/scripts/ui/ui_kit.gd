class_name UiKit
extends RefCounted
## Arayüzün ortak parçaları: ahşap pano, emaye düğme, etiket, tuş kapağı, çubuk, simge.
## Görseller tools/generate_ui_kit.gd ile çizilir. Metin alan her yardımcı metni Loc üzerinden çevirir.

const INK := Color("#2f1c10")
const SOFT := Color("#6b4727")      ## ikincil yazı
const CREAM := Color("#fff3d6")
const MONEY := Color("#1f6f34")
const RED := Color("#b3301f")
const CYAN := Color("#5fe9f5")
const PINK := Color("#ff79c6")
const NIGHT_SOFT := Color("#b9b9cc")

const PORTRAIT := Vector2i(64, 58)
const F := 16    ## ana yazı (piksel yazı tipinin 2 katı)
const F_BIG := 24
const F_HUGE := 32

## parça: [sol, üst, sağ, alt] sabit kenar, [yatay, dikey] iç boşluk
const PARTS := {
	"board": [[26, 26, 26, 26], [18, 18]], "board_dark": [[12, 12, 12, 12], [16, 16]], "header": [[14, 8, 14, 8], [20, 7]], "header_dark": [[14, 8, 14, 8], [28, 7]],
	"portrait": [[12, 12, 12, 12], [12, 12]], "portrait_dark": [[12, 12, 12, 12], [12, 12]],
	"card": [[6, 6, 6, 6], [10, 8]], "card_done": [[6, 6, 6, 6], [10, 8]], "card_hot": [[6, 6, 6, 6], [10, 8]], "card_off": [[6, 6, 6, 6], [10, 8]], "card_dark": [[6, 6, 6, 6], [10, 8]],
	"inset": [[4, 4, 4, 4], [7, 2]], "inset_dark": [[4, 4, 4, 4], [7, 2]], "hud": [[10, 10, 10, 10], [12, 10]], "hud_dark": [[8, 8, 8, 8], [12, 8]], "plate": [[14, 8, 14, 8], [18, 6]],
	"dock": [[14, 12, 14, 14], [12, 10]], "prompt": [[6, 6, 6, 6], [12, 6]], "rule": [[2, 2, 2, 2], [0, 0]], "phone": [[16, 16, 16, 16], [8, 8]], "tile": [[10, 10, 10, 10], [6, 4]],
	"slot": [[6, 6, 6, 6], [6, 4]], "slot_hover": [[6, 6, 6, 6], [6, 4]], "slot_down": [[6, 6, 6, 6], [6, 4]], "slot_on": [[6, 6, 6, 6], [6, 4]],
	"tab": [[6, 8, 6, 4], [12, 5]], "tab_hover": [[6, 8, 6, 4], [12, 5]], "tab_on": [[6, 6, 6, 4], [12, 5]], "tab_dark": [[6, 8, 6, 4], [12, 5]], "tab_dark_on": [[6, 6, 6, 4], [12, 5]],
	"quick": [[8, 8, 8, 8], [6, 4]], "quick_hover": [[8, 8, 8, 8], [6, 4]], "quick_down": [[8, 8, 8, 8], [6, 4]], "badge": [[8, 8, 8, 8], [4, 0]], "bubble": [[8, 8, 8, 8], [8, 4]],
	"key": [[4, 4, 4, 6], [6, 0]], "bar": [[2, 2, 2, 2], [2, 2]], "scroll": [[2, 2, 2, 2], [0, 0]], "grab": [[4, 4, 4, 4], [6, 4]], "pin_plate": [[4, 4, 4, 6], [8, 4]],
	"toast_info": [[46, 6, 6, 8], [6, 5]], "toast_good": [[46, 6, 6, 8], [6, 5]], "toast_bad": [[46, 6, 6, 8], [6, 5]], "toast_warn": [[46, 6, 6, 8], [6, 5]]
}
const BTN_LIGHT := ["green", "red", "blue", "dark", "wood"]  ## üstüne krem yazı gelen düğmeler

static var big_text: bool = false
static var _boxes: Dictionary = {}
static var _body: FontVariation

static func box(part: String, pad: Variant = null, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var key := "%s|%s|%s" % [part, pad, tint.to_html()]
	if _boxes.has(key): return _boxes[key]
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/kit/" + part + ".png")
	var spec: Array = PARTS.get(part, [[2, 2, 2, 2], [0, 0]])
	if part.begins_with("btn_"): spec = [[4, 6, 4, 10], [12, 6]]
	elif part.begins_with("tag_"): spec = [[4, 4, 4, 4], [6, 1]]
	var m: Array = spec[0]
	sb.texture_margin_left = m[0]; sb.texture_margin_top = m[1]; sb.texture_margin_right = m[2]; sb.texture_margin_bottom = m[3]
	var p: Array = spec[1] if pad == null else pad
	sb.content_margin_left = p[0]; sb.content_margin_right = p[0]; sb.content_margin_top = p[1]; sb.content_margin_bottom = p[1]
	if part.begins_with("btn_"):
		sb.content_margin_bottom = p[1] + 4
		if part.ends_with("_down"):
			sb.content_margin_top = p[1] + 4; sb.content_margin_bottom = p[1]
	elif part.begins_with("toast_"): sb.content_margin_right = 14
	sb.modulate_color = tint
	_boxes[key] = sb
	return sb

static func body_font() -> Font:
	if _body == null:
		_body = FontVariation.new()
		_body.base_font = load("res://assets/fonts/Nunito.ttf")
		_body.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 750}
	return _body

static func body_size() -> int: return 18 if big_text else 15

static func theme() -> Theme:
	var th := Theme.new()
	th.default_font = PixelFont.font(); th.default_font_size = F
	th.set_color("font_color", "Label", INK)
	style_type(th, "Button", "cream")
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_constant("icon_max_width", "Button", 32); th.set_constant("h_separation", "Button", 6)
	for sc in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", sc, box("scroll", [6, 6])); th.set_stylebox("grabber", sc, box("grab")); th.set_stylebox("grabber_highlight", sc, box("grab", null, Color(1.15, 1.15, 1.15))); th.set_stylebox("grabber_pressed", sc, box("grab", null, Color(0.85, 0.85, 0.85)))
	th.set_stylebox("panel", "TooltipPanel", box("prompt")); th.set_color("font_color", "TooltipLabel", CREAM); th.set_font("font", "TooltipLabel", PixelFont.font()); th.set_font_size("font_size", "TooltipLabel", F)
	th.set_stylebox("background", "ProgressBar", box("bar")); th.set_stylebox("fill", "ProgressBar", box("fill_green"))
	return th

static func style_type(th: Theme, type: String, kind: String) -> void:
	for q in [["normal", ""], ["hover", "_hover"], ["pressed", "_down"], ["hover_pressed", "_down"]]: th.set_stylebox(q[0], type, box("btn_" + kind + q[1]))
	th.set_stylebox("disabled", type, box("btn_off"))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: th.set_color(c, type, INK)
	th.set_color("font_disabled_color", type, Color("#6d5c45"))

static func skin(b: Button, kind: String, pad: Variant = null) -> Button:
	var parts: Array = ["btn_" + kind, "btn_" + kind + "_hover", "btn_" + kind + "_down"]
	if kind == "slot": parts = ["slot", "slot_hover", "slot_down"]
	elif kind in ["tab", "tab_on"]: parts = [kind, "tab_hover" if kind == "tab" else kind, "tab_on"]
	elif kind in ["tab_dark", "tab_dark_on"]: parts = [kind, kind, "tab_dark_on"]
	for q in [["normal", 0], ["hover", 1], ["pressed", 2], ["hover_pressed", 2]]: b.add_theme_stylebox_override(q[0], box(parts[q[1]], pad))
	b.add_theme_stylebox_override("disabled", box("btn_off", pad))
	var col: Color = CREAM if kind in BTN_LIGHT or kind.begins_with("tab_dark") else INK
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, col)
	return b

static func button(text: String, kind: String = "cream", cb: Callable = Callable(), icon_name: String = "") -> Button:
	var b := Button.new()
	b.text = Loc.t(text); b.focus_mode = Control.FOCUS_NONE
	skin(b, kind)
	if icon_name != "": b.icon = icon_tex(icon_name) if kind.begins_with("tab") else icon_big(icon_name)
	if cb.is_valid(): b.pressed.connect(func() -> void: RetroAudio.click(); cb.call())
	return b

static func label(text: String, size: int = F, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = Loc.t(text); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", PixelFont.font()); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", 0)
	return l

## Uzun açıklama yazısı: satır kaydıran, okunaklı yazı tipi.
static func body(text: String, color: Color = SOFT) -> Label:
	var l := Label.new()
	l.text = Loc.t(text); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_override("font", body_font()); l.add_theme_font_size_override("font_size", body_size()); l.add_theme_color_override("font_color", color)
	return l

## Sığarsa tek satır, sığmazsa verilen genişlikte kayan başlık.
static func fit(l: Label, max_w: float) -> Label:
	var w: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	if w > max_w:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = max_w
	return l

## Görseller bellekte tutulur: elle çizilen (draw_*) parçalar başvurusu düşen dokuyu beyaz çizer.
static var _tex: Dictionary = {}
static func _held(path: String) -> Texture2D:
	if not _tex.has(path): _tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex[path]
static func icon_tex(n: String) -> Texture2D: return _held("res://assets/ui/icons/" + n + ".png")
static func part_tex(n: String) -> Texture2D: return _held("res://assets/ui/kit/" + n + ".png")

## Düğmeler simgeyi kendi boyunda çizer; piksel boyu yazıyla aynı olsun diye 2 kat büyütülür.
static var _big: Dictionary = {}
static func icon_big(n: String) -> Texture2D:
	if not _big.has(n):
		var tex := icon_tex(n)
		if tex == null: return null
		var im := tex.get_image()
		if im == null: return tex
		im.resize(32, 32, Image.INTERPOLATE_NEAREST)
		_big[n] = ImageTexture.create_from_image(im)
	return _big[n]

static func icon(n: String, px: int = 32) -> TextureRect: return picture(icon_tex(n), Vector2(px, px))

static func picture(tex: Texture2D, size: Vector2, tint: Color = Color.WHITE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex; r.custom_minimum_size = size; r.modulate = tint
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## Çerçeveli insan portresi (64×58 çizim). k: kaç kat büyük. Bütün portreler buradan geçer.
static func portrait(tex: Texture2D, k: int = 1, dark: bool = false) -> PanelContainer:
	var p := panel("portrait_dark" if dark else "portrait"); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(picture(tex, Vector2(PORTRAIT * k)))
	return p
static func is_portrait(tex: Texture2D) -> bool: return tex != null and Vector2i(tex.get_size()) == PORTRAIT
## Elle çizilen yüzeylerde aynı çerçeve; r portrenin kendi alanıdır.
static func draw_portrait(ci: CanvasItem, tex: Texture2D, r: Rect2, dark: bool = false) -> void:
	ci.draw_style_box(box("portrait_dark" if dark else "portrait"), r.grow(12.0)); ci.draw_texture_rect(tex, r, false)

## Yandan araba resmi: kendi boyunda, küçültülmeden; satır alçaksa üstünden kırpılır.
static func car(tex: Texture2D, h: float = 32.0) -> TextureRect:
	var r := picture(tex, Vector2(80, h)); r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; r.clip_contents = true
	if tex != null and tex.get_height() > 36: r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return r

static var _grab_tex: Texture2D = null
static var _grab_hi_tex: Texture2D = null

static func _slider_grabber(hi: bool) -> Texture2D:
	if not hi and _grab_tex != null: return _grab_tex
	if hi and _grab_hi_tex != null: return _grab_hi_tex
	var im := Image.create(18, 26, false, Image.FORMAT_RGBA8)
	var out := Color("#23150e")
	var base := Color("#ffd98a") if hi else Color("#f2b83a")
	var top := Color("#fff3d6")
	var sh := Color("#a56a3c")
	for y in range(26):
		for x in range(18):
			if (x == 0 or x == 17) and (y == 0 or y == 25):
				continue
			if x <= 1 or x >= 16 or y <= 1 or y >= 24:
				im.set_pixel(x, y, out)
			elif y <= 3 or x <= 3:
				im.set_pixel(x, y, top)
			elif y >= 21 or x >= 14:
				im.set_pixel(x, y, sh)
			elif (x == 8 or x == 9) and y >= 7 and y <= 18:
				im.set_pixel(x, y, sh)
			else:
				im.set_pixel(x, y, base)
	var tex := ImageTexture.create_from_image(im)
	if hi: _grab_hi_tex = tex
	else: _grab_tex = tex
	return tex

## Ahşap ve pirinç temalı kaydırma çubuğu (fare ve dokunmatik uyumlu).
static func slider(min_v: float, max_v: float, step_v: float, val: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v; s.max_value = max_v; s.step = step_v; s.value = val
	s.custom_minimum_size = Vector2(220, 32)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#4a2b1a"); bg.border_color = Color("#23150e")
	bg.set_border_width_all(2); bg.set_content_margin_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#f2b83a"); fill.border_color = Color("#23150e")
	fill.set_border_width_all(2); fill.set_content_margin_all(6)
	var fill_hi := StyleBoxFlat.new()
	fill_hi.bg_color = Color("#ffd98a"); fill_hi.border_color = Color("#23150e")
	fill_hi.set_border_width_all(2); fill_hi.set_content_margin_all(6)
	s.add_theme_stylebox_override("slider", bg)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	s.add_theme_icon_override("grabber", _slider_grabber(false))
	s.add_theme_icon_override("grabber_highlight", _slider_grabber(true))
	return s

static func panel(part: String, pad: Variant = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(part, pad))
	if part in ["card", "card_dark", "inset", "inset_dark", "bar"] or part.begins_with("tag_"):
		p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p

static func row(sep: int = 6) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h

static func col(sep: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v

static func flow(sep: int = 6) -> HFlowContainer:
	var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation", sep); h.add_theme_constant_override("v_separation", 4); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.mouse_filter = Control.MOUSE_FILTER_PASS
	return h

static func bar(fill: String, height: int = 16) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false; b.custom_minimum_size = Vector2(60, height); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", box("bar")); b.add_theme_stylebox_override("fill", box("fill_" + fill))
	return b

## Klavye tuşu
static func key(k: String) -> PanelContainer:
	var p := panel("key"); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := label(k); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x = 12
	p.add_child(l)
	return p

## Renkli küçük etiket (fiyat, durum)
static func tag(text: String, kind: String = "gray") -> PanelContainer:
	var p := panel("tag_" + kind); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(label(text, F, CREAM))
	return p

## "Ad: değer" bilgi levhası
static func chip(text: String, dark: bool = false) -> PanelContainer:
	var p := panel("inset_dark" if dark else "inset")
	var at := text.find(": ")
	if at > 0 and at < text.length() - 2:
		var h := row(5); p.add_child(h)
		h.add_child(label(text.left(at), F, NIGHT_SOFT if dark else SOFT)); h.add_child(label(text.substr(at + 2), F, CREAM if dark else INK))
	else: p.add_child(label(text, F, CREAM if dark else INK))
	return p

## Aç/kapa anahtarı
static func toggle(on: bool, cb: Callable) -> TextureButton:
	var t := TextureButton.new()
	t.texture_normal = load("res://assets/ui/kit/toggle_%s.png" % ("on" if on else "off"))
	t.focus_mode = Control.FOCUS_NONE; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.pressed.connect(func() -> void: RetroAudio.click(); cb.call())
	return t

static func rule() -> Panel:
	var r := Panel.new(); r.custom_minimum_size = Vector2(0, 8); r.add_theme_stylebox_override("panel", box("rule")); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

## Dünya ve göstergeler için çerçeveli piksel yazı. pos: taban çizgisi; w verilirse o genişlikte hizalanır.
static func draw_text(ci: CanvasItem, pos: Vector2, text: String, size: int = F, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0, outline: Color = Color.TRANSPARENT, face: String = "main") -> void:
	var f := PixelFont.font(face); var p := pos.round(); var k: float = size / 8.0
	if align != HORIZONTAL_ALIGNMENT_LEFT and w > 0.0:
		var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x - k
		p.x = roundf(p.x + (w - tw) * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0))
	if outline.a > 0.0:
		for o in [Vector2(-k, 0), Vector2(k, 0), Vector2(0, -k), Vector2(0, k), Vector2(-k, -k), Vector2(k, -k), Vector2(-k, k), Vector2(k, k)]: ci.draw_string(f, p + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline)
	ci.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
