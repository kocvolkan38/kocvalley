extends Node
## Multi-channel procedural Soundtrack & SFX engine:
## 4 distinct Daytime Seasonal Stardew-inspired themes + 2000s Underground Night Synth + High-BPM Street Race Breakbeat!

signal track_changed(track_title: String)

const MIX_RATE: float = 11025.0

var muted: bool = false
var music_muted: bool = false
var current_track_id: String = ""
var current_track_title: String = ""

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
# Flat typed voice arrays for zero-allocation, ultra-fast GDScript synthesis!
const MAX_VOICES: int = 10
var _v_active: PackedInt32Array
var _v_wave: PackedInt32Array # 0=sine, 1=square, 2=tri, 3=saw, 4=noise
var _v_freq: PackedFloat32Array
var _v_phase: PackedFloat32Array
var _v_dur: PackedFloat32Array
var _v_elapsed: PackedFloat32Array
var _v_vol: PackedFloat32Array
var _v_delay: PackedFloat32Array
var _active_count: int = 0
var _eng_rpm: float = 0.0
var _eng_gear: float = 0.0
var _eng_vol: float = 0.0
var _eng_want: float = 0.0
var _eng_live: float = 0.0       ## Sürüş kodu çağırmayı bırakınca motor susar
var _eng_ph: float = 0.0
var _eng_lp: float = 0.0
const HORN_MAX_SEC: float = 1.0
var _horn_held: bool = false
var _horn_elapsed: float = 0.0
var _horn_min_sec: float = 0.09
var _horn_vol: float = 0.0
var _horn_gain: float = 0.14
var _horn_f1: float = 392.0
var _horn_f2: float = 494.0
var _horn_w1: int = 2
var _horn_w2: int = 1
var _horn_ph1: float = 0.0
var _horn_ph2: float = 0.0
var _ambient_timer: float = 2.0
var _music_timer: float = 0.2
var _music_step: int = 0
var _traffic_cd: float = 0.0

const TRACKS: Dictionary = {
	"desert_camp": {
		"title": "Kamp Ateşi",
		"step_sec": 0.19,
		"lead_wave": "square",
		"lead": [293.7, 0.0, 311.1, 370.0, 392.0, 0.0, 370.0, 311.1, 293.7, 0.0, 440.0, 392.0, 370.0, 311.1, 293.7, 0.0],
		"bass": [73.4, 0.0, 73.4, 73.4, 98.0, 0.0, 98.0, 73.4, 73.4, 0.0, 110.0, 98.0, 73.4, 0.0, 73.4, 73.4],
		"drums": true
	},
	"desert_race": {
		"title": "Bir Mil Asfalt",
		"step_sec": 0.13,
		"lead_wave": "saw",
		"lead": [293.7, 293.7, 0.0, 370.0, 0.0, 392.0, 440.0, 0.0, 466.2, 440.0, 0.0, 392.0, 370.0, 0.0, 311.1, 293.7],
		"bass": [73.4, 73.4, 73.4, 0.0, 73.4, 73.4, 98.0, 98.0, 110.0, 110.0, 110.0, 0.0, 98.0, 98.0, 73.4, 73.4],
		"drums": true
	},
	"desert_wind": {
		"title": "Issız Asfalt",
		"step_sec": 0.42,
		"lead_wave": "triangle",
		"lead": [293.7, 0.0, 0.0, 311.1, 0.0, 0.0, 370.0, 0.0, 311.1, 0.0, 0.0, 293.7, 0.0, 0.0, 0.0, 0.0],
		"bass": [73.4, 0.0, 0.0, 0.0, 73.4, 0.0, 0.0, 0.0, 98.0, 0.0, 0.0, 0.0, 73.4, 0.0, 0.0, 0.0],
		"drums": false
	},
	"track_paddock": {
		"title": "Paddock Sabahı",
		"step_sec": 0.21,
		"lead_wave": "square",
		"lead": [329.6, 0.0, 392.0, 440.0, 0.0, 440.0, 392.0, 0.0, 329.6, 0.0, 293.7, 329.6, 0.0, 246.9, 293.7, 0.0],
		"bass": [82.4, 82.4, 0.0, 82.4, 110.0, 110.0, 0.0, 110.0, 98.0, 98.0, 0.0, 98.0, 123.5, 123.5, 0.0, 123.5],
		"drums": true
	},
	"track_race": {
		"title": "Tam Gaz",
		"step_sec": 0.135,
		"lead_wave": "saw",
		"lead": [329.6, 329.6, 0.0, 493.9, 0.0, 440.0, 392.0, 0.0, 440.0, 440.0, 0.0, 587.3, 0.0, 493.9, 440.0, 392.0],
		"bass": [82.4, 82.4, 164.8, 82.4, 82.4, 164.8, 82.4, 98.0, 110.0, 110.0, 220.0, 110.0, 98.0, 196.0, 98.0, 92.5],
		"drums": true
	},
	"spring_day": {
		"title": "İlkbahar Sabahı",
		"step_sec": 0.44,
		"lead_wave": "triangle",
		"lead": [261.6, 329.6, 392.0, 493.9, 523.3, 493.9, 392.0, 329.6, 293.7, 349.2, 440.0, 392.0, 329.6, 293.7, 261.6, 0.0],
		"bass": [130.8, 0.0, 196.0, 0.0, 174.6, 0.0, 196.0, 0.0, 146.8, 0.0, 174.6, 0.0, 196.0, 0.0, 130.8, 0.0],
		"drums": false
	},
	"summer_day": {
		"title": "Yaz Güneşi",
		"step_sec": 0.34,
		"lead_wave": "triangle",
		"lead": [349.2, 440.0, 523.3, 587.3, 523.3, 440.0, 392.0, 440.0, 329.6, 392.0, 493.9, 523.3, 440.0, 392.0, 349.2, 0.0],
		"bass": [174.6, 174.6, 0.0, 220.0, 130.8, 130.8, 0.0, 196.0, 146.8, 146.8, 0.0, 174.6, 196.0, 0.0, 174.6, 0.0],
		"drums": false
	},
	"autumn_day": {
		"title": "Sonbahar Esintisi",
		"step_sec": 0.52,
		"lead_wave": "sine",
		"lead": [220.0, 261.6, 329.6, 392.0, 349.2, 329.6, 293.7, 261.6, 246.9, 293.7, 329.6, 261.6, 220.0, 196.0, 220.0, 0.0],
		"bass": [110.0, 0.0, 164.8, 0.0, 146.8, 0.0, 174.6, 0.0, 123.5, 0.0, 164.8, 0.0, 110.0, 0.0, 110.0, 0.0],
		"drums": false
	},
	"winter_day": {
		"title": "Kış Sessizliği",
		"step_sec": 0.58,
		"lead_wave": "sine",
		"lead": [523.3, 0.0, 659.3, 587.3, 523.3, 493.9, 440.0, 0.0, 392.0, 440.0, 523.3, 659.3, 587.3, 523.3, 392.0, 0.0],
		"bass": [130.8, 0.0, 0.0, 196.0, 110.0, 0.0, 0.0, 164.8, 174.6, 0.0, 0.0, 130.8, 196.0, 0.0, 130.8, 0.0],
		"drums": false
	},
	"underground_night": {
		"title": "Gece Asfaltı",
		"step_sec": 0.24,
		"lead_wave": "saw",
		"lead": [146.8, 0.0, 174.6, 220.0, 0.0, 261.6, 220.0, 174.6, 146.8, 0.0, 196.0, 220.0, 293.7, 261.6, 220.0, 174.6],
		"bass": [73.4, 73.4, 0.0, 73.4, 87.3, 0.0, 98.0, 0.0, 73.4, 73.4, 0.0, 87.3, 110.0, 0.0, 98.0, 87.3],
		"drums": true
	},
	"street_race": {
		"title": "Kırmızı Çizgi",
		"step_sec": 0.16,
		"lead_wave": "saw",
		"lead": [293.7, 293.7, 349.2, 440.0, 523.3, 440.0, 349.2, 329.6, 293.7, 349.2, 440.0, 587.3, 523.3, 440.0, 392.0, 349.2],
		"bass": [73.4, 0.0, 73.4, 73.4, 87.3, 0.0, 98.0, 98.0, 73.4, 0.0, 110.0, 0.0, 98.0, 87.3, 73.4, 65.4],
		"drums": true
	},
	"interior_home": {
		"title": "Ev Huzuru",
		"step_sec": 0.56,
		"lead_wave": "sine",
		"lead": [329.6, 392.0, 440.0, 392.0, 329.6, 293.7, 261.6, 0.0, 293.7, 329.6, 392.0, 329.6, 261.6, 0.0, 261.6, 0.0],
		"bass": [130.8, 0.0, 196.0, 0.0, 146.8, 0.0, 130.8, 0.0, 174.6, 0.0, 196.0, 0.0, 130.8, 0.0, 130.8, 0.0],
		"drums": false
	},
	"interior_workshop": {
		"title": "Sanayi Mesaisi",
		"step_sec": 0.32,
		"lead_wave": "triangle",
		"lead": [220.0, 261.6, 293.7, 329.6, 293.7, 261.6, 220.0, 196.0, 220.0, 0.0, 293.7, 329.6, 392.0, 329.6, 293.7, 220.0],
		"bass": [110.0, 0.0, 110.0, 130.8, 146.8, 0.0, 110.0, 0.0, 110.0, 0.0, 146.8, 164.8, 130.8, 0.0, 110.0, 0.0],
		"drums": true
	},
	"interior_tuner": {
		"title": "Yeraltı Garajı",
		"step_sec": 0.25,
		"lead_wave": "saw",
		"lead": [196.0, 0.0, 233.1, 261.6, 0.0, 293.7, 261.6, 233.1, 196.0, 0.0, 233.1, 311.1, 293.7, 261.6, 233.1, 0.0],
		"bass": [98.0, 98.0, 0.0, 98.0, 116.5, 0.0, 130.8, 0.0, 98.0, 0.0, 116.5, 0.0, 130.8, 116.5, 98.0, 0.0],
		"drums": true
	},
	"interior_shop": {
		"title": "Kasaba Çarşısı",
		"step_sec": 0.36,
		"lead_wave": "triangle",
		"lead": [392.0, 440.0, 493.9, 523.3, 493.9, 440.0, 392.0, 329.6, 349.2, 392.0, 440.0, 493.9, 523.3, 0.0, 392.0, 0.0],
		"bass": [196.0, 0.0, 146.8, 0.0, 196.0, 0.0, 164.8, 0.0, 174.6, 0.0, 196.0, 0.0, 130.8, 0.0, 196.0, 0.0],
		"drums": false
	},
	"interior_lokanta": {
		"title": "Ayşe’nin Tenceresi",
		"step_sec": 0.42,
		"lead_wave": "sine",
		"lead": [293.7, 329.6, 349.2, 440.0, 392.0, 349.2, 329.6, 293.7, 261.6, 293.7, 349.2, 329.6, 293.7, 0.0, 293.7, 0.0],
		"bass": [146.8, 0.0, 220.0, 0.0, 174.6, 0.0, 146.8, 0.0, 130.8, 0.0, 174.6, 0.0, 146.8, 0.0, 146.8, 0.0],
		"drums": false
	}
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_v_active.resize(MAX_VOICES); _v_active.fill(0)
	_v_wave.resize(MAX_VOICES); _v_wave.fill(0)
	_v_freq.resize(MAX_VOICES); _v_freq.fill(0.0)
	_v_phase.resize(MAX_VOICES); _v_phase.fill(0.0)
	_v_dur.resize(MAX_VOICES); _v_dur.fill(0.0)
	_v_elapsed.resize(MAX_VOICES); _v_elapsed.fill(0.0)
	_v_vol.resize(MAX_VOICES); _v_vol.fill(0.0)
	_v_delay.resize(MAX_VOICES); _v_delay.fill(0.0)
	_player = AudioStreamPlayer.new()
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.22 if OS.has_feature("web") else 0.14
	_player.stream = gen
	_player.volume_db = -6.0
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(delta: float) -> void:
	if _traffic_cd > 0.0: _traffic_cd -= delta
	var tree_paused: bool = get_tree() != null and get_tree().paused
	if tree_paused:
		_eng_live = 0.0
		_turbo_live = 0.0
		_horn_held = false
	_eng_live -= delta
	_eng_vol = move_toward(_eng_vol, _eng_want if _eng_live > 0.0 else 0.0, delta * (2.8 if tree_paused else 0.55))
	_turbo_live -= delta
	_turbo_vol = move_toward(_turbo_vol, _turbo_want if _turbo_live > 0.0 else 0.0, delta * (3.0 if tree_paused else 0.65))
	var horn_on: bool = false
	if _horn_held or (_horn_elapsed > 0.0 and _horn_elapsed < _horn_min_sec):
		_horn_elapsed += delta
		if _horn_elapsed >= HORN_MAX_SEC:
			_horn_held = false
			horn_on = false
		else:
			horn_on = _horn_held or _horn_elapsed < _horn_min_sec
	else:
		_horn_elapsed = 0.0
	_horn_vol = move_toward(_horn_vol, _horn_gain if horn_on else 0.0, delta * (4.5 if horn_on else 3.4))
	_fill_audio_buffer()

func _fill_audio_buffer() -> void:
	if not _playback: return
	var frames_avail: int = _playback.get_frames_available()
	if frames_avail <= 64: return
	var count: int = mini(frames_avail, 512)
	if muted or (_active_count <= 0 and _eng_vol <= 0.001 and _horn_vol <= 0.001 and _rain_vol <= 0.001 and _turbo_vol <= 0.001 and _bov_t <= 0.0):
		var silent := PackedVector2Array()
		silent.resize(count)
		silent.fill(Vector2.ZERO)
		_playback.push_buffer(silent)
		return

	var buf := PackedVector2Array()
	buf.resize(count)
	var dt: float = 1.0 / MIX_RATE
	var any_left: int = 0

	for vi in range(MAX_VOICES):
		if _v_active[vi] == 0: continue
		var wtype: int = _v_wave[vi]
		var freq: float = _v_freq[vi]
		var ph: float = _v_phase[vi]
		var dur: float = _v_dur[vi]
		var el: float = _v_elapsed[vi]
		var vol: float = _v_vol[vi]
		var dly: float = _v_delay[vi]
		var dph: float = freq * dt
		var inv_dur: float = 1.0 / maxf(0.001, dur)
		for i in range(count):
			if dly > 0.0:
				dly -= dt
				continue
			if el >= dur:
				break
			var env: float = (1.0 - el * inv_dur) * vol
			var s_val: float = 0.0
			if wtype == 0: s_val = sin(ph * TAU)
			elif wtype == 1: s_val = 1.0 if (ph - floor(ph)) < 0.5 else -1.0
			elif wtype == 2: s_val = 4.0 * absf((ph - floor(ph)) - 0.5) - 1.0
			elif wtype == 3: s_val = 2.0 * (ph - floor(ph)) - 1.0
			else: s_val = randf_range(-1.0, 1.0)
			var cur: Vector2 = buf[i]
			var nv: float = clampf(cur.x + s_val * env, -0.82, 0.82)
			buf[i] = Vector2(nv, nv)
			ph += dph
			el += dt
		_v_phase[vi] = ph
		_v_elapsed[vi] = el
		_v_delay[vi] = dly
		if el >= dur:
			_v_active[vi] = 0
		else:
			any_left += 1

	if _eng_vol > 0.001: _mix_engine(buf, count, dt)
	if _turbo_vol > 0.001: _mix_turbo(buf, count, dt)
	if _bov_t > 0.0: _mix_bov(buf, count, dt)
	if _horn_vol > 0.001: _mix_horn(buf, count, dt)
	if _rain_vol > 0.001: _mix_rain(buf, count)
	_active_count = any_left
	_playback.push_buffer(buf)

## Turbo spool (türbin ıslığı) + Blow-Off Valve (BOV / flutter: gaz bırakınca ve vites geçişinde "psshh-stututu")
var _turbo_boost: float = 0.0
var _turbo_vol: float = 0.0
var _turbo_want: float = 0.0
var _turbo_live: float = 0.0
var _turbo_ph: float = 0.0
var _turbo_air_lp: float = 0.0
var _bov_t: float = 0.0
var _bov_dur: float = 0.36
var _bov_amp: float = 0.0
var _bov_shift: bool = false
var _bov_ph: float = 0.0
var _bov_lp_lo: float = 0.0
var _bov_lp_hi: float = 0.0

func turbo(boost: float, load: float) -> void:
	_turbo_boost = clampf(boost, 0.0, 1.0)
	_turbo_live = 0.14
	var b: float = maxf(0.0, _turbo_boost - 0.14) / 0.86
	_turbo_want = b * (0.016 + 0.032 * clampf(load, 0.0, 1.0))

func turbo_bov(boost: float, is_shift: bool = false) -> void:
	if muted: return
	var b: float = clampf(boost, 0.25, 1.0)
	_bov_dur = 0.23 if is_shift else lerpf(0.30, 0.44, b)
	_bov_t = _bov_dur
	_bov_amp = (0.14 if is_shift else 0.17) * lerpf(0.55, 1.0, b)
	_bov_shift = is_shift
	_bov_ph = 0.0

func _mix_turbo(buf: PackedVector2Array, count: int, dt: float) -> void:
	var freq: float = lerpf(1350.0, 3850.0, _turbo_boost)
	var dph: float = freq * dt
	for i in range(count):
		_turbo_ph += dph
		var whine: float = sin(_turbo_ph * TAU) * 0.65 + sin(_turbo_ph * 2.0 * TAU) * 0.20
		var n: float = randf_range(-1.0, 1.0)
		_turbo_air_lp += (n - _turbo_air_lp) * 0.35
		var air: float = (n - _turbo_air_lp) * 0.45
		var nv: float = clampf(buf[i].x + (whine + air) * _turbo_vol, -0.82, 0.82)
		buf[i] = Vector2(nv, nv)
	if _turbo_ph > 4096.0: _turbo_ph = fmod(_turbo_ph, 1.0)

func _mix_bov(buf: PackedVector2Array, count: int, dt: float) -> void:
	var inv_d: float = 1.0 / maxf(0.05, _bov_dur)
	for i in range(count):
		if _bov_t <= 0.0: break
		var prog: float = 1.0 - (_bov_t * inv_d) # 0 -> 1
		var attack: float = minf(1.0, prog * 18.0)
		var decay: float = pow(maxf(0.0, 1.0 - prog), 1.55)
		# Vites geçişinde keskin tek boşaltma ("psshh!"), gaz bırakınca flutter ("psshh-tu-tu-tu!")
		var flutter: float = 1.0
		if not _bov_shift and prog > 0.14:
			var pulse_hz: float = lerpf(21.0, 13.5, prog)
			flutter = 0.32 + 0.68 * pow(maxf(0.0, sin((prog - 0.14) * _bov_dur * pulse_hz * TAU)), 1.6)
		var n: float = randf_range(-1.0, 1.0)
		_bov_lp_lo += (n - _bov_lp_lo) * 0.16
		var bp: float = n - _bov_lp_lo # orta-yüksek bant hava basıncı
		_bov_lp_hi += (bp - _bov_lp_hi) * 0.62
		var hiss: float = _bov_lp_hi
		# Basınç düşerken türbin ıslığının hızla inmesi
		var w_freq: float = lerpf(3200.0, 1050.0, prog)
		_bov_ph += w_freq * dt
		var whistle: float = sin(_bov_ph * TAU) * (0.28 if _bov_shift else 0.36) * (1.0 - prog * 0.65)
		var sample: float = (hiss * 0.95 + whistle) * attack * decay * flutter * _bov_amp
		var nv: float = clampf(buf[i].x + sample, -0.82, 0.82)
		buf[i] = Vector2(nv, nv)
		_bov_t -= dt
	if _bov_t < 0.0: _bov_t = 0.0

## Yağmur: süzülmüş hışırtı ve arada tek tek damlalar. İçeride boğuk gelir.
var _rain_vol: float = 0.0
var _rain_open: float = 0.3
var _rain_lp: float = 0.0
var _rain_drop: float = 0.0
func _mix_rain(buf: PackedVector2Array, count: int) -> void:
	for i in range(count):
		_rain_lp += (randf_range(-1.0, 1.0) - _rain_lp) * _rain_open
		if randf() < 0.0011: _rain_drop = randf_range(0.5, 1.0)
		_rain_drop *= 0.985
		var nv: float = clampf(buf[i].x + (_rain_lp * 0.8 + randf_range(-1.0, 1.0) * _rain_drop * _rain_open) * _rain_vol, -0.82, 0.82)
		buf[i] = Vector2(nv, nv)

## Motor sesi: devirle incelir, gazda açılır. Her vitesin tınısı ayrıdır: altta boğuk ve tok, üstte dolgun ve ince.
## Her sürüş karesinde çağrılır.
func engine(rpm: float, load: float, gear_no: int = 0) -> void:
	_eng_gear = lerpf(_eng_gear, float(gear_no), 0.18)
	_eng_rpm = rpm; _eng_live = 0.12
	_eng_want = 0.030 + 0.050 * clampf(load, 0.0, 1.0) + 0.018 * rpm

func _mix_engine(buf: PackedVector2Array, count: int, dt: float) -> void:
	var dph: float = (32.0 + _eng_gear * 3.2 + _eng_rpm * 104.0) * dt
	var open: float = 0.15 + 0.26 * _eng_rpm + 0.012 * _eng_gear
	for i in range(count):
		_eng_ph += dph
		var saw: float = 2.0 * (_eng_ph - floorf(_eng_ph)) - 1.0
		var half: float = 1.0 if fmod(_eng_ph, 2.0) < 1.0 else -1.0
		_eng_lp += (saw * (0.62 + 0.04 * _eng_gear) + half * (0.58 - 0.05 * _eng_gear) - _eng_lp) * open
		var nv: float = clampf(buf[i].x + _eng_lp * _eng_vol * 1.6, -0.82, 0.82)
		buf[i] = Vector2(nv, nv)
	if _eng_ph > 4096.0: _eng_ph = fmod(_eng_ph, 2.0)

## gear_no: geçilen vites (0 = birinci). Üst viteslerde tık daha ince, darbe daha kısadır.
func gear(up: bool, gear_no: int = 1) -> void:
	var k: float = float(clampi(gear_no, 0, 6))
	tone(140.0 + k * 16.0 if up else 190.0 + k * 10.0, 0.05, "noise", 0.10 if up else 0.05)
	if up: tone(60.0 + k * 9.0, 0.08 - k * 0.006, "triangle", 0.14, 0.02); tone(360.0 + k * 55.0, 0.06, "noise", 0.05, 0.05)
func exhaust_pop(intensity: float = 0.7, double_pop: bool = false) -> void:
	var iv: float = clampf(intensity, 0.35, 1.0)
	tone(92.0 + randf_range(-14.0, 18.0), 0.055, "triangle", 0.19 * iv)
	tone(240.0 + randf_range(-30.0, 60.0), 0.045, "noise", 0.17 * iv, 0.005)
	if double_pop:
		tone(84.0 + randf_range(-10.0, 14.0), 0.05, "triangle", 0.14 * iv, 0.095)
		tone(280.0 + randf_range(-40.0, 50.0), 0.04, "noise", 0.13 * iv, 0.10)
func nitro_hiss() -> void: tone(5200.0, 0.45, "noise", 0.07); tone(300.0, 0.30, "saw", 0.04)

func tone(freq: float, dur: float, wave: String = "square", vol: float = 0.14, delay: float = 0.0) -> void:
	if muted or freq <= 0.0: return
	var slot: int = -1
	for i in range(MAX_VOICES):
		if _v_active[i] == 0:
			slot = i; break
	if slot == -1: return
	var wt: int = 1
	if wave == "sine": wt = 0
	elif wave == "triangle": wt = 2
	elif wave == "saw": wt = 3
	elif wave == "noise": wt = 4
	_v_active[slot] = 1
	_v_wave[slot] = wt
	_v_freq[slot] = freq
	_v_phase[slot] = 0.0
	_v_dur[slot] = maxf(0.02, dur)
	_v_elapsed[slot] = 0.0
	_v_vol[slot] = vol
	_v_delay[slot] = delay
	_active_count += 1

func update_ambient(scene_id: String, is_night: bool, dt: float, is_racing: bool = false) -> void:
	var outside: bool = bool(Catalog.get_scene(scene_id).get("isExterior", false))
	var rain: float = 0.0 if scene_id == DesertMile.SCENE else Weather.rain()
	_rain_vol = move_toward(_rain_vol, rain * (0.085 if outside else 0.055), dt * 0.05); _rain_open = 0.42 if outside else 0.10
	if muted: return
	var season: String = str(GameState.s.get("season", "spring"))
	var target_track: String = "street_race" if is_racing else ""
	if scene_id == DesertMile.SCENE:
		if is_racing: target_track = "desert_race"
		else: target_track = "desert_camp" if DesertMile.is_crowded() else "desert_wind"
	if scene_id in [TrackDay.SCENE, MotorLeague.STRIP]:
		if is_racing: target_track = "track_race"
		elif TrackDay.is_crowded(): target_track = "track_paddock"
	if target_track == "":
		if scene_id == "home_interior": target_track = "interior_home"
		elif scene_id in ["repair_shop", "home_garage", "parts_shop_interior", "rival_hasan", "rival_simsek", "junk_shack_interior"]: target_track = "interior_workshop"
		elif scene_id.begins_with("tuner_"): target_track = "interior_tuner"
		elif scene_id == "restaurant_interior": target_track = "interior_lokanta"
		elif scene_id in ["market_interior", "gas_station_shop", "barber_interior", "clothes_interior", "race_wear_interior", "shoes_interior", "furniture_interior", "appliances_interior"]: target_track = "interior_shop"
		else: target_track = "underground_night" if is_night else (season + "_day")
	if target_track != current_track_id and TRACKS.has(target_track):
		current_track_id = target_track
		current_track_title = str(TRACKS[target_track]["title"])
		_music_step = 0
		track_changed.emit(current_track_title)

	if not music_muted and TRACKS.has(current_track_id):
		_music_timer -= dt
		if _music_timer <= 0.0:
			var tr: Dictionary = TRACKS[current_track_id]
			var lead_arr: Array = tr["lead"]
			var bass_arr: Array = tr["bass"]
			var idx: int = _music_step % lead_arr.size()
			var step_s: float = float(tr["step_sec"])
			var lf: float = float(lead_arr[idx])
			var bf: float = float(bass_arr[idx])
			if lf > 0.0:
				tone(lf, step_s * 0.85, str(tr["lead_wave"]), 0.042 if tr["lead_wave"] == "saw" else 0.052)
			if bf > 0.0:
				tone(bf, step_s * 0.9, "triangle", 0.068)
			if bool(tr["drums"]):
				if idx % 4 == 0: tone(62.0, 0.09, "sine", 0.11) # Kick
				if idx % 4 == 2: tone(180.0, 0.07, "noise", 0.055) # Snare
				if idx % 2 == 1: tone(6000.0, 0.03, "noise", 0.022) # Hi-hat
			_music_step += 1
			_music_timer = step_s

	_ambient_timer -= dt
	if _ambient_timer > 0.0: return
	if scene_id in ["industrial_zone", "repair_shop", "rival_hasan", "rival_simsek"]:
		_ambient_timer = randf_range(2.8, 6.2)
		var r := randf()
		if r < 0.36:
			tone(185.0, 0.06, "saw", 0.035, 0.0); tone(215.0, 0.06, "saw", 0.035, 0.08)
		elif r < 0.68:
			tone(randf_range(740.0, 980.0), 0.09, "triangle", 0.035, 0.0)
		else:
			tone(100.0, 0.28, "noise", 0.025)
	elif (scene_id == TrackDay.SCENE and TrackDay.is_crowded()) or (scene_id == DesertMile.SCENE and DesertMile.is_crowded()): # tribün uğultusu, alkış, uzaktan motor
		_ambient_timer = randf_range(0.5, 1.3)
		tone(randf_range(420.0, 700.0), randf_range(0.35, 0.6), "noise", 0.030 if is_racing else 0.018)
		if randf() < 0.25: tone(randf_range(900.0, 1300.0), 0.12, "sine", 0.020, 0.1)
		elif randf() < 0.3: tone(randf_range(90.0, 130.0), 0.4, "saw", 0.022)
	elif scene_id == "town_center":
		_ambient_timer = randf_range(2.6, 5.6)
		if not is_night and randf() < 0.55:
			var b := randf_range(1350.0, 1800.0)
			tone(b, 0.07, "sine", 0.034, 0.0); tone(b * 1.22, 0.09, "sine", 0.034, 0.08)
		elif is_night:
			tone(3200.0, 0.04, "sine", 0.022, 0.0); tone(3200.0, 0.04, "sine", 0.022, 0.07)
	elif scene_id in ["valley_highway", "home_yard"]:
		_ambient_timer = randf_range(2.4, 5.2)
		if is_night:
			tone(3100.0, 0.05, "sine", 0.024, 0.0); tone(3150.0, 0.05, "sine", 0.024, 0.07)
		else:
			var f := randf_range(1480.0, 2000.0)
			tone(f, 0.07, "sine", 0.034, 0.0); tone(f * 1.18, 0.08, "sine", 0.034, 0.09)
	else:
		_ambient_timer = 3.0

func play_traffic_pass(prox: float) -> void:
	if muted or _traffic_cd > 0.0: return
	_traffic_cd = 1.65
	tone(75.0 + prox * 24.0, 0.30, "triangle", clampf(prox * 0.065, 0.015, 0.065))

func play_pet_sound(kind: String) -> void:
	if kind == "cat":
		tone(620.0, 0.09, "triangle", 0.12, 0.0); tone(820.0, 0.12, "triangle", 0.12, 0.08); tone(540.0, 0.12, "triangle", 0.08, 0.18)
	else:
		tone(240.0, 0.08, "saw", 0.10, 0.0); tone(180.0, 0.09, "saw", 0.08, 0.06); tone(260.0, 0.08, "saw", 0.10, 0.18)

func play_dyno_rev() -> void:
	for i in range(10):
		tone(90.0 + float(i) * 38.0, 0.16, "saw", 0.11, float(i) * 0.13)

func click() -> void: tone(540.0, 0.05, "square", 0.09)
func cash() -> void: tone(880.0, 0.08, "triangle", 0.16, 0.0); tone(1174.0, 0.14, "triangle", 0.18, 0.07)
## Yazar kasa çekmecesi + zil + bozuk para şıngırtısı (gün sonu parasal özette çalar)
func cash_register() -> void:
	tone(180.0, 0.04, "noise", 0.14, 0.00)
	tone(240.0, 0.05, "square", 0.10, 0.04)
	tone(1568.0, 0.34, "triangle", 0.22, 0.09)
	tone(3136.0, 0.26, "sine", 0.15, 0.09)
	tone(2093.0, 0.14, "triangle", 0.16, 0.16)
	tone(2637.0, 0.15, "triangle", 0.16, 0.23)
	tone(3136.0, 0.22, "triangle", 0.18, 0.30)
func wrench() -> void: tone(320.0, 0.06, "saw", 0.11, 0.0); tone(460.0, 0.07, "square", 0.09, 0.08)
func level_up() -> void:
	var notes := [523.0, 659.0, 784.0, 1046.0]
	for i in range(notes.size()): tone(notes[i], 0.14, "triangle", 0.18, i * 0.09)
func engine_start() -> void: tone(95.0, 0.15, "saw", 0.12, 0.0); tone(135.0, 0.22, "saw", 0.12, 0.12)
func crash() -> void: tone(85.0, 0.18, "saw", 0.20, 0.0); tone(55.0, 0.20, "square", 0.16, 0.05)
func warning() -> void: tone(620.0, 0.10, "triangle", 0.14, 0.0); tone(466.0, 0.16, "triangle", 0.14, 0.12)
func fuel_beep() -> void: tone(1046.0, 0.08, "triangle", 0.16, 0.0); tone(1046.0, 0.11, "triangle", 0.16, 0.14)
func tow_winch() -> void:
	for i in range(6):
		tone(210.0 + float(i) * 26.0, 0.055, "saw", 0.085, float(i) * 0.11)
func heartbeat() -> void: tone(58.0, 0.10, "triangle", 0.26, 0.0); tone(50.0, 0.12, "triangle", 0.20, 0.16)
func eat() -> void: tone(420.0, 0.06, "triangle", 0.12, 0.0); tone(520.0, 0.06, "triangle", 0.12, 0.08); tone(620.0, 0.08, "triangle", 0.12, 0.16)
func door() -> void: tone(240.0, 0.07, "triangle", 0.10, 0.0); tone(310.0, 0.08, "triangle", 0.10, 0.06)
func race_beep(go: bool = false) -> void: tone(980.0 if go else 440.0, 0.25 if go else 0.12, "square", 0.16)

func _mix_horn(buf: PackedVector2Array, count: int, dt: float) -> void:
	var dp1: float = _horn_f1 * dt
	var dp2: float = _horn_f2 * dt
	for i in range(count):
		_horn_ph1 += dp1
		_horn_ph2 += dp2
		var s1: float = _sample_wave(_horn_w1, _horn_ph1)
		var s2: float = _sample_wave(_horn_w2, _horn_ph2) if _horn_f2 > 0.0 else 0.0
		var mix: float = (s1 * 0.58 + s2 * 0.42) if _horn_f2 > 0.0 else s1
		var nv: float = clampf(buf[i].x + mix * _horn_vol, -0.82, 0.82)
		buf[i] = Vector2(nv, nv)
	if _horn_ph1 > 4096.0: _horn_ph1 = fmod(_horn_ph1, 1.0)
	if _horn_ph2 > 4096.0: _horn_ph2 = fmod(_horn_ph2, 1.0)

func _sample_wave(wtype: int, ph: float) -> float:
	if wtype == 0: return sin(ph * TAU)
	if wtype == 1: return 1.0 if (ph - floor(ph)) < 0.5 else -1.0
	if wtype == 2: return 4.0 * absf((ph - floor(ph)) - 0.5) - 1.0
	return 2.0 * (ph - floor(ph)) - 1.0

## Araca göre basılı tutmaya duyarlı korna (bas-çek kısa, basılı tutunca en fazla 1 sn, tekrar etmez)
func start_horn(v: Dictionary) -> String:
	var cat: String = str(v.get("category", "sedan"))
	var mid: String = str(v.get("modelId", ""))
	var lbl: String = "♪ DÜÜT!"
	if cat == "scooter" or mid == "scooter_50":
		_horn_f1 = 880.0; _horn_f2 = 918.0; _horn_w1 = 1; _horn_w2 = 2; _horn_gain = 0.14
		lbl = "♪ BİİP!"
	elif cat == "classic" or mid in ["dogan_slx", "sahin", "kartal", "yildiz_78"]:
		_horn_f1 = 335.0; _horn_f2 = 420.0; _horn_w1 = 3; _horn_w2 = 3; _horn_gain = 0.16
		lbl = "♪ DAAAT!"
	elif cat in ["suv", "commercial"] or mid in ["anadolu_pikap", "kargo_van", "dolmus"]:
		_horn_f1 = 188.0; _horn_f2 = 236.0; _horn_w1 = 3; _horn_w2 = 1; _horn_gain = 0.18
		lbl = "♪ BOONK!"
	elif cat in ["tuner", "sport"] or mid.begins_with("tuner_") or mid.begins_with("drag_"):
		_horn_f1 = 440.0; _horn_f2 = 554.0; _horn_w1 = 3; _horn_w2 = 2; _horn_gain = 0.16
		lbl = "♪ BİİİP!"
	elif cat == "kart":
		_horn_f1 = 1040.0; _horn_f2 = 0.0; _horn_w1 = 2; _horn_w2 = 0; _horn_gain = 0.13
		lbl = "♪ PİP!"
	else:
		_horn_f1 = 392.0; _horn_f2 = 494.0; _horn_w1 = 2; _horn_w2 = 1; _horn_gain = 0.15
		lbl = "♪ DÜÜT!"
	if muted: return lbl
	_horn_ph1 = 0.0; _horn_ph2 = 0.0
	_horn_elapsed = 0.001
	_horn_held = true
	return lbl

func stop_horn() -> void:
	_horn_held = false

func play_horn(v: Dictionary) -> String:
	var lbl: String = start_horn(v)
	_horn_held = false
	return lbl
