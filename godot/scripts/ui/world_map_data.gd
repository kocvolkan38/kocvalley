extends RefCounted
## Dünya haritasının yer planı: hem çizen araç (tools/generate_world_map.gd) hem oyundaki pencere (world_map_view.gd) buradan okur.
## Ölçü sanat pikselidir, ekranda 2 kat görünür.

const SIZE := Vector2i(404, 204)
const SPOTS := {
	"home_yard": Vector2i(62, 92), "town_center": Vector2i(172, 78), "industrial_zone": Vector2i(296, 82), "valley_highway": Vector2i(202, 146),
	"hurdalik": Vector2i(326, 130), "koc_pist": Vector2i(116, 132), "drag_strip": Vector2i(52, 170), "sarikum": Vector2i(346, 178)
}
const ROADS := [
	[Vector2(62, 96), Vector2(96, 84), Vector2(134, 90), Vector2(172, 84)], [Vector2(172, 84), Vector2(214, 90), Vector2(252, 80), Vector2(296, 88)],
	[Vector2(296, 88), Vector2(322, 104), Vector2(326, 134)], [Vector2(326, 134), Vector2(306, 156), Vector2(344, 180)],
	[Vector2(172, 84), Vector2(178, 112), Vector2(202, 150)], [Vector2(202, 150), Vector2(250, 142), Vector2(270, 112), Vector2(296, 88)],
	[Vector2(62, 96), Vector2(76, 116), Vector2(66, 142), Vector2(116, 158), Vector2(202, 150)], [Vector2(130, 157), Vector2(126, 148), Vector2(118, 142)], [Vector2(74, 147), Vector2(62, 158), Vector2(52, 172)]
]
const RIVER := [Vector2(246, 30), Vector2(236, 52), Vector2(248, 72), Vector2(238, 98), Vector2(226, 116), Vector2(236, 134), Vector2(224, 164), Vector2(164, 172), Vector2(120, 178), Vector2(92, 190), Vector2(84, 210)]

## Noktalardan geçen yumuşak eğri, adım başına yaklaşık bir piksel
static func curve(p: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(p.size() - 1):
		var a: Vector2 = p[maxi(0, i - 1)]; var b: Vector2 = p[i]; var c: Vector2 = p[i + 1]; var d: Vector2 = p[mini(p.size() - 1, i + 2)]
		var n: int = maxi(2, int(b.distance_to(c)))
		for k in range(n): out.append(b.cubic_interpolate(c, a, d, float(k) / n))
	out.append(p[-1])
	return out
