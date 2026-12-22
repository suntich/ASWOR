class_name PlayerExtraMovement
extends Node
## 玩家额外移动能力（M6）：骑马、滑翔、攀爬
## 挂在 Player 节点下，通过键位（H 召唤马、G 滑翔、Shift+W 贴墙攀爬）与触控按钮控制。

# ---------------- 骑马 ----------------
var horse: Node3D = null
var is_riding: bool = false
var _ride_distance: float = 0.0
var _horse_speed: float = 0.0
var _ride_boost: float = 0.0

# ---------------- 滑翔 ----------------
var is_gliding: bool = false
var _glide_vel: Vector3 = Vector3.ZERO
var _glider_visual: Node3D = null

# ---------------- 攀爬 ----------------
var is_climbing: bool = false
var _climb_normal: Vector3 = Vector3.ZERO
var _climb_wall_pos: Vector3 = Vector3.ZERO
var _climb_stamina_cost: float = 12.0

var _player: PlayerController
var _hud_hint: Label

func _ready() -> void:
	_player = get_parent() as PlayerController
	EventBus.player_action_requested.connect(_on_action)
	# 触控扩展按钮由 HUD 发出（action: ride / glide / climb）
	_build_glider()

func _build_glider() -> void:
	_glider_visual = Node3D.new()
	_glider_visual.name = "GliderVisual"
	_glider_visual.visible = false
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.62, 0.32)
	mat.roughness = 0.8
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(2.2, 0.1, 1.3)
		wing.mesh = mesh
		wing.material_override = mat
		wing.position = Vector3(side * 1.15, 2.2, 0.1)
		wing.rotation.z = side * deg_to_rad(-12.0)
		_glider_visual.add_child(wing)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 0.08, 0.08)
	bar.mesh = bm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.4, 0.28, 0.18)
	bar.material_override = wood
	bar.position = Vector3(0, 2.0, 0.0)
	_glider_visual.add_child(bar)
	_player.add_child.call_deferred(_glider_visual)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_H:
				toggle_ride()
			KEY_G:
				toggle_glide()
			KEY_X:
				try_climb()

func _on_action(action_name: String) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.current_state == PlayerController.State.DEAD or not _player.input_enabled:
		return
	match action_name:
		"ride":
			toggle_ride()
		"glide":
			toggle_glide()
		"climb":
			try_climb()

# 统一读取键盘/手柄/触屏摇杆移动输入
func _read_move_input() -> Vector2:
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if _player != null and _player._touch_move.length() > 0.05:
		input_vec = _player._touch_move
	return input_vec

# ---------------- 骑马 ----------------

func toggle_ride() -> void:
	if is_riding:
		dismount()
	else:
		summon_horse()

func summon_horse() -> void:
	if is_riding:
		return
	if horse == null or not is_instance_valid(horse):
		horse = _create_horse()
		_player.get_parent().add_child(horse)
	var fwd := -_player._visual_root.global_transform.basis.z
	horse.global_position = _player.global_position + fwd * 2.2 + Vector3.UP * 0.2
	horse.rotation.y = _player._visual_root.rotation.y
	is_riding = true
	_player.input_enabled = false
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	_horse_speed = 0.0
	var rig := _player.get_node_or_null("CameraRig")
	if rig and rig.has_method("set_camera_distance"):
		rig.set_camera_distance(9.5)
	EventBus.notify.emit("已召唤马匹：W/S 加速，A/D 转向，Space 跳跃，H 下马")
	AudioManager.play_sfx("horse_call")

func dismount() -> void:
	if not is_riding:
		return
	is_riding = false
	_player.input_enabled = true
	_player.set_physics_process(true)
	_player.current_state = PlayerController.State.IDLE
	_player.velocity = Vector3.ZERO
	_player.global_position = horse.global_position + Vector3(1.6, 0.2, 0.0)
	var rig := _player.get_node_or_null("CameraRig")
	if rig and rig.has_method("set_camera_distance"):
		rig.set_camera_distance(6.2)
	EventBus.notify.emit("已下马")

func _create_horse() -> Node3D:
	var root := CharacterBody3D.new()
	root.name = "Horse"
	root.collision_layer = 2
	root.collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	root.add_child(cs)
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color(0.46, 0.3, 0.18)
	coat.roughness = 0.85
	coat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var mane := StandardMaterial3D.new()
	mane.albedo_color = Color(0.2, 0.14, 0.1)
	mane.roughness = 0.9
	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.42
	bm.height = 1.7
	body.mesh = bm
	body.material_override = coat
	body.rotation.x = PI * 0.5
	body.position.y = 1.15
	root.add_child(body)
	var neck := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.34, 0.85, 0.4)
	neck.mesh = nm
	neck.material_override = coat
	neck.position = Vector3(0, 1.65, -0.72)
	neck.rotation.x = deg_to_rad(-25.0)
	root.add_child(neck)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.3, 0.34, 0.65)
	head.mesh = hm
	head.material_override = coat
	head.position = Vector3(0, 2.02, -1.02)
	head.rotation.x = deg_to_rad(20.0)
	root.add_child(head)
	for side in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := PrismMesh.new()
		em.size = Vector3(0.1, 0.2, 0.08)
		ear.mesh = em
		ear.material_override = mane
		ear.position = Vector3(side * 0.1, 2.22, -0.88)
		root.add_child(ear)
	# 鬃毛
	var mane_mesh := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.1, 0.7, 0.18)
	mane_mesh.mesh = mm
	mane_mesh.material_override = mane
	mane_mesh.position = Vector3(0, 1.8, -0.56)
	mane_mesh.rotation.x = deg_to_rad(-25.0)
	root.add_child(mane_mesh)
	# 腿
	for i in range(4):
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.16, 0.8, 0.18)
		leg.mesh = lm
		leg.material_override = coat
		leg.position = Vector3(-0.25 if i % 2 == 0 else 0.25, 0.42, -0.55 if i < 2 else 0.55)
		root.add_child(leg)
	# 尾巴
	var tail := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.05
	tm.bottom_radius = 0.16
	tm.height = 0.8
	tail.mesh = tm
	tail.material_override = mane
	tail.position = Vector3(0, 1.25, 0.95)
	tail.rotation.x = deg_to_rad(50.0)
	root.add_child(tail)
	# 鞍
	var saddle := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.7, 0.14, 0.8)
	saddle.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.55, 0.16, 0.14)
	saddle.material_override = smat
	saddle.position = Vector3(0, 1.58, 0.0)
	root.add_child(saddle)
	return root

func _physics_process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.current_state == PlayerController.State.DEAD:
		if is_riding:
			dismount()
		if is_gliding:
			_set_gliding(false)
		if is_climbing:
			_stop_climbing()
		return
	if is_riding:
		_process_riding(delta)
		return
	if is_gliding:
		_process_gliding(delta)
		return
	if is_climbing:
		_process_climbing(delta)
		return
	# 空中自动提示滑翔：下落时按跳跃/滑翔键
	if not _player.is_on_floor() and _player.velocity.y < -2.0 and Input.is_action_just_pressed("jump"):
		_set_gliding(true)
	# 贴墙检测攀爬：按前进+攀爬键
	if Input.is_action_pressed("sprint") and Input.is_action_pressed("move_forward"):
		_try_climb_auto()

func _process_riding(delta: float) -> void:
	if horse == null or not is_instance_valid(horse):
		dismount()
		return
	_player.global_position = horse.global_position + Vector3(0, 1.6, 0)
	_player._visual_root.rotation.y = horse.rotation.y
	var hb := horse as CharacterBody3D
	var input_vec := _read_move_input()
	var throttle := -input_vec.y
	var steer := input_vec.x
	var max_speed := 12.0
	if Input.is_action_pressed("sprint"):
		max_speed = 19.0
		_ride_boost = minf(_ride_boost + delta, 1.0)
	else:
		_ride_boost = maxf(_ride_boost - delta, 0.0)
	if throttle > 0.1:
		_horse_speed = move_toward(_horse_speed, max_speed * throttle, 12.0 * delta)
	elif throttle < -0.1:
		_horse_speed = move_toward(_horse_speed, 2.5 * throttle, 14.0 * delta)
	else:
		_horse_speed = move_toward(_horse_speed, 0.0, 8.0 * delta)
	horse.rotation.y -= steer * 1.6 * delta * clampf(absf(_horse_speed) / 4.0, 0.25, 1.0)
	var fwd := -horse.global_transform.basis.z
	hb.velocity.x = fwd.x * _horse_speed
	hb.velocity.z = fwd.z * _horse_speed
	if not hb.is_on_floor():
		hb.velocity.y -= 22.0 * delta
	elif Input.is_action_just_pressed("jump"):
		hb.velocity.y = 8.5
	hb.move_and_slide()
	# 镜头跟随
	var rig := _player.get_node_or_null("CameraRig")
	if rig:
		rig.global_position = rig.global_position.lerp(horse.global_position + Vector3(0, 2.0, 0), 10.0 * delta)
	var moved := Vector2(hb.velocity.x, hb.velocity.z).length() * delta
	_ride_distance += moved
	AchievementManager.notify_ride_distance(_ride_distance)
	if moved > 0.01:
		AudioManager.play_sfx("hoofbeat")

# ---------------- 滑翔 ----------------

func toggle_glide() -> void:
	if is_gliding:
		_set_gliding(false)
	elif not _player.is_on_floor():
		_set_gliding(true)

func _set_gliding(active: bool) -> void:
	if is_gliding == active:
		return
	is_gliding = active
	if _glider_visual:
		_glider_visual.visible = active
	if active:
		_glide_vel = _player.velocity
		_glide_vel.y = maxf(_glide_vel.y, -2.0)
		_player.set_physics_process(false)
		EventBus.notify.emit("滑翔中：W/S 控制俯冲与爬升，A/D 转向")
		AudioManager.play_sfx("glide_open")
		EventBus.set_meta("gliding", true)
	else:
		_player.set_physics_process(true)
		_player.current_state = PlayerController.State.IDLE
		_player.velocity = _glide_vel
		EventBus.set_meta("gliding", false)

func _process_gliding(delta: float) -> void:
	if _player.current_state == PlayerController.State.DEAD:
		_set_gliding(false)
		return
	if _player.is_on_floor():
		_set_gliding(false)
		return
	var input_vec := _read_move_input()
	var rig := _player.get_node_or_null("CameraRig")
	var yaw: float = rig.rotation.y if rig else 0.0
	var input_dir := Vector3(input_vec.x, 0.0, input_vec.y).rotated(Vector3.UP, yaw)
	# 滑翔：水平速度保持，缓慢下降；前推俯冲加速，后拉减速
	var forward := -_player._visual_root.global_transform.basis.z
	var speed := Vector2(_glide_vel.x, _glide_vel.z).length()
	speed = clampf(speed + (6.0 if input_vec.y < -0.2 else -4.0 if input_vec.y > 0.2 else 0.0) * delta, 6.0, 22.0)
	if input_dir.length() > 0.1:
		forward = forward.slerp(input_dir.normalized(), 4.0 * delta)
	var target_vel := forward * speed
	target_vel.y = -2.6 if input_vec.y >= -0.2 else -6.0
	_glide_vel = _glide_vel.lerp(target_vel, 2.5 * delta)
	_player.velocity = _glide_vel
	_player.move_and_slide()
	_glide_vel = _player.velocity
	var target_yaw := atan2(-forward.x, -forward.z)
	_player._visual_root.rotation.y = lerp_angle(_player._visual_root.rotation.y, target_yaw, 5.0 * delta)
	if _player.is_on_floor():
		_set_gliding(false)

# ---------------- 攀爬 ----------------

func _stop_climbing() -> void:
	if not is_climbing:
		return
	is_climbing = false
	_player.set_physics_process(true)
	_player.current_state = PlayerController.State.IDLE
	_player.velocity = Vector3.ZERO

func try_climb() -> void:
	if is_climbing:
		_stop_climbing()
		return
	if _player.is_on_floor():
		EventBus.notify.emit("靠近岩壁或塔楼按攀爬")
		return
	_try_climb_auto()

func _try_climb_auto() -> void:
	# 检测面前是否有墙（射线向前）
	var space := _player.get_world_3d().direct_space_state
	if space == null:
		return
	var fwd := -_player._visual_root.global_transform.basis.z
	var origin := _player.global_position + Vector3.UP * 1.0
	for dist in [0.6, 0.9, 1.2]:
		var query := PhysicsRayQueryParameters3D.create(origin, origin + fwd * dist, 1)
		var res := space.intersect_ray(query)
		if not res.is_empty():
			var normal: Vector3 = res["normal"]
			if absf(normal.y) < 0.45:
				is_climbing = true
				_climb_normal = normal
				_climb_wall_pos = res["position"]
				_player.velocity = Vector3.ZERO
				_player.set_physics_process(false)
				EventBus.notify.emit("攀爬中：W/S 上下移动，Space 松手")
				return

func _process_climbing(delta: float) -> void:
	var space := _player.get_world_3d().direct_space_state
	if space == null:
		is_climbing = false
		return
	# 持续检测墙面
	var query := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP * 1.0, _player.global_position + Vector3.UP * 1.0 - _climb_normal * 1.4, 1)
	var res := space.intersect_ray(query)
	if res.is_empty():
		_stop_climbing()
		_player.velocity = _climb_normal * 2.0
		return
	_climb_wall_pos = res["position"]
	_climb_normal = res["normal"]
	var input_vec := _read_move_input()
	var climb_dir := Vector3.UP * (-input_vec.y)
	# 沿墙横向移动
	var side := _climb_normal.cross(Vector3.UP).normalized()
	climb_dir += side * input_vec.x
	if Input.is_action_just_pressed("jump"):
		_stop_climbing()
		_player.velocity = _climb_normal * 4.0 + Vector3.UP * 5.0
		return
	# 体力消耗
	_player.stamina = maxf(0.0, _player.stamina - _climb_stamina_cost * delta)
	EventBus.player_stamina_changed.emit(_player.stamina, _player.get_max_stamina())
	if _player.stamina <= 0.0:
		_stop_climbing()
		EventBus.notify.emit("体力耗尽，松手了！")
		return
	_player.velocity = climb_dir * 3.2
	_player.move_and_slide()
	# 贴墙吸附
	if _player.global_position.distance_to(_climb_wall_pos) > 1.0:
		_player.global_position = _climb_wall_pos + _climb_normal * 0.55
	# 面朝墙
	var face_yaw := atan2(_climb_normal.x, _climb_normal.z)
	_player._visual_root.rotation.y = lerp_angle(_player._visual_root.rotation.y, face_yaw, 8.0 * delta)
	if _player.is_on_floor() and input_vec.y > 0.1:
		_stop_climbing()
