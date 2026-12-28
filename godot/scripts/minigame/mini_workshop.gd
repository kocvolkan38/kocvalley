class_name MiniWorkshop
extends RefCounted
## Dükkan ve garaj mini oyunları.

## Tork: ibre yeşildeyken bas, beş bijonu çapraz sırayla sık.
class Torque extends MiniScene:
	const O := [0, 2, 4, 1, 3]
	const HUB := Vector2(76, 78)
	const DIAL := Vector2(214, 80)
	var step := 0; var v := 0.0; var dir := 1.0; var zone := 0.5; var z_base := 0.5; var pts := 0.0; var state := [0, 0, 0, 0, 0]; var wait := 0.0
	func _half() -> float: return lerpf(0.095, 0.046, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
	func _wide() -> float: return _half() * 2.1
	func rule() -> String: return "İbre yeşil aralığa girince bas, beş bijonu sırayla sık."
	func start() -> void: z_base = rng.randf_range(0.42, 0.78); zone = z_base
	func pos(i: int) -> Vector2: var a := -PI / 2 + PI / 5 + i * TAU / 5; return HUB + Vector2(cos(a), sin(a)) * 15.0
	func tick(dt: float) -> void:
		if wait > 0.0: wait -= dt; return
		var spd: float = (0.76 + step * 0.12) * lerpf(0.84, 1.38, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
		v += dir * dt * spd
		if v >= 1.0: v = 1.0; dir = -1.0
		elif v <= 0.0: v = 0.0; dir = 1.0
		# Yüksek seviyede yeşil hedef hafifçe salınır (dinamik aralık)
		if diff >= 0.92:
			var amp: float = lerpf(0.03, 0.11, clampf((diff - 0.92) / 0.9, 0.0, 1.0))
			zone = clampf(z_base + sin(time * (1.8 + diff * 0.6)) * amp, 0.22, 0.86)
	func press(_p: Vector2) -> void:
		if wait > 0.0: return
		var d := absf(v - zone); var h := _half(); var w := _wide()
		var q := 1.0 if d < h else (0.55 if d < w else 0.1)
		pts += q; state[O[step]] = 1 if q > 0.2 else 2
		if q > 0.2: good(pos(O[step]))
		else: bad(pos(O[step]))
		step += 1; wait = 0.26; z_base = rng.randf_range(0.32, 0.80); zone = z_base; v = 0.0; dir = 1.0
		if step >= 5: win(pts / 5.0)
	func paint() -> void:
		spr("bg_shop", 0, 0); spr_c("wheel", HUB)
		for i in range(5): spr_c("nut" if state[i] == 0 else ("nut_done" if state[i] == 1 else "nut"), pos(i), 0.0, Color("#ff8a78") if state[i] == 2 else Color.WHITE)
		if step < 5: spr_c("wrench", pos(O[step]), -0.5 + v * 1.5, Color.WHITE, Vector2(7, 7)); ring_at(pos(O[step]), 9)
		spr_c("dial", DIAL)
		var a := func(t: float) -> float: return deg_to_rad(150.0 + t * 240.0)
		var h := _half(); var w := _wide()
		arc(DIAL, 27, a.call(0.0), a.call(1.0), Color("#cbb68e"), 5); arc(DIAL, 27, a.call(maxf(0.0, zone - w)), a.call(minf(1.0, zone + w)), Color("#b9d08a"), 5); arc(DIAL, 27, a.call(maxf(0.0, zone - h)), a.call(minf(1.0, zone + h)), Color("#3f9c4f"), 7)
		line(DIAL, DIAL + Vector2(cos(a.call(v)), sin(a.call(v))) * 31.0, OUT, 4); line(DIAL, DIAL + Vector2(cos(a.call(v)), sin(a.call(v))) * 30.0, RED, 2); disc(DIAL, 4, OUT); disc(DIAL, 2, GOLD)

## Yağ/sıvı doldurma: basılı tut, yeşil aralıkta bırak. Seviye arttıkça aralık daralır ve dinamik kayar.
class Pour extends MiniScene:
	var lv := 0.0; var flow := 0.0; var g0 := 0.6; var g_base := 0.6; var band := 0.14; var idle := 0.0; var col := Color("#d8922a")
	func rule() -> String: return "Basılı tutup doldur, seviye yeşile gelmeden bırak: damlalar biraz daha akar."
	func start() -> void:
		band = lerpf(0.18, 0.085, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
		g_base = rng.randf_range(0.54, 0.76); g0 = g_base
	func tick(dt: float) -> void:
		var u: float = clampf((diff - 0.35) / 1.5, 0.0, 1.0)
		if diff >= 0.95 and idle <= 0.0:
			var amp: float = lerpf(0.025, 0.075, clampf((diff - 0.95) / 0.85, 0.0, 1.0))
			g0 = clampf(g_base + sin(time * (1.3 + u * 0.9)) * amp, 0.42, 0.94 - band)
		flow = move_toward(flow, 1.0 if held else 0.0, dt * (1.6 if held else lerpf(2.0, 1.55, u)))
		lv += flow * flow * dt * lerpf(0.30, 0.44, u)
		if flow > 0.15 and randf() < 0.3: bits(Vector2(132, 56), col, 1, 24.0, 200.0)
		if lv >= 1.0: bad(Vector2(132, 60)); win(0.15); return
		idle = idle + dt if not held and flow <= 0.0 and lv >= g0 - 0.1 else 0.0
		if idle > 0.45:
			var d := absf(lv - (g0 + band * 0.5))
			win(1.0 if d < band * 0.48 else (0.7 if d < band * 0.82 else 0.35))
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("engine", 0, 62)
		if flow > 0.1: var w := maxf(1.0, roundf(flow * 4.0)); rect(133 - w / 2, 40, w, 24, col); rect(133 - w / 2, 40, 1, 24, col.lightened(0.4))
		spr("funnel", 117, 46); spr_c("can", Vector2(160 - flow * 6.0, 28), -flow * 0.75)
		var x := 226.0; spr("glass", x, 20); var h := roundf(103.0 * minf(1.0, lv)); var wob := roundf(sin(time * 9.0) * flow * 1.4)
		rect(x + 3, 24 + 103 - h + wob, 20, h - wob, col); rect(x + 3, 24 + 103 - h + wob, 20, 2, col.lightened(0.45)); rect(x + 5, 26, 2, 98, Color(1, 1, 1, 0.5))
		for g in [g0, g0 + band]: rect(x - 6, 24 + 103 * (1.0 - g), 38, 1, GREEN_L)
		rect(x + 27, 24 + 103 * (1.0 - g0 - band), 4, 103 * band, GREEN)

## Kablo: renk ve biçimi eşleştir. Sürükle ya da sırayla dokun.
class Wires extends MiniScene:
	const C := [Color("#e74c3c"), Color("#4aa3e0"), Color("#f1c40f"), Color("#4fc46a")]
	var order := [0, 1, 2, 3]; var linked: Array = []; var pick := -1; var tip := Vector2.ZERO; var miss := 0
	func rule() -> String: return "Kabloyu akünün ucundan aynı renk ve biçimdeki yuvaya çek."
	func start() -> void:
		while order == [0, 1, 2, 3]:
			for i in range(3, 0, -1): var j := rng.randi() % (i + 1); var t: int = order[i]; order[i] = order[j]; order[j] = t
	func l(i: int) -> Vector2: return Vector2(84, 36 + i * 26)
	func r(i: int) -> Vector2: return Vector2(218, 36 + i * 26)
	func spots() -> Array: return range(4).map(l) + range(4).map(r)
	func press(p: Vector2) -> void:
		var k := near(p, spots(), 20.0)
		if k < 0: return
		if k < 4:
			if not linked.has(k): pick = k; tip = p; RetroAudio.click()
		elif pick >= 0: _join(k - 4)
	func drag(p: Vector2) -> void: tip = p
	func release(p: Vector2) -> void:
		if pick < 0 or p.x < 150: return
		var k := near(p, range(4).map(r), 22.0)
		if k >= 0: _join(k)
	func _join(slot: int) -> void:
		if linked.has(order[slot]): return
		if order[slot] == pick:
			linked.append(pick); good(r(slot)); pick = -1
			if linked.size() == 4: win(1.0 - miss * 0.28 - maxf(0.0, time - 14.0) * 0.03)
		else: miss += 1; pick = -1; bad(r(slot))
	func _mark(p: Vector2, i: int) -> void:
		disc(p, 7, OUT); disc(p, 6, C[i])
		match i:
			0: rect(p.x - 2, p.y - 2, 5, 5, CREAM)
			1: disc(p, 3, CREAM)
			2: for k in range(5): rect(p.x - k, p.y - 2 + k, k * 2 + 1, 1, CREAM)
			3: rect(p.x - 3, p.y - 1, 7, 2, CREAM); rect(p.x - 1, p.y - 3, 2, 7, CREAM)
	func _cable(a: Vector2, b: Vector2, c: Color) -> void:
		var last := a
		for k in range(1, 17): var t := k / 16.0; var q := a.lerp(b, t) + Vector2(0, sin(t * PI) * 12.0); line(last, q, OUT, 6); last = q
		last = a
		for k in range(1, 17): var t := k / 16.0; var q := a.lerp(b, t) + Vector2(0, sin(t * PI) * 12.0); line(last, q, c, 4); last = q
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("battery", 20, 14); spr("fusebox", 214, 14)
		for i in range(4): line(l(i) - Vector2(18, 0), l(i), OUT, 6); line(l(i) - Vector2(18, 0), l(i), C[i], 4)
		for k in linked: _cable(l(k), r(order.find(k)), C[k])
		if pick >= 0: _cable(l(pick), tip if not key_mode else focus_pos(), C[pick])
		for i in range(4): _mark(l(i), i); _mark(r(i), order[i])

## Paslı cıvata: yalnızca parlayan cıvataya vur, sırası gelmeyen sıyırır.
class Bolts extends MiniScene:
	const P := [Vector2(66, 36), Vector2(150, 36), Vector2(234, 36), Vector2(66, 114), Vector2(150, 114), Vector2(234, 114)]
	var hp := [2, 2, 2, 2, 2, 2]; var hot := 0; var miss := 0; var turn := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; var limit := 0.0
	func rule() -> String: return "Parlayan cıvataya vur, sökülene kadar kovala. Yanlış cıvata anahtarı sıyırır."
	func start() -> void: _next()
	func spots() -> Array: return P
	func _limit_max() -> float: return lerpf(2.2, 1.05, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
	func _next() -> void:
		var o: Array = range(6).filter(func(i): return hp[i] > 0 and i != hot)
		if o.is_empty(): o = range(6).filter(func(i): return hp[i] > 0)
		if not o.is_empty(): hot = o[rng.randi() % o.size()]
		limit = _limit_max()
	func tick(dt: float) -> void:
		for i in range(6): turn[i] = move_toward(turn[i], (2 - hp[i]) * 1.2, dt * 9.0)
		limit -= dt
		if limit <= 0.0: _next()
	func press(p: Vector2) -> void:
		var k := near(p, P, 20.0)
		if k < 0 or hp[k] <= 0: return
		if k != hot: miss += 1; bad(P[k]); return
		hp[k] -= 1; good(P[k]); bits(P[k], Color("#a8683c"), 8)
		var par: float = lerpf(13.5, 7.5, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
		if hp.max() <= 0: win(1.0 - miss * 0.2 - maxf(0.0, time - par) * 0.05); return
		_next()
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("rustplate", 44, 17)
		for i in range(6):
			if hp[i] <= 0: spr_c("bolt_out", P[i])
			else: spr_c("bolt_hot" if i == hot else "bolt", P[i], turn[i])
		if not done: arc(P[hot], 15, -PI / 2, -PI / 2 + TAU * clampf(limit / _limit_max(), 0.02, 1.0), GOLD, 2)

## Ateşleme: silindirlerin yanma sırasını izle, aynı sırayla ateşle.
class Spark extends MiniScene:
	var seq: Array = []; var at := 0; var show_i := 0; var show_t := 0.7; var showing := true; var round_n := 0; var miss := 0; var lit := [0.0, 0.0, 0.0, 0.0]
	func rule() -> String: return "Silindirlerin yanma sırasını izle, sonra aynı sırayla ateşle."
	func start() -> void: _roll(4)
	func _roll(n: int) -> void:
		seq = []
		while seq.size() < n: var k := rng.randi() % 4; if seq.is_empty() or seq[-1] != k: seq.append(k)
		showing = true; show_i = 0; show_t = 0.7; at = 0
	func c(i: int) -> Vector2: return Vector2(62 + i * 58, 84)
	func spots() -> Array: return range(4).map(c)
	func tick(dt: float) -> void:
		for i in range(4): lit[i] = maxf(0.0, lit[i] - dt * 2.8)
		if not showing: return
		show_t -= dt
		if show_t <= 0.0:
			if show_i >= seq.size(): showing = false; return
			_fire(seq[show_i]); show_i += 1; show_t = 0.52
	func _fire(i: int) -> void: lit[i] = 1.0; RetroAudio.click(); bits(c(i) - Vector2(0, 26), GOLD, 7)
	func press(p: Vector2) -> void:
		if showing or absf(p.y - 80.0) > 62.0: return
		var k := near(Vector2(p.x, 84), spots(), 30.0)
		if k < 0: return
		if k == seq[at]:
			_fire(k); shake = 1.0; at += 1
			if at >= seq.size():
				round_n += 1
				if round_n >= 2: win(1.0 - miss * 0.3)
				else: RetroAudio.cash(); _roll(5)
		else: miss += 1; bad(c(k)); at = 0; showing = true; show_i = 0; show_t = 0.8
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("block", 26, 28)
		for i in range(4):
			var y := roundf(76.0 + sin(time * 5.0 + i * PI) * 7.0 + lit[i] * 12.0); var x := 41.0 + i * 58
			if lit[i] > 0.0: rect(x, 54, 42, y - 54, Color("#ff9a2e", lit[i])); rect(x + 6, 54, 30, (y - 54) * 0.6, Color("#fff0a0", lit[i]))
			ci.draw_texture_rect_region(tex("piston"), Rect2(x, y, 42, minf(44, 118 - y)), Rect2(0, 0, 42, minf(44, 118 - y)))
			frame(x + 12, 14, 18, 11, OUT, GOLD if lit[i] > 0.1 else Color("#4a4038")); 
		for i in range(seq.size()): disc(Vector2(150 - (seq.size() - 1) * 6 + i * 12, 141), 3, OUT); disc(Vector2(150 - (seq.size() - 1) * 6 + i * 12, 141), 2, GREEN if i < at else (GOLD if showing and i < show_i else Color("#6a5a4c")))

## Balans: jant dönerken işaret üstteki oka gelince ağırlığı çak.
class Balance extends MiniScene:
	var ang := 0.0; var sp := 2.6; var n := 0; var pts := 0.0; var marks := [0.0, 2.2, 4.1]; var hit: Array = []; var wait := 0.0
	const C0 := Vector2(150, 78)
	func rule() -> String: return "Kırmızı işaret tepedeki oka gelince bas, üç ağırlığı çak."
	func start() -> void:
		sp = lerpf(2.1, 3.6, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
		marks = [rng.randf() * 6.0, rng.randf() * 6.0, rng.randf() * 6.0]
	func tick(dt: float) -> void: ang = wrapf(ang + sp * dt, 0.0, TAU); wait = maxf(0.0, wait - dt)
	func press(_p: Vector2) -> void:
		if wait > 0.0: return
		var tol: float = lerpf(0.26, 0.14, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
		var d := absf(angle_difference(ang + marks[n], 0.0)); var q := 1.0 if d < tol else (0.55 if d < tol * 2.0 else 0.0)
		if q <= 0.0: bad(C0 - Vector2(0, 46)); pts -= 0.25; wait = 0.25; return
		pts += q; hit.append([-ang, q]); good(C0 - Vector2(0, 46)); n += 1; sp += lerpf(0.7, 1.15, clampf((diff - 0.35) / 1.5, 0.0, 1.0)); wait = 0.28
		if n >= 3: win(pts / 3.0)
	func paint() -> void:
		spr("bg_shop", 0, 0); rect(144, 78, 12, 60, Color("#5a5f6a")); rect(130, 132, 40, 8, Color("#4a4f5a"))
		spr_c("wheel", C0, ang)
		for h in hit: var a: float = ang + h[0] - PI / 2; var p := C0 + Vector2(cos(a), sin(a)) * 36.0; rect(p.x - 4, p.y - 4, 8, 8, OUT); rect(p.x - 3, p.y - 3, 6, 6, GREEN if h[1] > 0.9 else GOLD)
		if n < 3: var a2: float = ang + marks[n] - PI / 2; var p2 := C0 + Vector2(cos(a2), sin(a2)) * 42.0; disc(p2, 5, OUT); disc(p2, 4, RED)
		for k in range(8): rect(150 - k, 24 - k, k * 2 + 1, 1, GREEN_L)
		for i in range(3): spr("nut_done" if i < n else "nut_off", 252 + i * 14, 96)

## Montaj: parçaları göbekten dışa doğru sırayla tak.
class Assemble extends MiniScene:
	const PARTS := ["disc", "pad", "caliper", "wheel"]
	const HOME := Vector2(84, 76)
	const AT := [Vector2(84, 76), Vector2(112, 76), Vector2(118, 76), Vector2(84, 76)]
	var slot := [0, 1, 2, 3]; var step := 0; var grab := -1; var pos := Vector2.ZERO; var miss := 0
	func rule() -> String: return "Parçaları doğru sırayla göbeğe tak: disk, balata, kaliper, jant."
	func start() -> void:
		for i in range(3, 0, -1): var j := rng.randi() % (i + 1); var t: int = slot[i]; slot[i] = slot[j]; slot[j] = t
	func tray(k: int) -> Vector2: return Vector2(204 + (k % 2) * 56, 42 + (k / 2) * 64)
	func _left() -> Array: return range(4).filter(func(k): return slot[k] >= step)
	func spots() -> Array: return _left().map(tray)
	func press(p: Vector2) -> void:
		var l := _left(); var i := near(p, l.map(tray), 30.0)
		if i < 0: return
		grab = l[i]; pos = p; RetroAudio.click()
		if key_mode: _drop()
	func drag(p: Vector2) -> void: pos = p
	func release(p: Vector2) -> void: if grab >= 0 and (p.distance_to(HOME) < 60.0 or p.distance_to(tray(grab)) < 14.0): _drop()
	else: grab = -1
	func _drop() -> void:
		if slot[grab] == step: good(AT[step]); step += 1; focus = 0
		else: miss += 1; bad(tray(grab))
		grab = -1
		if step >= 4: win(1.0 - miss * 0.3 - maxf(0.0, time - 10.0) * 0.04)
	func paint() -> void:
		spr("bg_shop", 0, 0); for k in range(2): spr("tray", 172 + k * 60, 12)
		spr_c("hub", HOME)
		for i in range(step): spr_c(PARTS[i], AT[i])
		for k in _left():
			var n: String = PARTS[slot[k]]; var p := pos if k == grab else tray(k)
			if n == "wheel" and k != grab: ci.draw_texture_rect(tex(n), Rect2(p - Vector2(27, 27), Vector2(54, 54)), false)
			elif n == "disc" and k != grab: ci.draw_texture_rect(tex(n), Rect2(p - Vector2(25, 25), Vector2(50, 50)), false)
			else: spr_c(n, p)

## Hava alma: antifriz deposunda yükselen kabarcıkları patlat.
class Bubbles extends MiniScene:
	var b: Array = []; var made := 0; var popped := 0; var lost := 0; var gap := 0.2
	const N := 12
	func rule() -> String: return "Kabarcıklar yukarı çıkmadan patlat, sistemde hava kalmasın."
	func spots() -> Array: return b.map(func(q): return q[0])
	func tick(dt: float) -> void:
		gap -= dt
		if gap <= 0.0 and made < N: made += 1; gap = rng.randf_range(0.4, 0.75); b.append([Vector2(rng.randf_range(66, 236), 130), rng.randf_range(24, 40), rng.randf() * 6.0, rng.randi_range(6, 10)])
		for q in b: q[0] += Vector2(sin(time * 3.0 + q[2]) * 12.0, -q[1]) * dt
		var n := b.size(); b = b.filter(func(q): return q[0].y > 36.0)
		if b.size() < n: lost += n - b.size(); RetroAudio.click(); focus = clampi(focus, 0, maxi(0, b.size() - 1))
		if made >= N and b.is_empty(): win(float(popped) / N - 0.02)
	func press(p: Vector2) -> void:
		var i := near(p, spots(), 17.0)
		if i < 0: return
		popped += 1; bits(b[i][0], Color("#c8f4f0"), 10, 60.0, -30.0); RetroAudio.click(); shake = 0.8; b.remove_at(i); focus = 0
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("radiator", 44, 10)
		for q in b: disc(q[0], q[3], Color("#1f6f70")); disc(q[0], q[3] - 1, Color("#a8ece4")); disc(q[0] + Vector2(1, 1), q[3] - 3, Color("#5cc4bc")); rect(q[0].x - q[3] * 0.5, q[0].y - q[3] * 0.5, 3, 3, Color.WHITE)
		txt(Vector2(150, 20), "%d / %d" % [popped, N], OUT)

## Triger: işaretleri yukarı getir. Bir kasnak dönünce sağındaki de döner.
class Belt extends MiniScene:
	const P := [Vector2(76, 58), Vector2(156, 58), Vector2(226, 100)]
	var a := [0, 0, 0]; var vis := [0.0, 0.0, 0.0]; var taps := 0; var best := 1
	func rule() -> String: return "Bütün kırmızı işaretleri yukarı getir. Döndürdüğün kasnak sağındakini de çevirir."
	func start() -> void:
		best = 4
		for k in range(best): var i := rng.randi() % 3; a[i] = (a[i] + 3) % 4; a[(i + 1) % 3] = (a[(i + 1) % 3] + 3) % 4
		if a == [0, 0, 0]: a = [3, 3, 0]
		for i in range(3): vis[i] = a[i] * PI / 2
	func spots() -> Array: return P
	func press(p: Vector2) -> void:
		var i := near(p, P, 34.0)
		if i < 0: return
		taps += 1; RetroAudio.wrench(); shake = 0.8
		for k in [i, (i + 1) % 3]: a[k] = (a[k] + 1) % 4
		if a == [0, 0, 0]: win(1.0 - maxi(0, taps - 7) * 0.07)
	func tick(dt: float) -> void: for i in range(3): vis[i] = rotate_toward(vis[i], a[i] * PI / 2, dt * 12.0)
	func paint() -> void:
		spr("bg_shop", 0, 0); frame(28, 16, 244, 124, OUT, Color("#7d8490")); rect(29, 17, 242, 2, Color("#a9b0bb")); rect(29, 136, 242, 3, Color("#575d68"))
		for q in [[Vector2(76, 27), Vector2(156, 27)], [Vector2(178, 36), Vector2(242, 86)], [Vector2(214, 117), Vector2(68, 88)]]: line(q[0], q[1], OUT, 7); line(q[0], q[1], Color("#3a3840"), 5)
		for i in range(3):
			var n := "pulley_s" if i == 2 else "pulley_l"; var r := 24 if i == 2 else 34
			spr_c(n, P[i], vis[i]); for k in range(5): rect(P[i].x - k, P[i].y - r - 4 - k + 4, k * 2 + 1, 1, GREEN_L if a[i] == 0 else CREAM)

## Amortisör: yayı pompala, tablayı yeşil aralıkta üç saniye tut.
class Spring extends MiniScene:
	var x := 0.1; var v := 0.0; var hold := 0.0; var z := 0.55
	func _tol() -> float: return lerpf(0.17, 0.095, clampf((diff - 0.35) / 1.5, 0.0, 1.0))
	func rule() -> String: return "Art arda basıp yayı sıkıştır, tablayı yeşil aralıkta tut."
	func tick(dt: float) -> void:
		var u: float = clampf((diff - 0.35) / 1.5, 0.0, 1.0)
		z = 0.56 + sin(time * lerpf(0.65, 1.55, u)) * lerpf(0.12, 0.22, u)
		v += (-1.15 - x * 0.6) * dt; x = clampf(x + v * dt, 0.0, 1.0)
		if x <= 0.0 or x >= 1.0: v = 0.0
		if absf(x - z) < _tol(): hold += dt
		else: hold = maxf(0.0, hold - dt * lerpf(0.28, 0.50, u))
		if hold >= 3.0:
			var par: float = lerpf(8.5, 5.2, u)
			win(1.0 if time < par else (0.7 if time < par + 4.5 else 0.4))
	func press(_p: Vector2) -> void: v = maxf(v, 0.0) * 0.4 + 0.52; RetroAudio.click(); shake = 0.6
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("press", 84, 6); var y := roundf(26.0 + x * 52.0)
		rect(138, 18, 12, y - 14, Color("#aeb6c0")); rect(138, 18, 2, y - 14, Color("#e8ecf0")); spr_c("shock", Vector2(144, 104))
		var y0 := y + 10; var n := 7
		for i in range(n): var a := lerpf(y0, 126, float(i) / n); var b := lerpf(y0, 126, (i + 1.0) / n); line(Vector2(124, a + 2), Vector2(164, b), OUT, 6); line(Vector2(124, a + 2), Vector2(164, b), RED, 4); rect(134, lerpf(a, b, 0.25), 8, 1, Color("#ffb0a0"))
		spr("pressplate", 102, y); var g := 26.0 + z * 52.0 + 6.0; var gh := roundf(_tol() * 104.0)
		for sx in [98, 184]: rect(sx, g - gh * 0.5, 6, gh, GREEN if absf(x - z) < _tol() else Color("#3f7a4a")); rect(sx, g - gh * 0.5, 6, 1, GREEN_L)
		vbar(244, 24, 90, hold / 3.0, 0.97, 1.0, GREEN)

## Kaynak: torç kendi ilerler; basılı tutunca ısınır, bırakınca soğur. Seviye arttıkça aralık daralır ve dinamik kayar.
class Weld extends MiniScene:
	var x := 0.0; var heat := 0.2; var bead: Array = []; var lo := 0.42; var hi := 0.74
	func rule() -> String: return "Basılı tutunca ısı artar. Dikiş boyunca ısıyı yeşil aralıkta tut."
	func _update_band() -> void:
		var u: float = clampf((diff - 0.35) / 1.5, 0.0, 1.0)
		var half: float = lerpf(0.20, 0.10, u)
		var mid: float = 0.58 + (sin(time * (1.2 + u * 0.9)) * lerpf(0.0, 0.14, clampf((diff - 0.9) / 0.9, 0.0, 1.0)) if diff >= 0.9 else 0.0)
		lo = clampf(mid - half, 0.22, 0.70); hi = clampf(mid + half, lo + 0.14, 0.90)
	func start() -> void: _update_band()
	func tick(dt: float) -> void:
		_update_band()
		var u: float = clampf((diff - 0.35) / 1.5, 0.0, 1.0)
		heat = clampf(heat + (lerpf(0.68, 0.92, u) if held else -lerpf(0.56, 0.78, u)) * dt, 0.0, 1.0)
		x += dt * lerpf(0.105, 0.145, u)
		while bead.size() < int(x * 60.0): bead.append(0 if heat < lo else (2 if heat > hi else 1))
		if heat > lo and randf() < 0.6: bits(Vector2(62 + x * 178, 84), Color("#ffd27a") if heat < hi else RED, 2, 90.0, 220.0, 1.0)
		if x >= 1.0: win(float(bead.count(1)) / bead.size() + 0.08)
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("pipe", 24, 58)
		for i in range(bead.size()): var q := 62.0 + i * 178.0 / 60.0; var c: Color = [Color("#6a5a58"), Color("#e8c98a"), Color("#2a1c1c")][bead[i]]; rect(q - 1, 81, 4, 7, OUT); rect(q - 1, 82, 3, 5, c); rect(q - 1, 82, 2, 1, c.lightened(0.4))
		var p := Vector2(62 + x * 178, 84)
		if heat > 0.15: disc(p, int(3 + heat * 5), Color("#7fd0ff", 0.5)); disc(p, int(2 + heat * 3), Color("#fff7d0"))
		spr("torch", p.x, p.y); vbar(276, 16, 92, heat, lo, hi, GREEN if heat > lo and heat < hi else (RED if heat >= hi else Color("#6fb4e0")))

## Yazılım: beş çubuğu kesik çizgideki hedef eğriye getir.
class PowerMap extends MiniScene:
	var t := [0, 0, 0, 0, 0]; var v := [3, 3, 3, 3, 3]; var col := 0; var ok := 0.0
	func rule() -> String: return "Çubukları sürükleyip kesik çizgideki güç eğrisine getir."
	func keys() -> Array: return ["left", "right", "up", "down"]
	func start() -> void:
		var h := rng.randi_range(1, 2)
		for i in range(5): h = clampi(h + rng.randi_range(-1, 3), 1, 9); t[i] = h
		if t == v: t[2] = 6
	func cx(i: int) -> float: return 70.0 + i * 40
	func ly(k: int) -> float: return 104.0 - k * 9.0
	func _put(i: int, k: int) -> void: if v[i] != clampi(k, 0, 10): v[i] = clampi(k, 0, 10); RetroAudio.click()
	func press(p: Vector2) -> void:
		for i in range(5): if absf(p.x - cx(i)) < 20.0: col = i
		if not key_mode: drag(p)
	func drag(p: Vector2) -> void: if not key_mode: _put(col, roundi((104.0 - p.y) / 9.0))
	func dir_key(d: Vector2i) -> bool:
		if d.x != 0: col = clampi(col + d.x, 0, 4); RetroAudio.click()
		else: _put(col, v[col] - d.y)
		return true
	func tick(dt: float) -> void:
		ok = ok + dt if v == t and not (held and not key_mode) else 0.0
		if ok > 0.25: win(1.0 - maxf(0.0, time - 9.0) * 0.05)
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("laptop", 32, 3)
		for i in range(5):
			var good_c: bool = v[i] == t[i]; var c := GREEN if good_c else Color("#3fb8d8"); var y := ly(v[i])
			rect(cx(i) - 11, y, 22, 111 - y, c.darkened(0.35)); rect(cx(i) - 10, y, 20, 3, c.lightened(0.3)); rect(cx(i) - 10, y + 4, 20, maxf(0.0, 106 - y), c)
			if key_mode and i == col: frame(cx(i) - 13, 12, 26, 100, GOLD)
		for i in range(4):
			var a := Vector2(cx(i), ly(t[i])); var b := Vector2(cx(i + 1), ly(t[i + 1]))
			for k in range(0, 20, 2): var q := a.lerp(b, k / 20.0); rect(q.x - 1, q.y - 1, 3, 3, Color("#ff79c6"))
		for i in range(5): frame(cx(i) - 3, ly(t[i]) - 3, 7, 7, OUT, Color("#ff79c6"))

## Dişli: doğru boyları millere tak, motorun dönüşü çıkışa ulaşsın.
class Gears extends MiniScene:
	const R := [10, 15, 20]
	var want := [1, 2, 0]; var shaft: Array = []; var tray: Array = []; var put := [-1, -1, -1]; var grab := -1; var pos := Vector2.ZERO; var miss := 0; var spin := 0.0
	func rule() -> String: return "Dişlileri millere yerleştir. Doğru boylar birbirine değer ve çark döner."
	func start() -> void:
		want = [rng.randi() % 3, rng.randi() % 3, rng.randi() % 3]
		if want[0] == want[1] and want[1] == want[2]: want[1] = (want[1] + 1) % 3
		var x := 38.0 + 15.0; var y := 78.0; var last := 15
		shaft = []
		for i in range(3): var d: float = last + R[want[i]]; var dy: float = (-1.0 if i % 2 == 0 else 1.0) * minf(14.0, d * 0.4); x += sqrt(d * d - dy * dy); y += dy; shaft.append(Vector2(x, y)); last = R[want[i]]
		tray = want.duplicate(); tray.append(rng.randi() % 3)
		for i in range(3, 0, -1): var j := rng.randi() % (i + 1); var t: int = tray[i]; tray[i] = tray[j]; tray[j] = t
	func tp(k: int) -> Vector2: return Vector2(256, 24 + k * 34)
	func _free() -> Array: return range(4).filter(func(k): return not put.has(k))
	func spots() -> Array: return (_free().map(tp) if grab < 0 else range(3).filter(func(i): return put[i] < 0).map(func(i): return shaft[i]))
	func press(p: Vector2) -> void:
		if grab >= 0: _drop(p); return
		var f := _free(); var i := near(p, f.map(tp), 24.0)
		if i >= 0: grab = f[i]; pos = p; focus = 0; RetroAudio.click(); return
		var s := near(p, shaft, 18.0)
		if s >= 0 and put[s] >= 0: grab = put[s]; put[s] = -1; pos = p
	func drag(p: Vector2) -> void: pos = p
	func release(p: Vector2) -> void: if grab >= 0 and not key_mode and p.distance_to(tp(grab)) > 16.0: _drop(p)
	func _drop(p: Vector2) -> void:
		var s := near(p, shaft, 24.0)
		if s >= 0 and put[s] < 0:
			if tray[grab] == want[s]:
				put[s] = grab; good(shaft[s])
				if not put.has(-1): win(1.0 - miss * 0.25 - maxf(0.0, time - 14.0) * 0.03)
			else: miss += 1; bad(shaft[s])
		grab = -1; focus = 0
	func tick(dt: float) -> void: spin += dt * 2.0
	func update(dt: float) -> void: super(dt); if done: spin += dt * 4.0
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("gearcase", 20, 8); spr("tray", 223, 12)
		var a := spin; spr_c("gear_15", Vector2(53, 78), a); var pr := 15.0; var chain := true
		for i in range(3):
			spr_c("shaft", shaft[i])
			if put[i] >= 0: a = -a * pr / R[want[i]] if chain else 0.0; pr = R[want[i]]; spr_c("gear_%d" % R[want[i]], shaft[i], a)
			else: chain = false; arc(shaft[i], R[want[i]] + 3, 0, TAU, Color("#7a7484"), 1)
		for k in _free(): if k != grab: spr_c("gear_%d" % R[tray[k]], tp(k))
		if grab >= 0: spr_c("gear_%d" % R[tray[grab]], pos if not key_mode else focus_pos())

## Kaplama temeli: imleç gezdikçe hücreler dolar (boya) ya da silinir (bez).
class Cover extends MiniScene:
	var cells: Dictionary = {}; var total := 1; var last := Vector2(-1, -1); var tool_n := "rag"; var rad := 13.0
	func keys() -> Array: return ["left", "right", "up", "down"]
	func left_ratio() -> float: return float(cells.values().filter(func(v): return v <= 0.0).size()) / total
	func press(p: Vector2) -> void: cursor = p; last = p; _touch(p)
	func drag(p: Vector2) -> void:
		cursor = p
		if not held and not key_mode: return
		var n := maxi(1, int(last.distance_to(p) / 5.0)) if last.x >= 0.0 else 1
		for i in range(1, n + 1): _touch(last.lerp(p, float(i) / n) if last.x >= 0.0 else p)
		last = p
	func release(_p: Vector2) -> void: last = Vector2(-1, -1)
	func _touch(p: Vector2) -> void: for c in cells: if (Vector2(c) + Vector2(3, 3)).distance_to(p) < rad and cells[c] <= 0.0: cells[c] = 1.0

## Boya: tabancayı gezdir, kapıyı eşit kapla. Aynı yerde bekleme, akar.
class Spray extends Cover:
	var paint_c := Color("#c8402f"); var runs := 0; var cans := 0.0
	const AT := Vector2(46, 14)
	func rule() -> String: return "Basılı tutup tabancayı gezdir, kapıyı kapla. Aynı yerde beklersen boya akar."
	func start() -> void:
		free_cursor = true; rad = 15.0; paint_c = [Color("#c8402f"), Color("#3f78b8"), Color("#4f9c50"), Color("#8a4fa0"), Color("#e0a32e")][rng.randi() % 5]; cursor = Vector2(100, 70)
		var im := tex("door").get_image()
		for y in range(0, 124, 6): for x in range(0, 208, 6):
			var c := im.get_pixel(mini(x + 3, 207), mini(y + 3, 123)); if c.a > 0.5 and absf(c.r - c.b) < 0.12 and c.r > 0.5: cells[Vector2i(x + int(AT.x), y + int(AT.y))] = 0.0
		total = cells.size()
	func tick(dt: float) -> void:
		if not held: return
		bits(cursor, paint_c, 1, 60.0, 40.0, 1.0)
		for c in cells:
			if (Vector2(c) + Vector2(3, 3)).distance_to(cursor) < rad:
				cells[c] += dt * 3.2
				if cells[c] > 5.5 and cells[c] < 90.0: cells[c] = 99.0; runs += 1; if runs % 8 == 1: RetroAudio.crash()
		if left_ratio() < 0.03: win(1.0 - runs * 0.02 - maxf(0.0, time - 14.0) * 0.03)
	func paint() -> void:
		spr("bg_shop", 0, 0); spr("door", AT.x, AT.y)
		for c in cells:
			var v: float = cells[c]; if v <= 0.0: continue
			rect(c.x, c.y, 6, 6, Color(paint_c, 0.62 if v < 1.6 else 0.88)); if v >= 90.0: rect(c.x + 2, c.y + 4, 2, 8, paint_c.darkened(0.3))
		rect(AT.x + 6, AT.y + 70, 196, 1, Color(0, 0, 0, 0.25))
		spr("spray", cursor.x + 6, cursor.y - 18); if held: disc(cursor, 8, Color(paint_c, 0.3))
		vbar(280, 24, 90, 1.0 - left_ratio(), 0.97, 1.0, GREEN)

## Silme: ön camı temizle.
class Wipe extends Cover:
	func rule() -> String: return "Bezi camın üstünde gezdir, bütün lekeleri sil."
	func start() -> void:
		free_cursor = true; rad = 14.0; cursor = Vector2(150, 70); var n := 0
		while n < 9:
			var q := Vector2(rng.randf_range(84, 220), rng.randf_range(36, 94)); n += 1
			for y in range(-14, 15, 6): for x in range(-20, 21, 6):
				var p := q + Vector2(x, y); if Vector2(x / 20.0, y / 14.0).length() < rng.randf_range(0.7, 1.1): cells[Vector2i(int(p.x / 6) * 6, int(p.y / 6) * 6)] = 0.0
		total = cells.size()
	func _touch(p: Vector2) -> void:
		var b := left_ratio(); super(p)
		if left_ratio() < b: bits(p, Color("#dff4fa"), 1, 40.0, 60.0); if randf() < 0.15: RetroAudio.click()
	func tick(_dt: float) -> void: if left_ratio() <= 0.02: win(1.0 - maxf(0.0, time - 6.0) * 0.06)
	func paint() -> void:
		spr("bg_pit", 0, 0); spr("windscreen", 32, 18)
		for c in cells: if cells[c] <= 0.0: var h := absi(c.x * 7 + c.y * 13) % 3; rect(c.x, c.y, 6, 6, [Color("#6b5236"), Color("#7d6242"), Color("#5a442c")][h]); if h == 1: rect(c.x + 1, c.y + 1, 2, 1, Color("#a08660"))
		spr_c("rag", cursor)

## Balık: şamandıra batınca çek, sonra balığı yeşil kancada tut.
class Fish extends MiniScene:
	var phase := 0; var wait := 2.0; var fy := 0.5; var ft := 0.5; var hy := 0.3; var hv := 0.0; var got := 0.35; var kind := 1; var dip := 0.0; var react := 1.0
	func rule() -> String: return "Şamandıra batınca bas. Sonra basılı tutup bırakarak yeşil kancayı balığın üstünde tut."
	func start() -> void: wait = rng.randf_range(1.4, 3.6); kind = 1 if rng.randf() < 0.55 else (2 if rng.randf() < 0.7 else 3)
	func press(_p: Vector2) -> void:
		if phase == 0: bad(Vector2(150, 84)); wait = rng.randf_range(1.2, 2.6); react -= 0.2
		elif phase == 1: phase = 2; good(Vector2(150, 84)); dip = 0.0
	func tick(dt: float) -> void:
		match phase:
			0:
				wait -= dt
				if wait <= 0.0: phase = 1; wait = 0.95; RetroAudio.click(); bits(Vector2(150, 84), Color("#d8f2fc"), 12, 60.0)
			1:
				dip = 6.0; wait -= dt
				if wait <= 0.0: phase = 0; dip = 0.0; wait = rng.randf_range(1.0, 2.4); react -= 0.2
			2:
				if randf() < dt * (0.8 + kind * 0.5): ft = rng.randf_range(0.08, 0.92)
				fy = move_toward(fy, ft, dt * (0.24 + kind * 0.13)); hv += (2.3 if held else -1.7) * dt; hy = clampf(hy + hv * dt, 0.0, 1.0)
				if hy <= 0.0 or hy >= 1.0: hv *= -0.3
				hv = clampf(hv, -0.9, 0.9)
				got += dt * (0.27 if absf(hy - fy) < 0.17 else -0.15)
				if got >= 1.0: good(Vector2(150, 84)); win(clampf(react, 0.6, 1.0))
				elif got <= 0.0: win(0.0)
	func paint() -> void:
		spr("bg_water", 0, 0); spr("dock", 0, 112); var p := Vector2(150, 84 + dip + roundf(sin(time * 3.0)))
		line(Vector2(60, 118), Vector2(96, 40), OUT, 3); line(Vector2(96, 40), p - Vector2(0, 8), Color("#e8f4fa"), 1)
		for k in range(3): var r := 7 + k * 6 + int(time * 8.0) % 6; rect(p.x - r, p.y + 3, r * 2, 1, Color("#bfe6f6", 0.6 - k * 0.18))
		if phase < 2: spr_c("float", p - Vector2(0, 0))
		if phase == 1: spr_c("star", p - Vector2(0, 26)); 
		if phase == 2 or done:
			frame(238, 12, 26, 126, OUT, Color("#1f5a80")); var h := 122.0
			rect(240, 14 + (1.0 - hy) * h - 20, 22, 40 if hy > 0.17 and hy < 0.83 else 40, Color("#58c46a", 0.55)); rect(240, 14 + (1.0 - hy) * h - 20, 22, 1, GREEN_L); rect(240, 14 + (1.0 - hy) * h + 19, 22, 1, GREEN_L)
			var t := tex("fish_1"); ci.draw_texture_rect(t, Rect2(roundf(251 - t.get_width() * 0.32), roundf(14 + (1.0 - fy) * h - 6), roundf(t.get_width() * 0.64), roundf(t.get_height() * 0.64)), false)
			vbar(274, 14, 122, got, 0.97, 1.0, GREEN if got > 0.4 else GOLD)
			spr_c("fish_%d" % kind if done and score > 0.0 else "float", p)
