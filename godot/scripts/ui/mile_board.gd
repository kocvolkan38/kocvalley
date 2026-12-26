class_name MileBoard
extends RefCounted
## Sarıkum Mili ekranının parçaları: afiş, hazırlık listesi, eleme tablosu, sonuç afişi.

static func banner() -> Control:
	var p := UiKit.panel("card_hot", [14, 10])
	var h := UiKit.row(14)
	p.add_child(h)
	h.add_child(TrackBoard._mid(UiKit.icon("desert", 64)))
	var v := UiKit.col(5)
	h.add_child(TrackBoard._grow(v))
	var head := UiKit.flow(6)
	v.add_child(head)
	head.add_child(UiKit.label("Sarıkum Mili", UiKit.F_BIG, Color("#8a3a1c")))
	head.add_child(UiKit.tag("Davetlisin" if DesertMile.invited() or DesertMile.running() else "Davetiye yok", "green" if DesertMile.invited() or DesertMile.running() else "red"))
	if DesertMile.wins() > 0: head.add_child(UiKit.tag(Loc.f("Şampiyonluk ×%d", [DesertMile.wins()]), "gold"))
	v.add_child(UiKit.body("Kapatılmış çöl asfaltında 1 mil, ikişer ikişer. Kasabanın en iyi 16 sürücüsü, dört düello, tek şampiyon.", UiKit.INK))
	var chips := UiKit.flow(4)
	v.add_child(chips)
	var z: Array = DesertMile.prizes()
	chips.add_child(UiKit.chip(Loc.f("Şampiyona: %d TL", [z[0]])))
	chips.add_child(UiKit.chip(Loc.f("Finalist: %d TL", [z[1]])))
	chips.add_child(UiKit.chip(Loc.f("Yarı final: %d TL", [z[2]])))
	chips.add_child(UiKit.chip(Loc.f("Çeyrek final: %d TL", [z[3]])))
	return p

static func checklist(v: Dictionary) -> Control:
	var c := UiKit.col(4)
	for q in DesertMile.checklist(v):
		var p := UiKit.panel("card_done" if q[2] else "card", [10, 6])
		c.add_child(p)
		var h := UiKit.row(10)
		p.add_child(h)
		h.add_child(TrackBoard._mid(UiKit.icon("check" if q[2] else "wrench", 32)))
		var t := UiKit.col(2)
		h.add_child(TrackBoard._grow(t))
		t.add_child(UiKit.label(str(q[0]), UiKit.F, UiKit.INK))
		t.add_child(UiKit.fit(UiKit.label(str(q[1]), UiKit.F, UiKit.SOFT), 340))
	return c

## Eleme: kalan eşleşmeler; elenenler altta soluk.
static func bracket(evt: Dictionary) -> Control:
	var c := UiKit.col(4)
	var left: Array = evt["left"]
	if left.size() == 1:
		c.add_child(_pair(left[0], "", true))
	else:
		for k in range(0, left.size(), 2): c.add_child(_pair(left[k], left[k + 1], StreetLeague.ME in [left[k], left[k + 1]]))
	for i in range(evt["out"].size() - 1, -1, -1):
		c.add_child(UiKit.body(Loc.f("%s: elendi %s", [Loc.t(DesertMile.STAGES[i]), ", ".join(evt["out"][i].map(func(w: String) -> String: return Loc.t(DesertMile.driver(w)["name"])))]), UiKit.SOFT))
	return c

static func _pair(a: String, b: String, hot: bool) -> Control:
	var p := UiKit.panel("card_hot" if hot else "card", [8, 4])
	var h := UiKit.row(6)
	p.add_child(h)
	for w in ([a, b] if b != "" else [a]):
		var q := DesertMile.driver(w)
		if w == b: h.add_child(TrackBoard._mid(UiKit.label("vs", UiKit.F, UiKit.RED)))
		var r := UiKit.row(4)
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mine: Dictionary = GameState.get_active_vehicle() if w == StreetLeague.ME else {}
		if not mine.is_empty(): r.add_child(UiKit.car(PixelArt.vehicle_tex(mine, true), 36))
		elif q.has("modelId"): r.add_child(UiKit.car(PixelArt.paint(PixelArt.side_of(PixelArt.get_vehicle_sprite_name(str(Catalog.CAR_MODEL_MAP[q["modelId"]]["category"]), q["modelId"], -1)), str(q["color"])), 36))
		r.add_child(TrackBoard._mid(UiKit.fit(UiKit.label(str(q["name"]), UiKit.F, UiKit.INK), 130)))
		h.add_child(r)
	return p

static func result_banner(m: Dictionary, reward: Dictionary) -> Control:
	var title: String = "TUR ATLADIN!"
	var line: String
	var ic: String = "desert"
	if str(m["event"]) == "duel": line = Loc.f("%s seni bekliyor. Rakibin: %s.", [m["next"], m["foe"]])
	elif int(m["rank"]) == 1:
		title = "SARIKUM ŞAMPİYONU SENSİN!"; ic = "trophy"
		line = "Bütün kamp korna çalıyor. Kupan rafa, adın çölün tarihine geçti."
	else:
		title = ["FİNALİ KAYBETTİN", "YARI FİNALDE KALDIN", "ÇEYREK FİNALDE KALDIN", "İLK TURDA ELENDİN"][int(m["rank"]) - 2]
		line = Loc.f("Bu yılın mili %s adlı sürücünün. Gece Ligi'nden yeni davetiye al, sonraki mile dön.", [m["winner"]])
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
