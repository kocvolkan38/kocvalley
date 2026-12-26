class_name WorkshopBoard
extends RefCounted
## Alet ekranının parçaları: ilerleme çubuğu ve iş listesi satırları.

static func progress() -> Control:
	var total: int = Catalog.SERVICES.size()
	var open: int = Workshop.open_jobs().size()
	var h := UiKit.row(10)
	h.add_child(UiKit.icon("wrench"))
	var l := UiKit.label(Loc.f("Yapabildiğin iş: %d/%d", [open, total]), UiKit.F, UiKit.INK)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var b := UiKit.bar("green", 16)
	b.max_value = total
	b.value = open
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return h

## Bir iş: durumu, getirisi ve istediği aletler. Eksik alet soluk çizilir.
static func job_row(sv: Dictionary, thumb: Callable) -> Control:
	var lacking: Array = Workshop.missing(sv)
	var level_ok: bool = Workshop.level_ok(sv)
	var open: bool = level_ok and lacking.is_empty()
	var p := UiKit.panel("card_done" if open else ("card" if level_ok else "card_off"), [10, 5])
	var h := UiKit.row(10)
	p.add_child(h)
	var v := UiKit.col(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var head := UiKit.flow(8)
	v.add_child(head)
	head.add_child(UiKit.fit(UiKit.label(str(sv["name"]), UiKit.F, UiKit.INK), 420))
	head.add_child(UiKit.tag("Açık" if open else ("Alet gerekli" if level_ok else Loc.f("Seviye %d", [int(sv["minLevel"])])), "green" if open else ("red" if level_ok else "gray")))
	var chips := UiKit.flow(4)
	v.add_child(chips)
	chips.add_child(UiKit.chip(Loc.f("Piyasa: %d TL", [int(sv["marketPrice"])])))
	chips.add_child(UiKit.chip(Loc.f("Süre: %d dk", [int(sv["baseMinutes"])])))
	if sv.get("tools", []).is_empty():
		var none := UiKit.label("Alet istemez", UiKit.F, UiKit.SOFT)
		none.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(none)
	for t in sv.get("tools", []):
		var have: bool = not lacking.has(t)
		var box := UiKit.panel("inset", [4, 4])
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.tooltip_text = Loc.t(Catalog.FURNITURE_MAP[t]["name"])
		box.add_child(UiKit.picture(thumb.call(t), Vector2(56, 44), Color.WHITE if have else Color(0.25, 0.2, 0.2, 0.55)))
		h.add_child(box)
	return p

## İş adları etiket olarak: yeşil yapılabiliyor, kırmızı alet bekliyor, gri seviye bekliyor.
static func job_tags(jobs: Array) -> Control:
	var f := UiKit.flow(4)
	for sv in jobs:
		var level_ok: bool = Workshop.level_ok(sv)
		var text: String = Loc.t(sv["name"]) if level_ok else Loc.f("%s (Seviye %d)", [sv["name"], int(sv["minLevel"])])
		f.add_child(UiKit.tag(text, "green" if Workshop.can_offer(sv) else ("red" if level_ok else "gray")))
	return f

## Ortak kart: resim, metin sütunu ve düğme. Metin sütununu döndürür.
static func _card(into: Control, tex: Texture2D, look: String, btn: String, cb: Callable, disabled: bool) -> Control:
	var p := UiKit.panel(look)
	into.add_child(p)
	var h := UiKit.row(12)
	p.add_child(h)
	var frame := UiKit.panel("inset", [4, 4])
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_child(UiKit.picture(tex, Vector2(76, 48), Color.WHITE))
	h.add_child(frame)
	var v := UiKit.col(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var b := UiKit.button(btn, "green", cb)
	b.disabled = disabled
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return v

## Bir alet: fiyatı, açtığı işler ve yokluğunda kaçan müşteriler.
static func tool_card(into: Control, f: Dictionary, tex: Texture2D, btn: String, cb: Callable, disabled: bool) -> void:
	var owned: bool = Workshop.owns(f["id"])
	var v := _card(into, tex, "card_done" if owned else "card", btn, cb, disabled)
	var head := UiKit.flow(8)
	v.add_child(head)
	head.add_child(UiKit.fit(UiKit.label(str(f["name"]), UiKit.F, UiKit.INK), 380))
	if not owned: head.add_child(UiKit.tag(Loc.f("%d TL", [int(f["price"])]), "gold"))
	v.add_child(UiKit.body(Loc.t(f["description"]), UiKit.SOFT))
	v.add_child(job_tags(Workshop.jobs_of(f["id"])))
	var lost: Dictionary = Workshop.missed(f["id"])
	if not owned and int(lost["count"]) > 0:
		v.add_child(UiKit.body(Loc.f("Bu alet yok diye %d müşteri döndü, yaklaşık %d TL kaçtı.", [int(lost["count"]), int(lost["value"])]), UiKit.RED))

## Tamir ekranında: ustalığın yettiği ama alet bekleyen işler.
static func hint_card(into: Control, cb: Callable) -> void:
	var locked: Array = Workshop.locked_jobs()
	if locked.is_empty(): return
	var v := _card(into, UiKit.icon_tex("tools"), "card", "Aletlere Bak", cb, false)
	v.add_child(UiKit.label("Alet bekleyen işler", UiKit.F, UiKit.INK))
	v.add_child(job_tags(locked))

## Alet bekleyenler üstte, sonra açıklar, en altta seviye bekleyenler.
static func sorted_jobs() -> Array:
	var later: Array = Catalog.SERVICES.filter(func(sv: Dictionary) -> bool: return not Workshop.level_ok(sv))
	return Workshop.locked_jobs() + Workshop.open_jobs() + later
