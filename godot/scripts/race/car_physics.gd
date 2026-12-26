class_name CarPhysics
extends RefCounted
## Oyuncunun ve yarış rakiplerinin ortak sürüş fiziği. İkisi de aynı denklemi kullanır,
## bu yüzden bir rakip ancak arabası ve sürüşü iyiyse hızlıdır.

const KMH: float = 0.52          ## px/sn -> aracın kağıt üstündeki son hızı (uzun, boş düz yolda)
## Göstergedeki hız, görüntüdeki hızla aynı olmalı. Araba 80 px = 4,3 m, yani 1 px/sn = 0,19 km/s.
## Sokakta bu gerçek ölçek geçerlidir. Pist daha geniştir; drag şeritleri ise ekranda kısaltılmış uzun yollardır.
const ROAD_KMH: float = 0.20
const PLACE_KMH := {"koc_pist": 0.26, "drag": 0.42, "prodrag": 0.46, "mile": 0.52}
static func kmh(px: float, place: String = "") -> int: return int(round(absf(px) * float(PLACE_KMH.get(place, ROAD_KMH))))
const HALF_LEN: float = 17.0     ## Araç kapsülünün yarı boyu (uç yarıçapı hariç)
const HALF_WID: float = 17.0
const LATERAL_GRIP: float = 240.0 ## Yüksek hızda dönüşü sınırlar: hızlı araç virajda fren ister
const BRAKE_FORCE: float = 1.7

## vel/ang günceller; {"vel","ang","fwd","lat"} döndürür.
static func step(vel: Vector2, ang: float, throttle: float, steer: float, handbrake: bool,
		max_spd: float, accel: float, handling: float, delta: float, loose: float = 0.0, pull: float = 1.0) -> Dictionary:
	var fwd := Vector2.RIGHT.rotated(ang)
	var fwd_spd: float = vel.dot(fwd)
	var speed: float = vel.length()

	if speed > 6.0:
		var dir_sign: float = 1.0 if fwd_spd >= -5.0 else -1.0
		# Dururken olduğu yerde dönmesin, çok hızlıyken de ray gibi dönmesin.
		var turn: float = handling * clampf(speed / 90.0, 0.0, 1.0)
		turn = minf(turn, handling * LATERAL_GRIP / maxf(speed, 1.0))
		if handbrake: turn *= 1.5
		ang += steer * turn * delta * dir_sign
		fwd = Vector2.RIGHT.rotated(ang)

	var right := Vector2(-fwd.y, fwd.x)
	fwd_spd = vel.dot(fwd)
	var lat_spd: float = vel.dot(right)

	if handbrake:
		fwd_spd = move_toward(fwd_spd, 0.0, accel * 0.55 * delta)
	elif throttle < -0.05 and fwd_spd > 0.0:
		fwd_spd = maxf(0.0, fwd_spd + throttle * accel * BRAKE_FORCE * delta)
	elif absf(throttle) > 0.05:
		var target: float = max_spd * throttle if throttle > 0.0 else max_spd * 0.42 * throttle
		var rate: float = accel * absf(throttle) * (pull if throttle > 0.0 and fwd_spd > -5.0 else 1.0)
		# Tavan düştüyse (nitro bitti, toprağa girdi) hız bir anda kesilmesin.
		if absf(fwd_spd) > absf(target): rate = accel * 0.9
		fwd_spd = move_toward(fwd_spd, target, rate * delta)
	else:
		fwd_spd = move_toward(fwd_spd, 0.0, accel * 0.6 * delta)

	var grip: float = 2.6 if handbrake else (5.5 if absf(steer) > 0.5 and absf(fwd_spd) > 190.0 else 10.5)
	grip *= 1.0 - 0.62 * loose # toprakta araba yana kayar
	lat_spd *= maxf(0.0, 1.0 - grip * delta)
	return {"vel": fwd * fwd_spd + right * lat_spd, "ang": ang, "fwd": fwd_spd, "lat": lat_spd}

## İki kapsülün teması. "normal" b'den a'ya bakar.
static func contact(pa: Vector2, aa: float, hla: float, ra: float, pb: Vector2, ab: float, hlb: float, rb: float) -> Dictionary:
	var reach: float = hla + ra + hlb + rb
	if pa.distance_squared_to(pb) > reach * reach:
		return {"hit": false}
	var fa := Vector2.RIGHT.rotated(aa) * hla
	var fb := Vector2.RIGHT.rotated(ab) * hlb
	var pts := Geometry2D.get_closest_points_between_segments(pa - fa, pa + fa, pb - fb, pb + fb)
	var diff: Vector2 = pts[0] - pts[1]
	var dist: float = diff.length()
	if dist >= ra + rb:
		return {"hit": false}
	var n: Vector2 = diff / dist if dist > 0.01 else (pa - pb).normalized()
	if n == Vector2.ZERO: n = Vector2.UP
	return {"hit": true, "normal": n, "depth": ra + rb - dist}
