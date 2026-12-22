extends CanvasLayer
## 手机优先 HUD 控制器：管理血条、体力条、触控按钮、右侧镜头滑动与小地图占位

@onready var _hp_bar: ProgressBar = $MarginTopLeft/VBox/HPBar
@onready var _stamina_bar: ProgressBar = $MarginTopLeft/VBox/StaminaBar
@onready var _camera_pad: Control = $CameraDragPad
@onready var _controls_root: Control = $ControlsRoot

var _cam_touch_index: int = -1

func _ready() -> void:
	EventBus.player_hp_changed.connect(_on_hp_changed)
	EventBus.player_stamina_changed.connect(_on_stamina_changed)
	_apply_opacity()
	_camera_pad.gui_input.connect(_on_camera_pad_input)

func _apply_opacity() -> void:
	if _controls_root:
		_controls_root.modulate.a = SettingsManager.hud_opacity

func _on_hp_changed(current: float, maximum: float) -> void:
	if _hp_bar:
		_hp_bar.max_value = maximum
		_hp_bar.value = current

func _on_stamina_changed(current: float, maximum: float) -> void:
	if _stamina_bar:
		_stamina_bar.max_value = maximum
		_stamina_bar.value = current

func _on_camera_pad_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _cam_touch_index == -1:
			_cam_touch_index = st.index
		elif not st.pressed and st.index == _cam_touch_index:
			_cam_touch_index = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _cam_touch_index:
			EventBus.touch_camera_dragged.emit(sd.relative)

func _on_attack_pressed() -> void:
	EventBus.player_action_requested.emit("attack")

func _on_dodge_pressed() -> void:
	EventBus.player_action_requested.emit("dodge")

func _on_jump_pressed() -> void:
	EventBus.player_action_requested.emit("jump")

func _on_interact_pressed() -> void:
	EventBus.player_action_requested.emit("interact")

func _on_skill_pressed() -> void:
	EventBus.player_action_requested.emit("skill")

func _on_heavy_pressed() -> void:
	EventBus.player_action_requested.emit("heavy")

func _on_block_pressed() -> void:
	EventBus.player_action_requested.emit("block")

func _on_aim_pressed() -> void:
	EventBus.player_action_requested.emit("aim")

func _on_bag_pressed() -> void:
	EventBus.player_action_requested.emit("backpack")

func _on_settings_pressed() -> void:
	EventBus.player_action_requested.emit("settings")

func _on_ride_pressed() -> void:
	EventBus.player_action_requested.emit("ride")

func _on_glide_pressed() -> void:
	EventBus.player_action_requested.emit("glide")

func _on_climb_pressed() -> void:
	EventBus.player_action_requested.emit("climb")

func _on_lock_pressed() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and is_instance_valid(player):
		var rig := player.get_node_or_null("CameraRig")
		if rig and rig.has_method("toggle_lock_on"):
			rig.toggle_lock_on()
