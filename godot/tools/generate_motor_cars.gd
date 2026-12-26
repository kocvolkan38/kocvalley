extends "res://tools/pixel_kit.gd"
## Yarış kartları (v_kart_*, vs_kart_*): boru şasi, geniş arka slikler, yan havuzlar, sağda motor, sürücü ve kask.
## Pro drag arabaları tools/generate_cars.gd içindedir.
## Çalıştır: godot --headless --path godot -s tools/generate_motor_cars.gd

const INK := Color("#23150e")
const TIRE := Color("#1b1c24")
const STEEL := Color("#aab2be")
const WHITE := Color("#f4f0e6")

func _init() -> void:
	for q in [["a", "#e0463a", "#f4f0e6"], ["b", "#2f7bbd", "#f5d138"], ["c", "#f0a030", "#23150e"], ["d", "#3f9a5a", "#f4f0e6"], ["e", "#8a5ac2", "#f2b83a"], ["f", "#36b8c8", "#e0463a"]]:
		_top(Color(q[1]), Color(q[2])); _outline(); im.save_png(DIR + "v_kart_%s.png" % q[0])
		_side(Color(q[1]), Color(q[2])); _outline(); im.save_png(DIR + "vs_kart_%s.png" % q[0])
	print("KARTLAR TAMAM")
	quit()

func _slick(x: int, y: int, w: int, h: int) -> void:
	R(x + 1, y, w - 2, h, TIRE); R(x, y + 1, w, h - 2, TIRE)
	R(x + 1, y + 1, w - 2, 1, Color("#4a4d5a")); R(x + 1, y + h / 2, w - 2, 1, Color("#2a2c36")); R(x + 2, y + h - 2, w - 4, 1, Color("#101117"))

## Köşesi yuvarlak plastik parça
func _pod(x: int, y: int, w: int, h: int, c: Color) -> void:
	R(x + 1, y, w - 2, h, c); R(x, y + 1, w, h - 2, c); R(x + 1, y, w - 2, 1, up(c, 0.42)); R(x + 1, y + h - 1, w - 2, 1, dn(c, 0.36))

func _top(c: Color, t: Color) -> void:
	new_im(80, 48)
	for q in [[8, 5, 15, 40], [55, 9, 12, 33], [14, 14, 56, 22], [28, 8, 24, 34]]: R(q[0] + 1, q[1] + 2, q[2], q[3], Color(0.07, 0.04, 0.05, 0.26))
	# arka aks, dişli ve fren diski; ön akslar
	R(14, 12, 2, 24, STEEL); R(15, 12, 1, 24, dn(STEEL, 0.3)); R(13, 29, 4, 5, Color("#e0b04a")); R(14, 30, 2, 3, INK); R(13, 14, 4, 4, Color("#7a828f"))
	R(59, 13, 2, 22, STEEL); L(52, 23, 60, 14, dn(STEEL, 0.2)); L(52, 24, 60, 33, dn(STEEL, 0.2))
	_slick(8, 3, 15, 11); _slick(8, 34, 15, 11); _slick(55, 7, 12, 7); _slick(55, 34, 12, 7)
	for q in [[13, 13], [13, 34], [59, 14], [59, 33]]: R(q[0], q[1], 4, 1, Color("#e0b04a")) # jant göbekleri
	# boru şasi ve taban sacı
	R(24, 15, 40, 18, Color("#565d6b")); R(26, 17, 36, 14, Color("#474d5a"))
	for y in [14, 33]: R(16, y, 50, 1, up(STEEL, 0.2)); R(16, y + 1, 50, 1, dn(STEEL, 0.25))
	for x in [24, 44, 65]: R(x, 15, 1, 18, STEEL)
	# arka tampon
	_pod(2, 9, 5, 30, Color("#343844")); R(3, 12, 2, 24, c); R(3, 21, 2, 6, t); R(6, 15, 2, 1, STEEL); R(6, 32, 2, 1, STEEL)
	# yan havuzlar
	for y in [7, 34]: _pod(28, y, 24, 7, c); R(31, y + 3, 14, 1, t); R(47, y + 2, 3, 3, t); R(29, y + 1, 1, 5, up(c, 0.3))
	# ön burun: geniş kavisli tampon ve gösterge kapağı
	for k in range(30): var bend: int = int(pow(absf(k - 14.5) / 14.5, 2.4) * 5.0); R(70 - bend, 9 + k, 5, 1, c if k > 1 and k < 28 else dn(c, 0.25)); P(74 - bend, 9 + k, up(c, 0.4)); P(71 - bend, 9 + k, t if k > 4 and k < 25 else c)
	_pod(62, 17, 9, 14, c); R(63, 19, 7, 10, WHITE); R(65, 22, 1, 4, INK); R(67, 21, 1, 6, INK); R(66, 24, 3, 1, INK)
	# motor (sağda), egzoz, zincir; solda radyatör
	R(27, 27, 12, 7, Color("#7a828f")); for k in range(28, 39, 2): R(k, 27, 1, 7, Color("#c9ced8")); R(29, 33, 7, 2, Color("#3a3f4b")); R(38, 29, 3, 3, Color("#c8382c"))
	R(17, 31, 11, 1, Color("#2a2c36")); R(20, 35, 9, 2, Color("#c9743a")); R(11, 35, 10, 2, STEEL); P(10, 36, INK)
	R(27, 14, 9, 4, Color("#30333f")); for k in range(28, 36, 2): R(k, 14, 1, 4, Color("#5a6272"))
	# koltuk ve sürücü
	R(27, 17, 15, 14, INK); R(28, 18, 13, 12, Color("#2f323d")); R(28, 18, 2, 12, Color("#565c6b"))
	R(41, 19, 15, 4, dn(c, 0.14)); R(41, 25, 15, 4, dn(c, 0.14)); R(41, 19, 15, 1, up(c, 0.12)); R(41, 25, 15, 1, up(c, 0.12)); R(55, 19, 4, 4, WHITE); R(55, 25, 4, 4, WHITE) # bacaklar
	R(43, 22, 6, 4, Color("#d8dce2")) # depo
	R(31, 15, 8, 18, c); R(31, 15, 8, 2, up(c, 0.3)); R(31, 31, 8, 2, dn(c, 0.3)); R(33, 17, 2, 14, t) # omuzlar
	for q in [[38, 16, 47, 19], [38, 31, 47, 28]]: for k in range(3): L(q[0], q[1] - 1 + k, q[2], q[3] - 1 + k, c if k < 2 else dn(c, 0.3))
	R(47, 18, 2, 3, WHITE); R(47, 27, 2, 3, WHITE)
	R(49, 18, 2, 12, INK); R(48, 19, 1, 10, INK); R(50, 21, 3, 6, Color("#3a3f4b")) # direksiyon
	E(35, 23.5, 5.6, 5.4, INK); E(35, 23.5, 4.8, 4.6, WHITE); R(31, 23, 7, 2, c); R(38, 20, 2, 8, Color("#25465f")); R(38, 21, 1, 3, Color("#8fd0e4")); R(32, 20, 4, 1, Color("#ffffff"))

func _side(c: Color, t: Color) -> void:
	new_im(80, 36)
	R(10, 33, 62, 1, Color(0.07, 0.04, 0.05, 0.5))
	R(14, 27, 50, 1, up(STEEL, 0.2)); R(14, 28, 50, 1, dn(STEEL, 0.3)) # alt boru
	L(20, 27, 24, 15, STEEL); L(21, 27, 25, 15, dn(STEEL, 0.2)); L(56, 27, 46, 17, STEEL) # koltuk ve direksiyon kolonu
	R(22, 20, 10, 6, Color("#7a828f")); for k in range(22, 32, 2): R(k, 19, 1, 6, Color("#c9ced8")); R(24, 17, 5, 2, Color("#c8382c")); L(12, 26, 22, 24, Color("#c9743a")); R(6, 25, 8, 2, STEEL) # motor ve egzoz
	for y in range(13, 27): R(23 + (y - 13) / 4, y, 3, 1, Color("#2f323d")) # koltuk sırtı
	# sürücü
	for y in range(12, 25): R(26 + (y - 12) / 4, y, 9, 1, c if y > 13 else up(c, 0.3))
	R(28, 17, 3, 7, dn(c, 0.25)); R(27, 14, 2, 9, t)
	for k in range(3): L(33, 14 + k, 43, 17 + k, up(c, 0.12) if k == 0 else dn(c, 0.12)); L(35, 22 + k, 47, 18 + k, c); L(47, 18 + k, 56, 24 + k, dn(c, 0.14))
	R(42, 17, 3, 3, WHITE); R(55, 23, 5, 3, WHITE)
	L(43, 13, 47, 21, INK); L(44, 13, 48, 21, INK)
	E(31, 7, 5.6, 5.8, WHITE); R(33, 5, 5, 4, Color("#25465f")); R(34, 5, 3, 1, Color("#8fd0e4")); R(26, 8, 9, 2, c); R(28, 2, 5, 1, Color("#ffffff"))
	# plastikler
	_pod(27, 24, 25, 6, c); R(30, 27, 15, 1, t); R(47, 25, 3, 3, t)
	for k in range(14): R(58 + k, 21 + k / 2, 2, 9 - k / 3, c if k > 1 else up(c, 0.3)); 
	R(58, 20, 6, 1, up(c, 0.4)); R(62, 24, 6, 4, WHITE); R(64, 25, 1, 3, INK); R(66, 25, 1, 3, INK); R(70, 28, 6, 3, c); R(70, 28, 6, 1, up(c, 0.4))
	_pod(3, 20, 5, 8, Color("#343844")); R(4, 22, 2, 4, c)
	for q in [[14, 27.0, 6.0], [58, 28.4, 4.6]]:
		E(q[0], q[1], q[2], q[2], TIRE); E(q[0], q[1], q[2] * 0.56, q[2] * 0.56, Color("#e0b04a")); E(q[0], q[1], q[2] * 0.3, q[2] * 0.3, INK); L(q[0] - 3, int(q[1] - q[2]) + 1, q[0] + 1, int(q[1] - q[2]) + 1, Color("#4a4d5a"))
