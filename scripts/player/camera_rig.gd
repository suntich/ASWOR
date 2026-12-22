extends Node3D
## 第三人称平滑跟随镜头（支持 SpringArm3D 碰撞避让、鼠标/触屏/右摇杆旋转、镜头震动与目标锁定）

@export var min_pitch: float = -60.0
@export var max_pitch: float = 25.0
@export var mouse_sensitivity: float = 0.0045

@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D

var _is_right_dragging: bool = false
var _pitch: float = -10.0
var _shake_amount: float = 0.0
var _shake_time: float = 0.0
var _lock_target: Node3D = null
var _joystick_look: Vector2 = Vector2.ZERO
var _shake_offset: Vector3 = Vector3.ZERO

func _ready() -> void:
	EventBus.touch_camera_dragged.connect(_on_touch_camera_dragged)
	EventBus.camera_shake_requested.connect(_on_shake_requested)
	_apply_pitch()
	if _camera:
		_camera.fov = SettingsManager.camera_fov

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_right_dragging = mb.pressed
	elif event is InputEventMouseMotion and _is_right_dragging:
		var mm := event as InputEventMouseMotion
		_rotate_camera(mm.relative * mouse_sensitivity)
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_TAB:
		toggle_lock_on()

func _process(delta: float) -> void:
	# 右摇杆旋转镜头
	var look := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if look.length() > 0.15:
		_rotate_camera(look * 120.0 * delta)
	if _lock_target != null:
		if not is_instance_valid(_lock_target):
			_clear_lock()
		else:
			var to_target := _lock_target.global_position - global_position
			var yaw := atan2(-to_target.x, -to_target.z)
			rotation.y = lerp_angle(rotation.y, yaw, 8.0 * delta)
	# 镜头震动
	if _shake_amount > 0.001:
		_shake_time += delta * 45.0
		_shake_offset = Vector3(sin(_shake_time * 1.7), cos(_shake_time * 2.3), 0.0) * _shake_amount * 0.12
		_shake_amount = lerpf(_shake_amount, 0.0, 8.0 * delta)
	else:
		_shake_offset = _shake_offset.lerp(Vector3.ZERO, 12.0 * delta)
		_shake_amount = 0.0
	if _camera:
		_camera.position = _shake_offset

func _on_shake_requested(amount: float) -> void:
	if SettingsManager.vibration_enabled:
		_shake_amount = maxf(_shake_amount, amount)

func _on_touch_camera_dragged(relative: Vector2) -> void:
	if _lock_target != null:
		return
	_rotate_camera(relative * SettingsManager.camera_sensitivity)

func _rotate_camera(delta_angles: Vector2) -> void:
	if _lock_target != null:
		return
	rotation.y -= delta_angles.x
	_pitch = clampf(_pitch - rad_to_deg(delta_angles.y), min_pitch, max_pitch)
	_apply_pitch()

func _apply_pitch() -> void:
	if _spring_arm:
		_spring_arm.rotation.x = deg_to_rad(_pitch)

func toggle_lock_on() -> void:
	if _lock_target != null:
		_clear_lock()
		return
	var best: Node3D = null
	var best_dist := 18.0
	var origin: Vector3 = (get_parent() as Node3D).global_position if get_parent() is Node3D else global_position
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node3D):
			continue
		if enemy.has_method("is_alive") and not enemy.is_alive():
			continue
		var d := (enemy as Node3D).global_position.distance_to(origin)
		if d < best_dist:
			best_dist = d
			best = enemy
	if best:
		_lock_target = best
		EventBus.set_meta("lock_target", best)
		EventBus.lock_target_changed.emit(best)
		EventBus.notify.emit("已锁定目标")

func _clear_lock() -> void:
	_lock_target = null
	EventBus.set_meta("lock_target", null)
	EventBus.lock_target_changed.emit(null)

func get_camera() -> Camera3D:
	return _camera

func set_camera_distance(dist: float) -> void:
	if _spring_arm:
		_spring_arm.spring_length = dist
