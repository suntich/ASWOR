extends Node
## 掉落与奖励管理器（Autoload）：监听怪物死亡事件，发放经验、金币与掉落物；生成可拾取掉落物。

var _loot_root: Node3D
var _pending_pickups: Array = []

func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.loot_dropped.connect(_on_loot_dropped)

func _on_enemy_killed(enemy: Node, info: Dictionary) -> void:
	# 更新怪物图鉴与击杀统计
	var mid := str(info.get("monster_id", ""))
	if mid != "":
		var bestiary: Dictionary = SaveManager.current_data.get("bestiary", {})
		bestiary[mid] = true
		SaveManager.current_data["bestiary"] = bestiary
		var ach := get_node_or_null("/root/AchievementManager")
		if ach and ach.has_method("notify_kill"):
			ach.notify_kill(mid)
	var player := get_tree().get_first_node_in_group("player")
	if player != null and is_instance_valid(player):
		if player.has_method("add_exp"):
			player.add_exp(int(info.get("exp", 0)))
	var gold := int(info.get("gold", 0))
	if gold > 0:
		var inv := get_node_or_null("/root/InventoryManager")
		if inv and inv.has_method("add_gold"):
			inv.add_gold(gold)
	var pos: Vector3 = info.get("position", Vector3.ZERO)
	var drops: Array = info.get("drops", [])
	for d in drops:
		if typeof(d) != TYPE_DICTIONARY:
			continue
		var chance := float(d.get("chance", 1.0))
		if randf() > chance:
			continue
		var count := randi_range(int(d.get("min", 1)), int(d.get("max", 1)))
		if count > 0:
			EventBus.loot_dropped.emit(str(d.get("item", "")), count, pos)
	# 装备小概率掉落
	if randf() < 0.08:
		var gear: String = ["leather_armor", "iron_armor", "traveler_ring", "wind_charm"][randi() % 4]
		EventBus.loot_dropped.emit(gear, 1, pos)

func _on_loot_dropped(item_id: String, count: int, position: Vector3) -> void:
	# 掉落物在玩家附近直接入包（简化且适配手机），远处生成发光拾取物
	var player := get_tree().get_first_node_in_group("player")
	if player != null and is_instance_valid(player) and player.global_position.distance_to(position) < 8.0:
		_grant_item(item_id, count)
		return
	_spawn_pickup(item_id, count, position)

func _grant_item(item_id: String, count: int) -> void:
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("add_item"):
		inv.add_item(item_id, count)

func _spawn_pickup(item_id: String, count: int, position: Vector3) -> void:
	var root := get_tree().current_scene
	if root == null:
		_grant_item(item_id, count)
		return
	var pickup := Area3D.new()
	pickup.name = "Pickup_" + item_id
	pickup.position = position + Vector3(randf_range(-1, 1), 0.8, randf_range(-1, 1))
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.4
	shape.shape = sphere
	pickup.add_child(shape)
	pickup.collision_layer = 0
	pickup.collision_mask = 2
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	mesh.radial_segments = 8
	mesh.rings = 4
	visual.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.86, 0.35)
	visual.material_override = mat
	pickup.add_child(visual)
	pickup.set_meta("item_id", item_id)
	pickup.set_meta("count", count)
	pickup.set_meta("collected", false)
	pickup.body_entered.connect(func(body):
		if pickup.get_meta("collected"):
			return
		if body.is_in_group("player"):
			pickup.set_meta("collected", true)
			_grant_item(item_id, count)
			pickup.queue_free()
	)
	root.add_child(pickup)
	# 发光旋转
	var tween := pickup.create_tween()
	tween.set_loops()
	tween.tween_property(visual, "rotation:y", TAU, 1.5).from(0.0)
	var bob := pickup.create_tween()
	bob.set_loops()
	bob.tween_property(visual, "position:y", 0.25, 0.8).set_trans(Tween.TRANS_SINE)
	bob.tween_property(visual, "position:y", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
