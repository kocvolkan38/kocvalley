class_name PixelFont
extends RefCounted
## Oyunun kendi piksel yazı tipi. İki yüzü var:
##  "main"  büyük harf 7, küçük harf 5 piksel; menüler, düğmeler, dükkân tabelaları
##  "small" yalnız büyük harf, 5 piksel; yön levhaları ve eşya üstü yazılar
## Aksanlı harfler taban harf + işaret olarak birleştirilir; Türkçe, Latin alfabeli Avrupa dilleri ve Kiril tamdır.
## Yazı tipinde olmayan alfabelerde (Yunan…) Nunito'nun kalın harfleri kullanılır; o tipte de olmayan
## alfabeler (Çince, Japonca, Arapça…) için assets/fonts altına yeni bir yazı tipi eklemek gerekir.

const ASCENT := 10   ## taban çizgisinin üstündeki satır (3 aksan + 7 harf)
const DESCENT := 2

## harf: "satırlar" (üst satır 0) ya da [başlangıç satırı, "satırlar"]
const MAIN := {
	"A": "01110 10001 10001 11111 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110", "C": "01110 10001 10000 10000 10000 10001 01110",
	"D": "11110 10001 10001 10001 10001 10001 11110", "E": "1111 1000 1000 1110 1000 1000 1111", "F": "1111 1000 1000 1110 1000 1000 1000",
	"G": "01110 10001 10000 10111 10001 10001 01110", "H": "10001 10001 10001 11111 10001 10001 10001", "I": "1 1 1 1 1 1 1", "J": "0001 0001 0001 0001 0001 1001 0110",
	"K": "10001 10010 10100 11000 10100 10010 10001", "L": "1000 1000 1000 1000 1000 1000 1111", "M": "10001 11011 10101 10101 10001 10001 10001",
	"N": "10001 11001 11001 10101 10011 10011 10001", "O": "01110 10001 10001 10001 10001 10001 01110", "P": "11110 10001 10001 11110 10000 10000 10000",
	"Q": "01110 10001 10001 10001 10101 10010 01101", "R": "11110 10001 10001 11110 10100 10010 10001", "S": "01111 10000 10000 01110 00001 00001 11110",
	"T": "11111 00100 00100 00100 00100 00100 00100", "U": "10001 10001 10001 10001 10001 10001 01110", "V": "10001 10001 10001 10001 10001 01010 00100",
	"W": "10001 10001 10001 10101 10101 11011 10001", "X": "10001 10001 01010 00100 01010 10001 10001", "Y": "10001 10001 01010 00100 00100 00100 00100",
	"Z": "11111 00001 00010 00100 01000 10000 11111",
	"a": [2, "0110 0001 0111 1001 0111"], "b": "1000 1000 1110 1001 1001 1001 1110", "c": [2, "0111 1000 1000 1000 0111"], "d": "0001 0001 0111 1001 1001 1001 0111",
	"e": [2, "0110 1001 1111 1000 0111"], "f": "011 100 111 100 100 100 100", "g": [2, "0111 1001 1001 1001 0111 0001 0110"], "h": "1000 1000 1110 1001 1001 1001 1001",
	"ı": [2, "1 1 1 1 1"], "i": "1 0 1 1 1 1 1", "ȷ": [2, "01 01 01 01 01 01 10"], "j": "01 00 01 01 01 01 01 01 10", "k": "1000 1000 1001 1010 1100 1010 1001", "l": "10 10 10 10 10 10 01",
	"m": [2, "11110 10101 10101 10101 10101"], "n": [2, "1110 1001 1001 1001 1001"], "o": [2, "0110 1001 1001 1001 0110"], "p": [2, "1110 1001 1001 1001 1110 1000 1000"],
	"q": [2, "0111 1001 1001 1001 0111 0001 0001"], "r": [2, "101 110 100 100 100"], "s": [2, "0111 1000 0110 0001 1110"], "t": [1, "010 111 010 010 010 001"],
	"u": [2, "1001 1001 1001 1001 0111"], "v": [2, "10001 10001 10001 01010 00100"], "w": [2, "10001 10101 10101 10101 01010"], "x": [2, "1001 1001 0110 1001 1001"],
	"y": [2, "1001 1001 1001 1001 0111 0001 0110"], "z": [2, "1111 0001 0110 1000 1111"],
	"0": "01110 10001 10001 10001 10001 10001 01110", "1": "010 110 010 010 010 010 111", "2": "01110 10001 00001 00110 01000 10000 11111", "3": "11110 00001 00001 01110 00001 00001 11110",
	"4": "00010 00110 01010 10010 11111 00010 00010", "5": "11111 10000 11110 00001 00001 10001 01110", "6": "00110 01000 10000 11110 10001 10001 01110", "7": "11111 00001 00010 00100 01000 01000 01000",
	"8": "01110 10001 10001 01110 10001 10001 01110", "9": "01110 10001 10001 01111 00001 00010 01100",
	"ß": "0110 1001 1001 1010 1001 1001 1010", "Æ": "0111111 1001000 1001000 1111110 1001000 1001000 1001111", "æ": [2, "0110110 0001001 0111111 1001000 0110111"],
	"Œ": "0111111 1001000 1001000 1001110 1001000 1001000 0111111", "œ": [2, "0110110 1001001 1001111 1001000 0110111"], "Ø": "01101 10010 10101 10101 10101 01001 10110", "ø": [2, "0111 1011 1101 1001 1110"],
	"Ł": "01000 01000 01010 01100 11000 01000 01111", "ł": "010 010 011 110 010 010 001", "Đ": "011110 010001 010001 111001 010001 010001 011110", "đ": "00010 00111 01110 10010 10010 10010 01110",
	" ": "000", ".": [6, "1"], ",": [6, "01 01 10"], ":": [3, "1 0 0 1"], ";": [3, "01 00 00 01 01 10"], "!": "1 1 1 1 1 0 1", "?": "01110 10001 00001 00110 00100 00000 00100",
	"¡": "1 0 1 1 1 1 1", "¿": "00100 00000 00100 01100 10000 10001 01110", "'": "1 1", "’": "01 01 10", "‘": "10 01 01", "\"": "101 101", "“": "01010 10100 10100", "”": "00101 00101 01010", "«": [3, "00101 01010 10100 01010 00101"], "»": [3, "10100 01010 00101 01010 10100"],
	"-": [3, "111"], "–": [3, "1111"], "—": [3, "1111111"], "_": [7, "11111"], "+": [1, "00100 00100 11111 00100 00100"], "−": [3, "11111"], "×": [2, "10001 01010 00100 01010 10001"], "=": [2, "1111 0000 1111"], "~": [2, "01001 10110"],
	"/": "0001 0001 0010 0010 0100 0100 1000", "\\": "1000 1000 0100 0100 0010 0010 0001", "|": "1 1 1 1 1 1 1 1", "(": "01 10 10 10 10 10 01", ")": "10 01 01 01 01 01 10",
	"[": "11 10 10 10 10 10 11", "]": "11 01 01 01 01 01 11", "{": "011 010 010 100 010 010 011", "}": "110 010 010 001 010 010 110", "<": [1, "001 010 100 010 001"], ">": [1, "100 010 001 010 100"],
	"#": "01010 01010 11111 01010 11111 01010 01010", "%": "11001 11001 00010 00100 01000 10011 10011", "&": "01100 10010 10100 01000 10101 10010 01101", "*": [1, "10101 01110 11111 01110 10101"],
	"@": "01110 10001 10111 10101 10111 10000 01110", "$": "00100 01111 10100 01110 00101 11110 00100", "€": "00111 01000 11110 01000 11110 01000 00111", "£": "00110 01001 01000 11100 01000 01000 11111", "₺": "01000 01011 01100 11010 01101 01001 01110",
	"°": "010 101 010", "•": [2, "11 11"], "·": [3, "1"], "…": [6, "10101"], "→": [1, "00100 00010 11111 00010 00100"], "←": [1, "00100 01000 11111 01000 00100"], "↑": [1, "00100 01110 10101 00100 00100"], "↓": [1, "00100 00100 10101 01110 00100"],
	"★": "0001000 0001000 1111111 0111110 0011100 0110110 0100010", "✓": [1, "00001 00011 10110 11100 01000"], "✕": [1, "10001 01010 00100 01010 10001"], "♥": [1, "0110110 1111111 1111111 0111110 0011100 0001000"], "♪": "00110 00101 00100 00100 01100 11100 01000"
}
const SMALL := {
	"A": "0110 1001 1111 1001 1001", "B": "1110 1001 1110 1001 1110", "C": "0111 1000 1000 1000 0111", "D": "1110 1001 1001 1001 1110", "E": "111 100 110 100 111", "F": "111 100 110 100 100",
	"G": "0111 1000 1011 1001 0111", "H": "1001 1001 1111 1001 1001", "I": "1 1 1 1 1", "J": "001 001 001 101 010", "K": "1001 1010 1100 1010 1001", "L": "100 100 100 100 111", "M": "10001 11011 10101 10001 10001",
	"N": "1001 1101 1011 1001 1001", "O": "0110 1001 1001 1001 0110", "P": "1110 1001 1110 1000 1000", "Q": "0110 1001 1001 1011 0111", "R": "1110 1001 1110 1010 1001", "S": "0111 1000 0110 0001 1110", "T": "111 010 010 010 010",
	"U": "1001 1001 1001 1001 0110", "V": "10001 10001 01010 01010 00100", "W": "10001 10001 10101 11011 10001", "X": "101 101 010 101 101", "Y": "101 101 010 010 010", "Z": "1111 0010 0100 1000 1111",
	"0": "0110 1001 1001 1001 0110", "1": "01 11 01 01 01", "2": "1110 0001 0110 1000 1111", "3": "1110 0001 0110 0001 1110", "4": "1001 1001 1111 0001 0001", "5": "1111 1000 1110 0001 1110", "6": "0111 1000 1110 1001 0110",
	"7": "1111 0001 0010 0100 0100", "8": "0110 1001 0110 1001 0110", "9": "0111 1001 0111 0001 1110", "ß": "0110 1001 1010 1001 1010", "Æ": "01111 10100 11110 10100 10111", "Œ": "01111 10100 10110 10100 01111", "Ø": "0111 1011 1101 1101 1110", "Ł": "0100 0101 0110 1100 0111", "Đ": "0110 0101 1101 0101 0110",
	" ": "00", ".": [4, "1"], ",": [4, "1 1"], ":": [1, "1 0 1"], "!": "1 1 1 0 1", "?": "110 001 010 000 010", "'": "1 1", "’": "1 1", "-": [2, "11"], "–": [2, "111"], "+": [1, "010 111 010"], "/": "001 001 010 100 100", "&": "0100 1010 0100 1010 0101",
	"#": "0101 1111 0101 1111 1010", "%": "101 001 010 100 101", "(": "01 10 10 10 01", ")": "10 01 01 01 10", ">": "100 010 001 010 100", "<": "001 010 100 010 001", "·": [2, "1"], "•": [2, "1"], "→": "00100 00010 11111 00010 00100", "←": "00100 01000 11111 01000 00100", "₺": "0100 0110 1100 0101 0110"
}
## Kiril: büyük harfler. Küçük harfler CYR_SMALL biçimlerinin iki satır aşağı kaymış halidir.
const CYR_MAIN := {
	"Б": "11111 10000 10000 11110 10001 10001 11110", "Г": "1111 1000 1000 1000 1000 1000 1000", "Ґ": "0001 1111 1000 1000 1000 1000 1000", "Д": "001110 010010 010010 010010 010010 010010 111111 100001",
	"Ж": "10101 10101 10101 01110 10101 10101 10101", "З": "01110 10001 00001 00110 00001 10001 01110", "И": "10001 10001 10011 10101 11001 10001 10001", "Л": "01111 01001 01001 01001 01001 01001 10001",
	"П": "11111 10001 10001 10001 10001 10001 10001", "У": "10001 10001 10001 01111 00001 10001 01110", "Ф": "00100 01110 10101 10101 10101 01110 00100", "Ц": "100010 100010 100010 100010 100010 100010 111111 000001",
	"Ч": "10001 10001 10001 01111 00001 00001 00001", "Ш": "10101 10101 10101 10101 10101 10101 11111", "Щ": "101010 101010 101010 101010 101010 101010 111111 000001", "Ъ": "11000 01000 01000 01110 01001 01001 01110",
	"Ы": "100001 100001 100001 111001 100101 100101 111001", "Ь": "1000 1000 1000 1110 1001 1001 1110", "Э": "01110 10001 00001 00111 00001 10001 01110", "Ю": "100110 101001 101001 111001 101001 101001 100110",
	"Я": "01111 10001 10001 01111 00101 01001 10001", "Є": "01110 10001 10000 11100 10000 10001 01110"
}
const CYR_SMALL := {
	"Б": "1111 1000 1110 1001 1110", "В": "1110 1001 1110 1001 1110", "Г": "111 100 100 100 100", "Ґ": "001 111 100 100 100", "Д": "00110 01010 01010 01010 11111 10001", "Ж": "10101 10101 01110 10101 10101",
	"З": "1110 0001 0110 0001 1110", "И": "1001 1001 1011 1101 1001", "К": "1001 1010 1100 1010 1001", "Л": "0111 0101 0101 0101 1001", "М": "10001 11011 10101 10001 10001", "Н": "1001 1001 1111 1001 1001",
	"П": "1111 1001 1001 1001 1001", "Т": "111 010 010 010 010", "У": "1001 1001 0111 0001 0110", "Ф": "01110 10101 10101 01110 00100", "Ц": "10010 10010 10010 10010 11111 00001", "Ч": "1001 1001 0111 0001 0001",
	"Ш": "10101 10101 10101 10101 11111", "Щ": "101010 101010 101010 101010 111111 000001", "Ъ": "11000 01000 01110 01001 01110", "Ы": "100001 100001 111001 100101 111001", "Ь": "1000 1000 1110 1001 1110",
	"Э": "1110 0001 0111 0001 1110", "Ю": "10010 10101 11101 10101 10010", "Я": "0111 1001 0111 0101 1001", "Є": "0111 1000 1110 1000 0111"
}
const CYR_SAME := "АAВBЕEКKМMНHОOРPСCТTХXІIаaеeоoрpсcуyхxіi"  ## Latin harfle aynı görünenler (Kiril, Latin)
## işaret: [satırlar, alttan mı, "harf taban harf taban…"]
const MARKS := {
	"diaer": ["101", false, "ÄAËEÏIÖOÜUŸYЁЕЇІёеїıäaëeïıöoüuÿy"], "dot": ["1", false, "İIĠGŻZĊCĖEżzċcėeġg"], "breve": ["1001 0110", false, "ĞGĂAŬUğgăaŭuЙИйи"], "acute": ["01 10", false, "ÁAÉEÍIÓOÚUÝYĆCŃNŚSŹZŔRáaéeíıóoúuýyćcńnśsźzŕr"],
	"grave": ["10 01", false, "ÀAÈEÌIÒOÙUàaèeìıòoùu"], "circ": ["010 101", false, "ÂAÊEÎIÔOÛUâaêeîıôoûu"], "tilde": ["0101 1010", false, "ÃAÑNÕOãañnõo"], "ring": ["010 101 010", false, "ÅAŮUåaůu"],
	"caron": ["101 010", false, "ČCŠSŽZĚEŘRŇNĎDŤTčcšsžzěeřrňn"], "dacute": ["0101 1010", false, "ŐOŰUőoűu"], "macron": ["111", false, "ĀAĒEĪIŌOŪUāaēeīıōoūu"],
	"cedil": ["01 10", true, "ÇCŞSŢTĢGĶKĻLŅNçcşsţtķkļlņn"], "ogonek": ["10 01", true, "ĄAĘEĮIŲUąaęeįıųu"], "commab": ["01 10", true, "ȘSȚTșsțt"]
}

static var _glyphs: Dictionary = {}   ## yüz -> {harf: {w, px: [Vector2i]}} ; y taban çizgisine göre
static var _fonts: Dictionary = {}

static func cap_height(face: String) -> int: return 7 if face == "main" else 5

static func glyphs(face: String = "main") -> Dictionary:
	if _glyphs.has(face): return _glyphs[face]
	var src: Dictionary = MAIN if face == "main" else SMALL
	var cap: int = cap_height(face)
	var out: Dictionary = {}
	for ch in src:
		var start: int = src[ch][0] if src[ch] is Array else 0
		out[ch] = _parse(src[ch][1] if src[ch] is Array else src[ch], start - cap)
	for i in range(0, CYR_SAME.length(), 2):
		if out.has(CYR_SAME[i + 1]): out[CYR_SAME[i]] = out[CYR_SAME[i + 1]]
	var cyr: Dictionary = CYR_MAIN if face == "main" else CYR_SMALL
	for ch in cyr: out[ch] = _parse(cyr[ch], -cap)
	if face == "main":
		for ch in CYR_SMALL:
			if not out.has(ch.to_lower()): out[ch.to_lower()] = _parse(CYR_SMALL[ch], -5)
		out["б"] = _parse("0111 1000 1110 1001 1001 1001 0110", -7)
	for mk in MARKS:
		var bits: String = MARKS[mk][0]; var below: bool = MARKS[mk][1]; var pairs: String = MARKS[mk][2]
		for i in range(0, pairs.length(), 2):
			var ch: String = pairs[i]; var bs: String = pairs[i + 1]
			if not out.has(bs): continue
			var base: Dictionary = out[bs]
			var top := 0; var left := 99; var right := 0
			for p in base["px"]: top = mini(top, p.y); left = mini(left, p.x); right = maxi(right, p.x)
			var m := _parse(bits, 0); var mh: int = bits.count(" ") + 1
			if mk == "diaer" and base["w"] >= 4: m = _parse("1001" if base["w"] == 4 else "01010", 0)
			var dx: int = floori((left + right + 1 - m["w"]) * 0.5 + (0.5 if below else 0.0))
			var dy: int = 0 if below else top - 1 - mh
			var px: Array = base["px"].duplicate(); var shift: int = maxi(0, -dx)
			if shift > 0:
				for k in range(px.size()): px[k] = px[k] + Vector2i(shift, 0)
			for p in m["px"]: px.append(Vector2i(p.x + dx + shift, p.y + dy))
			out[ch] = {"w": maxi(int(base["w"]) + shift, dx + shift + int(m["w"])), "px": px}
	if face == "small":
		for ch in out.keys():
			var lo: String = {"I": "ı", "İ": "i"}.get(ch, ch.to_lower())
			if lo != ch and not out.has(lo): out[lo] = out[ch]
	_glyphs[face] = out
	return out

static func _parse(rows: String, y0: int) -> Dictionary:
	var px: Array = []; var w := 0; var y := y0
	for r in rows.split(" "):
		w = maxi(w, r.length())
		for x in range(r.length()):
			if r[x] == "1": px.append(Vector2i(x, y))
		y += 1
	return {"w": w, "px": px}

static func covers(text: String, face: String = "main") -> bool:
	var g := glyphs(face)
	for ch in text:
		if not g.has(ch): return false
	return true

static func width(text: String, face: String = "main") -> int:
	if not covers(text, face): return ceili(_fallback().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fallback_size(face)).x)
	var g := glyphs(face); var w := 0
	for ch in text: w += int(g[ch]["w"]) + 1
	return maxi(0, w - 1)

## Yazıyı resme basar; (x, y) büyük harflerin sol üst köşesidir.
static func blit(im: Image, text: String, x: int, y: int, col: Color, face: String = "main", scale: int = 1) -> void:
	if not covers(text, face):
		_blit_fallback(im, text, x, y, col, face, scale)
		return
	var g := glyphs(face); var base: int = y + cap_height(face) * scale
	for ch in text:
		for p in g[ch]["px"]:
			for yy in range(scale):
				for xx in range(scale): _dot(im, x + p.x * scale + xx, base + p.y * scale + yy, col)
		x += (int(g[ch]["w"]) + 1) * scale

static func _dot(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height(): im.set_pixel(x, y, c if c.a > 0.99 else im.get_pixel(x, y).blend(c))

static var _nunito: Font
static func _fallback() -> Font:
	if _nunito == null:
		var v := FontVariation.new()
		v.base_font = load("res://assets/fonts/Nunito.ttf")
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
		_nunito = v
	return _nunito
static func _fallback_size(face: String) -> int: return 10 if face == "main" else 7

## Piksel yazı tipinde olmayan alfabeler: harf görüntüleri yazı sunucusundan alınıp tek renge indirilir.
static func _blit_fallback(im: Image, text: String, x: int, y: int, col: Color, face: String, scale: int) -> void:
	var line := TextLine.new()
	line.add_string(text, _fallback(), _fallback_size(face))
	var ts := TextServerManager.get_primary_interface()
	var pen := Vector2.ZERO; var base: int = cap_height(face)
	for gl in ts.shaped_text_get_glyphs(line.get_rid()):
		var rid: RID = gl["font_rid"]; var sz := Vector2i(int(gl["font_size"]), 0); var idx: int = int(gl["index"])
		if rid.is_valid() and idx != 0:
			ts.font_render_glyph(rid, sz, idx)
			var page: int = ts.font_get_glyph_texture_idx(rid, sz, idx)
			if page >= 0:
				var atlas := ts.font_get_texture_image(rid, sz, page)
				var uv := ts.font_get_glyph_uv_rect(rid, sz, idx); var off := ts.font_get_glyph_offset(rid, sz, idx)
				for gy in range(int(uv.size.y)):
					for gx in range(int(uv.size.x)):
						if atlas.get_pixel(int(uv.position.x) + gx, int(uv.position.y) + gy).a < 0.36: continue
						var px: int = x + (roundi(pen.x + off.x) + gx) * scale; var py: int = y + (base + roundi(off.y) + gy) * scale
						for yy in range(scale):
							for xx in range(scale): _dot(im, px + xx, py + yy, col)
		pen.x += float(gl["advance"])

## Arayüz için gerçek Font nesnesi. Boyutlar 8'in katı olmalı: 16 = 2 kat, 24 = 3 kat.
static func font(face: String = "main") -> Font:
	if _fonts.has(face): return _fonts[face]
	var g := glyphs(face); var cell := Vector2i(10, ASCENT + DESCENT + 2); var cols := 25
	var im := Image.create(cols * cell.x, ceili(g.size() / float(cols)) * cell.y, false, Image.FORMAT_LA8)
	im.fill(Color(1, 1, 1, 0))
	var ff := FontFile.new(); var sz := Vector2i(8, 0)
	ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE; ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED; ff.hinting = TextServer.HINTING_NONE
	ff.fixed_size = 8; ff.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	ff.set_cache_ascent(0, 8, ASCENT); ff.set_cache_descent(0, 8, DESCENT)
	var i := 0; var todo: Array = []
	for ch in g:
		var o := Vector2i((i % cols) * cell.x, (i / cols) * cell.y); i += 1
		for p in g[ch]["px"]: im.set_pixel(o.x + p.x, o.y + ASCENT + p.y, Color.WHITE)
		todo.append([ch.unicode_at(0), o, int(g[ch]["w"])])
	ff.set_texture_image(0, sz, 0, im)
	for q in todo:
		ff.set_glyph_advance(0, 8, q[0], Vector2(q[2] + 1, 0))
		ff.set_glyph_offset(0, sz, q[0], Vector2(0, -ASCENT))
		ff.set_glyph_size(0, sz, q[0], Vector2(q[2], cell.y - 1))
		ff.set_glyph_uv_rect(0, sz, q[0], Rect2(q[1], Vector2(q[2], cell.y - 1)))
		ff.set_glyph_texture_idx(0, sz, q[0], 0)
	ff.fallbacks = [_fallback()]
	_fonts[face] = ff
	return ff
