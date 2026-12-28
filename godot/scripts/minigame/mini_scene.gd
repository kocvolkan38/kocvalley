class_name MiniScene
extends RefCounted
## Mini oyun sahnesinin temeli. Sahne 300x150 sanat pikselidir, ekranda 2 kat çizilir.
## Bir oyun: start() kurar, tick() ilerletir, paint() çizer, press/drag/release dokunmayı alır, win() bitirir.
## Klavye: oklar spots() noktaları arasında gezer (ya da free_cursor ile imleci sürer), E/Boşluk basar.

const W := 300.0
const H := 150.0
const GREEN := Color("#58c46a")
const GREEN_L := Color("#9af0ad")
const RED := Color("#e8513f")
const GOLD := Color("#ffc93c")
const CREAM := Color("#fff3d6")
const OUT := Color("#23150e")

var ci: CanvasItem
var rng := RandomNumberGenerator.new()
var time: float = 0.0
var diff: float = 1.0         ## Seviye + seçili zorluk katsayısı (~0.35 kolay .. 1.0 orta .. 1.95 usta)
var done: bool = false
var score: float = 0.0        ## 0..1, win() ile gelir
var shake: float = 0.0
var held: bool = false
var cursor := Vector2(150, 75)
var focus: int = 0
var key_mode: bool = false    ## son girdi klavyeden geldi: odak çerçevesi görünür
var free_cursor: bool = false
var axis := Vector2.ZERO
var _bits: Array = []
var _fx: Array = []           ## [pos, fx_id, life, max_life]

# --- Oyunların doldurduğu işlevler ---------------------------------------------
func rule() -> String: return ""
func keys() -> Array: return ["E"]
func start() -> void: pass
func tick(_dt: float) -> void: pass
func paint() -> void: pass
func press(_p: Vector2) -> void: pass
func drag(_p: Vector2) -> void: pass
func release(_p: Vector2) -> void: pass
func dir_key(_d: Vector2i) -> bool: return false  ## ok tuşunu kendisi kullanırsa true döner
func spots() -> Array: return []

func win(s: float) -> void:
	if done: return
	done = true; score = clampf(s, 0.0, 1.0)

# --- Akış ----------------------------------------------------------------------
func update(dt: float) -> void:
	if not done:
		time += dt
		if free_cursor and axis != Vector2.ZERO:
			key_mode = true
			cursor = (cursor + axis * 130.0 * dt).clamp(Vector2(4, 4), Vector2(W - 4, H - 4))
			drag(cursor)
		tick(dt)
	shake = maxf(0.0, shake - dt * 12.0)
	for b in _bits:
		b[0] += b[1] * dt; b[1].y += b[4] * dt; b[3] -= dt
	_bits = _bits.filter(func(b): return b[3] > 0.0)
	for f in _fx:
		f[2] -= dt
	_fx = _fx.filter(func(f): return f[2] > 0.0)

func render(canvas: CanvasItem) -> void:
	ci = canvas
	var o := Vector2(roundf(randf_range(-shake, shake)), roundf(randf_range(-shake, shake))) * 2.0 if shake > 0.1 else Vector2.ZERO
	ci.draw_set_transform(o, 0.0, Vector2(2, 2))
	paint()
	for b in _bits: rect(b[0].x, b[0].y, b[5], b[5], b[2])
	for f in _fx:
		var prog: float = 1.0 - clampf(float(f[2]) / float(f[3]), 0.0, 1.0)
		var ftex: Texture2D = FxArt.frame_at(str(f[1]), prog)
		if ftex:
			var sz := ftex.get_size()
			ci.draw_texture(ftex, (Vector2(f[0]) - sz * 0.5).round())
	if key_mode and not done:
		if free_cursor: ring_at(cursor, 7)
		elif not spots().is_empty(): ring_at(spots()[clampi(focus, 0, spots().size() - 1)], 12)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func action(down: bool) -> void:
	key_mode = true; held = down
	var p := focus_pos()
	if down: press(p)
	else: release(p)
func focus_pos() -> Vector2:
	var s := spots()
	return cursor if free_cursor or s.is_empty() else s[clampi(focus, 0, s.size() - 1)]
func move_focus(d: Vector2i) -> void:
	if dir_key(d): key_mode = true; return
	var s := spots()
	if free_cursor or s.is_empty(): return
	key_mode = true
	var from: Vector2 = focus_pos(); var best := -1; var bd := INF
	for i in range(s.size()):
		var v: Vector2 = s[i] - from
		var along: float = v.dot(Vector2(d)); if along < 3.0: continue
		var c: float = along + absf(v.dot(Vector2(-d.y, d.x))) * 2.2
		if c < bd: bd = c; best = i
	if best >= 0: focus = best; RetroAudio.click()

# --- Çizim yardımcıları -----------------------------------------------------------
static var _tex: Dictionary = {}
static func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://assets/ui/mini/" + n + ".png")
	return _tex[n]
func rect(x: float, y: float, w: float, h: float, c: Color) -> void: ci.draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), c)
func frame(x: float, y: float, w: float, h: float, c: Color, fill := Color(0, 0, 0, 0)) -> void:
	if fill.a > 0.0: rect(x, y, w, h, fill)
	rect(x, y, w, 1, c); rect(x, y + h - 1, w, 1, c); rect(x, y, 1, h, c); rect(x + w - 1, y, 1, h, c)
func spr(n: String, x: float, y: float, mod := Color.WHITE) -> void: ci.draw_texture(tex(n), Vector2(roundf(x), roundf(y)), mod)
## Merkezinden, istenirse döndürülmüş
func spr_c(n: String, p: Vector2, ang: float = 0.0, mod := Color.WHITE, pivot := Vector2(-1, -1)) -> void:
	var t := tex(n); var s := t.get_size(); var pv := (s / 2.0).floor() if pivot.x < 0 else pivot
	if ang == 0.0: ci.draw_texture(t, (p - pv).round(), mod); return
	ci.draw_set_transform(p.round() * 2.0, ang, Vector2(2, 2)); ci.draw_texture(t, -pv, mod); ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
func disc(p: Vector2, r: int, c: Color) -> void:
	for y in range(-r, r + 1): var hw := int(sqrt(float(r * r - y * y) + 0.6)); rect(p.x - hw, p.y + y, hw * 2 + 1, 1, c)
## Kalın piksel çizgi
func line(a: Vector2, b: Vector2, c: Color, w: int = 2) -> void:
	var n := maxi(1, int(maxf(absf(b.x - a.x), absf(b.y - a.y))))
	for i in range(0, n + 1, maxi(1, w - 1)): var p := a.lerp(b, float(i) / n); rect(p.x - w / 2, p.y - w / 2, w, w, c)
func arc(p: Vector2, r: float, a0: float, a1: float, c: Color, w: int = 4) -> void:
	var n := maxi(2, int(absf(a1 - a0) * r / 1.4))
	for i in range(n + 1): var a := lerpf(a0, a1, float(i) / n); rect(p.x + cos(a) * r - w / 2, p.y + sin(a) * r - w / 2, w, w, c)
func ring_at(p: Vector2, r: int) -> void:
	var on := CREAM if int(Time.get_ticks_msec() / 200) % 2 == 0 else GOLD
	for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		var x: float = p.x + q[0] * r; var y: float = p.y + q[1] * r
		for k in [[1, OUT], [0, on]]: rect(x - (4 if q[0] > 0 else 0) - k[0], y - k[0], 5 + k[0] * 2, 1 + k[0] * 2, k[1]); rect(x - k[0], y - (4 if q[1] > 0 else 0) - k[0], 1 + k[0] * 2, 5 + k[0] * 2, k[1])
func txt(p: Vector2, s: String, c: Color = CREAM, al: int = HORIZONTAL_ALIGNMENT_CENTER, w: float = 0.0, size: int = 16) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var ww: float = w * 2.0 if w > 0.0 else 400.0
	var x: float = p.x * 2.0 - (ww / 2.0 if al == HORIZONTAL_ALIGNMENT_CENTER else 0.0)
	UiKit.draw_text(ci, Vector2(roundf(x), roundf(p.y * 2.0)), s, size, c, al, ww)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
## Dolum çubuğu: yeşil hedef aralığı [g0, g1]
func vbar(x: float, y: float, h: float, v: float, g0: float, g1: float, c: Color) -> void:
	frame(x - 1, y - 1, 12, h + 2, OUT, Color("#2b2430"))
	rect(x, y + h * (1.0 - g1), 10, h * (g1 - g0), Color("#2f6a3c"))
	var vh := roundf(h * clampf(v, 0.0, 1.0)); rect(x + 2, y + h - vh, 6, vh, c)
	for g in [g0, g1]: rect(x - 3, y + h * (1.0 - g), 16, 1, GREEN_L)
func bits(p: Vector2, c: Color, n: int = 8, sp: float = 70.0, grav: float = 160.0, size: float = 2.0) -> void:
	for i in range(n): var a := randf() * TAU; _bits.append([p, Vector2(cos(a), sin(a) - 0.4) * randf_range(0.3, 1.0) * sp, c.lightened(randf() * 0.4), randf_range(0.25, 0.6), grav, size])
func spark_fx(p: Vector2) -> void: _fx.append([p, "fx_spark", 0.28, 0.28])
func good(p: Vector2) -> void: RetroAudio.wrench(); bits(p, GOLD, 9); spark_fx(p); shake = 1.2
func bad(p: Vector2) -> void: RetroAudio.crash(); bits(p, RED, 7); shake = 2.6
func near(p: Vector2, list: Array, r: float) -> int:
	var b := -1; var bd := r
	for i in range(list.size()): var d: float = p.distance_to(list[i]); if d < bd: bd = d; b = i
	return b
