class_name VineFlower
extends EnemyBase
## 藤蔓花妖：固定在地面，近身喷射孢子（中毒），被点燃后快速死亡（火焰弱点）。

var _head: Node3D
var _petals: Array[Node3D] = []
var _fire_timer: float = 0.0
var _burning: bool = false
var _sway: float = 0.0

func _load_data() -> void:
	super._load_data()
	move_speed = 0.0

func _build_visual() -> void:
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.24, 0.5, 0.22)
	stem_mat.roughness = 0.9
	stem_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var petal_mat := StandardMaterial3D.new()
	petal_mat.albedo_color = Color(0.88, 0.28, 0.42)
	petal_mat.roughness = 0.7
	petal_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = Color(1.0, 0.88, 0.4)

	# 藤蔓茎
	for i in range(3):
		var stem := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.07
		sm.bottom_radius = 0.14
		sm.height = 1.5
		sm.radial_segments = 6
		stem.mesh = sm
		stem.material_override = stem_mat
		var angle := (float(i) / 3.0) * TAU
		stem.position = Vector3(cos(angle) * 0.25, 0.75, sin(angle) * 0.25)
		stem.rotation.z = deg_to_rad(10.0) * cos(angle)
		stem.rotation.x = deg_to_rad(10.0) * sin(angle)
		add_child(stem)
	# 叶片
	for i in range(4):
		var leaf := MeshInstance3D.new()
		var lm := PrismMesh.new()
		lm.size = Vector3(0.32, 0.7, 0.08)
		leaf.mesh = lm
		leaf.material_override = stem_mat
		var angle := (float(i) / 4.0) * TAU + 0.4
		leaf.position = Vector3(cos(angle) * 0.55, 0.45, sin(angle) * 0.55)
		leaf.rotation = Vector3(deg_to_rad(50.0), angle, deg_to_rad(35.0))
		add_child(leaf)

	# 花头
	_head = Node3D.new()
	_head.position.y = 1.55
	add_child(_head)
	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.32
	cm.height = 0.56
	cm.radial_segments = 10
	cm.rings = 5
	core.mesh = cm
	core.material_override = glow_mat
	_head.add_child(core)
	for i in range(7):
		var petal := Node3D.new()
		var angle := (float(i) / 7.0) * TAU
		petal.position = Vector3(cos(angle) * 0.38, 0.0, sin(angle) * 0.38)
		petal.rotation.y = -angle
		_head.add_child(petal)
		var pm := MeshInstance3D.new()
		var pmesh := SphereMesh.new()
		pmesh.radius = 0.24
		pmesh.height = 0.16
		pmesh.radial_segments = 8
		pmesh.rings = 3
		pm.mesh = pmesh
		pm.material_override = petal_mat
		pm.scale = Vector3(1.4, 0.5, 0.8)
		pm.position.x = 0.25
		petal.add_child(pm)
		_petals.append(petal)

func _custom_process(delta: float) -> void:
	_sway += delta * 1.4
	if _head:
		_head.rotation.z = sin(_sway) * 0.1
		_head.rotation.x = cos(_sway * 0.8) * 0.08
		if state == AIState.TELEGRAPH:
			_head.scale = Vector3.ONE * (1.0 + 0.25 * clampf(state_timer / telegraph_time, 0.0, 1.0))
		else:
			_head.scale = _head.scale.lerp(Vector3.ONE, 8.0 * delta)
	if _burning:
		_fire_timer -= delta
		hp -= 40.0 * delta
		if _fire_timer <= 0.0:
			_fire_timer = 0.4
			CombatUtils.spawn_damage_number(get_tree().current_scene, global_position + Vector3.UP * 1.6, 16.0, false, Color(1.0, 0.5, 0.15))
		if hp <= 0.0:
			_die()

func _process_patrol(delta: float) -> void:
	velocity = Vector3.ZERO
	_check_perception()

func _perform_attack() -> void:
	# 喷射孢子：前方扇形，中毒
	if player != null and is_instance_valid(player):
		var to_player := player.global_position - global_position
		to_player.y = 0.0
		if to_player.length() <= attack_range + 0.8:
			var forward := -global_transform.basis.z
			if forward.dot(to_player.normalized()) > 0.2 and player.has_method("apply_status"):
				player.apply_status("poison", 4.0, 5.0)
				if player.has_method("take_damage"):
					player.take_damage(damage, global_position, true, false)
	_spawn_spores()

func _spawn_spores() -> void:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.8
	p.position = global_position + Vector3.UP * 1.4
	var mat := ParticleProcessMaterial.new()
	mat.direction = -global_transform.basis.z
	mat.spread = 25.0
	mat.initial_velocity_min = 3.0
	mat.initial_velocity_max = 5.5
	mat.gravity = Vector3(0, -1.5, 0)
	mat.scale_min = 0.6
	mat.scale_max = 1.2
	p.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.albedo_color = Color(0.7, 0.95, 0.35)
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qm
	p.draw_pass_1 = quad
	get_tree().current_scene.add_child(p)
	var timer := Timer.new()
	timer.wait_time = 1.4
	timer.one_shot = true
	p.add_child(timer)
	timer.timeout.connect(p.queue_free)
	timer.start()

func ignite() -> void:
	if _burning:
		return
	_burning = true
	_fire_timer = 0.4
	EventBus.notify.emit("花妖被点燃！")
	# 火焰粒子
	var fire := GPUParticles3D.new()
	fire.amount = 30
	fire.lifetime = 0.8
	fire.position = global_position + Vector3.UP * 1.2
	var fm := ParticleProcessMaterial.new()
	fm.direction = Vector3.UP
	fm.spread = 20.0
	fm.initial_velocity_min = 1.0
	fm.initial_velocity_max = 2.5
	fm.gravity = Vector3(0, 1.0, 0)
	fm.scale_min = 0.5
	fm.scale_max = 1.0
	fire.process_material = fm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, 0.3)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.albedo_color = Color(1.0, 0.45, 0.12)
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = qm
	fire.draw_pass_1 = quad
	add_child(fire)

func _on_damaged(_amount: float, _is_crit: bool, attacker_pos: Vector3, attacker: Node) -> void:
	# 若攻击者持有火焰类效果（或附近有火焰地面/火焰史莱姆）则点燃
	if attacker != null and is_instance_valid(attacker):
		var wid := str(attacker.get("weapon_id")) if attacker.get("weapon_id") != null else ""
		if wid == "fire_torch" or attacker.has_meta("fire_attack"):
			ignite()
	# 附近火焰地面也可点燃
	for node in get_tree().get_nodes_in_group("fire_sources"):
		if is_instance_valid(node) and (node as Node3D).global_position.distance_to(global_position) < 4.0:
			ignite()
			break
