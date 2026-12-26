class_name MiniPit
extends RefCounted
## Pit durağı oyunları: ne kadar hızlı biterse durak o kadar kısa sürer.

## Teker değişimi: bijonları sök, tekeri değiştir, yenisini sık.
class Wheel extends MiniScene:
	const C0 := Vector2(150, 84)
	var phase := 0; var state := [0, 0, 0, 0, 0]; var off := 0.0; var next := 0; var swap := -1.0
	func rule() -> String: return "Parlayan bijona vur, tekeri çek, yenisini tak ve bijonları sık."
	func p(i: int) -> Vector2: var a := -PI / 2 + PI / 5 + i * TAU / 5; return C0 + Vector2(cos(a), sin(a)) * 15.0
	func spots() -> Array: return [p(next)] if phase != 1 else [C0]
	func _pick() -> void:
		var o: Array = range(5).filter(func(i): return state[i] == (0 if phase == 0 else 1)); focus = 0
		if o.is_empty(): return
		next = o[rng.randi() % o.size()]
	func start() -> void: _pick()
	func press(q: Vector2) -> void:
		if phase == 1:
			if swap < 0.0 and q.distance_to(C0) < 60.0: swap = 0.0; RetroAudio.click()
			return
		if q.distance_to(p(next)) > 14.0:
			if q.distance_to(C0) < 50.0: bad(q); time += 0.4
		else:
			state[next] = 1 if phase == 0 else 2; good(p(next))
			if state.count(1 if phase == 0 else 2) == 5:
				if phase == 0: phase = 1
				else: win(1.0)
			else: _pick()
	func tick(dt: float) -> void: if swap >= 0.0 and phase == 1: swap += dt * 2.6; if swap >= 2.0: phase = 2; good(C0); _pick()
	func paint() -> void:
		spr("bg_pit", 0, 0); frame(60, 12, 180, 60, OUT, Color("#e8e2d2")); rect(61, 13, 178, 3, Color("#fff8e8")); rect(61, 48, 178, 6, Color("#c8402f")); disc(C0, 54, OUT); disc(C0, 53, Color("#1b1a20")); spr_c("hub", C0)
		var x := 0.0; if phase == 1 and swap >= 0.0: x = -swap * 220.0 if swap < 1.0 else (2.0 - swap) * 220.0
		spr_c("wheel", C0 + Vector2(x, 0), x * 0.02)
		if phase != 1: for i in range(5): spr_c(["nut", "nut_off", "nut_done"][state[i]], p(i)); if i == next and not done: ring_at(p(i), 8)
		if phase == 1 and swap < 0.0: ring_at(C0, 40)
		if phase != 1 and not done: spr_c("gun", p(next) + Vector2(24, 9))

## Kriko: sırayla sol ve sağ, araba kalkana kadar pompala.
class Jack extends MiniScene:
	var side := 0; var n := 0; var vis := 0.0; var bar := 0.0
	const N := 14
	func rule() -> String: return "Kriko kolunu sırayla sola ve sağa vurarak arabayı kaldır."
	func keys() -> Array: return ["left", "right"]
	func pad(i: int) -> Vector2: return Vector2(40 + i * 220, 118)
	func press(q: Vector2) -> void: if not key_mode: _hit(0 if q.x < 150 else 1)
	func dir_key(d: Vector2i) -> bool:
		if d.x != 0: _hit(0 if d.x < 0 else 1)
		return true
	func _hit(i: int) -> void:
		if i != side: shake = 1.0; return
		side = 1 - side; n += 1; RetroAudio.wrench(); shake = 0.8; bits(Vector2(150, 120), Color("#c8b89a"), 3, 40.0)
		if n >= N: win(1.0)
	func tick(dt: float) -> void: vis = move_toward(vis, float(n) / N, dt * 2.0); bar = move_toward(bar, 1.0 if side == 1 else -1.0, dt * 12.0)
	func paint() -> void:
		spr("bg_pit", 0, 0); var y := roundf(vis * 20.0); rect(40, 116, 220, 4, Color(0, 0, 0, 0.3))
		spr("jack", 108, 88); rect(138, 98 - y, 18, y + 4, Color("#8b929c")); spr("pitcar", 32, 36 - y)
		for x in [82, 220]: spr_c("pitwheel", Vector2(x, 98 - maxf(0.0, y - 4.0)))
		spr_c("jackbar", Vector2(150, 126), bar * 0.35 - PI / 2 + 0.0, Color.WHITE, Vector2(4, 4))
		for i in range(2): spr_c("pad_arrow", pad(i), -PI / 2 if i == 0 else PI / 2, Color.WHITE if i == side else Color(0.55, 0.5, 0.48)); if i == side: ring_at(pad(i), 18)
		vbar(284, 44, 92, vis, 0.97, 1.0, GREEN)

## Yakıt: hızlı doldur, taşırmadan bırak.
class Fuel extends MiniScene:
	var lv := 0.12; var flow := 0.0; var spill := 0
	func rule() -> String: return "Basılı tutup depoyu doldur, yeşil aralıkta bırak. Taşarsa zaman kaybedersin."
	func tick(dt: float) -> void:
		flow = move_toward(flow, 1.0 if held else 0.0, dt * 5.0); lv += flow * dt * (0.26 + lv * 0.22)
		if lv > 1.0: lv = 0.86; spill += 1; time += 1.2; held = false; flow = 0.0; bad(Vector2(150, 74)); bits(Vector2(150, 74), Color("#e8c23a"), 18, 90.0)
		if not held and flow <= 0.0 and lv >= 0.9: win(1.0 if spill == 0 else 0.5)
	func paint() -> void:
		spr("bg_pit", 0, 0); spr("pitcar", 4, 52); for x in [54, 192]: spr_c("pitwheel", Vector2(x, 114))
		disc(Vector2(150, 76), 9, OUT); disc(Vector2(150, 76), 7, Color("#4a4953")); line(Vector2(300, 150), Vector2(206, 66), OUT, 8); line(Vector2(300, 150), Vector2(206, 66), Color("#2b2a31"), 6)
		spr("nozzle", 150 + (0.0 if held or flow > 0.0 else 8.0), 58); if flow > 0.2 and randf() < 0.4: bits(Vector2(150, 76), Color("#f0d060"), 1, 30.0)
		frame(256, 30, 30, 112, OUT, Color("#2b2430")); var h := roundf(108.0 * minf(1.0, lv)); rect(258, 32 + 108 - h, 26, h, Color("#e8b83a")); rect(258, 32 + 108 - h, 26, 2, Color("#fff0a0")); rect(252, 32, 38, 1, GREEN_L); rect(252, 32 + 108 * 0.1, 38, 1, GREEN_L); rect(288, 32, 4, 11, GREEN)

## Bant: çatlakları bir ucundan öbür ucuna bantla.
class Tape extends MiniScene:
	var cracks: Array = []; var fixed: Array = []; var cur := -1; var from := 0; var tip := Vector2.ZERO
	func rule() -> String: return "Her çatlağı bir ucundan öbür ucuna bantla."
	func start() -> void:
		var bx := [Vector2(46, 60), Vector2(118, 50), Vector2(188, 58), Vector2(118, 96)]
		for b in bx: var w := rng.randf_range(34, 52); cracks.append([b + Vector2(0, rng.randf_range(-8, 8)), b + Vector2(w, rng.randf_range(-10, 10))]); fixed.append(false)
	func spots() -> Array:
		var o: Array = []
		for i in range(4): if not fixed[i]: o += cracks[i]
		return o
	func press(p: Vector2) -> void:
		if cur >= 0: _try(p); return
		for i in range(4): if not fixed[i]: for e in range(2): if p.distance_to(cracks[i][e]) < 15.0: cur = i; from = e; tip = p; RetroAudio.click(); return
	func drag(p: Vector2) -> void: tip = p; if cur >= 0 and held: _try(p)
	func release(p: Vector2) -> void: if not key_mode and cur >= 0 and p.distance_to(cracks[cur][from]) > 16.0: cur = -1
	func _try(p: Vector2) -> void:
		if p.distance_to(cracks[cur][1 - from]) < 12.0: fixed[cur] = true; good(p); cur = -1; focus = 0
		if not fixed.has(false): win(1.0)
	func _band(a: Vector2, b: Vector2) -> void: line(a, b, OUT, 12); line(a, b, Color("#c9ced6"), 10); line(a - Vector2(0, 3), b - Vector2(0, 3), Color("#eef1f4"), 2)
	func paint() -> void:
		spr("bg_pit", 0, 0); spr("bumper", 22, 38)
		for i in range(4):
			var a: Vector2 = cracks[i][0]; var b: Vector2 = cracks[i][1]
			if fixed[i]: _band(a, b); continue
			var l := a
			for k in range(1, 9): var q := a.lerp(b, k / 8.0) + Vector2(0, (3 if k % 2 else -3) if k < 8 else 0); line(l, q, OUT, 3); l = q
			for e in [a, b]: disc(e, 4, OUT); disc(e, 3, GOLD)
		if cur >= 0: var t := tip if not key_mode else focus_pos(); _band(cracks[cur][from], t); spr_c("tape", t)

## İşaret: ekip şefinin gösterdiği okları sırayla tekrarla.
class Orders extends MiniScene:
	const D := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var seq: Array = []; var at := 0; var stun := 0.0; var down := -1; var dt_ := 0.0
	const N := 9
	func rule() -> String: return "Ekip şefinin gösterdiği okları sırayla vur."
	func keys() -> Array: return ["left", "right", "up", "down"]
	func start() -> void: while seq.size() < N: var k := rng.randi() % 4; if seq.is_empty() or seq[-1] != k: seq.append(k)
	func pad(i: int) -> Vector2: return Vector2(250, 96) + Vector2(D[i]) * 30.0
	func press(p: Vector2) -> void: if not key_mode: var i := near(p, range(4).map(pad), 22.0); if i >= 0: _hit(i)
	func dir_key(d: Vector2i) -> bool: _hit(D.find(d)); return true
	func _hit(i: int) -> void:
		if stun > 0.0 or done: return
		down = i; dt_ = 0.12
		if i == seq[at]:
			at += 1; RetroAudio.click(); bits(Vector2(110, 60), GREEN, 6)
			if at >= N: win(1.0)
		else: stun = 0.6; bad(Vector2(110, 60))
	func tick(dt: float) -> void: stun = maxf(0.0, stun - dt); dt_ = maxf(0.0, dt_ - dt)
	func paint() -> void:
		spr("bg_pit", 0, 0); spr("marshal", 28, 48)
		frame(82, 36, 112, 48, OUT, Color("#f2dfb0")); rect(83, 37, 110, 2, CREAM); rect(83, 80, 110, 3, Color("#c9ab72")); rect(78, 62, 5, 5, OUT)
		for k in range(3): if at + k < N: spr_c("pad_arrow", Vector2(104 + k * 34, 60), seq[at + k] * PI / 2, Color(1, 0.5, 0.45) if k == 0 and stun > 0.0 else (Color.WHITE if k == 0 else Color(1, 1, 1, 0.45)))
		if at < N: ring_at(Vector2(104, 60), 17)
		for i in range(4): spr_c("pad_arrow", pad(i) + Vector2(0, 2 if down == i and dt_ > 0.0 else 0), i * PI / 2)
		for i in range(N): rect(84 + i * 12, 92, 10, 5, OUT); rect(85 + i * 12, 93, 8, 3, GREEN if i < at else Color("#6a5a4c"))
