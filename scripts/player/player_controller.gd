class_name PlayerController
extends CharacterBody3D
## 第三人称角色控制器（M3 战斗版）
## 状态机：待机 / 移动 / 跳跃 / 下落 / 翻滚 / 三连击 / 蓄力重击 / 格挡 / 瞄准射箭 / 受击 / 死亡
## 支持键盘鼠标、手柄与手机虚拟摇杆；攻击含顿帧、震屏、命中粒子、完美闪避子弹时间与伤害数字。

enum State { IDLE, MOVE, JUMP, FALL, DODGE, ATTACK, HEAVY, BLOCK, AIM, HIT, DEAD }

signal health_depleted()

@export var walk_speed: float = 5.5
@export var sprint_speed: float = 9.2
@export var dodge_speed: float = 13.0
@export var jump_velocity: float = 6.8
@export var rotation_speed: float = 12.0

@export var max_hp: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 24.0
@export var sprint_stamina_cost: float = 15.0
@export var dodge_stamina_cost: float = 20.0
@export var base_attack: float = 10.0
@export var base_defense: float = 4.0
@export var base_crit: float = 0.12
@export var crit_multiplier: float = 1.8

var hp: float = 100.0
var stamina: float = 100.0
var current_state: State = State.IDLE
var input_enabled: bool = true

# 武器与战斗
var weapon_id: String = "longsword"
var weapon_data: Dictionary = {}
var attack_chain: int = 0
var combo_timer: float = 0.0
var attack_timer: float = 0.0
var attack_duration: float = 0.36
var attack_hit_done: bool = false
var attack_damage_mult: float = 1.0
var heavy_charge: float = 0.0
var special_cooldown: float = 0.0
var invulnerable: bool = false
var _invuln_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _dodge_can_trigger_slowmo: bool = false
var _hit_timer: float = 0.0
var _block_timer: float = 0.0
var _touch_block_hold: float = 0.0
var _poison_timer: float = 0.0
var _poison_dps: float = 0.0
var _slow_timer: float = 0.0
var _aim_dir: Vector3 = Vector3.FORWARD

# 成长属性
var level: int = 1
var exp: int = 0
var exp_next: int = 80
var bonus_attack: float = 0.0
var bonus_defense: float = 0.0
var bonus_hp: float = 0.0
var bonus_stamina: float = 0.0
var bonus_crit: float = 0.0
var equip_bonus_defense: float = 0.0
var equip_bonus_attack: float = 0.0
var equip_bonus_stamina: float = 0.0
var equip_bonus_crit: float = 0.0
var equip_bonus_hp: float = 0.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _touch_move: Vector2 = Vector2.ZERO
var _cape_time: float = 0.0
var _footstep_timer: float = 0.0

@onready var _visual_root: Node3D = $VisualRoot
@onready var _cape: MeshInstance3D = $VisualRoot/Cape
@onready var _camera_rig: Node3D = $CameraRig
@onready var _weapon_pivot: Node3D = $VisualRoot/WeaponPivot
@onready var _weapon_visual: WeaponVisual = $VisualRoot/WeaponPivot/WeaponVisual

func _ready() -> void:
	hp = max_hp
	stamina = max_stamina
	EventBus.touch_move_changed.connect(_on_touch_move_changed)
	EventBus.player_action_requested.connect(_on_action_requested)
	EventBus.weapon_changed.connect(_on_weapon_changed)
	equip_weapon("longsword")
	_emit_vitals()

func _emit_vitals() -> void:
	EventBus.player_hp_changed.emit(hp, max_hp + bonus_hp)
	EventBus.player_stamina_changed.emit(stamina, max_stamina + bonus_stamina)

# ---------------- 属性与武器 ----------------

func get_max_hp() -> float:
	return max_hp + bonus_hp + equip_bonus_hp

func get_max_stamina() -> float:
	return max_stamina + bonus_stamina + equip_bonus_stamina

func get_attack() -> float:
	return base_attack + bonus_attack + equip_bonus_attack

func get_defense() -> float:
	return base_defense + bonus_defense + equip_bonus_defense

func get_crit_chance() -> float:
	return base_crit + bonus_crit + equip_bonus_crit

func equip_weapon(id: String) -> void:
	if not GameData.weapons.has(id):
		id = "longsword"
	weapon_id = id
	weapon_data = GameData.weapons.get(id, {})
	attack_chain = 0
	if _weapon_visual:
		_weapon_visual.set_weapon(id)
	EventBus.weapon_changed.emit(weapon_id)

func refresh_equipment_stats() -> void:
	hp = minf(hp, get_max_hp())
	stamina = minf(stamina, get_max_stamina())
	_emit_vitals()

func _on_weapon_changed(weapon_id_arg: String) -> void:
	if weapon_id_arg != weapon_id:
		equip_weapon(weapon_id_arg)

func _weapon_stat(key: String, default_val: Variant) -> Variant:
	return weapon_data.get(key, default_val)

# ---------------- 主循环 ----------------

func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_animate_cape(delta)

	if current_state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= _gravity * delta
		move_and_slide()
		return

	if not input_enabled:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= _gravity * delta
		move_and_slide()
		return

	match current_state:
		State.DODGE:
			_process_dodge(delta)
			return
		State.ATTACK:
			_process_attack(delta)
			return
		State.HEAVY:
			_process_heavy(delta)
			return
		State.HIT:
			_process_hit(delta)
			return
		State.BLOCK:
			_process_block(delta)
			return
		State.AIM:
			_process_aim(delta)
			return

	# 重力
	if not is_on_floor():
		velocity.y -= _gravity * delta
		if velocity.y < 0.0 and current_state != State.JUMP:
			current_state = State.FALL
	else:
		if Input.is_action_just_pressed("jump"):
			_do_jump()

	# 移动输入
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if _touch_move.length() > 0.05:
		input_vec = _touch_move

	# 动作按键
	if Input.is_action_just_pressed("dodge") and is_on_floor():
		_do_dodge(input_vec)
		return
	if Input.is_action_just_pressed("attack") and _can_start_action():
		_do_attack(input_vec)
		return
	if Input.is_action_just_pressed("heavy_attack") and _can_start_action():
		_do_heavy_start(input_vec)
		return
	if Input.is_action_just_pressed("block") and _weapon_stat("block", false) and is_on_floor():
		_do_block_start()
		return
	if Input.is_action_just_pressed("aim") and _weapon_stat("ranged", false):
		_do_aim_start()
		return
	if Input.is_action_just_pressed("skill"):
		_do_special()
		return
	if Input.is_action_just_pressed("switch_weapon"):
		_cycle_weapon()

	# 计算相对于镜头朝向的移动方向
	var cam_yaw: float = _camera_rig.rotation.y if _camera_rig else 0.0
	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y).rotated(Vector3.UP, cam_yaw)
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()
		var sprinting := Input.is_action_pressed("sprint") and stamina > 1.0
		var target_speed := sprint_speed if sprinting else walk_speed
		if _slow_timer > 0.0:
			target_speed *= 0.55
		if sprinting and is_on_floor():
			stamina = maxf(0.0, stamina - sprint_stamina_cost * delta)
			EventBus.player_stamina_changed.emit(stamina, get_max_stamina())

		velocity.x = move_toward(velocity.x, move_dir.x * target_speed, 28.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * target_speed, 28.0 * delta)

		var target_angle := atan2(-move_dir.x, -move_dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_angle, rotation_speed * delta)
		if is_on_floor():
			current_state = State.MOVE
			_footstep_timer -= delta
			if _footstep_timer <= 0.0:
				_footstep_timer = 0.42 if not sprinting else 0.3
				AudioManager.play_sfx("footstep", global_position)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
		if is_on_floor():
			current_state = State.IDLE

	move_and_slide()

func _tick_timers(delta: float) -> void:
	combo_timer = maxf(0.0, combo_timer - delta)
	special_cooldown = maxf(0.0, special_cooldown - delta)
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
		if _invuln_timer <= 0.0:
			invulnerable = false
	if _block_timer > 0.0:
		_block_timer -= delta
	if _slow_timer > 0.0:
		_slow_timer -= delta
	if _poison_timer > 0.0:
		_poison_timer -= delta
		_apply_damage(_poison_dps * delta, false, "毒")
	if combo_timer <= 0.0 and current_state != State.ATTACK and current_state != State.HEAVY:
		attack_chain = 0

	# 体力恢复
	var sprinting := Input.is_action_pressed("sprint") and velocity.length() > 1.0 and current_state in [State.MOVE, State.IDLE, State.JUMP, State.FALL]
	if current_state != State.DODGE and current_state != State.BLOCK and not sprinting:
		var prev := stamina
		stamina = minf(get_max_stamina(), stamina + stamina_regen * delta)
		if absf(stamina - prev) > 0.05:
			EventBus.player_stamina_changed.emit(stamina, get_max_stamina())

func _can_start_action() -> bool:
	return current_state in [State.IDLE, State.MOVE, State.JUMP, State.FALL]

func _cycle_weapon() -> void:
	var ids := GameData.weapons.keys()
	if ids.is_empty():
		return
	var idx := ids.find(weapon_id)
	idx = (idx + 1) % ids.size()
	equip_weapon(ids[idx])
	EventBus.notify.emit("切换武器：" + str(weapon_data.get("name", weapon_id)))

# ---------------- 移动动作 ----------------

func _do_jump() -> void:
	if is_on_floor() and current_state != State.DODGE:
		velocity.y = jump_velocity
		current_state = State.JUMP
		AudioManager.play_sfx("jump", global_position)

func _do_dodge(input_vec: Vector2) -> void:
	if stamina < dodge_stamina_cost:
		return
	stamina -= dodge_stamina_cost
	EventBus.player_stamina_changed.emit(stamina, get_max_stamina())
	current_state = State.DODGE
	_dodge_timer = 0.3
	invulnerable = true
	_invuln_timer = 0.34
	_dodge_can_trigger_slowmo = true
	var cam_yaw: float = _camera_rig.rotation.y if _camera_rig else 0.0
	if input_vec.length() > 0.1:
		_dodge_dir = Vector3(input_vec.x, 0.0, input_vec.y).rotated(Vector3.UP, cam_yaw).normalized()
	else:
		_dodge_dir = -_visual_root.global_transform.basis.z.normalized()
	var target_angle := atan2(-_dodge_dir.x, -_dodge_dir.z)
	_visual_root.rotation.y = target_angle
	AudioManager.play_sfx("dodge", global_position)

func _process_dodge(delta: float) -> void:
	_dodge_timer -= delta
	velocity.x = _dodge_dir.x * dodge_speed
	velocity.z = _dodge_dir.z * dodge_speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	if _dodge_timer <= 0.0:
		current_state = State.IDLE
		_dodge_can_trigger_slowmo = false

# ---------------- 攻击 ----------------

func _do_attack(input_vec: Vector2) -> void:
	var combo: Array = _weapon_stat("combo", [1.0])
	var speed := float(_weapon_stat("attack_speed", 1.0))
	attack_duration = 0.36 / maxf(speed, 0.2)
	attack_hit_done = false
	attack_damage_mult = float(combo[min(attack_chain, combo.size() - 1)])
	current_state = State.ATTACK
	attack_timer = attack_duration
	combo_timer = 0.85
	_face_attack_dir(input_vec)
	AudioManager.play_sfx("sword_swing", global_position)

func _face_attack_dir(input_vec: Vector2) -> void:
	var cam_yaw: float = _camera_rig.rotation.y if _camera_rig else 0.0
	var dir := -_visual_root.global_transform.basis.z
	if input_vec.length() > 0.1:
		dir = Vector3(input_vec.x, 0.0, input_vec.y).rotated(Vector3.UP, cam_yaw).normalized()
	elif EventBus.get_meta("lock_target", null) != null:
		var tgt: Node3D = EventBus.get_meta("lock_target")
		if is_instance_valid(tgt):
			dir = tgt.global_position - global_position
			dir.y = 0.0
			if dir.length() > 0.01:
				dir = dir.normalized()
	if dir.length() > 0.01:
		_visual_root.rotation.y = atan2(-dir.x, -dir.z)

func _process_attack(delta: float) -> void:
	attack_timer -= delta
	var elapsed := attack_duration - attack_timer
	# 前冲少许
	var forward := -_visual_root.global_transform.basis.z
	velocity.x = forward.x * 1.8
	velocity.z = forward.z * 1.8
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()

	# 武器挥砍动画（视觉）
	if _weapon_pivot:
		var swing := clampf(elapsed / attack_duration, 0.0, 1.0)
		var dir_sign := 1.0 if attack_chain % 2 == 0 else -1.0
		_weapon_pivot.rotation.y = lerp_angle(deg_to_rad(55.0 * dir_sign), deg_to_rad(-65.0 * dir_sign), swing)
		_weapon_pivot.rotation.x = deg_to_rad(-35.0) + sin(swing * PI) * deg_to_rad(-35.0)

	if not attack_hit_done and elapsed >= attack_duration * 0.3:
		attack_hit_done = true
		_resolve_melee_hit(attack_damage_mult)

	if attack_timer <= 0.0:
		attack_chain = (attack_chain + 1) % maxi(1, (_weapon_stat("combo", [1.0]) as Array).size())
		current_state = State.IDLE
		_reset_weapon_pose()

func _resolve_melee_hit(mult: float) -> void:
	if _weapon_stat("ranged", false):
		_shoot_arrow(1.0, 1)
		return
	var base := float(_weapon_stat("damage", 18.0)) + get_attack()
	var reach := float(_weapon_stat("range", 2.9))
	var half_angle := float(_weapon_stat("arc_deg", 110.0)) * 0.5
	var forward := -_visual_root.global_transform.basis.z
	var hit_any := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var epos: Vector3 = (enemy as Node3D).global_position
		if CombatUtils.in_arc(global_position, forward, epos, reach + 0.4, half_angle):
			var is_crit := CombatUtils.roll_crit(get_crit_chance())
			var dmg := CombatUtils.compute_damage(base, 0.0, float(enemy.get("defense")), crit_multiplier, is_crit, mult)
			enemy.take_damage(dmg, is_crit, global_position, self)
			hit_any = true
			EventBus.damage_dealt.emit(enemy, dmg, is_crit)
	if hit_any:
		TimeFx.hit_stop(0.055)
		EventBus.camera_shake_requested.emit(0.22)
		AudioManager.play_sfx("hit", global_position)
		CombatUtils.spawn_hit_spark(get_tree().current_scene, global_position + forward * 1.5 + Vector3.UP * 1.2)
	else:
		AudioManager.play_sfx("sword_swing", global_position)

func _do_heavy_start(input_vec: Vector2) -> void:
	heavy_charge = 0.0
	current_state = State.HEAVY
	_face_attack_dir(input_vec)
	AudioManager.play_sfx("charge", global_position)

func _process_heavy(delta: float) -> void:
	var charge_time := float(_weapon_stat("heavy_charge_time", 0.9))
	heavy_charge += delta
	velocity.x = 0.0
	velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	if _weapon_pivot:
		_weapon_pivot.rotation.x = deg_to_rad(-70.0) * clampf(heavy_charge / charge_time, 0.0, 1.0)
		_weapon_pivot.rotation.y = 0.0

	if (not Input.is_action_pressed("heavy_attack") and heavy_charge > 0.15) or heavy_charge >= charge_time + 0.25:
		_release_heavy()

func _release_heavy() -> void:
	var charge_time := float(_weapon_stat("heavy_charge_time", 0.9))
	var ratio := clampf(heavy_charge / charge_time, 0.25, 1.0)
	var stamina_cost := float(_weapon_stat("heavy_stamina", 18.0)) * ratio
	if stamina < stamina_cost:
		current_state = State.IDLE
		_reset_weapon_pose()
		return
	stamina -= stamina_cost
	EventBus.player_stamina_changed.emit(stamina, get_max_stamina())
	var base := float(_weapon_stat("heavy_damage", 36.0)) + get_attack()
	var mult := 0.7 + 0.6 * ratio
	var forward := -_visual_root.global_transform.basis.z
	if _weapon_stat("ranged", false):
		_shoot_arrow(mult, 1)
		AudioManager.play_sfx("bow", global_position)
	else:
		var reach := float(_weapon_stat("range", 2.9)) + 0.6
		var half_angle := minf(80.0, float(_weapon_stat("arc_deg", 110.0)) * 0.5 + 25.0)
		var hit_any := false
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
				continue
			if CombatUtils.in_arc(global_position, forward, (enemy as Node3D).global_position, reach, half_angle):
				var is_crit := CombatUtils.roll_crit(get_crit_chance())
				var dmg := CombatUtils.compute_damage(base, 0.0, float(enemy.get("defense")), crit_multiplier, is_crit, mult)
				enemy.take_damage(dmg, is_crit, global_position, self)
				hit_any = true
				EventBus.damage_dealt.emit(enemy, dmg, is_crit)
		if hit_any:
			TimeFx.hit_stop(0.08)
			EventBus.camera_shake_requested.emit(0.4)
			CombatUtils.spawn_hit_spark(get_tree().current_scene, global_position + forward * 1.6 + Vector3.UP * 1.0, Color(1.0, 0.7, 0.3))
		AudioManager.play_sfx("heavy_swing", global_position)
	current_state = State.IDLE
	_reset_weapon_pose()

func _reset_weapon_pose() -> void:
	if _weapon_pivot:
		_weapon_pivot.rotation = Vector3.ZERO

# ---------------- 格挡与弹反 ----------------

func _do_block_start(touch_mode: bool = false) -> void:
	current_state = State.BLOCK
	_block_timer = 0.0
	_touch_block_hold = 0.85 if touch_mode else 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	AudioManager.play_sfx("block", global_position)

func _process_block(delta: float) -> void:
	_block_timer += delta
	_touch_block_hold = maxf(0.0, _touch_block_hold - delta)
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	if (not Input.is_action_pressed("block") and _touch_block_hold <= 0.0) or _block_timer > 1.5:
		current_state = State.IDLE

# ---------------- 瞄准与射箭 ----------------

func _do_aim_start() -> void:
	current_state = State.AIM
	_aim_dir = -_visual_root.global_transform.basis.z
	AudioManager.play_sfx("bow_draw", global_position)

func _process_aim(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	var cam_yaw: float = _camera_rig.rotation.y if _camera_rig else 0.0
	var look_dir := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, cam_yaw)
	_visual_root.rotation.y = atan2(-look_dir.x, -look_dir.z)
	_aim_dir = look_dir
	if Input.is_action_just_pressed("attack"):
		_shoot_arrow(1.0, 1)
		current_state = State.IDLE
		return
	if not Input.is_action_pressed("aim") and not Input.is_action_pressed("block"):
		# 触屏没有持续按住概念：2 秒后自动退出瞄准并允许点击攻击
		if _block_timer <= 0.0:
			_block_timer = 0.01
		_block_timer += delta
		if _block_timer > 2.0:
			_block_timer = 0.0
			current_state = State.IDLE

func _shoot_arrow(mult: float, count: int) -> void:
	var base := float(_weapon_stat("damage", 16.0)) + get_attack()
	var origin := global_position + Vector3.UP * 1.4 + (-_visual_root.global_transform.basis.z) * 0.6
	var target_pos := origin + (-_visual_root.global_transform.basis.z) * 30.0
	var lock_target: Variant = EventBus.get_meta("lock_target", null)
	if lock_target != null and is_instance_valid(lock_target):
		target_pos = (lock_target as Node3D).global_position + Vector3.UP * 0.8
	for i in range(count):
		var spread := 0.0 if count == 1 else (float(i) - float(count - 1) * 0.5) * 0.12
		var dir := (target_pos - origin).normalized().rotated(Vector3.UP, spread)
		var arrow := ArrowProjectile.new()
		arrow.setup(origin, dir, base * mult, get_crit_chance(), self, float(_weapon_stat("range", 48.0)))
		get_tree().current_scene.add_child(arrow)
	AudioManager.play_sfx("bow", global_position)

# ---------------- 技能 ----------------

func _do_special() -> void:
	if special_cooldown > 0.0:
		return
	var cost := float(_weapon_stat("special_stamina", 20.0))
	if stamina < cost:
		EventBus.notify.emit("体力不足")
		return
	stamina -= cost
	EventBus.player_stamina_changed.emit(stamina, get_max_stamina())
	special_cooldown = float(_weapon_stat("special_cooldown", 6.0))
	var special_name := str(_weapon_stat("special_name", "技能"))
	EventBus.notify.emit("释放：" + special_name)
	AudioManager.play_sfx("skill", global_position)
	var special := str(_weapon_stat("special", "whirlwind"))
	var mult := float(_weapon_stat("special_damage", 1.5))
	var base := float(_weapon_stat("damage", 18.0)) + get_attack()
	var forward := -_visual_root.global_transform.basis.z
	var hit_any := false
	match special:
		"whirlwind", "ground_slam", "shield_bash":
			var radius := 4.5 if special != "shield_bash" else 3.0
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
					continue
				var dist: float = (enemy as Node3D).global_position.distance_to(global_position)
				if dist <= radius:
					var is_crit := CombatUtils.roll_crit(get_crit_chance())
					var dmg := CombatUtils.compute_damage(base, 0.0, float(enemy.get("defense")), crit_multiplier, is_crit, mult)
					enemy.take_damage(dmg, is_crit, global_position, self)
					hit_any = true
					EventBus.damage_dealt.emit(enemy, dmg, is_crit)
			_spawn_special_ring(radius)
		"lunge":
			velocity = forward * 14.0
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
					continue
				if CombatUtils.in_arc(global_position, forward, (enemy as Node3D).global_position, 6.0, 35.0):
					var is_crit := CombatUtils.roll_crit(get_crit_chance())
					var dmg := CombatUtils.compute_damage(base, 0.0, float(enemy.get("defense")), crit_multiplier, is_crit, mult)
					enemy.take_damage(dmg, is_crit, global_position, self)
					hit_any = true
					EventBus.damage_dealt.emit(enemy, dmg, is_crit)
		"triple_shot":
			_shoot_arrow(mult, 3)
			hit_any = true
	if hit_any:
		TimeFx.hit_stop(0.07)
		EventBus.camera_shake_requested.emit(0.35)

func _spawn_special_ring(radius: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.25
	torus.outer_radius = radius
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.4, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = global_position + Vector3.UP * 0.25
	get_tree().current_scene.add_child(ring)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.3, 0.3, 1.3), 0.35)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tween.chain().tween_callback(ring.queue_free)

# ---------------- 受击 / 闪避判定 / 死亡 ----------------

func take_damage(amount: float, attacker_pos: Vector3 = Vector3.ZERO, is_projectile: bool = false, is_melee: bool = false) -> void:
	if current_state == State.DEAD or invulnerable:
		if invulnerable and _dodge_can_trigger_slowmo and amount > 0.0:
			# 完美闪避：子弹时间
			_dodge_can_trigger_slowmo = false
			TimeFx.slow_motion(0.35, 1.2)
			EventBus.perfect_dodge.emit()
			EventBus.notify.emit("完美闪避！")
			AudioManager.play_sfx("perfect_dodge", global_position)
		return
	# 格挡与弹反
	if current_state == State.BLOCK and _weapon_stat("block", false):
		var attacker_dir := (attacker_pos - global_position)
		attacker_dir.y = 0.0
		var facing := -_visual_root.global_transform.basis.z
		if attacker_dir.length() > 0.01 and facing.dot(attacker_dir.normalized()) > 0.2:
			if _block_timer <= 0.28 and _weapon_stat("parry", false):
				# 弹反成功：敌人失衡
				EventBus.notify.emit("弹反成功！")
				AudioManager.play_sfx("parry", global_position)
				EventBus.camera_shake_requested.emit(0.3)
				TimeFx.hit_stop(0.07)
				for enemy in get_tree().get_nodes_in_group("enemies"):
					if is_instance_valid(enemy) and enemy.has_method("on_parried"):
						if (enemy as Node3D).global_position.distance_to(global_position) < 4.5:
							enemy.on_parried()
				return
			else:
				amount *= 0.35
				AudioManager.play_sfx("block_hit", global_position)
				EventBus.camera_shake_requested.emit(0.18)
	var def := get_defense()
	var final_dmg := maxf(1.0, amount * (100.0 / (100.0 + def)))
	_apply_damage(final_dmg, true, "")
	if current_state != State.DEAD:
		current_state = State.HIT
		_hit_timer = 0.22
		velocity = (global_position - attacker_pos).normalized() * 5.0 if attacker_pos != Vector3.ZERO else Vector3.ZERO
		velocity.y = 0.0

func _apply_damage(amount: float, show_feedback: bool, status: String) -> void:
	if current_state == State.DEAD:
		return
	hp = maxf(0.0, hp - amount)
	EventBus.player_hp_changed.emit(hp, get_max_hp())
	if show_feedback:
		EventBus.player_damaged.emit(amount)
		EventBus.camera_shake_requested.emit(0.25)
		AudioManager.play_sfx("player_hit", global_position)
		if SettingsManager.vibration_enabled and OS.has_feature("mobile"):
			Input.vibrate_handheld(60)
	if hp <= 0.0:
		_die()

func apply_status(kind: String, duration: float, dps: float = 0.0) -> void:
	match kind:
		"poison":
			_poison_timer = maxf(_poison_timer, duration)
			_poison_dps = maxf(_poison_dps, dps)
			EventBus.notify.emit("中毒！")
		"slow":
			_slow_timer = maxf(_slow_timer, duration)

func heal(amount: float) -> void:
	if current_state == State.DEAD:
		return
	hp = minf(get_max_hp(), hp + amount)
	EventBus.player_hp_changed.emit(hp, get_max_hp())

func restore_stamina(amount: float) -> void:
	stamina = minf(get_max_stamina(), stamina + amount)
	EventBus.player_stamina_changed.emit(stamina, get_max_stamina())

func _process_hit(delta: float) -> void:
	_hit_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()
	if _hit_timer <= 0.0:
		current_state = State.IDLE

func _die() -> void:
	current_state = State.DEAD
	health_depleted.emit()
	EventBus.player_died.emit()
	AudioManager.play_sfx("player_die", global_position)
	if _visual_root:
		_visual_root.rotation.x = deg_to_rad(-85.0)

func revive(pos: Vector3) -> void:
	global_position = pos
	hp = get_max_hp()
	stamina = get_max_stamina()
	_poison_timer = 0.0
	_slow_timer = 0.0
	current_state = State.IDLE
	invulnerable = false
	if _visual_root:
		_visual_root.rotation.x = 0.0
	_emit_vitals()
	EventBus.player_respawned.emit()

func add_exp(amount: int) -> void:
	exp += amount
	EventBus.exp_changed.emit(level, exp, exp_next)
	while exp >= exp_next:
		exp -= exp_next
		level += 1
		exp_next = int(exp_next * 1.25)
		bonus_hp += 12.0
		bonus_stamina += 6.0
		bonus_attack += 2.0
		bonus_defense += 1.0
		hp = get_max_hp()
		stamina = get_max_stamina()
		EventBus.player_level_up.emit(level)
		EventBus.notify.emit("升级！等级 " + str(level))
		_emit_vitals()
	EventBus.exp_changed.emit(level, exp, exp_next)

func _animate_cape(delta: float) -> void:
	if _cape == null:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	_cape_time += delta * (2.5 + speed * 0.9)
	var base_tilt := 0.14 + clampf(speed / sprint_speed, 0.0, 1.0) * 0.42
	_cape.rotation.x = base_tilt + sin(_cape_time) * 0.08

func _on_touch_move_changed(direction: Vector2) -> void:
	_touch_move = direction

func _on_action_requested(action_name: String) -> void:
	if not input_enabled or current_state == State.DEAD:
		return
	match action_name:
		"jump":
			if is_on_floor() and current_state in [State.IDLE, State.MOVE, State.AIM]:
				_do_jump()
		"dodge":
			if is_on_floor() and _can_start_action():
				_do_dodge(_touch_move)
		"attack":
			if _can_start_action():
				_do_attack(_touch_move)
			elif current_state == State.AIM:
				_shoot_arrow(1.0, 1)
		"heavy":
			if _can_start_action():
				# 触屏重击：直接蓄满释放
				_do_heavy_start(_touch_move)
				heavy_charge = float(_weapon_stat("heavy_charge_time", 0.9))
				_release_heavy()
		"block":
			if _weapon_stat("block", false) and current_state in [State.IDLE, State.MOVE]:
				_do_block_start(true)
				_block_timer = 0.0
		"aim":
			if _weapon_stat("ranged", false) and current_state in [State.IDLE, State.MOVE]:
				_do_aim_start()
				_shoot_arrow(1.0, 1)
				current_state = State.IDLE
		"skill":
			if current_state in [State.IDLE, State.MOVE, State.JUMP, State.FALL]:
				_do_special()
		"interact":
			pass
