class_name DistantScenery
extends Node3D
## 远景层次（M5/M8）：地平线远山剪影 + 高空大型积云团（程序化生成，低开销），
## 提供大气透视与天空大比例构图，呼应参考图。

var _clouds: Array[Node3D] = []
var _time: float = 0.0
var _wind := Vector3(1.2, 0.0, 0.5)

func _ready() -> void:
	_build_mountains()
	_build_clouds()

func _process(delta: float) -> void:
	_time += delta
	# 云团缓慢随风漂移（环绕世界循环）
	for c in _clouds:
		if not is_instance_valid(c):
			continue
		c.position += _wind * delta * 0.6
		if c.position.x > 900.0:
			c.position.x = -900.0

func _build_mountains() -> void:
	var mat_far := StandardMaterial3D.new()
	mat_far.albedo_color = Color(0.36, 0.5, 0.68)  # 大气透视偏蓝
	mat_far.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_far.disable_fog = true
	var mat_near := StandardMaterial3D.new()
	mat_near.albedo_color = Color(0.28, 0.42, 0.52)
	mat_near.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_near.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	# 围绕世界边缘一圈远山（半径 1100-1300m）
	for i in range(40):
		var a := float(i) / 40.0 * TAU + rng.randf_range(-0.04, 0.04)
		var r := rng.randf_range(1080.0, 1320.0)
		var h := rng.randf_range(120.0, 300.0)
		var w := rng.randf_range(160.0, 320.0)
		var peak := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = w * 0.5
		cone.height = h
		cone.radial_segments = 5
		peak.mesh = cone
		peak.material_override = mat_far if r > 1200.0 else mat_near
		peak.position = Vector3(cos(a) * r, h * 0.42, sin(a) * r)
		peak.rotation.y = rng.randf() * TAU
		add_child(peak)

func _build_clouds() -> void:
	var mat_lit := StandardMaterial3D.new()
	mat_lit.albedo_color = Color(1.0, 0.98, 0.94, 0.92)
	mat_lit.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_lit.disable_fog = true
	var mat_shade := StandardMaterial3D.new()
	mat_shade.albedo_color = Color(0.72, 0.8, 0.9, 0.88)
	mat_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_shade.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	# 生成多个大型积云团：每个由多个球体堆叠，底部灰蓝阴影、顶部暖白
	var cloud_centers := [
		Vector3(-260, 150, -520), Vector3(320, 175, -640), Vector3(-620, 160, 60),
		Vector3(520, 190, 120), Vector3(60, 210, 640), Vector3(-420, 170, 560),
		Vector3(720, 160, -380), Vector3(-760, 185, -320),
	]
	for cc in cloud_centers:
		var cloud := Node3D.new()
		cloud.position = cc
		add_child(cloud)
		var parts := rng.randi_range(7, 11)
		for k in range(parts):
			var sphere := MeshInstance3D.new()
			var sm := SphereMesh.new()
			var rad := rng.randf_range(28.0, 58.0)
			sm.radius = rad
			sm.height = rad * rng.randf_range(1.4, 2.1)
			sm.radial_segments = 10
			sm.rings = 5
			sphere.mesh = sm
			var offset := Vector3(rng.randf_range(-85.0, 85.0), rng.randf_range(-10.0, 45.0), rng.randf_range(-60.0, 60.0))
			sphere.position = offset
			sphere.material_override = mat_shade if offset.y < 10.0 else mat_lit
			cloud.add_child(sphere)
		_clouds.append(cloud)
