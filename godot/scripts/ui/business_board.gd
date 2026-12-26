class_name BusinessBoard
extends RefCounted
## İşletme penceresinin parçaları: boş dükkanda iş seçimi, senin dükkanında durum kartı ve işler.
## acts: {"rent": f(type, buy), "shift": f(), "stock": f(), "fix": f(), "pay_fix": f(), "staff": f(), "close": f()}

## Son yedi günün karı ve zararı: ortadaki çizginin üstü kar, altı zarar
class Week extends Control:
	var days: Array = []
	func _init(d: Array) -> void: days = d; custom_minimum_size = Vector2(7 * 22, 56); size_flags_vertical = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		var top := 1
		for n in days: top = maxi(top, absi(int(n)))
		for i in range(7):
			var x := i * 22.0
			draw_rect(Rect2(x, 27, 18, 2), UiKit.SOFT)
			if i >= days.size(): continue
			var h := maxf(2.0, roundf(absf(float(days[i])) / top * 12.0) * 2.0)
			draw_rect(Rect2(x, 26 - h, 18, h) if int(days[i]) >= 0 else Rect2(x, 30, 18, h), UiKit.MONEY if int(days[i]) >= 0 else UiKit.RED)

static func _tex(type: String) -> Texture2D: return Catalog.get_sprite(Catalog.BUSINESS_TYPE_INFO[type]["sprite"])

static func _picture(type: String) -> Control:
	var f := UiKit.panel("inset", [4, 4])
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.add_child(UiKit.picture(_tex(type), Vector2(112, 84)))
	return f

static func _money_tag(text: String, n: int) -> Control: return UiKit.tag(Loc.f(text, [n]), "green" if n > 0 else ("gray" if n > -40 else "red"))

## Boş dükkan: hangi iş burada ne getirir
static func vacant(into: Control, slot: Dictionary, acts: Dictionary) -> void:
	into.add_child(UiKit.body(Loc.t("Dükkan kendi kendine dönmez. Mesaiye uğrar, rafı doldurursan kazandırır. Boş bırakırsan zarar yazar."), UiKit.SOFT))
	var order: Array = Catalog.BUSINESS_TYPE_INFO.keys()
	order.sort_custom(func(a, b): return Business.outlook(a, slot, false)[0] > Business.outlook(b, slot, false)[0])
	for type in order:
		var bi: Dictionary = Catalog.BUSINESS_TYPE_INFO[type]
		var p := UiKit.panel("card"); into.add_child(p)
		var h := UiKit.row(12); p.add_child(h)
		h.add_child(_picture(type))
		var v := UiKit.col(4); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(v)
		var syn: float = float(bi["synergy"].get(slot["district"], 1.0))
		var head := UiKit.flow(8); v.add_child(head)
		head.add_child(UiKit.fit(UiKit.label(str(bi["name"]), UiKit.F, UiKit.INK), 340))
		head.add_child(UiKit.tag("Çok uygun yer" if syn >= 1.2 else ("Uygun değil" if syn <= 0.6 else "İdare eder"), "green" if syn >= 1.2 else ("red" if syn <= 0.6 else "gray")))
		v.add_child(UiKit.body(Loc.t(bi["desc"]), UiKit.SOFT))
		var look := Business.outlook(type, slot, false)
		var f := UiKit.flow(4); v.add_child(f)
		f.add_child(UiKit.chip(Loc.f("Kurulum: %d TL", [int(bi["setupCost"])])))
		f.add_child(_money_tag("İlgilenirsen: günde %+d TL", look[0])); f.add_child(_money_tag("Boş bırakırsan: günde %+d TL", look[1]))
		var b := UiKit.col(6); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
		b.add_child(UiKit.button("Kirala", "green", acts["rent"].bind(type, false)))
		b.add_child(UiKit.button("Satın Al", "gold", acts["rent"].bind(type, true)))

static func _act(into: Control, icon: String, title: String, desc: String, btn: String, kind: String, cb: Callable, off: bool = false) -> Button:
	var p := UiKit.panel("card_off" if off else "card", [10, 5]); into.add_child(p)
	var h := UiKit.row(10); p.add_child(h)
	h.add_child(UiKit.icon(icon))
	var v := UiKit.col(2); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(v)
	v.add_child(UiKit.fit(UiKit.label(title, UiKit.F, UiKit.INK), 520))
	if desc != "": v.add_child(UiKit.body(Loc.t(desc), UiKit.SOFT))
	var b := UiKit.button(btn, kind, cb); b.disabled = off; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
	return b

## Senin dükkanın: durum, son günler ve yapılacaklar
static func mine(into: Control, b: Dictionary, acts: Dictionary) -> void:
	var k := Business.kind(b)
	var type := str(b["businessType"])
	var p := UiKit.panel("card_hot" if b["rush"] else "card"); into.add_child(p)
	var h := UiKit.row(14); p.add_child(h)
	h.add_child(_picture(type))
	var v := UiKit.col(6); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	var head := UiKit.flow(8); v.add_child(head)
	head.add_child(UiKit.fit(UiKit.label(str(Business.info(b)["name"]), UiKit.F, UiKit.INK), 360))
	head.add_child(UiKit.tag("Senin" if b["status"] == "player_owned" else "Kiraladın", "gold"))
	if b["rush"]: head.add_child(UiKit.tag("Bugün kalabalık", "green"))
	if b["trouble"]: head.add_child(UiKit.tag("Arıza var", "red"))
	var r := UiKit.row(8); v.add_child(r)
	var rl := UiKit.label("İtibar", UiKit.F, UiKit.INK); rl.custom_minimum_size.x = 96; r.add_child(rl)
	var rep: float = float(b["rep"])
	var bar := UiKit.bar("green" if rep >= 60.0 else ("gold" if rep >= 30.0 else "red"), 16); bar.max_value = 100; bar.value = rep
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(bar)
	var s := UiKit.row(8); v.add_child(s)
	var sl := UiKit.label("Malzeme", UiKit.F, UiKit.INK); sl.custom_minimum_size.x = 96; s.add_child(sl)
	for i in range(Business.MAX_STOCK): s.add_child(UiKit.picture(UiKit.icon_tex("box"), Vector2(32, 32), Color.WHITE if i < int(b["stock"]) else Color(0.25, 0.2, 0.2, 0.3)))
	var c := UiKit.col(2); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(c)
	c.add_child(UiKit.label("Son 7 gün", UiKit.F, UiKit.SOFT)); c.add_child(Week.new(b["week"]))
	var last: int = int(b.get("lastDailyProfit", 0))
	if not b["week"].is_empty(): c.add_child(_money_tag("Dün: %+d TL", last))
	# Yapılacaklar
	if b["trouble"]:
		_act(into, "wrench", str(k["trouble"]), "Arıza giderilene kadar mesai yapılamaz, ciro düşer.", "Kendin onar", "green", acts["fix"])
		_act(into, "worker", "Usta çağır", "Beklemeden halleder.", Loc.f("Öde (%d TL)", [Business.repair_cost()]), "gold", acts["pay_fix"])
	var why := Business.shift_block(b)
	_act(into, "hand", str(k["work"]), why if why != "" else Loc.f("Mesai %d/%d: iyi iş çıkarırsan kasaya yaklaşık %d TL girer, itibar artar.", [int(b["shifts"]) + 1, Business.SHIFTS, Business.shift_pay(b, 0.85)]), "Mesaiye başla", "green", acts["shift"], why != "")
	var full: bool = int(b["stock"]) >= Business.MAX_STOCK
	_act(into, "box", str(k["goods"]), "Raflar dolu." if full else "Her gün bir koli harcanır. Biterse ciro iyice düşer.", "Dolu" if full else Loc.f("Doldur (%d TL)", [Business.restock_cost(b)]), "green", acts["stock"], full)
	_act(into, "worker", "Eleman", "Sen yokken dükkana bakar, itibarı ortada tutar, rafı boş bırakmaz.", "İşten çıkar" if b["staff"] else Loc.f("Al (günde %d TL)", [Business.wage()]), "cream" if b["staff"] else "gold", acts["staff"])
	var fixed := UiKit.flow(4); into.add_child(fixed)
	if b["status"] == "player_rented": fixed.add_child(UiKit.chip(Loc.f("Kira: günde %d TL", [Business.rent(b)])))
	fixed.add_child(UiKit.chip(Loc.f("Fatura: günde %d TL", [Business.bills()])))
	fixed.add_child(UiKit.chip(Loc.f("Bugün kasa: %+d TL", [int(b["today"])])))
	var own: bool = b["status"] == "player_owned"
	var out := {"sure": false}
	var btn: Button = _act(into, "door", "Dükkanı sat" if own else "Dükkanı devret", Loc.f("Mülkü %d TL'ye geri verirsin.", [Business.close_value(b)]) if own else "Kira biter, kurulum parası geri gelmez.", "Sat" if own else "Devret", "red", Callable())
	btn.pressed.connect(func():
		if out["sure"]: acts["close"].call()
		else: out["sure"] = true; btn.text = Loc.t("Emin misin?"))
