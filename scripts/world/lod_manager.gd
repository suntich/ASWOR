class_name LodManager
extends Node
## 性能优化管理器（M8）：
## - 按玩家距离动态隐藏远处的小物件/粒子，控制同屏实例数量
## - 根据画质档位调整草地/花朵/粒子可见范围与阴影距离
## - 对象池：复用敌人/掉落物节点由各系统管理，这里负责全局性能预算。

@export var default_cull_distance: float = 140.0
var _player: Node3D
var _timer: float = 0.0
var _cullables: Array[Node3D] = []
var _quality_cull: Dictionary = {0: 70.0, 1: 110.0, 2: 150.0, 3: 200.0}

func _ready() -> void:
	add_to_group("lod_manager")
	call_deferred("_collect_cullables")

func _collect_cullables() -> void:
	# 收集环境动物、可采集物等非关键节点，按距离隐藏
	for group in ["ambient_animals", "collectibles_lod"]:
		for n in get_tree().get_nodes_in_group(group):
			if n is Node3D:
				_cullables.append(n)
	# 标记草地/花/粒子节点
	var main := get_tree().current_scene
	if main:
		var grass := main.get_node_or_null("GrassField")
		if grass:
			_cullables.append(grass)
		var flowers := main.get_node_or_null("FlowerField")
		if flowers:
			_cullables.append(flowers)

func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	var cull_dist: float = float(_quality_cull.get(int(SettingsManager.quality_level), default_cull_distance))
	if SettingsManager.power_save_mode:
		cull_dist *= 0.7
	for n in _cullables:
		if not is_instance_valid(n):
			continue
		var d := n.global_position.distance_to(_player.global_position)
		var vis := d <= cull_dist
		if n.visible != vis:
			n.visible = vis
