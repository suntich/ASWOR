class_name StoneGolem
extends EnemyBase
## 石像魔像：由遗迹岩石构成，行动缓慢，攻击范围大；背部发光核心是弱点（从背后攻击造成额外伤害）。

var _core_mat: StandardMaterial3D
var _core_mesh: MeshInstance3D
var _arm_l: Node3D
var _arm_r: Node3D
var _walk_phase: float = 0.0
var _body_root: Node3D
var _slam_warning: MeshInstance3D

func _build_visual() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color(0.58, 0.56, 0.52)
	rock.roughness = 0.95
	rock.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var moss := StandardMaterial3D.new()
	moss.albedo_color = Color(0.32, 0.48, 0.26)
	moss.roughness = 0.9
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.25, 1.3, 0.9)
	torso.mesh = tm
	torso.material_override = rock
	torso.position.y = 1.55
	_body_root.add_child(torso)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.55, 0.5, 0.55)
	head.mesh = hm
	head.material_override = rock
	head.position.y = 2.45
	_body_root.add_child(head)
	# 头部苔藓
	var moss_top := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 0.34
	mm.height = 0.25
	mm.radial_segments = 8
	mm.rings = 4
	moss_top.mesh = mm
	moss_top.material_override = moss
	moss_top.position.y = 2.72
	_body_root.add_child(moss_top)
	# 眼睛发光
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.07
		es.height = 0.14
		eye.mesh = es
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color(0.45, 0.95, 1.0)
		eye.material_override = em
		eye.position = Vector3(side * 0.15, 2.48, -0.29)
		_body_root.add_child(eye)
	# 背部发光核心（弱点）
	_core_mesh = MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.26
	cm.height = 0.52
	cm.radial_segments = 12
	cm.rings = 6
	_core_mesh.mesh = cm
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color(0.35, 0.9, 1.0)
	_core_mesh.material_override = _core_mat
	_core_mesh.position = Vector3(0.0, 1.7, 0.5)
	_body_root.add_child(_core_mesh)
	# 手臂
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.85, 2.05, 0.0)
		_body_root.add_child(arm)
		var upper := MeshInstance3D.new()
		var um := BoxMesh.new()
		um.size = Vector3(0.42, 1.15, 0.46)
		upper.mesh = um
		upper.material_override = rock
		upper.position.y = -0.55
		arm.add_child(upper)
		var fist := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.62, 0.55, 0.62)
		fist.mesh = fm
		fist.material_override = rock
		fist.position.y = -1.28
		arm.add_child(fist)
		if side < 0.0:
			_arm_l = arm
		else:
			_arm_r = arm
	# 腿
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.46, 0.95, 0.5)
		leg.mesh = lm
		leg.material_override = rock
		leg.position = Vector3(side * 0.35, 0.47, 0.0)
		_body_root.add_child(leg)

func _custom_process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	_walk_phase += delta * speed * 1.8
	if _arm_l and _arm_r:
		_arm_l.rotation.x = sin(_walk_phase) * 0.3
		_arm_r.rotation.x = -sin(_walk_phase) * 0.3
	if _core_mat:
		var pulse := 0.6 + sin(Time.get_ticks_msec() * 0.006) * 0.25
		_core_mat.albedo_color = Color(0.35 * pulse + 0.2, 0.9 * pulse, 1.0 * pulse)
	if _body_root and state == AIState.TELEGRAPH:
		# 抬臂蓄力
		if _arm_r:
			_arm_r.rotation.x = -deg_to_rad(120.0) * clampf(state_timer / telegraph_time, 0.0, 1.0)

func _on_damaged(amount: float, is_crit: bool, attacker_pos: Vector3, _attacker: Node) -> void:
	# 弱点：背部核心。若攻击者位于魔像背后（与朝向点积 < -0.3），伤害提升
	if attacker_pos != Vector3.ZERO:
		var forward := -global_transform.basis.z
		var to_attacker := attacker_pos - global_position
		to_attacker.y = 0.0
		if to_attacker.length() > 0.05 and forward.dot(to_attacker.normalized()) < -0.25:
			var bonus := amount * 1.6
			hp -= bonus
			CombatUtils.spawn_damage_number(get_tree().current_scene, global_position + Vector3.UP * 2.0, bonus, true, Color(0.5, 0.95, 1.0))
			EventBus.notify.emit("击中核心！")
			if _core_mat:
				_core_mat.albedo_color = Color(1.0, 1.0, 1.0)

func _perform_attack() -> void:
	# 大范围砸地
	var forward := -global_transform.basis.z
	var center := global_position + forward * 1.8
	var radius := 3.4
	if player != null and is_instance_valid(player):
		if player.global_position.distance_to(center) <= radius + 0.8:
			if player.has_method("take_damage"):
				player.take_damage(damage, global_position, false, true)
	EventBus.camera_shake_requested.emit(0.5)
	AudioManager.play_sfx("slam", global_position)
	_spawn_slam_ring(center, radius)

func _spawn_slam_ring(center: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.25
	torus.outer_radius = radius
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.5, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = Vector3(center.x, global_position.y + 0.2, center.z)
	get_tree().current_scene.add_child(ring)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.3, 0.2, 1.3), 0.35)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tween.chain().tween_callback(ring.queue_free)

func _process_telegraph(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_apply_gravity(delta)
	move_and_slide()
	if state_timer >= telegraph_time:
		if _arm_r:
			_arm_r.rotation.x = 0.0
		_perform_attack()
		attack_timer = attack_cooldown
		_set_state(AIState.RECOVER)
