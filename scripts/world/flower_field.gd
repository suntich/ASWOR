extends Node3D
## 起始区域野花丛 GPU 实例化生成器（M2 细化）
## 在金色麦田与绿色丘陵上点缀红色罂粟、白色雏菊、蓝色小花。

@export var terrain_path: NodePath
@export var field_radius: float = 72.0

func _ready() -> void:
	var terrain := get_node_or_null(terrain_path) as TerrainGenerator
	_spawn_flower_layer("PoppyRed", Color(0.88, 0.27, 0.24), 420, 101, terrain)
	_spawn_flower_layer("DaisyWhite", Color(0.97, 0.96, 0.90), 380, 202, terrain)
	_spawn_flower_layer("CornflowerBlue", Color(0.34, 0.58, 0.92), 260, 303, terrain)

func _spawn_flower_layer(layer_name: String, color: Color, count: int, seed_val: int, terrain: TerrainGenerator) -> void:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = layer_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.14
	mesh.radial_segments = 6
	mesh.rings = 3

	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mesh.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 4:
		attempts += 1
		var x := rng.randf_range(-field_radius, field_radius)
		var z := rng.randf_range(-field_radius * 1.25, field_radius * 0.45)

		# 避开石板小路中心
		var path_x := sin(z * 0.032) * 14.0 + sin(z * 0.014) * 8.0
		if absf(x - path_x) < 3.0:
			continue

		var y := terrain.sample_height(x, z) if terrain else 0.0
		var s := rng.randf_range(0.8, 1.45)
		var basis := Basis.IDENTITY.scaled(Vector3(s, s * 0.85, s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y + 0.12, z)))
		placed += 1

	mm.visible_instance_count = placed
	mmi.multimesh = mm
	add_child(mmi)
