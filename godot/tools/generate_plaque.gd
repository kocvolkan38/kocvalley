extends "res://tools/pixel_kit.gd"
## Hikaye sonunda sanayi girişine dikilen Altın Anahtar plaketi (ind_plaque, 40×48): taş kaide, pirinç levha, anahtar kabartması.
## Çalıştır: godot --headless --path godot -s tools/generate_plaque.gd

func _init() -> void:
	new_im(40, 48)
	var stone := Color("#a89a88"); var brass := Color("#d9a438")
	# Kaide: iki basamak ve gövde
	R(3, 41, 34, 5, dn(stone, 0.22)); R(3, 41, 34, 2, up(stone, 0.18))
	R(6, 36, 28, 5, stone); R(6, 36, 28, 1, up(stone, 0.3)); R(29, 37, 5, 4, dn(stone, 0.2))
	R(8, 10, 24, 26, stone); R(27, 10, 5, 26, dn(stone, 0.18)); R(8, 10, 2, 26, up(stone, 0.2))
	for k in range(34): var x: int = 8 + int(hsh(k, 3) * 23.0); var y: int = 11 + int(hsh(k, 9) * 24.0); P(x, y, dn(stone, 0.14) if k % 2 == 0 else up(stone, 0.14))
	# Üst taş: hafif kemer
	R(7, 8, 26, 3, up(stone, 0.12)); R(9, 6, 22, 2, up(stone, 0.2)); R(12, 5, 16, 1, up(stone, 0.28)); R(28, 8, 5, 3, dn(stone, 0.12))
	# Pirinç levha
	R(11, 13, 18, 20, dn(brass, 0.34)); R(12, 14, 16, 18, brass); R(12, 14, 16, 1, up(brass, 0.55)); R(12, 14, 1, 18, up(brass, 0.4)); R(27, 15, 1, 17, dn(brass, 0.25)); R(13, 31, 15, 1, dn(brass, 0.25))
	for q in [[13, 15], [26, 15], [13, 30], [26, 30]]: P(q[0], q[1], Color("#6a4214"))
	# Anahtar kabartması
	var k1 := Color("#7a4a14"); var k2 := Color("#fff0b4")
	E(20, 18.5, 3.2, 3.2, k1); E(20, 18.5, 1.3, 1.3, brass); R(19, 21, 2, 6, k1); R(21, 23, 2, 1, k1); R(21, 25, 2, 1, k1); P(18, 17, k2); R(19, 22, 1, 4, k2)
	# Yazı satırları (okunacak metin oyunda gösterilir)
	R(15, 28, 10, 1, k1); R(17, 30, 6, 1, k1)
	# Dibinde çiçek
	for q in [[4, 40, "#e0504a"], [6, 41, "#f2c230"], [33, 40, "#e0504a"], [35, 41, "#f0ece4"]]: R(q[0], q[1], 2, 2, Color(q[2])); P(q[0], q[1] + 2, Color("#4a8a3a")); P(q[0] + 1, q[1] + 2, Color("#3a6e30"))
	_outline()
	im.save_png(DIR + "ind_plaque.png")
	print("PLAKET TAMAM"); quit()
