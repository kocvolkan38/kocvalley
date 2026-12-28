class_name FuelPumpWidget
extends VBoxContainer
## Vadi Petrol basılı tutmalı yakıt pompası.
## Düğmeye veya E / Boşluk tuşuna basılı tuttukça yakıt dolar; erken bırakılırsa
## yalnızca o ana kadar dolan litre kadar ücret kesilir.

signal closed

const PUMP_RATE := 14.0 ## Litre / saniye

var _veh: Dictionary = {}
var _pumping: bool = false
var _btn_held: bool = false
var _key_held: bool = false
var _added_liters: float = 0.0
var _tick_sound_t: float = 0.0
var _start_fuel: float = 0.0
var _max_fuel: float = 50.0
var _unit_price: float = 15.4
var _start_money: int = 0

var _fuel_bar: ProgressBar
var _fuel_lbl: Label
var _session_lbl: Label
var _cash_lbl: Label
var _pump_btn: Button
var _status_lbl: Label

func setup(v: Dictionary) -> FuelPumpWidget:
	_veh = v
	_start_fuel = float(v.get("fuel", 0.0))
	_max_fuel = maxf(1.0, float(v.get("maxFuel", 50.0)))
	_unit_price = Sim.fuel_unit_price()
	_start_money = int(GameState.s.get("money", 0))
	add_theme_constant_override("separation", 10)

	var top_card := UiKit.panel("card", [12, 10])
	add_child(top_card)
	var row := UiKit.row(14)
	top_card.add_child(row)
	var pic_box := UiKit.panel("inset", [6, 6])
	pic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic_box.add_child(UiKit.picture(PixelArt.vehicle_tex(v, true), Vector2(144, 68)))
	row.add_child(pic_box)

	var info := UiKit.col(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	info.add_child(UiKit.label(str(v.get("name", "Aracın")), UiKit.F_BIG, UiKit.INK))
	info.add_child(UiKit.body(Loc.f("Birim fiyat: %.1f TL / Litre • Pompayı basılı tutarak istediğin kadar doldurabilirsin.", [_unit_price])))

	var meter := UiKit.panel("inset_dark", [14, 12])
	add_child(meter)
	var mv := UiKit.col(8)
	meter.add_child(mv)
	var frow := UiKit.row(10)
	mv.add_child(frow)
	frow.add_child(UiKit.icon("fuel", 28))
	_fuel_lbl = UiKit.label("", UiKit.F_BIG, Color("#ffd98a"))
	_fuel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frow.add_child(_fuel_lbl)
	_cash_lbl = UiKit.label("", UiKit.F, UiKit.CREAM)
	frow.add_child(_cash_lbl)

	_fuel_bar = UiKit.bar("orange", 24)
	_fuel_bar.min_value = 0.0
	_fuel_bar.max_value = _max_fuel
	mv.add_child(_fuel_bar)

	var srow := UiKit.row(12)
	mv.add_child(srow)
	_session_lbl = UiKit.label("", UiKit.F, UiKit.CYAN)
	_session_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(_session_lbl)
	_status_lbl = UiKit.label("Basılı tut: doldur • Bırak: durdur ve öde", UiKit.F, UiKit.NIGHT_SOFT)
	srow.add_child(_status_lbl)

	var btns := UiKit.row(10)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(btns)

	_pump_btn = UiKit.button("YAKIT DOLDUR (Basılı Tut / E)", "green", Callable(), "fuel")
	_pump_btn.custom_minimum_size = Vector2(360, 56)
	_pump_btn.button_down.connect(func(): _btn_held = true; _sync_pump_state())
	_pump_btn.button_up.connect(func(): _btn_held = false; _sync_pump_state())
	_pump_btn.mouse_exited.connect(func():
		if _btn_held:
			_btn_held = false
			_sync_pump_state()
	)
	btns.add_child(_pump_btn)

	var done_btn := UiKit.button("Tamam", "cream", func():
		_commit_current_batch()
		closed.emit()
	)
	done_btn.custom_minimum_size = Vector2(120, 56)
	btns.add_child(done_btn)

	_refresh_labels()
	return self

func _exit_tree() -> void:
	_commit_current_batch()

func _sync_pump_state() -> void:
	var want: bool = _btn_held or _key_held
	if want and not _pumping:
		var cur_f: float = float(_veh.get("fuel", 0.0))
		if cur_f >= _max_fuel - 0.05:
			GameState.notify("Depo zaten dolu!", "info")
			_btn_held = false; _key_held = false
			return
		if _start_money < maxi(1, int(floor(_unit_price * 0.25))):
			GameState.notify("Yakıt almak için yeterli bakiyen yok!", "bad")
			_btn_held = false; _key_held = false
			return
		_pumping = true
		_status_lbl.text = Loc.t("Pompa çalışıyor...")
		RetroAudio.click()
	elif not want and _pumping:
		_pumping = false
		_commit_current_batch()
		_status_lbl.text = Loc.t("Pompa durdu. Devam etmek için tekrar basılı tutabilirsin.")
		_refresh_labels()

func _commit_current_batch() -> void:
	if _added_liters <= 0.01:
		_added_liters = 0.0
		return
	var cost: int = maxi(1, int(round(_added_liters * _unit_price)))
	var added := _added_liters
	_added_liters = 0.0
	Sim.commit_refuel(_veh, added, cost)
	_start_fuel = float(_veh.get("fuel", 0.0))
	_start_money = int(GameState.s.get("money", 0))
	_refresh_labels()

func _process(delta: float) -> void:
	if _veh.is_empty(): return
	var k_now: bool = Input.is_action_pressed("interact") or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E)
	if k_now != _key_held:
		_key_held = k_now
		_sync_pump_state()
	if not _pumping: return
	var cur_f: float = float(_veh.get("fuel", 0.0))
	var room: float = maxf(0.0, _max_fuel - cur_f)
	var max_affordable_l: float = maxf(0.0, (float(_start_money) / maxf(0.01, _unit_price)) - _added_liters)
	var step_l: float = minf(PUMP_RATE * delta, minf(room, max_affordable_l))
	if step_l <= 0.0005:
		_pumping = false
		_btn_held = false
		_key_held = false
		_commit_current_batch()
		if float(_veh.get("fuel", 0.0)) >= _max_fuel - 0.05:
			_status_lbl.text = Loc.t("Depo tamamen doldu!")
		else:
			_status_lbl.text = Loc.t("Bakiye sınırına ulaşıldı.")
		_refresh_labels()
		return
	_veh["fuel"] = minf(_max_fuel, cur_f + step_l)
	_added_liters += step_l
	_tick_sound_t += delta
	if _tick_sound_t >= 0.16:
		_tick_sound_t = 0.0
		RetroAudio.tone(320.0 + (float(_veh["fuel"]) / _max_fuel) * 240.0, 0.035, "triangle", 0.06)
	_refresh_labels()

func _refresh_labels() -> void:
	var cur_f: float = float(_veh.get("fuel", 0.0))
	var live_cost: int = int(round(_added_liters * _unit_price)) if _added_liters > 0.01 else 0
	var rem_cash: int = maxi(0, _start_money - live_cost)
	_fuel_bar.value = cur_f
	_fuel_lbl.text = Loc.f("Depo: %.1f / %.0f L (%%%d)", [cur_f, _max_fuel, int(round(cur_f / _max_fuel * 100.0))])
	_cash_lbl.text = Loc.f("Kalan Bakiye: %d TL", [rem_cash])
	_session_lbl.text = Loc.f("Bu dolum: +%.1f L  •  Tutar: %d TL", [_added_liters, live_cost])
	var full: bool = cur_f >= _max_fuel - 0.05
	_pump_btn.disabled = full and not _pumping
	if full:
		_pump_btn.text = Loc.t("Depo Dolu ✓")
