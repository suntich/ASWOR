class_name PlayerController
extends CharacterBody3D
## 第三人称角色控制器（M1 版本）
## 支持待机、行走、奔跑、跳跃、翻滚，兼容键盘/鼠标/手柄与手机虚拟摇杆。

enum State { IDLE, MOVE, JUMP, FALL, DODGE }

@export var walk_speed: float = 5.5
@export var sprint_speed: float = 9.2
@export var dodge_speed: float = 12.5
@export var jump_velocity: float = 6.8
@export var rotation_speed: float = 10.0

@export var max_hp: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 22.0
@export var sprint_stamina_cost: float = 16.0
@export var dodge_stamina_cost: float = 22.0

var hp: float = 100.0
var stamina: float = 100.0
var current_state: State = State.IDLE
var input_enabled: bool = true

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _touch_move: Vector2 = Vector2.ZERO
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _cape_time: float = 0.0

@onready var _visual_root: Node3D = $VisualRoot
@onready var _cape: MeshInstance3D = $VisualRoot/Cape
@onready var _camera_rig: Node3D = $CameraRig

func _ready() -> void:
	hp = max_hp
	stamina = max_stamina
	EventBus.touch_move_changed.connect(_on_touch_move_changed)
	EventBus.player_action_requested.connect(_on_action_requested)
	EventBus.player_hp_changed.emit(hp, max_hp)
	EventBus.player_stamina_changed.emit(stamina, max_stamina)

func _physics_process(delta: float) -> void:
	_update_stamina(delta)
	_animate_cape(delta)

	if not input_enabled:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= _gravity * delta
		move_and_slide()
		return

	if current_state == State.DODGE:
		_process_dodge(delta)
		return

	# 重力
	if not is_on_floor():
		velocity.y -= _gravity * delta
		if velocity.y < 0.0:
			current_state = State.FALL
	else:
		if Input.is_action_just_pressed("jump"):
			_do_jump()

	# 读取移动输入（键盘/手柄 + 虚拟摇杆）
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if _touch_move.length() > 0.05:
		input_vec = _touch_move

	# 闪避
	if Input.is_action_just_pressed("dodge") and is_on_floor():
		_do_dodge(input_vec)
		return

	# 计算相对于镜头朝向的移动方向
	var cam_yaw: float = _camera_rig.rotation.y if _camera_rig else 0.0
	var move_dir := Vector3(input_vec.x, 0.0, input_vec.y).rotated(Vector3.UP, cam_yaw)
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()
		var sprinting := Input.is_action_pressed("sprint") and stamina > 1.0
		var target_speed := sprint_speed if sprinting else walk_speed
		if sprinting and is_on_floor():
			stamina = maxf(0.0, stamina - sprint_stamina_cost * delta)

		velocity.x = move_toward(velocity.x, move_dir.x * target_speed, 28.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * target_speed, 28.0 * delta)

		var target_angle := atan2(-move_dir.x, -move_dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_angle, rotation_speed * delta)
		if is_on_floor():
			current_state = State.MOVE
	else:
		velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
		if is_on_floor():
			current_state = State.IDLE

	move_and_slide()

func _do_jump() -> void:
	if is_on_floor() and current_state != State.DODGE:
		velocity.y = jump_velocity
		current_state = State.JUMP
		AudioManager.play_sfx("jump", global_position)

func _do_dodge(input_vec: Vector2) -> void:
	if stamina < dodge_stamina_cost:
		return
	stamina -= dodge_stamina_cost
	current_state = State.DODGE
	_dodge_timer = 0.28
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

func _update_stamina(delta: float) -> void:
	var prev := stamina
	if current_state != State.DODGE and not (Input.is_action_pressed("sprint") and velocity.length() > 1.0):
		stamina = minf(max_stamina, stamina + stamina_regen * delta)
	if absf(stamina - prev) > 0.05:
		EventBus.player_stamina_changed.emit(stamina, max_stamina)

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
	if not input_enabled:
		return
	match action_name:
		"jump":
			_do_jump()
		"dodge":
			if is_on_floor():
				_do_dodge(_touch_move)
		"attack":
			# M3 实现三连击与命中判定
			AudioManager.play_sfx("sword_swing", global_position)
		"interact":
			pass
		"skill":
			pass
