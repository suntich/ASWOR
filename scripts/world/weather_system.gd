extends Node3D
## 昼夜循环与动态天气系统（M7）：
## - 约 20 分钟一天（1200 秒），日出日落天空颜色渐变，夜晚有星空/银河/萤火虫
## - 天气：晴、多云、雨、雾、雷暴，雨天地面湿润反光、草地被风压低
## - 暴露 is_night() / current_weather / force_weather() 供怪物 AI 与首领阶段使用

signal weather_changed(weather: String)
signal time_of_day_changed(hour: float)

const DAY_LENGTH: float = 1200.0  # 20 分钟
const WEATHER_LIST: Array[String] = ["clear", "cloudy", "rain", "fog", "thunderstorm"]

var time_of_day: float = 0.28   # 0..1，0.25 约日出后
var current_weather: String = "clear"
var _weather_timer: float = 45.0
var _weather_locked: bool = false
var _env: Environment
var _sky_mat: ShaderMaterial
var _sun: DirectionalLight3D
var _rain_particles: GPUParticles3D
var _fireflies: GPUParticles3D
var _lightning_timer: float = 3.0
var _lightning_flash: float = 0.0
var _fireflies_enabled: bool = false
var _stars_visible: bool = false
var _day_phase: float = -1.0

func _ready() -> void:
	add_to_group("weather_system")
	_setup_refs()
	_build_rain()
	_build_fireflies()
	_apply_time(0.0)

func _setup_refs() -> void:
	var we := get_tree().get_first_node_in_group("world_env")
	if we == null:
		we = get_parent().get_node_or_null("WorldEnvironment")
	if we != null:
		_env = we.environment
		if _env and _env.sky:
			var sky_mat := _env.sky.sky_material
			if sky_mat is ShaderMaterial:
				_sky_mat = sky_mat
	_sun = get_tree().get_first_node_in_group("sun_light")
	if _sun == null:
		_sun = get_parent().get_node_or_null("SunLight")
	if _env == null:
		var env_node := WorldEnvironment.new()
		env_node.name = "AutoWorldEnv"
		var e := Environment.new()
		var sky := Sky.new()
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/stylized_sky.gdshader")
		sky.sky_material = sm
		e.background_mode = Environment.BG_SKY
		e.sky = sky
		env_node.environment = e
		add_child(env_node)
		_env = e
		_sky_mat = sm
	if _sun == null:
		var l := DirectionalLight3D.new()
		l.name = "AutoSun"
		l.rotation_degrees = Vector3(-50, 30, 0)
		l.shadow_enabled = true
		add_child(l)
		_sun = l

func _build_rain() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainParticles"
	_rain_particles.amount = 900
	_rain_particles.lifetime = 0.9
	_rain_particles.preprocess = 0.5
	_rain_particles.emitting = false
	_rain_particles.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 2, 24)
	pm.direction = Vector3(0.15, -1.0, 0.05)
	pm.spread = 5.0
	pm.initial_velocity_min = 18.0
	pm.initial_velocity_max = 24.0
	pm.gravity = Vector3(0, -10, 0)
	_rain_particles.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.78, 0.88, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat
	_rain_particles.draw_pass_1 = quad
	add_child(_rain_particles)

func _build_fireflies() -> void:
	_fireflies = GPUParticles3D.new()
	_fireflies.name = "Fireflies"
	_fireflies.amount = 80
	_fireflies.lifetime = 5.0
	_fireflies.preprocess = 2.0
	_fireflies.emitting = false
	_fireflies.visibility_aabb = AABB(Vector3(-35, -5, -35), Vector3(70, 25, 70))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 1.5, 24)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0, 0.05, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	_fireflies.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 1.0, 0.45)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = mat
	_fireflies.draw_pass_1 = quad
	add_child(_fireflies)

func is_night() -> bool:
	return time_of_day < 0.22 or time_of_day > 0.8

func get_hour() -> float:
	return time_of_day * 24.0

func force_weather(weather: String, lock: bool = false) -> void:
	if weather not in WEATHER_LIST:
		return
	if weather == current_weather:
		return
	current_weather = weather
	_weather_locked = lock
	_apply_weather()
	weather_changed.emit(current_weather)

func _process(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta / DAY_LENGTH, 1.0)
	_apply_time(delta)
	# 天气轮换（约 45-90 秒）
	if not _weather_locked:
		_weather_timer -= delta
		if _weather_timer <= 0.0:
			_weather_timer = randf_range(50.0, 90.0)
			var next: String = WEATHER_LIST[randi() % WEATHER_LIST.size()]
			if next == current_weather:
				next = WEATHER_LIST[(WEATHER_LIST.find(next) + 1) % WEATHER_LIST.size()]
			current_weather = next
			_apply_weather()
			weather_changed.emit(current_weather)
	# 雷暴闪电
	if current_weather == "thunderstorm":
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(2.5, 7.0)
			_lightning_flash = 1.0
			AudioManager.play_sfx("thunder")
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 2.8)
	# 雨粒子跟随玩家
	var player := get_tree().get_first_node_in_group("player")
	if player != null and is_instance_valid(player) and _rain_particles:
		_rain_particles.global_position = player.global_position + Vector3(0, 14, 0)
	if _fireflies and player != null and is_instance_valid(player):
		_fireflies.global_position = player.global_position + Vector3(0, 1.5, 0)

func _apply_time(_delta: float) -> void:
	# 计算太阳角度：0.25 日出，0.5 正午，0.75 日落，0.0 午夜
	var sun_angle := (time_of_day - 0.25) * TAU
	var elevation := sin(sun_angle)
	var azimuth := (time_of_day * TAU) + 0.4
	var sun_dir := Vector3(cos(azimuth) * cos(sun_angle * 0.5), maxf(elevation, -0.3), sin(azimuth) * cos(sun_angle * 0.5)).normalized()
	if _sun:
		var target_basis := Basis.looking_at(-sun_dir, Vector3.UP)
		_sun.global_transform.basis = target_basis
		var day_factor := clampf(elevation * 2.2 + 0.25, 0.0, 1.0)
		var dusk := clampf(1.0 - absf(elevation) * 4.0, 0.0, 1.0)
		var sun_color := Color(1.0, 0.886, 0.69).lerp(Color(1.0, 0.55, 0.32), dusk)
		sun_color = sun_color.lerp(Color(0.55, 0.68, 0.95), clampf(-elevation * 3.0, 0.0, 1.0))
		_sun.light_color = sun_color
		_sun.light_energy = lerpf(0.12, 1.15, day_factor)
	# 天空着色器昼夜参数
	if _sky_mat:
		var day_t := clampf(elevation * 2.0 + 0.3, 0.0, 1.0)
		var dusk_t := clampf(1.0 - absf(elevation) * 3.5, 0.0, 1.0)
		var night_t := clampf(-elevation * 3.0 + 0.15, 0.0, 1.0)
		var zenith := Color(0.122, 0.306, 0.604).lerp(Color(0.02, 0.04, 0.14), night_t).lerp(Color(0.32, 0.2, 0.45), dusk_t * 0.55)
		var horizon := Color(0.561, 0.757, 0.91).lerp(Color(0.06, 0.1, 0.22), night_t).lerp(Color(1.0, 0.58, 0.35), dusk_t * 0.75)
		_sky_mat.set_shader_parameter("zenith_color", zenith)
		_sky_mat.set_shader_parameter("horizon_color", horizon)
		_sky_mat.set_shader_parameter("mid_sky_color", zenith.lerp(horizon, 0.5))
		_sky_mat.set_shader_parameter("night_amount", night_t)
		_sky_mat.set_shader_parameter("cloud_coverage", 0.68 if current_weather in ["rain", "thunderstorm", "cloudy"] else 0.46)
		# 雾随天气与时间变化
	if _env:
		var fog_col := Color(0.561, 0.757, 0.91).lerp(Color(0.07, 0.11, 0.22), clampf(-elevation * 3.0, 0.0, 1.0))
		var fog_density_end := 420.0
		var fog_begin := 55.0
		match current_weather:
			"fog":
				fog_col = fog_col.lerp(Color(0.82, 0.86, 0.9), 0.7)
				fog_begin = 12.0
				fog_density_end = 180.0
			"rain":
				fog_col = fog_col.lerp(Color(0.55, 0.62, 0.72), 0.6)
				fog_begin = 25.0
				fog_density_end = 260.0
			"thunderstorm":
				fog_col = fog_col.lerp(Color(0.28, 0.32, 0.42), 0.75)
				fog_begin = 18.0
				fog_density_end = 200.0
			"cloudy":
				fog_col = fog_col.lerp(Color(0.72, 0.8, 0.88), 0.3)
				fog_density_end = 340.0
		_env.fog_light_color = fog_col
		_env.fog_depth_begin = fog_begin
		_env.fog_depth_end = fog_density_end
		_env.ambient_light_color = Color(0.361, 0.498, 0.659).lerp(Color(0.12, 0.16, 0.3), clampf(-elevation * 3.0, 0.0, 1.0))
		_env.ambient_light_energy = lerpf(0.16, 0.38, clampf(elevation * 2.0 + 0.3, 0.0, 1.0))
		if current_weather == "thunderstorm" and _lightning_flash > 0.0:
			_env.ambient_light_energy += _lightning_flash * 1.6
	# 夜晚萤火虫
	var night := is_night()
	if night != _fireflies_enabled:
		_fireflies_enabled = night
		if _fireflies:
			_fireflies.emitting = night
	# 雨/雷暴粒子
	var raining := current_weather in ["rain", "thunderstorm"]
	if _rain_particles:
		_rain_particles.emitting = raining
	# 夜晚音乐
	if night and _day_phase >= 0.0:
		AudioManager.set_music_state("night")
	_day_phase = time_of_day

func _apply_weather() -> void:
	if _rain_particles:
		_rain_particles.emitting = current_weather in ["rain", "thunderstorm"]
	# 调整天空云量与风
	if _sky_mat:
		_sky_mat.set_shader_parameter("cloud_coverage", 0.68 if current_weather in ["rain", "thunderstorm", "cloudy"] else 0.46)
	EventBus.notify.emit("天气变化：" + _weather_label(current_weather))

func _weather_label(w: String) -> String:
	match w:
		"clear": return "晴"
		"cloudy": return "多云"
		"rain": return "雨"
		"fog": return "雾"
		"thunderstorm": return "雷暴"
	return w
