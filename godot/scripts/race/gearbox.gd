class_name Gearbox
extends RefCounted
## Beş ileri otomatik şanzıman. Oyuncu ve rakipler aynısını kullanır: vites büyüdükçe çekiş azalır,
## geçişte güç bir an kesilir ve devir düşer. Oranlar gerçek şanzımandaki gibi üst viteslerde sıklaşır:
## birden ikiye devir çok, üstlerde az düşer; her vites başka bir devirden bağırmaya başlar. Scooter ve kart tek viteslidir.

const TOPS: Array[float] = [0.23, 0.43, 0.66, 0.92, 1.20]   ## Viteslerin son hıza oranla tavanı
const PULL: Array[float] = [0.55, 0.46, 0.39, 0.34, 0.30]
const UP: Array[float] = [0.93, 0.95, 0.97, 0.99]   ## Bu devirde vites büyür
const DOWN: float = 0.76      ## Alt vitesin tavanının bu kadarına inince vites küçülür
const CUT: float = 0.20       ## Geçişte gücün kesildiği süre
const IDLE: float = 0.16

var gear: int = 0
var rpm: float = IDLE
var single: bool = false
var reverse: bool = false
var cut: float = 0.0
var shifted: int = 0          ## Bu karede: +1 büyüdü, -1 küçüldü

func reset(one_speed: bool = false) -> void:
	gear = 0; rpm = IDLE; cut = 0.0; shifted = 0; reverse = false; single = one_speed

## base: aracın nitrosuz son hızı. Motorun o an yola aktardığı çekiş oranını döndürür.
func tick(speed: float, base: float, throttle: float, sliding: bool, delta: float) -> float:
	shifted = 0
	reverse = speed < -8.0
	var ratio: float = absf(speed) / maxf(base, 1.0)
	if single:
		_ease(clampf(IDLE + 0.18 * maxf(throttle, 0.0) + 0.70 * ratio, 0.0, 1.05), 9.0, delta)
		return 1.0
	if reverse: gear = 0
	var was_cut: bool = cut > 0.0
	cut = maxf(0.0, cut - delta)
	if not was_cut and not reverse:
		if gear < TOPS.size() - 1 and throttle > 0.05 and not sliding and ratio >= TOPS[gear] * UP[gear]:
			gear += 1; shifted = 1; cut = CUT
		elif gear > 0 and ratio < TOPS[gear - 1] * DOWN:
			gear -= 1; shifted = -1
	var goal: float = maxf(IDLE, ratio / TOPS[gear])
	if cut > 0.0: goal = maxf(IDLE, goal * 0.88) # debriyaj basılı: devir fazladan düşer, sonra toparlar
	elif sliding: goal = maxf(goal, 0.80) + randf_range(-0.05, 0.07) # patinajda motor bağırır
	elif throttle > 0.3: goal = maxf(goal, 0.30)
	_ease(minf(goal, 1.05), 22.0 if goal < rpm else 30.0, delta)
	return 0.0 if cut > 0.0 else PULL[gear]

## Araç dururken gaza basılırsa motor boşta devirlenir.
func rev(throttle: float, delta: float) -> void:
	shifted = 0; gear = 0; cut = 0.0
	_ease(IDLE + clampf(throttle, 0.0, 1.0) * (0.66 + randf_range(-0.10, 0.10)), 7.0, delta)

func _ease(goal: float, speed: float, delta: float) -> void: rpm = lerpf(rpm, goal, 1.0 - exp(-speed * delta))
func label() -> String: return "R" if reverse else str(gear + 1)
