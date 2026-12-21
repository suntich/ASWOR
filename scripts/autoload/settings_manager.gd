extends Node
## 全局设置管理器：负责画质档位、帧率、灵敏度、音量与触控按钮配置

enum QualityLevel { LOW, MEDIUM, HIGH, ULTRA }

var quality_level: QualityLevel = QualityLevel.MEDIUM
var target_fps: int = 60
var camera_fov: float = 68.0
var camera_sensitivity: float = 0.005
var master_volume: float = 0.85
var vibration_enabled: bool = true
var power_save_mode: bool = false
var hud_opacity: float = 0.82

const SETTINGS_PATH := "user://settings.cfg"

func _ready() -> void:
	load_settings()
	apply_settings()

func apply_settings() -> void:
	Engine.max_fps = 30 if power_save_mode else target_fps
	var vp := get_viewport()
	if vp:
		match quality_level:
			QualityLevel.LOW:
				vp.scaling_3d_scale = 0.70 if not power_save_mode else 0.60
			QualityLevel.MEDIUM:
				vp.scaling_3d_scale = 0.85 if not power_save_mode else 0.70
			QualityLevel.HIGH:
				vp.scaling_3d_scale = 1.0 if not power_save_mode else 0.80
			QualityLevel.ULTRA:
				vp.scaling_3d_scale = 1.0

	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(clampf(master_volume, 0.0001, 1.0)))

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "quality_level", int(quality_level))
	cfg.set_value("graphics", "target_fps", target_fps)
	cfg.set_value("graphics", "power_save_mode", power_save_mode)
	cfg.set_value("camera", "fov", camera_fov)
	cfg.set_value("camera", "sensitivity", camera_sensitivity)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("input", "vibration_enabled", vibration_enabled)
	cfg.set_value("ui", "hud_opacity", hud_opacity)
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	quality_level = int(cfg.get_value("graphics", "quality_level", int(quality_level))) as QualityLevel
	target_fps = int(cfg.get_value("graphics", "target_fps", target_fps))
	power_save_mode = bool(cfg.get_value("graphics", "power_save_mode", power_save_mode))
	camera_fov = float(cfg.get_value("camera", "fov", camera_fov))
	camera_sensitivity = float(cfg.get_value("camera", "sensitivity", camera_sensitivity))
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	vibration_enabled = bool(cfg.get_value("input", "vibration_enabled", vibration_enabled))
	hud_opacity = float(cfg.get_value("ui", "hud_opacity", hud_opacity))
