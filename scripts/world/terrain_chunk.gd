class_name TerrainGenerator
extends MeshInstance3D
## 程序化地形生成器（M1 版本）
## 使用 FastNoiseLite 生成起伏草原，并在远处抬升山丘放置山城尖塔地标。

@export var terrain_size: float = 640.0
@export var subdivisions: int = 96
@export var height_scale: float = 16.0
@export var terrain_material: Material

var _noise: FastNoiseLite

func _ready() -> void:
	_init_noise()
	_build_terrain()

func _init_noise() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = 20261221
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.008
	_noise.fractal_octaves = 3

func sample_height(x: float, z: float) -> float:
	if _noise == null:
		_init_noise()
	var n := _noise.get_noise_2d(x, z) * height_scale

	# 起始小路附近略微平坦，方便行走与镜头构图
	var path_x := sin(z * 0.032) * 14.0 + sin(z * 0.014) * 8.0
	var dist_path := absf(x - path_x)
	var path_flatten := 1.0 - smoothstep(10.0, 2.5, dist_path)
	var h := lerpf(n, n * 0.25, clampf(path_flatten, 0.0, 1.0))

	# 远处山城山丘（z = -205 附近）
	var castle_dist := Vector2(x - 18.0, z + 205.0).length()
	var hill := clampf(1.0 - castle_dist / 95.0, 0.0, 1.0)
	h += hill * hill * 34.0

	# 远景两侧缓坡丘陵，增强层次感
	var left_hill := clampf(1.0 - Vector2(x + 155.0, z + 150.0).length() / 130.0, 0.0, 1.0)
	var right_hill := clampf(1.0 - Vector2(x - 185.0, z + 130.0).length() / 135.0, 0.0, 1.0)
	h += (left_hill * left_hill * 28.0) + (right_hill * right_hill * 24.0)

	# 缓慢向远方抬升的地平线坡度（避免平直边界）
	if z < -120.0:
		h += clampf((-z - 120.0) / 220.0, 0.0, 1.0) * 10.0

	return h

func _build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var step := terrain_size / float(subdivisions)
	var half := terrain_size * 0.5

	for iz in range(subdivisions + 1):
		var z := -half + iz * step
		var v := float(iz) / float(subdivisions)
		for ix in range(subdivisions + 1):
			var x := -half + ix * step
			var u := float(ix) / float(subdivisions)
			var y := sample_height(x, z)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x, y, z))

	var stride := subdivisions + 1
	for iz in range(subdivisions):
		for ix in range(subdivisions):
			var i0 := iz * stride + ix
			var i1 := i0 + 1
			var i2 := i0 + stride
			var i3 := i2 + 1
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)

	st.generate_normals()
	var array_mesh := st.commit()
	mesh = array_mesh
	if terrain_material:
		material_override = terrain_material

	# 构建物理碰撞体
	var static_body := StaticBody3D.new()
	static_body.name = "TerrainCollision"
	var col_shape := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(array_mesh.get_faces())
	col_shape.shape = shape
	static_body.add_child(col_shape)
	add_child(static_body)
