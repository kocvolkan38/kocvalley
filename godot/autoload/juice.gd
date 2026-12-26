extends Node
## 1:1 Port of src/engine/juice.ts — Screen shake trauma^2, floating world popups, scene transition fade.

var trauma: float = 0.0
var shake_clock: float = 0.0
var fade_alpha: float = 0.0
var reduce_motion: bool = false
var popups: Array[Dictionary] = []
var _kick := Vector2.ZERO        ## Yönlü sarsıntı: yaylanıp yerine döner (vites, nitro, drift girişi)
var _kick_vel := Vector2.ZERO
var _rumble: float = 0.0         ## Sürekli titreme (nitro, drift), piksel
var _rumble_want: float = 0.0

func feedback(tier: String) -> void:
	match tier:
		"small": add_trauma(0.14)
		"medium": add_trauma(0.38)
		"large": add_trauma(0.78)

func add_trauma(amount: float) -> void:
	var reduced: bool = reduce_motion or bool(GameState.s.get("reducedShake", false))
	if reduced: amount *= 0.15
	trauma = minf(1.0, trauma + maxf(0.0, amount))

func _soft() -> float: return 0.15 if reduce_motion or bool(GameState.s.get("reducedShake", false)) else 1.0

## Kamerayı v yönünde iter; v'nin boyu yaklaşık en büyük kaymadır (piksel).
func kick(v: Vector2) -> void: _kick_vel += v * 38.0 * _soft()

## Sürdüğü her karede çağrılır; çağrı kesilince titreme söner.
func rumble(px: float) -> void: _rumble_want = maxf(_rumble_want, px * _soft())

## Gamepad titreşimi için anlık sarsıntı
func felt() -> float: return _kick.length() * 0.12 + _rumble

func trigger_fade() -> void:
	fade_alpha = 0.85

func spawn_popup(x: float, y: float, text: String, color: Color = Color("#ffe566"), scale: float = 1.0) -> void:
	# Aynı anda çıkan yazılar üst üste binmesin: dolu satırın üstüne geç.
	for i in range(popups.size()):
		for q in popups:
			if absf(float(q["x"]) - x) < 120.0 and absf(float(q["y"]) - y) < 22.0: y = float(q["y"]) - 24.0
	popups.append({
		"x": x, "y": y, "text": text, "color": color,
		"life": 1.25, "maxLife": 1.25, "scale": scale
	})

func tick(dt: float) -> void:
	var left: float = minf(dt, 0.1)
	while left > 0.0: # küçük adımlar: kare hızı düşünce yay taşmasın
		var h: float = minf(left, 1.0 / 120.0); left -= h
		_kick_vel += (-_kick * 420.0 - _kick_vel * 25.0) * h
		_kick += _kick_vel * h
	_kick = _kick.limit_length(12.0)
	if _kick.length_squared() < 0.01 and _kick_vel.length_squared() < 4.0: _kick = Vector2.ZERO; _kick_vel = Vector2.ZERO
	_rumble = lerpf(_rumble, _rumble_want, 1.0 - exp(-10.0 * dt)); _rumble_want = 0.0
	if _rumble > 0.02: shake_clock += dt * 30.0
	if fade_alpha > 0.0:
		fade_alpha = maxf(0.0, fade_alpha - 4.2 * dt)
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - 1.5 * dt)
		shake_clock += dt * 36.0
	for i in range(popups.size() - 1, -1, -1):
		popups[i]["y"] = float(popups[i]["y"]) - 24.0 * dt
		popups[i]["life"] = float(popups[i]["life"]) - dt
		if float(popups[i]["life"]) <= 0.0:
			popups.remove_at(i)

func get_shake_offset() -> Vector2:
	var s: float = trauma * trauma * 9.5 + (_rumble if _rumble > 0.02 else 0.0)
	return _kick + Vector2(sin(shake_clock * 1.7) * s, sin(shake_clock * 2.3) * s * 0.85)
