@tool
extends SceneTree
## Cleanly slices, flood-fill chroma-keys (#FF00FF), despills pink fringes, trims, and saves
## Nano Banana isometric building sheets (2x2 -> 256x256) and Front+Rear car sheets (4x2 -> 512x256)!

const BRAIN := "/Users/volkankoc/.gemini/antigravity/brain/0bb7775b-611e-4145-af35-d0c0b7a296d1/"
const OUT := "res://assets/sprites/"

func _init() -> void:
	print("[NBImport] Importing Nano Banana isometric buildings & real-model cars...")
	# 1. Single hero building: Koç Oto Tamir
	_import_single("res://assets/nano_banana_iso/iso_b_repair_shop.jpg", "b_shop_player", 288)

	# 2. All 20 buildings from 5 Nano Banana 2x2 sheets!
	_import_grid(BRAIN + "turkish_buildings_spritesheet_1798277187176.jpg", 2, 2, 288, ["b_home", "b_garage", "b_cottage", "b_townhall"])
	_import_grid(BRAIN + "isometric_buildings_2x2_sheet_1798277183769.jpg", 2, 2, 288, ["b_shop_rival", "b_parts", "b_gas_station", "b_junk_shack"])
	_import_grid(BRAIN + "turkish_buildings_sheet_1798277239483.jpg", 2, 2, 288, ["b_market", "b_restaurant", "b_barber", "b_clothes"])
	_import_grid(BRAIN + "isometric_shops_sprite_sheet_2x2_1798277183664.jpg", 2, 2, 288, ["b_shoes", "b_furniture", "b_appliances", "b_vacant"])
	_import_grid(BRAIN + "tuner_workshops_2x2_spritesheet_1798277241379.jpg", 2, 2, 288, ["b_tuner_paint", "b_tuner_body", "b_tuner_neon", "b_tuner_engine"])

	# 3. ALL 20 REAL-MODEL VEHICLES from 5 Nano Banana 4x2 sheets (512x256 Front+Rear HD pairs!)
	_import_car_4x2(BRAIN + "cars_isometric_sprite_sheet_1798277252169.jpg", ["v_peugeot_206", "v_dogan_mint", "v_tuner_skyline", "v_tuner_supra"])
	_import_car_4x2(BRAIN + "jdm_euro_isometric_car_spritesheet_1798277434582.jpg", ["v_tuner_rx7", "v_tuner_civic", "v_tuner_evo", "v_tuner_e36"])
	_import_car_4x2(BRAIN + "vehicle_isometric_spritesheet_1798277495375.jpg", ["v_tuner_s15", "v_taxi", "v_dogan_scrap", "v_scooter"])
	_import_car_4x2(BRAIN + "vehicle_spritesheet_90s_iso_1798277505292.jpg", ["v_hatchback", "v_sedan", "v_suv", "v_pickup"])
	_import_car_4x2(BRAIN + "vehicle_sprites_sheet_1798277565759.jpg", ["v_van", "v_sport", "v_classic_coupe", "v_dogan_mid"])

	# 4. 4 Seasonal Trees + Octagonal Town Fountain + Simit & Kokoreç Cart (3x2 sheet!)
	_import_grid(BRAIN + "seasonal_trees_turkish_town_spritesheet_1798277553603.jpg", 3, 2, 224, [
		"p_tree_spring", "p_tree_summer", "p_tree_autumn",
		"p_tree_winter", "p_fountain", "p_food_cart"
	], true)

	print("[NBImport] Done! All 21 buildings + 20 real-model Front/Rear cars + 6 nature/landmarks imported!")
	quit()

func _try_import_optional_sheets() -> void:
	var dir := DirAccess.open(BRAIN)
	if not dir: return
	# Any newly generated sheets will be explicitly added by filename when ready.
	pass

func _is_magenta(c: Color) -> bool:
	# Generous magenta detector for JPEG-compressed #FF00FF backgrounds
	return c.r > 0.52 and c.b > 0.52 and c.g < 0.44 and (minf(c.r, c.b) - c.g) > 0.24

func _chroma_key(img: Image, clear_interior_holes: bool = false) -> void:
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var vis := PackedByteArray()
	vis.resize(w * h)
	var q: Array[Vector2i] = []
	for x in range(w):
		q.append(Vector2i(x, 0))
		q.append(Vector2i(x, h - 1))
	for y in range(h):
		q.append(Vector2i(0, y))
		q.append(Vector2i(w - 1, y))
	var head: int = 0
	while head < q.size():
		var p: Vector2i = q[head]
		head += 1
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h: continue
		var idx: int = p.y * w + p.x
		if vis[idx] != 0: continue
		vis[idx] = 1
		var c: Color = img.get_pixel(p.x, p.y)
		if _is_magenta(c):
			img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
			q.append(Vector2i(p.x + 1, p.y))
			q.append(Vector2i(p.x - 1, p.y))
			q.append(Vector2i(p.x, p.y + 1))
			q.append(Vector2i(p.x, p.y - 1))

	if clear_interior_holes:
		# Remove enclosed pure #FF00FF magenta pockets (e.g., under GT rear wings & between tree branches)
		# Safe for cherry blossoms (high green) and red taillights (low blue)!
		for y in range(h):
			for x in range(w):
				var c: Color = img.get_pixel(x, y)
				if c.a > 0.05 and c.r > 0.72 and c.b > 0.72 and c.g < 0.26:
					img.set_pixel(x, y, Color(0, 0, 0, 0))

	# 2-pass edge fringe cleanup & magenta despill!
	for _pass in range(2):
		var copy: Image = img.duplicate()
		for y in range(1, h - 1):
			for x in range(1, w - 1):
				var c: Color = copy.get_pixel(x, y)
				if c.a < 0.05: continue
				var adj_trans: bool = (copy.get_pixel(x - 1, y).a < 0.1 or copy.get_pixel(x + 1, y).a < 0.1 or copy.get_pixel(x, y - 1).a < 0.1 or copy.get_pixel(x, y + 1).a < 0.1)
				if not adj_trans: continue
				var mag: float = minf(c.r, c.b) - c.g
				if mag > 0.18 and c.r > 0.45 and c.b > 0.45:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif mag > 0.06:
					# Despill pink tint from outer edge pixel
					var clamped_rb: float = minf(c.r, c.g + 0.05)
					img.set_pixel(x, y, Color(clamped_rb, c.g, minf(c.b, c.g + 0.05), c.a))

func _trim_fit(img: Image, out_w: int, out_h: int, bottom_pad: int = 8) -> Image:
	var w: int = img.get_width(); var h: int = img.get_height()
	var minx: int = w; var miny: int = h; var maxx: int = 0; var maxy: int = 0
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.25:
				minx = mini(minx, x); miny = mini(miny, y)
				maxx = maxi(maxx, x); maxy = maxi(maxy, y)
	var out := Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	if maxx <= minx or maxy <= miny:
		return out
	var sub: Image = img.get_region(Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1))
	var scale: float = minf(float(out_w - 12) / float(sub.get_width()), float(out_h - bottom_pad - 6) / float(sub.get_height()))
	var nw: int = maxi(1, int(round(sub.get_width() * scale)))
	var nh: int = maxi(1, int(round(sub.get_height() * scale)))
	sub.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	# Harden alpha edges slightly after Lanczos so pixel outlines stay crisp
	for y in range(nh):
		for x in range(nw):
			var c: Color = sub.get_pixel(x, y)
			if c.a < 0.35: sub.set_pixel(x, y, Color(0, 0, 0, 0))
			elif c.a > 0.72: sub.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	out.blit_rect(sub, Rect2i(0, 0, nw, nh), Vector2i((out_w - nw) / 2, out_h - nh - bottom_pad))
	return out

func _import_single(path: String, out_name: String, sz: int) -> void:
	var img := Image.new()
	if img.load(path) != OK:
		push_warning("Missing: " + path)
		return
	_chroma_key(img)
	var final := _trim_fit(img, sz, sz, 10)
	final.save_png(OUT + out_name + ".png")
	print("  + " + out_name + ".png")

func _import_grid(path: String, cols: int, rows: int, sz: int, names: Array, clear_holes: bool = false) -> void:
	var img := Image.new()
	if img.load(path) != OK:
		push_warning("Missing sheet: " + path)
		return
	var cw: int = img.get_width() / cols
	var ch: int = img.get_height() / rows
	var idx: int = 0
	for r in range(rows):
		for c in range(cols):
			if idx >= names.size(): break
			var cell: Image = img.get_region(Rect2i(c * cw, r * ch, cw, ch))
			_chroma_key(cell, clear_holes)
			var final := _trim_fit(cell, sz, sz, 10)
			final.save_png(OUT + str(names[idx]) + ".png")
			print("  + " + str(names[idx]) + ".png")
			idx += 1

func _import_car_4x2(path: String, car_names: Array) -> void:
	var img := Image.new()
	if img.load(path) != OK:
		push_warning("Missing car sheet: " + path)
		return
	var cw: int = img.get_width() / 4
	var ch: int = img.get_height() / 2
	for c in range(mini(4, car_names.size())):
		# Top row = Front-Right 3/4, Bottom row = Rear-Right 3/4 -> pack into 512x256 (2 frames of 256x256)!
		var front_cell: Image = img.get_region(Rect2i(c * cw, 0, cw, ch))
		var rear_cell: Image = img.get_region(Rect2i(c * cw, ch, cw, ch))
		_chroma_key(front_cell, true)
		_chroma_key(rear_cell, true)
		var f_fit := _trim_fit(front_cell, 256, 256, 22)
		var r_fit := _trim_fit(rear_cell, 256, 256, 22)
		var pair := Image.create(512, 256, false, Image.FORMAT_RGBA8)
		pair.fill(Color(0, 0, 0, 0))
		pair.blit_rect(f_fit, Rect2i(0, 0, 256, 256), Vector2i(0, 0))
		pair.blit_rect(r_fit, Rect2i(0, 0, 256, 256), Vector2i(256, 0))
		pair.save_png(OUT + str(car_names[c]) + ".png")
		print("  + " + str(car_names[c]) + ".png (512x256 Front+Rear HD)")
