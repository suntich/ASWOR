class_name SkeletonKnight
extends EnemyBase
## 骷髅骑士：古城废墟精英怪，持盾格挡正面攻击，需要弹反使其失衡破防。

var _shield: MeshInstance3D
var _sword_pivot: Node3D
var _body_root: Node3D
var _block_pose: bool = false
var _walk_phase: float = 0.0
var _stun_marker: float = 0.0

func _build_visual() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.86, 0.84, 0.76)
	bone.roughness = 0.8
	bone.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var armor := StandardMaterial3D.new()
	armor.albedo_color = Color(0.32, 0.34, 0.4)
	armor.metallic = 0.5
	armor.roughness = 0.45
	armor.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.75, 0.78, 0.84)
	steel.metallic = 0.6
	steel.roughness = 0.35

	# 躯干铠甲
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.62, 0.7, 0.36)
	torso.mesh = tm
	torso.material_override = armor
	torso.position.y = 1.3
	_body_root.add_child(torso)
	# 肋骨纹路
	for i in range(3):
		var rib := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.5, 0.06, 0.4)
		rib.mesh = rm
		rib.material_override = bone
		rib.position = Vector3(0.0, 1.1 + i * 0.14, 0.0)
		_body_root.add_child(rib)
	# 头骨
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.2
	hm.height = 0.4
	hm.radial_segments = 10
	hm.rings = 5
	head.mesh = hm
	head.material_override = bone
	head.position.y = 1.88
	_body_root.add_child(head)
	# 眼窝红光
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.045
		es.height = 0.09
		eye.mesh = es
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color(1.0, 0.25, 0.15)
		eye.material_override = em
		eye.position = Vector3(side * 0.08, 1.9, -0.17)
		_body_root.add_child(eye)
	# 头盔
	var helm := MeshInstance3D.new()
	var hem := CylinderMesh.new()
	hem.top_radius = 0.14
	hem.bottom_radius = 0.22
	hem.height = 0.22
	hem.radial_segments = 8
	helm.mesh = hem
	helm.material_override = armor
	helm.position.y = 2.05
	_body_root.add_child(helm)
	# 腿
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.18, 0.9, 0.2)
		leg.mesh = lm
		leg.material_override = armor
		leg.position = Vector3(side * 0.2, 0.45, 0.0)
		_body_root.add_child(leg)
	# 持盾左臂
	var arm_l := MeshInstance3D.new()
	var alm := BoxMesh.new()
	alm.size = Vector3(0.16, 0.7, 0.18)
	arm_l.mesh = alm
	arm_l.material_override = armor
	arm_l.position = Vector3(-0.48, 1.28, -0.05)
	_body_root.add_child(arm_l)
	_shield = MeshInstance3D.new()
	var shm := CylinderMesh.new()
	shm.top_radius = 0.48
	shm.bottom_radius = 0.48
	shm.height = 0.08
	shm.radial_segments = 12
	_shield.mesh = shm
	_shield.material_override = steel
	_shield.rotation.x = PI * 0.5
	_shield.position = Vector3(-0.52, 1.25, -0.42)
	_body_root.add_child(_shield)
	# 持剑右臂
	_sword_pivot = Node3D.new()
	_sword_pivot.position = Vector3(0.48, 1.55, -0.1)
	_body_root.add_child(_sword_pivot)
	var arm_r := MeshInstance3D.new()
	var arm_m := BoxMesh.new()
	arm_m.size = Vector3(0.16, 0.7, 0.18)
	arm_r.mesh = arm_m
	arm_r.material_override = armor
	arm_r.position.y = -0.28
	_sword_pivot.add_child(arm_r)
	var sword := MeshInstance3D.new()
	var sw := BoxMesh.new()
	sw.size = Vector3(0.09, 1.25, 0.04)
	sword.mesh = sw
	sword.material_override = steel
	sword.position = Vector3(0.0, -0.75, -0.35)
	sword.rotation.x = deg_to_rad(65.0)
	_sword_pivot.add_child(sword)

func _custom_process(delta: float) -> void:
	_walk_phase += delta * Vector2(velocity.x, velocity.z).length() * 2.0
	if _body_root:
		_body_root.position.y = absf(sin(_walk_phase)) * 0.05
	# 格挡姿态：盾牌抬高
	if _shield:
		var target_y := 1.25
		var target_z := -0.42
		if state == AIState.TELEGRAPH or state == AIState.RECOVER or _block_pose:
			target_z = -0.62
			target_y = 1.4
		_shield.position = _shield.position.lerp(Vector3(-0.52, target_y, target_z), 10.0 * delta)
	# 蓄力抬剑
	if _sword_pivot and state == AIState.TELEGRAPH:
		_sword_pivot.rotation.x = lerp_angle(_sword_pivot.rotation.x, deg_to_rad(-70.0), 8.0 * delta)
	elif _sword_pivot and state == AIState.RECOVER:
		_sword_pivot.rotation.x = lerp_angle(_sword_pivot.rotation.x, deg_to_rad(40.0), 12.0 * delta)
	elif _sword_pivot:
		_sword_pivot.rotation.x = lerp_angle(_sword_pivot.rotation.x, 0.0, 6.0 * delta)

func _blocks_from_front(attacker_pos: Vector3) -> bool:
	# 失衡期间不格挡
	if state == AIState.STUNNED:
		return false
	if attacker_pos == Vector3.ZERO:
		return false
	var forward := -global_transform.basis.z
	var to_attacker := attacker_pos - global_position
	to_attacker.y = 0.0
	if to_attacker.length() < 0.05:
		return false
	return forward.dot(to_attacker.normalized()) > 0.15

func _on_damaged(amount: float, is_crit: bool, _attacker_pos: Vector3, _attacker: Node) -> void:
	# 失衡时受到 1.6 倍伤害
	if state == AIState.STUNNED:
		hp -= amount * 0.6
		CombatUtils.spawn_damage_number(get_tree().current_scene, global_position + Vector3.UP * 1.8, amount * 0.6, is_crit, Color(1.0, 0.7, 0.3))

func _process_chase(delta: float) -> void:
	# 举盾接近：正面格挡（通过 _blocks_from_front 生效），移动稍慢
	var prev_speed := move_speed
	move_speed = prev_speed * 0.85
	super._process_chase(delta)
	move_speed = prev_speed

func _perform_attack() -> void:
	if player == null or not is_instance_valid(player):
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	if dist <= attack_range + 1.4:
		# 挥剑扇形
		var forward := -global_transform.basis.z
		if to_player.length() > 0.05 and forward.dot(to_player.normalized()) > -0.1:
			if player.has_method("take_damage"):
				player.take_damage(damage, global_position, false, true)

func on_parried() -> void:
	super.on_parried()
	_block_pose = false
