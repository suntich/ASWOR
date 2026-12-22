class_name BuildingKit
extends RefCounted
## 建筑构件工具库：为地标/农舍/风车/山城提供带细节的低模构件（屋顶、半木梁、拱窗、烟囱、尖顶、拱券）。

static func mat(color: Color, rough: float = 0.88, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return m

static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, material: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

static func sphere(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = height
	sm.radial_segments = segs
	sm.rings = maxi(4, segs / 2)
	mi.mesh = sm
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi

static func prism(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func add_box_collider(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	parent.add_child(body)

static func add_arch_windows(parent: Node3D, face_z: float, half_width: float, y: float, count: int, material: Material) -> void:
	# 在墙面上布置一排拱形窗（细长盒 + 顶部小三角）
	for i in range(count):
		var x := -half_width + (float(i) + 0.5) / float(count) * half_width * 2.0
		box(parent, Vector3(0.9, 1.5, 0.12), Vector3(x, y, face_z), material)
		prism(parent, Vector3(0.9, 0.55, 0.12), Vector3(x, y + 1.02, face_z), material)

static func add_timber_frame(parent: Node3D, size: Vector3, material: Material) -> void:
	# 半木结构：横梁 + 竖梁 + 斜撑
	var w := size.x
	var h := size.y
	var d := size.z
	box(parent, Vector3(w + 0.2, 0.28, d + 0.2), Vector3(0, h * 0.5 - 0.2, 0), material)
	box(parent, Vector3(w + 0.2, 0.24, d + 0.2), Vector3(0, -h * 0.5 + 0.2, 0), material)
	for side in [-1.0, 1.0]:
		box(parent, Vector3(0.24, h, d + 0.16), Vector3(side * (w * 0.5 - 0.12), 0, 0), material)
		for zside in [-1.0, 1.0]:
			box(parent, Vector3(w + 0.16, h, 0.24), Vector3(0, 0, zside * (d * 0.5 - 0.12)), material)
	# 斜撑
	box(parent, Vector3(0.22, h * 0.9, 0.2), Vector3(-w * 0.22, 0, d * 0.5 + 0.02), material, Vector3(0, 0, 0.55))
	box(parent, Vector3(0.22, h * 0.9, 0.2), Vector3(w * 0.22, 0, d * 0.5 + 0.02), material, Vector3(0, 0, -0.55))

static func gabled_roof(parent: Node3D, width: float, depth: float, height: float, pos: Vector3, material: Material, ridge: Material) -> Node3D:
	# 双坡屋顶：两片倾斜屋面 + 屋脊
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var slope_len := sqrt(pow(width * 0.5, 2.0) + height * height)
	var angle := atan2(height, width * 0.5)
	for side in [-1.0, 1.0]:
		box(root, Vector3(slope_len, 0.22, depth + 0.6), Vector3(side * width * 0.25, height * 0.5, 0), material, Vector3(0, 0, side * -angle))
	# 山墙（前后三角）
	prism(root, Vector3(width, height, 0.3), Vector3(0, height * 0.5, depth * 0.5 - 0.1), ridge)
	prism(root, Vector3(width, height, 0.3), Vector3(0, height * 0.5, -depth * 0.5 + 0.1), ridge)
	return root

static func windmill_blades(parent: Node3D, hub_pos: Vector3, scale: float = 1.0) -> Node3D:
	# 四叶帆布风车叶片
	var hub := Node3D.new()
	hub.position = hub_pos
	parent.add_child(hub)
	var wood := mat(Color(0.40, 0.27, 0.16))
	var sail := mat(Color(0.94, 0.9, 0.80))
	for i in range(4):
		var arm := Node3D.new()
		arm.rotation.z = i * PI * 0.5
		hub.add_child(arm)
		box(arm, Vector3(0.22 * scale, 5.2 * scale, 0.14), Vector3(0, 2.6 * scale, 0), wood)
		box(arm, Vector3(1.0 * scale, 3.6 * scale, 0.08), Vector3(0.62 * scale, 3.2 * scale, 0.02), sail)
		box(arm, Vector3(1.05 * scale, 0.1, 0.12), Vector3(0.62 * scale, 1.45 * scale, 0.02), wood)
		box(arm, Vector3(1.05 * scale, 0.1, 0.12), Vector3(0.62 * scale, 4.95 * scale, 0.02), wood)
	return hub

static func spire(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, segs: int = 8) -> void:
	cyl(parent, 0.0, radius, height, pos + Vector3(0, height * 0.5, 0), material, segs)
	# 小尖顶装饰球
	sphere(parent, radius * 0.18, radius * 0.36, pos + Vector3(0, height + radius * 0.1, 0), material, 6)
