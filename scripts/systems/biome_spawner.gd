class_name BiomeSpawner
extends Node
## 群系怪物刷怪配置器：根据世界群系分布刷新对应怪物，并放置区域首领、精英、中立怪。

var _spawners: Array[EnemySpawner] = []
var _biomes: Array = []
var _initialized: bool = false

func setup(biomes: Array) -> void:
	_biomes = biomes
	_initialized = true
	_create_spawners()

func _create_spawners() -> void:
	if _biomes.is_empty():
		return
	# 每个群系配置一个刷怪器
	var configs := {
		"wheat_plain": {"types": ["slime", "slime", "fire_slime"], "max_alive": 5, "interval": 8.0, "group": 1},
		"flower_hills": {"types": ["poison_slime", "ice_slime", "vine_flower", "wolf"], "max_alive": 5, "interval": 9.0, "group": 1},
		"colossus_valley": {"types": ["stone_golem", "wolf", "fire_slime", "wind_sprite"], "max_alive": 5, "interval": 10.0, "group": 1},
		"cloud_highland": {"types": ["wind_sprite", "wind_sprite", "ice_slime"], "max_alive": 4, "interval": 10.0, "group": 1},
		"coastal_harbor": {"types": ["giant_turtle", "slime"], "max_alive": 3, "interval": 14.0, "group": 1},
		"ancient_ruins": {"types": ["skeleton_knight", "poison_slime", "wind_sprite"], "max_alive": 5, "interval": 11.0, "group": 1},
	}
	for b in _biomes:
		var bid := str(b.get("id", ""))
		var cfg: Dictionary = configs.get(bid, {"types": ["slime"], "max_alive": 4, "interval": 10.0, "group": 1})
		var center: Vector3 = b.get("center", Vector3.ZERO)
		var radius: float = float(b.get("radius", 120.0))
		# 每个群系放 2 个刷怪器分散在区域两侧
		for k in range(2):
			var sp := EnemySpawner.new()
			sp.name = "BiomeSpawner_%s_%d" % [bid, k]
			var angle := float(k) * PI + 0.7
			var pos := center + Vector3(cos(angle) * radius * 0.45, 0.0, sin(angle) * radius * 0.45)
			var terrain := get_tree().get_first_node_in_group("terrain")
			if terrain and terrain.has_method("sample_height"):
				pos.y = terrain.sample_height(pos.x, pos.z)
			sp.position = pos
			var typed_types: Array[String] = []
			for t in cfg["types"]:
				typed_types.append(str(t))
			sp.monster_types = typed_types
			sp.max_alive = int(cfg["max_alive"])
			sp.spawn_interval = float(cfg["interval"])
			sp.spawn_radius = minf(radius * 0.35, 45.0)
			sp.max_player_distance = 70.0
			get_tree().current_scene.add_child(sp)
			_spawners.append(sp)
		# 群系精英/首领
		if bid == "colossus_valley":
			_spawn_boss(center + Vector3(0.0, 0.0, 25.0))
		if bid == "wheat_plain":
			_spawn_special(center + Vector3(-45.0, 0.0, 35.0), "giant_slime")
		if bid == "ancient_ruins":
			_spawn_special(center + Vector3(20.0, 0.0, -15.0), "skeleton_knight")
		if bid == "coastal_harbor":
			_spawn_special(center + Vector3(15.0, 0.0, 10.0), "giant_turtle")

func _spawn_boss(pos: Vector3) -> void:
	var terrain := get_tree().get_first_node_in_group("terrain")
	if terrain and terrain.has_method("sample_height"):
		pos.y = terrain.sample_height(pos.x, pos.z)
	var boss := ColossusGuardian.new()
	boss.monster_id = "colossus_guardian"
	boss.spawn_point = pos
	boss.level_scaling = 1.0
	get_tree().current_scene.add_child(boss)
	boss.global_position = pos + Vector3.UP * 1.0

func _spawn_special(pos: Vector3, type_id: String) -> void:
	var terrain := get_tree().get_first_node_in_group("terrain")
	if terrain and terrain.has_method("sample_height"):
		pos.y = terrain.sample_height(pos.x, pos.z)
	var sp := EnemySpawner.new()
	sp.name = "Special_" + type_id
	sp.position = pos
	sp.monster_types = [type_id]
	sp.max_alive = 1
	sp.spawn_interval = 60.0
	sp.spawn_radius = 2.0
	sp.min_player_distance = 10.0
	sp.max_player_distance = 150.0
	get_tree().current_scene.add_child(sp)
	sp.spawn_one_at(pos + Vector3.UP * 0.5, type_id)
