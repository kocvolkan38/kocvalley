class_name FxArt
extends RefCounted
## agent-sprite-forge (OKLab palet kilitli) piksel sanat animasyonlu VFX ve özel dekor yükleyici.
## Her görsel 1x sanat pikselinde saklanır, dünyada 2x (nearest) çizilir.

const GROUPS := {
	"fx_nitro": ["res://assets/sprites/fx/fx_nitro_%d.png", 6],
	"fx_backfire": ["res://assets/sprites/fx/fx_backfire_%d.png", 5],
	"fx_smoke": ["res://assets/sprites/fx/fx_smoke_%d.png", 6],
	"fx_dust": ["res://assets/sprites/fx/fx_dust_%d.png", 6],
	"fx_spark": ["res://assets/sprites/fx/fx_spark_%d.png", 5],
	"fx_confetti": ["res://assets/sprites/fx/fx_confetti_%d.png", 6],
	"prop_race_flag": ["res://assets/sprites/props_anim/prop_race_flag_%d.png", 4],
	"prop_hand_flag": ["res://assets/sprites/props_anim/prop_hand_flag_%d.png", 4],
	"prop_fest_lantern": ["res://assets/sprites/props_anim/prop_fest_lantern_%d.png", 4],
	"prop_shop_diag": ["res://assets/sprites/props_anim/prop_shop_diag_%d.png", 4],
	"prop_tow_truck": ["res://assets/sprites/props_anim/prop_tow_truck_%d.png", 2],
}

static var _cache: Dictionary = {}

static func _load_group(id: String) -> Array:
	if _cache.has(id): return _cache[id]
	var arr: Array = []
	if GROUPS.has(id):
		var tpl: String = str(GROUPS[id][0])
		var n: int = int(GROUPS[id][1])
		for i in range(n):
			var p := tpl % i
			if ResourceLoader.exists(p):
				arr.append(load(p))
	_cache[id] = arr
	return arr

static func count(id: String) -> int:
	return _load_group(id).size()

static func frame(id: String, idx: int) -> Texture2D:
	var arr := _load_group(id)
	if arr.is_empty(): return null
	var n := arr.size()
	return arr[((idx % n) + n) % n]

## 0.0..1.0 yaşam ilerlemesine göre tek seferlik VFX karesi döndürür.
static func frame_at(id: String, progress: float) -> Texture2D:
	var arr := _load_group(id)
	if arr.is_empty(): return null
	var i := clampi(int(floor(clampf(progress, 0.0, 0.999) * float(arr.size()))), 0, arr.size() - 1)
	return arr[i]

## Araç arkasında (yerel uzayda, sola bakan) nitro alevi veya vites/turbo egzoz patlaması çizer.
static func draw_exhaust_fx(ci: CanvasItem, tail_pos: Vector2, is_nitro: bool, backfire_u: float, clock: float) -> void:
	if is_nitro:
		var tex: Texture2D = frame("fx_nitro", int(clock * 18.0))
		if tex:
			var sz := tex.get_size() * 2.0
			ci.draw_texture_rect(tex, Rect2(Vector2(tail_pos.x - sz.x + 8.0, tail_pos.y - sz.y * 0.5), sz), false)
		else:
			ci.draw_colored_polygon(PackedVector2Array([tail_pos + Vector2(0, -5), tail_pos + Vector2(-26, 0), tail_pos + Vector2(0, 5)]), Color("#36e0ee"))
	elif backfire_u >= 0.0 and backfire_u < 1.0:
		var tex: Texture2D = frame_at("fx_backfire", backfire_u)
		if tex:
			var sz := tex.get_size() * 2.0
			ci.draw_texture_rect(tex, Rect2(Vector2(tail_pos.x - sz.x + 6.0, tail_pos.y + 6.0 - sz.y * 0.5), sz), false)
