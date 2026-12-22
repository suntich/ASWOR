class_name Wolf
extends EnemyBase
## 草原野狼：群体围攻、绕后、血量低速度快。

var _legs: Array[Node3D] = []
var _body_root: Node3D
var _run_phase: float = 0.0
var _orbit_dir: float = 1.0
var _orbit_timer: float = 0.0

func _build_visual() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.48, 0.44, 0.4)
	mat.roughness = 0.85
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.28, 0.25, 0.23)
	dark.roughness = 0.85
	dark.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.32
	bm.height = 1.35
	body.mesh = bm
	body.material_override = mat
	body.rotation.x = PI * 0.5
	body.position = Vector3(0.0, 0.72, 0.0)
	_body_root.add_child(body)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.34, 0.32, 0.42)
	head.mesh = hm
	head.material_override = mat
	head.position = Vector3(0.0, 0.92, -0.72)
	_body_root.add_child(head)
	var snout := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.18, 0.16, 0.24)
	snout.mesh = sm
	snout.material_override = dark
	snout.position = Vector3(0.0, 0.86, -0.98)
	_body_root.add_child(snout)
	# 耳朵
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := PrismMesh.new()
		em.size = Vector3(0.12, 0.2, 0.1)
		ear.mesh = em
		ear.material_override = dark
		ear.position = Vector3(side * 0.12, 1.12, -0.68)
		_body_root.add_child(ear)
	# 尾巴
	var tail := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.05
	tm.bottom_radius = 0.12
	tm.height = 0.55
	tail.mesh = tm
	tail.material_override = dark
	tail.position = Vector3(0.0, 0.85, 0.78)
	tail.rotation.x = deg_to_rad(-55.0)
	_body_root.add_child(tail)
	# 四条腿
	for i in range(4):
		var leg := Node3D.new()
		var sx := -0.22 if i % 2 == 0 else 0.22
		var sz := -0.45 if i < 2 else 0.45
		leg.position = Vector3(sx, 0.55, sz)
		_body_root.add_child(leg)
		var leg_mesh := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.12, 0.55, 0.14)
		leg_mesh.mesh = lm
		leg_mesh.material_override = mat
		leg_mesh.position.y = -0.28
		leg.add_child(leg_mesh)
		_legs.append(leg)
	# 眼睛
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.045
		es.height = 0.09
		eye.mesh = es
		var emat := StandardMaterial3D.new()
		emat.albedo_color = Color(1.0, 0.78, 0.2)
		emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye.material_override = emat
		eye.position = Vector3(side * 0.11, 0.98, -0.92)
		_body_root.add_child(eye)

func _custom_process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	_run_phase += delta * (2.0 + speed * 2.2)
	for i in range(_legs.size()):
		var leg := _legs[i]
		var sign_val := 1.0 if i % 2 == 0 else -1.0
		leg.rotation.x = sin(_run_phase + (0.0 if i < 2 else PI)) * 0.55 * sign_val * clampf(speed / 4.0, 0.2, 1.0)
	if _body_root and state == AIState.CHASE:
		_orbit_timer -= delta
		if _orbit_timer <= 0.0:
			_orbit_timer = randf_range(2.0, 4.0)
			_orbit_dir = -_orbit_dir

func _process_chase(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		_enter_patrol()
		return
	var to_player := player.global_position - global_position
	var flat := to_player
	flat.y = 0.0
	var dist := flat.length()
	if dist > detect_range * 2.2:
		_set_state(AIState.RETURN)
		return
	if dist <= attack_range and attack_timer <= 0.0:
		_start_telegraph()
		return
	var dir := flat.normalized() if dist > 0.05 else Vector3.ZERO
	# 绕后：接近时横向偏移
	if dist < 7.0 and dist > attack_range + 0.5:
		var side := Vector3(-dir.z, 0.0, dir.x) * _orbit_dir
		dir = (dir + side * 0.85).normalized()
	elif dist >= 7.0:
		# 狼群分摊不同方位，形成包围
		var pack_offset := Vector3(cos(_pack_angle), 0.0, sin(_pack_angle)) * 2.5
		var target := player.global_position + pack_offset
		var to_target := target - global_position
		to_target.y = 0.0
		if to_target.length() > 0.5:
			dir = to_target.normalized()
	velocity.x = move_toward(velocity.x, dir.x * move_speed, 22.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * move_speed, 22.0 * delta)
	_face_direction(dir)
	_apply_gravity(delta)
	move_and_slide()

func _perform_attack() -> void:
	if player != null and is_instance_valid(player):
		var dist := global_position.distance_to(player.global_position)
		if dist <= attack_range + 1.0 and player.has_method("take_damage"):
			player.take_damage(damage, global_position, false, true)
			# 扑咬小前冲
			var dir := (player.global_position - global_position)
			dir.y = 0.0
			if dir.length() > 0.1:
				velocity += dir.normalized() * 6.0
