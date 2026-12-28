class_name MotorGarage
extends RefCounted
## Lig araçları: karting garajı ve pro drag atölyesi. Bunlar yola çıkmaz, yalnızca kendi pistinde koşar;
## yarış sürerken GameState.guest_vehicle olarak sürülür.

const UID := "guest"
const KART_SIZE := [48.0, 28.8]
const STRIP_SIZE := [80.0, 48.0]
const KART_LOOKS: Array = [["a", "Kırmızı"], ["b", "Mavi"], ["c", "Turuncu"], ["d", "Yeşil"], ["e", "Mor"], ["f", "Camgöbeği"]]

## Kart parçaları: üç seviye, sırayla takılır.
const KART_PRICE: int = 6500
const KART_PARTS := {
	"engine": {"name": "Kart motoru", "icon": "engine", "cost": [1800, 4200, 9000], "steps": ["Temiz karbüratör", "125 cc iki zamanlı", "Vitesli yarış motoru"], "note": "Hızlanma ve son hız artar."},
	"tire": {"name": "Kart lastiği", "icon": "tire", "cost": [900, 2200, 4800], "steps": ["Yarı slick", "Yumuşak slick", "Yarış hamuru"], "note": "Virajda daha az kayar."},
	"frame": {"name": "Kart şasisi", "icon": "wrench", "cost": [1200, 3000, 6500], "steps": ["Sertleştirilmiş şasi", "Hafif boru şasi", "Yarış şasisi"], "note": "Dönüşü keskinleşir."}
}

## Pro drag gövdeleri. Hepsi aynı kuralla güçlenir, ağırlığı ve havası farklıdır.
const BODIES: Array[Dictionary] = [
	{"id": "dogan", "name": "Drag Doğan", "price": 24000, "power": 1.0, "top": 0.98, "note": "Dedenin zamanından gövde, içi roket."},
	{"id": "yildiz", "name": "Drag Yıldız 78", "price": 27000, "power": 1.03, "top": 0.98, "note": "Uzun burun, sakin kalkış."},
	{"id": "civic", "name": "Drag Vadi R", "price": 32000, "power": 1.03, "top": 1.01, "note": "Hafif gövde, çabuk devir."},
	{"id": "e36", "name": "Drag Bavyera", "price": 36000, "power": 1.05, "top": 1.02, "note": "Dengeli, düz çizgide sadık."},
	{"id": "supra", "name": "Drag Süper", "price": 48000, "power": 1.08, "top": 1.05, "note": "Kompresörü en iyi bu taşır."},
	{"id": "skyline", "name": "Drag Ufuk", "price": 52000, "power": 1.09, "top": 1.05, "note": "Pistin en sağlam gövdesi."}
]
const STRIP_PARTS := {
	"rear": {"name": "Dev arka slikler", "icon": "tire", "cost": [6000, 14000, 30000], "steps": ["Geniş slik", "Kırışık yanak slik", "Dev pro slik"], "note": "Kalkışta patinaj azalır."},
	"front": {"name": "İnce ön lastikler", "icon": "racecar", "cost": [2500, 6000, 12000], "steps": ["Dar ön lastik", "Bisiklet lastiği gibi", "Karbon ön takım"], "note": "Ön hafifler, son hız artar."},
	"blower": {"name": "Kompresörlü motor", "icon": "turbo", "cost": [9000, 22000, 48000], "steps": ["Kaput delen kompresör", "Çift emişli kompresör", "Metanol canavarı"], "note": "Güç çok artar. Kaputtan taşar."},
	"gearbox": {"name": "Drag şanzımanı", "icon": "gear", "cost": [4000, 9500, 20000], "steps": ["Kısa oranlı şanzıman", "Düz dişli şanzıman", "Havalı vites"], "note": "Vites geçişi hızlanır, kusursuz aralık genişler."}
}

static func new_kart() -> Dictionary: return {"own": false, "look": "b", "engine": 0, "tire": 0, "frame": 0}
static func new_strip() -> Dictionary: return {"body": "", "rear": 0, "front": 0, "blower": 0, "gearbox": 0}
static func kart() -> Dictionary: return MotorLeague.root()["kart"]
static func strip() -> Dictionary: return MotorLeague.root()["strip"]
static func has_strip_car() -> bool: return str(strip()["body"]) != ""

static func body(id: String) -> Dictionary:
	for b in BODIES: if b["id"] == id: return b
	return BODIES[0]

static func _ride(sprite: String, size: Array, nm: String, stats: Dictionary) -> Dictionary:
	var v := {"uid": UID, "modelId": sprite, "category": "guest", "name": nm, "sprite": sprite, "size": size, "color": "", "fuel": 60.0, "maxFuel": 60.0, "condition": 100.0, "tunerMods": {}, "tuning": {}, "guest": true, "parkedScene": ""}
	v.merge(stats)
	return v

## lv 0-3 arası; kiralık kart 0'dır.
static func _kart_stats(e: float, t: float, f: float) -> Dictionary: return {"maxSpeed": 218.0 + e * 13.0, "accel": 330.0 + e * 36.0, "handling": 4.9 + t * 0.26 + f * 0.24}

static func my_kart() -> Dictionary:
	var k := kart()
	if not bool(k["own"]): return _ride("v_kart_b", KART_SIZE, Loc.t("Kiralık Kart"), _kart_stats(0, 0, 0))
	return _ride("v_kart_" + str(k["look"]), KART_SIZE, Loc.t("Kendi Kartın"), _kart_stats(0.4 + float(k["engine"]), 0.4 + float(k["tire"]), 0.4 + float(k["frame"])))

static func rival_kart(tier: int, look: String, skill: float) -> Dictionary:
	var lv: float = float(tier) + (skill - 0.80) * 3.0
	return _ride("v_kart_" + look, KART_SIZE, ["Kiralık Kart", "125 cc Kart", "Yarış Kartı"][tier], _kart_stats(lv, lv, lv))

## Drag gücü DragRun'ın okuduğu alanlarla verilir: power hızlanma, top son hız, hook tutunma, box şanzıman.
static func _strip_stats(b: Dictionary, r: float, f: float, w: float, g: float) -> Dictionary:
	return {"maxSpeed": (690.0 + w * 48.0 + f * 16.0) * float(b["top"]), "accel": (400.0 + w * 62.0 + r * 10.0) * float(b["power"]), "handling": 3.0 + f * 0.3, "hook": 0.30 + r * 0.17, "box": g, "pro": true}

static func my_strip() -> Dictionary:
	var c := strip()
	var b := body(str(c["body"]))
	return _ride("v_drag_" + str(b["id"]), STRIP_SIZE, str(b["name"]), _strip_stats(b, float(c["rear"]), float(c["front"]), float(c["blower"]), float(c["gearbox"])))

static func rival_strip(tier: int, look: String, skill: float) -> Dictionary:
	var lv: float = clampf(float(tier) * 1.05 + (skill - 0.80) * 2.0, 0.0, 3.0)
	return _ride("v_drag_" + look, STRIP_SIZE, str(body(look)["name"]) if look in ["dogan", "yildiz", "civic", "e36", "supra", "skyline"] else "Drag Rotor", _strip_stats({"top": 1.05, "power": 1.12}, lv, lv, lv, lv))

# --- Satın alma --------------------------------------------------------------
static func _pay(price: int) -> bool:
	if int(GameState.s["money"]) < price:
		GameState.notify(Loc.f("Yetersiz bakiye! (%d TL)", [price]), "bad")
		return false
	GameState.s["money"] = int(GameState.s["money"]) - price
	GameState.record_stat("expenseParts", price)
	RetroAudio.cash()
	return true

static func _done() -> void:
	GameState.save_game()
	GameState.state_changed.emit()

static func buy_kart() -> bool:
	if bool(kart()["own"]) or not _pay(Economy.cost(KART_PRICE)): return false
	kart()["own"] = true
	GameState.notify("Artık kendi kartın var!", "good")
	_done()
	return true

static func paint_kart(look: String) -> void:
	kart()["look"] = look
	RetroAudio.click()
	_done()

static func buy_body(id: String) -> bool:
	var price: int = body_price(id)
	if str(strip()["body"]) == id or not _pay(price): return false
	strip()["body"] = id
	GameState.notify(Loc.f("%s hazır! Parçaların yeni gövdeye takıldı.", [body(id)["name"]]), "good")
	_done()
	return true

## Eski gövde yarı fiyatına sayılır.
static func body_price(id: String) -> int:
	var now: String = str(strip()["body"])
	return maxi(1000, Economy.cost(body(id)["price"]) - (Economy.cost(body(now)["price"]) / 2 if now != "" else 0))

static func parts_of(kind: String) -> Dictionary: return KART_PARTS if kind == "kart" else STRIP_PARTS
static func part_price(kind: String, part: String) -> int:
	var lv: int = int(MotorLeague.root()[kind][part])
	return 0 if lv >= 3 else Economy.cost(parts_of(kind)[part]["cost"][lv])

static func buy_part(kind: String, part: String) -> bool:
	var g: Dictionary = MotorLeague.root()[kind]
	if int(g[part]) >= 3 or not _pay(part_price(kind, part)): return false
	g[part] = int(g[part]) + 1
	RetroAudio.wrench()
	GameState.notify(Loc.f("%s takıldı!", [parts_of(kind)[part]["steps"][int(g[part]) - 1]]), "good")
	_done()
	return true
