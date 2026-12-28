class_name RaceCar
extends RefCounted
## Yarıştaki bir araç: rakip ya da oyuncunun yarış kaydı.

var id: String = ""          ## Lig kimliği; oyuncuda StreetLeague.ME
var name: String = ""
var car_name: String = ""
var model_id: String = ""
var sprite: String = ""
var paint: String = ""       ## Boya rengi; boşsa aracın kendi deseni
var neon: Color = Color("#ff38d8")
var is_player: bool = false

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var ang: float = 0.0
var max_speed: float = 300.0
var accel: float = 350.0
var handling: float = 4.0
var skill: float = 0.85
var has_nitro: bool = false

var progress: float = 0.0   ## Start çizgisinden beri alınan yol; grid'de negatif
var lateral: float = 0.0
var lane: float = 0.0
var base_lane: float = 0.0
var reaction: float = 0.2
var nitro: float = 1.0
var nitro_on: bool = false
var braking: bool = false
var stuck_time: float = 0.0
var crash_armed: bool = false     ## Bu yarışta virajda kayma / kaza olayı için işaretli mi
var crash_min_prog: float = 0.0   ## Kaza olayının en erken tetiklenebileceği mesafe
var crash_timer: float = 0.0      ## >0 iken araç spin atıp toparlanıyor
var crash_spin_dir: float = 1.0

var finished: bool = false
var finish_time: float = 0.0
var lap: int = 1
var lap_start: float = 0.0
var best_lap: float = 0.0

# Lig araçları (kart, pro drag)
var size := Vector2(80.0, 48.0)
var half_len: float = CarPhysics.HALF_LEN
var half_wid: float = CarPhysics.HALF_WID
var gears := Gearbox.new()
var hook: float = 0.55       ## Pro drag: arka lastiklerin tutunması
var gearbox: float = 0.0
var spin: float = 0.0
var chute: bool = false      ## Paraşüt açık
var trap: float = 0.0        ## Bitişteki hız

# Pist
var number: int = 0          ## Kapı numarası; 0 = yok
var tire: float = 1.0        ## Pit stoplu yarışlarda 1 taze, 0 bitik
var fuel: float = 1.0
var damage: float = 0.0
var wet: bool = false        ## Yağmur lastiği takılı
var grip: float = 1.0        ## Yıpranma ve zeminin yol tutuşa etkisi
var top: float = 1.0         ## Yıpranmanın son hıza etkisi
var stops: int = 0
var box: int = 0
var pit_at: float = 0.28     ## Lastik bu seviyeye inince pite girer
var pit_route := PackedVector2Array()
var pit_i: int = 0
var pit_hold: float = 0.0    ## Pit yolunda öndekini ne kadar bekledi
var pit_wait: float = -1.0
var slip: float = 0.0        ## Yana kayma hızı (lastik dumanı için)

func is_kart() -> bool: return size.x < 60.0
