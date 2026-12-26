class_name MiniGames
extends RefCounted
## Mini oyun kataloğu: ad -> sahne, iş -> oyun listesi. Aynı işte arka arkaya aynı oyun gelmez.

const JOBS := {
	"oil_change": ["oil", "bolts"], "filter_change": ["bolts", "assemble"], "brake_pads": ["assemble", "torque"], "antifreeze": ["bubbles", "oil"],
	"battery_spark": ["wire", "spark"], "tire_balance": ["balance", "torque"], "clutch_set": ["torque", "gears", "assemble"], "timing_belt": ["belt", "spark"],
	"suspension": ["spring", "torque"], "tune_exhaust": ["weld", "bolts"], "engine_overhaul": ["spark", "belt", "oil"], "tune_chip": ["curve", "wire"], "gearbox_repair": ["gears", "bolts"],
	"scrap": ["bolts", "weld"], "heritage_0": ["wipe"], "heritage_1": ["assemble"], "heritage_2": ["weld"], "heritage_3": ["spring"], "heritage_4": ["belt"], "heritage_5": ["spray"]
}
const PIT_TIRE := ["pit_wheel", "pit_jack"]
const PIT_FUEL := ["pit_fuel"]
const PIT_DAMAGE := ["pit_tape"]
const PIT_ANY := ["pit_signal", "wipe"]
static var _last: Dictionary = {}

static func make(id: String) -> MiniScene:
	match id:
		"oil": return MiniWorkshop.Pour.new()
		"wire": return MiniWorkshop.Wires.new()
		"bolts": return MiniWorkshop.Bolts.new()
		"spark": return MiniWorkshop.Spark.new()
		"balance": return MiniWorkshop.Balance.new()
		"assemble": return MiniWorkshop.Assemble.new()
		"bubbles": return MiniWorkshop.Bubbles.new()
		"belt": return MiniWorkshop.Belt.new()
		"spring": return MiniWorkshop.Spring.new()
		"weld": return MiniWorkshop.Weld.new()
		"curve": return MiniWorkshop.PowerMap.new()
		"gears": return MiniWorkshop.Gears.new()
		"spray": return MiniWorkshop.Spray.new()
		"wipe": return MiniWorkshop.Wipe.new()
		"fish": return MiniWorkshop.Fish.new()
		"pit_wheel": return MiniPit.Wheel.new()
		"pit_jack": return MiniPit.Jack.new()
		"pit_fuel": return MiniPit.Fuel.new()
		"pit_tape": return MiniPit.Tape.new()
		"pit_signal": return MiniPit.Orders.new()
		"toast": return MiniShop.Toast.new()
		"order_cafe": return MiniShop.Order.new(false)
		"order_kiosk": return MiniShop.Order.new(true)
		"change": return MiniShop.Change.new()
		"wash": return MiniShop.Wash.new()
		"circuit": return MiniShop.Circuit.new()
		"foil": return MiniShop.Foil.new()
		"deal": return MiniShop.Deal.new()
	return MiniWorkshop.Torque.new()

## Bir iş için oyun seçer; listede birden çok varsa öncekini tekrarlamaz.
static func pick(job: String) -> String: return pick_from(job, JOBS.get(job, ["torque"]))
static func pick_from(key: String, list: Array) -> String:
	var o: Array = list.filter(func(g): return g != _last.get(key, "")) if list.size() > 1 else list
	var g: String = o[randi() % o.size()]
	_last[key] = g
	return g
