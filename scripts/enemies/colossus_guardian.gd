class_name ColossusGuardian
extends EnemyBase
## 区域首领：巨像守卫（三阶段）。阶段切换时场景变化：场地光环、天象、岩石升起。
## 血量高、多阶段，战斗场地为巨石遗迹。

var phase: int = 1
var _body_root: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _core_mat: StandardMaterial3D
var _core: MeshInstance3D
var _phase_ring: MeshInstance3D
var _phase_light: OmniLight3D
var _stones: Array[MeshInstance3D] = []
var _enraged: bool = false
var _charge_speed: float = 0.0
var _battle_started: bool = false
var _arena_center: Vector3
var _arena_radius: float = 18.0
var _attack_counter: int = 0
var _phase_telegraph: Label3D

func _load_data() -> void:
	super._load_data()
	is_boss = true
	_recycle_distance = 99999.0

func _ready() -> void:
	super._ready()
	_arena_center = global_position
	add_to_group("boss")
	EventBus.enemy_telegraph.connect(_on_any_telegraph)

func _build_visual() -> void:
	_body_root = Node3D.new()
	add_child(_body_root)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.56, 0.58, 0.56)
	stone.roughness = 0.9
	stone.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var dark_stone := StandardMaterial3D.new()
	dark_stone.albedo_color = Color(0.36, 0.38, 0.4)
	dark_stone.roughness = 0.95
	dark_stone.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.9, 0.75, 0.35)
	gold.metallic = 0.6
	gold.roughness = 0.4
	var moss := StandardMaterial3D.new()
	moss.albedo_color = Color(0.28, 0.5, 0.24)
	moss.roughness = 0.9

	# 巨大躯干
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(1.6, 1.8, 1.1)
	torso.mesh = tm
	torso.material_override = stone
	torso.position.y = 2.3
	_body_root.add_child(torso)
	# 胸口发光核心
	_core = MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.42
	cm.height = 0.84
	cm.radial_segments = 14
	cm.rings = 7
	_core.mesh = cm
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = Color(1.0, 0.7, 0.25)
	_core.material_override = _core_mat
	_core.position = Vector3(0.0, 2.5, -0.62)
	_body_root.add_child(_core)
	# 头
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.75, 0.75, 0.75)
	head.mesh = hm
	head.material_override = dark_stone
	head.position.y = 3.55
	_body_root.add_child(head)
	# 头冠
	var crown := MeshInstance3D.new()
	var cr := CylinderMesh.new()
	cr.top_radius = 0.2
	cr.bottom_radius = 0.45
	cr.height = 0.5
	cr.radial_segments = 8
	crown.mesh = cr
	crown.material_override = gold
	crown.position.y = 4.1
	_body_root.add_child(crown)
	# 眼睛
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.09
		es.height = 0.18
		eye.mesh = es
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color(1.0, 0.45, 0.2)
		eye.material_override = em
		eye.position = Vector3(side * 0.2, 3.6, -0.4)
		_body_root.add_child(eye)
	# 肩甲苔藓
	for side in [-1.0, 1.0]:
		var moss_patch := MeshInstance3D.new()
		var mm := SphereMesh.new()
		mm.radius = 0.45
		mm.height = 0.25
		mm.radial_segments = 8
		mm.rings = 4
		moss_patch.mesh = mm
		moss_patch.material_override = moss
		moss_patch.position = Vector3(side * 0.9, 3.25, 0.0)
		_body_root.add_child(moss_patch)
	# 双臂
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 1.15, 2.9, 0.0)
		_body_root.add_child(arm)
		var upper := MeshInstance3D.new()
		var um := BoxMesh.new()
		um.size = Vector3(0.5, 1.5, 0.55)
		upper.mesh = um
		upper.material_override = stone
		upper.position.y = -0.75
		arm.add_child(upper)
		var fist := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.85, 0.75, 0.85)
		fist.mesh = fm
		fist.material_override = dark_stone
		fist.position.y = -1.75
		arm.add_child(fist)
		if side < 0.0:
			_arm_l = arm
		else:
			_arm_r = arm
	# 腿
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.6, 1.45, 0.65)
		leg.mesh = lm
		leg.material_override = dark_stone
		leg.position = Vector3(side * 0.48, 0.72, 0.0)
		_body_root.add_child(leg)

	# 场地光环（阶段切换时变强）
	_phase_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = _arena_radius - 0.4
	torus.outer_radius = _arena_radius
	torus.rings = 32
	torus.ring_segments = 6
	_phase_ring.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(1.0, 0.7, 0.3, 0.35)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_phase_ring.material_override = ring_mat
	_phase_ring.position = Vector3(0.0, 0.2, 0.0)
	_body_root.add_child(_phase_ring)
	_phase_light = OmniLight3D.new()
	_phase_light.light_color = Color(1.0, 0.65, 0.3)
	_phase_light.light_energy = 0.8
	_phase_light.omni_range = 14.0
	_phase_light.position = Vector3(0.0, 2.5, -1.0)
	_body_root.add_child(_phase_light)

	# 场地周围巨石（阶段切换时升起）
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.5, 0.5, 0.48)
	rock_mat.roughness = 0.95
	for i in range(6):
		var rock := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(1.2, 3.2, 1.2)
		rock.mesh = rm
		rock.material_override = rock_mat
		var angle := (float(i) / 6.0) * TAU
		rock.position = Vector3(cos(angle) * (_arena_radius - 2.0), -3.0, sin(angle) * (_arena_radius - 2.0))
		add_child(rock)
		_stones.append(rock)

	_phase_telegraph = Label3D.new()
	_phase_telegraph.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_phase_telegraph.no_depth_test = true
	_phase_telegraph.fixed_size = true
	_phase_telegraph.pixel_size = 0.008
	_phase_telegraph.font_size = 64
	_phase_telegraph.outline_size = 14
	_phase_telegraph.modulate = Color(1.0, 0.55, 0.2)
	_phase_telegraph.position = Vector3(0.0, 5.2, 0.0)
	_phase_telegraph.visible = false
	add_child(_phase_telegraph)

func _custom_process(delta: float) -> void:
	# 核心脉动
	if _core_mat:
		var pulse := 0.65 + sin(Time.get_ticks_msec() * (0.005 + phase * 0.002)) * 0.25
		_core_mat.albedo_color = Color(1.0 * pulse, 0.65 * pulse, 0.25 * pulse)
	if _phase_light:
		_phase_light.light_energy = 0.8 + phase * 0.35
	# 阶段切换
	if _battle_started and hp > 0.0:
		var ratio := hp / max_hp
		if phase == 1 and ratio <= 0.66:
			_enter_phase(2)
		elif phase == 2 and ratio <= 0.33:
			_enter_phase(3)
	# 攻击时抬臂
	if state == AIState.TELEGRAPH:
		var t := clampf(state_timer / telegraph_time, 0.0, 1.0)
		if _arm_r:
			_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, deg_to_rad(-115.0), t * 10.0 * delta + 0.1)
			_arm_r.rotation.z = 0.0
	elif _arm_r and state != AIState.ATTACK:
		_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, 0.0, 6.0 * delta)
	if _arm_l:
		_arm_l.rotation.x = sin(Time.get_ticks_msec() * 0.002) * 0.08
	# 狂暴阶段持续向前压迫
	if _enraged and state == AIState.CHASE and player != null and is_instance_valid(player):
		_charge_speed = minf(_charge_speed + delta * 2.0, 7.0)
		var dir := (player.global_position - global_position)
		dir.y = 0.0
		if dir.length() > 0.1:
			dir = dir.normalized()
			velocity.x = dir.x * _charge_speed
			velocity.z = dir.z * _charge_speed
			_face_direction(dir)

func _enter_phase(new_phase: int) -> void:
	phase = new_phase
	_phase_telegraph.text = "巨像守卫 · 第 %d 阶段" % phase
	_phase_telegraph.visible = true
	_phase_telegraph.modulate.a = 1.0
	var tween := _phase_telegraph.create_tween()
	tween.tween_interval(1.8)
	tween.tween_property(_phase_telegraph, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func(): _phase_telegraph.visible = false)

	# 场景变化：场地光环变色扩张、岩石升起、光效增强
	EventBus.camera_shake_requested.emit(0.8)
	AudioManager.play_sfx("boss_phase", global_position)
	EventBus.notify.emit("巨像守卫进入第 %d 阶段！" % phase)

	var ring_mat: StandardMaterial3D = _phase_ring.material_override if _phase_ring else null
	if ring_mat:
		ring_mat.albedo_color = Color(1.0, 0.35, 0.15, 0.6) if phase >= 2 else Color(1.0, 0.7, 0.3, 0.35)
	# 岩石升起
	for i in range(_stones.size()):
		var rock := _stones[i]
		if phase == 2 and i < 3:
			var t := rock.create_tween()
			t.tween_property(rock, "position:y", 1.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		elif phase == 3:
			var t := rock.create_tween()
			t.tween_property(rock, "position:y", 2.6 if i < 3 else 1.2, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 阶段属性提升
	if phase == 2:
		move_speed *= 1.25
		attack_cooldown *= 0.85
		damage *= 1.15
	elif phase == 3:
		move_speed *= 1.35
		attack_cooldown *= 0.7
		damage *= 1.25
		_enraged = true
		telegraph_time *= 0.8
		# 天象变化：开启雷暴（若天气系统存在）
		var weather := get_tree().get_first_node_in_group("weather_system")
		if weather and weather.has_method("force_weather"):
			weather.force_weather("thunderstorm")
	# 场地内升起的石块产生冲击波伤害
	if player != null and is_instance_valid(player):
		if player.global_position.distance_to(global_position) < 8.0:
			if player.has_method("take_damage"):
				player.take_damage(damage * 0.5, global_position, false, false)

func _on_alerted() -> void:
	if not _battle_started:
		_battle_started = true
		_arena_center = global_position
		EventBus.notify.emit("巨像守卫苏醒了！")
		AudioManager.play_sfx("boss_roar", global_position)
		EventBus.camera_shake_requested.emit(0.6)

func _perform_attack() -> void:
	if player == null or not is_instance_valid(player):
		return
	_attack_counter += 1
	if phase == 1:
		# 重拳砸地
		_slam_attack(3.8, 1.0)
	elif phase == 2:
		# 交替：重拳 / 跳劈冲击波
		if _attack_counter % 2 == 0:
			_slam_attack(4.6, 1.0)
		else:
			_shockwave_attack()
	else:
		# 阶段三：连续重拳 + 大范围震地
		if _attack_counter % 3 == 0:
			_big_quake()
		else:
			_slam_attack(5.2, 1.1)

func _slam_attack(radius: float, dmg_mult: float) -> void:
	var forward := -global_transform.basis.z
	var center := global_position + forward * 2.4
	if player != null and is_instance_valid(player):
		if player.global_position.distance_to(center) <= radius + 1.0:
			if player.has_method("take_damage"):
				player.take_damage(damage * dmg_mult, global_position, false, true)
	_spawn_ring(center, radius, Color(1.0, 0.65, 0.3))
	EventBus.camera_shake_requested.emit(0.6)
	AudioManager.play_sfx("slam", global_position)

func _shockwave_attack() -> void:
	if player == null or not is_instance_valid(player):
		return
	var dir := player.global_position - global_position
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	dir = dir.normalized()
	var origin := global_position + dir * 2.0
	# 生成向前推进的冲击波环
	for i in range(3):
		var delay := i * 0.25
		var dist := 5.0 + i * 4.5
		var t := create_tween()
		t.tween_interval(delay)
		t.tween_callback(func():
			var center := global_position + dir * dist
			_spawn_ring(center, 3.2, Color(1.0, 0.45, 0.2))
			if player != null and is_instance_valid(player):
				if player.global_position.distance_to(center) <= 3.6:
					if player.has_method("take_damage"):
						player.take_damage(damage * 0.85, center, false, false)
			EventBus.camera_shake_requested.emit(0.4)
		)
	AudioManager.play_sfx("shockwave", global_position)

func _big_quake() -> void:
	_spawn_ring(global_position, _arena_radius, Color(1.0, 0.3, 0.15))
	if player != null and is_instance_valid(player):
		if player.global_position.distance_to(global_position) <= _arena_radius:
			if player.has_method("take_damage"):
				player.take_damage(damage * 1.1, global_position, false, false)
	EventBus.camera_shake_requested.emit(0.9)
	AudioManager.play_sfx("quake", global_position)

func _spawn_ring(center: Vector3, radius: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.3
	torus.outer_radius = radius
	torus.rings = 28
	torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r, color.g, color.b, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = Vector3(center.x, global_position.y + 0.25, center.z)
	get_tree().current_scene.add_child(ring)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.3, 0.2, 1.3), 0.4)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.4)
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

func _on_any_telegraph(_enemy: Node, _duration: float) -> void:
	pass

func _on_death_extra() -> void:
	EventBus.notify.emit("巨像守卫被击败了！")
	# 击败后场地恢复平静
	for rock in _stones:
		var t := rock.create_tween()
		t.tween_property(rock, "position:y", -3.0, 1.5)
	if _phase_ring:
		_phase_ring.visible = false
