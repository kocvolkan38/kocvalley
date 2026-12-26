@tool
extends SceneTree
## Future helper to slice 2x2 or 3x3 Nano Banana isometric sprite sheets on #FF00FF magenta
## into individual transparent PNGs with flood-fill chroma key & edge despill.
## Usage: Godot --headless --path ./godot --script res://tools/slice_nano_banana_iso.gd -- <sheet_path> <cols> <rows> <out_size> <name1,name2,...>

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 5:
		print("Usage: -- <sheet_path> <cols> <rows> <out_size> <name1,name2,...>")
		quit()
		return
	var img := Image.new()
	if img.load(args[0]) != OK:
		push_error("Could not load: " + args[0])
		quit()
		return
	img.convert(Image.FORMAT_RGBA8)
	var cols: int = int(args[1])
	var rows: int = int(args[2])
	var out_sz: int = int(args[3])
	var names: PackedStringArray = args[4].split(",")
	var cw: int = img.get_width() / cols
	var ch: int = img.get_height() / rows
	var idx: int = 0
	for r in range(rows):
		for c in range(cols):
			if idx >= names.size(): break
			var cell: Image = img.get_region(Rect2i(c * cw, r * ch, cw, ch))
			_chroma_key_magenta(cell)
			var trimmed: Image = _trim_and_fit(cell, out_sz)
			trimmed.save_png("res://assets/sprites/" + names[idx].strip_edges() + ".png")
			print("Saved res://assets/sprites/" + names[idx].strip_edges() + ".png")
			idx += 1
	quit()

func _is_magenta(c: Color) -> bool:
	return c.r > 0.65 and c.b > 0.65 and c.g < 0.35 and (c.r - c.g) > 0.38 and (c.b - c.g) > 0.38

func _chroma_key_magenta(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue: Array[Vector2i] = []
	for x in range(w):
		queue.append(Vector2i(x, 0))
		queue.append(Vector2i(x, h - 1))
	for y in range(h):
		queue.append(Vector2i(0, y))
		queue.append(Vector2i(w - 1, y))
	var head: int = 0
	while head < queue.size():
		var p: Vector2i = queue[head]
		head += 1
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h: continue
		var k: int = p.y * w + p.x
		if visited[k] != 0: continue
		visited[k] = 1
		var c: Color = img.get_pixel(p.x, p.y)
		if _is_magenta(c):
			img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
			queue.append(Vector2i(p.x + 1, p.y))
			queue.append(Vector2i(p.x - 1, p.y))
			queue.append(Vector2i(p.x, p.y + 1))
			queue.append(Vector2i(p.x, p.y - 1))
	# Edge despill
	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0 and c.r > 0.55 and c.b > 0.55 and c.g < 0.45 and (minf(c.r, c.b) - c.g) > 0.25:
				img.set_pixel(x, y, Color(0, 0, 0, 0))

func _trim_and_fit(img: Image, out_sz: int) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var minx: int = w; var miny: int = h; var maxx: int = 0; var maxy: int = 0
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.2:
				minx = mini(minx, x); miny = mini(miny, y)
				maxx = maxi(maxx, x); maxy = maxi(maxy, y)
	if maxx <= minx or maxy <= miny:
		return img
	var sub: Image = img.get_region(Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1))
	var scale: float = float(out_sz - 12) / float(maxi(sub.get_width(), sub.get_height()))
	var nw: int = maxi(1, int(round(sub.get_width() * scale)))
	var nh: int = maxi(1, int(round(sub.get_height() * scale)))
	sub.resize(nw, nh, Image.INTERPOLATE_NEAREST)
	var out := Image.create(out_sz, out_sz, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(sub, Rect2i(0, 0, nw, nh), Vector2i((out_sz - nw) / 2, out_sz - nh - 6))
	return out
