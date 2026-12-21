extends Node3D
## 第三人称平滑跟随镜头（支持 SpringArm3D 碰撞避让、鼠标拖拽与触屏滑动）

@export var min_pitch: float = -55.0
@export var max_pitch: float = 22.0
@export var mouse_sensitivity: float = 0.0045

@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D

var _is_right_dragging: bool = false
var _pitch: float = -10.0

func _ready() -> void:
	EventBus.touch_camera_dragged.connect(_on_touch_camera_dragged)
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

func _on_touch_camera_dragged(relative: Vector2) -> void:
	_rotate_camera(relative * SettingsManager.camera_sensitivity)

func _rotate_camera(delta_angles: Vector2) -> void:
	rotation.y -= delta_angles.x
	_pitch = clampf(_pitch - rad_to_deg(delta_angles.y), min_pitch, max_pitch)
	_apply_pitch()

func _apply_pitch() -> void:
	if _spring_arm:
		_spring_arm.rotation.x = deg_to_rad(_pitch)

func get_camera() -> Camera3D:
	return _camera
