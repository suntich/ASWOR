extends Node3D
## 野花丛 GPU 实例化：红色罂粟、白色雏菊、蓝色小花，带细茎与花瓣。

@export var terrain_path: NodePath
@export var field_radius: float = 80.0

func _ready() -> void:
	var terrain := get_node_or_null(terrain_path) as TerrainGenerator
	_spawn_flower_layer("PoppyRed", Color(0.92, 0.20, 0.18), 700, 101, terrain)
	_spawn_flower_layer("DaisyWhite", Color(0.98, 0.97, 0.90), 600, 202, terrain)
	_spawn_flower_layer("CornflowerBlue", Color(0.30, 0.55, 0.95), 450, 303, terrain)

func _tri(st: SurfaceTool, a: Vector3, ua: Vector2, b: Vector3, ub: Vector2, c: Vector3, uc: Vector2) -> void:
	st.set_normal(Vector3.UP); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(Vector3.UP); st.set_uv(ub); st.add_vertex(b)
	st.set_normal(Vector3.UP); st.set_uv(uc); st.add_vertex(c)

func _build_flower_mesh(color: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 茎：细长三棱柱（两片交叉面）
	for i in range(2):
		var a := float(i) * PI * 0.5
		var side := Vector3(cos(a), 0.0, sin(a)) * 0.018
		var top := Vector3(0.0, 0.38, 0.0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0, 1)); st.add_vertex(-side)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(1, 1)); st.add_vertex(side)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(0.5, 0)); st.add_vertex(top)
	# 花冠：5 片椭圆花瓣
	for p in range(5):
		var ang := float(p) / 5.0 * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang))
		var base := Vector3(0.0, 0.40, 0.0)
		var mid := base + dir * 0.08 + Vector3.UP * 0.02
		var tip := base + dir * 0.16 + Vector3.UP * 0.01
		var w := 0.055
		_tri(st, base, Vector2(0.5, 1), mid - side * w, Vector2(0, 0.5), mid + side * w, Vector2(1, 0.5))
		_tri(st, mid - side * w, Vector2(0, 0.5), tip, Vector2(0.5, 0), mid + side * w, Vector2(1, 0.5))
	# 花蕊
	for p in range(4):
		var ang := float(p) / 4.0 * TAU
		var d := Vector3(cos(ang), 0.0, sin(ang)) * 0.035
		var b := Vector3(0.0, 0.415, 0.0)
		_tri(st, b, Vector2(0.5, 0.5), b + d + Vector3(0.0, 0.02, 0.0), Vector2(0.5, 0), b - d + Vector3(0.0, 0.02, 0.0), Vector2(0.5, 1))
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	return mesh

func _spawn_flower_layer(layer_name: String, color: Color, count: int, seed_val: int, terrain: TerrainGenerator) -> void:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = layer_name
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := _build_flower_mesh(color)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 6:
		attempts += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * field_radius
		var x := cos(a) * r
		var z := sin(a) * r - 15.0
		var path_x := sin(z * 0.011) * 16.0 + sin(z * 0.023) * 7.0
		if absf(x - path_x) < 2.6:
			continue
		var y := terrain.sample_height(x, z) if terrain else 0.0
		var s := rng.randf_range(0.8, 1.6)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3(s, s, s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y, z)))
		placed += 1
	mm.visible_instance_count = placed
	mmi.multimesh = mm
	add_child(mmi)
