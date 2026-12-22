extends Node
## 运行时补充输入映射（避免手改 project.godot 的序列化事件），支持键鼠调试与手柄。

func _ready() -> void:
	_add_key("heavy_attack", KEY_R)
	_add_key("block", KEY_F)
	_add_key("aim", KEY_V)
	_add_key("lock_on", KEY_TAB)
	_add_key("switch_weapon", KEY_B)
	_add_joy_button("heavy_attack", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("block", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button("aim", JOY_BUTTON_DPAD_UP)
	_add_joy_button("lock_on", JOY_BUTTON_RIGHT_STICK)

func _add_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == keycode:
			return
	var e := InputEventKey.new()
	e.physical_keycode = keycode
	InputMap.action_add_event(action, e)

func _add_joy_button(action: String, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == button:
			return
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)
