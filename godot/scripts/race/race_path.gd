class_name RacePath
extends RefCounted
## Yol ortasından geçen kapalı yarış rotası. Köşeleri yuvarlar, eşit aralıklı noktalara böler,
## her noktanın viraj yarıçapını bilir. Konumlar "s" (start'tan itibaren piksel) ile ölçülür.

const ROAD_HALF: float = 64.0
const CORNER_RADIUS: float = 100.0

var pts := PackedVector2Array()
var curve := PackedFloat32Array() ## İşaretli eğrilik (1/yarıçap), + sağa viraj
var length: float = 0.0
var spacing: float = 8.0
var open: bool = false              ## Kapalı tur değil, düz çizgi
var half: float = ROAD_HALF        ## Yolun yarı genişliği: sokakta 64, pistte daha geniş

## loop: [x, y] ya da [x, y, viraj yarıçapı] noktaları (karo; yarıçap piksel)
static func from_tiles(loop: Array, reverse: bool = false) -> RacePath:
	var way: Array[Vector2] = []
	var radii: Array[float] = []
	for q in loop:
		way.append(Vector2(float(q[0]), float(q[1])) * 32.0)
		radii.append(float(q[2]) if q.size() > 2 else CORNER_RADIUS)
	if reverse:
		way.reverse()
		radii.reverse()
	var p := RacePath.new()
	p._build(way, radii)
	return p

static func of_route(route: Dictionary, reverse: bool = false) -> RacePath:
	var p := from_tiles(route["loop"], reverse)
	p.half = float(route.get("half", ROAD_HALF))
	return p

## İki nokta arasında açık, dümdüz yol (drag).
static func straight(a: Vector2, b: Vector2, p_half: float) -> RacePath:
	var p := RacePath.new()
	p.length = a.distance_to(b)
	var n: int = int(p.length / 8.0)
	p.spacing = p.length / float(n)
	for i in range(n):
		p.pts.append(a.lerp(b, float(i) / float(n)))
		p.curve.append(0.0)
	p.half = p_half
	p.open = true
	return p

func _build(way: Array[Vector2], radii: Array[float]) -> void:
	var raw := PackedVector2Array()
	var n: int = way.size()
	for i in range(n):
		var a: Vector2 = way[(i - 1 + n) % n]
		var c: Vector2 = way[i]
		var b: Vector2 = way[(i + 1) % n]
		var u := (c - a).normalized()
		var w := (b - c).normalized()
		var turn: float = u.angle_to(w)
		if absf(turn) < 0.02:
			raw.append(c)
			continue
		var tl: float = minf(radii[i] * tan(absf(turn) * 0.5), minf(a.distance_to(c), c.distance_to(b)) * 0.48)
		var r: float = tl / tan(absf(turn) * 0.5)
		var p0: Vector2 = c - u * tl
		var center: Vector2 = p0 + u.rotated(signf(turn) * PI * 0.5) * r
		var steps: int = maxi(4, int(ceil(absf(turn) * r / 6.0)))
		for k in range(steps + 1):
			raw.append(center + (p0 - center).rotated(turn * float(k) / float(steps)))
	raw.append(raw[0])

	length = 0.0
	for i in range(raw.size() - 1): length += raw[i].distance_to(raw[i + 1])
	var count: int = maxi(16, int(round(length / 8.0)))
	spacing = length / float(count)
	var seg: int = 0
	var seg_start: float = 0.0
	for i in range(count):
		var s: float = float(i) * spacing
		while seg < raw.size() - 2 and seg_start + raw[seg].distance_to(raw[seg + 1]) < s:
			seg_start += raw[seg].distance_to(raw[seg + 1])
			seg += 1
		var sl: float = maxf(0.001, raw[seg].distance_to(raw[seg + 1]))
		pts.append(raw[seg].lerp(raw[seg + 1], clampf((s - seg_start) / sl, 0.0, 1.0)))
	for i in range(count):
		var t0 := pts[i] - pts[(i - 3 + count) % count]
		var t1 := pts[(i + 3) % count] - pts[i]
		curve.append(t0.angle_to(t1) / (3.0 * spacing))

func _idx(s: float) -> int:
	return posmod(int(round(s / spacing)), pts.size())

func point_at(s: float) -> Vector2:
	var f: float = fposmod(s, length) / spacing
	var i: int = int(floor(f)) % pts.size()
	return pts[i].lerp(pts[(i + 1) % pts.size()], f - floor(f))

func tangent_at(s: float) -> Vector2:
	if open: return (pts[-1] - pts[0]).normalized()
	var i: int = _idx(s)
	var n: int = pts.size()
	return (pts[(i + 1) % n] - pts[(i - 1 + n) % n]).normalized()

func normal_at(s: float) -> Vector2:
	var t := tangent_at(s)
	return Vector2(-t.y, t.x)

func curve_at(s: float) -> float:
	return curve[_idx(s)]

## En yakın rota noktası: x = s_hint'e göre ilerleme, y = rotaya uzaklık.
## Yalnızca s_hint çevresine bakar; kestirmeden karşı düzlüğe atlamak ilerleme sayılmaz.
func project(pos: Vector2, s_hint: float, back: float = 160.0, ahead: float = 360.0) -> Vector2:
	var n: int = pts.size()
	var i0: int = int(round(s_hint / spacing))
	var best: float = INF
	var best_k: int = 0
	for k in range(-int(back / spacing), int(ahead / spacing) + 1):
		var d: float = pos.distance_squared_to(pts[posmod(i0 + k, n)])
		if d < best:
			best = d
			best_k = k
	var s: float = float(i0 + best_k) * spacing
	s += clampf((pos - pts[posmod(i0 + best_k, n)]).dot(tangent_at(s)), -spacing, spacing)
	return Vector2(s - s_hint, sqrt(best))

## Dünyadaki bir noktanın rotadaki yeri (bütün rotaya bakar).
func nearest_s(pos: Vector2) -> float:
	var best: int = 0
	for i in range(pts.size()):
		if pos.distance_squared_to(pts[i]) < pos.distance_squared_to(pts[best]): best = i
	return float(best) * spacing

## Start çizgisi konabilecek düz yerler: arkasında grid, önünde kalkış payı olmalı.
func straight_spots() -> Array[float]:
	var out: Array[float] = []
	var s: float = 0.0
	while s < length:
		var ok := true
		var d: float = -230.0
		while d <= 200.0:
			if absf(curve_at(s + d)) > 0.0008:
				ok = false
				break
			d += 24.0
		if ok: out.append(s)
		s += 64.0
	return out
