class_name StoryScene
extends Control
## Hikaye sahnesi: sinema şeritleri, yer ve saat etiketi, büyük portreli konuşma kutusu, seçenekler ve ödül kartı.
## Dokunma, sol tık, E, boşluk ya da Enter ilerletir; seçenekler 1-3 tuşlarıyla da seçilir. ESC ya da "Geç" sıradaki seçime atlar.

signal finished(beat: Dictionary)
signal speaker_changed(who: String)

const BAR := 46.0
const SPEED := 58.0   ## saniyede harf

var beat: Dictionary = {}
var _queue: Array = []
var _picked: Array = []
var _line: Dictionary = {}
var _skip: bool = false
var _reward: bool = false      ## son sayfa: ödül kartı
var _shown: float = 0.0
var _open_t: float = 0.0
var _blip: int = 0
var _voice: float = 440.0
var _top: ColorRect
var _bottom: ColorRect
var _place: PanelContainer
var _place_lbl: Label
var _title_lbl: Label
var _col: VBoxContainer
var _choices_frame: PanelContainer
var _choices: VBoxContainer
var _box: PanelContainer
var _left: Control
var _right: Control
var _pic_l: TextureRect
var _pic_r: TextureRect
var _name: PanelContainer
var _name_lbl: Label
var _role_lbl: Label
var _text: Label
var _more: TextureRect
var _skip_btn: Button
var _card: CenterContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dim.color = Color(0.05, 0.03, 0.05, 0.30); dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_top = _bar(Control.PRESET_TOP_WIDE); _bottom = _bar(Control.PRESET_BOTTOM_WIDE)

	_place = UiKit.panel("hud")
	_place.position = Vector2(20, BAR + 14); _place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_place)
	var pv := UiKit.col(2)
	_place.add_child(pv)
	_title_lbl = UiKit.label("", UiKit.F, Color("#8a3a1c")); pv.add_child(_title_lbl)
	_place_lbl = UiKit.body("", UiKit.SOFT); _place_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF; pv.add_child(_place_lbl)

	_skip_btn = UiKit.button("Geç", "cream", skip, "right")
	_skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip_btn.offset_right = -20; _skip_btn.offset_top = BAR + 14
	add_child(_skip_btn)

	# Alt konuşma kutusu: seçenekler kutunun İÇİNDE, tasarıma uygun çerçeveyle gelir
	_col = UiKit.col(8)
	_col.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_col.grow_horizontal = Control.GROW_DIRECTION_BOTH; _col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_col.offset_bottom = -BAR - 12
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)
	_box = UiKit.panel("board")
	_box.custom_minimum_size = Vector2(900, 176); _box.mouse_filter = Control.MOUSE_FILTER_STOP
	_col.add_child(_box)
	var h := UiKit.row(16)
	_box.add_child(h)
	_pic_l = UiKit.picture(null, Vector2(128, 116)); _left = _framed(_pic_l); h.add_child(_left)
	var v := UiKit.col(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := UiKit.row(8)
	v.add_child(top)
	_name = UiKit.panel("header", [14, 5]); _name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name_lbl = UiKit.label("", UiKit.F, UiKit.CREAM); _name.add_child(_name_lbl); top.add_child(_name)
	_role_lbl = UiKit.body("", UiKit.SOFT); _role_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; top.add_child(_role_lbl)
	_text = UiKit.body("", UiKit.INK)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("font_size", 21 if UiKit.big_text else 19)
	v.add_child(_text)

	_choices_frame = UiKit.panel("inset", [10, 8])
	_choices_frame.visible = false
	v.add_child(_choices_frame)
	_choices = UiKit.col(6)
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_frame.add_child(_choices)

	_more = UiKit.icon("right", 24); _more.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(_more)
	_pic_r = UiKit.picture(null, Vector2(128, 116)); _right = _framed(_pic_r); h.add_child(_right)

	_card = CenterContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)

func _bar(preset: int) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color("#120b0c"); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.set_anchors_preset(preset)
	add_child(r)
	return r

func _framed(pic: TextureRect) -> Control:
	var f := UiKit.panel("inset", [6, 6])
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_child(pic)
	return f

# --- Akış ---------------------------------------------------------------------
func play(b: Dictionary) -> void:
	beat = b; _picked = []; _skip = false; _reward = false; _open_t = 0.0
	var fin: String = str(Story.state()["final"])
	_queue = b["lines"].filter(func(l: Dictionary) -> bool: return not l.has("if") or l["if"] == fin)
	var c := Story.chapter_of(b)
	_place.visible = not c.is_empty()
	if not c.is_empty():
		var no: int = Story.data()["main"].find(c) + 1
		_title_lbl.text = Loc.f("Bölüm %d: %s", [no, c["title"]]) if no > 0 else Loc.t(c["title"])
		_place_lbl.text = Loc.f("%s, saat %s", [b["place"], GameState.format_time()])
	UiKit.clear(_card); _col.visible = true; _skip_btn.visible = true
	visible = true
	_top.offset_bottom = 0.0; _bottom.offset_top = 0.0
	modulate.a = 0.0
	RetroAudio.door()
	_next()

func _next() -> void:
	UiKit.clear(_choices)
	if _choices_frame: _choices_frame.visible = false
	while true:
		if _queue.is_empty(): _end(); return
		_line = _queue.pop_front()
		if _line.has("picks"): _show_picks(); return
		if not _skip: _show_line(); return

func _show_line() -> void:
	var who: String = str(_line.get("who", ""))
	var me: bool = who == "me"
	speaker_changed.emit(who)
	_left.visible = who != "" and not me; _right.visible = me
	_name.visible = who != ""; _role_lbl.visible = who != "" and not me
	if who != "":
		var look: Dictionary = PersonArt.player_look() if me else PersonArt.look_of(Catalog.NPC_MAP.get(who, {"id": who}))
		(_pic_r if me else _pic_l).texture = PersonArt.portrait_mood(look, str(_line.get("mood", "calm")), bool(_line.get("bare", false)))
		_name_lbl.text = Loc.t(Story.npc_name(who))
		_role_lbl.text = Loc.t(str((Story.VOICES[who] if Story.VOICES.has(who) else Catalog.NPC_MAP[who]).get("role", "")))
		_voice = 300.0 + float(absi(who.hash()) % 7) * 34.0 + (90.0 if bool(look.get("fem", false)) else 0.0)
	_text.text = Loc.t(str(_line.get("say", _line.get("note", ""))))
	_text.add_theme_color_override("font_color", UiKit.INK if who != "" else Color("#6a4a34"))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if who != "" else HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP if who != "" else VERTICAL_ALIGNMENT_CENTER
	_text.visible_characters = 0; _shown = 0.0; _blip = 0; _more.modulate.a = 0.0

func _show_picks() -> void:
	_skip = false
	_text.visible_characters = -1; _more.modulate.a = 0.0
	if _choices_frame: _choices_frame.visible = true
	var n := 0
	for p in _line["picks"]:
		n += 1
		var b := UiKit.button(Loc.f("%d. %s", [n, p["pick"]]), "cream", _pick.bind(n - 1))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		_choices.add_child(b)

func _pick(i: int) -> void:
	if not _line.has("picks") or i >= _line["picks"].size(): return
	var p: Dictionary = _line["picks"][i]
	_picked.append_array(p.get("gain", []))
	_queue = [{"who": "me", "mood": "calm", "say": p["pick"]}] + p.get("then", []) + _queue
	_line = {}
	_next()

func advance() -> void:
	if _open_t < 0.25: return
	if _reward: _leave(); return
	if _line.has("picks"): return
	if _text.visible_characters >= 0 and _text.visible_characters < _text.text.length(): _text.visible_characters = -1; _shown = 99999.0; return
	RetroAudio.click()
	_next()

## Seçime ya da sahnenin sonuna kadar atlar; seçim oyuncuya kalır.
func skip() -> void:
	if _reward: _leave(); return
	if _line.has("picks"): return
	_skip = true
	_next()

func _end() -> void:
	if Story.chapter_of(beat).is_empty(): _leave(); return   # plaket gibi ödülsüz metin
	_reward = true
	var gains: Array = Story.finish(beat, _picked)
	_col.visible = false; _skip_btn.visible = false; _place.visible = false
	var c := Story.chapter_of(beat)
	var over: bool = Story.next_of(c).is_empty()
	var p := UiKit.panel("board")
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(p)
	var v := UiKit.col(10)
	v.custom_minimum_size.x = 460
	p.add_child(v)
	var kind: String = c["kind"]
	var head := UiKit.tag({"main": "BÖLÜM TAMAMLANDI", "side": "YAN HİKAYE TAMAMLANDI", "events": "MEVSİM OLAYI"}[kind] if over else "DEFTERE YAZILDI", "gold" if over else "green")
	head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(head)
	var t := UiKit.label(c["title"] if over else beat["title"], UiKit.F_BIG if over else UiKit.F)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if over and str(c["summary"]) != "":
		var s := UiKit.body(c["summary"]); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s)
	for g in gains:
		var r := UiKit.row(8)
		v.add_child(r)
		r.add_child(UiKit.icon(g[0]))
		var l := UiKit.body(g[1], UiKit.INK); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(l)
	var nx := Story.main_beat() if kind == "main" else Story.next_of(c)
	if not nx.is_empty():
		v.add_child(UiKit.rule()); v.add_child(UiKit.body(Loc.f("Sırada: %s", [Story.hint(nx)])))
	var ok := UiKit.button("Devam", "green", _leave); ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ok)
	if over: RetroAudio.level_up()
	else: RetroAudio.cash()

func _leave() -> void:
	if not visible: return
	visible = false
	UiKit.clear(_choices); UiKit.clear(_card)
	finished.emit(beat)

func _process(delta: float) -> void:
	if not visible: return
	_open_t += delta
	var k: float = ease(clampf(_open_t / 0.35, 0.0, 1.0), 0.4)
	modulate.a = k; _top.offset_bottom = BAR * k; _bottom.offset_top = -BAR * k
	if _reward or _line.has("picks"): return
	var full: int = _text.text.length()
	if _text.visible_characters >= 0 and _text.visible_characters < full:
		_shown += delta * SPEED
		_text.visible_characters = mini(full, int(_shown))
		if _line.has("who") and _text.visible_characters >= _blip:
			_blip = _text.visible_characters + 4
			RetroAudio.tone(_voice * randf_range(0.94, 1.08), 0.035, "triangle", 0.05)
	else: _more.modulate.a = 0.55 + 0.45 * sin(_open_t * 6.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT: advance(); accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode <= KEY_4 and _line.has("picks"): RetroAudio.click(); _pick(event.keycode - KEY_1)
	elif event.is_action_pressed("ui_cancel"): skip()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"): advance()
	get_viewport().set_input_as_handled()
