extends Control
class_name CornerMinimap
## Ultra-fast cached Corner Minimap: pre-bakes roads, water, and buildings once per scene
## into a single ImageTexture, and updates the live player/race markers at 12 Hz.

var _cached_scene: String = ""
var _cached_tex: ImageTexture
var _accum: float = 0.0

func _process(delta: float) -> void:
	_accum += delta
	if _accum >= 0.08:
		_accum = 0.0
		queue_redraw()

func _rebuild_cache(sc: Dictionary) -> void:
	var sid: String = str(sc.get("id", ""))
	_cached_scene = sid
	var mw: int = maxi(1, int(sc.get("width", 40)))
	var mh: int = maxi(1, int(sc.get("height", 30)))
	var iw: int = 160
	var ih: int = 104
	var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)
	img.fill(Color("#5c9244"))

	var tiles: Array = sc.get("tiles", [])
	var sx: float = float(iw) / float(mw)
	var sy: float = float(ih) / float(mh)
	for y in range(tiles.size()):
		var row: Array = tiles[y]
		var py0: int = int(floor(float(y) * sy))
		var py1: int = mini(ih, int(ceil(float(y + 1) * sy)))
		for x in range(row.size()):
			var t: String = str(row[x])
			var c := Color(0, 0, 0, 0)
			if t == "road" or t == "road_h" or t == "road_v": c = Color("#464b57")
			elif t == "sidewalk": c = Color("#c4b69e")
			elif t == "water": c = Color("#2e7db0")
			elif t == "dirt": c = Color("#b88c56")
			else: continue
			var px0: int = int(floor(float(x) * sx))
			var px1: int = mini(iw, int(ceil(float(x + 1) * sx)))
			for yy in range(py0, py1):
				for xx in range(px0, px1):
					img.set_pixel(xx, yy, c)

	for b in sc.get("buildings", []):
		var bx0: int = maxi(0, int(floor(float(b["x"]) * sx)))
		var by0: int = maxi(0, int(floor(float(b["y"]) * sy)))
		var bx1: int = mini(iw, int(ceil((float(b["x"]) + float(b["w"])) * sx)))
		var by1: int = mini(ih, int(ceil((float(b["y"]) + float(b["h"])) * sy)))
		var bc := Color("#3a72b8") if bool(b.get("isPlayerShop", false)) else Color("#c96b38")
		for yy in range(by0, by1):
			for xx in range(bx0, bx1):
				img.set_pixel(xx, yy, bc)

	_cached_tex = ImageTexture.create_from_image(img)

func _draw() -> void:
	if GameState.s.is_empty(): return
	var sid: String = str(GameState.s["currentScene"])
	var sc: Dictionary = Catalog.get_scene(sid)
	if sc.is_empty() or not bool(sc.get("isExterior", false)):
		return
	if _cached_scene != sid or _cached_tex == null:
		_rebuild_cache(sc)

	var sz: Vector2 = size
	draw_rect(Rect2(Vector2(3, 3), sz), Color(0.08, 0.04, 0.02, 0.38))
	draw_rect(Rect2(Vector2.ZERO, sz), Color("#3b2112"))
	draw_rect(Rect2(3, 3, sz.x - 6, sz.y - 6), Color("#8c552b"))
	draw_rect(Rect2(5, 5, sz.x - 10, sz.y - 10), Color("#f4e5c3"))
	var inner := Rect2(7, 7, sz.x - 14, sz.y - 14)
	if _cached_tex:
		draw_texture_rect(_cached_tex, inner, false)

	var mw: float = maxf(1.0, float(sc.get("width", 40)))
	var mh: float = maxf(1.0, float(sc.get("height", 30)))
	# Active night race beacon
	var nr: Dictionary = GameState.s.get("nightRace", {})
	if not nr.is_empty() and str(nr.get("scene", "")) == sid and not bool(nr.get("completedTonight", false)):
		var rx: float = inner.position.x + (float(nr["startX"]) / mw) * inner.size.x
		var ry: float = inner.position.y + (float(nr["startY"]) / mh) * inner.size.y
		draw_circle(Vector2(rx, ry), 4.5, Color("#36f5ff"))

	# Player dot
	var px: float = inner.position.x + (float(GameState.s["playerX"]) / 32.0 / mw) * inner.size.x
	var py: float = inner.position.y + (float(GameState.s["playerY"]) / 32.0 / mh) * inner.size.y
	draw_circle(Vector2(px, py), 4.0, Color("#ffffff"))
	draw_circle(Vector2(px, py), 2.5, Color("#ff3b30"))
