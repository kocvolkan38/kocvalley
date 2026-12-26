class_name Vitals
extends RefCounted
## Enerji ve tokluk: uyarılar, sıfırlanınca tanınan süre ve bayılma.
## Gün artık kendiliğinden bitmez. Oyuncu yatar, gece uykusuzluktan bayılır ya da sabahı eder; hepsinin sebebi ekranda yazar.

const LOW := 25.0            ## Yüzde: ilk uyarı
const CRITICAL := 10.0       ## Yüzde: ikinci uyarı
const GRACE := 30.0          ## Sıfırdan sonra bayılmadan önceki süre, gerçek saniye
const NIGHT := 1260.0        ## 21:00'den sonra bayılan ertesi sabah uyanır, bir şey kaybetmez
const MIDNIGHT := 1440.0
const TIRED := 0.42          ## Gece yarısından sonra saniyede eriyen enerji
const HUNGER := 0.09

static func energy_pct() -> float: return 100.0 * float(GameState.s["energy"]) / maxf(1.0, float(GameState.s["maxEnergy"]))
static func hunger_pct() -> float: return float(GameState.s["hunger"])
static func lowest() -> float: return minf(energy_pct(), hunger_pct())
static func is_fainting() -> bool: return not GameState.s.is_empty() and lowest() <= 0.0
## Bayılmaya kalan süre, saniye
static func left() -> float: return float(GameState.s.get("faintLeft", GRACE))

static func tick(delta: float) -> void:
	var s: Dictionary = GameState.s
	s["hunger"] = maxf(0.0, float(s["hunger"]) - delta * HUNGER)
	if float(s["timeMinutes"]) >= MIDNIGHT: s["energy"] = maxf(0.0, float(s["energy"]) - delta * TIRED)
	_warn("energy", energy_pct()); _warn("hunger", hunger_pct())
	if not is_fainting(): s["faintLeft"] = GRACE; return
	var was: float = left()
	s["faintLeft"] = was - delta
	if ceilf(was) != ceilf(was - delta) and was - delta < 10.0: RetroAudio.heartbeat()
	if float(s["faintLeft"]) <= 0.0: s["faintLeft"] = GRACE; Sim.faint("energy" if energy_pct() <= 0.0 else "hunger")

## Her eşikte bir kez uyarır; değer yükselince uyarı yeniden kurulur.
static func _warn(what: String, pct: float) -> void:
	var seen: Dictionary = GameState.s.get_or_add("vitalWarn", {})
	var now: int = 3 if pct <= 0.0 else (2 if pct <= CRITICAL else (1 if pct <= LOW else 0))
	var was: int = int(seen.get(what, 0))
	seen[what] = now if now > was or pct > LOW + 5.0 else was
	if now <= was: return
	RetroAudio.warning()
	GameState.notify({
		"energy1": "Enerjin azaldı. Çay iç, bir şeyler ye ya da uyu.", "energy2": "Ayakta zor duruyorsun! Enerjin bitmek üzere.", "energy3": "Enerjin bitti! Hemen bir şey ye, iç ya da uyu.",
		"hunger1": "Karnın acıktı. Bir şeyler yesen iyi olur.", "hunger2": "Açlıktan başın dönüyor! Hemen bir şeyler ye.", "hunger3": "Açlıktan bayılmak üzeresin! Hemen bir şeyler ye."
	}[what + str(now)], "warn" if now < 3 else "bad")
