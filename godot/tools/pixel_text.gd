extends RefCounted
## Tabelalar için 5 piksel yüksekliğinde, Türkçe harfli küçük piksel yazı.

const G := {
	"A": "0110 1001 1111 1001 1001", "B": "1110 1001 1110 1001 1110", "C": "0111 1000 1000 1000 0111", "D": "1110 1001 1001 1001 1110",
	"E": "111 100 110 100 111", "F": "111 100 110 100 100", "G": "0111 1000 1011 1001 0111", "H": "1001 1001 1111 1001 1001", "I": "1 1 1 1 1",
	"J": "001 001 001 101 010", "K": "1001 1010 1100 1010 1001", "L": "100 100 100 100 111", "M": "10001 11011 10101 10001 10001", "N": "1001 1101 1011 1001 1001",
	"O": "0110 1001 1001 1001 0110", "P": "1110 1001 1110 1000 1000", "R": "1110 1001 1110 1010 1001", "S": "0111 1000 0110 0001 1110", "T": "111 010 010 010 010",
	"U": "1001 1001 1001 1001 0110", "V": "10001 10001 01010 01010 00100", "Y": "101 101 010 010 010", "Z": "1111 0010 0100 1000 1111",
	"0": "0110 1001 1001 1001 0110", "1": "01 11 01 01 01", "2": "1110 0001 0110 1000 1111", "4": "1001 1001 1111 0001 0001", "5": "1111 1000 1110 0001 1110", "6": "0111 1000 1110 1001 0110", "7": "1111 0001 0010 0100 0100",
	"W": "10001 10001 10101 11011 10001", "X": "101 101 010 101 101", ".": "0 0 0 0 1", "-": "00 00 11 00 00", ">": "100 010 001 010 100", "<": "001 010 100 010 001",
	"3": "1110 0001 0110 0001 1110", "8": "0110 1001 0110 1001 0110", "9": "0111 1001 0111 0001 1110", " ": "00 00 00 00 00"
}
const BASE := {"Ç": "C", "Ğ": "G", "İ": "I", "Ö": "O", "Ş": "S", "Ü": "U"}

static func _rows(ch: String) -> PackedStringArray: return str(G.get(BASE.get(ch, ch), G[" "])).split(" ")

static func width(s: String) -> int:
	var w := 0
	for ch in s: w += _rows(ch)[0].length() + 1
	return maxi(0, w - 1)

static func draw(im: Image, s: String, x: int, y: int, c: Color, scale: int = 1) -> void:
	for ch in s:
		var rows := _rows(ch); var w: int = rows[0].length()
		for r in range(5):
			for k in range(w):
				if rows[r][k] == "1": _dot(im, x + k * scale, y + r * scale, c, scale)
		match ch:
			"İ": _dot(im, x, y - 2 * scale, c, scale)
			"Ö", "Ü": _dot(im, x, y - 2 * scale, c, scale); _dot(im, x + 3 * scale, y - 2 * scale, c, scale)
			"Ğ": _dot(im, x + scale, y - 2 * scale, c, scale); _dot(im, x + 2 * scale, y - 2 * scale, c, scale)
			"Ç", "Ş": _dot(im, x + 2 * scale, y + 5 * scale, c, scale); _dot(im, x + scale, y + 6 * scale, c, scale)
		x += (w + 1) * scale

static func _dot(im: Image, x: int, y: int, c: Color, s: int) -> void:
	for yy in range(y, y + s):
		for xx in range(x, x + s):
			if xx >= 0 and yy >= 0 and xx < im.get_width() and yy < im.get_height(): im.set_pixel(xx, yy, im.get_pixel(xx, yy).blend(c))
