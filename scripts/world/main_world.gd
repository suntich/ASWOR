extends Node3D
## 主世界控制器（M1 版本）
## 负责将玩家放置在起始石板小路地面上，并播放首次进入的电影化开场镜头。

@onready var _terrain: TerrainGenerator = $Terrain
@onready var _player: PlayerController = $Player
@onready var _intro_camera: Camera3D = $IntroCamera
@onready var _grass_field: Node = $GrassField

var _intro_active: bool = true
var _intro_elapsed: float = 0.0
const INTRO_DURATION := 4.0

func _ready() -> void:
	# 将玩家稳稳放置在起始石板小路上
	var spawn_x := 0.0
	var spawn_z := 12.0
	var spawn_y := _terrain.sample_height(spawn_x, spawn_z) + 0.6 if _terrain else 2.0
	_player.global_position = Vector3(spawn_x, spawn_y, spawn_z)

	# 启动电影化开场镜头：从天空俯瞰缓缓降落至玩家身后
	_player.input_enabled = false
	_intro_camera.current = true
	_intro_camera.global_position = Vector3(spawn_x + 4.0, spawn_y + 34.0, spawn_z + 28.0)
	_intro_camera.look_at(Vector3(10.0, spawn_y + 18.0, -180.0), Vector3.UP)

func _process(delta: float) -> void:
	if _grass_field and _grass_field.has_method("update_player_position"):
		_grass_field.update_player_position(_player.global_position)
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
