extends Control
## 轻量级虚拟摇杆组件（支持多点触控与鼠标调试）

@export var max_radius: float = 64.0
@export var deadzone: float = 0.08

var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO

func _draw() -> void:
	var center := size * 0.5
	# 外环（半透明羊皮纸白）
	draw_arc(center, max_radius, 0.0, TAU, 48, Color(1.0, 0.98, 0.92, 0.45), 3.0)
	draw_circle(center, max_radius, Color(0.12, 0.16, 0.22, 0.22))
	# 内摇杆头
	draw_circle(center + _knob_offset, 24.0, Color(0.98, 0.94, 0.84, 0.65))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _touch_index == -1:
			_touch_index = st.index
			_origin = size * 0.5
			_update_knob(st.position)
		elif not st.pressed and st.index == _touch_index:
			_reset_knob()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			_update_knob(sd.position)

func _update_knob(pos: Vector2) -> void:
	var delta := pos - _origin
	var dist := delta.length()
	if dist > max_radius:
		delta = delta / dist * max_radius
	_knob_offset = delta
	var norm := delta / max_radius
	if norm.length() < deadzone:
		norm = Vector2.ZERO
	EventBus.touch_move_changed.emit(norm)
	queue_redraw()

func _reset_knob() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	EventBus.touch_move_changed.emit(Vector2.ZERO)
	queue_redraw()
