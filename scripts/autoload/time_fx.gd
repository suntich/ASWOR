extends Node
## 时间特效管理器：统一处理命中顿帧（hit stop）与完美闪避子弹时间（slow motion）
## 使用真实时间（毫秒）计时，避免被 Engine.time_scale 自身影响。

var _hitstop_until: float = 0.0
var _slowmo_until: float = 0.0
var _slowmo_scale: float = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	var target := 1.0
	if now < _hitstop_until:
		target = 0.05
	elif now < _slowmo_until:
		target = _slowmo_scale
	if not is_equal_approx(Engine.time_scale, target):
		Engine.time_scale = target

func hit_stop(duration: float = 0.05) -> void:
	var now := Time.get_ticks_msec() * 0.001
	_hitstop_until = maxf(_hitstop_until, now + duration)

func slow_motion(scale: float = 0.35, duration: float = 1.2) -> void:
	var now := Time.get_ticks_msec() * 0.001
	_slowmo_scale = scale
	_slowmo_until = maxf(_slowmo_until, now + duration)

func reset() -> void:
	_hitstop_until = 0.0
	_slowmo_until = 0.0
	Engine.time_scale = 1.0
