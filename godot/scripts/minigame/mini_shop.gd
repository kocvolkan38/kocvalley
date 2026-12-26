class_name MiniShop
extends RefCounted
## İşletme mesaileri: tost, sipariş, para üstü, yıkama, devre, folyo ve pazarlık.
## Puan kasaya giren parayı ve dükkanın itibarını belirler.

const FACES := ["memo_satici", "bakkal_ahmet", "hasan_usta", "ayse_abla", "nuri_amca", "cemil_usta", "lehimci_zeynep", "simsek_usta"]

## Müşterisi olan oyunların ortak yanı: sıradaki yüz ve ruh hali
class Served extends MiniScene:
	var faces: Array = []; var at := 0; var mood := "calm"; var hop := 0.0
	func _queue(n: int) -> void:
		var pool := FACES.duplicate()
		while faces.size() < n: var i := rng.randi() % pool.size(); faces.append(pool[i]); pool.remove_at(i)
	func _next() -> void: at += 1; hop = 1.0; mood = "calm"
	func _face(x: float, y: float) -> void:
		var t: Texture2D = PersonArt.portrait_mood(PersonArt.LOOKS[faces[mini(at, faces.size() - 1)]], mood)
		var w: float = t.get_width(); var h: float = t.get_height()
		frame(x - 6, y - 6, w + 12, h + 12, OUT, Color("#7a4a2b")); rect(x - 5, y - 5, w + 10, 1, Color("#b9784a")); rect(x - 2, y - 2, w + 4, h + 4, Color("#f2b83a")); rect(x - 1, y - 1, w + 2, h + 2, OUT)
		for q in [Vector2(x - 6, y - 6), Vector2(x + w + 2, y - 6), Vector2(x - 6, y + h + 2), Vector2(x + w + 2, y + h + 2)]: rect(q.x, q.y, 4, 4, OUT); rect(q.x + 1, q.y + 1, 2, 2, Color("#f2b83a"))
		ci.draw_texture(t, Vector2(x, y))
	func _count(n: int) -> void: for i in range(n): rect(300 - 12 * (n - i), 4, 9, 6, OUT); rect(301 - 12 * (n - i), 5, 7, 4, GREEN if i < at else Color("#6a5a4c"))

## Tost: dört göz ayrı hızda pişer. Kızarınca al, yanmadan yenisini koy.
class Toast extends MiniScene:
	const N := 8
	const LO := 0.62
	const HI := 0.84
	var cook := [0.0, 0.0, 0.0, 0.0]; var rate := [0.2, 0.2, 0.2, 0.2]; var out := 0; var sum := 0.0; var left := N - 4; var flash := [0.0, 0.0, 0.0, 0.0]
	func keys() -> Array: return ["left", "right", "E"]
	func rule() -> String: return "Tost altın rengi olunca dokunup al. Erken alırsan çiğ, geç alırsan yanık olur."
	func start() -> void: for i in range(4): rate[i] = rng.randf_range(0.17, 0.30); cook[i] = rng.randf_range(0.0, 0.16)
	func at(i: int) -> Vector2: return Vector2(66 + i * 56, 82)
	func spots() -> Array: return range(4).map(at)
	func press(p: Vector2) -> void:
		var i := near(p, spots(), 30.0)
		if i < 0 or cook[i] < 0.12: return
		var v: float = cook[i]; var q: float = 1.0 if v >= LO and v <= HI else maxf(0.0, 1.0 - (LO - v if v < LO else v - HI) * 4.0)
		sum += q; out += 1; flash[i] = 0.4
		if q > 0.7: good(at(i))
		else: bad(at(i))
		if left > 0: left -= 1; cook[i] = 0.0; rate[i] = rng.randf_range(0.20, 0.36)
		else: cook[i] = -1.0
		if out >= N: win(sum / N)
	func tick(dt: float) -> void:
		for i in range(4):
			flash[i] = maxf(0.0, flash[i] - dt)
			if cook[i] < 0.0: continue
			cook[i] += rate[i] * dt
			if cook[i] > 0.9 and randf() < dt * 9.0: bits(at(i), Color("#6a6460"), 1, 18.0, -40.0)
			if cook[i] >= 1.25: press(at(i))
	func paint() -> void:
		spr("bg_counter", 0, 0); spr("griddle", 32, 56)
		for i in range(4):
			var p := at(i)
			if cook[i] >= 0.0:
				var v: float = cook[i]
				var c := Color.WHITE.lerp(Color("#e0a04a"), clampf(v / LO, 0.0, 1.0)) if v < HI else Color("#e0a04a").lerp(Color("#3a2c28"), clampf((v - HI) / 0.3, 0.0, 1.0))
				spr_c("bread", p + Vector2(0, -2), 0.0, c)
			rect(p.x - 20, 46, 40, 7, OUT); rect(p.x - 19, 47, 38, 5, Color("#2b2430")); rect(p.x - 19 + 38 * LO, 47, 38 * (HI - LO), 5, Color("#3f8f50"))
			if cook[i] >= 0.0: rect(p.x - 20 + 38.0 * minf(1.0, cook[i]), 45, 3, 9, CREAM)
		for i in range(N): spr_c("it_toast" if i < out else "plate_w", Vector2(38 + i * 32, 130), 0.0, Color.WHITE if i < out else Color(1, 1, 1, 0.55))

## Sipariş: balondaki ürünleri raftan ver. Sabır çubuğu bitmeden yetiştir.
class Order extends Served:
	const CAFE := ["tea", "toast", "ayran", "simit", "cake", "coffee"]
	const KIOSK := ["paper", "water", "gum", "chips", "cell", "soda"]
	const N := 4
	var goods: Array = CAFE; var want: Array = []; var got: Array = []; var patience := 1.0; var sum := 0.0; var slips := 0
	func _init(kiosk: bool = false) -> void: goods = KIOSK if kiosk else CAFE
	func keys() -> Array: return ["left", "right", "E"]
	func rule() -> String: return "Müşterinin istediklerini raftan ver. Sabrı bitmeden yetiştir, yanlış ürün verme."
	func start() -> void: _queue(N); _ask()
	func _ask() -> void:
		want = []; got = []; patience = 1.0; slips = 0
		for i in range(2 + mini(2, at)): want.append(goods[rng.randi() % goods.size()])
	func at_i(i: int) -> Vector2: return Vector2(35 + i * 46, 126)
	func spots() -> Array: return range(6).map(at_i)
	func press(p: Vector2) -> void:
		var i := near(p, spots(), 24.0)
		if i < 0: return
		var k := _open_slot(goods[i])
		if k < 0: slips += 1; patience -= 0.12; mood = "stern"; bad(at_i(i)); return
		got.append(k); good(_wish(k))
		if got.size() == want.size(): _serve(maxf(0.0, minf(1.0, 0.45 + patience) - slips * 0.2))
	func _open_slot(g: String) -> int:
		for k in range(want.size()): if want[k] == g and not got.has(k): return k
		return -1
	func _serve(q: float) -> void:
		sum += q
		if at + 1 >= N: at += 1; win(sum / N)
		else: _next(); _ask()
	func tick(dt: float) -> void:
		hop = maxf(0.0, hop - dt * 4.0); patience -= dt * (0.085 + at * 0.012)
		if patience < 0.4 and mood == "calm": mood = "stern"
		if patience <= 0.0: bad(Vector2(60, 50)); _serve(0.0)
	func _wish(k: int) -> Vector2: return Vector2(138 + k * 34, 40)
	func paint() -> void:
		spr("bg_counter", 0, 0); _face(20 - hop * 40.0, 22)
		var w := want.size() * 34 + 10; frame(114, 18, w, 44, OUT, CREAM); rect(115, 57, w - 2, 4, Color("#d8c49a")); for k in range(4): rect(113 - k, 36 + k, 3, 8 - k * 2, CREAM)
		for k in range(want.size()): spr_c("it_" + want[k], _wish(k), 0.0, Color(1, 1, 1, 0.35) if got.has(k) else Color.WHITE); if got.has(k): line(_wish(k) + Vector2(-6, 0), _wish(k) + Vector2(-1, 6), GREEN, 3); line(_wish(k) + Vector2(-1, 6), _wish(k) + Vector2(8, -6), GREEN, 3)
		frame(114, 68, 150, 8, OUT, Color("#2b2430")); rect(115, 69, 148 * clampf(patience, 0.0, 1.0), 6, GREEN if patience > 0.5 else (GOLD if patience > 0.25 else RED))
		for i in range(6): var q := at_i(i); frame(q.x - 20, q.y - 18, 40, 36, OUT, Color("#e9d8b0")); rect(q.x - 19, q.y + 13, 38, 4, Color("#c4a878")); spr_c("it_" + goods[i], q - Vector2(0, 2))
		_count(N)

## Para üstü: tutarı kasadan denkleştir, zile bas.
class Change extends Served:
	const COINS := [1, 5, 10, 20]
	const N := 4
	const TINT := [Color.WHITE, Color("#c8a88a"), Color("#e89a9a"), Color("#a8d89a")]
	var price := 0; var paid := 0; var sum_now := 0; var total := 0.0; var clock := 0.0; var slips := 0
	func keys() -> Array: return ["left", "right", "up", "down", "E"]
	func rule() -> String: return "Para üstünü çekmeceden seç, tutar denk olunca zile bas. Fazla koyarsan tabağa dokun, sıfırlansın."
	func start() -> void: _queue(N); _ask()
	func _ask() -> void:
		paid = [20, 50, 50, 100][at]; price = rng.randi_range(paid / 4, paid - 3); sum_now = 0; clock = 0.0; slips = 0
	func coin(i: int) -> Vector2: return Vector2(75 + i * 48, 128)
	func spots() -> Array: return range(4).map(coin) + [Vector2(272, 126), Vector2(200, 84)]
	func press(p: Vector2) -> void:
		var i := near(p, spots(), 26.0)
		if i < 0: return
		if i < 4: sum_now += COINS[i]; RetroAudio.click(); bits(Vector2(200, 82), GOLD, 3, 30.0); mood = "calm"
		elif i == 5: sum_now = 0; RetroAudio.click()
		elif sum_now == paid - price: good(Vector2(200, 84)); total += maxf(0.35, 1.0 - slips * 0.3 - maxf(0.0, clock - 6.0) * 0.06); _done_one()
		else: slips += 1; mood = "stern"; bad(Vector2(200, 84)); if slips >= 3: _done_one()
	func _done_one() -> void:
		if at + 1 >= N: at += 1; win(total / N)
		else: _next(); _ask()
	func tick(dt: float) -> void: clock += dt; hop = maxf(0.0, hop - dt * 4.0)
	func paint() -> void:
		spr("bg_counter", 0, 0); _face(20 - hop * 40.0, 22)
		frame(112, 12, 160, 46, OUT, Color("#26352c")); rect(113, 13, 158, 2, Color("#3c5446"))
		txt(Vector2(120, 27), Loc.f("Fiyat: %d TL", [price]), CREAM, HORIZONTAL_ALIGNMENT_LEFT, 150); txt(Vector2(120, 39), Loc.f("Verdi: %d TL", [paid]), CREAM, HORIZONTAL_ALIGNMENT_LEFT, 150); txt(Vector2(120, 52), Loc.t("Üstü kaç lira?"), GOLD, HORIZONTAL_ALIGNMENT_LEFT, 150)
		frame(158, 68, 84, 28, OUT, Color("#f6f0e2")); rect(159, 92, 82, 3, Color("#c9c4b8"))
		txt(Vector2(200, 87), Loc.f("%d TL", [sum_now]), GREEN.darkened(0.45) if sum_now <= paid - price else RED.darkened(0.2), HORIZONTAL_ALIGNMENT_CENTER, 80, 24)
		spr("drawer", 47, 110)
		for i in range(4):
			if i == 0: spr_c("coin", coin(i))
			else: spr_c("note", coin(i), 0.0, TINT[i])
			txt(coin(i) + Vector2(0, 4), str(COINS[i]), OUT, HORIZONTAL_ALIGNMENT_CENTER, 40)
		spr_c("bell", Vector2(272, 126)); _count(N)

## Yıkama: süngerle çamuru köpürt, sonra tazyikli suyla durula.
class Wash extends MiniWorkshop.Cover:
	var rinse := false; var hue := Color.WHITE
	const AT := Vector2(32, 38)
	func rule() -> String: return "Süngerle bütün çamuru köpürt, sonra suyla köpüğü durula."
	func start() -> void:
		free_cursor = true; rad = 13.0; cursor = Vector2(150, 60); hue = [Color("#9ac4f0"), Color("#f0b0a0"), Color("#b8e0a8"), Color("#f0dc9a")][rng.randi() % 4]
		var im := tex("pitcar").get_image(); if im.is_compressed(): im.decompress()
		for n in range(8):
			var q := Vector2(rng.randf_range(20, 216), rng.randf_range(14, 56))
			for y in range(-16, 17, 6): for x in range(-24, 25, 6):
				var p := Vector2i(int((q.x + x) / 6) * 6, int((q.y + y) / 6) * 6)
				if Vector2(x / 24.0, y / 16.0).length() > rng.randf_range(0.7, 1.1) or not Rect2i(0, 0, 232, 60).has_point(p) or im.get_pixel(p.x + 3, p.y + 3).a < 0.5: continue
				cells[Vector2i(AT) + p] = 0.0
		total = maxi(1, cells.size())
	func _touch(p: Vector2) -> void:
		var b := left_ratio(); super(p)
		if left_ratio() < b: bits(p, Color("#dff4fa"), 2 if rinse else 1, 60.0 if rinse else 24.0, 120.0 if rinse else 20.0); if randf() < 0.15: RetroAudio.click()
	func tick(_dt: float) -> void:
		if left_ratio() > 0.015: return
		if rinse: win(1.0 - maxf(0.0, time - 12.0) * 0.05); return
		rinse = true; rad = 20.0; last = Vector2(-1, -1); good(Vector2(150, 60))
		for c in cells: cells[c] = 0.0
	func paint() -> void:
		spr("bg_wash", 0, 0); rect(44, 112, 212, 4, Color(0, 0, 0, 0.3)); spr("pitcar", AT.x, AT.y, hue)
		for x in [50, 188]: spr_c("pitwheel", AT + Vector2(x, 62))
		for c in cells:
			var h := absi(c.x * 7 + c.y * 13) % 3
			if not rinse:
				if cells[c] <= 0.0: rect(c.x, c.y, 6, 6, [Color("#6b5236"), Color("#7d6242"), Color("#5a442c")][h])
				else: _foam(c, h)
			elif cells[c] <= 0.0: _foam(c, h)
		if rinse:
			if held or key_mode: line(cursor + Vector2(14, 8), cursor, Color("#c8ecf8"), 4); disc(cursor, 5, Color("#eafaff"))
			spr("lance", cursor.x + 8, cursor.y + 2)
		else: spr_c("sponge", cursor)
	func _foam(c: Vector2i, h: int) -> void: rect(c.x, c.y, 6, 6, Color("#e6f4fa")); rect(c.x + h, c.y + 1, 2, 2, Color("#ffffff")); rect(c.x + 4 - h, c.y + 4, 2, 1, Color("#b8d4e4"))

## Devre: parçaları döndür, aküden lambaya kesintisiz yol kur.
class Circuit extends MiniScene:
	const CW := 6
	const CH := 4
	const D := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var ends: Array = []; var turn := 0; var row_in := 0; var row_out := 0; var live: Dictionary = {}; var least := 0
	func keys() -> Array: return ["left", "right", "up", "down", "E"]
	func rule() -> String: return "Parçalara dokunup döndür, aküden lambaya elektrik ulaştır."
	func start() -> void:
		row_in = rng.randi() % CH; var c := Vector2i(0, row_in); var path := [c]
		while c.x < CW - 1 or rng.randf() < 0.3:   # sağa giden, arada inip çıkan bir yol
			var o: Array = [1, 1, 0, 2].filter(func(i): var q: Vector2i = c + D[i]; return q.x < CW and q.y >= 0 and q.y < CH and not path.has(q))
			if o.is_empty(): break
			c += D[o[rng.randi() % o.size()]]; path.append(c)
		row_out = c.y
		for i in range(CW * CH): ends.append([0, 2] if rng.randf() < 0.5 else [0, 1])
		for k in range(path.size()):
			var a: Vector2i = path[k - 1] - path[k] if k > 0 else Vector2i(-1, 0); var b: Vector2i = path[k + 1] - path[k] if k + 1 < path.size() else Vector2i(1, 0)
			ends[_i(path[k])] = [D.find(a), D.find(b)]
		for i in range(ends.size()): var n := rng.randi() % 4; for r in range(n): _spin(i)
		if _flow(): _spin(_i(path[0])); _flow()
	func _i(c: Vector2i) -> int: return c.y * CW + c.x
	func _spin(i: int) -> void: ends[i] = ends[i].map(func(e): return (e + 1) % 4)
	func cell(i: int) -> Vector2: return Vector2(75 + (i % CW) * 30, 30 + (i / CW) * 30)
	func spots() -> Array: return range(CW * CH).map(cell)
	func press(p: Vector2) -> void:
		var i := near(p, spots(), 16.0)
		if i < 0: return
		_spin(i); turn += 1; RetroAudio.click()
		if _flow(): good(Vector2(280, 30 + row_out * 30)); win(1.0 - maxf(0.0, time - 14.0) * 0.022)
	## Akünün ulaştığı parçalar; lambaya vardıysa true
	func _flow() -> bool:
		live.clear(); var c := Vector2i(0, row_in); var from := 3
		while true:
			if c == Vector2i(CW, row_out): return true
			if c.x < 0 or c.y < 0 or c.x >= CW or c.y >= CH or live.has(_i(c)) or not ends[_i(c)].has(from): return false
			live[_i(c)] = true
			var e: Array = ends[_i(c)]; var to: int = e[1] if e[0] == from else e[0]
			c += D[to]; from = (to + 2) % 4
		return false
	func paint() -> void:
		spr("bg_board", 0, 0); var yi := 30 + row_in * 30; var yo := 30 + row_out * 30
		line(Vector2(30, yi), Vector2(60, yi), OUT, 8); line(Vector2(30, yi), Vector2(60, yi), GOLD, 4); line(Vector2(240, yo), Vector2(274, yo), OUT, 8); line(Vector2(240, yo), Vector2(274, yo), GOLD if done else Color("#8a6a4a"), 4)
		spr_c("cell", Vector2(18, yi)); spr_c("lamp_on" if done else "lamp_off", Vector2(280, yo))
		for i in range(CW * CH):
			var p := cell(i); var on: bool = live.has(i); frame(p.x - 14, p.y - 14, 28, 28, OUT, Color("#e2d3ae") if on else Color("#b8ab8c")); rect(p.x - 13, p.y - 13, 26, 1, CREAM)
			for w in [[8, OUT], [4, GOLD if on else Color("#8a5a35")]]:
				for e in ends[i]: line(p, p + Vector2(D[e]) * 10.0, w[1], w[0])
		if live.size() > 0 and randf() < 0.15: bits(cell(live.keys()[randi() % live.size()]), GOLD, 1, 20.0, 0.0)

## Folyo: altta kalan hava kabarcıklarını kenara sür. Hızlı çekersen kabarcık bölünür.
class Foil extends MiniScene:
	var bub: Array = []; var hold := -1; var tone := Color("#7a3fb0"); var splits := 0; var total := 6
	const BOX := Rect2(52, 58, 192, 68)
	func keys() -> Array: return ["left", "right", "up", "down", "E"]
	func rule() -> String: return "Kabarcığı ıspatulayla yavaşça kenara sür. Hızlı çekersen ikiye bölünür."
	func start() -> void:
		free_cursor = true; cursor = Vector2(148, 92); tone = [Color("#7a3fb0"), Color("#2f8f8a"), Color("#c8402f"), Color("#3f78b8")][rng.randi() % 4]
		for i in range(6): bub.append({"p": Vector2(80 + (i % 3) * 66 + rng.randf_range(-14, 14), 78 + (i / 3) * 28 + rng.randf_range(-6, 6)), "r": rng.randf_range(8.0, 11.0)})
	func press(p: Vector2) -> void:
		cursor = p; hold = near(p, bub.map(func(b): return b["p"]), 20.0)
	func release(_p: Vector2) -> void: hold = -1
	func drag(p: Vector2) -> void: cursor = p
	func tick(dt: float) -> void:
		if hold < 0 or hold >= bub.size(): return
		var b: Dictionary = bub[hold]; var d: Vector2 = cursor - b["p"]
		if key_mode and d.length() > 34.0: d = d.limit_length(34.0); cursor = b["p"] + d   # ok tuşu ıspatulayı kaçırmasın
		if d.length() > 40.0 and b["r"] > 5.5:   # koptu: iki küçük kabarcık
			b["r"] *= 0.68; bub.append({"p": (b["p"] - d.normalized().rotated(0.9) * 12.0).clamp(BOX.position + Vector2(8, 8), BOX.end - Vector2(8, 8)), "r": b["r"]}); splits += 1; total += 1; hold = -1; bad(b["p"]); return
		b["p"] += d.limit_length(62.0 * dt)
		if not BOX.has_point(b["p"]):
			good(b["p"]); bub.remove_at(hold); hold = -1
			if bub.is_empty(): win(1.0 - splits * 0.14 - maxf(0.0, time - 15.0) * 0.03)
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("door", 46, 14); rect(BOX.position.x, BOX.position.y, BOX.size.x, BOX.size.y, tone)
		for k in range(4): rect(BOX.position.x + 14 + k * 46, BOX.position.y, 18, BOX.size.y, tone.lightened(0.14))
		rect(BOX.position.x, BOX.position.y, BOX.size.x, 2, tone.lightened(0.45)); rect(BOX.position.x, BOX.end.y - 3, BOX.size.x, 3, tone.darkened(0.3))
		for b in bub: var r := int(b["r"]); disc(b["p"] + Vector2(1, 2), r, tone.darkened(0.35)); disc(b["p"], r, tone.lightened(0.28)); disc(b["p"] - Vector2(r * 0.3, r * 0.35), maxi(1, r / 3), tone.lightened(0.7))
		spr_c("squeegee", cursor + Vector2(0, 10))
		for i in range(total): rect(300 - 12 * (total - i), 4, 9, 6, OUT); rect(301 - 12 * (total - i), 5, 7, 4, GREEN if i < total - bub.size() else Color("#6a5a4c"))

## Pazarlık: her "Dayan" teklifi artırır ama müşterinin sabrı azalır. Yüzünü oku, vaktinde sat.
class Deal extends Served:
	const N := 3
	var offer := 0.0; var top := 1.0; var calm := 1.0; var sum := 0.0; var note := ""; var wait := 0.0; var gone := false; var base := 100; var shown := 0.0
	func rule() -> String: return "Dayandıkça teklif artar, müşterinin sabrı azalır. Yüzü sertleşince sat, yoksa kalkıp gider."
	func keys() -> Array: return ["left", "right", "E"]
	func start() -> void: _queue(N); _ask()
	func _ask() -> void: offer = rng.randf_range(0.42, 0.52); top = 1.0; calm = 1.0; note = ""; gone = false; base = rng.randi_range(90, 240); shown = offer
	func spots() -> Array: return [Vector2(166, 126), Vector2(248, 126)] if note == "" else []
	func press(p: Vector2) -> void:
		if note != "" or wait > 0.0: return
		var i := near(p, spots(), 48.0)
		if i == 0: _hold()
		elif i == 1: _sell()
	func _hold() -> void:
		calm -= rng.randf_range(0.14, 0.30); wait = 0.35; RetroAudio.click()
		if calm <= 0.0: gone = true; mood = "stern"; note = "Müşteri kalktı!"; bad(Vector2(60, 60)); wait = 1.1; return
		offer = minf(1.0, offer + rng.randf_range(0.10, 0.17)); mood = "smile" if calm > 0.72 else ("calm" if calm > 0.45 else ("wow" if calm > 0.26 else "stern"))
	func _sell() -> void: sum += offer; note = "Anlaştık!"; mood = "laugh"; good(Vector2(210, 60)); wait = 0.9
	func tick(dt: float) -> void:
		hop = maxf(0.0, hop - dt * 4.0); shown = move_toward(shown, offer, dt * 0.6)
		if wait <= 0.0: return
		wait -= dt
		if wait <= 0.0 and note != "":
			if at + 1 >= N: at += 1; win(sum / N * 1.12)
			else: _next(); _ask()
	func paint() -> void:
		spr("bg_counter", 0, 0); _face(20 - hop * 40.0 + (hop if not gone else 0.0), 22)
		frame(114, 16, 170, 40, OUT, CREAM); rect(115, 51, 168, 4, Color("#d8c49a")); for k in range(4): rect(113 - k, 32 + k, 3, 8 - k * 2, CREAM)
		txt(Vector2(199, 41), Loc.t(note) if note != "" else Loc.f("%d.000 TL", [int(base * (0.6 + offer * 0.6))]), OUT if note == "" else (RED.darkened(0.25) if gone else GREEN.darkened(0.45)), HORIZONTAL_ALIGNMENT_CENTER, 164, 24)
		frame(114, 66, 170, 14, OUT, Color("#2b2430")); rect(115, 67, 168 * shown, 12, GOLD); for k in range(1, 4): rect(114 + 42 * k, 66, 1, 14, OUT)
		txt(Vector2(116, 94), Loc.t("Teklif"), OUT, HORIZONTAL_ALIGNMENT_LEFT, 100)
		for q in [["btn_hold", 0, "DAYAN"], ["btn_sell", 1, "SAT"]]: var p: Vector2 = [Vector2(166, 126), Vector2(248, 126)][q[1]]; spr_c(q[0], p, 0.0, Color.WHITE if note == "" else Color(0.6, 0.55, 0.52)); txt(p + Vector2(0, 4), Loc.t(q[2]), OUT if q[1] == 0 else CREAM, HORIZONTAL_ALIGNMENT_CENTER, 78)
		_count(N)
