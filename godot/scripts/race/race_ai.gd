class_name RaceAI
extends RefCounted
## Rakip sürücü. Rotayı ilerisine bakarak izler, viraja göre fren yapar, öndekini sollar.
## Çıktısı oyuncununkiyle aynı: gaz, direksiyon, nitro.

static func corner_speed(car: RaceCar, radius: float) -> float:
	return sqrt((radius + 14.0) * car.handling * car.grip * CarPhysics.LATERAL_GRIP * 0.86) * lerpf(0.74, 1.0, car.skill)

static func decide(car: RaceCar, path: RacePath, cars: Array[RaceCar], delta: float) -> Dictionary:
	var spd: float = car.vel.length()
	var k0: float = 0.6 if car.is_kart() else 1.0 # kart küçük: dar pistte daha çok yer kullanır

	# 1) Şerit: düzlükte kendi çizgisi, virajda iç taraf, önü kapalıysa boş taraf.
	var look_curve: float = path.curve_at(car.progress + 70.0 + spd * 0.25)
	var want: float = car.base_lane
	if absf(look_curve) > 0.002: want = signf(look_curve) * (path.half - 42.0 * k0)
	elif path.half > 70.0:
		# Geniş pistte viraja dıştan girilir: önce dışarı açıl, sonra içeri dal.
		for ahead in [0.55, 0.8, 1.05]:
			var next: float = path.curve_at(car.progress + 90.0 + spd * float(ahead))
			if absf(next) > 0.002:
				want = -signf(next) * (path.half - 44.0)
				break
	var lift := false
	for other in cars:
		if other == car: continue
		var ds: float = other.progress - car.progress
		if ds < 0.0 or ds > 60.0 + spd * 0.35: continue
		if absf(other.lateral - car.lateral) > 38.0 * k0: continue
		if other.vel.length() > spd + 12.0: continue
		var side: float = -1.0 if other.lateral > 0.0 else 1.0
		want = clampf(other.lateral + side * 46.0 * k0, 20.0 * k0 - path.half, path.half - 20.0 * k0)
		if ds < 74.0 and spd > other.vel.length() + 8.0: lift = true
	car.lane = move_toward(car.lane, want, 95.0 * delta)

	# 2) Direksiyon: ilerideki hedef noktaya dön.
	var look: float = 42.0 + spd * 0.26
	var target: Vector2 = path.point_at(car.progress + look) + path.normal_at(car.progress + look) * car.lane
	var diff: float = wrapf((target - car.pos).angle() - car.ang, -PI, PI)
	var steer: float = clampf(diff * 3.0, -1.0, 1.0)

	# 3) Hız: önündeki virajlara yetişecek kadar yavaşla.
	var allowed: float = INF
	var straight := true
	var brake: float = car.accel * CarPhysics.BRAKE_FORCE * 0.75
	var d: float = 0.0
	while d < 60.0 + spd * 0.9:
		var k: float = absf(path.curve_at(car.progress + d))
		if k > 0.002:
			straight = false
			var vc: float = corner_speed(car, 1.0 / k)
			allowed = minf(allowed, sqrt(vc * vc + 2.0 * brake * d))
		d += 24.0
	var throttle: float = 1.0
	if spd > allowed + 14.0: throttle = -1.0
	elif spd > allowed: throttle = 0.0
	elif lift: throttle = 0.35
	if absf(diff) > 1.2 and spd > 90.0: throttle = -0.6

	# 4) Nitro: yalnızca önü açık düzlükte, depo dolduysa.
	var nitro: bool = car.has_nitro and straight and throttle > 0.9 and (car.nitro > 0.7 or (car.nitro_on and car.nitro > 0.05))
	return {"throttle": throttle, "steer": steer, "nitro": nitro}
