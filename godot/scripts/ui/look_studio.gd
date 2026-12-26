class_name LookStudio
extends HBoxContainer
## Görünüm ekranı: solda canlı önizleme, sağda parçalar. Berber, giyim, ayakkabı, yarış mağazası, evdeki gardırop ile ayna ve kariyer başlangıcı aynı ekrandır.
## Kıyafet bölmeleri Wardrobe.CATS içindedir. Gardırop ve ayna yalnızca alınmış parçaları gösterir.

signal closed
signal bought(message: String)

const TABS := {"body": ["Ten", "face"], "style": ["Saç", "scissors"], "beard": ["Sakal", "face"]}
const CLOSET := ["tee", "shirt", "knit", "work", "coat", "pants", "hat", "helmet", "gloves", "neck", "glasses", "shoe"]
const MODES := {
	"barber": ["style", "beard"], "clothes": ["tee", "shirt", "knit", "work", "coat", "pants", "hat", "gloves", "neck", "glasses"], "shoes": ["shoe"],
	"race": ["helmet", "work", "tee", "shirt", "coat", "pants", "gloves", "glasses", "shoe"], "wardrobe": CLOSET,
	"mirror": ["body"] + CLOSET, "create": ["body", "style", "beard", "tee", "work", "hat"]
}
const OWN_ONLY := ["mirror", "wardrobe", "create"]
const DIRS := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]

var mode: String = "mirror"
var draft: Dictionary = {}
var tab: String = ""
var _dir: int = 0
var _walk: bool = false
var _clock: float = 0.0
var _frame: int = -1
var _view: Control
var _right: VBoxContainer
var _pay: VBoxContainer

func setup(m: String) -> void:
	mode = m
	Wardrobe.ensure()
	draft = GameState.s["appearance"].duplicate()
	tab = MODES[mode][0]
	add_theme_constant_override("separation", 14)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var left := UiKit.col(8)
	left.custom_minimum_size.x = 252
	add_child(left)
	_view = Control.new()
	_view.custom_minimum_size = Vector2(252, 262)
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.draw.connect(_draw_view)
	left.add_child(_view)
	var turn := UiKit.row(6)
	turn.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(turn)
	turn.add_child(UiKit.button("", "cream", func(): _dir = posmod(_dir + 1, 8); _view.queue_redraw(), "left"))
	turn.add_child(UiKit.button("Yürü", "cream", func(): _walk = not _walk; _view.queue_redraw(), "run"))
	turn.add_child(UiKit.button("", "cream", func(): _dir = posmod(_dir - 1, 8); _view.queue_redraw(), "right"))
	_pay = UiKit.col(6)
	left.add_child(_pay)
	_right = UiKit.col(8)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_right)
	_build()

func _process(delta: float) -> void:
	_clock += delta
	var f: int = int(_clock * (9.0 if _walk else 1.6))
	if f != _frame: _frame = f; _view.queue_redraw()

func _draw_view() -> void:
	var w := _view.size.x
	_view.draw_style_box(UiKit.box("inset"), Rect2(Vector2.ZERO, _view.size))
	_view.draw_rect(Rect2(10, 206, w - 20, 44), Color("#c9a877")); _view.draw_rect(Rect2(10, 206, w - 20, 2), Color("#9a7448"))
	var look := PersonArt.from_appearance(draft)
	_view.draw_texture_rect(PersonArt.tex(look, DIRS[_dir], _frame, _walk), Rect2(w * 0.5 - 44, 48, 120, 180), false)
	UiKit.draw_portrait(_view, PersonArt.portrait(look), Rect2(18, 18, 64, 58))

func _look_with(key: String, val: Variant) -> Dictionary:
	var d := draft.duplicate(); d[key] = val
	if key == "hairStyle": d["hatStyle"] = "none"
	return PersonArt.from_appearance(d)

func _build() -> void:
	UiKit.clear(_right)
	if MODES[mode].size() > 1:
		var bar := UiKit.flow(4)
		_right.add_child(bar)
		for t in MODES[mode]:
			var q: Array = TABS.get(t, Wardrobe.CATS.get(t))
			var b := UiKit.button(q[0], "tab_on" if t == tab else "tab", func(): tab = t; _build(), q[1])
			if t == tab: b.set_meta("tab", true)
			bar.add_child(b)
	var grid := UiKit.flow(8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match tab:
		"body":
			_swatches("Ten rengi", "skinColor", Wardrobe.SKINS)
			_right.add_child(UiKit.label("Yüz hatları", UiKit.F, UiKit.SOFT))
			_right.add_child(grid)
			for q in [[false, "Keskin"], [true, "Yumuşak"]]: _card(grid, PersonArt.portrait(_look_with("fem", q[0])), str(q[1]), "", bool(draft["fem"]) == q[0], func(): draft["fem"] = q[0]; _build())
		"style":
			_right.add_child(grid)
			for h in Catalog.BARBER_HAIR_STYLES: _card(grid, PersonArt.portrait(_look_with("hairStyle", h["id"])), str(h["name"]), _price(int(h["price"]), str(GameState.s["appearance"]["hairStyle"]) == h["id"]), str(draft["hairStyle"]) == h["id"], func(): draft["hairStyle"] = h["id"]; draft["hatStyle"] = "none"; _build())
			_swatches(Loc.f("Saç rengi: %s", [Loc.money(Economy.cost(140))]) if mode != "create" else "Saç rengi", "hairColor", Catalog.BARBER_HAIR_COLORS.map(func(c: Dictionary) -> String: return c["color"]))
		"beard":
			_right.add_child(grid)
			for h in Catalog.BARBER_BEARD_STYLES: _card(grid, PersonArt.portrait(_look_with("beardStyle", h["id"])), str(h["name"]), _price(int(h["price"]), str(GameState.s["appearance"]["beardStyle"]) == h["id"]), str(draft["beardStyle"]) == h["id"], func(): draft["beardStyle"] = h["id"]; _build())
		_: _build_cat(grid)
	_build_pay()
	_view.queue_redraw()

## Bir kıyafet bölmesi: çıkarma kartı, parçalar ve boya kutuları.
func _build_cat(grid: Control) -> void:
	var slot: String = Wardrobe.CATS[tab][2]; var key: String = Wardrobe.SLOTS.get(slot, "shoeId")
	var list: Array = Wardrobe.in_cat(tab, -1 if mode in OWN_ONLY else (1 if mode == "race" else 0))
	if mode in OWN_ONLY: list = list.filter(func(h: Dictionary) -> bool: return Wardrobe.owns(h["id"]))
	var off := Wardrobe.item(slot + "_none")
	if not off.is_empty() and off not in list: list.push_front(off)
	_right.add_child(grid)
	for h in list:
		var d := draft.duplicate(); var val: String = str(h.get("value", h["id"])); d[key] = val
		if slot == "shoe": d["shoeColor"] = h["color"]
		if slot == "top": d["coatStyle"] = "none"; d["neckStyle"] = "none"   # altta kalan parça kartta açıkça görünsün
		var look := PersonArt.from_appearance(d)
		_card(grid, PersonArt.portrait(look) if slot in ["hat", "glasses", "neck"] else PersonArt.tex(look, "se"), str(h["name"]), "" if val == "none" else _tag_of(h), str(draft[key]) == val,
			func():
				draft[key] = val
				if slot == "shoe": draft["shoeColor"] = h["color"]
				_build())
	if list.is_empty() or (list.size() == 1 and list[0] == off): _right.add_child(UiKit.body("Bu bölme henüz boş."))
	if str(draft[key]) != "none":
		for q in Wardrobe.TINTS.get(slot, []): _swatches(q[0], q[1], Wardrobe.DYES + (["#693d22"] if slot == "shoe" else []))
	if mode in OWN_ONLY: _right.add_child(UiKit.body("Yeni parçalar Seda Moda, Taban Kundura ve pistteki Pole Yarış Giyim’de satılır. Aldıkların burada birikir."))
	if slot == "top" and str(draft["coatStyle"]) != "none": _right.add_child(UiKit.body("Üstünde mont var. İçindekini görmek için Mont bölmesinden çıkar."))

func _price(n: int, on: bool) -> String:
	if mode == "create": return ""
	return "Şu anki" if on else Loc.money(n)

func _tag_of(h: Dictionary) -> String:
	return Loc.t("Dolabında") if Wardrobe.owns(h["id"]) else Loc.money(int(h["price"]))

func _card(into: Control, tex: Texture2D, title: String, sub: String, on: bool, cb: Callable) -> void:
	var b := UiKit.button("", "green" if on else "cream", cb)
	b.custom_minimum_size = Vector2(136, 158 if sub != "" else 138)
	b.tooltip_text = Loc.t(title); b.clip_contents = true
	var v := UiKit.col(2)
	v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_top = 8; v.offset_left = 4; v.offset_right = -4; v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	if UiKit.is_portrait(tex): v.add_child(UiKit.portrait(tex))
	else:
		var pic := UiKit.picture(tex, Vector2(120, 90))
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; pic.clip_contents = true
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(pic)
	for q in [[title, UiKit.CREAM if on else UiKit.INK], [sub, UiKit.CREAM if on else UiKit.MONEY]]:
		if str(q[0]) == "": continue
		var l := UiKit.fit(UiKit.label(str(q[0]), UiKit.F, q[1]), 124)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	# Ad iki satıra taşarsa kart uzar, fiyat kesilmez
	var h0: float = b.custom_minimum_size.y
	v.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(h0, v.get_combined_minimum_size().y + 14.0))
	into.add_child(b)

func _swatches(title: String, key: String, colors: Array) -> void:
	_right.add_child(UiKit.label(title, UiKit.F, UiKit.SOFT))
	var f := UiKit.flow(2)
	_right.add_child(f)
	for c in colors:
		var hex: String = str(c)
		var on: bool = str(draft[key]).to_lower() == hex.to_lower()
		var b := UiKit.button("", "green" if on else "cream", func(): draft[key] = hex; _build())
		b.custom_minimum_size = Vector2(38, 38)
		var r := ColorRect.new()
		r.color = Color(hex); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.offset_left = 8; r.offset_top = 8; r.offset_right = -8; r.offset_bottom = -10; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(r)
		f.add_child(b)

func _build_pay() -> void:
	UiKit.clear(_pay)
	var b := Wardrobe.bill(draft, mode)
	var n := Wardrobe.total(b)
	for q in b:
		var h := UiKit.row(6)
		_pay.add_child(h)
		var l := UiKit.fit(UiKit.label(str(q["name"]), UiKit.F, UiKit.SOFT), 160)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l); h.add_child(UiKit.label(Loc.money(int(q["price"])), UiKit.F, UiKit.MONEY))
	var changed: bool = draft.hash() != GameState.s["appearance"].hash()
	var ok := UiKit.button(Loc.f("Tıraş ol: %s" if mode == "barber" else "Al ve giy: %s", [Loc.money(n)]) if n > 0 else ("Hazırım" if mode == "create" else ("Tıraş ol" if mode == "barber" else "Giy")), "green", _confirm, "check")
	ok.disabled = (not changed and mode != "create") or int(GameState.s["money"]) < n
	_pay.add_child(ok)
	if int(GameState.s["money"]) < n: _pay.add_child(UiKit.body("Paran yetmiyor.", Color("#b8322a")))
	if changed and mode != "create": _pay.add_child(UiKit.button("Geri al", "cream", func(): draft = GameState.s["appearance"].duplicate(); _build(), "rotate"))

func _confirm() -> void:
	var n := Wardrobe.total(Wardrobe.bill(draft, mode))
	if not Wardrobe.apply(draft, mode): return
	if n > 0: RetroAudio.cash()
	bought.emit({"barber": "Sıhhatler olsun!", "clothes": "Güle güle giy!", "shoes": "Güle güle giy!", "race": "Güle güle giy!"}.get(mode, "Görünümün hazır."))
	if mode == "create": closed.emit()
	else: draft = GameState.s["appearance"].duplicate(); _build()
