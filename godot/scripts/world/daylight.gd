class_name Daylight
extends RefCounted
## Gün boyu kesintisiz güneş hareketi, yumuşak gündüz-akşam-gece geçişi ve yönlü gölge hesapları.
## Hiçbir saatte ani renk ya da ışık sıçraması olmaz; bütün geçişler smoothstep ile eğriler.

## 24 saatlik atmosfer renk anahtarları: [saat, Color(r, g, b, a)]
const SKY_KEYS := [
	[0.00, Color(0.04, 0.07, 0.22, 0.50)],   # Gece yarısı derin lacivert
	[4.75, Color(0.05, 0.08, 0.24, 0.46)],   # Sabaha karşı lacivert
	[6.00, Color(0.36, 0.22, 0.34, 0.28)],   # Şafak moru-gül
	[7.25, Color(1.00, 0.82, 0.54, 0.13)],   # Altın sabah güneşi
	[9.25, Color(1.00, 0.96, 0.84, 0.03)],   # Berrak kuşluk
	[13.00, Color(1.00, 0.99, 0.95, 0.00)],  # Öğle tam gün ışığı
	[16.00, Color(1.00, 0.88, 0.62, 0.06)],  # İkindi sıcaklığı
	[17.75, Color(0.98, 0.64, 0.28, 0.15)],  # Altın saat kehribar
	[19.00, Color(0.90, 0.38, 0.22, 0.25)],  # Gün batımı mercan-turuncu
	[20.00, Color(0.26, 0.17, 0.38, 0.35)],  # Alacakaranlık mor-indigo
	[21.00, Color(0.06, 0.10, 0.26, 0.46)],  # Gece sokak yarışı laciverti
	[22.75, Color(0.04, 0.07, 0.22, 0.50)],  # Derin gece
	[24.00, Color(0.04, 0.07, 0.22, 0.50)]
]

static func _smooth(edge0: float, edge1: float, x: float) -> float:
	if is_equal_approx(edge0, edge1): return 1.0 if x >= edge1 else 0.0
	var t: float = clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func hour_of(minutes: float) -> float:
	return fposmod(minutes / 60.0, 24.0)

## 0.0 (tam gündüz) -> 1.0 (tam gece) arasında yumuşak geçiş.
static func night_factor(minutes: float) -> float:
	var h: float = hour_of(minutes)
	if h < 5.0: return 1.0
	if h < 7.5: return 1.0 - _smooth(5.0, 7.5, h)
	if h < 18.0: return 0.0
	if h < 21.25: return _smooth(18.0, 21.25, h)
	return 1.0

## Sokak lambaları, farlar, neon ve tabelalar için yumuşak parlama (18:15 -> 20:30 açılır, 05:30 -> 07:15 söner).
static func lamp_factor(minutes: float) -> float:
	var h: float = hour_of(minutes)
	if h < 5.5: return 1.0
	if h < 7.25: return 1.0 - _smooth(5.5, 7.25, h)
	if h < 18.25: return 0.0
	if h < 20.50: return _smooth(18.25, 20.50, h)
	return 1.0

## Gün doğumu ve gün batımında ufuktan gelen sıcak güneş parıltısı: {alpha, side (-1 sol/batı, +1 sağ/doğu), color}
static func horizon_glow(minutes: float, rain: float = 0.0) -> Dictionary:
	var h: float = hour_of(minutes)
	var cloud: float = lerpf(1.0, 0.25, rain)
	if h >= 5.75 and h <= 9.0:
		var a: float = sin(clampf((h - 5.75) / 3.25, 0.0, 1.0) * PI) * 0.16 * cloud
		return {"alpha": a, "side": 1.0, "color": Color(1.0, 0.78, 0.42, a)}
	if h >= 16.75 and h <= 20.25:
		var a: float = sin(clampf((h - 16.75) / 3.5, 0.0, 1.0) * PI) * 0.20 * cloud
		return {"alpha": a, "side": -1.0, "color": Color(1.0, 0.52, 0.24, a)}
	return {"alpha": 0.0, "side": 0.0, "color": Color(0, 0, 0, 0)}

## 24 saat boyunca kesintisiz atmosfer renk örtüsü.
static func atmosphere_tint(minutes: float, rain: float = 0.0, is_desert: bool = false) -> Color:
	var h: float = hour_of(minutes)
	var c: Color = SKY_KEYS[0][1]
	for i in range(SKY_KEYS.size() - 1):
		var h0: float = float(SKY_KEYS[i][0])
		var h1: float = float(SKY_KEYS[i + 1][0])
		if h >= h0 and h <= h1:
			var t: float = _smooth(h0, h1, h)
			c = (SKY_KEYS[i][1] as Color).lerp(SKY_KEYS[i + 1][1] as Color, t)
			break
	if is_desert:
		# Çölde gündüz sıcak kum parıltısı hafifçe korunur
		c.r = minf(1.0, c.r + 0.04 * (1.0 - night_factor(minutes)))
	elif rain > 0.01:
		c = c.blend(Color(0.17, 0.23, 0.36, 0.18 * rain))
	return c

## Güneşin doğudan (sağ) batıya (sol) hareketine göre yönlü gölge vektörü, boyu ve tonu.
## Sabah: gölgeler sola-aşağı uzun; öğle: kısa ve merkeze yakın; ikindi/akşam: sağa-aşağı uzun; gece: kaybolur.
static func sun_shadow(minutes: float, rain: float = 0.0) -> Dictionary:
	var h: float = hour_of(minutes)
	var u: float = clampf((h - 6.0) / 14.0, 0.0, 1.0)  # 0=06:00 (doğu), 0.5=13:00 (tepe), 1=20:00 (batı)
	var elev: float = sin(u * PI)
	# Görünürlük: 05:45-07:15 yumuşak açılır, 18:30-20:15 yumuşak söner
	var vis: float = _smooth(5.75, 7.25, h) * (1.0 - _smooth(18.50, 20.15, h))
	var cloud: float = lerpf(1.0, 0.26, rain)
	var alpha: float = vis * lerpf(0.18, 0.27, elev) * cloud
	# Güneş sağdayken (sabah) gölge sola (-x), güneş soldayken (akşam) gölge sağa (+x) düşer
	var sx: float = lerpf(-1.0, 1.0, u)
	var sy: float = lerpf(0.42, 0.16, elev)
	var len_mul: float = lerpf(1.55, 0.42, elev)
	var vec := Vector2(sx * 24.0 * len_mul, sy * 16.0 * len_mul)
	# Gölge rengi: sabah hafif soğuk kahve, öğle sıcak toprak, gün batımında morumsu kahve (saf siyah yok)
	var col: Color
	if u < 0.5:
		col = Color("#241b28").lerp(Color("#23150e"), _smooth(0.0, 0.45, u))
	else:
		col = Color("#23150e").lerp(Color("#261628"), _smooth(0.55, 1.0, u))
	col.a = alpha
	return {
		"vec": vec,
		"sx": sx,
		"sy": sy,
		"elev": elev,
		"len": len_mul,
		"alpha": alpha,
		"color": col
	}
