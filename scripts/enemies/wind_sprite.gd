class_name WindSprite
extends EnemyBase
## 风之精灵：飞行小怪，空中盘旋、俯冲攻击；受到弓箭伤害更高。

var _wing_l: Node3D
var _wing_r: Node3D
var _hover_center: Vector3
var _orbit_phase: float = 0.0
var _body_mat: StandardMaterial3D
var _dive_velocity: Vector3 = Vector3.ZERO
var _diving: bool = false

func _load_data() -> void:
	super._load_data()
	is_flying = true

func _build_visual() -> void:
	_hover_center = global_position + Vector3.UP * 4.0
	_orbit_phase = randf() * TAU
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.92, 1.0, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.8, 1.0)
	mat.emission_energy_multiplier = 0.7
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_body_mat = mat
	var body := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.32
	bm.height = 0.64
	bm.radial_segments = 12
	bm.rings = 6
	body.mesh = bm
	body.material_override = mat
	add_child(body)
	# 尾迹
	var trail := MeshInstance3D.new()
	var tm := PrismMesh.new()
	tm.size = Vector3(0.25, 0.7, 0.05)
	trail.mesh = tm
	trail.material_override = mat
	trail.position = Vector3(0.0, 0.0, 0.4)
	trail.rotation.x = deg_to_rad(80.0)
	add_child(trail)
	# 翅膀
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(side * 0.25, 0.12, 0.0)
		add_child(wing)
		var wm := MeshInstance3D.new()
		var wmesh := BoxMesh.new()
		wmesh.size = Vector3(0.75, 0.04, 0.32)
		wm.mesh = wmesh
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.92, 0.98, 1.0, 0.85)
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wm.material_override = wmat
		wm.position.x = side * 0.36
		wing.add_child(wm)
		if side < 0.0:
			_wing_l = wing
		else:
			_wing_r = wing
	# 眼睛
	var eye := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 0.06
	es.height = 0.12
	eye.mesh = es
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(0.15, 0.35, 0.6)
	eye.material_override = em
	eye.position = Vector3(0.0, 0.02, -0.3)
	add_child(eye)

func _process_patrol(delta: float) -> void:
	# 空中盘旋
	_orbit_phase += delta * 0.9
	var target := _hover_center + Vector3(cos(_orbit_phase) * 4.0, sin(_orbit_phase * 2.0) * 0.8, sin(_orbit_phase) * 4.0)
	global_position = global_position.lerp(target, 3.0 * delta)
	var next_pos := target
	_face_direction(next_pos - global_position)
	_animate_wings(delta)
	_check_perception()

func _animate_wings(delta: float) -> void:
	var flap := sin(Time.get_ticks_msec() * 0.014) * 0.6
	if _wing_l:
		_wing_l.rotation.z = flap
	if _wing_r:
		_wing_r.rotation.z = -flap

func _process_chase(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		_enter_patrol()
		return
	_animate_wings(delta)
	var target := player.global_position + Vector3.UP * 3.2
	var to_target := target - global_position
	var dist := to_target.length()
	if dist > detect_range * 2.2:
		_set_state(AIState.RETURN)
		return
	if global_position.distance_to(player.global_position) <= attack_range + 0.8 and attack_timer <= 0.0:
		_start_telegraph()
		return
	if dist > 0.3:
		velocity = to_target.normalized() * move_speed * 0.8
		global_position += velocity * delta
		_face_direction(to_target)

func _process_telegraph(delta: float) -> void:
	_animate_wings(delta)
	velocity = Vector3.ZERO
	_face_direction((player.global_position - global_position) if player else Vector3.FORWARD)
	if state_timer >= telegraph_time:
		_diving = true
		_dive_velocity = (player.global_position + Vector3.UP * 1.0 - global_position).normalized() * 14.0
		_perform_attack()
		attack_timer = attack_cooldown
		_set_state(AIState.RECOVER)

func _perform_attack() -> void:
	if player != null and is_instance_valid(player):
		if global_position.distance_to(player.global_position) <= attack_range + 1.2:
			if player.has_method("take_damage"):
				player.take_damage(damage, global_position, true, false)

func _process_recover(delta: float) -> void:
	_animate_wings(delta)
	if _diving:
		global_position += _dive_velocity * delta
		_dive_velocity = _dive_velocity.lerp(Vector3.ZERO, 2.0 * delta)
	if state_timer >= 0.7:
		_diving = false
		_set_state(AIState.CHASE)

func _process_return(delta: float) -> void:
	_animate_wings(delta)
	var to_home := home_pos + Vector3.UP * 4.0 - global_position
	if to_home.length() < 1.5:
		hp = max_hp
		_enter_patrol()
		return
	global_position += to_home.normalized() * move_speed * 0.7 * delta

func _on_damaged(amount: float, is_crit: bool, attacker_pos: Vector3, attacker: Node) -> void:
	# 飞行怪物受到远程（箭矢）伤害加成
	if attacker != null and is_instance_valid(attacker) and attacker.get("weapon_id") != null:
		var wd: Dictionary = GameData.weapons.get(str(attacker.get("weapon_id")), {})
		if bool(wd.get("ranged", false)):
			# 追加 50% 伤害（在基类扣血之外）
			hp -= amount * 0.5
			CombatUtils.spawn_damage_number(get_tree().current_scene, global_position + Vector3.UP * 0.8, amount * 0.5, is_crit, Color(0.6, 0.9, 1.0))

func _die() -> void:
	# 落地死亡
	if not _death_processed:
		var ground_y := global_position.y
		var space := get_world_3d().direct_space_state
		if space:
			var query := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 30.0, 1)
			var res := space.intersect_ray(query)
			if not res.is_empty():
				ground_y = res["position"].y
		global_position.y = ground_y + 0.5
	super._die()
