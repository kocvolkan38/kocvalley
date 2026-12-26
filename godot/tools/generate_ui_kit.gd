extends "res://tools/pixel_kit.gd"
## Arayüz parçaları: dokuz dilimli paneller, düğmeler, çubuklar (2 kat kaydedilir), simgeler ve dükkan tabelası zeminleri (1 kat).
## Çalıştırma: godot --headless --path . -s tools/generate_ui_kit.gd

const UI := "res://assets/ui/"
const WOODD := Color("#4a2b1a"); const WOODM := Color("#7a4a2b"); const WOODL := Color("#a56a3c")
const PAPER := Color("#f3e2bd"); const PAPERL := Color("#fbf1d6"); const PAPERD := Color("#d9bf8d")
const IRON := Color("#8d95a1"); const ASPH := Color("#26262f"); const ASPHL := Color("#3a3a46")
const CREAM := Color("#fff3d6"); const GOLD := Color("#f2b83a"); const CYAN := Color("#36e0ee"); const PINK := Color("#ef4fb0")

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(UI + "kit"); DirAccess.make_dir_recursive_absolute(UI + "icons"); DirAccess.make_dir_recursive_absolute(UI + "signs")
	_panels(); _buttons(); _bars(); _misc(); _signs(); _icons()
	print("ARAYUZ TAMAM"); quit()

func save2(n: String) -> void:
	var o: Image = im.duplicate(); o.resize(im.get_width() * 2, im.get_height() * 2, Image.INTERPOLATE_NEAREST); o.save_png(UI + "kit/" + n + ".png")

func cut(n: int = 1) -> void: ## köşeleri kırp
	var w := im.get_width(); var h := im.get_height()
	for y in range(n):
		for x in range(n - y):
			for q in [[x, y], [w - 1 - x, y], [x, h - 1 - y], [w - 1 - x, h - 1 - y]]: im.set_pixel(q[0], q[1], Color(0, 0, 0, 0))

func bolt(x: int, y: int, c: Color = IRON) -> void: R(x, y, 2, 2, c); P(x, y, up(c, 0.6)); P(x + 1, y + 1, dn(c, 0.5))

func frame(w: int, h: int, wood: Color, fill: Color, t: int = 4) -> void:
	new_im(w, h); R(0, 0, w, h, OUT); R(1, 1, w - 2, h - 2, wood)
	R(1, 1, w - 2, 1, up(wood, 0.32)); R(1, 1, 1, h - 2, up(wood, 0.2)); R(1, h - 2, w - 2, 1, dn(wood, 0.4)); R(w - 2, 1, 1, h - 2, dn(wood, 0.3))
	R(t, t, w - t * 2, h - t * 2, dn(wood, 0.55)); R(t + 1, t + 1, w - t * 2 - 2, h - t * 2 - 2, fill)
	R(t + 1, t + 1, w - t * 2 - 2, 1, dn(fill, 0.12))

func _panels() -> void:
	# Büyük pano: ahşap çerçeve, demir köşebent, cıvata
	frame(40, 40, WOODM, PAPER, 5)
	for q in [[0, 0, 1, 1], [39, 0, -1, 1], [0, 39, 1, -1], [39, 39, -1, -1]]:
		for k in range(11):
			for d in range(6 - (1 if k > 8 else 0)):
				if k == 0 or d == 0: continue
				P(q[0] + q[2] * k, q[1] + q[3] * d, IRON if d < 5 else dn(IRON, 0.45)); P(q[0] + q[2] * d, q[1] + q[3] * k, IRON if d < 5 else dn(IRON, 0.45))
		for k in range(1, 11): P(q[0] + q[2] * k, q[1] + q[3], up(IRON, 0.4)); P(q[0] + q[2], q[1] + q[3] * k, up(IRON, 0.4))
		var bx: int = 7 if q[2] > 0 else 31; var by: int = 7 if q[3] > 0 else 31
		bolt(bx, 2 if q[3] > 0 else 36, dn(IRON, 0.35)); bolt(2 if q[2] > 0 else 36, by, dn(IRON, 0.35))
	cut(1); save2("board")
	# Asfalt pano: yeraltı ve yarış ekranları
	frame(40, 40, Color("#17171d"), ASPH, 4)
	R(3, 3, 34, 1, CYAN); R(3, 36, 34, 1, PINK); R(3, 3, 1, 34, CYAN); R(36, 3, 1, 34, PINK)
	for q in [[3, 3], [35, 3], [3, 35], [35, 35]]: R(q[0], q[1], 2, 2, CREAM)
	cut(1); save2("board_dark")
	# Başlık tahtası
	new_im(32, 20); R(0, 0, 32, 20, OUT); R(1, 1, 30, 18, WOODD); R(1, 1, 30, 1, up(WOODD, 0.35)); R(1, 9, 30, 1, dn(WOODD, 0.35)); R(1, 10, 30, 1, up(WOODD, 0.12)); R(1, 17, 30, 2, dn(WOODD, 0.4))
	bolt(3, 4, GOLD); bolt(3, 14, GOLD); bolt(27, 4, GOLD); bolt(27, 14, GOLD); cut(1); save2("header")
	new_im(32, 20); R(0, 0, 32, 20, Color("#101015")); R(1, 1, 30, 18, ASPHL); R(1, 1, 30, 1, up(ASPHL, 0.3)); R(1, 17, 30, 2, dn(ASPHL, 0.4))
	for y in range(3, 17, 2):
		for x in range(2, 6): R(x, y + (x % 2), 1, 1, CREAM); R(28 - x + 1, y + (x % 2), 1, 1, CREAM)
	cut(1); save2("header_dark")
	# Portre çerçevesi: oyma ahşap, pirinç köşeler, içte altın çizgi; koyu olanı yeraltı ekranlarına
	for q in [["portrait", WOODM, GOLD, WOODD], ["portrait_dark", Color("#2a2a35"), CYAN, Color("#17171d")]]:
		var c: Color = q[1]; var g: Color = q[2]
		new_im(24, 24); R(0, 0, 24, 24, OUT); R(1, 1, 22, 22, c); R(1, 1, 22, 1, up(c, 0.45)); R(1, 1, 1, 22, up(c, 0.28)); R(1, 22, 22, 1, dn(c, 0.45)); R(22, 1, 1, 22, dn(c, 0.32))
		R(3, 3, 18, 18, q[3]); R(4, 4, 16, 16, g); R(4, 19, 16, 1, dn(g, 0.35)); R(19, 4, 1, 16, dn(g, 0.25)); R(5, 5, 14, 14, OUT)
		for a in [[0, 0, 1, 1], [23, 0, -1, 1], [0, 23, 1, -1], [23, 23, -1, -1]]:
			for k in range(6): for z in range(6 - k):
				var pc: Color = OUT if k + z == 5 or k == 0 or z == 0 else (up(g, 0.35) if k + z < 3 else g)
				P(a[0] + a[2] * k, a[1] + a[3] * z, pc)
			P(a[0] + a[2] * 2, a[1] + a[3] * 2, dn(g, 0.55))
		R(6, 6, 12, 12, Color(0, 0, 0, 0)); for yy in range(6, 18): for xx in range(6, 18): im.set_pixel(xx, yy, OUT)
		cut(1); save2(q[0])
	# Kart (satır) zeminleri
	for q in [["card", PAPERL, Color("#b98d58")], ["card_done", Color("#dfe8c4"), Color("#7d9a5a")], ["card_hot", Color("#ffe9a8"), Color("#d08a26")], ["card_off", Color("#e2d3b4"), Color("#b7a07a")], ["card_dark", ASPHL, Color("#111116")]]:
		new_im(16, 16); R(0, 0, 16, 16, q[2]); R(1, 1, 14, 13, q[1]); R(1, 1, 14, 1, up(q[1], 0.55)); R(1, 14, 14, 1, dn(q[2], 0.25)); cut(1); save2(q[0])
	# Çukur (sayaç, küçük resim çerçevesi)
	new_im(16, 16); R(0, 0, 16, 16, Color("#8a5a35")); R(1, 1, 14, 14, Color("#e6d0a0")); R(1, 1, 14, 1, Color("#b98d58")); R(1, 1, 1, 14, Color("#c9a771")); R(1, 14, 14, 1, PAPERL); cut(1); save2("inset")
	new_im(16, 16); R(0, 0, 16, 16, Color("#0e0e13")); R(1, 1, 14, 14, Color("#1b1b23")); R(1, 1, 14, 1, Color("#09090c")); R(1, 14, 14, 1, Color("#3a3a46")); cut(1); save2("inset_dark")
	# HUD panosu: ince ahşap çerçeve
	frame(20, 20, WOODM, PAPER, 3); bolt(1, 1, GOLD); bolt(17, 1, GOLD); bolt(1, 17, GOLD); bolt(17, 17, GOLD); cut(1); save2("hud")
	frame(20, 20, Color("#1b1b23"), Color(0.11, 0.11, 0.15, 0.94), 2); R(1, 1, 18, 1, Color("#555563")); cut(1); save2("hud_dark")
	# Konum levhası: yeşil emaye tabela
	new_im(24, 18); R(0, 0, 24, 18, OUT); R(1, 1, 22, 16, CREAM); R(2, 2, 20, 14, Color("#1f6b45")); R(2, 2, 20, 1, Color("#4ea07a")); R(2, 14, 20, 2, Color("#17533a")); bolt(3, 8, CREAM); bolt(19, 8, CREAM); cut(1); save2("plate")
	# Tezgah çubuğu
	new_im(32, 32); R(0, 0, 32, 32, OUT); R(1, 1, 30, 30, WOODM); R(1, 1, 30, 1, up(WOODM, 0.4)); R(1, 2, 30, 3, up(WOODM, 0.12))
	R(1, 27, 30, 4, dn(WOODM, 0.35)); R(1, 26, 30, 1, dn(WOODM, 0.6)); bolt(3, 28, IRON); bolt(27, 28, IRON); cut(2); save2("dock")
	# İpucu şeridi
	new_im(20, 18); R(0, 0, 20, 18, OUT); R(1, 1, 18, 16, GOLD); R(2, 2, 16, 14, Color("#2f2018")); R(2, 2, 16, 1, Color("#573a28")); cut(1); save2("prompt")
	# Bildirimler: sol kenar renk şeridi
	for q in [["info", Color("#2f6aa8")], ["good", Color("#3b8a4b")], ["bad", Color("#c23b2e")], ["warn", Color("#dc8a22")]]:
		new_im(36, 22); R(0, 0, 36, 22, OUT); R(1, 1, 34, 20, PAPERL); R(1, 19, 34, 2, PAPERD); R(1, 1, 20, 20, q[1]); R(1, 1, 20, 1, up(q[1], 0.4)); R(1, 19, 20, 2, dn(q[1], 0.35)); R(21, 1, 1, 20, OUT); cut(1); save2("toast_" + q[0])
	# Konuşma balonu ucu ve ayraç
	new_im(16, 4); R(0, 1, 16, 1, Color("#b98d58")); R(0, 2, 16, 1, PAPERL); save2("rule")
	# Telefon
	new_im(40, 40); R(0, 0, 40, 40, Color("#0c0c11")); R(1, 1, 38, 38, Color("#d9dde4")); R(2, 2, 36, 36, Color("#a9afba")); R(3, 3, 34, 34, Color("#0c0c11")); R(4, 4, 32, 32, Color("#ffffff"))
	cut(4)
	for q in [[4, 0], [0, 4], [3, 1], [1, 3], [2, 2]]:
		for z in [[q[0], q[1]], [39 - q[0], q[1]], [q[0], 39 - q[1]], [39 - q[0], 39 - q[1]]]: P(z[0], z[1], Color("#0c0c11"))
	save2("phone")
	new_im(24, 24); R(0, 0, 24, 24, Color("#3c3c3c")); R(1, 1, 22, 22, Color("#dcdcdc")); R(1, 1, 22, 2, Color("#ffffff")); R(1, 20, 22, 3, Color("#a0a0a0")); cut(3)
	for q in [[3, 0], [0, 3], [2, 1], [1, 2]]:
		for z in [[q[0], q[1]], [23 - q[0], q[1]], [q[0], 23 - q[1]], [23 - q[0], 23 - q[1]]]: P(z[0], z[1], Color("#3c3c3c"))
	save2("tile")

func _buttons() -> void:
	for q in [["cream", Color("#f6e3b8")], ["green", Color("#3f9150")], ["red", Color("#c5402f")], ["blue", Color("#2f6fae")], ["gold", Color("#eeb02f")], ["dark", Color("#4a4a58")], ["wood", Color("#8f5a34")], ["off", Color("#bba98a")]]:
		var c: Color = q[1]
		for st in ["", "_hover", "_down"]:
			if q[0] == "off" and st != "": continue
			var f: Color = up(c, 0.22) if st == "_hover" else (dn(c, 0.1) if st == "_down" else c)
			new_im(16, 18); var d: int = 2 if st == "_down" else 0
			R(0, d, 16, 18 - d, OUT); R(1, 1 + d, 14, 15 - d, f); R(1, 1 + d, 14, 1, up(f, 0.45)); R(1, 2 + d, 1, 12 - d, up(f, 0.2)); R(14, 2 + d, 1, 12 - d, dn(f, 0.14))
			R(1, 14, 14, 3, dn(c, 0.42)); if st == "_down": R(1, 15, 14, 2, dn(c, 0.42)); R(1, 14, 14, 1, dn(f, 0.05))
			for z in [[0, d], [15, d], [0, 17], [15, 17]]: im.set_pixel(z[0], z[1], Color(0, 0, 0, 0))
			save2("btn_" + q[0] + st)
	# Araç çubuğu yuvası
	for q in [["slot", Color("#f3e2bd")], ["slot_hover", Color("#fff3cf")], ["slot_down", Color("#dcc391")], ["slot_on", Color("#ffd877")]]:
		new_im(20, 20); R(0, 0, 20, 20, OUT); R(1, 1, 18, 18, q[1]); R(1, 1, 18, 1, dn(q[1], 0.25)); R(1, 1, 1, 18, dn(q[1], 0.16)); R(1, 18, 18, 1, up(q[1], 0.7)); cut(1); save2(q[0])
	# Sekmeler
	for q in [["tab", Color("#c79f6a"), 2], ["tab_hover", Color("#dcb884"), 2], ["tab_on", PAPER, 0], ["tab_dark", Color("#33333e"), 2], ["tab_dark_on", Color("#1c8f9c"), 0]]:
		new_im(16, 16); var t: int = q[2]; R(0, t, 16, 16 - t, OUT); R(1, t + 1, 14, 15 - t, q[1]); R(1, t + 1, 14, 1, up(q[1], 0.5)); cut(1)
		if t > 0: R(0, 15, 16, 1, OUT); im.set_pixel(0, t, Color(0, 0, 0, 0)); im.set_pixel(15, t, Color(0, 0, 0, 0))
		save2(q[0])
	# Tuş kapağı
	new_im(12, 13); R(0, 0, 12, 13, OUT); R(1, 1, 10, 9, CREAM); R(1, 1, 10, 1, Color("#ffffff")); R(1, 10, 10, 2, Color("#b8a27a")); cut(1); save2("key")
	# Aç/kapa anahtarı
	for on in [false, true]:
		new_im(26, 14); R(0, 0, 26, 14, OUT); R(1, 1, 24, 12, Color("#3f9150") if on else Color("#9a8a72")); R(1, 1, 24, 2, dn(Color("#3f9150") if on else Color("#9a8a72"), 0.3))
		var x: int = 14 if on else 1; R(x, 1, 11, 12, OUT); R(x + 1, 1, 9, 11, CREAM); R(x + 1, 10, 9, 2, Color("#c9b288")); for k in range(3): R(x + 3 + k * 2, 4, 1, 4, Color("#b8a27a"))
		cut(1); save2("toggle_on" if on else "toggle_off")

func _bars() -> void:
	new_im(10, 8); R(0, 0, 10, 8, OUT); R(1, 1, 8, 6, Color("#4b382b")); R(1, 1, 8, 1, Color("#33251c")); save2("bar")
	for q in [["blue", Color("#3f86d8")], ["green", Color("#46b354")], ["orange", Color("#e38a2c")], ["red", Color("#d9463a")], ["cyan", Color("#2fc6d8")], ["gold", Color("#f0b932")]]:
		new_im(6, 4); R(0, 0, 6, 4, q[1]); R(0, 0, 6, 1, up(q[1], 0.5)); R(0, 3, 6, 1, dn(q[1], 0.25)); save2("fill_" + q[0])
	new_im(6, 10); R(0, 0, 6, 10, Color("#cdb283")); R(1, 0, 4, 10, Color("#dcc595")); save2("scroll")
	new_im(6, 10); R(0, 0, 6, 10, OUT); R(1, 1, 4, 8, WOODL); R(1, 1, 1, 8, up(WOODL, 0.3)); R(1, 8, 4, 1, dn(WOODL, 0.3)); save2("grab")

func _misc() -> void:
	for q in [["gray", Color("#8b7a63")], ["green", Color("#3b8a4b")], ["red", Color("#c23b2e")], ["blue", Color("#2f6aa8")], ["gold", Color("#c98618")], ["pink", Color("#b8338a")]]:
		new_im(10, 11); R(0, 0, 10, 11, dn(q[1], 0.35)); R(1, 1, 8, 9, q[1]); R(1, 1, 8, 1, up(q[1], 0.35)); cut(1); save2("tag_" + q[0])
	# Kısayol düğmesi: koyu ahşap kare, yumuşak köşe
	for q in [["quick", WOODD, Color("#c99a5e")], ["quick_hover", WOODM, Color("#ffd98a")], ["quick_down", dn(WOODD, 0.3), Color("#a56a3c")]]:
		new_im(22, 22); R(0, 0, 22, 22, OUT); R(1, 1, 20, 20, q[2]); R(2, 2, 18, 18, dn(q[1], 0.35)); R(2, 3, 18, 17, q[1]); R(2, 3, 18, 1, up(q[1], 0.25)); R(2, 19, 18, 1, dn(q[1], 0.35)); cut(3); P(3, 1, OUT)
		for k in [[1, 2], [2, 1], [20, 2], [19, 1], [1, 19], [2, 20], [20, 19], [19, 20]]: im.set_pixel(k[0], k[1], OUT)
		save2(q[0])
	# Bildirim balonu ve nesne üstü işaret
	new_im(10, 10); E(4.5, 4.5, 4.9, 4.9, OUT); E(4.5, 4.5, 3.9, 3.9, Color("#d8372a")); R(3, 1, 3, 1, Color("#ff8a7a")); save2("badge")
	new_im(16, 16); R(0, 0, 16, 16, OUT); R(1, 1, 14, 14, Color("#c99a5e")); R(2, 2, 12, 12, Color("#33201a")); R(2, 2, 12, 1, Color("#4a2f24")); cut(2); im.set_pixel(1, 1, OUT); im.set_pixel(14, 1, OUT); im.set_pixel(1, 14, OUT); im.set_pixel(14, 14, OUT); save2("bubble")
	new_im(8, 6); for y in range(6): var hw: int = 4 - y; for x in range(8): if absf(x - 3.5) < hw: P(x, y, OUT if absf(x - 3.5) > hw - 1 else (Color("#33201a") if y < 2 else Color("#c99a5e")))
	save2("bubble_tail")
	# Dokunmatik düğme ve yön kolu
	for q in [["round", WOODD, Color("#c99a5e")], ["round_down", Color("#8a5a24"), Color("#ffe08a")]]:
		new_im(48, 48); E(23.5, 23.5, 23.5, 23.5, OUT); E(23.5, 23.5, 22.4, 22.4, q[2]); E(23.5, 23.5, 20.4, 20.4, dn(q[1], 0.35)); E(23.5, 24.2, 19.6, 19.6, q[1]); E(23.5, 14, 13, 6, up(q[1], 0.1)); im.save_png(UI + "kit/" + q[0] + ".png")
	new_im(64, 64); E(31.5, 31.5, 31.5, 31.5, OUT); E(31.5, 31.5, 30.4, 30.4, Color("#c99a5e")); E(31.5, 31.5, 28.6, 28.6, dn(WOODD, 0.25))
	for q in [[0, -1], [0, 1], [-1, 0], [1, 0]]: for k in range(4): for j in range(-k, k + 1): P(31 + q[0] * (26 - k) + (j if q[0] == 0 else 0), 31 + q[1] * (26 - k) + (j if q[1] == 0 else 0), Color("#ffd98a"))
	im.save_png(UI + "kit/stick_base.png")
	new_im(32, 32); E(15.5, 15.5, 15.5, 15.5, OUT); E(15.5, 15.5, 14.4, 14.4, Color("#e0a13c")); E(15.5, 14.5, 12.4, 12.2, Color("#f2c66a")); E(13, 11, 5, 3, Color("#ffe9b0")); im.save_png(UI + "kit/stick_knob.png")
	# Harita iğnesi levhası
	new_im(20, 20); R(0, 0, 20, 16, OUT); R(1, 1, 18, 14, Color("#ffffff")); R(1, 13, 18, 2, Color("#c9c9c9")); cut(1); save2("pin_plate")
	# Kadran (analog hız göstergesi)
	new_im(52, 52); E(25.5, 25.5, 25.5, 25.5, OUT); E(25.5, 25.5, 24.4, 24.4, Color("#c9a24a")); E(25.5, 24.6, 23.2, 23.2, Color("#f0cf77")); E(25.5, 25.5, 22.4, 22.4, OUT); E(25.5, 25.5, 21.4, 21.4, Color("#f7ecd2"))
	for i in range(241):
		var t: float = i / 240.0; var a: float = deg_to_rad(140.0 + 260.0 * t); var v := Vector2(cos(a), sin(a))
		for r in [19.6, 20.4]: P(roundi(25.5 + v.x * r), roundi(25.5 + v.y * r), Color("#c9382b") if t > 0.78 else Color("#dcc9a3"))
	for i in range(12):
		var t: float = i / 11.0; var a: float = deg_to_rad(140.0 + 260.0 * t); var v := Vector2(cos(a), sin(a))
		for r in range(16 if i % 2 == 0 else 18, 21): P(roundi(25.5 + v.x * r), roundi(25.5 + v.y * r), Color("#b82b23") if t > 0.78 else Color("#3a2416"))
	im.save_png(UI + "kit/dial.png")

# --- Dükkan tabelası zeminleri (1 kat; yazı oyunda basılır) -------------------
func sign_base(n: String, w: int, h: int) -> void: im.save_png(UI + "signs/" + n + ".png")
func _signs() -> void: ## dükkan tabelaları tools/generate_shop_signs.gd içindedir
	# kiralık afişi
	new_im(24, 17); R(0, 0, 24, 17, OUT); R(1, 1, 22, 15, Color("#ffd24d")); R(1, 1, 22, 1, Color("#fff0b0")); R(1, 14, 22, 2, Color("#d89a24")); for x in range(1, 23): R(x, 1, 1, 2, OUT if (x / 2) % 2 == 0 else Color("#ffd24d")); R(x, 14, 1, 2, OUT if (x / 2) % 2 == 0 else Color("#ffd24d"))
	sign_base("rent", 24, 17)
	# kapı numarası
	new_im(15, 13); R(0, 0, 15, 13, OUT); R(1, 1, 13, 11, Color("#fff6de")); R(2, 2, 11, 9, Color("#2f6aa8")); R(2, 2, 11, 1, Color("#6aa3da")); cut(1); sign_base("number", 15, 13)

# --- Simgeler (16x16, 1 kat) --------------------------------------------------
func ico(n: String) -> void: _outline(); im.save_png(UI + "icons/" + n + ".png")
func I() -> void: new_im(16, 16)
func car_side(c: Color) -> void: R(1, 7, 14, 4, c); R(4, 4, 7, 3, c); R(5, 5, 2, 2, Color("#bfe6f2")); R(8, 5, 2, 2, Color("#bfe6f2")); R(1, 7, 14, 1, up(c, 0.35)); R(1, 10, 14, 1, dn(c, 0.25)); P(14, 8, Color("#ffe58a")); E(4, 11, 1.6, 1.6, Color("#2b2a31")); E(11, 11, 1.6, 1.6, Color("#2b2a31")); P(4, 11, IRON); P(11, 11, IRON)
func _icons() -> void:
	var red := Color("#d3422f"); var blue := Color("#2f7fc4"); var grn := Color("#46a552"); var ink := Color("#3a2416")
	I(); R(4, 1, 8, 14, Color("#3a3f4c")); R(5, 3, 6, 8, Color("#58c4ea")); R(5, 3, 3, 4, Color("#a5e6fa")); R(7, 12, 2, 1, CREAM)
	ico("phone")
	I(); for k in range(3): R(1 + k * 5, 2 + k % 2, 4, 11, PAPERL if k % 2 == 0 else Color("#dcc391")); R(5 + k * 5, 2, 1, 11, Color("#b98d58"))
	L(3, 9, 7, 6, red); L(7, 6, 12, 9, red); R(11, 4, 2, 2, red)
	ico("map")
	I(); R(3, 5, 10, 9, Color("#a9683a")); R(3, 5, 10, 1, Color("#cf9058")); R(5, 2, 6, 1, Color("#7a4526")); R(5, 2, 1, 3, Color("#7a4526")); R(10, 2, 1, 3, Color("#7a4526")); R(3, 8, 10, 1, Color("#7a4526")); R(7, 7, 2, 3, GOLD); R(4, 11, 8, 2, Color("#8f5430"))
	ico("bag")
	I(); car_side(blue)
	ico("car")
	I(); car_side(red); R(3, 2, 9, 1, Color("#f2f2f2"))
	ico("racecar")
	I(); L(4, 12, 10, 6, IRON); L(5, 13, 11, 7, dn(IRON, 0.2)); L(3, 12, 9, 6, up(IRON, 0.4)); E(11, 4, 3, 3, IRON); R(11, 1, 3, 3, Color(0, 0, 0, 0)); _clear(11, 1, 3, 3); R(2, 12, 3, 2, dn(IRON, 0.3))
	ico("wrench")
	I(); L(3, 3, 12, 12, IRON); L(4, 3, 13, 12, up(IRON, 0.4)); L(12, 3, 3, 12, Color("#c58b52")); L(13, 3, 4, 12, dn(Color("#c58b52"), 0.3)); R(11, 2, 3, 3, red); R(2, 2, 3, 3, IRON)
	ico("tools")
	I(); E(7.5, 7.5, 6, 6, GOLD); E(7, 7, 4.4, 4.4, Color("#ffdc6b")); R(7, 4, 2, 7, Color("#b57a12")); R(5, 6, 4, 1, Color("#b57a12")); R(5, 8, 4, 1, Color("#b57a12")); P(4, 4, Color("#fff6cf"))
	ico("coin")
	I(); _star(GOLD)
	ico("star")
	I(); for q in [[9, 1, 3, 1], [8, 2, 3, 2], [6, 4, 4, 2], [4, 6, 8, 2], [7, 8, 3, 2], [6, 10, 3, 2], [5, 12, 2, 2]]: R(q[0], q[1], q[2], q[3], Color("#5fd062")); R(8, 2, 1, 3, Color("#c8f7a8")); R(5, 6, 3, 1, Color("#c8f7a8"))
	ico("energy")
	I(); R(3, 2, 1, 5, IRON); R(5, 2, 1, 5, IRON); R(7, 2, 1, 5, IRON); R(3, 6, 5, 2, IRON); R(5, 8, 1, 6, dn(IRON, 0.1)); R(11, 2, 2, 7, up(IRON, 0.3)); R(10, 3, 1, 5, up(IRON, 0.3)); R(11, 9, 1, 5, Color("#a9683a"))
	ico("hunger")
	I(); R(3, 3, 7, 11, red); R(3, 3, 7, 1, up(red, 0.4)); R(4, 5, 5, 3, CREAM); R(2, 13, 9, 1, ink); L(11, 6, 13, 8, ink); R(13, 8, 1, 4, ink); R(11, 11, 2, 1, ink); R(12, 4, 2, 2, ink)
	ico("fuel")
	I(); E(7.5, 7.5, 6, 6, Color("#b98d58")); E(7.5, 7.5, 4.8, 4.8, CREAM); L(7, 7, 7, 4, ink); L(7, 7, 10, 8, red)
	ico("clock")
	I(); for q in [[7, 3], [3, 7], [11, 7], [7, 11]]: E(q[0], q[1], 2.4, 2.4, Color("#f4a6c8")); P(q[0], q[1], Color("#ffd8e8"))
	E(7, 7, 1.8, 1.8, GOLD)
	ico("spring")
	I(); for k in range(8): L(7, 7, 7 + roundi(cos(k * PI / 4) * 6), 7 + roundi(sin(k * PI / 4) * 6), Color("#f2952e"))
	E(7, 7, 4, 4, Color("#ffd24d")); E(6, 6, 1.6, 1.6, Color("#fff1b0"))
	ico("summer")
	I(); R(6, 2, 3, 2, Color("#d8602a")); R(4, 4, 7, 3, Color("#d8602a")); R(2, 6, 11, 3, Color("#e07a2e")); R(4, 9, 7, 2, Color("#c24f22")); L(7, 5, 7, 14, Color("#7a3a1a")); L(7, 8, 10, 6, Color("#7a3a1a")); L(7, 9, 4, 7, Color("#7a3a1a"))
	ico("autumn")
	I(); for q in [[7, 1, 7, 13], [1, 7, 13, 7], [3, 3, 11, 11], [11, 3, 3, 11]]: L(q[0], q[1], q[2], q[3], Color("#8fd0f0"))
	E(7, 7, 2, 2, Color("#e8f8ff"))
	for q in [[5, 2], [9, 2], [5, 12], [9, 12], [2, 5], [2, 9], [12, 5], [12, 9]]: P(q[0], q[1], Color("#8fd0f0"))
	ico("winter")
	I(); E(7.5, 5.5, 4.4, 4.4, red); R(6, 9, 4, 2, red); R(7, 11, 2, 3, dn(red, 0.2)); E(7.5, 5.5, 1.8, 1.8, CREAM)
	ico("pin")
	I(); R(3, 2, 10, 12, PAPERL); R(2, 2, 12, 2, Color("#dcc391")); R(2, 12, 12, 2, Color("#dcc391")); for y in [5, 7, 9]: R(5, y, 6, 1, Color("#a07a4a"))
	R(10, 9, 2, 2, red)
	ico("quest")
	I(); R(7, 1, 2, 9, GOLD); R(7, 1, 2, 1, up(GOLD, 0.5)); R(7, 12, 2, 2, GOLD)
	ico("alert")
	I(); R(3, 6, 10, 8, Color("#c58b52")); R(3, 6, 10, 1, up(Color("#c58b52"), 0.4)); R(2, 3, 12, 3, Color("#d9a66c")); R(7, 3, 2, 11, Color("#8fb0c4")); R(4, 11, 2, 1, ink)
	ico("box")
	I(); R(2, 7, 12, 5, Color("#4c9c8a")); R(3, 3, 10, 4, Color("#5fb8a2")); R(1, 6, 3, 6, Color("#3f8676")); R(12, 6, 3, 6, Color("#3f8676")); R(3, 12, 2, 2, ink); R(11, 12, 2, 2, ink)
	ico("sofa")
	I(); R(2, 2, 1, 12, ink); R(2, 13, 12, 1, ink); L(4, 11, 7, 7, grn); L(7, 7, 9, 9, grn); L(9, 9, 13, 3, grn); L(4, 10, 7, 6, up(grn, 0.4)); R(11, 3, 3, 1, grn); R(13, 3, 1, 3, grn)
	ico("chart")
	I(); R(3, 1, 1, 13, IRON)
	for k in range(20): R(4 + (k % 5) * 2, 2 + (k / 5) * 2, 2, 2, CREAM if (k % 5 + k / 5) % 2 == 0 else Color("#23222a"))
	ico("flag")
	I(); E(7, 10, 4, 4, Color("#e8602a")); R(6, 3, 3, 5, Color("#e8602a")); R(8, 1, 1, 4, Color("#e8602a")); R(3, 6, 2, 4, Color("#e8602a")); R(10, 6, 2, 4, Color("#e8602a")); E(7, 11, 2.4, 2.6, Color("#ffb03a")); E(7, 12, 1.2, 1.6, Color("#fff0a0"))
	ico("flame")
	I(); E(7.5, 6, 3.4, 3.4, Color("#ecc39e")); R(3, 3, 10, 2, GOLD); R(5, 1, 6, 3, GOLD); R(3, 10, 10, 4, blue); R(6, 10, 1, 4, CREAM); R(9, 10, 1, 4, CREAM); P(6, 6, ink); P(9, 6, ink)
	ico("worker")
	I(); R(2, 5, 12, 9, Color("#e3c79a")); R(1, 2, 14, 3, red); for k in range(0, 14, 4): R(1 + k, 2, 2, 3, CREAM)
	R(3, 7, 4, 4, Color("#8fd0e8")); R(9, 7, 3, 7, Color("#7a4526"))
	ico("shop")
	I(); R(1, 3, 13, 9, PAPERL); L(1, 3, 7, 8, Color("#b98d58")); L(13, 3, 7, 8, Color("#b98d58")); R(1, 11, 13, 1, Color("#dcc391")); R(10, 2, 4, 4, red)
	ico("mail")
	I(); for k in range(8): R(6 + roundi(cos(k * PI / 4) * 5), 6 + roundi(sin(k * PI / 4) * 5), 3, 3, IRON)
	E(7, 7, 4.6, 4.6, IRON); E(6.6, 6.6, 3.4, 3.4, up(IRON, 0.3)); _hole(7, 7, 1.8)
	ico("gear")
	I(); R(2, 6, 3, 4, IRON); R(5, 4, 2, 8, up(IRON, 0.3)); R(7, 2, 1, 12, up(IRON, 0.3)); L(10, 5, 10, 10, blue); L(12, 3, 12, 12, blue)
	ico("sound")
	I(); R(5, 3, 7, 2, ink); R(5, 3, 1, 8, ink); R(11, 3, 1, 7, ink); E(4, 11, 2, 1.8, PINK); E(10, 10, 2, 1.8, PINK)
	ico("music")
	I(); E(7.5, 7.5, 6, 6, blue); R(3, 4, 4, 4, grn); R(8, 6, 4, 5, grn); R(5, 10, 2, 2, grn); L(2, 7, 13, 7, Color("#8fd0f0"))
	ico("globe")
	I(); R(2, 2, 12, 12, blue); R(4, 2, 7, 4, CREAM); R(8, 3, 2, 2, ink); R(4, 8, 8, 6, PAPERL); R(5, 10, 6, 1, Color("#a07a4a")); R(5, 12, 6, 1, Color("#a07a4a"))
	ico("save")
	# Ekonomi zorlukları: para yığını, tek para, az para, boş cüzdan
	I(); for q in [[2, 11, 4], [6, 11, 6], [10, 11, 3]]:
		for k in range(q[2]): R(q[0], q[1] - k * 2, 4, 2, GOLD); R(q[0], q[1] - k * 2, 4, 1, up(GOLD, 0.5))
	ico("eco_1")
	I(); for q in [[3, 11, 3], [8, 11, 3]]:
		for k in range(q[2]): R(q[0], q[1] - k * 2, 5, 2, GOLD); R(q[0], q[1] - k * 2, 5, 1, up(GOLD, 0.5))
	ico("eco_2")
	I(); R(5, 11, 6, 2, GOLD); R(5, 11, 6, 1, up(GOLD, 0.5)); R(5, 9, 6, 2, GOLD); R(5, 9, 6, 1, up(GOLD, 0.5)); ico("eco_3")
	I(); R(2, 5, 12, 9, Color("#8a4a26")); R(2, 5, 12, 2, Color("#b06a3a")); R(9, 8, 5, 3, Color("#5c2c16")); P(11, 9, GOLD); L(5, 1, 7, 4, red); L(10, 1, 8, 4, red); R(4, 11, 4, 1, Color("#5c2c16")); ico("eco_4")
	I(); E(7, 8, 5.4, 3.4, Color("#4f9fc4")); E(7, 9, 4.4, 2, CREAM); for k in range(3): R(12 + k, 7 - k, 1, 3 + k * 2, Color("#3f84a8"))
	P(4, 7, ink); ico("fish")
	# Görev defteri, kapı, el, koşu, gaz, fren, drift, döndür
	I(); R(3, 1, 11, 14, Color("#8a3a24")); R(3, 1, 2, 14, Color("#5c2416")); R(6, 3, 7, 10, PAPERL); R(8, 1, 3, 3, IRON); for y in [6, 8, 10]: R(8, y, 4, 1, Color("#a07a4a"))
	for y in [6, 10]: P(7, y, red)
	P(7, 8, grn); ico("notebook")
	I(); R(3, 1, 10, 14, WOODL); R(4, 2, 8, 13, Color("#8f4a24")); R(5, 3, 6, 4, GOLD); R(5, 3, 6, 1, up(GOLD, 0.5)); R(5, 9, 6, 5, dn(Color("#8f4a24"), 0.25)); R(10, 8, 1, 2, CREAM); ico("door")
	I(); var hd := Color("#f0c49a"); R(5, 7, 8, 6, hd); R(6, 13, 6, 2, blue); for q in [[5, 3], [7, 2], [9, 2], [11, 4]]: R(q[0], q[1], 1, 6, hd)
	R(2, 8, 3, 2, hd); R(3, 9, 3, 2, hd); R(5, 12, 8, 1, dn(hd, 0.2)); ico("hand")
	I(); E(9, 3, 2, 2, Color("#f0c49a")); R(7, 5, 4, 5, red); L(7, 6, 4, 8, red); L(11, 6, 13, 8, red); L(8, 10, 5, 12, blue); L(5, 12, 3, 12, ink); L(10, 10, 11, 14, blue); R(11, 14, 3, 1, ink); for y in [4, 7, 10]: R(1, y, 2, 1, CREAM)
	ico("run")
	I(); R(4, 1, 8, 13, Color("#4b525c")); R(4, 1, 8, 1, up(IRON, 0.4)); for y in [3, 5, 7, 9, 11]: R(5, y, 6, 1, IRON)
	for k in range(4): R(7 - k + 1, 4 + k, k * 2 - 1 if k > 0 else 1, 1, grn)
	ico("gas")
	I(); R(2, 4, 12, 8, Color("#4b525c")); R(2, 4, 12, 1, up(IRON, 0.4)); for x in [4, 6, 8, 10, 12]: R(x, 5, 1, 6, IRON)
	R(5, 7, 6, 2, red); ico("brake")
	I(); R(9, 1, 5, 8, red); R(10, 3, 3, 2, Color("#a8dcf2")); for q in [[6, 14], [8, 11], [2, 12], [4, 9], [7, 7]]: E(q[0], q[1], 1.8, 1.8, CREAM)
	R(8, 2, 1, 2, ink); R(14, 2, 1, 2, ink); R(8, 6, 1, 2, ink); R(14, 6, 1, 2, ink); ico("drift")
	I(); for a in range(26): var an: float = deg_to_rad(-60.0 + a * 11.0); P(roundi(7.5 + cos(an) * 5.4), roundi(7.5 + sin(an) * 5.4), CYAN); P(roundi(7.5 + cos(an) * 4.5), roundi(7.5 + sin(an) * 4.5), CYAN)
	for k in range(4): R(9 + k, 1 + k, 1, 4 - k, CYAN)
	ico("rotate")
	I(); R(3, 1, 8, 13, Color("#8f5a34")); R(4, 2, 6, 12, Color("#5c351e")); R(8, 8, 1, 1, GOLD); R(9, 7, 5, 2, grn); R(12, 5, 1, 6, grn); R(13, 6, 1, 4, grn)
	ico("exit")
	I(); E(7.5, 7.5, 6, 6, blue); R(5, 4, 5, 1, CREAM); R(9, 5, 1, 2, CREAM); R(7, 7, 2, 2, CREAM); R(7, 11, 2, 1, CREAM)
	ico("help")
	I(); L(2, 8, 5, 11, grn); L(2, 7, 5, 10, up(grn, 0.3)); L(2, 9, 5, 12, dn(grn, 0.1)); L(5, 11, 13, 3, grn); L(5, 10, 13, 2, up(grn, 0.3)); L(5, 12, 13, 4, dn(grn, 0.1))
	ico("check")
	I(); for k in range(3): L(3, 2 + k, 12, 11 + k, red); L(12, 2 + k, 3, 11 + k, red)
	ico("cross")
	I(); R(3, 7, 10, 7, GOLD); R(3, 7, 10, 1, up(GOLD, 0.5)); R(5, 2, 6, 1, IRON); R(4, 3, 2, 4, IRON); R(10, 3, 2, 4, IRON); R(7, 9, 2, 3, ink)
	ico("lock")
	I(); R(4, 7, 8, 7, Color("#e8c890")); for k in range(6): R(7 - k, 1 + k, 2 + k * 2, 1, red)
	R(1, 7, 14, 1, dn(red, 0.3)); R(7, 10, 2, 4, Color("#7a4526"))
	ico("home")
	I(); for q in [[2, 3, 5, 5], [9, 3, 5, 5], [2, 5, 12, 3], [3, 8, 10, 2], [5, 10, 6, 2], [7, 12, 2, 1]]: R(q[0], q[1], q[2], q[3], Color("#e63950"))
	R(3, 4, 2, 2, Color("#ff9aa8"))
	ico("heart")
	I(); for q in [[2, 3, 5, 5], [9, 3, 5, 5], [2, 5, 12, 3], [3, 8, 10, 2], [5, 10, 6, 2], [7, 12, 2, 1]]: R(q[0], q[1], q[2], q[3], Color("#cbb48c"))
	ico("heart_off")
	I(); R(4, 2, 8, 6, GOLD); R(5, 8, 6, 1, dn(GOLD, 0.2)); R(2, 3, 2, 3, dn(GOLD, 0.2)); R(12, 3, 2, 3, dn(GOLD, 0.2)); R(7, 9, 2, 3, dn(GOLD, 0.25)); R(4, 12, 8, 2, Color("#8f5a34")); R(5, 3, 1, 4, up(GOLD, 0.6))
	ico("trophy")
	I(); R(2, 6, 12, 8, PINK); R(2, 6, 12, 2, up(PINK, 0.3)); R(7, 5, 2, 9, GOLD); R(4, 3, 3, 2, GOLD); R(9, 3, 3, 2, GOLD)
	ico("gift")
	I(); R(1, 2, 13, 8, CREAM); R(4, 10, 3, 2, CREAM); P(4, 12, CREAM); for x in [4, 7, 10]: R(x, 5, 2, 2, Color("#8a6a45"))
	ico("chat")
	I(); R(1, 5, 14, 7, Color("#4a4f5c")); R(3, 7, 3, 1, CREAM); R(4, 6, 1, 3, CREAM); R(10, 6, 2, 2, red); R(12, 8, 2, 2, grn); R(2, 5, 12, 1, up(Color("#4a4f5c"), 0.3))
	ico("gamepad")
	I(); R(6, 1, 4, 3, Color("#6b4428")); R(5, 4, 6, 2, IRON); R(4, 6, 8, 5, red); R(4, 6, 8, 1, up(red, 0.4)); R(5, 11, 6, 3, dn(red, 0.3)); R(6, 8, 4, 2, CREAM)
	ico("oil")
	I(); E(7.5, 7.5, 6, 6, Color("#2f2e36")); E(7.5, 7.5, 3.6, 3.6, IRON); E(7.5, 7.5, 1.4, 1.4, ink); for k in range(4): P(7 + roundi(cos(k * PI / 2) * 3), 7 + roundi(sin(k * PI / 2) * 3), ink)
	ico("tire")
	I(); R(3, 4, 10, 8, Color("#5d6472")); R(3, 4, 10, 2, up(Color("#5d6472"), 0.3)); R(1, 6, 2, 4, dn(IRON, 0.2)); R(13, 5, 2, 5, dn(IRON, 0.2)); R(5, 2, 2, 2, IRON); R(9, 2, 2, 2, IRON); for x in [5, 7, 9]: R(x, 7, 1, 4, ink)
	ico("engine")
	I(); E(7.5, 8, 5.6, 5.6, IRON); E(7.5, 8, 4, 4, dn(IRON, 0.45)); for k in range(6): L(7, 8, 7 + roundi(cos(k * PI / 3) * 4), 8 + roundi(sin(k * PI / 3) * 4), up(IRON, 0.5))
	R(11, 1, 4, 4, dn(IRON, 0.1))
	ico("turbo")
	I(); R(9, 1, 4, 6, Color("#c58b52")); R(8, 7, 6, 2, IRON); R(8, 9, 6, 4, PINK); R(9, 13, 1, 1, PINK); R(12, 13, 1, 1, PINK); R(2, 10, 4, 3, CYAN); R(3, 9, 2, 5, CYAN)
	ico("paint")
	I(); R(2, 5, 12, 2, CYAN); R(2, 9, 12, 2, PINK); R(3, 5, 4, 1, CREAM); R(3, 9, 4, 1, CREAM)
	ico("neon")
	I(); R(5, 1, 5, 2, IRON); R(4, 3, 7, 11, blue); R(4, 3, 2, 11, up(blue, 0.35)); R(5, 6, 5, 4, CREAM); R(7, 7, 1, 2, red)
	ico("nos")
	I(); L(4, 2, 11, 11, IRON); L(5, 2, 12, 11, up(IRON, 0.4)); L(11, 2, 4, 11, IRON); L(10, 2, 3, 11, up(IRON, 0.4)); E(3.5, 12, 1.8, 1.8, red); E(11.5, 12, 1.8, 1.8, red)
	ico("scissors")
	I(); R(5, 2, 6, 12, blue); R(2, 3, 3, 4, blue); R(11, 3, 3, 4, blue); R(7, 2, 2, 2, Color("#ecc39e")); R(5, 9, 6, 1, dn(blue, 0.3))
	ico("shirt")
	# dolap bölmeleri
	var cot := Color("#e8b04a"); I(); R(5, 2, 6, 12, cot); R(2, 3, 3, 9, cot); R(11, 3, 3, 9, dn(cot, 0.12)); R(6, 1, 4, 2, CREAM); R(8, 3, 1, 11, dn(cot, 0.4)); for k in range(4): P(8, 4 + k * 3, CREAM); R(5, 2, 1, 12, up(cot, 0.35))
	ico("buttonup")
	I(); R(5, 3, 6, 11, grn); R(2, 4, 3, 9, grn); R(11, 4, 3, 9, dn(grn, 0.2)); R(6, 1, 4, 3, dn(grn, 0.25)); for k in range(5, 11): P(k, 7 + k % 2, CREAM)
	R(5, 13, 6, 1, dn(grn, 0.35)); R(2, 12, 3, 1, dn(grn, 0.35)); R(11, 12, 3, 1, dn(grn, 0.35))
	ico("knit")
	I(); R(5, 1, 6, 8, red); R(3, 2, 2, 6, red); R(11, 2, 2, 6, dn(red, 0.2)); R(5, 9, 3, 6, red); R(9, 9, 2, 6, dn(red, 0.2)); R(5, 5, 6, 1, CREAM); R(8, 1, 1, 8, dn(red, 0.45)); R(5, 1, 1, 13, up(red, 0.35)); R(6, 3, 1, 1, Color("#ffd24d"))
	ico("coverall")
	var cb := Color("#4a5f8a"); I(); R(4, 2, 8, 12, cb); R(1, 3, 3, 10, cb); R(12, 3, 3, 10, dn(cb, 0.2)); R(5, 1, 6, 3, Color("#e8dcc4")); R(7, 4, 2, 10, dn(cb, 0.45)); R(4, 2, 1, 12, up(cb, 0.35)); R(5, 9, 2, 2, dn(cb, 0.3)); R(9, 9, 2, 2, dn(cb, 0.3)); P(7, 6, Color("#ffd24d")); P(7, 10, Color("#ffd24d"))
	ico("coat")
	I(); R(4, 1, 8, 3, blue); R(4, 4, 3, 11, blue); R(9, 4, 3, 11, dn(blue, 0.2)); R(4, 1, 8, 1, Color("#7a4526")); P(7, 1, Color("#ffd24d")); R(4, 4, 1, 11, up(blue, 0.4)); R(4, 14, 3, 1, up(blue, 0.5)); R(9, 14, 3, 1, up(blue, 0.3))
	ico("pants")
	I(); E(7, 7, 5.4, 4.6, red); R(2, 7, 11, 3, red); R(8, 10, 7, 2, dn(red, 0.35)); R(2, 9, 11, 1, dn(red, 0.3)); R(4, 4, 3, 1, up(red, 0.5)); R(7, 2, 1, 1, CREAM); R(8, 5, 3, 3, CREAM)
	ico("cap")
	I(); E(7, 7, 6, 6, red); R(1, 7, 13, 6, red); R(1, 12, 12, 2, dn(red, 0.35)); R(6, 6, 9, 4, Color("#22344a")); R(7, 6, 6, 1, Color("#8fd0e4")); R(6, 1, 2, 4, CREAM); R(3, 4, 2, 1, up(red, 0.5)); R(3, 9, 2, 2, IRON)
	ico("helmet")
	var gk := Color("#8a5a34"); I(); for k in range(4): R(3 + k * 2, 2 + [2, 0, 0, 1][k], 1, 7, gk); R(4 + k * 2, 3 + [2, 0, 0, 1][k], 1, 6, up(gk, 0.25))
	R(3, 7, 9, 5, gk); R(3, 7, 1, 5, up(gk, 0.3)); R(12, 7, 2, 3, gk); R(3, 12, 9, 2, CREAM); R(3, 13, 9, 1, IRON)
	ico("glove")
	I(); E(7.5, 5, 6, 3.6, red); E(7.5, 4.4, 3.4, 1.6, dn(red, 0.4)); R(9, 6, 4, 9, red); for k in range(3): R(9, 8 + k * 3, 4, 1, CREAM); R(9, 14, 1, 1, CREAM); R(11, 14, 1, 1, CREAM); R(3, 5, 2, 1, up(red, 0.4)); R(12, 6, 1, 8, dn(red, 0.3))
	ico("scarf")
	I(); R(1, 5, 14, 1, ink); R(1, 6, 6, 5, ink); R(9, 6, 6, 5, ink); R(2, 7, 4, 3, CYAN); R(10, 7, 4, 3, CYAN); R(2, 7, 2, 1, CREAM); R(10, 7, 2, 1, CREAM); R(1, 3, 1, 3, ink); R(14, 3, 1, 3, ink)
	ico("glasses")
	var wd := Color("#8a5230"); I(); R(2, 1, 12, 13, wd); R(2, 1, 12, 1, up(wd, 0.45)); R(3, 3, 5, 9, up(wd, 0.12)); R(8, 3, 5, 9, up(wd, 0.06)); R(8, 2, 1, 11, dn(wd, 0.45)); P(7, 7, Color("#ffd24d")); P(9, 7, Color("#ffd24d")); R(3, 14, 2, 1, ink); R(11, 14, 2, 1, ink)
	ico("wardrobe")
	I(); R(3, 3, 5, 8, Color("#8f5a34")); R(3, 8, 11, 4, Color("#8f5a34")); R(3, 12, 11, 2, ink); R(8, 7, 2, 1, CREAM); R(3, 3, 5, 1, up(Color("#8f5a34"), 0.4))
	ico("shoe")
	I(); E(7.5, 9, 6, 4.4, CREAM); E(7.5, 9, 4, 2.8, Color("#c8632e")); R(6, 1, 1, 4, Color("#d9d0c0")); R(9, 2, 1, 3, Color("#d9d0c0"))
	ico("food")
	I(); R(3, 6, 8, 7, CREAM); R(11, 7, 2, 4, CREAM); _clear(11, 8, 1, 2); R(4, 6, 6, 1, Color("#6b4428")); R(5, 2, 1, 3, IRON); R(8, 1, 1, 4, IRON); R(2, 13, 10, 1, Color("#dcc391"))
	ico("cup")
	I(); R(2, 3, 12, 8, Color("#4a4f5c")); R(3, 4, 10, 6, Color("#58c4ea")); R(6, 11, 4, 2, dn(IRON, 0.2)); R(4, 13, 8, 1, IRON)
	ico("tv")
	I(); R(2, 6, 12, 6, Color("#77685a")); R(4, 3, 4, 4, Color("#9a5a36")); R(9, 4, 3, 3, IRON); E(5, 11, 1.6, 1.6, Color("#2b2a31")); L(9, 9, 13, 6, Color("#c79a2e"))
	ico("scrap")
	I(); R(3, 1, 10, 13, CREAM); R(3, 1, 10, 3, blue); R(5, 6, 6, 1, ink); R(5, 8, 6, 1, ink); R(5, 10, 3, 1, ink); R(10, 10, 2, 3, red)
	ico("report")
	I(); R(2, 3, 12, 9, CREAM); R(2, 3, 12, 3, Color("#c84a8a")); R(4, 8, 5, 1, ink); R(4, 10, 3, 1, ink); E(11.5, 9.5, 1.6, 1.6, GOLD)
	ico("mag")
	I(); for k in range(6): R(9 - k, 2 + k, 2, 1, ink); R(9 - k, 12 - k, 2, 1, ink)
	ico("left")
	I(); for k in range(6): R(5 + k, 2 + k, 2, 1, ink); R(5 + k, 12 - k, 2, 1, ink)
	ico("right")
	I(); E(7.5, 8, 5.4, 5.4, Color("#ecc39e")); R(3, 2, 9, 4, Color("#3a2416")); R(2, 4, 2, 4, Color("#3a2416")); P(5, 8, ink); P(9, 8, ink); R(6, 11, 3, 1, Color("#b5523a"))
	ico("face")
	# Lig rozetleri: bronz, gümüş, altın kalkan; çöl için güneşli kaktüs
	for q in [[1, "#c9743a"], [2, "#b4bfcc"], [3, "#f2b83a"]]:
		var c := Color(q[1])
		I()
		for y in range(2, 15):
			var hw: int = 6 if y < 9 else 6 - (y - 8)
			if hw > 0: R(8 - hw, y, hw * 2, 1, c)
		R(2, 2, 12, 1, up(c, 0.55)); R(2, 3, 1, 6, up(c, 0.35)); R(13, 3, 1, 6, dn(c, 0.3))
		R(4, 4, 8, 5, dn(c, 0.62)); R(5, 9, 6, 1, dn(c, 0.62)); R(6, 10, 4, 1, dn(c, 0.62))
		for k in range(q[0]): R(8 + k * 3 - (q[0] * 3 - 1) / 2, 5, 2, 4, up(c, 0.7))
		ico("league_%d" % q[0])
	# Pist: kavisli yol ve damalı bayrak; pist kupaları (mavi, turuncu, kırmızı kurdeleli)
	I(); E(7.5, 9, 7, 5.4, CREAM); E(7.5, 9, 6.2, 4.7, Color("#4a4852")); E(7.5, 9, 3.4, 2.0, CREAM); E(7.5, 9, 2.7, 1.3, grn)
	R(9, 1, 1, 7, ink); for a in range(3): for b in range(2): R(10 + a * 2, 1 + b * 2, 2, 2, ink if (a + b) % 2 == 0 else CREAM)
	ico("track")
	# Pist ligleri: çamurlu ralli arabası, kart, start ağacı, dev arka lastikli drag arabası
	I(); car_side(Color("#e07a28")); R(9, 3, 3, 1, Color("#ffe58a")); R(1, 10, 14, 1, Color("#8a5a34")); for q in [[0, 13], [2, 14], [5, 13], [7, 14], [14, 13]]: R(q[0], q[1], 2, 1, Color("#8a5a34"))
	ico("rally")
	I(); R(1, 9, 13, 2, blue); R(11, 7, 4, 2, blue); R(4, 6, 2, 4, ink); E(7, 5, 2, 2, red); R(6, 7, 3, 3, Color("#f2f2f2")); L(10, 6, 9, 9, ink); E(3, 11, 2.2, 2.2, Color("#2b2a31")); E(12, 11, 1.8, 1.8, Color("#2b2a31")); P(3, 11, IRON); P(12, 11, IRON)
	ico("kart")
	I(); R(5, 1, 6, 12, Color("#3a3f4c")); R(7, 13, 2, 2, IRON); R(4, 14, 8, 1, IRON)
	for r in range(4): for k in range(2): R(6 + k * 2 + k, 2 + r * 3, 2, 2, [Color("#ffffff"), Color("#ffc83a"), Color("#ffc83a"), Color("#3eff6b")][r])
	ico("xmas")
	I(); R(3, 7, 12, 3, Color("#8a5ac2")); R(5, 5, 5, 2, Color("#8a5ac2")); R(6, 5, 2, 2, Color("#bfe6f2")); R(10, 4, 3, 3, IRON); R(10, 3, 3, 1, up(IRON, 0.4)); R(3, 7, 12, 1, up(Color("#8a5ac2"), 0.4)); R(0, 4, 1, 4, red); R(1, 5, 3, 1, red); E(4, 10, 3.4, 3.4, Color("#2b2a31")); E(4, 10, 1.4, 1.4, IRON); E(13, 11, 1.6, 1.6, Color("#2b2a31")); P(13, 11, IRON)
	ico("prodrag")
	for q in [[1, "#58b0e0"], [2, "#f0a030"], [3, "#e0463a"]]:
		var c := Color(q[1])
		I(); R(3, 9, 4, 6, c); R(9, 9, 4, 6, c); P(5, 14, Color(0, 0, 0, 0)); R(3, 9, 1, 6, up(c, 0.4))
		E(7.5, 6, 5.6, 5.6, GOLD); E(7.5, 6, 4.2, 4.2, up(GOLD, 0.45)); E(7.5, 6, 3.4, 3.4, c)
		for k in range(q[0]): R(8 + k * 2 - q[0], 4, 1, 4, CREAM)
		ico("track_%d" % q[0])
	I(); E(10, 5, 3.6, 3.6, Color("#f28a3a")); R(1, 11, 14, 3, Color("#e3b368")); R(1, 11, 14, 1, up(Color("#e3b368"), 0.4))
	R(5, 3, 3, 9, grn); R(2, 6, 2, 3, grn); R(3, 8, 2, 1, grn); R(9, 5, 2, 3, grn); R(8, 7, 2, 1, grn); R(5, 3, 1, 9, up(grn, 0.4))
	ico("desert")
	# GitHub simgesi (koyu yuvarlak rozet üstünde krem kedi silueti)
	var gh := Color("#2a2d38")
	I(); E(7.5, 7.5, 6.2, 6.2, gh); E(7.0, 6.5, 5.2, 5.0, up(gh, 0.14))
	P(5, 3, CREAM); P(10, 3, CREAM)
	R(5, 4, 2, 2, CREAM); R(9, 4, 2, 2, CREAM)
	R(4, 5, 8, 4, CREAM); R(5, 9, 6, 1, CREAM)
	R(6, 10, 4, 4, CREAM); P(5, 11, CREAM); P(4, 11, CREAM); P(3, 10, CREAM)
	ico("github")
func _clear(x: int, y: int, w: int, h: int) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w): im.set_pixel(xx, yy, Color(0, 0, 0, 0))
func _hole(cx: float, cy: float, r: float) -> void:
	for y in range(16):
		for x in range(16):
			if Vector2(x - cx, y - cy).length() <= r: im.set_pixel(x, y, Color(0, 0, 0, 0))
func _star(c: Color) -> void:
	for q in [[7, 1, 2, 2], [6, 3, 4, 2], [1, 5, 14, 2], [3, 7, 10, 1], [4, 8, 8, 2], [3, 10, 10, 1], [3, 11, 4, 1], [9, 11, 4, 1], [2, 12, 3, 1], [11, 12, 3, 1]]: R(q[0], q[1], q[2], q[3], c)
	R(7, 2, 1, 3, up(c, 0.6)); R(3, 5, 3, 1, up(c, 0.6))
