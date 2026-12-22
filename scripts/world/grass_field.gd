extends MultiMeshInstance3D
## 金色麦田草叶生成器：近景高密度交叉弯曲草叶，自动避开道路/建筑地基，支持风浪与角色压弯。

@export var terrain_path: NodePath
@export var near_count: int = 11000
@export var near_radius: float = 46.0
@export var mid_count: int = 14000
@export var mid_radius: float = 110.0
@export var grass_shader: Shader

var _grass_material: ShaderMaterial
var _mid_material: ShaderMaterial
var _mid_mmi: MultiMeshInstance3D

func _ready() -> void:
	var terrain := get_node_or_null(terrain_path) as TerrainGenerator
	_build_grass(terrain)
	_build_mid_grass(terrain)

func update_player_position(pos: Vector3) -> void:
	if _grass_material:
		_grass_material.set_shader_parameter("player_pos", pos)
	if _mid_material:
		_mid_material.set_shader_parameter("player_pos", pos)

func _build_tuft_mesh(blade_height: float, blade_width: float, segments: int, blades: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(blades):
		var angle := float(b) / float(blades) * PI + 0.25
		var side := Vector3(cos(angle), 0.0, sin(angle))
		var lean := Vector3(-sin(angle), 0.0, cos(angle)) * 0.18
		var h := blade_height * (0.82 + 0.18 * float(b % 2))
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for s in range(segments + 1):
			var t := float(s) / float(segments)
			# 宽度从根部到叶尖收窄，顶部为尖点
			var w := blade_width * (1.0 - t * 0.92) * 0.5
			var bend := t * t * 0.35
			var center := Vector3.UP * h * t + lean * bend + side * (t * t * 0.04)
			var left := center - side * w
			var right := center + side * w
			if s > 0:
				var uv_t := 1.0 - t
				var uv_prev := 1.0 - float(s - 1) / float(segments)
				_tri(st, prev_l, Vector2(0, uv_prev), left, Vector2(0, uv_t), prev_r, Vector2(1, uv_prev))
				_tri(st, prev_r, Vector2(1, uv_prev), left, Vector2(0, uv_t), right, Vector2(1, uv_t))
			prev_l = left
			prev_r = right
	return st.commit()

func _tri(st: SurfaceTool, a: Vector3, ua: Vector2, b: Vector3, ub: Vector2, c: Vector3, uc: Vector2) -> void:
	st.set_normal(Vector3.UP); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(Vector3.UP); st.set_uv(ub); st.add_vertex(b)
	st.set_normal(Vector3.UP); st.set_uv(uc); st.add_vertex(c)

func _is_blocked(x: float, z: float) -> bool:
	# 石板小路
	var path_x := sin(z * 0.011) * 16.0 + sin(z * 0.023) * 7.0
	if absf(x - path_x) < 2.8:
		return true
	# 农舍/风车地基（与 biome_landmarks 保持一致）
	var spots := [Vector2(-24, -30), Vector2(26, -46), Vector2(-18, -90), Vector2(40, -15), Vector2(-48, 5)]
	for p in spots:
		if Vector2(x, z).distance_to(p) < 6.0:
			return true
	var mills := [Vector2(-50, -78), Vector2(56, -100), Vector2(-74, -122), Vector2(30, -140), Vector2(-110, -40)]
	for p in mills:
		if Vector2(x, z).distance_to(p) < 4.0:
			return true
	return false

func _build_grass(terrain: TerrainGenerator) -> void:
	var mesh := _build_tuft_mesh(0.95, 0.085, 4, 4)
	_grass_material = ShaderMaterial.new()
	if grass_shader:
		_grass_material.shader = grass_shader
	mesh.surface_set_material(0, _grass_material)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = near_count
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260202
	var placed := 0
	var attempts := 0
	while placed < near_count and attempts < near_count * 8:
		attempts += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * near_radius
		var x := cos(a) * r
		var z := sin(a) * r - 12.0
		if _is_blocked(x, z):
			continue
		var y := terrain.sample_height(x, z) if terrain else 0.0
		var s := rng.randf_range(0.75, 1.35)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y - 0.03, z)))
		placed += 1
	mm.visible_instance_count = placed
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_mid_grass(terrain: TerrainGenerator) -> void:
	_mid_mmi = MultiMeshInstance3D.new()
	_mid_mmi.name = "MidGrass"
	add_child(_mid_mmi)
	var mesh := _build_tuft_mesh(1.0, 0.13, 2, 3)
	_mid_material = ShaderMaterial.new()
	if grass_shader:
		_mid_material.shader = grass_shader
	_mid_material.set_shader_parameter("wind_strength", 0.4)
	mesh.surface_set_material(0, _mid_material)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = mid_count
	var rng := RandomNumberGenerator.new()
	rng.seed = 778899
	var placed := 0
	var attempts := 0
	while placed < mid_count and attempts < mid_count * 6:
		attempts += 1
		var a := rng.randf() * TAU
		var r := near_radius * 0.85 + sqrt(rng.randf()) * (mid_radius - near_radius * 0.85)
		var x := cos(a) * r
		var z := sin(a) * r - 12.0
		if _is_blocked(x, z):
			continue
		var y := terrain.sample_height(x, z) if terrain else 0.0
		var s := rng.randf_range(1.1, 2.1)
		var basis := Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3(s, s, s))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y - 0.04, z)))
		placed += 1
	mm.visible_instance_count = placed
	_mid_mmi.multimesh = mm
	_mid_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
