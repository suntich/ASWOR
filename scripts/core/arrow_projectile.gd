class_name ArrowProjectile
extends Node3D
## 玩家射出的箭矢：带重力抛物线，命中敌人造成伤害。

var velocity: Vector3 = Vector3.ZERO
var damage: float = 16.0
var crit_chance: float = 0.1
var shooter: Node = null
var life: float = 3.0
var max_range: float = 48.0
var _start_pos: Vector3 = Vector3.ZERO
var _hit_enemies: Array = []

func setup(origin: Vector3, dir: Vector3, dmg: float, crit: float, owner_node: Node, range_val: float) -> void:
	global_position = origin
	_start_pos = origin
	velocity = dir.normalized() * 34.0
	damage = dmg
	crit_chance = crit
	shooter = owner_node
	max_range = range_val

func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.06, 0.06, 0.9)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.62, 0.4)
	mesh.material_override = mat
	add_child(mesh)

func _physics_process(delta: float) -> void:
	life -= delta
	velocity.y -= 6.0 * delta
	var prev := global_position
	global_position += velocity * delta
	if velocity.length() > 0.1:
		look_at(global_position + velocity.normalized(), Vector3.UP)
	if life <= 0.0 or global_position.distance_to(_start_pos) > max_range:
		queue_free()
		return
	# 与敌人碰撞检测
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or _hit_enemies.has(enemy) or not enemy.has_method("take_damage"):
			continue
		var epos: Vector3 = (enemy as Node3D).global_position
		var radius: float = float(enemy.get("hit_radius")) if enemy.get("hit_radius") != null else 1.0
		if epos.distance_to(global_position) <= radius + 0.5:
			var is_crit := CombatUtils.roll_crit(crit_chance)
			var dmg := CombatUtils.compute_damage(damage, 0.0, float(enemy.get("defense")), 1.8, is_crit, 1.0)
			enemy.take_damage(dmg, is_crit, global_position, shooter)
			EventBus.damage_dealt.emit(enemy, dmg, is_crit)
			EventBus.camera_shake_requested.emit(0.15)
			TimeFx.hit_stop(0.03)
			CombatUtils.spawn_hit_spark(get_tree().current_scene, global_position, Color(1.0, 0.95, 0.7))
			_hit_enemies.append(enemy)
			AudioManager.play_sfx("arrow_hit", global_position)
			queue_free()
			return
	# 地形/建筑碰撞：向下射线简易检测
	var space := get_world_3d().direct_space_state
	if space:
		var query := PhysicsRayQueryParameters3D.create(prev, global_position)
		query.exclude = [shooter.get_rid()] if shooter is CollisionObject3D else []
		var res := space.intersect_ray(query)
		if not res.is_empty():
			CombatUtils.spawn_hit_spark(get_tree().current_scene, res["position"], Color(0.9, 0.85, 0.7))
			queue_free()
