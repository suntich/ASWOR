class_name GiantTurtle
extends EnemyBase
## 巨型岩龟：缓慢巡游的中立大型怪，攻击它才会反击；背上有宝箱，可交互开启。

var _body_root: Node3D
var _head: Node3D
var _legs: Array[Node3D] = []
var _chest: Node3D
var _chest_opened: bool = false
var _walk_phase: float = 0.0
var _interact_prompt: Label3D

func _build_visual() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)
	var shell_mat := StandardMaterial3D.new()
	shell_mat.albedo_color = Color(0.36, 0.44, 0.36)
	shell_mat.roughness = 0.95
	shell_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.48, 0.55, 0.42)
	skin_mat.roughness = 0.9
	skin_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = Color(0.3, 0.52, 0.24)
	moss_mat.roughness = 0.9
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.48, 0.32, 0.18)
	wood.roughness = 0.85
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.78, 0.3)
	gold.metallic = 0.7
	gold.roughness = 0.35

	# 龟壳
	var shell := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.1
	sm.height = 0.95
	sm.radial_segments = 14
	sm.rings = 7
	shell.mesh = sm
	shell.material_override = shell_mat
	shell.position.y = 0.95
	shell.scale = Vector3(1.15, 0.75, 1.35)
	_body_root.add_child(shell)
	# 壳上苔藓
	var moss := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 0.55
	mm.height = 0.25
	mm.radial_segments = 8
	mm.rings = 4
	moss.mesh = mm
	moss.material_override = moss_mat
	moss.position = Vector3(-0.35, 1.42, 0.3)
	_body_root.add_child(moss)
	# 头
	_head = Node3D.new()
	_head.position = Vector3(0.0, 0.75, -1.35)
	_body_root.add_child(_head)
	var head_mesh := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.32
	hm.height = 0.5
	hm.radial_segments = 10
	hm.rings = 5
	head_mesh.mesh = hm
	head_mesh.material_override = skin_mat
	head_mesh.position = Vector3(0.0, 0.05, -0.15)
	head_mesh.scale = Vector3(1.0, 0.85, 1.3)
	_head.add_child(head_mesh)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.05
		es.height = 0.1
		eye.mesh = es
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color(0.08, 0.08, 0.08)
		eye.material_override = em
		eye.position = Vector3(side * 0.2, 0.14, -0.32)
		_head.add_child(eye)
	# 四腿
	for i in range(4):
		var leg := Node3D.new()
		var sx := -0.72 if i % 2 == 0 else 0.72
		var sz := -0.7 if i < 2 else 0.75
		leg.position = Vector3(sx, 0.45, sz)
		_body_root.add_child(leg)
		var lm := MeshInstance3D.new()
		var lmesh := CylinderMesh.new()
		lmesh.top_radius = 0.22
		lmesh.bottom_radius = 0.28
		lmesh.height = 0.75
		lmesh.radial_segments = 8
		lm.mesh = lmesh
		lm.material_override = skin_mat
		lm.position.y = -0.25
		leg.add_child(lm)
		_legs.append(leg)
	# 尾巴
	var tail := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.04
	tm.bottom_radius = 0.14
	tm.height = 0.6
	tail.mesh = tm
	tail.material_override = skin_mat
	tail.position = Vector3(0.0, 0.7, 1.45)
	tail.rotation.x = deg_to_rad(70.0)
	_body_root.add_child(tail)

	# 背上的宝箱
	_chest = Node3D.new()
	_chest.position = Vector3(0.0, 1.55, 0.15)
	_body_root.add_child(_chest)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.38, 0.48)
	base.mesh = bm
	base.material_override = wood
	_chest.add_child(base)
	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.74, 0.16, 0.52)
	lid.mesh = lm
	lid.material_override = wood
	lid.position.y = 0.26
	_chest.add_child(lid)
	var band := MeshInstance3D.new()
	var bdm := BoxMesh.new()
	bdm.size = Vector3(0.76, 0.06, 0.54)
	band.mesh = bdm
	band.material_override = gold
	band.position.y = 0.2
	_chest.add_child(band)
	_chest.set_meta("lid", lid)

	_interact_prompt = Label3D.new()
	_interact_prompt.text = "靠近按交互开启宝箱"
	_interact_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_interact_prompt.no_depth_test = true
	_interact_prompt.fixed_size = true
	_interact_prompt.pixel_size = 0.006
	_interact_prompt.font_size = 44
	_interact_prompt.modulate = Color(1.0, 0.92, 0.6)
	_interact_prompt.position = Vector3(0.0, 2.6, 0.0)
	_interact_prompt.visible = false
	add_child(_interact_prompt)

func _custom_process(delta: float) -> void:
	_walk_phase += delta * 2.0
	for i in range(_legs.size()):
		var leg := _legs[i]
		leg.rotation.x = sin(_walk_phase + (0.0 if i < 2 else PI)) * 0.25
	# 呼吸
	if _head:
		_head.position.y = 0.75 + sin(_walk_phase * 0.5) * 0.04
	# 靠近提示
	if player != null and is_instance_valid(player) and not _chest_opened:
		var near := player.global_position.distance_to(global_position) < 4.5
		_interact_prompt.visible = near
		if near and Input.is_action_just_pressed("interact"):
			_open_chest()

func _open_chest() -> void:
	if _chest_opened:
		return
	_chest_opened = true
	_interact_prompt.visible = false
	AudioManager.play_sfx("chest_open", global_position)
	EventBus.notify.emit("开启岩龟背上的宝箱！")
	var lid: Node3D = _chest.get_meta("lid")
	if lid:
		var tween := lid.create_tween()
		tween.tween_property(lid, "rotation:x", deg_to_rad(-95.0), 0.4)
	# 掉落宝箱奖励
	var rewards := [
		{"item": "healing_potion", "count": 2},
		{"item": "traveler_ring", "count": 1},
		{"item": "iron_ore", "count": 4},
	]
	for r in rewards:
		EventBus.loot_dropped.emit(r["item"], r["count"], global_position + Vector3(0.0, 2.2, 0.0))
	EventBus.set_meta("turtle_chest_opened", true)

func _check_perception() -> void:
	# 中立怪：不主动攻击，只做缓慢巡游
	if _aggro_timer > 0.0:
		super._check_perception()

func _process_patrol(delta: float) -> void:
	patrol_wait -= delta
	if patrol_wait <= 0.0:
		var to_target := patrol_target - global_position
		to_target.y = 0.0
		if to_target.length() < 2.0:
			_pick_patrol_target()
		else:
			var dir := to_target.normalized()
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
			_face_direction(dir)
	_apply_gravity(delta)
	move_and_slide()
	if _aggro_timer > 0.0:
		super._check_perception()

func _on_damaged(_amount: float, _is_crit: bool, _attacker_pos: Vector3, _attacker: Node) -> void:
	_aggro_timer = 15.0
	EventBus.notify.emit("巨型岩龟被激怒了！")

func _perform_attack() -> void:
	# 身体撞击
	if player != null and is_instance_valid(player):
		if player.global_position.distance_to(global_position) <= attack_range + 1.5:
			if player.has_method("take_damage"):
				player.take_damage(damage, global_position, false, true)
	EventBus.camera_shake_requested.emit(0.35)
