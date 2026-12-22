extends Node3D
## 主世界控制器（M3 战斗版）
## 负责玩家出生、电影化开场镜头、怪物刷新、战斗统计、营火存档点、死亡复活。

@onready var _terrain: TerrainGenerator = $Terrain
@onready var _player: PlayerController = $Player
@onready var _intro_camera: Camera3D = $IntroCamera
@onready var _grass_field: Node = $GrassField

var _intro_active: bool = true
var _intro_elapsed: float = 0.0
const INTRO_DURATION := 4.0
var _kill_counts: Dictionary = {}
var _spawners: Array = []
var _respawn_point: Vector3 = Vector3(0.0, 4.0, 12.0)
var _combat_music_timer: float = 0.0
var _autosave_timer: float = 0.0
var _combat_active: bool = false

func _ready() -> void:
	add_to_group("main_world")
	# 将玩家稳稳放置在起始石板小路上
	var spawn_x := 0.0
	var spawn_z := 12.0
	var spawn_y := _terrain.sample_height(spawn_x, spawn_z) + 0.6 if _terrain else 2.0
	_player.global_position = Vector3(spawn_x, spawn_y, spawn_z)
	_respawn_point = Vector3(spawn_x, spawn_y, spawn_z)

	# 启动电影化开场镜头：从天空俯瞰缓缓降落至玩家身后
	_player.input_enabled = false
	_intro_camera.current = true
	_intro_camera.global_position = Vector3(spawn_x + 4.0, spawn_y + 34.0, spawn_z + 28.0)
	_intro_camera.look_at(Vector3(10.0, spawn_y + 18.0, -180.0), Vector3.UP)

	EventBus.player_died.connect(_on_player_died)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.enemy_telegraph.connect(_on_enemy_telegraph)
	EventBus.landmark_discovered.connect(_on_landmark_discovered)
	# 延迟一帧让玩家加入分组并初始化世界
	_player.add_to_group("player")
	_deferred_start.call_deferred()

func _deferred_start() -> void:
	await get_tree().process_frame
	_setup_spawners()
	_load_or_new_game()

func _setup_spawners() -> void:
	# 群系刷怪配置器：按六大群系刷新怪物、精英与首领
	var biome_spawner := BiomeSpawner.new()
	biome_spawner.name = "BiomeSpawner"
	add_child(biome_spawner)
	var biomes := [
		{"id": "wheat_plain", "center": Vector3(0.0, 0.0, -20.0), "radius": 220.0},
		{"id": "flower_hills", "center": Vector3(-320.0, 0.0, -220.0), "radius": 200.0},
		{"id": "colossus_valley", "center": Vector3(360.0, 0.0, -320.0), "radius": 240.0},
		{"id": "cloud_highland", "center": Vector3(-520.0, 0.0, -620.0), "radius": 220.0},
		{"id": "coastal_harbor", "center": Vector3(640.0, 0.0, 420.0), "radius": 260.0},
		{"id": "ancient_ruins", "center": Vector3(-380.0, 0.0, 380.0), "radius": 200.0},
	]
	biome_spawner.setup(biomes)
	# 开局保证玩家附近有一只史莱姆
	var starter := EnemySpawner.new()
	starter.name = "Spawner_Starter"
	starter.position = Vector3(3.0, _terrain.sample_height(3.0, -8.0) if _terrain else 0.0, -8.0)
	starter.monster_types = ["slime"]
	starter.max_alive = 2
	starter.spawn_interval = 25.0
	starter.spawn_radius = 3.0
	add_child(starter)
	_spawners.append(starter)

func _load_or_new_game() -> void:
	if SaveManager.has_save():
		var data := SaveManager.load_game()
		if data.has("player_pos"):
			var arr: Array = data["player_pos"]
			if arr.size() >= 3:
				_player.global_position = Vector3(arr[0], arr[1], arr[2])
		if data.has("last_campfire"):
			var cf: Array = data["last_campfire"]
			if cf.size() >= 3:
				_respawn_point = Vector3(cf[0], cf[1], cf[2])
		SaveManager.apply_to_game(data)

func _process(delta: float) -> void:
	if _grass_field and _grass_field.has_method("update_player_position"):
		_grass_field.update_player_position(_player.global_position)
	_update_combat_state(delta)
	_update_region_and_exploration(delta)
	_autosave_timer += delta
	if _autosave_timer > 30.0:
		_autosave_timer = 0.0
		_save_game(false)
	if not _intro_active:
		return
	_intro_elapsed += delta
	var t := clampf(_intro_elapsed / INTRO_DURATION, 0.0, 1.0)
	var ease_t := 1.0 - pow(1.0 - t, 3.0)

	var p := _player.global_position
	var start_pos := Vector3(p.x + 4.0, p.y + 34.0, p.z + 28.0)
	var end_pos := Vector3(p.x, p.y + 3.2, p.z + 6.4)
	_intro_camera.global_position = start_pos.lerp(end_pos, ease_t)

	var look_start := Vector3(12.0, p.y + 18.0, -180.0)
	var look_end := Vector3(p.x, p.y + 1.8, p.z - 22.0)
	_intro_camera.look_at(look_start.lerp(look_end, ease_t), Vector3.UP)

	if t >= 1.0:
		_finish_intro()

func _finish_intro() -> void:
	_intro_active = false
	_intro_camera.current = false
	var cam_rig := _player.get_node_or_null("CameraRig")
	if cam_rig and cam_rig.has_method("get_camera"):
		var pcam: Camera3D = cam_rig.get_camera()
		if pcam:
			pcam.current = true
	_player.input_enabled = true
	EventBus.intro_cinematic_finished.emit()

func _update_combat_state(delta: float) -> void:
	_combat_music_timer -= delta
	var near_enemy := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if (enemy as Node3D).global_position.distance_to(_player.global_position) < 16.0:
			near_enemy = true
			break
	if near_enemy:
		_combat_music_timer = 6.0
	var should_combat := _combat_music_timer > 0.0
	if should_combat != _combat_active:
		_combat_active = should_combat
		if should_combat:
			AudioManager.set_music_state("combat")
		else:
			var weather := get_tree().get_first_node_in_group("weather_system")
			var night: bool = weather.is_night() if weather and weather.has_method("is_night") else false
			AudioManager.set_music_state("night" if night else "explore")

var _current_region: String = ""
var _region_timer: float = 0.0

func _update_region_and_exploration(delta: float) -> void:
	_region_timer -= delta
	if _region_timer > 0.0 or _terrain == null:
		return
	_region_timer = 1.0
	var pos := _player.global_position
	var biome := _terrain.get_biome_at(pos.x, pos.z)
	if biome != _current_region:
		_current_region = biome
		EventBus.region_entered.emit(biome, _region_display_name(biome))
		EventBus.notify.emit("进入区域：" + _region_display_name(biome))
	var map_ui := get_tree().root.find_child("MapUI", true, false)
	if map_ui and map_ui.has_method("get_exploration_percent"):
		AchievementManager.notify_exploration(map_ui.get_exploration_percent())

func _region_display_name(biome: String) -> String:
	match biome:
		"wheat_plain": return "金色麦田草原"
		"flower_hills": return "野花丘陵"
		"colossus_valley": return "巨像山谷"
		"cloud_highland": return "云海高地"
		"coastal_harbor": return "滨海港湾"
		"ancient_ruins": return "古城废墟"
	return "未知荒野"

func _on_player_died() -> void:
	AudioManager.set_music_state("explore")
	# 死亡后在最近营火复活，不惩罚过重（仅扣除少量金币）
	await get_tree().create_timer(1.6).timeout
	if InventoryManager.gold > 0:
		InventoryManager.spend_gold(int(InventoryManager.gold * 0.1))
	_player.revive(_respawn_point + Vector3.UP * 0.5)
	EventBus.notify.emit("在营火旁醒来")
	_save_game(false)

func _on_enemy_killed(_enemy: Node, info: Dictionary) -> void:
	var mid := str(info.get("monster_id", "unknown"))
	_kill_counts[mid] = int(_kill_counts.get(mid, 0)) + 1
	SaveManager.current_data["kill_counts"] = _kill_counts
	EventBus.set_meta("kill_counts", _kill_counts)

func _on_enemy_telegraph(_enemy: Node, _duration: float) -> void:
	pass

func _on_landmark_discovered(landmark_id: String, landmark_name: String) -> void:
	EventBus.notify.emit("发现地标：" + landmark_name)
	var discovered: Array = SaveManager.current_data.get("discovered_landmarks", [])
	if not discovered.has(landmark_id):
		discovered.append(landmark_id)
		SaveManager.current_data["discovered_landmarks"] = discovered

func set_respawn_point(pos: Vector3) -> void:
	_respawn_point = pos
	SaveManager.current_data["last_campfire"] = [pos.x, pos.y, pos.z]

func _save_game(manual: bool) -> void:
	var data := {
		"player_pos": [_player.global_position.x, _player.global_position.y, _player.global_position.z],
		"player_yaw": _player._visual_root.rotation.y,
		"hp": _player.hp,
		"max_hp": _player.max_hp,
		"level": _player.level,
		"exp": _player.exp,
		"exp_next": _player.exp_next,
		"bonus_hp": _player.bonus_hp,
		"bonus_stamina": _player.bonus_stamina,
		"bonus_attack": _player.bonus_attack,
		"bonus_defense": _player.bonus_defense,
		"kill_counts": _kill_counts,
		"inventory": InventoryManager.to_save_dict(),
	}
	var ok := SaveManager.save_game(data)
	if manual:
		EventBus.notify.emit("已手动存档" if ok else "存档失败")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F5:
			_save_game(true)
