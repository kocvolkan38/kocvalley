extends Control
class_name VinylStudioWidget
## Katmanlı vinil tasarımı: 12 desen, 12 renk, konum, ölçek, açı, saydamlık ve katman sırası.

const SHAPES: Array = [
	{"id": "twin_stripes", "name": "Çift Yarış Şeridi"},
	{"id": "center_stripe", "name": "Merkez Şerit"},
	{"id": "side_slash", "name": "Drift Şeridi"},
	{"id": "flame", "name": "Yan Alev Deseni"},
	{"id": "tribal", "name": "Tribal Dalga"},
	{"id": "lightning", "name": "Şimşek"},
	{"id": "checker", "name": "Damalı Yarış"},
	{"id": "star", "name": "Yıldız"},
	{"id": "number_circle", "name": "Yarış Numarası"},
	{"id": "arrow", "name": "Hız Oku"},
	{"id": "carbon_hood", "name": "Karbon Kaput"},
	{"id": "tear", "name": "Pençe Çiziği"},
]

const PALETTE: Array = [
	"#ffffff", "#181c24", "#ff2a3c", "#ff7a18", "#ffd428", "#36e85c",
	"#00f0ff", "#2468f0", "#9c38ff", "#ff38c8", "#c8ced8", "#d4a438"
]

var vehicle: Dictionary = {}
var selected_idx: int = -1
var _preview: Control
var _layer_list: VBoxContainer
var _props_box: VBoxContainer

## Static shared renderer — draws custom vinyl layers onto ANY car (in preview OR in game world)!
static func draw_vinyl_layers(ci: CanvasItem, layers: Array, car_w: float, car_h: float) -> void:
	for ly in layers:
		if not bool(ly.get("visible", true)): continue
		var col := Color(str(ly.get("color", "#ffffff")))
		col.a = clampf(float(ly.get("alpha", 0.92)), 0.1, 1.0)
		var lx: float = float(ly.get("x", 0.0)) * car_w * 0.45
		var ly_pos: float = float(ly.get("y", 0.0)) * car_h * 0.45
		var sx: float = clampf(float(ly.get("scaleX", 1.0)), 0.2, 2.2)
		var sy: float = clampf(float(ly.get("scaleY", 1.0)), 0.2, 2.2)
		var rot: float = deg_to_rad(float(ly.get("rot", 0.0)))
		var shp: String = str(ly.get("shape", "twin_stripes"))

		# Push local transform relative to car center
		var base_xform: Transform2D = Transform2D(rot, Vector2(lx, ly_pos)) * Transform2D(0.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
		_draw_shape_xform(ci, shp, col, car_w, car_h, base_xform)

static func _xpts(pts: Array, xf: Transform2D) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(xf * p)
	return out

static func _draw_shape_xform(ci: CanvasItem, shp: String, col: Color, cw: float, ch: float, xf: Transform2D) -> void:
	var hw: float = cw * 0.42
	var hh: float = ch * 0.40
	match shp:
		"twin_stripes":
			ci.draw_colored_polygon(_xpts([Vector2(-hw, -hh * 0.36), Vector2(hw, -hh * 0.36), Vector2(hw, -hh * 0.12), Vector2(-hw, -hh * 0.12)], xf), col)
			ci.draw_colored_polygon(_xpts([Vector2(-hw, hh * 0.12), Vector2(hw, hh * 0.12), Vector2(hw, hh * 0.36), Vector2(-hw, hh * 0.36)], xf), col)
		"center_stripe":
			ci.draw_colored_polygon(_xpts([Vector2(-hw, -hh * 0.24), Vector2(hw, -hh * 0.24), Vector2(hw, hh * 0.24), Vector2(-hw, hh * 0.24)], xf), col)
		"side_slash":
			for i in range(3):
				var ox: float = -hw * 0.5 + float(i) * hw * 0.44
				ci.draw_colored_polygon(_xpts([Vector2(ox, -hh), Vector2(ox + hw * 0.22, -hh), Vector2(ox + hw * 0.08, -hh * 0.45), Vector2(ox - hw * 0.14, -hh * 0.45)], xf), col)
				ci.draw_colored_polygon(_xpts([Vector2(ox, hh), Vector2(ox + hw * 0.22, hh), Vector2(ox + hw * 0.08, hh * 0.45), Vector2(ox - hw * 0.14, hh * 0.45)], xf), col)
		"flame":
			ci.draw_colored_polygon(_xpts([Vector2(hw * 0.9, -hh * 0.8), Vector2(0.0, -hh * 0.9), Vector2(-hw * 0.5, -hh * 0.55), Vector2(-hw * 0.1, -hh * 0.45), Vector2(-hw * 0.7, -hh * 0.2), Vector2(hw * 0.9, -hh * 0.2)], xf), col)
			ci.draw_colored_polygon(_xpts([Vector2(hw * 0.9, hh * 0.8), Vector2(0.0, hh * 0.9), Vector2(-hw * 0.5, hh * 0.55), Vector2(-hw * 0.1, hh * 0.45), Vector2(-hw * 0.7, hh * 0.2), Vector2(hw * 0.9, hh * 0.2)], xf), col)
		"tribal":
			ci.draw_colored_polygon(_xpts([Vector2(-hw * 0.8, 0), Vector2(-hw * 0.2, -hh * 0.7), Vector2(hw * 0.4, -hh * 0.1), Vector2(hw * 0.85, -hh * 0.65), Vector2(hw * 0.2, hh * 0.55), Vector2(-hw * 0.35, 0)], xf), col)
		"lightning":
			ci.draw_colored_polygon(_xpts([Vector2(-hw * 0.75, -hh * 0.15), Vector2(hw * 0.1, -hh * 0.6), Vector2(-hw * 0.05, 0), Vector2(hw * 0.75, hh * 0.15), Vector2(-hw * 0.1, hh * 0.6), Vector2(hw * 0.05, 0)], xf), col)
		"checker":
			for ix in range(4):
				for iy in range(2):
					if (ix + iy) % 2 == 0:
						var bx: float = -hw * 0.6 + float(ix) * (hw * 0.3)
						var by: float = -hh * 0.5 + float(iy) * (hh * 0.5)
						ci.draw_colored_polygon(_xpts([Vector2(bx, by), Vector2(bx + hw * 0.3, by), Vector2(bx + hw * 0.3, by + hh * 0.5), Vector2(bx, by + hh * 0.5)], xf), col)
		"star":
			var pts: Array = []
			for k in range(10):
				var a: float = float(k) * PI / 5.0
				var r: float = (hh * 0.65) if (k % 2 == 0) else (hh * 0.28)
				pts.append(Vector2(cos(a) * r, sin(a) * r))
			ci.draw_colored_polygon(_xpts(pts, xf), col)
		"number_circle":
			var pts: Array = []
			for k in range(16):
				var a: float = float(k) * TAU / 16.0
				pts.append(Vector2(cos(a) * hh * 0.62, sin(a) * hh * 0.62))
			ci.draw_colored_polygon(_xpts(pts, xf), col)
		"arrow":
			ci.draw_colored_polygon(_xpts([Vector2(-hw * 0.7, -hh * 0.25), Vector2(hw * 0.15, -hh * 0.25), Vector2(hw * 0.15, -hh * 0.65), Vector2(hw * 0.8, 0), Vector2(hw * 0.15, hh * 0.65), Vector2(hw * 0.15, hh * 0.25), Vector2(-hw * 0.7, hh * 0.25)], xf), col)
		"carbon_hood":
			ci.draw_colored_polygon(_xpts([Vector2(hw * 0.18, -hh * 0.82), Vector2(hw * 0.94, -hh * 0.72), Vector2(hw * 0.94, hh * 0.72), Vector2(hw * 0.18, hh * 0.82)], xf), col)
		"tear":
			for k in [-0.45, 0.0, 0.45]:
				var ky: float = hh * k
				ci.draw_colored_polygon(_xpts([Vector2(-hw * 0.55, ky - 2), Vector2(hw * 0.55, ky - 4), Vector2(hw * 0.45, ky + 3), Vector2(-hw * 0.55, ky + 1)], xf), col)

func setup(v: Dictionary) -> void:
	vehicle = v
	var tmods: Dictionary = vehicle.get("tunerMods", {})
	if not tmods.has("vinylLayers"):
		tmods["vinylLayers"] = []
	vehicle["tunerMods"] = tmods
	var layers: Array = tmods["vinylLayers"]
	selected_idx = 0 if not layers.is_empty() else -1
	_build()

func _layers() -> Array:
	return vehicle["tunerMods"]["vinylLayers"]

func _build() -> void:
	UiKit.clear(self)
	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 8)
	add_child(root_vb)

	# TOP: Live Interactive Top-Down Car Vinyl Preview!
	_preview = Control.new()
	_preview.custom_minimum_size = Vector2(720, 175)
	_preview.draw.connect(_draw_preview)
	root_vb.add_child(_preview)

	# BOTTOM SPLIT: Left = Layer Stack | Right = Selected Layer Properties
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	root_vb.add_child(split)

	# Left Column: Layer Stack + Add Button
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(330, 0)
	left_vb.add_theme_constant_override("separation", 5)
	split.add_child(left_vb)

	var add_btn := UiKit.button(Loc.f("+ Katman ekle: %d TL", [Economy.cost(150)]), "green")
	add_btn.pressed.connect(func():
		if int(GameState.s["money"]) < Economy.cost(150):
			GameState.notify(Loc.f("Yeni vinil katmanı için %d TL gerekli!", [Economy.cost(150)]), "bad")
			return
		var vcost: int = Economy.cost(150)
		GameState.s["money"] = int(GameState.s["money"]) - vcost
		GameState.record_stat("expenseParts", vcost)
		_layers().append({"shape": "twin_stripes", "color": "#00f0ff", "x": 0.0, "y": 0.0, "scaleX": 1.0, "scaleY": 1.0, "rot": 0.0, "alpha": 0.92, "visible": true})
		selected_idx = _layers().size() - 1
		RetroAudio.cash()
		GameState.save_game()
		GameState.state_changed.emit()
		_rebuild_controls()
	)
	left_vb.add_child(add_btn)

	var lscroll := ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(lscroll)
	_layer_list = VBoxContainer.new()
	_layer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_layer_list.add_theme_constant_override("separation", 4)
	lscroll.add_child(_layer_list)

	# Right Column: Selected Layer Controls
	var rscroll := ScrollContainer.new()
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(rscroll)
	_props_box = VBoxContainer.new()
	_props_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_props_box.add_theme_constant_override("separation", 6)
	rscroll.add_child(_props_box)

	_rebuild_controls()

func _shape_name(sid: String) -> String:
	for s in SHAPES:
		if s["id"] == sid: return s["name"]
	return sid

func _rebuild_controls() -> void:
	UiKit.clear(_layer_list)
	UiKit.clear(_props_box)
	var layers: Array = _layers()

	if layers.is_empty():
		_layer_list.add_child(UiKit.body("Henüz katman yok. Yukarıdaki düğmeyle ilk desenini ekle."))
	else:
		for i in range(layers.size() - 1, -1, -1):
			var ly: Dictionary = layers[i]
			var idx := i
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 3)
			var sb := UiKit.button(Loc.f("%d. %s", [i + 1, _shape_name(str(ly["shape"]))]), "gold" if i == selected_idx else "cream")
			sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			sb.clip_text = true
			sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb.pressed.connect(func(): selected_idx = idx; _rebuild_controls())
			hb.add_child(sb)
			var up_b := UiKit.button("↑", "cream"); up_b.disabled = (i >= layers.size() - 1)
			up_b.pressed.connect(func():
				var tmp = layers[idx]; layers[idx] = layers[idx + 1]; layers[idx + 1] = tmp
				selected_idx = idx + 1; GameState.save_game(); _rebuild_controls()
			)
			hb.add_child(up_b)
			var dn_b := UiKit.button("↓", "cream"); dn_b.disabled = (i <= 0)
			dn_b.pressed.connect(func():
				var tmp = layers[idx]; layers[idx] = layers[idx - 1]; layers[idx - 1] = tmp
				selected_idx = idx - 1; GameState.save_game(); _rebuild_controls()
			)
			hb.add_child(dn_b)
			var del_b := UiKit.button("✕", "red")
			del_b.pressed.connect(func():
				layers.remove_at(idx)
				selected_idx = clampi(selected_idx, -1, layers.size() - 1)
				GameState.save_game(); _rebuild_controls()
			)
			hb.add_child(del_b)
			_layer_list.add_child(hb)

	if selected_idx >= 0 and selected_idx < layers.size():
		var cur: Dictionary = layers[selected_idx]
		# Shape Picker Grid
		_props_box.add_child(UiKit.label("Desen"))
		var sgrid := UiKit.flow(4)
		_props_box.add_child(sgrid)
		for sh in SHAPES:
			var b := UiKit.button(sh["name"], "gold" if cur["shape"] == sh["id"] else "cream")
			var sid: String = sh["id"]
			b.pressed.connect(func(): cur["shape"] = sid; GameState.save_game(); _rebuild_controls())
			sgrid.add_child(b)

		# Color Palette Row
		_props_box.add_child(UiKit.label("Renk"))
		var crow := HBoxContainer.new(); crow.add_theme_constant_override("separation", 4)
		_props_box.add_child(crow)
		for hex in PALETTE:
			var cb := Button.new()
			cb.custom_minimum_size = Vector2(34, 34)
			for st in ["normal", "hover", "pressed"]: cb.add_theme_stylebox_override(st, UiKit.box("tile", [0, 0], Color(hex)))
			if str(cur["color"]) == hex:
				cb.text = "✓"; cb.add_theme_color_override("font_color", UiKit.CREAM if Color(hex).get_luminance() < 0.4 else UiKit.INK)
			var hx: String = hex
			cb.pressed.connect(func(): cur["color"] = hx; GameState.save_game(); _rebuild_controls())
			crow.add_child(cb)

		# Position, Scale, Rotation, Opacity controls!
		_add_adj_row(Loc.f("Yatay konum: %.2f", [float(cur["x"])]), func(): cur["x"] = clampf(float(cur["x"]) - 0.1, -0.9, 0.9), func(): cur["x"] = clampf(float(cur["x"]) + 0.1, -0.9, 0.9))
		_add_adj_row(Loc.f("Dikey konum: %.2f", [float(cur["y"])]), func(): cur["y"] = clampf(float(cur["y"]) - 0.1, -0.9, 0.9), func(): cur["y"] = clampf(float(cur["y"]) + 0.1, -0.9, 0.9))
		_add_adj_row(Loc.f("Ölçek: %.1f", [float(cur["scaleX"])]), func(): cur["scaleX"] = clampf(float(cur["scaleX"]) - 0.15, 0.25, 2.0); cur["scaleY"] = cur["scaleX"], func(): cur["scaleX"] = clampf(float(cur["scaleX"]) + 0.15, 0.25, 2.0); cur["scaleY"] = cur["scaleX"])
		_add_adj_row(Loc.f("Açı: %d°", [int(cur["rot"])]), func(): cur["rot"] = fposmod(float(cur["rot"]) - 15.0, 360.0), func(): cur["rot"] = fposmod(float(cur["rot"]) + 15.0, 360.0))
		_add_adj_row(Loc.f("Opaklık: %%%d", [int(float(cur["alpha"]) * 100.0)]), func(): cur["alpha"] = clampf(float(cur["alpha"]) - 0.15, 0.2, 1.0), func(): cur["alpha"] = clampf(float(cur["alpha"]) + 0.15, 0.2, 1.0))

	if _preview:
		_preview.queue_redraw()

func _add_adj_row(lbl: String, on_minus: Callable, on_plus: Callable) -> void:
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6)
	var l := UiKit.label(lbl); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(l)
	var bm := UiKit.button("−", "cream"); bm.pressed.connect(func(): on_minus.call(); GameState.save_game(); _rebuild_controls())
	var bp := UiKit.button("+", "cream"); bp.pressed.connect(func(): on_plus.call(); GameState.save_game(); _rebuild_controls())
	hb.add_child(bm); hb.add_child(bp)
	_props_box.add_child(hb)

func _draw_preview() -> void:
	var w: float = _preview.size.x; var h: float = _preview.size.y
	_preview.draw_style_box(UiKit.box("inset_dark"), Rect2(0, 0, w, h))
	# Subtle garage studio grid
	for gx in range(24, int(w), 32):
		_preview.draw_line(Vector2(gx, 0), Vector2(gx, h), Color(1, 1, 1, 0.05), 1.0)
	for gy in range(24, int(h), 32):
		_preview.draw_line(Vector2(0, gy), Vector2(w, gy), Color(1, 1, 1, 0.05), 1.0)
	if vehicle.is_empty(): return

	var tex: Texture2D = PixelArt.vehicle_tex(vehicle)
	var cw: float = 240.0; var ch: float = 144.0
	var cx: float = w * 0.5; var cy: float = h * 0.5

	if tex:
		_preview.draw_texture_rect(tex, Rect2(cx - cw * 0.5, cy - ch * 0.5, cw, ch), false)
	_preview.draw_set_transform(Vector2(cx, cy), 0.0, Vector2.ONE)
	draw_vinyl_layers(_preview, _layers(), cw, ch)
	_preview.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
