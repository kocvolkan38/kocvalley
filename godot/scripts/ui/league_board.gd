class_name LeagueBoard
extends RefCounted
## Sokak ligi ekranlarının parçaları: lig basamakları, sezon takvimi, puan tablosu, lig ağası ve sonuç afişi.
## HUD penceresi, telefon ve yarış sonucu aynı parçaları kullanır.

const GOLD := Color("#f5c83a")
const GREEN := Color("#7be07b")

static func car_tex(d: Dictionary) -> Texture2D:
	return PixelArt.paint(PixelArt.side_of(PixelArt.get_vehicle_sprite_name(str(Catalog.CAR_MODEL_MAP[str(d["modelId"])]["category"]), str(d["modelId"]), -1)), str(d["color"]))

static func _expand(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func _cell(text: String, w: float, color: Color, right: bool = true) -> Label:
	var l := UiKit.label(text, UiKit.F, color)
	l.custom_minimum_size.x = w
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if right: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

static func badge(tier: int, px: int = 48) -> TextureRect:
	var r := UiKit.icon("desert" if tier >= StreetLeague.LEAGUES.size() else str(StreetLeague.LEAGUES[tier]["badge"]), px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

## Üç lig ve ötesi: kazanılan, içinde bulunulan, kilitli. En sonda çöldeki mil durur.
static func ladder(st: Dictionary) -> Control:
	var h := UiKit.row(6)
	for i in range(StreetLeague.LEAGUES.size() + 1):
		var desert: bool = i == StreetLeague.LEAGUES.size()
		var here: bool = not desert and i == int(st["tier"])
		var won: bool = i < StreetLeague.cups() if not desert else (DesertMile.wins() > 0 or DesertMile.invited())
		var p := UiKit.panel("card_hot" if here else "card_dark", [8, 6])
		h.add_child(_expand(p))
		var r := UiKit.row(8)
		p.add_child(r)
		var b := badge(i, 32)
		if not here and not won: b.modulate = Color(0.45, 0.45, 0.55)
		r.add_child(b)
		var v := UiKit.col(2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(_expand(v))
		v.add_child(UiKit.label("Sarıkum Mili" if desert else str(StreetLeague.LEAGUES[i]["name"]), UiKit.F, UiKit.INK if here else (UiKit.CREAM if won else UiKit.NIGHT_SOFT)))
		var status: String = ("Şampiyon" if DesertMile.wins() > 0 else ("Davetlisin" if DesertMile.invited() else "Kilitli")) if desert else ("Şampiyon" if here and won else ("Buradasın" if here else ("Kazanıldı" if won else "Kilitli")))
		v.add_child(UiKit.label(status, UiKit.F, UiKit.RED if here else (GREEN if won else Color("#77778c"))))
	return h

## Sezonun yarışları: bitenlerde alınan sıra, sıradaki işaretli.
static func calendar(st: Dictionary) -> Control:
	var v := UiKit.col(4)
	for i in range(st["calendar"].size()):
		var c: Dictionary = st["calendar"][i]
		var done: bool = i < int(st["round"])
		var next: bool = i == int(st["round"]) and not StreetLeague.is_final(st)
		var p := UiKit.panel("card_hot" if next else "card_dark", [8, 3])
		v.add_child(p)
		var h := UiKit.row(8)
		p.add_child(h)
		var col: Color = UiKit.INK if next else (UiKit.CREAM if done else UiKit.NIGHT_SOFT)
		h.add_child(_cell(str(i + 1), 14, col))
		h.add_child(_expand(UiKit.fit(UiKit.label(str(Underground.get_route(str(c["routeId"]))["routeName"]), UiKit.F, col), 200)))
		if done:
			var place: int = int(c["place"])
			h.add_child(_cell("—" if place > 4 else Loc.f("%d.", [place]), 24, GOLD if place == 1 else UiKit.CREAM))
		elif next: h.add_child(UiKit.icon("flag", 16))
	return v

## Puan tablosu. compact: telefon için dar satır.
static func table(rows: Array, compact: bool = false, line: bool = true) -> Control:
	var v := UiKit.col(3)
	if not compact:
		var head := UiKit.row(8)
		v.add_child(head)
		head.add_child(_expand(UiKit.label("Sürücü", UiKit.F, UiKit.NIGHT_SOFT)))
		head.add_child(_cell("Galibiyet", 88, UiKit.NIGHT_SOFT))
		head.add_child(_cell("Puan", 56, UiKit.NIGHT_SOFT))
		head.add_child(_cell("Son", 50, UiKit.NIGHT_SOFT))
	for i in range(rows.size()):
		var d: Dictionary = rows[i]
		var me: bool = bool(d["is_me"])
		var p := UiKit.panel("card_hot" if me else "card_dark", [8, 3])
		v.add_child(p)
		var h := UiKit.row(8)
		p.add_child(h)
		var ink: Color = UiKit.INK if me else UiKit.CREAM
		h.add_child(_cell(str(i + 1), 14, ink if me or i > 0 else GOLD))
		var strip := ColorRect.new()
		strip.color = Color(str(d["neon"])); strip.custom_minimum_size = Vector2(4, 20); strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(strip)
		if not compact:
			var pic := UiKit.car(null, 28)
			if me:
				var mine: Dictionary = GameState.get_active_vehicle()
				if mine.is_empty(): mine = Underground.best_drivable_vehicle()
				if not mine.is_empty(): pic.texture = PixelArt.vehicle_tex(mine, true)
			else:
				pic.texture = car_tex(d)
			h.add_child(pic)
		var nm: Control = _expand(UiKit.fit(UiKit.label(str(d["name"]), UiKit.F, ink), 190))
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(nm)
		if not compact: h.add_child(_cell(str(int(d["wins"])), 40, ink))
		h.add_child(_cell(str(int(d["points"])), 40, ink))
		if not compact:
			var gain: int = int(d["gain"])
			h.add_child(_cell("+%d" % gain if gain > 0 else "-", 50, (UiKit.MONEY if me else GREEN) if gain > 0 else (UiKit.SOFT if me else Color("#77778c"))))
		if line and i == StreetLeague.PROMOTE_PLACES - 1:
			var cut := UiKit.row(6)
			v.add_child(cut)
			for k in range(2):
				var r := ColorRect.new()
				r.color = Color(GOLD, 0.6); r.custom_minimum_size.y = 2; r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				cut.add_child(_expand(r))
				if k == 0: cut.add_child(UiKit.label("Yükselme hattı", UiKit.F, GOLD))
	return v

static func boss_card(st: Dictionary) -> Control:
	var lg := StreetLeague.league_of(st)
	var b: Dictionary = lg["boss"]
	var beaten: bool = bool(st["champion"])
	var p := UiKit.panel("card_dark")
	var v := UiKit.col(4)
	p.add_child(v)
	var h := UiKit.row(8)
	v.add_child(h)
	h.add_child(UiKit.car(car_tex(b), 36))
	var n := UiKit.col(2)
	h.add_child(_expand(n))
	n.add_child(UiKit.label(str(b["name"]), UiKit.F, Color(str(b["neon"])).lightened(0.25)))
	n.add_child(UiKit.fit(UiKit.label(str(Catalog.CAR_MODEL_MAP[str(b["modelId"])]["name"]), UiKit.F, UiKit.NIGHT_SOFT), 200))
	v.add_child(UiKit.body(Loc.f("“%s”", [b["quote"]]), UiKit.CREAM))
	var info: String = "Onu geçtin. Bu ligin şampiyonu sensin." if beaten else ("Seni bekliyor: teke tek, tek yarış." if StreetLeague.is_final(st) else "Sezonu ilk üçte bitirirsen karşına çıkar.")
	v.add_child(UiKit.body(info, GREEN if beaten or StreetLeague.is_final(st) else UiKit.NIGHT_SOFT))
	return p

## Oyuncunun ligdeki durumu, tek cümle.
static func status_line(st: Dictionary) -> String:
	if StreetLeague.is_final(st): return Loc.f("Yükselme hakkın var. Rakibin: %s", [StreetLeague.league_of(st)["boss"]["name"]])
	if int(st["round"]) == 0: return Loc.f("Sezon yeni başlıyor: önünde %d yarış var.", [st["calendar"].size()])
	return Loc.f("%d. sıradasın. Sezonun bitmesine %d yarış var.", [StreetLeague.my_place(st), st["calendar"].size() - int(st["round"])])

## Yarış sonrası afiş; söylenecek bir şey yoksa null.
static func banner(out: Dictionary) -> Control:
	if out.is_empty() or str(out["event"]) == "": return null
	var tier: int = int(out["tier"])
	var lg: Dictionary = StreetLeague.LEAGUES[tier]
	var boss: String = lg["boss"]["name"]
	var place: int = int(out["place"])
	var show_tier: int = tier
	var title: String = ""
	var line: String = ""
	match str(out["event"]):
		"final_open":
			title = "YÜKSELME HAKKI KAZANDIN!"
			line = Loc.f("Sezonu %d. bitirdin. Yarın gece rakibin %s, teke tek.", [place, boss])
		"season_over":
			title = "SEZON BİTTİ"
			line = Loc.f("Sezonu %d. bitirdin. Yarın yeni sezon başlıyor.", [place])
		"title_kept":
			title = "UNVANINI KORUDUN!"
			line = "Sezonu birinci bitirdin. Yarın yeni sezon başlıyor."
		"promoted":
			show_tier = tier + 1
			title = Loc.f("YENİ LİGİN: %s", [StreetLeague.LEAGUES[show_tier]["name"]])
			line = Loc.f("%s geride kaldı. Rakipler daha hızlı, ödüller daha büyük.", [boss])
		"champion":
			title = "VADİ ŞAMPİYONU!"
			line = Loc.f("%s geride kaldı. Vadide geçilecek kimse yok, ama çölde de yarış olduğu söyleniyor.", [boss])
		"final_lost":
			title = "BU GECE OLMADI"
			line = "Yükselme hakkın duruyor. Yarın gece yeniden dene."
	var p := UiKit.panel("card_hot", [14, 10])
	var h := UiKit.row(14)
	p.add_child(h)
	h.add_child(badge(show_tier, 64))
	var v := UiKit.col(4)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_expand(v))
	v.add_child(UiKit.fit(UiKit.label(title, UiKit.F_BIG, Color("#8a3a1c")), 700))
	v.add_child(UiKit.body(line, UiKit.INK))
	if int(out["money"]) > 0:
		var t := UiKit.tag(Loc.f("Sezon ödülü: %d TL", [int(out["money"])]), "green")
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(t)
	return p
