class_name SettingsUI
extends CanvasLayer
## 设置面板（M8）：画质低/中/高/极致、帧率 30/60、视野、灵敏度、音量、震动、省电模式。
## 简洁玻璃质感，适配手机触控；按 Esc 或齿轮按钮打开。

var _root: Control
var _panel: PanelContainer
var _is_open: bool = false
var _quality_btns: Array[Button] = []
var _fps_btns: Array[Button] = []
var _fov_slider: HSlider
var _sens_slider: HSlider
var _vol_slider: HSlider
var _vib_check: CheckButton
var _power_check: CheckButton
var _fov_label: Label
var _sens_label: Label
var _vol_label: Label

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	EventBus.player_action_requested.connect(_on_action)

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.06, 0.1, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_CENTER)
	margin.offset_left = -320.0
	margin.offset_right = 320.0
	margin.offset_top = -280.0
	margin.offset_bottom = 280.0
	_root.add_child(margin)

	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.15, 0.2, 0.92)
	sb.border_color = Color(0.85, 0.78, 0.6, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(22)
	_panel.add_theme_stylebox_override("panel", sb)
	margin.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "设置"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(110, 44)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	# 画质档位
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 8)
	vbox.add_child(qrow)
	var qlabel := Label.new()
	qlabel.text = "画质档位："
	qlabel.custom_minimum_size = Vector2(130, 0)
	qrow.add_child(qlabel)
	var qnames := ["低", "中", "高", "极致"]
	for i in range(4):
		var b := Button.new()
		b.text = qnames[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(100, 44)
		b.pressed.connect(_on_quality.bind(i))
		qrow.add_child(b)
		_quality_btns.append(b)

	# 帧率
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 8)
	vbox.add_child(frow)
	var flabel := Label.new()
	flabel.text = "帧率上限："
	flabel.custom_minimum_size = Vector2(130, 0)
	frow.add_child(flabel)
	for fps in [30, 60]:
		var b := Button.new()
		b.text = "%d FPS" % fps
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(120, 44)
		b.pressed.connect(_on_fps.bind(fps))
		frow.add_child(b)
		_fps_btns.append(b)

	# 视野
	var fov_row := HBoxContainer.new()
	vbox.add_child(fov_row)
	_fov_label = Label.new()
	_fov_label.custom_minimum_size = Vector2(200, 0)
	fov_row.add_child(_fov_label)
	_fov_slider = HSlider.new()
	_fov_slider.min_value = 50.0
	_fov_slider.max_value = 90.0
	_fov_slider.step = 1.0
	_fov_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fov_slider.value_changed.connect(_on_fov_changed)
	fov_row.add_child(_fov_slider)

	# 灵敏度
	var sens_row := HBoxContainer.new()
	vbox.add_child(sens_row)
	_sens_label = Label.new()
	_sens_label.custom_minimum_size = Vector2(200, 0)
	sens_row.add_child(_sens_label)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.001
	_sens_slider.max_value = 0.015
	_sens_slider.step = 0.0005
	_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sens_slider.value_changed.connect(_on_sens_changed)
	sens_row.add_child(_sens_slider)

	# 音量
	var vol_row := HBoxContainer.new()
	vbox.add_child(vol_row)
	_vol_label = Label.new()
	_vol_label.custom_minimum_size = Vector2(200, 0)
	vol_row.add_child(_vol_label)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.01
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(_on_vol_changed)
	vol_row.add_child(_vol_slider)

	# 震动
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 10)
	vbox.add_child(vrow)
	var vlabel := Label.new()
	vlabel.text = "震动反馈："
	vrow.add_child(vlabel)
	_vib_check = CheckButton.new()
	_vib_check.toggled.connect(_on_vibration_toggled)
	vrow.add_child(_vib_check)

	# 省电模式
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	vbox.add_child(prow)
	var plabel := Label.new()
	plabel.text = "省电模式（降低分辨率与阴影距离）："
	plabel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prow.add_child(plabel)
	_power_check = CheckButton.new()
	_power_check.toggled.connect(_on_power_save_toggled)
	prow.add_child(_power_check)

func toggle() -> void:
	if _is_open:
		close()
	else:
		open()

func open() -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	_sync_from_settings()

func close() -> void:
	_is_open = false
	visible = false
	get_tree().paused = false
	SettingsManager.save_settings()

func _sync_from_settings() -> void:
	for i in range(4):
		_quality_btns[i].button_pressed = (int(SettingsManager.quality_level) == i)
	for i in range(2):
		var fps_val := 30 if i == 0 else 60
		_fps_btns[i].button_pressed = (SettingsManager.target_fps == fps_val)
	_fov_slider.set_value_no_signal(SettingsManager.camera_fov)
	_sens_slider.set_value_no_signal(SettingsManager.camera_sensitivity)
	_vol_slider.set_value_no_signal(SettingsManager.master_volume)
	_vib_check.set_pressed_no_signal(SettingsManager.vibration_enabled)
	_power_check.set_pressed_no_signal(SettingsManager.power_save_mode)
	_update_labels()

func _update_labels() -> void:
	_fov_label.text = "视野 FOV：%d°" % int(SettingsManager.camera_fov)
	_sens_label.text = "镜头灵敏度：%.3f" % SettingsManager.camera_sensitivity
	_vol_label.text = "主音量：%d%%" % int(SettingsManager.master_volume * 100.0)

func _on_quality(level: int) -> void:
	SettingsManager.quality_level = level as SettingsManager.QualityLevel
	SettingsManager.apply_settings()
	_apply_quality_extras()
	_sync_from_settings()

func _apply_quality_extras() -> void:
	# 画质影响阴影距离、后处理与草地显示距离
	var sun := get_tree().get_first_node_in_group("sun_light") as DirectionalLight3D
	var grass := get_tree().current_scene.get_node_or_null("GrassField")
	var post := get_tree().current_scene.get_node_or_null("PostAtmosphere/AtmosphereRect")
	match int(SettingsManager.quality_level):
		0:
			if sun: sun.directional_shadow_max_distance = 60.0
			if post: post.visible = false
		1:
			if sun: sun.directional_shadow_max_distance = 100.0
			if post: post.visible = true
		2:
			if sun: sun.directional_shadow_max_distance = 140.0
			if post: post.visible = true
		3:
			if sun: sun.directional_shadow_max_distance = 180.0
			if post: post.visible = true

func _on_fps(fps: int) -> void:
	SettingsManager.target_fps = fps
	SettingsManager.apply_settings()
	_sync_from_settings()

func _on_fov_changed(v: float) -> void:
	SettingsManager.camera_fov = v
	var player := get_tree().get_first_node_in_group("player")
	if player and is_instance_valid(player):
		var rig := player.get_node_or_null("CameraRig")
		if rig and rig.has_method("get_camera"):
			var cam: Camera3D = rig.get_camera()
			if cam:
				cam.fov = v
	_update_labels()

func _on_sens_changed(v: float) -> void:
	SettingsManager.camera_sensitivity = v
	_update_labels()

func _on_vol_changed(v: float) -> void:
	SettingsManager.master_volume = v
	SettingsManager.apply_settings()
	_update_labels()

func _on_vibration_toggled(v: bool) -> void:
	SettingsManager.vibration_enabled = v

func _on_power_save_toggled(v: bool) -> void:
	SettingsManager.power_save_mode = v
	SettingsManager.apply_settings()
	_apply_quality_extras()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		toggle()
		get_viewport().set_input_as_handled()

func _on_action(action_name: String) -> void:
	if action_name == "settings":
		toggle()
