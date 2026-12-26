extends "res://tools/pixel_kit.gd"
## Yağmurdan sonra yolda kalan su birikintileri (pud_0 .. pud_7). Tek dolu renk; ıslak kenar bir ton koyu, üst kıyıda ince parıltı.
## Gökyüzü tonu ve yansımalar oyunda eklenir (scripts/world/world_mirror.gd).

const SHAPES := [
	[46, 20, [[17, 10, 15, 8], [32, 11, 12, 7]]], [44, 18, [[16, 9, 14, 7], [30, 8, 12, 6], [24, 12, 12, 5]]], [30, 14, [[12, 7, 10, 6], [21, 7, 7, 4]]], [56, 22, [[20, 11, 18, 9], [38, 10, 15, 8], [30, 15, 14, 6]]],
	[54, 26, [[18, 10, 16, 9], [34, 16, 18, 9]]], [24, 12, [[11, 6, 10, 5]]], [50, 17, [[14, 9, 12, 6], [28, 7, 12, 5], [39, 10, 9, 5]]], [40, 24, [[20, 9, 17, 8], [17, 16, 12, 7]]],
]

func _init() -> void:
	for k in range(SHAPES.size()):
		var q: Array = SHAPES[k]; new_im(q[0], q[1])
		var base := Color("#7189a0"); var rng := RandomNumberGenerator.new(); rng.seed = 90 + k
		var ph: float = rng.randf() * TAU
		for y in range(q[1]):
			for x in range(q[0]):
				for e in q[2]:
					var v := Vector2((x + 0.5 - e[0]) / float(e[2]), (y + 0.5 - e[1]) / float(e[3])); var a: float = v.angle()
					if v.length() < 0.92 + 0.09 * sin(a * 3.0 + ph) + 0.05 * sin(a * 7.0 + ph * 2.0): im.set_pixel(x, y, base); break
		var src: Image = im.duplicate()
		for y in range(q[1]):
			for x in range(q[0]):
				if src.get_pixel(x, y).a < 0.5: continue
				var top: bool = y == 0 or src.get_pixel(x, y - 1).a < 0.5; var low: bool = y == q[1] - 1 or src.get_pixel(x, y + 1).a < 0.5
				var side: bool = x == 0 or x == q[0] - 1 or src.get_pixel(x - 1, y).a < 0.5 or src.get_pixel(x + 1, y).a < 0.5
				if top: im.set_pixel(x, y, Color("#2f3a48"))
				elif low: im.set_pixel(x, y, Color("#b4c9d8") if (x + k) % 9 < 6 else Color("#8ba2b6"))
				elif side: im.set_pixel(x, y, Color("#414f60"))
				elif y > 1 and src.get_pixel(x, y - 2).a < 0.5: im.set_pixel(x, y, Color("#5c7288"))
		im.save_png(DIR + "pud_%d.png" % k)
	print("BIRIKINTILER ", SHAPES.size()); quit()
