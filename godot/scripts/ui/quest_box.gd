class_name QuestBox
extends VBoxContainer
## Görev kutusu: kapalıyken simge ve bekleyen görev sayısı. Yeni görevin kartı 10 saniye görünür, sonra kutuya küçülür.

const SHOW_SEC := 10.0
const W := 300.0
var _btn: QuickButton
var _cards: VBoxContainer
var _quests: Array = []
var _new_ids: Array = []      ## şu an gösterilen yeni görevler
var _timer: float = 0.0
var _open: bool = false       ## oyuncu elle açtı
var _sig: String = ""

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn = QuickButton.make("notebook", "Görevler", "", toggle, 52)
	_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_btn)
	_cards = UiKit.col(6)
	add_child(_cards)

var shown: bool = true: set = _set_shown   ## dinamik arayüz ve yarış gizler
func _set_shown(on: bool) -> void:
	shown = on
	visible = on and not _quests.is_empty()
func is_new() -> bool: return _timer > 0.0
func is_open() -> bool: return _open or _timer > 0.0

func toggle() -> void:
	_open = not is_open()
	_timer = 0.0; _new_ids.clear()
	_rebuild()

func collapse() -> void:
	if not is_open(): return
	_open = false; _timer = 0.0; _new_ids.clear()
	_rebuild()

func refresh() -> void:
	if GameState.s.is_empty(): return
	_quests = Sim.active_quests()
	_btn.badge = _quests.size()
	var seen: Array = GameState.s.get_or_add("questsSeen", [])
	for q in _quests:
		if seen.has(q["id"]): continue
		seen.append(q["id"])
		if q.get("quiet", false): continue
		_new_ids.append(q["id"]); _timer = SHOW_SEC
		RetroAudio.click()
	var sig := str(_quests) + Loc.language
	if sig != _sig: _sig = sig; _rebuild()

func _process(delta: float) -> void:
	if _timer <= 0.0 or GameState.time_paused: return
	_timer -= delta
	if _timer <= 0.0: _shrink()

## Kart sol üst köşeye doğru küçülür, kutu yerinde belirir.
func _shrink() -> void:
	_new_ids.clear()
	if _open: return
	var tw := create_tween().set_parallel()
	_cards.pivot_offset = Vector2.ZERO
	tw.tween_property(_cards, "scale", Vector2(0.16, 0.3), 0.2).set_ease(Tween.EASE_IN)
	tw.tween_property(_cards, "modulate:a", 0.0, 0.2)
	tw.chain().tween_callback(_rebuild)

func _rebuild() -> void:
	UiKit.clear(_cards)
	_cards.scale = Vector2.ONE; _cards.modulate.a = 1.0
	visible = shown and not _quests.is_empty()
	_btn.visible = _open or _timer <= 0.0
	if not is_open(): return
	for q in _quests:
		if not _open and not _new_ids.has(q["id"]): continue
		_cards.add_child(_card(q, not _open))

func _card(q: Dictionary, fresh: bool) -> Control:
	var p := UiKit.panel("hud")
	p.custom_minimum_size = Vector2(W, 0)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: collapse())
	var v := UiKit.col(2)
	p.add_child(v)
	if fresh:
		var t := UiKit.tag("YENİ GÖREV", "red")
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(t)
	var h := UiKit.row(6)
	v.add_child(h)
	h.add_child(UiKit.icon(str(q["icon"])))
	var l := UiKit.label(str(q["title"]))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	v.add_child(UiKit.body(str(q["hint"])))
	return p
