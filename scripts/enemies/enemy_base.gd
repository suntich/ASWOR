class_name EnemyBase
extends CharacterBody3D
## 怪物基类：通用状态机（巡逻/发现/追击/前摇/攻击/硬直/撤退/回巢/死亡）
## 感知：范围 + 视野锥 + 听觉；夜晚更活跃；离玩家过远自动回收；被击败掉落素材、金币与装备。

enum AIState { PATROL, ALERT, CHASE, TELEGRAPH, ATTACK, RECOVER, RETREAT, RETURN, STUNNED, DEAD }

@export var monster_id: String = "slime"
@export var spawn_point: Vector3 = Vector3.ZERO
@export var level_scaling: float = 1.0

var data: Dictionary = {}
var display_name: String = "怪物"
var max_hp: float = 40.0
var hp: float = 40.0
var damage: float = 8.0
var defense: float = 0.0
var move_speed: float = 3.0
var detect_range: float = 15.0
var fov_deg: float = 160.0
var hearing_range: float = 9.0
var attack_range: float = 2.0
var attack_cooldown: float = 1.8
var telegraph_time: float = 0.55
var exp_reward: int = 10
var gold_reward: int = 3
var hit_radius: float = 1.0
var is_boss: bool = false
var is_elite: bool = false
var is_neutral: bool = false
var is_flying: bool = false
var is_aggressive: bool = false

var state: AIState = AIState.PATROL
var state_timer: float = 0.0
var attack_timer: float = 0.0
var player: Node3D = null
var home_pos: Vector3 = Vector3.ZERO
var patrol_anchor: Vector3 = Vector3.ZERO
var patrol_target: Vector3 = Vector3.ZERO
var patrol_wait: float = 0.0
var knockback: Vector3 = Vector3.ZERO
var _stun_timer: float = 0.0
var _telegraph_callback: Callable = Callable()
var _attack_done: bool = false
var _aggro_timer: float = 0.0
var _alert_marker: Label3D = null
var _base_scale: float = 1.0
var _recycle_distance: float = 85.0
var _death_processed: bool = false
var _pack_angle: float = 0.0
var _absorb_cooldown: float = 0.0
var _is_night: bool = false

func _ready() -> void:
	add_to_group("enemies")
	_load_data()
	home_pos = global_position
	patrol_anchor = global_position
	patrol_target = home_pos
	_base_scale = float(data.get("scale", 1.0))
	scale = Vector3.ONE * _base_scale
	hp = max_hp
	hit_radius = maxf(0.6, _base_scale * 0.8)
	_pack_angle = randf() * TAU
	player = get_tree().get_first_node_in_group("player")
	_build_visual()
	_setup_collision()
	_enter_patrol()

func _load_data() -> void:
	if GameData.monsters.has(monster_id):
		data = GameData.monsters[monster_id]
	display_name = str(data.get("name", monster_id))
	max_hp = float(data.get("hp", 40.0)) * level_scaling
	hp = max_hp
	damage = float(data.get("damage", 8.0)) * level_scaling
	defense = float(data.get("defense", 0.0))
	move_speed = float(data.get("speed", 3.0))
	detect_range = float(data.get("detect_range", 15.0))
	fov_deg = float(data.get("fov_deg", 160.0))
	hearing_range = float(data.get("hearing_range", 9.0))
	attack_range = float(data.get("attack_range", 2.0))
	attack_cooldown = float(data.get("attack_cooldown", 1.8))
	telegraph_time = float(data.get("telegraph", 0.55))
	exp_reward = int(data.get("exp", 10))
	gold_reward = int(data.get("gold", 3))
	is_boss = bool(data.get("boss", false))
	is_elite = bool(data.get("elite", false))
	is_neutral = bool(data.get("neutral", false))
	is_flying = bool(data.get("flying", false))

func _setup_collision() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45 * _base_scale
	capsule.height = 1.5 * _base_scale
	shape.shape = capsule
	shape.position.y = 0.75 * _base_scale
	add_child(shape)
	collision_layer = 4
	collision_mask = 1
	add_to_group("enemy_bodies")

# 子类覆盖：构建视觉模型
func _build_visual() -> void:
	pass

# 子类覆盖：攻击行为
func _perform_attack() -> void:
	if player == null or not is_instance_valid(player):
		return
	var dist := global_position.distance_to(player.global_position)
	if dist <= attack_range + 1.2:
		if player.has_method("take_damage"):
			player.take_damage(damage, global_position, false, true)

# 子类覆盖：死亡额外效果（分裂、爆炸等）
func _on_death_extra() -> void:
	pass

# 子类覆盖：每帧特殊逻辑
func _custom_process(_delta: float) -> void:
	pass

# 子类覆盖：是否免疫正面伤害（如骷髅骑士格挡）
func _blocks_from_front(_attacker_pos: Vector3) -> bool:
	return false

# 子类覆盖：受到伤害后的特殊反应
func _on_damaged(amount: float, is_crit: bool, attacker_pos: Vector3, attacker: Node) -> void:
	pass

# 子类覆盖：被发现或受击时
func _on_alerted() -> void:
	pass

# 子类覆盖：模型朝向
func _face_direction(dir: Vector3) -> void:
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)

func _physics_process(delta: float) -> void:
	if state == AIState.DEAD:
		_apply_gravity(delta)
		return
	if _is_recycled_check():
		queue_free()
		return
	_is_night = _check_night()
	_custom_process(delta)
	_absorb_cooldown = maxf(0.0, _absorb_cooldown - delta)

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")

	state_timer -= delta
	attack_timer = maxf(0.0, attack_timer - delta)
	_aggro_timer = maxf(0.0, _aggro_timer - delta)

	if _stun_timer > 0.0:
		_stun_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		if _stun_timer <= 0.0:
			_set_state(AIState.CHASE)
		return

	match state:
		AIState.PATROL:
			_process_patrol(delta)
		AIState.ALERT:
			_process_alert(delta)
		AIState.CHASE:
			_process_chase(delta)
		AIState.TELEGRAPH:
			_process_telegraph(delta)
		AIState.ATTACK:
			_process_attack_state(delta)
		AIState.RECOVER:
			_process_recover(delta)
		AIState.RETREAT:
			_process_retreat(delta)
		AIState.RETURN:
			_process_return(delta)
		AIState.STUNNED:
			pass

	# 击退速度衰减并应用
	if knockback.length() > 0.05:
		velocity.x += knockback.x
		velocity.z += knockback.z
		knockback = knockback.move_toward(Vector3.ZERO, 30.0 * delta)

func _check_night() -> bool:
	var env := get_tree().get_first_node_in_group("world_env")
	if env and env.has_method("is_night"):
		return env.is_night()
	return false

func _is_recycled_check() -> bool:
	if is_boss:
		return false
	if player == null or not is_instance_valid(player):
		return false
	return global_position.distance_to(player.global_position) > _recycle_distance

func _apply_gravity(delta: float) -> void:
	if is_flying:
		return
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

func _set_state(new_state: AIState) -> void:
	state = new_state
	state_timer = 0.0

func _enter_patrol() -> void:
	_set_state(AIState.PATROL)
	patrol_wait = randf_range(0.5, 2.5)
	_pick_patrol_target()

func _pick_patrol_target() -> void:
	var radius := 6.0 if not is_boss else 10.0
	var angle := randf() * TAU
	patrol_target = home_pos + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
	patrol_wait = randf_range(1.5, 4.0)

func _process_patrol(delta: float) -> void:
	if is_boss or is_flying or is_neutral:
		velocity.x = 0.0
		velocity.z = 0.0
		_apply_gravity(delta)
		move_and_slide()
		_check_perception()
		return
	patrol_wait -= delta
	if patrol_wait <= 0.0:
		var to_target := patrol_target - global_position
		to_target.y = 0.0
		if to_target.length() < 1.0:
			_pick_patrol_target()
		else:
			var dir := to_target.normalized()
			velocity.x = dir.x * move_speed * 0.4
			velocity.z = dir.z * move_speed * 0.4
			_face_direction(dir)
	_apply_gravity(delta)
	move_and_slide()
	_check_perception()

func _check_perception() -> void:
	if player == null or not is_instance_valid(player):
		return
	if player.get("current_state") == PlayerController.State.DEAD:
		return
	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var effective_detect := detect_range * (1.25 if _is_night else 1.0)
	if dist > effective_detect:
		# 听觉：玩家奔跑/战斗时更容易被发现
		var noise := 0.0
		if player is CharacterBody3D:
			noise = Vector2(player.velocity.x, player.velocity.z).length()
		if dist > hearing_range * (1.0 + noise * 0.08):
			return
	if is_neutral and _aggro_timer <= 0.0:
		return
	# 视野锥检测
	var forward := -global_transform.basis.z
	var flat_to_player := to_player
	flat_to_player.y = 0.0
	var angle_ok := true
	if fov_deg < 359.0 and flat_to_player.length() > 0.1:
		var angle := rad_to_deg(forward.angle_to(flat_to_player.normalized()))
		angle_ok = angle <= fov_deg * 0.5
	if angle_ok or dist < 3.5 or _aggro_timer > 0.0:
		_on_alerted()
		_show_alert_marker("!")
		_set_state(AIState.CHASE)

func _show_alert_marker(text: String, color: Color = Color(1.0, 0.85, 0.2)) -> void:
	if _alert_marker == null or not is_instance_valid(_alert_marker):
		_alert_marker = Label3D.new()
		_alert_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_alert_marker.no_depth_test = true
		_alert_marker.fixed_size = true
		_alert_marker.pixel_size = 0.008
		_alert_marker.font_size = 80
		_alert_marker.outline_size = 16
		_alert_marker.outline_modulate = Color(0.08, 0.06, 0.05, 0.95)
		add_child(_alert_marker)
	_alert_marker.text = text
	_alert_marker.modulate = color
	_alert_marker.position = Vector3(0.0, 1.8 * _base_scale + 0.6, 0.0)
	_alert_marker.visible = true
	var tween := _alert_marker.create_tween()
	tween.tween_interval(0.7)
	tween.tween_property(_alert_marker, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): if is_instance_valid(_alert_marker): _alert_marker.visible = false)

func _process_alert(_delta: float) -> void:
	_apply_gravity(_delta)
	move_and_slide()
	if state_timer <= 0.0:
		_set_state(AIState.CHASE)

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
	if is_flying:
		var target := player.global_position + Vector3.UP * 3.0
		var to_t := target - global_position
		velocity = to_t.normalized() * move_speed * 0.8
		_face_direction(to_t)
		move_and_slide()
		return
	velocity.x = move_toward(velocity.x, dir.x * move_speed, 18.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * move_speed, 18.0 * delta)
	_face_direction(dir)
	_apply_gravity(delta)
	move_and_slide()

func _start_telegraph() -> void:
	_set_state(AIState.TELEGRAPH)
	_attack_done = false
	_show_alert_marker("!", Color(1.0, 0.3, 0.25))
	EventBus.enemy_telegraph.emit(self, telegraph_time)
	AudioManager.play_sfx("enemy_telegraph", global_position)

func _process_telegraph(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_apply_gravity(delta)
	move_and_slide()
	if state_timer >= telegraph_time:
		_set_state(AIState.ATTACK)
		_perform_attack()
		attack_timer = attack_cooldown
		_set_state(AIState.RECOVER)

func _process_attack_state(_delta: float) -> void:
	pass

func _process_recover(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_apply_gravity(delta)
	move_and_slide()
	if state_timer >= 0.5:
		if randf() < 0.15 and hp < max_hp * 0.3:
			_set_state(AIState.RETREAT)
		else:
			_set_state(AIState.CHASE)

func _process_retreat(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		_enter_patrol()
		return
	var away := global_position - player.global_position
	away.y = 0.0
	if away.length() > 12.0 or state_timer > 3.0:
		_set_state(AIState.CHASE)
		return
	var dir := away.normalized() if away.length() > 0.05 else Vector3.FORWARD
	velocity.x = dir.x * move_speed * 0.9
	velocity.z = dir.z * move_speed * 0.9
	_face_direction(dir)
	_apply_gravity(delta)
	move_and_slide()

func _process_return(delta: float) -> void:
	var to_home := home_pos - global_position
	to_home.y = 0.0
	if to_home.length() < 1.5:
		hp = max_hp
		_enter_patrol()
		return
	var dir := to_home.normalized()
	velocity.x = dir.x * move_speed * 0.7
	velocity.z = dir.z * move_speed * 0.7
	_face_direction(dir)
	_apply_gravity(delta)
	move_and_slide()
	# 回巢途中若再次被看见则重新追击
	if player != null and is_instance_valid(player) and global_position.distance_to(player.global_position) < detect_range:
		_set_state(AIState.CHASE)

# ---------------- 受击与死亡 ----------------

func is_alive() -> bool:
	return state != AIState.DEAD

func take_damage(amount: float, is_crit: bool = false, attacker_pos: Vector3 = Vector3.ZERO, attacker: Node = null) -> void:
	if state == AIState.DEAD:
		return
	if _blocks_from_front(attacker_pos):
		# 正面格挡：伤害大减并弹开
		_show_alert_marker("格挡", Color(0.7, 0.9, 1.0))
		AudioManager.play_sfx("enemy_block", global_position)
		CombatUtils.spawn_hit_spark(get_tree().current_scene, global_position + Vector3.UP * 1.0, Color(0.8, 0.9, 1.0))
		if attacker is Node3D:
			knockback = (global_position - (attacker as Node3D).global_position).normalized() * 4.0
		return
	_on_damaged(amount, is_crit, attacker_pos, attacker)
	hp -= amount
	_aggro_timer = 12.0
	_show_damage_number(amount, is_crit)
	CombatUtils.spawn_hit_spark(get_tree().current_scene, global_position + Vector3.UP * _base_scale * 0.7, Color(1.0, 0.92, 0.6) if not is_crit else Color(1.0, 0.65, 0.25))
	if attacker_pos != Vector3.ZERO:
		var push := global_position - attacker_pos
		push.y = 0.0
		if push.length() > 0.01:
			knockback = push.normalized() * (3.0 if not is_boss else 0.5)
	if state == AIState.PATROL or state == AIState.RETURN:
		_on_alerted()
		_set_state(AIState.CHASE)
	if hp <= 0.0:
		_die()

func _show_damage_number(amount: float, is_crit: bool) -> void:
	CombatUtils.spawn_damage_number(get_tree().current_scene, global_position + Vector3.UP * (_base_scale * 1.2 + 0.3), amount, is_crit)

func on_parried() -> void:
	if state == AIState.DEAD:
		return
	_stun_timer = 2.0
	_set_state(AIState.STUNNED)
	_show_alert_marker("失衡！", Color(1.0, 0.75, 0.2))

func _die() -> void:
	if _death_processed:
		return
	_death_processed = true
	_set_state(AIState.DEAD)
	velocity = Vector3.ZERO
	remove_from_group("enemies")
	_on_death_extra()
	var info := {
		"monster_id": monster_id,
		"name": display_name,
		"exp": exp_reward,
		"gold": gold_reward,
		"drops": data.get("drops", []),
		"position": global_position,
	}
	EventBus.enemy_killed.emit(self, info)
	AudioManager.play_sfx("enemy_die", global_position)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation:x", deg_to_rad(80.0), 0.35)
	tween.chain().tween_callback(queue_free)
