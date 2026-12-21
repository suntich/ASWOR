extends MultiMeshInstance3D
## 起始金色麦田与草地 GPU 实例化生成器（M2 返工版）
## 使用交叉三片细长尖头草簇网格（6 个三角形/簇），提升麦田丰满度并支持角色压弯交互。

@export var terrain_path: NodePath
@export var grass_count: int = 3500
@export var field_radius: float = 42.0
@export var grass_shader: Shader

var _grass_material: ShaderMaterial

func _ready() -> void:
	var terrain := get_node_or_null(terrain_path) as TerrainGenerator
	_build_grass(terrain)

func update_player_position(pos: Vector3) -> void:
	if _grass_material:
		_grass_material.set_shader_parameter("player_pos", pos)

func _build_grass_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 3 片绕 Y 轴交叉 60° 的细长尖头草叶
	for i in range(3):
		var angle := i * PI / 3.0
		var rx := cos(angle)
		var rz := sin(angle)
		var hw := 0.14
		var h := 0.92 + float(i) * 0.08
		var p_bl := Vector3(-rx * hw, 0.0, -rz * hw)
		var p_br := Vector3(rx * hw, 0.0, rz * hw)
		var p_tip := Vector3(sin(angle) * 0.05, h, cos(angle) * 0.05)

		st.set_normal(Vector3(0.0, 1.0, 0.0))
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(p_bl)
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(p_br)
		st.set_uv(Vector2(0.5, 0.0))
		st.add_vertex(p_tip)

	return st.commit()

func _build_grass(terrain: TerrainGenerator) -> void:
	var tuft_mesh := _build_grass_tuft_mesh()
	_grass_material = ShaderMaterial.new()
	if grass_shader:
		_grass_material.shader = grass_shader
	tuft_mesh.surface_set_material(0, _grass_material)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tuft_mesh
	mm.instance_count = grass_count

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260202

	var placed := 0
	var attempts := 0
	var max_attempts := grass_count * 5
	while placed < grass_count and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-field_radius, field_radius)
		var z := rng.randf_range(-field_radius * 1.35, field_radius * 0.65)

		# 避开蜿蜒石板小路
		var path_x := sin(z * 0.032) * 14.0 + sin(z * 0.014) * 8.0
		if absf(x - path_x) < 3.2:
			continue

		var y := terrain.sample_height(x, z) if terrain else 0.0
		var s := rng.randf_range(0.85, 1.45)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)).scaled(Vector3(s, s, s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y - 0.04, z)))
		placed += 1

	mm.visible_instance_count = placed
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
