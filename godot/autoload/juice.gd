extends Node
## 1:1 Port of src/engine/juice.ts — Screen shake trauma^2, floating world popups, scene transition fade.

var trauma: float = 0.0
var shake_clock: float = 0.0
var fade_alpha: float = 0.0
var reduce_motion: bool = false
var popups: Array[Dictionary] = []

func feedback(tier: String) -> void:
	match tier:
		"small": add_trauma(0.14)
		"medium": add_trauma(0.38)
		"large": add_trauma(0.78)

func add_trauma(amount: float) -> void:
	var reduced: bool = reduce_motion or bool(GameState.s.get("reducedShake", false))
	if reduced: amount *= 0.15
	trauma = minf(1.0, trauma + maxf(0.0, amount))

func trigger_fade() -> void:
	fade_alpha = 0.85

func spawn_popup(x: float, y: float, text: String, color: Color = Color("#ffe566"), scale: float = 1.0) -> void:
	popups.append({
		"x": x, "y": y, "text": text, "color": color,
		"life": 1.25, "maxLife": 1.25, "scale": scale
	})

func tick(dt: float) -> void:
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
	if trauma <= 0.001:
		return Vector2.ZERO
	var s: float = trauma * trauma * 9.5
	return Vector2(sin(shake_clock * 1.7) * s, sin(shake_clock * 2.3) * s * 0.85)
