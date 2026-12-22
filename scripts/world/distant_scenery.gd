class_name DistantScenery
extends Node3D
## 远景层次：程序化低模远山山脊（顶点色 + 大气透视蓝调），云层完全交给天空着色器。

func _ready() -> void:
	_build_mountain_ring(1120.0, 240.0, 34, 11, Color(0.42, 0.56, 0.74), 0.72)
	_build_mountain_ring(820.0, 150.0, 26, 23, Color(0.30, 0.46, 0.52), 0.9)

func _build_mountain_ring(radius: float, base_height: float, peaks: int, seed_val: int, color: Color, shade: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	# 生成环形山脊网格：每个角度一个径向截面（山脚-山腰-山顶）
	var segments := peaks * 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights: Array[float] = []
	for i in range(segments + 1):
		var a := float(i) / float(segments) * TAU
		var ridge := 0.45 + 0.55 * noise.get_noise_2d(cos(a) * 3.2 + seed_val, sin(a) * 3.2)
		var h := base_height * clampf(ridge + 0.25, 0.15, 1.3)
		heights.append(h)
	var rows := 4
	for i in range(segments):
		var a0 := float(i) / float(segments) * TAU
		var a1 := float(i + 1) / float(segments) * TAU
		var h0 := heights[i]
		var h1 := heights[i + 1]
		for r in range(rows):
			var t0 := float(r) / float(rows)
			var t1 := float(r + 1) / float(rows)
			var rad0 := radius + t0 * 150.0
			var rad1 := radius + t1 * 150.0
			var y0a := -30.0 + h0 * _profile(t0)
			var y1a := -30.0 + h0 * _profile(t1)
			var y0b := -30.0 + h1 * _profile(t0)
			var y1b := -30.0 + h1 * _profile(t1)
			var p00 := Vector3(cos(a0) * rad0, y0a, sin(a0) * rad0)
			var p10 := Vector3(cos(a1) * rad0, y0b, sin(a1) * rad0)
			var p01 := Vector3(cos(a0) * rad1, y1a, sin(a0) * rad1)
			var p11 := Vector3(cos(a1) * rad1, y1b, sin(a1) * rad1)
			var c0 := _shade_color(color, t0, shade)
			var c1 := _shade_color(color, t1, shade)
			_tri(st, p00, c0, p01, c1, p10, c0)
			_tri(st, p10, c0, p01, c1, p11, c1)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _profile(t: float) -> float:
	# 山脚宽缓、山顶收窄的平滑轮廓
	return sin(clampf(t, 0.0, 1.0) * PI) * 0.85 + t * 0.15

func _shade_color(base: Color, t: float, shade: float) -> Color:
	# 山脚更暗偏青，山顶偏亮偏蓝白（大气透视）
	var top := base.lightened(0.18)
	return base.lerp(top, t) * shade

func _tri(st: SurfaceTool, a: Vector3, ca: Color, b: Vector3, cb: Color, c: Vector3, cc: Color) -> void:
	st.set_color(ca); st.set_uv(Vector2(0, 0)); st.add_vertex(a)
	st.set_color(cb); st.set_uv(Vector2(0.5, 1)); st.add_vertex(b)
	st.set_color(cc); st.set_uv(Vector2(1, 0)); st.add_vertex(c)
