class_name EnemySpawner
extends Node3D
## 区域动态刷怪器：按群系刷新对应怪物，离玩家过远自动回收，控制场上数量保证性能。
## 同时管理史莱姆分裂、怪物死亡事件、掉落物与金币/经验的发放。

@export var spawn_points: Array[Vector3] = []
@export var monster_types: Array[String] = ["slime"]
@export var max_alive: int = 6
@export var spawn_interval: float = 8.0
@export var spawn_radius: float = 8.0
@export var level_scaling: float = 1.0
@export var min_player_distance: float = 14.0
@export var max_player_distance: float = 42.0
@export var initial_spawn: bool = true
@export var spawn_group_size: int = 1
@export var has_boss: bool = false

var _timer: float = 0.0
var _spawned: Array = []
var _player: Node3D = null
var _initialized: bool = false

func _ready() -> void:
	add_to_group("spawners")
	_timer = randf_range(0.0, spawn_interval)

func _process(delta: float) -> void:
	if not _initialized:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
		_initialized = true
		if initial_spawn:
			_spawn_initial()
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = spawn_interval
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	# 清理已失效引用
	_spawned = _spawned.filter(func(e): return is_instance_valid(e))
	if _spawned.size() >= max_alive:
		return
	var pdist := _player.global_position.distance_to(global_position)
	if pdist > max_player_distance:
		return
	var count := 1
	if spawn_group_size > 1:
		count = mini(spawn_group_size, max_alive - _spawned.size())
	for i in range(count):
		spawn_one()

func _spawn_initial() -> void:
	if spawn_points.is_empty():
		for i in range(mini(max_alive, 3)):
			spawn_one()
	else:
		for i in range(mini(max_alive, spawn_points.size())):
			var pos := spawn_points[i]
			if _player != null and _player.global_position.distance_to(pos) < 16.0:
				continue
			spawn_one_at(pos)

func spawn_one() -> void:
	if spawn_points.is_empty():
		var angle := randf() * TAU
		var r := randf_range(0.0, spawn_radius)
		var pos := global_position + Vector3(cos(angle) * r, 0.0, sin(angle) * r)
		spawn_one_at(pos)
	else:
		var pos := spawn_points[randi() % spawn_points.size()]
		pos += Vector3(randf_range(-3, 3), 0.0, randf_range(-3, 3))
		spawn_one_at(pos)

func spawn_one_at(pos: Vector3, type_override: String = "") -> Node3D:
	var type_id := type_override if type_override != "" else monster_types[randi() % monster_types.size()]
	if not GameData.monsters.has(type_id):
		return null
	var enemy: EnemyBase = _create_enemy(type_id)
	if enemy == null:
		return null
	enemy.monster_id = type_id
	enemy.level_scaling = level_scaling
	enemy.spawn_point = pos
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = pos + Vector3.UP * 1.0
	_spawned.append(enemy)
	return enemy

func _create_enemy(type_id: String) -> EnemyBase:
	var behavior := str(GameData.monsters[type_id].get("behavior", "slime"))
	match behavior:
		"slime":
			return Slime.new()
		"wolf":
			return Wolf.new()
		"golem":
			return StoneGolem.new()
		"vine_flower":
			return VineFlower.new()
		"wind_sprite":
			return WindSprite.new()
		"skeleton":
			return SkeletonKnight.new()
		"turtle":
			return GiantTurtle.new()
		"boss":
			return ColossusGuardian.new()
	return Slime.new()
