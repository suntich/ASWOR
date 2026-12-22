extends CanvasLayer
## 死亡提示界面：玩家倒下后淡入提示，等待营火复活。

var _rect: ColorRect
var _label: Label
var _tween: Tween

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_rect = ColorRect.new()
	_rect.color = Color(0.05, 0.02, 0.02, 0.0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_label = Label.new()
	_label.text = "你倒下了……\n即将在最近的营火旁醒来"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.add_theme_font_size_override("font_size", 34)
	_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.82))
	_rect.add_child(_label)
	EventBus.player_died.connect(_show)
	EventBus.player_respawned.connect(_hide)

func _show() -> void:
	visible = true
	_rect.color.a = 0.0
	_label.modulate.a = 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_rect, "color:a", 0.72, 0.5)
	_tween.tween_property(_label, "modulate:a", 1.0, 0.5)

func _hide() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_rect, "color:a", 0.0, 0.4)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.3)
	_tween.chain().tween_callback(func(): visible = false)
