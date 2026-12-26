class_name TrophyShelfView
extends VBoxContainer
## Kupa rafı ekranı: kupayı tut, istediğin göze bırak. Dokunup sonra göze dokunmak da olur.

const K := 6.0
var _pic: Control
var _box: HFlowContainer
var _info: Label
var _sub: Label
var _held: int = -1          ## elde tutulan kupa
var _drag: bool = false
var _mouse := Vector2.ZERO

func setup() -> void:
	Trophies.ensure()
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info = UiKit.label("", UiKit.F, UiKit.INK); _sub = UiKit.label("", UiKit.F, UiKit.SOFT)
	add_child(_info); add_child(_sub)
	_pic = Control.new()
	var size_px: Vector2 = Catalog.get_sprite("i_trophy%d" % (Trophies.level() + 1)).get_size() * _k()
	_pic.custom_minimum_size = size_px
	_pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pic.draw.connect(_draw_shelf); _pic.gui_input.connect(_on_input)
	add_child(_pic)
	add_child(UiKit.label("Alt göz", UiKit.F, UiKit.SOFT))
	_box = UiKit.flow(6)
	add_child(_box)
	_refresh()

func _k() -> float: return [8.0, 7.0, 6.0][Trophies.level()]

func _refresh() -> void:
	UiKit.clear(_box)
	var rest := Trophies.stored()
	for t in rest:
		var b := UiKit.button("", "green" if int(t["id"]) == _held else "cream", func(): _held = -1 if _held == int(t["id"]) else int(t["id"]); _refresh())
		b.custom_minimum_size = Vector2(54, 64); b.tooltip_text = Trophies.title(t)
		var p := UiKit.picture(Trophies.icon(t), Vector2(42, 54)); p.position = Vector2(6, 4); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(p); _box.add_child(b)
	if _held >= 0 and _held in Trophies.shelf()["slots"]: _box.add_child(UiKit.button("Alt göze kaldır", "cream", func(): Trophies.put(_held, -1); _held = -1; _refresh(), "box"))
	elif rest.is_empty(): _box.add_child(UiKit.body("Boş. Raftan kaldırdığın kupalar burada durur."))
	var tr := Trophies.find(_held)
	if tr.is_empty():
		_info.text = Loc.f("%s: %d/%d göz dolu", [Loc.t(Trophies.SHELVES[Trophies.level()]["name"]), Trophies.shelf()["slots"].filter(func(v: int) -> bool: return v >= 0).size(), Trophies.capacity()])
		_sub.text = Loc.t("Henüz kupan yok. İlk yarışını kazan, raf şenlensin." if Trophies.list().is_empty() else ("Kupayı tut ve istediğin göze bırak. Raf dolunca daha büyüğü gelir." if Trophies.level() < 2 else "Kupayı tut ve istediğin göze bırak."))
	else: _info.text = Trophies.title(tr); _sub.text = Trophies.date(tr)
	_pic.queue_redraw()

func _slot_at(p: Vector2) -> int:
	for i in range(Trophies.capacity()):
		var r := Trophies.slot_rect(i)
		if Rect2(r.position * _k(), r.size * _k()).has_point(p): return i
	return -1

func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
		if _held >= 0 and e.button_mask & MOUSE_BUTTON_MASK_LEFT: _drag = true
		_pic.queue_redraw(); return
	if not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT: return
	_mouse = e.position
	var i := _slot_at(e.position)
	var slots: Array = Trophies.shelf()["slots"]
	if e.pressed:
		if _held < 0:
			if i >= 0 and int(slots[i]) >= 0: _held = int(slots[i])
		elif i >= 0:
			if int(slots[i]) == _held: _held = -1
			else: _drop(i); return
	elif _drag:
		_drag = false
		if i >= 0 and int(slots[i]) != _held: _drop(i); return
		_held = -1
	_refresh()

func _drop(i: int) -> void:
	Trophies.put(_held, i); _held = -1; _drag = false
	RetroAudio.click()
	_refresh()

func _draw_shelf() -> void:
	var tex: Texture2D = Catalog.get_sprite("i_trophy%d" % (Trophies.level() + 1))
	_pic.draw_texture_rect(tex, Rect2(Vector2.ZERO, tex.get_size() * _k()), false)
	var hover := _slot_at(_mouse)
	if _held >= 0:
		for i in range(Trophies.capacity()):
			var r := Trophies.slot_rect(i)
			_pic.draw_rect(Rect2(r.position * _k(), r.size * _k()).grow(-2.0), Color("#ffe066") if i == hover else Color(1, 0.88, 0.4, 0.35), false, 3.0)
	Trophies.draw(_pic, Vector2.ZERO, _k(), Color.WHITE, _held if _drag else -1)
	if _drag and _held >= 0: _pic.draw_texture_rect_region(Catalog.get_sprite("trophies"), Rect2(_mouse - Trophies.CELL * _k() * 0.5, Trophies.CELL * _k()), Trophies.region(Trophies.find(_held)))
