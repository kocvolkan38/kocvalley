class_name TrackBoard
extends RefCounted
## Pist günü ekranlarının parçaları: kupa kartları, etap listesi, puan tablosu, günün podyumu.

const GREEN := Color("#3f7a3a")
const MEDALS: Array[Color] = [Color("#c98a12"), Color("#6f7a8a"), Color("#a5582a")]

static func _grow(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

static func _num(text: String, w: float, color: Color) -> Label:
	var l := UiKit.label(text, UiKit.F, color)
	l.custom_minimum_size.x = w
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

static func _mid(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c

static func place_text(p: int) -> String: return Loc.f("%d.", [p])

## Takvim satırı: bugün mü, kaç gün var?
static func date_line() -> String:
	if TrackDay.is_race_day():
		if TrackDay.now() < TrackDay.OPEN_MINUTE: return "Bugün pist günü! Kayıt 09:00'da açılıyor."
		if TrackDay.now() < TrackDay.CLOSE_MINUTE: return "Bugün pist günü! Kayıt 16:00'ya kadar açık."
		return Loc.f("Bugünün kaydı kapandı. Sıradaki pist günü %d gün sonra.", [TrackDay.EVERY])
	var n: int = TrackDay.days_left()
	return "Sıradaki pist günü yarın." if n == 1 else Loc.f("Sıradaki pist günü %d gün sonra.", [n])

## Bir kupanın kartı: program, ödüller ve kayıt düğmesi.
static func cup_card(tier: int, on_register: Callable) -> Control:
	var cup: Dictionary = TrackDay.CUPS[tier]
	var open: bool = TrackDay.is_open_tier(tier)
	var won: int = TrackDay.wins(tier)
	var p := UiKit.panel("card_hot" if open and won == 0 else ("card" if open else "card_off"), [12, 10])
	var h := UiKit.row(12)
	p.add_child(h)
	var badge := UiKit.icon(str(cup["badge"]) if open else "lock", 64 if open else 48)
	if not open: badge.custom_minimum_size.x = 64
	h.add_child(_mid(badge))
	var v := UiKit.col(5)
	h.add_child(_grow(v))
	var head := UiKit.flow(6)
	v.add_child(head)
	head.add_child(UiKit.label(str(cup["name"]), UiKit.F_BIG, UiKit.INK))
	if won > 0: head.add_child(UiKit.tag(Loc.f("%d kez kazandın", [won]), "green"))
	v.add_child(UiKit.body(str(cup["desc"]), UiKit.SOFT))
	var steps := UiKit.flow(4)
	v.add_child(steps)
	for ev in cup["events"]: steps.add_child(UiKit.chip(TrackDay.event_name(ev)))
	var money := UiKit.flow(4)
	v.add_child(money)
	money.add_child(UiKit.chip(Loc.f("Ödüller: %d / %d / %d TL", Economy.earn_all(cup["prizes"]))))
	if won == 0: money.add_child(UiKit.chip(Loc.f("İlk zafer: +%d TL", [Economy.earn(cup["first_bonus"])])))
	var why: String = TrackDay.register_problem(tier)
	var b := UiKit.button(Loc.f("Kayıt ol (%d TL)", [Economy.cost(cup["entry"])]), "green", on_register)
	b.disabled = why != ""
	var side := UiKit.col(4)
	side.custom_minimum_size.x = 190
	h.add_child(_mid(side))
	side.add_child(b)
	if why != "" and (TrackDay.is_race_day() or not open):
		var l := UiKit.body(why, UiKit.RED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(l)
	return p

## Günün etapları: bitenlerde alınan sıra, sıradaki işaretli.
static func program(d: Dictionary) -> Control:
	var v := UiKit.col(4)
	var evs: Array = TrackDay.events_of(d)
	for i in range(evs.size()):
		var ev: Dictionary = evs[i]
		var done: bool = i < int(d["step"])
		var next: bool = i == int(d["step"])
		var p := UiKit.panel("card_hot" if next else ("card_done" if done else "card_off"), [10, 6])
		v.add_child(p)
		var h := UiKit.row(10)
		p.add_child(h)
		h.add_child(_mid(UiKit.icon(TrackDay.mode_icon(ev["mode"]), 32)))
		var t := UiKit.col(2)
		h.add_child(_grow(t))
		var ink: Color = UiKit.INK if next or done else UiKit.SOFT
		t.add_child(UiKit.fit(UiKit.label(TrackDay.event_name(ev), UiKit.F, ink), 250))
		t.add_child(UiKit.fit(UiKit.label(TrackDay.route_line(ev), UiKit.F, UiKit.SOFT), 250))
		if done:
			var pl: int = d["places"][i].find(TrackDay.ME) + 1
			h.add_child(_mid(UiKit.tag(Loc.f("%d. oldun", [pl]), "gold" if pl == 1 else ("green" if pl <= 3 else "gray"))))
		elif next:
			if ev.has("pit"): h.add_child(_mid(UiKit.icon("tire", 32)))
			h.add_child(_mid(UiKit.tag("Sırada", "red")))
		elif bool(ev.get("final", false)): h.add_child(_mid(UiKit.tag("Puan ×2", "blue")))
	return v

## Puan tablosu; sütunlarda her etabın sırası.
static func table(rows: Array, stages: int) -> Control:
	var v := UiKit.col(3)
	var head := UiKit.row(8)
	v.add_child(head)
	head.add_child(_grow(UiKit.label("Sürücü", UiKit.F, UiKit.SOFT)))
	for i in range(stages): head.add_child(_num(str(i + 1), 26, UiKit.SOFT))
	head.add_child(_num(Loc.t("Puan"), 58, UiKit.SOFT))
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var p := UiKit.panel("card_hot" if r["is_me"] else "card", [8, 4])
		v.add_child(p)
		var h := UiKit.row(8)
		p.add_child(h)
		h.add_child(_num(str(i + 1), 14, MEDALS[i] if i < 3 else UiKit.INK))
		h.add_child(_mid(number_plate(int(r["number"]), Color(str(r["neon"])))))
		h.add_child(_grow(UiKit.fit(UiKit.label(str(r["name"]), UiKit.F, UiKit.INK), 190)))
		for k in range(stages):
			var pl: int = int(r["places"][k]) if k < r["places"].size() else 0
			h.add_child(_num(str(pl) if pl > 0 else "-", 26, MEDALS[0] if pl == 1 else UiKit.SOFT))
		h.add_child(_num(str(int(r["points"])), 50, UiKit.MONEY if r["is_me"] else UiKit.INK))
	return v

static func number_plate(n: int, team: Color) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fbf7ea"); sb.border_color = team.darkened(0.25); sb.set_border_width_all(2)
	sb.content_margin_left = 3; sb.content_margin_right = 3; sb.content_margin_top = 0; sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	var l := UiKit.label(str(n), UiKit.F, Color("#17181d"))
	l.custom_minimum_size.x = 26
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

## Gün bitti afişi: madalya, sıra ve kazanılanlar.
static func banner(tr: Dictionary, reward: Dictionary) -> Control:
	var tier: int = int(tr["tier"])
	var cup: Dictionary = TrackDay.CUPS[tier]
	var rank: int = int(tr["rank"])
	var title: String = "GÜNÜN GALİBİ SENSİN!" if rank == 1 else (Loc.f("GÜNÜ %d. BİTİRDİN", [rank]))
	var line: String = "Kürsüye çıktın. Zirve için bir sonraki pist gününü bekle." if rank <= 3 else "Kürsü bu kez uzak kaldı. Bir sonraki pist gününde yeniden dene."
	if rank == 1:
		if not bool(tr["unlocked"]): line = "Unvanını korudun, tribün adını bağırıyor."
		elif tier + 1 < TrackDay.CUPS.size(): line = Loc.f("Yeni kupa açıldı: %s. Kupan garajının duvarında.", [TrackDay.CUPS[tier + 1]["name"]])
		else: line = "Artık sen Pist Kralı'sın. Kupan garajının duvarında."
	var p := UiKit.panel("card_hot", [14, 10])
	var h := UiKit.row(14)
	p.add_child(h)
	h.add_child(_mid(UiKit.icon(str(cup["badge"]) if rank == 1 else "flag", 64)))
	var v := UiKit.col(4)
	h.add_child(_grow(v))
	v.add_child(UiKit.fit(UiKit.label(title, UiKit.F_BIG, Color("#8a3a1c")), 700))
	v.add_child(UiKit.body(line, UiKit.INK))
	if int(reward["money"]) > 0:
		var t := UiKit.tag(Loc.f("Günün ödülü: %d TL", [int(reward["money"])]), "green")
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(t)
	return p
