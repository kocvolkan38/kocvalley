class_name DriftScore
extends RefCounted
## Pistteki drift gösterisinin puanı. Yana kayma puan biriktirir, seri uzadıkça çarpan büyür.
## Seri düz gidince kasaya girer; pistten çıkınca ya da duvara vurunca yanar.

const MIN_SPEED: float = 90.0
const HOLD: float = 1.0          ## Bu kadar kaymadan gidilirse seri kasaya girer
const STEP_TIME: float = 0.9     ## Çarpan bu kadar kaymada bir artar
const MAX_MULT: int = 5

var total: float = 0.0
var chain: float = 0.0
var best_chain: float = 0.0
var _slide: float = 0.0
var _idle: float = 0.0
var _peak: float = -INF          ## Varılan en ileri nokta: yerinde dönmek puan yazmaz
var _hits: int = 0

func idle() -> float: return _idle
func mult() -> int: return mini(MAX_MULT, 1 + int(_slide / STEP_TIME))

## Bir şey olduysa ekrana yazılacak metni döndürür.
func tick(delta: float, player: PlayerController, me: RaceCar, on_track: bool) -> String:
	var hit: bool = player.hit_count != _hits
	_hits = player.hit_count
	if chain > 0.0 and (hit or not on_track):
		_drop()
		return "SERİ YANDI!"
	_peak = maxf(_peak, me.progress)
	if on_track and player.is_drifting and player.velocity.length() > MIN_SPEED and me.progress > _peak - 40.0:
		chain += absf(player.slip) * delta
		_slide += delta
		_idle = 0.0
		return ""
	if chain <= 0.0: return ""
	_idle += delta
	if _idle < HOLD: return ""
	var won: int = int(bank())
	return Loc.f("+%d PUAN", [won]) if won >= 40 else ""

func bank() -> float:
	var won: float = roundf(chain * mult())
	total += won
	best_chain = maxf(best_chain, won)
	_drop()
	return won

func _drop() -> void:
	chain = 0.0
	_slide = 0.0
	_idle = 0.0
