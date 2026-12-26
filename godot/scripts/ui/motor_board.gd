class_name MotorBoard
extends RefCounted
## Dört pist liginin ekran parçaları: lig afişi, sezon takvimi, parça kartları, sezon sonu afişi.

const TIERC: Array[String] = ["green", "blue", "red"]

## Ligin afişi: simge, klas, açıklama ve ödüller.
static func banner(id: String) -> Control:
	var se: Dictionary = MotorLeague.SERIES[id]
	var t: int = MotorLeague.tier_of(id)
	var p := UiKit.panel("card_hot", [14, 10])
	var h := UiKit.row(14)
	p.add_child(h)
	h.add_child(TrackBoard._mid(UiKit.icon(str(se["icon"]), 64)))
	var v := UiKit.col(5)
	h.add_child(TrackBoard._grow(v))
	var head := UiKit.flow(6)
	v.add_child(head)
	head.add_child(UiKit.label(str(se["name"]), UiKit.F_BIG, Color("#8a3a1c")))
	head.add_child(UiKit.tag(MotorLeague.CLASSES[t], TIERC[t]))
	for k in range(3):
		var n: int = int(MotorLeague.state(id)["titles"][k])
		if n > 0: head.add_child(UiKit.tag(Loc.f("%s kupası ×%d", [MotorLeague.CLASSES[k], n]), "gold"))
	v.add_child(UiKit.body(str(se["desc"]), UiKit.INK))
	var chips := UiKit.flow(4)
	v.add_child(chips)
	chips.add_child(UiKit.chip(Loc.f("Ayak ödülleri: %d / %d / %d TL", MotorLeague.prizes(id))))
	chips.add_child(UiKit.chip(Loc.f("Sezon birincisine: %d TL", [MotorLeague.title_prize(id)])))
	if t < 2: chips.add_child(UiKit.chip(Loc.f("İlk %d sürücü %s yarışlarına çıkar", [MotorLeague.PROMOTE, MotorLeague.CLASSES[t + 1]])))
	return p

## Sezonun ayakları: bitenler, sıradaki ve kalanlar.
static func calendar(id: String) -> Control:
	var v := UiKit.col(4)
	var st := MotorLeague.state(id)
	for i in range(int(MotorLeague.SERIES[id]["rounds"])):
		var done: bool = i < int(st["round"])
		var next: bool = i == int(st["round"])
		var p := UiKit.panel("card_hot" if next else ("card_done" if done else "card_off"), [10, 6])
		v.add_child(p)
		var h := UiKit.row(10)
		p.add_child(h)
		h.add_child(TrackBoard._mid(UiKit.icon("check" if done else str(MotorLeague.SERIES[id]["icon"]), 32)))
		var t := UiKit.col(2)
		h.add_child(TrackBoard._grow(t))
		t.add_child(UiKit.label(Loc.f("Ayak %d", [i + 1]), UiKit.F, UiKit.INK if next or done else UiKit.SOFT))
		var line: String = "Sekiz sürücü, üç düello"
		if not MotorLeague.is_duel(id):
			var r: Array = MotorLeague.round_route(id, i)
			line = Loc.f("%s (Ters), %d tur" if r[1] else "%s, %d tur", [Underground.get_route(r[0])["routeName"], r[2]])
		t.add_child(UiKit.fit(UiKit.label(line, UiKit.F, UiKit.SOFT), 290))
		if next: h.add_child(TrackBoard._mid(UiKit.tag("Sırada", "red")))
	return v

## Bir parçanın üç basamaklı kartı.
static func part_card(kind: String, part: String, on_buy: Callable, locked: bool = false) -> Control:
	var q: Dictionary = MotorGarage.parts_of(kind)[part]
	var lv: int = int(MotorLeague.root()[kind][part])
	var full: bool = lv >= 3
	var p := UiKit.panel("card_done" if full else ("card_off" if locked else "card"), [12, 8])
	var h := UiKit.row(12)
	p.add_child(h)
	h.add_child(TrackBoard._mid(UiKit.icon(str(q["icon"]), 48)))
	var v := UiKit.col(4)
	h.add_child(TrackBoard._grow(v))
	var head := UiKit.row(8)
	v.add_child(head)
	head.add_child(UiKit.label(str(q["name"]), UiKit.F, UiKit.INK))
	head.add_child(TrackBoard._mid(pips(lv, 3)))
	v.add_child(UiKit.body(Loc.f("%s %s", [Loc.t("Takılı:") if full else Loc.t("Sıradaki:"), Loc.t(q["steps"][mini(lv, 2)])]) + "\n" + Loc.t(q["note"]), UiKit.SOFT))
	var price: int = MotorGarage.part_price(kind, part)
	var b := UiKit.button("Son seviye" if full else Loc.f("Tak (%d TL)", [price]), "green", on_buy)
	b.disabled = full or locked or int(GameState.s["money"]) < price
	b.custom_minimum_size.x = 176
	h.add_child(TrackBoard._mid(b))
	return p

static func pips(on: int, total: int) -> Control:
	var h := UiKit.row(3)
	for i in range(total):
		var r := ColorRect.new()
		r.custom_minimum_size = Vector2(14, 10)
		r.color = Color("#d3422f") if i < on else Color("#cbb48c")
		h.add_child(r)
	return h

## Aracın büyük resmi ve özellik çubukları.
static func ride_card(v: Dictionary, bars: Array) -> Control:
	var p := UiKit.panel("card", [14, 10])
	var h := UiKit.row(18)
	p.add_child(h)
	h.add_child(TrackBoard._mid(UiKit.picture(Catalog.get_sprite(PixelArt.side_of(str(v["sprite"]))), Vector2(240, 108) if PixelArt.side_of(str(v["sprite"])) != str(v["sprite"]) else Vector2(240, 144))))
	var c := UiKit.col(6)
	h.add_child(TrackBoard._grow(c))
	c.add_child(UiKit.label(str(v["name"]), UiKit.F_BIG, UiKit.INK))
	for q in bars:
		var r := UiKit.row(8)
		c.add_child(r)
		var l := UiKit.label(str(q[0]), UiKit.F, UiKit.SOFT)
		l.custom_minimum_size.x = 120
		r.add_child(l)
		var b := UiKit.bar("orange", 14)
		b.max_value = 1.0
		b.step = 0.01
		b.value = float(q[1])
		r.add_child(TrackBoard._grow(b))
	return p

static func ride_bars(v: Dictionary) -> Array:
	if v.has("pro"): return [["Güç", (float(v["accel"]) - 300.0) / 420.0], ["Son hız", (float(v["maxSpeed"]) - 560.0) / 400.0], ["Tutunma", float(v["hook"])], ["Şanzıman", 0.2 + float(v["box"]) * 0.26]]
	return [["Hızlanma", (float(v["accel"]) - 240.0) / 230.0], ["Son hız", (float(v["maxSpeed"]) - 170.0) / 110.0], ["Yol tutuş", (float(v["handling"]) - 3.8) / 3.0]]

## Ayak ya da sezon sonucu afişi.
static func result_banner(m: Dictionary, reward: Dictionary) -> Control:
	var id: String = m["series"]
	var t: int = int(m["tier"])
	var ic: String = str(MotorLeague.SERIES[id]["icon"])
	var title: String
	var line: String
	match str(m["event"]):
		"season":
			var rank: int = int(m["rank"])
			title = Loc.f("%s ŞAMPİYONU SENSİN!", [MotorLeague.CLASSES[t].to_upper()]) if rank == 1 else Loc.f("SEZONU %d. BİTİRDİN", [rank])
			line = Loc.f("%s kapısı açıldı. Yeni sezonda rakipler daha hızlı.", [MotorLeague.CLASSES[t + 1]]) if bool(m["up"]) else ("Kupan garajının duvarında." if rank == 1 else "Yeni sezonda bir daha dene.")
			if rank == 1: ic = "trophy"
		"duel":
			title = "TUR ATLADIN!"
			line = Loc.f("%s seni bekliyor. Rakibin: %s.", [m["next"], m["foe"]])
		_: return null
	var p := UiKit.panel("card_hot", [14, 10])
	var h := UiKit.row(14)
	p.add_child(h)
	h.add_child(TrackBoard._mid(UiKit.icon(ic, 64)))
	var v := UiKit.col(4)
	h.add_child(TrackBoard._grow(v))
	v.add_child(UiKit.fit(UiKit.label(title, UiKit.F_BIG, Color("#8a3a1c")), 700))
	v.add_child(UiKit.body(line, UiKit.INK))
	if int(reward["money"]) > 0:
		var g := UiKit.tag(Loc.f("Ödül: %d TL", [int(reward["money"])]), "green")
		g.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(g)
	return p
