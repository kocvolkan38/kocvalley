extends Node
## 1:1 Scene transitions across all 25 KocValley scenes.

signal scene_loaded(scene_id: String, spawn_pos: Vector2)

var is_transitioning: bool = false

func go_to(target_scene: String, spawn_pos: Vector2, keep_vehicle: bool = false) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	var scene_def: Dictionary = Catalog.get_scene(target_scene)
	var active_uid: String = str(GameState.s.get("drivingVehicleUid", ""))
	if active_uid != "":
		var v: Dictionary = GameState.get_active_vehicle()
		if not keep_vehicle or not bool(scene_def.get("isExterior", false)):
			if not v.is_empty():
				v["parkedScene"] = GameState.s["currentScene"]
			GameState.s["drivingVehicleUid"] = ""
		else:
			if not v.is_empty():
				v["parkedScene"] = target_scene

	GameState.s["currentScene"] = target_scene
	GameState.s["playerX"] = spawn_pos.x
	GameState.s["playerY"] = spawn_pos.y
	scene_loaded.emit(target_scene, spawn_pos)
	GameState.state_changed.emit()
	is_transitioning = false

func fast_travel(district_id: String) -> void:
	var sc: Dictionary = Catalog.get_scene(district_id)
	var park: Dictionary = sc.get("parkSpot", {"x": 16, "y": 16})
	var spawn := Vector2(float(park["x"]) * 32.0, float(park["y"]) * 32.0)
	go_to(district_id, spawn, str(GameState.s.get("drivingVehicleUid", "")) != "")
	GameState.notify("%s bölgesine gidildi." % Catalog.get_district_name(district_id), "info")
