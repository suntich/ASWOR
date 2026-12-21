extends MultiMeshInstance3D
## 起始金色麦田与草地 GPU 实例化生成器（M2）
## 使用 MultiMeshInstance3D 在小路两侧批量绘制随风起伏的金色草叶。

@export var terrain_path: NodePath
@export var grass_count: int = 2400
@export var field_radius: float = 78.0
@export var grass_shader: Shader

func _ready() -> void:
	var terrain := get_node_or_null(terrain_path) as TerrainGenerator
	_build_grass(terrain)

func _build_grass(terrain: TerrainGenerator) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.52, 0.85)
	quad.center_offset = Vector3(0.0, 0.425, 0.0)

	var mat := ShaderMaterial.new()
	if grass_shader:
		mat.shader = grass_shader
	quad.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = grass_count

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260202

	var placed := 0
	var attempts := 0
	var max_attempts := grass_count * 4
	while placed < grass_count and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-field_radius, field_radius)
		var z := rng.randf_range(-field_radius * 1.4, field_radius * 0.5)

		# 避开蜿蜒石板小路
		var path_x := sin(z * 0.032) * 14.0 + sin(z * 0.014) * 8.0
		if absf(x - path_x) < 3.4:
			continue

		var y := terrain.sample_height(x, z) if terrain else 0.0
		var s := rng.randf_range(0.75, 1.45)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(s, s, s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y - 0.05, z)))
		placed += 1

	mm.visible_instance_count = placed
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
