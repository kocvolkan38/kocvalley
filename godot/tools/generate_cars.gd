extends "res://tools/pixel_kit.gd"
## Bütün arabalar: üstten (v_*) ve yandan (vs_*) görünüş, 80x48 ve 80x36 sanat pikseli, burun sağda.
## İki görünüş aynı ölçü listesinden çizilir; cam ve kaput yerleri birbirini tutar.
## v_*_m / vs_*_m maskeleri boyanan pikselleri işaretler: PixelArt.vehicle_tex oyun içinde tam renge boyar.
## Çalıştır: godot --headless --path godot -s tools/generate_cars.gd

const INK := Color("#23150e")
const TIRE := Color("#1b1c24")
const STEEL := Color("#aab2be")
const GLASS := Color("#25465f")
const SHINE := Color("#8fd0e4")
const LAMP := Color("#fff2b8")
const STOP := Color("#d8302a")
const AMBER := Color("#f09a2c")
const BLACK := Color("#2a2c36")
const CARBON := Color("#30333f")
const GY := 34            ## yan görünüşte yer çizgisi

var mk: Image             ## boya maskesi: R = gölge (-1..1 -> 0..1)
var base: Color

# s: yan siluet (arkadan burna)   g: cam [arka taban, arka tavan, ön tavan, ön taban, bel y, tavan y]
# w: teker merkezleri   d: kapı çizgileri   hw: yarı en (üstten)   nose/tail: köşe yuvarlaklığı
# l: far   tl: stop   fx: ayrıntılar   lv: [desen, renk, renk2]   rim: [jant, renk]
const CARS := {
	"dogan_mint": {"c": "#a8242c", "s": [[4, 19], [5, 16], [16, 16], [20, 8], [47, 8], [54, 16], [73, 17], [75, 19]], "g": [16, 20, 47, 54, 16, 8], "w": [18, 62], "d": [25, 38, 52], "hw": 14.5, "nose": 1, "tail": 1, "l": "square", "tl": "tofas", "fx": ["tofas", "tofas_sedan", "blackbump", "strip", "grille", "hoodribs", "antenna", "chromewin", "slx"], "rim": ["slx", "#d6dbe2"]},
	"dogan_mid": {"c": "#a8242c", "s": [[4, 19], [5, 16], [16, 16], [20, 8], [47, 8], [54, 16], [73, 17], [75, 19]], "g": [16, 20, 47, 54, 16, 8], "w": [18, 62], "d": [25, 38, 52], "hw": 14.5, "nose": 1, "tail": 1, "l": "square", "tl": "tofas", "fx": ["tofas", "tofas_sedan", "blackbump", "strip", "grille", "hoodribs", "primer", "chromewin"], "rim": ["steel", "#8d95a2"]},
	"dogan_scrap": {"c": "#8f4a3a", "s": [[4, 19], [5, 16], [16, 16], [20, 8], [47, 8], [54, 16], [73, 17], [75, 19]], "g": [16, 20, 47, 54, 16, 8], "w": [18, 62], "d": [25, 38, 52], "hw": 14.5, "nose": 1, "tail": 1, "l": "square", "tl": "tofas", "fx": ["tofas", "tofas_sedan", "blackbump", "grille", "rust", "nohood", "flat"], "rim": ["steel", "#6b5a4c"]},
	"sahin": {"c": "#e9e6dc", "s": [[4, 19], [5, 16], [16, 16], [20, 8], [47, 8], [54, 16], [73, 17], [75, 19]], "g": [16, 20, 47, 54, 16, 8], "w": [18, 62], "d": [25, 38, 52], "hw": 14.5, "nose": 1, "tail": 1, "l": "square", "tl": "tofas", "fx": ["tofas", "tofas_sedan", "blackbump", "strip", "grille", "hoodribs", "chromewin", "low"], "rim": ["cover", "#dfe3e8"]},
	"kartal": {"c": "#2b5a8a", "s": [[4, 19], [5, 16], [7, 8], [47, 8], [54, 16], [73, 17], [75, 19]], "g": [6, 8, 47, 54, 16, 8], "w": [18, 62], "d": [23, 38, 52], "hw": 14.5, "nose": 1, "tail": 1, "l": "square", "tl": "kartal", "fx": ["tofas", "tofas_wagon", "blackbump", "strip", "grille", "hoodribs", "chromewin", "rack"], "rim": ["steel", "#aab2be"]},
	"taxi": {"c": "#f2bd2a", "s": [[4, 20], [5, 18], [20, 17], [27, 9], [46, 8], [55, 17], [73, 19], [75, 22]], "g": [21, 27, 46, 55, 17, 8], "w": [18, 62], "d": [28, 41, 54], "hw": 15.0, "nose": 4, "tail": 3, "l": "square", "tl": "wide", "fx": ["taxi", "blackbump", "strip"], "rim": ["cover", "#c9ced8"]},
	"sedan": {"c": "#9aa8b8", "s": [[4, 20], [6, 17], [19, 16], [28, 8], [45, 8], [55, 16], [72, 18], [75, 21]], "g": [20, 28, 45, 55, 16, 8], "w": [18, 62], "d": [28, 41, 54], "hw": 15.0, "nose": 5, "tail": 4, "l": "sweep", "tl": "wide", "fx": ["strip"], "rim": ["five", "#c9ced8"]},
	"hatchback": {"c": "#6fa0c8", "s": [[9, 20], [10, 16], [16, 8], [43, 8], [53, 16], [68, 18], [71, 21]], "g": [11, 17, 43, 53, 16, 8], "w": [19, 59], "d": [30, 52], "hw": 14.0, "nose": 5, "tail": 3, "l": "round2", "tl": "tall", "fx": ["blackbump", "strip"], "rim": ["cover", "#dfe3e8"]},
	"suv": {"c": "#4a7a52", "s": [[3, 19], [5, 14], [9, 4], [46, 4], [54, 14], [73, 16], [76, 19]], "g": [7, 10, 46, 54, 14, 4], "w": [18, 62], "d": [28, 41, 54], "hw": 16.0, "nose": 3, "tail": 2, "l": "square", "tl": "tall", "fx": ["blackbump", "rack", "spare", "tall", "bullbar"], "rim": ["steel", "#aab2be"]},
	"pickup": {"c": "#d8dce2", "s": [[2, 16], [36, 16], [37, 6], [50, 6], [57, 15], [74, 17], [77, 20]], "g": [37, 39, 50, 57, 15, 6], "w": [17, 63], "d": [38, 56], "hw": 16.0, "nose": 3, "tail": 1, "l": "square", "tl": "tall", "fx": ["blackbump", "bed", "tall"], "rim": ["steel", "#aab2be"]},
	"van": {"c": "#eceff2", "s": [[3, 18], [4, 3], [52, 3], [64, 13], [74, 17], [76, 20]], "g": [46, 47, 53, 64, 13, 4], "w": [18, 63], "d": [28, 46, 62], "hw": 16.5, "nose": 4, "tail": 1, "l": "square", "tl": "tall", "fx": ["blackbump", "cargo", "tall"], "rim": ["steel", "#aab2be"]},
	"dolmus": {"c": "#f0c63a", "s": [[2, 18], [3, 2], [60, 2], [69, 13], [75, 17], [77, 20]], "g": [5, 5, 60, 69, 13, 4], "w": [18, 63], "d": [18, 31, 44, 56], "hw": 16.5, "nose": 3, "tail": 1, "l": "square", "tl": "tall", "fx": ["blackbump", "rack", "tall", "dolmus"], "rim": ["cover", "#dfe3e8"]},
	"sport": {"c": "#d8302a", "s": [[4, 20], [6, 16], [18, 15], [30, 9], [41, 9], [54, 17], [70, 19], [75, 23]], "g": [19, 30, 41, 54, 16, 9], "w": [18, 62], "d": [33, 53], "hw": 15.5, "nose": 8, "tail": 4, "l": "popup", "tl": "round", "fx": ["skirt", "scoop", "ducktail"], "lv": ["slash", "#f4f0e6", "#23150e"], "rim": ["five", "#e6e9ee"]},
	"classic_coupe": {"c": "#2f6fa8", "s": [[2, 20], [3, 17], [18, 16], [29, 9], [41, 9], [48, 17], [75, 18], [77, 21]], "g": [19, 29, 41, 48, 17, 9], "w": [17, 63], "d": [32, 48], "hw": 15.5, "nose": 1, "tail": 1, "l": "round4", "tl": "wide", "fx": ["chromebump", "grille", "longhood", "louver"], "lv": ["race", "#f4f0e6", ""], "rim": ["mag", "#c9ced8"]},
	"tuner_charger": {"c": "#24252d", "s": [[1, 19], [2, 16], [14, 15], [28, 9], [41, 9], [49, 16], [76, 17], [78, 20]], "g": [16, 29, 41, 49, 16, 9], "w": [17, 63], "d": [31, 48], "hw": 16.0, "nose": 1, "tail": 1, "l": "hidden", "tl": "wide", "fx": ["chromebump", "grille", "longhood", "blower", "buttress"], "lv": ["tail", "#c43c30", ""], "rim": ["mag", "#d6dbe2"]},
	"peugeot_206": {"c": "#2c6eb5", "s": [[9, 20], [10, 15], [17, 8], [41, 8], [55, 17], [68, 20], [72, 24]], "g": [11, 18, 41, 55, 15, 8], "w": [19, 60], "d": [31, 53], "hw": 15.0, "nose": 9, "tail": 4, "l": "cat", "tl": "tall", "fx": ["skirt", "roofspoiler", "bigexhaust"], "lv": ["tribal", "#dfe8f4", "#12305c"], "rim": ["five", "#e6e9ee"]},
	"tuner_golf": {"c": "#23272f", "s": [[8, 20], [9, 16], [15, 8], [43, 8], [52, 16], [69, 18], [72, 21]], "g": [10, 16, 43, 52, 16, 8], "w": [19, 60], "d": [30, 51], "hw": 14.8, "nose": 3, "tail": 2, "l": "round4", "tl": "tall", "fx": ["skirt", "roofspoiler", "redline", "grille", "low"], "rim": ["mesh", "#e0b04a"]},
	"tuner_civic": {"c": "#f2f0e8", "s": [[8, 20], [9, 16], [18, 8], [40, 8], [53, 17], [69, 19], [72, 23]], "g": [10, 19, 40, 53, 16, 8], "w": [18, 60], "d": [31, 52], "hw": 14.8, "nose": 6, "tail": 3, "l": "square", "tl": "tall", "fx": ["skirt", "roofspoiler", "carbon", "bigexhaust", "low"], "lv": ["slash", "#d8302a", "#23150e"], "rim": ["six", "#f4f0e6"]},
	"tuner_integra": {"c": "#e8b62c", "s": [[5, 20], [6, 16], [13, 15], [26, 8], [39, 8], [54, 17], [70, 20], [74, 24]], "g": [14, 26, 39, 54, 16, 8], "w": [18, 61], "d": [32, 53], "hw": 14.8, "nose": 8, "tail": 4, "l": "round4", "tl": "wide", "fx": ["skirt", "wing", "carbon", "bigexhaust", "low"], "lv": ["tribal", "#23150e", "#c43c30"], "rim": ["six", "#f4f0e6"]},
	"tuner_ae86": {"c": "#f2f0e8", "s": [[6, 20], [7, 17], [13, 16], [24, 9], [39, 9], [49, 17], [70, 18], [73, 21]], "g": [14, 24, 39, 49, 17, 9], "w": [18, 61], "d": [30, 48], "hw": 14.0, "nose": 2, "tail": 2, "l": "popup", "tl": "wide", "fx": ["blackbump", "panda", "fog", "low"], "rim": ["steel4", "#c9ced8"]},
	"tuner_e36": {"c": "#6b3ea8", "s": [[4, 20], [6, 17], [18, 16], [28, 9], [41, 9], [52, 17], [71, 19], [75, 22]], "g": [19, 28, 41, 52, 16, 9], "w": [18, 62], "d": [31, 51], "hw": 15.0, "nose": 4, "tail": 3, "l": "round4", "tl": "wide", "fx": ["skirt", "wing", "kidney", "low", "bigexhaust"], "lv": ["flame", "#e6dcff", "#3a1c66"], "rim": ["mesh", "#e0b04a"]},
	"tuner_s15": {"c": "#f5d138", "s": [[4, 20], [6, 16], [17, 15], [28, 8], [40, 8], [54, 17], [70, 20], [75, 24]], "g": [18, 28, 40, 54, 16, 8], "w": [18, 62], "d": [32, 53], "hw": 15.4, "nose": 9, "tail": 5, "l": "cat", "tl": "wide", "fx": ["skirt", "wing", "vents", "intercooler", "low", "bigexhaust"], "lv": ["tribal", "#23150e", "#2c6bd9"], "rim": ["six", "#5a5f6c"]},
	"tuner_evo": {"c": "#f0f3f7", "s": [[4, 20], [6, 16], [18, 15], [28, 7], [44, 7], [54, 16], [72, 18], [75, 21]], "g": [19, 28, 44, 54, 15, 7], "w": [18, 62], "d": [28, 41, 53], "hw": 15.6, "nose": 4, "tail": 3, "l": "sweep", "tl": "wide", "fx": ["skirt", "bigwing", "vents", "intercooler", "fog", "flare"], "lv": ["rally", "#d8302a", "#23150e"], "rim": ["six", "#f4f0e6"]},
	"tuner_wrx": {"c": "#2350b8", "s": [[4, 20], [6, 16], [18, 15], [28, 7], [44, 7], [54, 16], [72, 18], [75, 21]], "g": [19, 28, 44, 54, 15, 7], "w": [18, 62], "d": [28, 41, 53], "hw": 15.4, "nose": 6, "tail": 3, "l": "bug", "tl": "wide", "fx": ["skirt", "bigwing", "scoop", "fog", "flare"], "lv": ["swoosh", "#f5d138", ""], "rim": ["six", "#e0b04a"]},
	"tuner_rx7": {"c": "#d9342b", "s": [[5, 21], [7, 17], [17, 15], [29, 9], [40, 9], [54, 18], [69, 20], [75, 25]], "g": [18, 30, 40, 54, 17, 9], "w": [18, 62], "d": [34, 53], "hw": 15.8, "nose": 12, "tail": 8, "l": "popup", "tl": "round", "fx": ["skirt", "wing", "vents", "low", "bigexhaust"], "lv": ["slash", "#23150e", "#f4f0e6"], "rim": ["five", "#e6e9ee"]},
	"tuner_eclipse": {"c": "#4fae3a", "s": [[4, 21], [6, 16], [15, 15], [28, 8], [38, 8], [54, 18], [70, 21], [75, 25]], "g": [16, 28, 38, 54, 16, 8], "w": [18, 61], "d": [32, 53], "hw": 15.6, "nose": 11, "tail": 7, "l": "cat", "tl": "wide", "fx": ["skirt", "wing", "carbon", "low", "bigexhaust", "sunroof"], "lv": ["tribal", "#e8f0f4", "#1f5fa8"], "rim": ["five", "#e6e9ee"]},
	"tuner_s2000": {"c": "#e2508a", "s": [[5, 20], [7, 16], [19, 16], [26, 9], [37, 9], [47, 17], [70, 19], [75, 23]], "g": [20, 26, 37, 47, 16, 9], "w": [18, 62], "d": [30, 47], "hw": 15.2, "nose": 7, "tail": 5, "l": "cat", "tl": "round", "fx": ["skirt", "wing", "softtop", "low", "longhood", "bigexhaust"], "lv": ["swoosh", "#f4f0e6", "#8fd0e4"], "rim": ["mesh", "#e6e9ee"]},
	"tuner_supra": {"c": "#f06c24", "s": [[3, 21], [5, 16], [15, 15], [27, 8], [38, 8], [53, 17], [70, 20], [76, 25]], "g": [16, 28, 38, 53, 16, 8], "w": [18, 62], "d": [32, 52], "hw": 16.2, "nose": 11, "tail": 7, "l": "cat", "tl": "round", "fx": ["skirt", "hoop", "vents", "intercooler", "low", "bigexhaust", "targa"], "lv": ["tribal", "#e8f0f4", "#3a8a4a"], "rim": ["five", "#e6e9ee"]},
	"tuner_skyline": {"c": "#c4cad4", "s": [[3, 20], [5, 16], [18, 15], [28, 8], [42, 8], [54, 17], [73, 19], [76, 22]], "g": [19, 28, 42, 54, 16, 8], "w": [18, 63], "d": [32, 53], "hw": 16.2, "nose": 3, "tail": 3, "l": "sweep", "tl": "quad", "fx": ["skirt", "bigwing", "vents", "intercooler", "flare", "bigexhaust"], "lv": ["race", "#2456d6", "wide"], "rim": ["six", "#5a5f6c"]}
}
## Pro drag gövdeleri: aynı arabanın dev arka lastikli, kompresörlü hali
const STRIP := [["dogan", "dogan_mint", ""], ["yildiz", "classic_coupe", "#1f7a6a"], ["civic", "tuner_civic", ""], ["e36", "tuner_e36", "#e8b62c"], ["s15", "tuner_s15", ""], ["rx7", "tuner_rx7", "#5a86c4"], ["supra", "tuner_supra", ""], ["skyline", "tuner_skyline", ""]]

func _init() -> void:
	for id in CARS: _both(id, CARS[id], false)
	for q in STRIP:
		var o: Dictionary = CARS[q[1]].duplicate(true)
		if q[2] != "": o["c"] = q[2]
		_both("drag_" + q[0], o, true)
	_scooter()
	print("ARABALAR TAMAM ", CARS.size())
	quit()

func _both(id: String, o: Dictionary, drag: bool) -> void:
	base = Color(str(o["c"]))
	_top(o, drag); _save("v_" + id)
	_side(o, drag); _outline()
	if "antenna" in o["fx"]: for k in range(7): im.set_pixel(int(o["g"][1]) + 2 - k / 2, int(o["g"][5]) - 2 - k, INK)
	im.save_png(DIR + "vs_" + id + ".png"); mk.save_png(DIR + "vs_" + id + "_m.png")

func _save(n: String) -> void:
	_outline()
	im.save_png(DIR + n + ".png"); mk.save_png(DIR + n + "_m.png")

func start(w: int, h: int) -> void: new_im(w, h); mk = Image.create(w, h, false, Image.FORMAT_RGBA8)

## Boyanan piksel: s > 0 aydınlık, s < 0 gölge
func C(x: int, y: int, s: float) -> void:
	if x < 0 or y < 0 or x >= im.get_width() or y >= im.get_height(): return
	im.set_pixel(x, y, up(base, s) if s > 0.0 else dn(base, -s)); mk.set_pixel(x, y, Color(s * 0.5 + 0.5, 0, 0, 1))
func CR(x: int, y: int, w: int, h: int, s: float) -> void: for yy in range(y, y + h): for xx in range(x, x + w): C(xx, yy, s)
func P(x: int, y: int, c: Color) -> void:
	super.P(x, y, c)
	if mk == null or x < 0 or y < 0 or x >= mk.get_width() or y >= mk.get_height(): return
	if c.a > 0.6: mk.set_pixel(x, y, Color(0, 0, 0, 0))
	elif mk.get_pixel(x, y).a > 0.5: mk.set_pixel(x, y, Color(clampf(mk.get_pixel(x, y).r + (c.a * 0.4 if c.v > 0.5 else -c.a * 0.4), 0.0, 1.0), 0, 0, 1))
## Yalnız boyalı yere basar (desenler camı ve lastiği örtmesin)
func D(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < mk.get_width() and y < mk.get_height() and mk.get_pixel(x, y).a > 0.5:
		var s: float = mk.get_pixel(x, y).r * 2.0 - 1.0
		P(x, y, up(c, s * 0.7) if s > 0.0 else dn(c, -s))

static func line_y(pts: Array, x: float) -> float:
	for i in range(pts.size() - 1):
		if x <= pts[i + 1][0]: return lerpf(pts[i][1], pts[i + 1][1], clampf((x - pts[i][0]) / maxf(0.01, pts[i + 1][0] - pts[i][0]), 0.0, 1.0))
	return pts[-1][1]

# --- Desenler ---------------------------------------------------------------
## u: 0 arka - 1 burun, v: 0 omuz/orta - 1 etek/kenar. Dönüş: 0 yok, 1 ana renk, 2 ikinci renk
func _deco(kind: String, u: float, v: float, top: bool) -> int:
	match kind:
		"tribal":
			var a: float = 0.42 + 0.22 * sin(u * 9.0 + 0.6); var t: float = 0.20 * (1.0 - absf(u * 2.0 - 1.0)) + 0.05 * sin(u * 34.0)
			if u > 0.08 and u < 0.93 and absf(v - a) < t: return 1
			if u > 0.18 and u < 0.80 and absf(v - a - 0.26) < t * 0.42: return 2
		"flame":
			var e: float = 0.95 - 0.62 * absf(sin(v * 7.2 + 0.5)) - 0.12 * v
			if u > e: return 1 if u > e + 0.07 else 2
		"slash":
			var k: float = u + v * 0.22
			if (k > 0.30 and k < 0.40) or (k > 0.43 and k < 0.47): return 1
			if k > 0.50 and k < 0.525: return 2
		"rally":
			if v > 0.62 and u < 0.86: return 1
			if v > 0.52 and v <= 0.62 and u < 0.90: return 2
			if top and v < 0.16 and u > 0.7: return 1
		"swoosh":
			var c: float = 0.86 - u * 0.66
			if u > 0.08 and u < 0.90 and absf(v - c) < 0.13 * (1.0 - u * 0.6): return 1
			if u > 0.20 and u < 0.84 and absf(v - c - 0.24) < 0.05: return 2
		"race": if top and v > 0.16 and v < 0.44: return 1
		"tail": if u > 0.075 and u < 0.15: return 1
	return 0

# --- Üstten görünüş -----------------------------------------------------------
func _top(o: Dictionary, drag: bool) -> void:
	start(80, 48)
	var s: Array = o["s"]; var g: Array = o["g"]; var fx: Array = o["fx"]; var x0: int = int(s[0][0]); var x1: int = int(s[-1][0]) + 1
	var H: float = o["hw"]; var cy: float = 23.5
	var half := func(x: int) -> float: # gövde yarı eni
		var h: float = H
		var a: float = float(x - x0); var b: float = float(x1 - x)
		var n: float = float(o["nose"]) + 1.0; var t: float = float(o["tail"]) + 1.0
		if b < n: h -= (1.0 - sqrt(maxf(0.0, 1.0 - pow(1.0 - b / n, 2.0)))) * minf(9.0, 1.5 + float(o["nose"]) * 0.55)
		if a < t: h -= (1.0 - sqrt(maxf(0.0, 1.0 - pow(1.0 - a / t, 2.0)))) * minf(6.0, 1.5 + float(o["tail"]) * 0.5)
		if not "tall" in fx: h -= 0.9 * clampf(1.0 - absf(x - 40.0) / 16.0, 0.0, 1.0) # bel daralır
		return h
	# yere düşen gölge ve lastikler
	for x in range(x0 + 1, x1): var h: float = half.call(x); R(x, int(cy - h) + 3, 1, int(h * 2.0) + 1, Color(0.07, 0.04, 0.05, 0.30))
	for i in range(2):
		var wx: int = o["w"][i]
		if drag:
			for sd in [-1, 1]:
				var hh: int = 11 if i == 0 else 4; var ww: int = 21 if i == 0 else 11; var yy: int = 1 if sd < 0 else 47 - hh
				if i == 1: yy = 7 if sd < 0 else 37
				R(wx - ww / 2, yy, ww, hh, TIRE); for k in range(wx - ww / 2 + 1, wx + ww / 2, 3): R(k, yy, 1, hh, Color("#363946"))
				if i == 0: R(wx - 6, yy + (2 if sd < 0 else hh - 3), 12, 1, Color("#f4f0e6"))
		else:
			var out: float = H + (0.9 if "flare" in fx or "skirt" in fx else 0.2) + (0.6 if "tall" in fx else 0.0)
			R(wx - 5, int(cy - out), 11, int(out * 2.0) + 1, TIRE); for k in range(wx - 4, wx + 6, 3): R(k, int(cy - out), 1, int(out * 2.0) + 1, Color("#3a3d4a"))
	# gövde
	for x in range(x0, x1):
		var h: float = half.call(x)
		for y in range(int(ceil(cy - h)), int(floor(cy + h)) + 1):
			var v: float = absf(y - cy) / h; var sh: float = 0.0
			if h - absf(y - cy) < 1.0: sh = -0.42
			elif v > 0.84: sh = -0.20
			elif v > 0.74: sh = 0.34
			elif x > g[3]: sh = 0.10 if v < 0.5 else 0.03
			else: sh = 0.06
			if x >= x1 - 2 or x <= x0 + 1: sh -= 0.16
			C(x, y, sh)
	# desen
	if o.has("lv"):
		var lv: Array = o["lv"]; var wide: bool = lv[2] == "wide"
		for x in range(x0 + 1, x1 - 1):
			for y in range(48):
				var v: float = absf(y - cy) / H
				var q: int = _deco(lv[0], float(x - x0) / (x1 - x0), v * (0.74 if wide else 1.0), true)
				if q == 1: D(x, y, Color(str(lv[1])))
				elif q == 2 and not wide and str(lv[2]) != "": D(x, y, Color(str(lv[2])))
	if "panda" in fx: for x in range(x0, x1): for y in range(48): if absf(y - cy) / H > 0.84: D(x, y, BLACK)
	# kaput ve bagaj çizgileri
	var gw: float = H - 2.4; var rw: float = H - (4.6 if not "tall" in fx else 3.0)
	if not "cargo" in fx and not "dolmus" in fx:
		for y in range(int(cy - gw + 1), int(cy + gw)): _line(x1 - 4, y); if g[0] - x0 > 6: _line(x0 + 4, y)
		for sd in [-1, 1]:
			for x in range(int(g[3]) + 1, x1 - 4): _line(x, int(round(cy + sd * (gw - 0.8 - (x - g[3]) * 0.05))))
			if "hoodribs" in fx: for x in range(int(g[3]) + 3, x1 - 5): C(x, int(cy + sd * 5.0 + 0.5), 0.40); C(x, int(cy + sd * 5.0 + 0.5) + 1, -0.22)
	# camlar: ön, arka, yan
	var ws: int = int(g[3]); var rf: int = int(g[2]); var rb: int = int(g[1]); var rg: int = int(g[0])
	for x in range(rg, ws + 1):
		var e: float # bu sütunda cam kabuğunun yarı eni
		if x < rb: e = lerpf(gw, rw, float(x - rg) / maxf(1.0, rb - rg))
		elif x > rf: e = lerpf(rw, gw, float(x - rf) / maxf(1.0, ws - rf))
		else: e = gw - 0.4
		for y in range(int(ceil(cy - e)), int(floor(cy + e)) + 1):
			var d: float = absf(y - cy); var bow: float = pow(d / gw, 2.0) * 2.0 # cam ortada öne kavisli
			if x > rf + 1 - bow and x <= ws - bow:
				P(x, y, GLASS if x < ws - 1 - bow else dn(GLASS, 0.3))
			elif x > ws - bow: C(x, y, 0.02)
			elif x < rb - 1 and x >= rg: P(x, y, dn(GLASS, 0.18))
			elif d > rw: P(x, y, dn(GLASS, 0.10))
			else: C(x, y, 0.26 if d < rw - 1.4 else 0.10)
	for sd in [-1, 1]:
		for dx in o["d"]: if dx < rf + 2: for k in range(3): C(int(dx), int(round(cy + sd * (rw + k))), 0.0)
		for x in range(rf + 1, ws + 1): C(x, int(round(cy + sd * lerpf(rw, gw, float(x - rf) / maxf(1.0, ws - rf)))), 0.18) # ön direk
		for x in range(rg, rb): C(x, int(round(cy + sd * lerpf(gw, rw, float(x - rg) / maxf(1.0, rb - rg)))), 0.12)
	for k in range(5): P(rf + 3 + k / 2, int(cy - 7) + k, SHINE); P(rf + 4 + k / 2, int(cy - 7) + k, SHINE) # yansıma
	for k in range(3): P(rf + 4 + k / 2, int(cy + 3) + k, Color(SHINE, 0.55))
	if ws - 1 > rf + 3: for k in range(5): P(ws - 2, int(cy) - 1 + k, INK); P(ws - 2, int(cy) - 8 + k, INK) # silecek
	_lights_top(o, x0, x1, half, cy)
	_parts_top(o, x0, x1, H, cy, rw)
	for sd in [-1, 1]: # aynalar
		var my: int = int(round(cy + sd * (H + 1.0))); CR(ws - 5, my - (1 if sd < 0 else 0), 3, 2, 0.14 if sd < 0 else -0.12)
	if drag:
		R(0, 20, x0 + 2, 1, STEEL); R(0, 27, x0 + 2, 1, STEEL); R(0, 18, 3, 4, TIRE); R(0, 26, 3, 4, TIRE); R(x0 - 1, 21, 5, 6, Color("#e0a92f"))
		_blower(int((ws + x1) / 2), 24)

func _line(x: int, y: int) -> void: if x >= 0 and mk.get_pixel(x, y).a > 0.5: C(x, y, -0.36)

func _blower(cx: int, cy: int) -> void:
	R(cx - 7, cy - 6, 14, 12, Color("#6b7380")); R(cx - 6, cy - 5, 12, 10, STEEL); for k in range(cx - 5, cx + 6, 2): R(k, cy - 5, 1, 10, Color("#7a828f"))
	R(cx - 4, cy - 4, 8, 8, Color("#c8382c")); R(cx - 3, cy - 3, 6, 3, INK); R(cx - 3, cy + 1, 6, 3, INK); R(cx - 2, cy - 2, 4, 1, AMBER); R(cx - 2, cy + 2, 4, 1, AMBER)
	for k in range(4): R(cx - 6 + k * 4, cy - 8, 1, 2, Color("#c9743a")); R(cx - 6 + k * 4, cy + 6, 1, 2, Color("#c9743a"))

func _lights_top(o: Dictionary, x0: int, x1: int, half: Callable, cy: float) -> void:
	for sd in [-1, 1]:
		var fy: int = int(round(cy + sd * (float(half.call(x1 - 3)) - 2.6))); var f := func(dx: int, dy: int, w: int, h: int, c: Color) -> void: R(x1 - dx, fy + (dy if sd > 0 else -dy - h + 1), w, h, c)
		match str(o["l"]):
			"square": f.call(3, -3, 2, 5, LAMP); f.call(3, 2, 2, 1, AMBER); f.call(4, -3, 1, 6, dn(base, 0.4))
			"round4": f.call(3, -4, 2, 2, LAMP); f.call(3, -1, 2, 2, LAMP); f.call(3, 2, 2, 1, AMBER)
			"round2", "bug": f.call(4, -2, 3, 4, LAMP); f.call(3, 2, 2, 1, AMBER)
			"sweep": f.call(4, -3, 2, 6, LAMP); f.call(6, 0, 2, 3, up(LAMP, 0.4))
			"cat": f.call(5, -2, 3, 4, LAMP); f.call(8, 0, 3, 3, up(LAMP, 0.3)); f.call(10, 1, 2, 1, LAMP)
			"popup": for k in range(5): f.call(9, -3 + k, 1, 1, dn(base, 0.45)); f.call(4, -3 + k, 1, 1, dn(base, 0.45))
		if str(o["l"]) == "popup": f.call(3, -2, 2, 3, AMBER)
		var ry: int = int(round(cy + sd * (float(half.call(x0 + 2)) - 2.0))); var t := func(dy: int, h: int, w: int = 2) -> void: R(x0, ry + (dy if sd > 0 else -dy - h + 1), w, h, STOP)
		match str(o["tl"]):
			"wide": t.call(-4, 6)
			"tofas":
				# Tofaş Doğan/Şahin ikonik geniş yatay 3 bölmeli arka stop (dış sinyal, kırmızı stop, iç geri vites)
				R(x0, ry + (1 if sd > 0 else -2), 2, 2, AMBER)
				R(x0, ry + (-3 if sd > 0 else -1), 2, 4, STOP)
				R(x0, ry + (-5 if sd > 0 else 3), 2, 2, Color("#f4f0e6"))
			"kartal":
				# Tofaş Kartal SLX dikey köşe stopları + arka silecek izi
				R(x0, ry + (-1 if sd > 0 else -2), 2, 4, STOP)
				R(x0, ry + (2 if sd > 0 else -3), 2, 1, AMBER)
			"tall": t.call(-1, 3)
			"round": t.call(-4, 2); t.call(-1, 2)
			"quad": t.call(-6, 3); t.call(-2, 3)

func _parts_top(o: Dictionary, x0: int, x1: int, H: float, cy: float, rw: float) -> void:
	var fx: Array = o["fx"]; var g: Array = o["g"]; var c: int = int(cy); var hx: int = int((g[3] + x1) / 2.0)
	if "blackbump" in fx: for y in range(48): _bump(x0, x1, y, BLACK)
	if "chromebump" in fx: for y in range(48): _bump(x0, x1, y, Color("#d6dbe2"))
	if "grille" in fx: R(x1 - 2, c - 6, 1, 14, INK); if "tofas" in fx: R(x1 - 3, c - 7, 1, 16, Color("#d6dbe2")); R(x1 - 3, c, 1, 2, STOP)
	if "tofas_sedan" in fx:
		# Doğan/Şahin arka bagaj kapağı üst köşe çizgisi ve orta plaka/SLX siyah paneli
		R(x0 + 2, c - 6, 1, 14, Color("#26262f") if "slx" in fx else dn(base, 0.35))
		if "slx" in fx: R(x0, c - 5, 2, 12, Color("#26262f")); R(x0 + 1, c - 3, 1, 8, Color("#e6e9ee"))
	if "tofas_wagon" in fx:
		# Kartal arka bagaj camı sileceği
		R(x0 + 3, c - 1, 2, 5, INK)
	if "kidney" in fx: R(x1 - 2, c - 3, 2, 3, INK); R(x1 - 2, c + 1, 2, 3, INK)
	if "intercooler" in fx: R(x1 - 2, c - 6, 2, 13, Color("#7a828f")); for k in range(-6, 7, 2): P(x1 - 2, c + k, STEEL)
	if "carbon" in fx: for x in range(int(g[3]) + 1, x1 - 5): for y in range(c - 10, c + 12): if mk.get_pixel(x, y).a > 0.5 or absf(y - cy) < H - 4.0: P(x, y, CARBON if (x / 2 + y / 2) % 2 == 0 else up(CARBON, 0.08))
	if "vents" in fx: for sd in [-1, 1]: R(hx - 3, c + (4 if sd > 0 else -6), 7, 3, INK); R(hx - 2, c + (5 if sd > 0 else -5), 5, 1, Color("#5a5f6c"))
	if "scoop" in fx: CR(hx - 4, c - 3, 8, 8, 0.24); R(hx + 3, c - 3, 2, 8, INK); CR(hx - 4, c - 3, 8, 1, 0.45)
	if "blower" in fx: _blower(hx - 1, c + 1)
	if "sunroof" in fx: R(int(g[2]) - 7, c - 4, 6, 10, Color("#1f2a36")); P(int(g[2]) - 6, c - 3, SHINE)
	if "targa" in fx: for y in range(c - 9, c + 11): _line(int(g[2]) - 6, y)
	if "softtop" in fx: for x in range(int(g[1]) - 1, int(g[2]) + 1): for y in range(c - int(rw) + 1, c + int(rw) + 1): P(x, y, Color("#2f323d") if x % 4 else Color("#23252e"))
	if "louver" in fx: for k in range(int(g[0]) + 1, int(g[1]) - 1, 2): R(k, c - 7, 1, 16, Color("#14151b"))
	if "rack" in fx: for sd in [-1, 1]: R(int(g[1]) + 2, c + (int(rw) - 1 if sd > 0 else -int(rw) + 2), int(g[2] - g[1]) - 4, 1, BLACK)
	if "rack" in fx: for k in range(int(g[1]) + 5, int(g[2]) - 2, 8): R(k, c - int(rw) + 2, 1, int(rw) * 2 - 2, BLACK)
	if "taxi" in fx: R(33, c - 5, 5, 12, INK); R(34, c - 4, 3, 10, Color("#fff3c4")); for y in range(48): for x in range(x0 + 4, x1 - 4): if absf(y - cy) > H - 3.4 and absf(y - cy) < H - 1.2 and (x / 2 + y) % 2 == 0: D(x, y, INK)
	if "spare" in fx: R(x0 - 2, c - 5, 3, 12, TIRE); R(x0 - 2, c - 1, 2, 4, STEEL)
	if "bullbar" in fx: R(x1 + 1, c - 9, 1, 20, STEEL)
	if "bed" in fx: R(x0 + 2, c - 12, 33, 26, Color("#3b3f4b")); for k in range(-11, 13, 3): R(x0 + 3, c + k, 31, 1, Color("#2c2f3a")); R(x0 + 2, c - 12, 33, 1, INK)
	if "cargo" in fx: for k in range(8, 46, 8): for y in range(c - 12, c + 14): _line(k, y)
	if "dolmus" in fx: R(x1 - 9, c - 9, 2, 20, INK); for x in range(8, 58): D(x, c, Color("#2f6fa8")); D(x, c + 1, Color("#2f6fa8"))
	if "fog" in fx: for k in [-5, 5]: R(x1 - 2, c + k, 2, 3, Color("#ffe28a"))
	if "redline" in fx: R(x1 - 1, c - 8, 1, 17, Color("#d8302a"))
	if "buttress" in fx: for sd in [-1, 1]: for k in range(9): C(int(g[0]) - 2 + k, c + sd * (10 - k / 4) + (1 if sd > 0 else 0), 0.22)
	if "primer" in fx: R(x0 + 6, c + 4, 9, 7, Color("#a8a49a")); R(int(g[3]) + 4, c - 9, 8, 6, Color("#a8a49a"))
	if "nohood" in fx: # motor görünür
		R(int(g[3]) + 1, c - 9, x1 - int(g[3]) - 5, 20, Color("#2b2624")); R(int(g[3]) + 4, c - 5, 9, 12, Color("#77706a")); R(int(g[3]) + 5, c - 3, 7, 3, Color("#a8a49a")); R(int(g[3]) + 13, c + 3, 3, 5, Color("#3a5c70")); R(int(g[3]) + 4, c + 8, 5, 2, Color("#c9743a"))
	if "rust" in fx: rust(x0 + 1, 6, x1 - x0 - 2, 36, 0.24, 7)
	if "antenna" in fx: P(int(g[1]) + 2, c - 5, INK); P(int(g[1]) + 1, c - 5, INK)
	if "bigexhaust" in fx: R(x0 - 2, c + 6, 3, 3, STEEL); P(x0 - 2, c + 7, INK)
	else: R(x0 - 1, c + 7, 2, 2, Color("#5a5f6c"))
	# kanatlar en üstte
	if "ducktail" in fx: CR(x0 + 1, c - 11, 3, 24, 0.30); for y in range(c - 11, c + 13): C(x0 + 4, y, -0.4)
	if "roofspoiler" in fx: CR(int(g[1]) - 4, c - 10, 5, 22, 0.32); for y in range(c - 10, c + 12): C(int(g[1]) - 5, y, -0.45)
	if "wing" in fx or "hoop" in fx or "bigwing" in fx:
		var b: int = 1 if "bigwing" in fx else 0; var h: int = 13 + b
		R(x0 + 4, c - h + 1, 1, h * 2, Color(0.07, 0.04, 0.05, 0.34)); R(x0 + 5, c - h + 1, 1, h * 2, Color(0.07, 0.04, 0.05, 0.2))
		CR(x0, c - h + 1, 4 + b, h * 2, 0.20); for y in range(c - h + 1, c + h + 1): C(x0 + 1, y, 0.46); C(x0 + 3 + b, y, -0.4)
		for sd in [c - h, c + h + 1]: R(x0 - 1, sd, 6 + b, 1, INK if b else dn(base, 0.4))
		if b: for sd in [-6, 6]: R(x0 + 4 + b, c + sd, 2, 1, INK)

func _bump(x0: int, x1: int, y: int, c: Color) -> void:
	for x in [x0, x0 + 1, x1 - 2, x1 - 1]:
		if mk.get_pixel(x, y).a > 0.5: P(x, y, c if x in [x0, x1 - 1] else up(c, 0.14))

# --- Yandan görünüş -----------------------------------------------------------
func _side(o: Dictionary, drag: bool) -> void:
	start(80, 36)
	var s: Array = o["s"]; var g: Array = o["g"]; var fx: Array = o["fx"]; var x0: int = int(s[0][0]); var x1: int = int(s[-1][0]) + 1
	var tall: bool = "tall" in fx; var sill: int = 27 if tall else (29 if "skirt" in fx or "low" in fx else 28); var belt: int = int(g[4]); var roof: int = int(g[5])
	R(x0 + 2, GY - 1, x1 - x0 - 3, 1, Color(0.07, 0.04, 0.05, 0.5))
	for x in range(x0, x1): # gövde
		var ty: float = line_y(s, x); var bot: int = sill
		if x < x0 + 3: bot = sill - (3 - (x - x0))
		if x > x1 - 4: bot = sill - (3 - (x1 - 1 - x)) / 2
		for y in range(int(round(ty)), bot + 1):
			var sh: float = 0.05
			if y == int(round(ty)): sh = 0.42
			elif y <= belt: sh = 0.14
			elif y == belt + 1: sh = 0.36
			elif y < belt + 5: sh = 0.08
			elif y == belt + 5: sh = -0.14
			elif y < sill - 1: sh = -0.05 if y < sill - 3 else -0.20
			else: sh = -0.40
			C(x, y, sh)
	if o.has("lv"):
		var lv: Array = o["lv"]
		for x in range(x0, x1):
			for y in range(belt, sill + 1):
				var q: int = _deco(lv[0], float(x - x0) / (x1 - x0), float(y - belt) / (sill - belt), false)
				if q == 1: D(x, y, Color(str(lv[1])))
				elif q == 2 and str(lv[2]) != "" and str(lv[2]) != "wide": D(x, y, Color(str(lv[2])))
			if lv[0] == "race": D(x, int(round(line_y(s, x))), Color(str(lv[1])))
			if lv[0] == "tail" and x > x0 + 5 and x < x0 + 11: for y in range(0, sill): D(x, y, Color(str(lv[1])))
	# camlar
	var gl: Array = [[g[0] + 1.5, belt], [g[1] + 0.8, roof + 2], [g[2] - 0.6, roof + 2], [g[3] - 2.0, belt]]
	for x in range(int(g[0]) + 2, int(g[3]) - 1):
		var ty: int = maxi(int(ceil(line_y(gl, x))), int(round(line_y(s, x))) + 2)
		for y in range(ty, belt): P(x, y, up(GLASS, 0.10) if y < ty + 2 else GLASS)
	for q in [int(g[1]) + 3, int(g[2]) - 6]: for k in range(5): for z in [0, 1]: if im.get_pixel(q + 4 - k + z, roof + 3 + k).is_equal_approx(GLASS) or im.get_pixel(q + 4 - k + z, roof + 3 + k).is_equal_approx(up(GLASS, 0.10)): P(q + 4 - k + z, roof + 3 + k, SHINE)
	for dx in o["d"]: # direkler ve kapı kesiği
		var post: bool = int(dx) < int(g[2]) + 1
		if post: for y in range(roof + 1, belt): C(int(dx), y, -0.05); if "chromewin" in fx: P(int(dx), y, INK)
		for y in range(belt + 1, sill - 1): _sline(int(dx), y)
		if int(dx) < int(g[3]) - 3 or dx == o["d"][0]: pass
	for k in range(o["d"].size() - 1): R(int(o["d"][k]) + 2, belt + 2, 3, 1, INK if not "chromewin" in fx else Color("#e6e9ee"))
	if o["d"].size() == 2: R(int(o["d"][0]) + 2, belt + 2, 3, 1, INK)
	if "chromewin" in fx: for x in range(int(g[0]) + 2, int(g[3]) - 1): P(x, belt, Color("#d6dbe2"))
	if "cargo" in fx: for x in range(4, 46): for y in range(5, belt): C(x, y, 0.12 if y > 6 else 0.26)
	if "bed" in fx: R(3, 17, 33, 1, INK); for k in range(8, 34, 7): for y in range(19, 25): _sline(k, y)
	_parts_side(o, x0, x1, belt, roof, sill)
	_lights_side(o, x0, x1, belt)
	for i in range(2):
		var r: float = 6.4 if tall else 5.6
		var wx: int = o["w"][i]
		if drag: r = 8.4 if i == 0 else 4.4
		elif "flat" in fx and i == 0: r = 5.0
		E(wx, GY - r - 0.4 - (0.0 if not drag else 0.0), r + 1.5, r + 1.4, INK) # çamurluk boşluğu
		_side_wheel(wx, GY - r - 0.4, r, o["rim"], "flat" in fx and i == 0)
	if drag:
		R(0, 30, x0 + 6, 1, STEEL); E(2, 32, 2, 2, TIRE); R(x0 - 3, 20, 5, 5, Color("#e0a92f")); R(x0 - 3, 20, 5, 1, up(Color("#e0a92f"), 0.4))
		_blower_side(int((g[3] + x1) / 2), int(line_y(s, (g[3] + x1) / 2)))

func _sline(x: int, y: int) -> void: if mk.get_pixel(x, y).a > 0.5: C(x, y, -0.42)

func _blower_side(cx: int, y: int) -> void:
	R(cx - 6, y - 4, 12, 5, STEEL); for k in range(cx - 5, cx + 6, 2): R(k, y - 3, 1, 4, Color("#7a828f"))
	R(cx - 4, y - 9, 9, 5, Color("#c8382c")); R(cx - 4, y - 9, 9, 1, up(Color("#c8382c"), 0.5)); R(cx + 4, y - 8, 1, 3, INK)
	for k in range(4): R(cx - 6 + k * 3, y + 2, 2, 3, Color("#c9743a"))

func _side_wheel(cx: int, cy: float, r: float, rim: Array, flat: bool) -> void:
	E(cx, cy, r, r, TIRE); if flat: R(cx - 6, GY - 1, 12, 1, TIRE)
	var c := Color(str(rim[1])); var q: float = r - 1.8
	E(cx, cy, q, q, dn(c, 0.62))
	var n: int = {"five": 5, "six": 6, "mesh": 10, "mag": 5, "steel4": 4, "slx": 4}.get(str(rim[0]), 0)
	for y in range(int(cy - q), int(cy + q) + 2):
		for x in range(int(cx - q) - 1, int(cx + q) + 2):
			var p := Vector2(x - cx, y - cy); var d: float = p.length()
			if d > q: continue
			var a: float = fposmod((p.angle() + PI * 0.5) / TAU * maxi(n, 1), 1.0); var on: bool = minf(a, 1.0 - a) * TAU / maxi(n, 1) * d < (0.95 if n < 8 else 0.62)
			if n == 0: # sac jant ya da kapak
				P(x, y, c if d > 1.3 else dn(c, 0.35)); if str(rim[0]) == "steel" and d > q * 0.55 and d < q * 0.85 and int((p.angle() + PI) / TAU * 8.0) % 2 == 0: P(x, y, dn(c, 0.55))
				if str(rim[0]) == "cover" and int((p.angle() + PI) / TAU * 12.0) % 2 == 0 and d > q * 0.5: P(x, y, dn(c, 0.16))
			elif str(rim[0]) == "slx": P(x, y, dn(c, 0.55) if d > 1.4 and d < 2.9 and (absi(x - cx) == 0 or absi(y - int(cy)) == 0) else (up(c, 0.3) if p.y < 0.0 else dn(c, 0.12)))
			elif on or d > q - 0.9: P(x, y, up(c, 0.2) if p.y < 0.0 else c)
	P(cx, int(cy), INK)

func _lights_side(o: Dictionary, x0: int, x1: int, belt: int) -> void:
	var fy: int = int(round(line_y(o["s"], x1 - 3))) + 1
	match str(o["l"]):
		"square": R(x1 - 3, fy, 3, 3, LAMP); R(x1 - 5, fy, 2, 3, AMBER); R(x1 - 6, fy, 1, 3, INK)
		"round4", "round2", "bug": R(x1 - 3, fy, 3, 3, LAMP); P(x1 - 3, fy, dn(base, 0.4)); P(x1 - 3, fy + 2, dn(base, 0.4)); R(x1 - 6, fy + 1, 2, 2, AMBER)
		"sweep": R(x1 - 5, fy, 5, 2, LAMP); R(x1 - 3, fy + 2, 3, 1, LAMP); P(x1 - 6, fy, AMBER)
		"cat": for k in range(7): R(x1 - 9 + k, fy - 2 + k / 2 + (0 if k > 2 else 1), 1, 2 if k > 1 else 1, LAMP)
		"popup": R(x1 - 4, fy + 2, 4, 2, AMBER); for k in range(6): _sline(x1 - 14 + k, int(round(line_y(o["s"], x1 - 14 + k))) + 1)
		"hidden": R(x1 - 2, fy, 2, 4, INK)
	var ry: int = belt + 2
	match str(o["tl"]):
		"tofas":
			# Tofaş Doğan/Şahin yandan görünen köşeli yatay arka stop (üst sinyal, orta kırmızı, alt beyaz geri vites)
			R(x0, ry, 4, 1, AMBER)
			R(x0, ry + 1, 5, 2, STOP)
			R(x0, ry + 3, 3, 1, Color("#f4f0e6"))
			P(x0 + 5, ry + 1, INK); P(x0 + 5, ry + 2, INK)
		"kartal":
			# Tofaş Kartal SLX bagaj kapağı yanında dikey 3 renkli stop
			R(x0, ry - 1, 2, 2, AMBER)
			R(x0, ry + 1, 2, 3, STOP)
			R(x0, ry + 4, 2, 1, Color("#f4f0e6"))
		"wide", "round", "quad": R(x0, ry, 3, 4, STOP); P(x0 + 3, ry + 1, AMBER)
		"tall": R(x0, ry - 1, 2, 7, STOP); R(x0, ry + 2, 2, 1, AMBER)

func _parts_side(o: Dictionary, x0: int, x1: int, belt: int, roof: int, sill: int) -> void:
	var fx: Array = o["fx"]; var g: Array = o["g"]; var s: Array = o["s"]
	for q in [["blackbump", BLACK], ["chromebump", Color("#d6dbe2")]]:
		if q[0] in fx: # tampon gövdeden taşar
			var by: int = sill - 6
			R(x0 - 2, by, 8, 4, q[1]); R(x0 - 2, by, 8, 1, up(q[1], 0.35)); R(x1 - 6, by, 8, 4, q[1]); R(x1 - 6, by, 8, 1, up(q[1], 0.35)); R(x0 - 2, by + 3, 8, 1, dn(q[1], 0.4)); R(x1 - 6, by + 3, 8, 1, dn(q[1], 0.4))
	if "strip" in fx: for x in range(x0 + 6, x1 - 6): D(x, sill - 5, BLACK); D(x, sill - 4, dn(BLACK, 0.3))
	if "tofas" in fx:
		if "tofas_sedan" in fx:
			# Doğan SLX / Şahin (Fiat 131): ince, klasik kutu C sütunu (x=16..22) + arka kapı kelebek camı (x=22..25)!
			# Önce arka C sütununu dar ve doğru eğimli çiz (x=16..21 arası, üstte 20..22 arası)
			for x in range(int(g[0]), int(g[1]) + 3):
				var top_s: int = int(round(line_y(s, x)))
				for y in range(top_s + 1, belt):
					# Arka kapı camına doğru 22'de temiz dikey kesim, C sütunu kalınlığı 3-4 px
					if x <= int(g[1]) + 1 or y <= roof + 1:
						C(x, y, 0.14 if y <= top_s + 2 else 0.04)
			# Arka kapı kelebek camı (x=22..24) + ince siyah bölme çıtası (x=25)
			for x in range(int(g[1]) + 2, int(o["d"][0])):
				for y in range(roof + 2, belt):
					P(x, y, up(GLASS, 0.10) if y < roof + 4 else GLASS)
			for y in range(roof + 2, belt):
				P(int(o["d"][0]), y, INK) # klasik Tofaş arka kapı cam bölme çıtası
			# Tofaş C sütunu üzerindeki ikonik ince siyah havalandırma ızgarası
			R(int(g[1]) - 1, belt - 5, 2, 1, INK)
			R(int(g[1]) - 1, belt - 3, 2, 1, INK)
			# Düz yatay bagaj omuz çizgisi ve kaput düzlüğü
			for x in range(x0 + 1, int(g[0]) + 1): C(x, belt + 1, 0.34)
			for x in range(int(g[3]) + 1, x1 - 2): C(x, belt, 0.38)
		elif "tofas_wagon" in fx:
			# Kartal SLX: 3 geniş cam (ön kapı, arka kapı, geniş bagaj yan camı) + ince arka D sütunu (x=6..9)
			for x in range(int(g[0]), int(g[1]) + 2):
				var top_s: int = int(round(line_y(s, x)))
				for y in range(top_s + 1, belt):
					C(x, y, 0.12 if y <= top_s + 2 else 0.04)
			# Geniş bagaj yan camı (x=10..22) ve cam parıltısı
			for x in range(int(g[1]) + 2, int(o["d"][0])):
				for y in range(roof + 2, belt):
					P(x, y, up(GLASS, 0.10) if y < roof + 4 else GLASS)
			for k in range(4):
				var px: int = 16 - k; var py: int = roof + 3 + k
				if im.get_pixel(px, py).is_equal_approx(GLASS) or im.get_pixel(px, py).is_equal_approx(up(GLASS, 0.10)):
					P(px, py, SHINE); P(px + 1, py, SHINE)
			# İnce D sütunu havalandırması ve düz kaput çizgisi
			R(int(g[1]), belt - 4, 1, 1, INK); R(int(g[1]), belt - 2, 1, 1, INK)
			for x in range(int(g[3]) + 1, x1 - 2): C(x, belt, 0.38)
		R(x1 - 1, belt + 2, 1, 5, INK); R(x0 + 6, belt + 2, 4, 1, Color("#e6e9ee")) # burun ızgarası ve arka Tofaş rozeti
		R(int(o["w"][1]) - 9, belt + 3, 2, 1, AMBER) # ön çamurluk sinyali
		for x in range(int(o["w"][0]) + 8, int(o["w"][1]) - 7): C(x, belt + 4, -0.16)
		if "slx" in fx: R(int(o["d"][0]) - 8, belt + 3, 5, 1, Color("#e6e9ee")); R(int(o["d"][0]) - 7, belt + 4, 3, 1, STOP)
	if "panda" in fx: for x in range(x0, x1): for y in range(sill - 5, sill + 1): D(x, y, BLACK)
	if "carbon" in fx: for x in range(int(g[3]) + 1, x1 - 4): var y: int = int(round(line_y(s, x))); P(x, y, up(CARBON, 0.3)); P(x, y + 1, CARBON)
	if "nohood" in fx: for x in range(int(g[3]) + 1, x1 - 5): var y: int = int(round(line_y(s, x))); P(x, y, Color("#77706a") if x % 5 < 3 else Color("#2b2624")); P(x, y + 1, Color("#2b2624"))
	if "vents" in fx: R(int(o["w"][1]) - 9, belt + 5, 2, 4, INK)
	if "scoop" in fx: var y: int = int(line_y(s, g[3] + 9)); CR(int(g[3]) + 5, y - 2, 8, 2, 0.35); R(int(g[3]) + 12, y - 2, 1, 2, INK)
	if "blower" in fx: _blower_side(int((g[3] + x1) / 2), int(line_y(s, (g[3] + x1) / 2)))
	if "intercooler" in fx: R(x1 - 3, sill - 4, 3, 3, Color("#7a828f"))
	if "skirt" in fx: # yan etek, ön ve arka dil
		for x in range(int(o["w"][0]) + 8, int(o["w"][1]) - 7): C(x, sill + 1, -0.10); C(x, sill, 0.22)
		for x in range(x1 - 8, x1 + 1): C(x, sill, 0.18); C(x, sill + 1, -0.3)
		for x in range(x0 - 1, x0 + 7): C(x, sill, 0.10)
	if "flare" in fx: for i in range(2): for k in range(-8, 9): var y: int = int(round(27.0 - sqrt(maxf(0.0, 72.0 - k * k)))); if mk.get_pixel(clampi(o["w"][i] + k, 0, 79), y).a > 0.5: C(o["w"][i] + k, y, 0.40)
	if "fog" in fx: R(x1 - 2, sill - 5, 2, 2, Color("#ffe28a"))
	if "redline" in fx: R(x1 - 4, belt + 4, 4, 1, STOP); for x in range(x0 + 6, x1 - 6): D(x, sill - 4, STOP)
	if "taxi" in fx: R(35, roof - 4, 8, 4, Color("#fff3c4")); R(35, roof - 4, 8, 1, WHITE_); for x in range(x0 + 6, x1 - 6): D(x, belt + 4 + (x / 2) % 2, INK)
	if "rack" in fx: R(int(g[1]) + 2, roof - 2, int(g[2] - g[1]) - 5, 1, BLACK); for k in range(int(g[1]) + 4, int(g[2]) - 3, 8): P(k, roof - 1, BLACK)
	if "dolmus" in fx: for x in range(x0 + 1, x1 - 6): D(x, belt + 4, Color("#2f6fa8")); D(x, belt + 5, Color("#2f6fa8")); D(x, belt + 6, Color("#e9e6dc"))
	if "spare" in fx: R(x0 - 3, 13, 3, 10, TIRE); R(x0 - 3, 16, 1, 4, STEEL)
	if "bullbar" in fx: R(x1 + 1, 19, 1, 8, STEEL); R(x1 - 2, 22, 3, 1, STEEL)
	if "louver" in fx: for k in range(4): P(int(g[0]) + 2 + k * 2, belt - 2 - k * 2, INK); P(int(g[0]) + 3 + k * 2, belt - 2 - k * 2, INK)
	if "softtop" in fx: for x in range(int(g[0]) + 1, int(g[2]) + 2): var y: int = int(round(line_y(s, x))); P(x, y, up(Color("#2f323d"), 0.25)); P(x, y + 1, Color("#2f323d")); if x < g[1] + 4: for yy in range(y, belt): P(x, yy, Color("#2f323d"))
	if "primer" in fx: for x in range(x0 + 8, x0 + 16): for y in range(belt + 2, sill - 5): D(x, y, Color("#a8a49a")); if x > x0 + 7: D(x + 36, y, Color("#a8a49a"))
	if "rust" in fx: rust(x0, belt, x1 - x0, sill - belt + 1, 0.30, 5)
	if "bigexhaust" in fx: R(x0 - 2, sill - 1, 5, 2, STEEL); P(x0 - 2, sill - 1, up(STEEL, 0.6)); P(x0 - 2, sill, INK)
	else: R(x0 - 1, sill - 1, 3, 1, Color("#8d95a2"))
	if "ducktail" in fx: for k in range(6): C(x0 + 1 + k, belt - 2 + k / 4, 0.4); C(x0 + 1 + k, belt - 1 + k / 4, -0.1)
	if "roofspoiler" in fx: for k in range(7): C(int(g[1]) - 4 + k, roof - 1 + (1 if k > 4 else 0), 0.4); C(int(g[1]) - 4 + k, roof, -0.2)
	if "wing" in fx: for k in range(8): C(x0 - 1 + k, belt - 5, 0.42); C(x0 - 1 + k, belt - 4, -0.2); 
	if "wing" in fx: R(x0 + 4, belt - 3, 1, 3, INK)
	if "hoop" in fx: for k in range(9): C(x0 - 1 + k, belt - 6 + (1 if k > 6 else 0), 0.42); C(x0 - 1 + k, belt - 5 + (1 if k > 6 else 0), 0.0)
	if "hoop" in fx: for k in range(5): C(x0 + 6 + k / 2, belt - 4 + k, 0.2); C(x0 + 1, belt - 4 + mini(k, 3), 0.2)
	if "bigwing" in fx: for k in range(10): C(x0 - 2 + k, belt - 6, 0.44); C(x0 - 2 + k, belt - 5, -0.1)
	if "bigwing" in fx: R(x0 - 2, belt - 7, 1, 5, INK); R(x0 + 4, belt - 4, 2, 4, INK)
	# ayna
	CR(int(g[3]) - 5, belt - 1, 3, 2, 0.2); P(int(g[3]) - 5, belt, INK)
const WHITE_ := Color("#fff8e6")

# --- Scooter --------------------------------------------------------------------
func _scooter() -> void:
	base = Color("#d94a38"); start(80, 48)
	R(18, 24, 46, 6, Color(0.07, 0.04, 0.05, 0.3)); R(14, 21, 12, 6, TIRE); R(56, 21, 12, 6, TIRE)
	for x in range(18, 60): # gövde: arkada geniş, ortada ayaklık
		var h: float = 6.0 if x < 38 else (4.0 if x < 48 else 5.0); if x < 21: h -= (21 - x) * 1.2
		for y in range(int(24 - h), int(24 + h)): C(x, y, -0.35 if absf(y - 23.5) > h - 1.0 else (0.28 if absf(y - 23.5) < 1.5 else 0.05))
	R(20, 20, 18, 7, Color("#6b4128")); R(21, 21, 16, 2, up(Color("#6b4128"), 0.3)); R(40, 20, 8, 7, Color("#3a3f4c")); for k in range(41, 47, 2): R(k, 21, 1, 5, Color("#5a5f6c"))
	R(50, 12, 3, 23, Color("#3a3f4c")); R(49, 11, 5, 4, TIRE); R(49, 32, 5, 4, TIRE); R(58, 21, 4, 5, LAMP); R(16, 21, 2, 5, STOP); R(53, 9, 2, 3, STEEL); R(53, 35, 2, 3, STEEL)
	_save("v_scooter")
	start(80, 36)
	for q in [24, 58]: E(q, 28, 5.6, 5.6, TIRE); E(q, 28, 3.4, 3.4, STEEL); P(q, 28, INK)
	R(16, GY - 1, 50, 1, Color(0.07, 0.04, 0.05, 0.5))
	for x in range(16, 41): for y in range(18 - (2 if x < 24 else 0), 26): if x > 17 or y > 18: C(x, y, 0.4 if y < 18 else (0.06 if y < 23 else -0.25))
	for x in range(38, 54): for y in range(26, 29): C(x, y, 0.2 if y == 26 else -0.2)
	for y in range(8, 28): for x in range(52 + (y - 8) / 5, 56 + (y - 8) / 5): C(x, y, 0.35 if x < 54 + (y - 8) / 5 else -0.05)
	E(24, 24, 7, 3, dn(base, 0.1)); for x in range(17, 31): C(x, 22, 0.1); C(x, 23, -0.1)
	R(18, 14, 21, 3, Color("#6b4128")); R(18, 14, 21, 1, up(Color("#6b4128"), 0.4)); R(48, 6, 7, 2, Color("#3a3f4c")); R(47, 6, 3, 2, TIRE); R(56, 11, 3, 4, LAMP); R(15, 18, 2, 3, STOP); R(53, 1, 1, 5, STEEL); R(51, 1, 3, 3, STEEL); R(16, 29, 9, 2, STEEL)
	_save("vs_scooter")
