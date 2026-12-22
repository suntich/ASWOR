class_name BiomeLandmarks
extends Node3D
## 六大群系奇观地标与探索点构建器：
## 1 巨像头颅/肋骨 2 云海长拱桥 3 圆形山城与风车 4 沿海港口与白色拱桥 5 浮空哥特大教堂 6 白色巨塔城墙群
## 另含观景塔（登顶解锁地图）、营火（存档/恢复）、遗迹宝箱、可采集草药/矿石/野果/鱼。

var _terrain: TerrainGenerator
var _windmill_blades: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _time: float = 0.0

func _ready() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as TerrainGenerator
	if _terrain == null:
		_terrain = TerrainGenerator.new()
	_build_all()

func _process(delta: float) -> void:
	_time += delta
	for b in _windmill_blades:
		if is_instance_valid(b):
			b.rotate_z(delta * 0.65)
	for bird in _birds:
		if is_instance_valid(bird):
			var center: Vector3 = bird.get_meta("center")
			var r: float = bird.get_meta("radius")
			var speed: float = bird.get_meta("speed")
			var phase: float = bird.get_meta("phase")
			var a := _time * speed + phase
			bird.position = center + Vector3(cos(a) * r, sin(a * 2.0) * 3.0, sin(a) * r)
			bird.rotation.y = -a

func _mat(color: Color, rough: float = 0.88, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _sphere(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = height
	sm.radial_segments = segs
	sm.rings = maxi(4, segs / 2)
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _ground(x: float, z: float) -> float:
	return _terrain.sample_height(x, z)

func _add_collider(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	parent.add_child(body)

func _build_all() -> void:
	_build_wheat_plain_biome()
	_build_circle_city()
	_build_colossus_landmark()
	_build_cloud_bridge()
	_build_harbor_landmark()
	_build_floating_cathedral()
	_build_white_towers()
	_build_watchtowers()
	_build_campfires()
	_build_collectibles()
	_build_ruin_chests()

# ---------------- 1. 起始金色麦田草原 ----------------
func _build_wheat_plain_biome() -> void:
	var root := Node3D.new()
	root.name = "WheatPlain"
	add_child(root)
	var wall := _mat(Color(0.92, 0.9, 0.84))
	var roof_red := _mat(Color(0.72, 0.31, 0.22))
	var wood := _mat(Color(0.45, 0.32, 0.21))
	var stone := _mat(Color(0.78, 0.76, 0.72))
	var spots := [[Vector2(-24, -30), 0.3], [Vector2(26, -46), -0.4], [Vector2(-18, -90), 0.2], [Vector2(40, -15), 0.6], [Vector2(-48, 5), -0.2]]
	for sp in spots:
		var p: Vector2 = sp[0]
		var y := _ground(p.x, p.y)
		var c := Node3D.new()
		c.position = Vector3(p.x, y, p.y)
		c.rotation.y = sp[1]
		root.add_child(c)
		_box(c, Vector3(6.5, 4.2, 5.2), Vector3(0, 2.1, 0), wall)
		var roof := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(7.4, 3.0, 6.2)
		roof.mesh = prism
		roof.material_override = roof_red
		roof.position.y = 5.6
		c.add_child(roof)
		_box(c, Vector3(0.95, 2.2, 0.95), Vector3(2.0, 6.2, -1.2), stone)
		_box(c, Vector3(6.7, 0.25, 5.4), Vector3(0, 2.6, 0), wood)
		_box(c, Vector3(0.9, 1.0, 0.12), Vector3(-1.6, 2.2, 2.62), _mat(Color(0.96, 0.84, 0.56)))
		_box(c, Vector3(0.9, 1.0, 0.12), Vector3(1.6, 2.2, 2.62), _mat(Color(0.96, 0.84, 0.56)))
		_box(c, Vector3(1.1, 2.0, 0.16), Vector3(0, 1.0, 2.62), wood)
		_add_collider(c, Vector3(6.5, 5.5, 5.2), Vector3(0, 2.75, 0))
	# 风车群
	for sp in [[Vector2(-50, -78), 0.5], [Vector2(56, -100), -0.3], [Vector2(-74, -122), 0.8], [Vector2(30, -140), 0.2], [Vector2(-110, -40), 0.1]]:
		_build_windmill(root, sp[0], sp[1])
	# 路径围栏
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.18, 1.15, 0.18)
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.1, 0.12, 3.2)
	for side: float in [-1.0, 1.0]:
		for i in range(16):
			var z := 6.0 - i * 3.2
			var path_x := sin(z * 0.011) * 16.0 + sin(z * 0.023) * 7.0
			var x := path_x + side * 3.8
			var y := _ground(x, z)
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = wood
			post.position = Vector3(x, y + 0.5, z)
			root.add_child(post)
			if i < 15:
				var rail := MeshInstance3D.new()
				rail.mesh = rail_mesh
				rail.material_override = wood
				rail.position = Vector3(x, y + 0.78, z - 1.6)
				root.add_child(rail)
	# 树木
	_build_trees(root, [Vector2(-18, -22), Vector2(-34, -40), Vector2(22, -38), Vector2(38, -62), Vector2(-26, -84), Vector2(16, -112), Vector2(-60, -20), Vector2(60, -60), Vector2(-8, -150), Vector2(90, -20)])
	# 农舍旁放几只牛羊（环境动物）
	_build_farm_animals(root, [Vector2(-20, -22), Vector2(24, -40), Vector2(-14, -86), Vector2(44, -10)])

func _build_windmill(parent: Node3D, p: Vector2, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(p.x, _ground(p.x, p.y), p.y)
	root.rotation.y = rot_y
	parent.add_child(root)
	_cyl(root, 1.6, 2.8, 12.0, Vector3(0, 6.0, 0), _mat(Color(0.92, 0.9, 0.84)), 12)
	_cyl(root, 0.0, 2.0, 2.8, Vector3(0, 13.4, 0), _mat(Color(0.72, 0.31, 0.22)), 10)
	var hub := Node3D.new()
	hub.position = Vector3(0.0, 10.6, 2.0)
	root.add_child(hub)
	_windmill_blades.append(hub)
	var wood := _mat(Color(0.45, 0.32, 0.21))
	for i in range(4):
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.8, 6.5, 0.14)
		blade.mesh = bm
		blade.material_override = wood
		blade.rotation.z = i * PI * 0.5
		blade.position = Vector3(sin(i * PI * 0.5) * 3.4, cos(i * PI * 0.5) * 3.4, 0.0)
		hub.add_child(blade)

func _build_trees(parent: Node3D, spots: Array) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.22
	trunk.bottom_radius = 0.34
	trunk.height = 3.2
	var crown := SphereMesh.new()
	crown.radius = 2.4
	crown.height = 4.2
	var wood := _mat(Color(0.4, 0.28, 0.18))
	var leaf := _mat(Color(0.29, 0.52, 0.24))
	for spot in spots:
		var p: Vector2 = spot
		var y := _ground(p.x, p.y)
		var root := Node3D.new()
		root.position = Vector3(p.x, y - 0.2, p.y)
		parent.add_child(root)
		var t := MeshInstance3D.new()
		t.mesh = trunk
		t.material_override = wood
		t.position.y = 1.6
		root.add_child(t)
		var c := MeshInstance3D.new()
		c.mesh = crown
		c.material_override = leaf
		c.position.y = 4.2
		root.add_child(c)

func _build_farm_animals(parent: Node3D, spots: Array) -> void:
	var body_mat := _mat(Color(0.95, 0.93, 0.88))
	var dark_mat := _mat(Color(0.25, 0.22, 0.2))
	for spot in spots:
		var p: Vector2 = spot
		var y := _ground(p.x, p.y)
		for k in range(2):
			var a := Node3D.new()
			a.position = Vector3(p.x + k * 2.5, y, p.y + k * 1.8)
			parent.add_child(a)
			_box(a, Vector3(0.7, 0.5, 1.1), Vector3(0, 0.65, 0), body_mat if k == 0 else dark_mat)
			_box(a, Vector3(0.4, 0.4, 0.45), Vector3(0, 0.95, -0.65), body_mat if k == 0 else dark_mat)
			for lx in [-0.22, 0.22]:
				for lz in [-0.35, 0.35]:
					_box(a, Vector3(0.12, 0.45, 0.12), Vector3(lx, 0.22, lz), dark_mat if k == 0 else body_mat)

# ---------------- 3. 圆形山城与高塔（z = -260） ----------------
func _build_circle_city() -> void:
	var root := Node3D.new()
	root.name = "CircleMountainCity"
	var cx := 0.0
	var cz := -260.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy - 2.0, cz)
	add_child(root)
	var stone := _mat(Color(0.78, 0.76, 0.72))
	var wall := _mat(Color(0.92, 0.9, 0.84))
	var roof_red := _mat(Color(0.72, 0.31, 0.22))
	var roof_slate := _mat(Color(0.28, 0.33, 0.42))
	# 圆形外城墙（带城垛感）
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 56.0
	cm.bottom_radius = 60.0
	cm.height = 11.0
	cm.radial_segments = 32
	cm.cap_top = false
	cm.cap_bottom = false
	ring.mesh = cm
	ring.material_override = stone
	ring.position.y = 5.5
	root.add_child(ring)
	# 城内错落红瓦房屋
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in range(26):
		var ang := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(10.0, 50.0)
		var hx := cos(ang) * r
		var hz := sin(ang) * r
		var h := rng.randf_range(4.0, 7.5)
		_box(root, Vector3(4.0, h, 3.6), Vector3(hx, 6.0 + h * 0.5, hz), wall, Vector3(0, rng.randf_range(0, PI), 0))
		var rf := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(4.6, 2.2, 4.2)
		rf.mesh = pm
		rf.material_override = roof_red if rng.randf() > 0.25 else roof_slate
		rf.position = Vector3(hx, 6.0 + h + 1.1, hz)
		rf.rotation.y = rng.randf_range(0, PI)
		root.add_child(rf)
	# 内城高台
	_cyl(root, 22.0, 28.0, 12.0, Vector3(0, 16.0, 0), stone, 20)
	# 主城堡底座与哥特尖塔
	_box(root, Vector3(18.0, 14.0, 16.0), Vector3(0, 29.0, 0), wall)
	_cyl(root, 3.0, 4.2, 34.0, Vector3(2.0, 52.0, 0), wall, 10)
	_cyl(root, 0.0, 4.0, 22.0, Vector3(2.0, 80.0, 0), roof_slate, 10)
	_cyl(root, 1.8, 2.6, 24.0, Vector3(-9.0, 46.0, -6.0), wall, 8)
	_cyl(root, 0.0, 2.5, 14.0, Vector3(-9.0, 65.0, -6.0), roof_red, 8)
	_cyl(root, 1.8, 2.6, 22.0, Vector3(9.0, 45.0, 5.0), wall, 8)
	_cyl(root, 0.0, 2.5, 12.0, Vector3(9.0, 62.0, 5.0), roof_red, 8)
	# 塔楼群
	for off in [Vector3(-16, 12, 8), Vector3(16, 14, 6), Vector3(-10, 16, -12), Vector3(14, 10, -14), Vector3(-24, 9, -2), Vector3(22, 9, -6)]:
		_cyl(root, 2.4, 3.0, 16.0, off + Vector3(0, 6, 0), wall, 10)
		_cyl(root, 0.0, 3.2, 10.0, off + Vector3(0, 19.0, 0), roof_red, 10)
	# 拱形高架石桥（通往山城）
	_build_arch_bridge(root, Vector3(-34, 10, 18), Vector3(-120, 6, 120), 8, stone)

func _build_arch_bridge(parent: Node3D, start: Vector3, end: Vector3, arches: int, mat: Material) -> void:
	var dir := end - start
	var length := dir.length()
	var mid := (start + end) * 0.5
	var yaw := atan2(dir.x, dir.z)
	var deck := Node3D.new()
	deck.position = mid
	deck.rotation.y = yaw
	parent.add_child(deck)
	_box(deck, Vector3(5.0, 2.0, length), Vector3(0, 0, 0), mat)
	# 石墩与拱形
	var spacing := length / float(arches)
	for i in range(arches + 1):
		var z := -length * 0.5 + i * spacing
		var pillar_h := 22.0 + absf(sin(float(i) * 1.3)) * 10.0
		_box(deck, Vector3(4.0, pillar_h, 3.2), Vector3(0, -pillar_h * 0.5 - 1.0, z), mat)
		if i < arches:
			# 半圆拱肋（用旋转方块近似弧线）
			for k in range(5):
				var a := PI * float(k) / 4.0
				var ax := 0.0
				var ay := -1.2 - sin(a) * 3.6
				var az := z + spacing * 0.5 - cos(a) * spacing * 0.42
				_box(deck, Vector3(3.6, 0.7, spacing * 0.2), Vector3(ax, ay, az), mat, Vector3(0.0, 0.0, 0.0))

# ---------------- 2. 巨像山谷：石像头颅/巨人遗骸 + 肋骨状白石（x=360, z=-320） ----------------
func _build_colossus_landmark() -> void:
	var root := Node3D.new()
	root.name = "ColossusValley"
	var cx := 360.0
	var cz := -320.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy - 6.0, cz)
	add_child(root)
	var stone := _mat(Color(0.82, 0.8, 0.76))
	var stone_dark := _mat(Color(0.66, 0.65, 0.62))
	var moss := _mat(Color(0.28, 0.48, 0.23))
	# 巨像头颅主岩体（体积感强的球体 + 眉骨 + 鼻梁 + 下颌）
	_sphere(root, 24.0, 56.0, Vector3(0, 34.0, 0), stone, 18)
	_box(root, Vector3(26.0, 7.0, 16.0), Vector3(0, 44.0, -16.0), stone_dark, Vector3(deg_to_rad(-18.0), 0, 0))
	_box(root, Vector3(7.0, 18.0, 12.0), Vector3(0, 28.0, -22.0), stone, Vector3(deg_to_rad(20.0), 0, 0))
	_box(root, Vector3(18.0, 6.0, 14.0), Vector3(0, 14.0, -16.0), stone_dark)
	# 眼窝阴影
	_sphere(root, 5.0, 6.0, Vector3(-8.0, 38.0, -20.0), _mat(Color(0.24, 0.28, 0.3)), 8)
	_sphere(root, 5.0, 6.0, Vector3(8.0, 38.0, -20.0), _mat(Color(0.24, 0.28, 0.3)), 8)
	# 头顶藤蔓与树木
	_sphere(root, 20.0, 14.0, Vector3(0, 60.0, 4.0), moss, 14)
	_sphere(root, 8.0, 6.0, Vector3(-14.0, 54.0, -6.0), moss, 10)
	_sphere(root, 9.0, 7.0, Vector3(15.0, 55.0, 2.0), moss, 10)
	for i in range(5):
		var t := _mat(Color(0.36, 0.27, 0.18))
		var l := _mat(Color(0.27, 0.5, 0.22))
		var bx := -16.0 + i * 8.0
		_cyl(root, 0.4, 0.7, 5.0, Vector3(bx, 64.0, 4.0), t, 6)
		_sphere(root, 3.0, 4.2, Vector3(bx, 68.0, 4.0), l, 8)
	# 垂落的藤蔓（细长绿色方块）
	for i in range(6):
		_box(root, Vector3(0.8, 10.0 + i * 1.5, 0.8), Vector3(-18.0 + i * 7.0, 36.0 - i, -22.0), moss)
	# 山谷里如肋骨般的巨大白石
	for i in range(12):
		var t := float(i) / 11.0
		var rx := -40.0 + i * 10.0
		var rz := 26.0 + sin(t * PI) * 16.0
		var h := 26.0 * (1.0 - t * 0.4)
		_box(root, Vector3(2.6, h, 4.6), Vector3(rx, h * 0.45, rz), stone, Vector3(deg_to_rad(-22.0), 0, deg_to_rad(18.0)))
		_box(root, Vector3(2.2, h * 0.7, 3.8), Vector3(rx + 1.8, h * 0.2, rz + 3.0), stone_dark, Vector3(deg_to_rad(-12.0), 0, deg_to_rad(30.0)))
	# 巨像守卫战斗场地（石柱阵列）
	for i in range(8):
		var a := (float(i) / 8.0) * TAU
		var px := cos(a) * 24.0
		var pz := sin(a) * 24.0 + 20.0
		_box(root, Vector3(2.4, 12.0, 2.4), Vector3(px, 5.5, pz), stone_dark)
		_box(root, Vector3(3.2, 1.0, 3.2), Vector3(px, 12.0, pz), stone)
	# 遗迹石门
	_box(root, Vector3(1.8, 10.0, 1.8), Vector3(-52.0, 5.0, 34.0), stone)
	_box(root, Vector3(1.8, 10.0, 1.8), Vector3(-46.0, 5.0, 34.0), stone)
	_box(root, Vector3(8.0, 1.6, 2.2), Vector3(-49.0, 10.8, 34.0), stone)

# ---------------- 4. 云海高地：悬空长拱桥（x=-520, z=-620） ----------------
func _build_cloud_bridge() -> void:
	var root := Node3D.new()
	root.name = "CloudSeaBridge"
	var cx := -520.0
	var cz := -620.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy, cz)
	add_child(root)
	var stone := _mat(Color(0.86, 0.85, 0.82))
	var stone_dark := _mat(Color(0.66, 0.66, 0.64))
	# 悬空石拱桥：沿 z 方向延伸 260m，桥面略呈弧形
	var bridge_len := 260.0
	var segs := 26
	for i in range(segs):
		var t := float(i) / float(segs - 1)
		var bz := -bridge_len * 0.5 + t * bridge_len
		var arch_y := sin(t * PI) * 14.0
		var b := Node3D.new()
		b.position = Vector3(0.0, arch_y, bz)
		root.add_child(b)
		_box(b, Vector3(7.0, 1.4, 11.0), Vector3(0, 0, 0), stone)
		# 两侧护栏
		_box(b, Vector3(0.6, 1.3, 11.0), Vector3(-3.4, 1.1, 0), stone_dark)
		_box(b, Vector3(0.6, 1.3, 11.0), Vector3(3.4, 1.1, 0), stone_dark)
		# 桥墩柱（向下延伸入云海）
		if i % 2 == 0:
			_box(b, Vector3(2.6, 48.0, 2.6), Vector3(-2.4, -24.5, 0), stone_dark)
			_box(b, Vector3(2.6, 48.0, 2.6), Vector3(2.4, -24.5, 0), stone_dark)
		# 拱肋
		if i % 2 == 0 and i < segs - 1:
			for k in range(3):
				var a := PI * float(k + 1) / 4.0
				_box(b, Vector3(5.6, 0.8, 4.0), Vector3(0, -sin(a) * 3.0 - 1.0, 5.0), stone_dark)
		_add_collider(b, Vector3(7.0, 1.4, 11.0), Vector3(0, 0, 0))
	# 桥头观景平台与石拱门
	_box(root, Vector3(14.0, 1.6, 12.0), Vector3(0, 0, -bridge_len * 0.5 - 4.0), stone)
	_box(root, Vector3(1.6, 12.0, 1.6), Vector3(-5.0, 6.0, -bridge_len * 0.5 - 8.0), stone)
	_box(root, Vector3(1.6, 12.0, 1.6), Vector3(5.0, 6.0, -bridge_len * 0.5 - 8.0), stone)
	_box(root, Vector3(12.0, 1.6, 2.0), Vector3(0, 12.6, -bridge_len * 0.5 - 8.0), stone)
	# 远处浮空弧形陆地
	for i in range(3):
		var island := Node3D.new()
		island.position = Vector3(-260.0 + i * 180.0, 95.0 + i * 12.0, -200.0 - i * 120.0)
		root.add_child(island)
		var land := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 52.0 - i * 6.0
		lm.bottom_radius = 6.0
		lm.height = 34.0
		lm.radial_segments = 14
		land.mesh = lm
		land.material_override = _mat(Color(0.5, 0.58, 0.45))
		island.add_child(land)
		_sphere(island, 48.0 - i * 5.0, 10.0, Vector3(0, 17.0, 0), _mat(Color(0.42, 0.62, 0.3)), 14)
		_cyl(island, 0.0, 4.0, 18.0, Vector3(6.0, 28.0, 0), stone, 8)
	# 云海平面（半透明云层）
	var cloud := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600.0, 600.0)
	cloud.mesh = plane
	var cplane_mat := StandardMaterial3D.new()
	cplane_mat.albedo_color = Color(0.97, 0.98, 1.0, 0.88)
	cplane_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cplane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud.material_override = cplane_mat
	cloud.position = Vector3(0.0, -22.0, 0.0)
	root.add_child(cloud)
	# 鸟群
	for i in range(8):
		var bird := Node3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(1.2, 0.06, 0.35)
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.98, 0.98, 0.96)
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var lw := MeshInstance3D.new()
		lw.mesh = wm
		lw.material_override = wmat
		lw.position.x = -0.6
		bird.add_child(lw)
		var rw := MeshInstance3D.new()
		rw.mesh = wm
		rw.material_override = wmat
		rw.position.x = 0.6
		bird.add_child(rw)
		bird.set_meta("center", Vector3(0.0, 30.0 + i * 2.0, 0.0))
		bird.set_meta("radius", 30.0 + i * 4.0)
		bird.set_meta("speed", 0.25 + i * 0.02)
		bird.set_meta("phase", i * 0.8)
		root.add_child(bird)
		_birds.append(bird)

# ---------------- 5. 滨海港湾：港口与巨型白色拱桥（x=640, z=420） ----------------
func _build_harbor_landmark() -> void:
	var root := Node3D.new()
	root.name = "CoastalHarbor"
	var cx := 640.0
	var cz := 420.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, maxf(cy, 0.0) + 1.0, cz)
	add_child(root)
	var white := _mat(Color(0.93, 0.93, 0.9))
	var roof_red := _mat(Color(0.72, 0.31, 0.22))
	var wood := _mat(Color(0.42, 0.3, 0.2))
	var sail := _mat(Color(0.96, 0.94, 0.86))
	# 沿海小镇房屋
	for i in range(14):
		var a := float(i) / 14.0 * PI * 0.9 + 0.2
		var r := 55.0 + (i % 3) * 10.0
		var hx := cos(a) * r
		var hz := sin(a) * r
		var y := maxf(_ground(cx + hx, cz + hz) - cy, 0.0)
		_box(root, Vector3(6.0, 5.0, 5.0), Vector3(hx, y + 2.5, hz), white)
		var rf := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(6.8, 2.8, 5.8)
		rf.mesh = pm
		rf.material_override = roof_red
		rf.position = Vector3(hx, y + 6.4, hz)
		root.add_child(rf)
	# 港口木栈桥
	for i in range(5):
		_box(root, Vector3(3.0, 0.5, 14.0), Vector3(-40.0 + i * 16.0, 0.8, 42.0), wood)
		_box(root, Vector3(0.6, 3.0, 0.6), Vector3(-40.0 + i * 16.0, 0.5, 48.0), wood)
		_box(root, Vector3(0.6, 3.0, 0.6), Vector3(-40.0 + i * 16.0, 0.5, 36.0), wood)
	# 帆船
	for i in range(5):
		var boat := Node3D.new()
		boat.position = Vector3(-30.0 + i * 18.0, 0.6, 52.0 + (i % 2) * 12.0)
		boat.rotation.y = 0.3 * (i - 2)
		root.add_child(boat)
		_box(boat, Vector3(3.2, 1.2, 8.5), Vector3(0, 0.6, 0), wood)
		_cyl(boat, 0.14, 0.18, 9.0, Vector3(0, 5.0, 0), wood, 6)
		var sail_mi := MeshInstance3D.new()
		var sm := PrismMesh.new()
		sm.size = Vector3(4.0, 6.0, 0.1)
		sail_mi.mesh = sm
		sail_mi.material_override = sail
		sail_mi.position = Vector3(0.0, 6.0, 0.6)
		sail_mi.rotation.y = PI * 0.5
		boat.add_child(sail_mi)
	# 巨型白色拱桥横跨海湾
	var bridge := Node3D.new()
	bridge.position = Vector3(-20.0, 2.0, 20.0)
	bridge.rotation.y = 0.45
	root.add_child(bridge)
	var span := 240.0
	var arches := 3
	var per_arch := span / float(arches)
	_box(bridge, Vector3(8.0, 2.2, span), Vector3(0, 24.0, 0), white)
	for i in range(arches + 1):
		var z := -span * 0.5 + i * per_arch
		_box(bridge, Vector3(5.0, 26.0, 5.0), Vector3(0, 11.0, z), white)
		if i < arches:
			for k in range(7):
				var a := PI * float(k) / 6.0
				_box(bridge, Vector3(4.2, 1.4, per_arch / 7.0 + 0.6), Vector3(0, 22.0 - sin(a) * 11.0, z + per_arch * 0.5 - cos(a) * per_arch * 0.46), white)
	_add_collider(bridge, Vector3(8.0, 2.2, span), Vector3(0, 24.0, 0))
	# 港口哥特尖塔
	_cyl(root, 2.2, 3.2, 24.0, Vector3(52.0, 14.0, -30.0), white, 8)
	_cyl(root, 0.0, 3.0, 16.0, Vector3(52.0, 34.0, -30.0), _mat(Color(0.3, 0.36, 0.44)), 8)

# ---------------- 6. 浮空哥特大教堂（x=-380, z=380 附近高空） ----------------
func _build_floating_cathedral() -> void:
	var root := Node3D.new()
	root.name = "FloatingCathedral"
	var cx := -380.0
	var cz := 380.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy + 70.0, cz - 160.0)
	add_child(root)
	var stone := _mat(Color(0.86, 0.85, 0.82))
	var stone_dark := _mat(Color(0.62, 0.62, 0.62))
	var glass := _mat(Color(0.45, 0.72, 0.95), 0.2, 0.3)
	# 岩石根系托起的浮岛
	_sphere(root, 34.0, 20.0, Vector3(0, -2.0, 0), _mat(Color(0.45, 0.52, 0.4)), 14)
	for i in range(7):
		var a := (float(i) / 7.0) * TAU
		var r := 10.0 + (i % 3) * 4.0
		var rx := cos(a) * r
		var rz := sin(a) * r
		_cyl(root, 1.0, 3.4 + (i % 2) * 1.5, 42.0, Vector3(rx, -28.0, rz), stone_dark, 7)
		_cyl(root, 0.4, 1.2, 16.0, Vector3(rx * 1.3, -56.0, rz * 1.3), stone_dark, 6)
	# 教堂主体
	_box(root, Vector3(18.0, 16.0, 32.0), Vector3(0, 14.0, 0), stone)
	# 双塔
	for side in [-1.0, 1.0]:
		_box(root, Vector3(6.0, 28.0, 6.0), Vector3(side * 8.0, 26.0, -14.0), stone)
		_cyl(root, 0.0, 4.6, 20.0, Vector3(side * 8.0, 50.0, -14.0), stone_dark, 4)
		# 玫瑰窗
		var rw := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.6
		cm.bottom_radius = 2.6
		cm.height = 0.3
		cm.radial_segments = 12
		rw.mesh = cm
		rw.material_override = glass
		rw.rotation.x = PI * 0.5
		rw.position = Vector3(side * 8.0, 26.0, -17.2)
		root.add_child(rw)
	# 飞扶壁
	for side in [-1.0, 1.0]:
		for i in range(3):
			_box(root, Vector3(1.2, 12.0, 1.2), Vector3(side * 13.0, 12.0, -8.0 + i * 8.0), stone_dark)
			_box(root, Vector3(6.0, 1.0, 1.4), Vector3(side * 10.5, 18.0, -8.0 + i * 8.0), stone_dark, Vector3(0, 0, side * 0.4))
	# 中殿尖塔
	_cyl(root, 2.2, 3.2, 22.0, Vector3(0, 34.0, 6.0), stone, 8)
	_cyl(root, 0.0, 3.0, 18.0, Vector3(0, 54.0, 6.0), stone_dark, 8)
	# 环绕的云团
	var cloud_mat := _mat(Color(0.97, 0.98, 1.0), 0.95)
	for i in range(6):
		var a := (float(i) / 6.0) * TAU
		_sphere(root, 12.0, 9.0, Vector3(cos(a) * 42.0, -6.0 + (i % 2) * 4.0, sin(a) * 42.0), cloud_mat, 10)
	# 环绕鸟群
	for i in range(6):
		var bird := Node3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(1.2, 0.06, 0.35)
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.98, 0.98, 0.96)
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var lw := MeshInstance3D.new()
		lw.mesh = wm
		lw.material_override = wmat
		lw.position.x = -0.6
		bird.add_child(lw)
		var rw2 := MeshInstance3D.new()
		rw2.mesh = wm
		rw2.material_override = wmat
		rw2.position.x = 0.6
		bird.add_child(rw2)
		bird.set_meta("center", Vector3(0.0, 20.0, 0.0))
		bird.set_meta("radius", 48.0 + i * 3.0)
		bird.set_meta("speed", 0.3 + i * 0.02)
		bird.set_meta("phase", i * 1.1)
		root.add_child(bird)
		_birds.append(bird)

# ---------------- 7. 白色巨塔城墙群（古城废墟，x=-380, z=380 附近） ----------------
func _build_white_towers() -> void:
	var root := Node3D.new()
	root.name = "AncientRuins"
	var cx := -380.0
	var cz := 380.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy, cz)
	add_child(root)
	var white := _mat(Color(0.9, 0.89, 0.86))
	var dark := _mat(Color(0.6, 0.6, 0.58))
	var moss := _mat(Color(0.3, 0.46, 0.26))
	# 高耸的白色巨塔城墙群
	var tower_positions := [
		Vector3(-26, 0, -12), Vector3(0, 0, -24), Vector3(26, 0, -12),
		Vector3(-14, 0, 16), Vector3(16, 0, 18), Vector3(0, 0, 0),
	]
	for i in range(tower_positions.size()):
		var tp: Vector3 = tower_positions[i]
		var h := 34.0 + (i % 3) * 12.0
		_box(root, Vector3(9.0, h, 9.0), tp + Vector3(0, h * 0.5, 0), white)
		# 塔顶雉堞
		for k in range(4):
			var off := Vector3(cos(k * PI * 0.5) * 4.2, h + 0.9, sin(k * PI * 0.5) * 4.2)
			_box(root, Vector3(2.6, 1.8, 2.6), tp + off, dark)
		# 尖顶
		if i % 2 == 0:
			_cyl(root, 0.0, 5.0, 12.0, tp + Vector3(0, h + 6.0, 0), dark, 4)
		# 塔身窗洞
		for w in range(3):
			_box(root, Vector3(1.4, 2.6, 0.3), tp + Vector3(0, 8.0 + w * 8.0, -4.55), dark)
		# 塔顶苔藓
		_box(root, Vector3(9.2, 0.8, 9.2), tp + Vector3(0, h + 0.3, 0), moss)
	# 连接城墙
	for i in range(tower_positions.size() - 1):
		var a: Vector3 = tower_positions[i]
		var b: Vector3 = tower_positions[i + 1]
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var yaw := atan2(b.x - a.x, b.z - a.z)
		_box(root, Vector3(2.2, 14.0, length), mid + Vector3(0, 7.0, 0), white, Vector3(0, yaw, 0))
	# 废墟残柱与拱门
	for i in range(8):
		var a := (float(i) / 8.0) * TAU
		var r := 34.0 + (i % 2) * 6.0
		_box(root, Vector3(2.2, 8.0 + (i % 3) * 3.0, 2.2), Vector3(cos(a) * r, 4.0, sin(a) * r), dark)
	# 哥特废墟大厅
	_box(root, Vector3(14.0, 12.0, 20.0), Vector3(40.0, 6.0, 34.0), white, Vector3(0, 0.4, 0))
	_cyl(root, 0.0, 5.0, 14.0, Vector3(40.0, 19.0, 34.0), dark, 4)
	# 鸟群环绕
	for i in range(10):
		var bird := Node3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(1.2, 0.06, 0.35)
		var wmat := StandardMaterial3D.new()
		wmat.albedo_color = Color(0.98, 0.98, 0.96)
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var lw := MeshInstance3D.new()
		lw.mesh = wm
		lw.material_override = wmat
		lw.position.x = -0.6
		bird.add_child(lw)
		var rw3 := MeshInstance3D.new()
		rw3.mesh = wm
		rw3.material_override = wmat
		rw3.position.x = 0.6
		bird.add_child(rw3)
		bird.set_meta("center", Vector3(0.0, 38.0 + (i % 3) * 6.0, 0.0))
		bird.set_meta("radius", 24.0 + i * 2.0)
		bird.set_meta("speed", 0.3 + i * 0.03)
		bird.set_meta("phase", i * 0.7)
		root.add_child(bird)
		_birds.append(bird)

# ---------------- 观景塔 ----------------
func _build_watchtowers() -> void:
	var tower_spots := [
		{"id": "tower_plain", "name": "金色原野观景塔", "pos": Vector2(32.0, -66.0)},
		{"id": "tower_hills", "name": "野花丘陵观景塔", "pos": Vector2(-290.0, -190.0)},
		{"id": "tower_valley", "name": "巨像山谷观景塔", "pos": Vector2(300.0, -280.0)},
		{"id": "tower_cloud", "name": "云海高地观景塔", "pos": Vector2(-460.0, -560.0)},
		{"id": "tower_harbor", "name": "滨海港湾灯塔", "pos": Vector2(600.0, 380.0)},
		{"id": "tower_ruins", "name": "古城废墟观景塔", "pos": Vector2(-340.0, 350.0)},
	]
	var stone := _mat(Color(0.84, 0.82, 0.78))
	var wood := _mat(Color(0.46, 0.32, 0.2))
	var roof := _mat(Color(0.7, 0.3, 0.22))
	for t in tower_spots:
		var p: Vector2 = t["pos"]
		var y := _ground(p.x, p.y)
		var root := Node3D.new()
		root.name = "WatchTower_" + str(t["id"])
		root.position = Vector3(p.x, y, p.y)
		root.add_to_group("watchtowers")
		root.set_meta("tower_id", str(t["id"]))
		root.set_meta("tower_name", str(t["name"]))
		add_child(root)
		var h := 26.0
		# 石砌塔身（可攀爬）
		_cyl(root, 2.6, 3.4, h, Vector3(0, h * 0.5, 0), stone, 12)
		# 螺旋石阶（外挂，可走上去）
		for i in range(int(h)):
			var a := float(i) * 0.55
			var step := _box(root, Vector3(2.4, 0.35, 1.4), Vector3(cos(a) * 3.4, 0.5 + i * 1.0, sin(a) * 3.4), stone, Vector3(0, -a, 0))
			_add_collider(root, Vector3(2.4, 0.35, 1.4), Vector3(cos(a) * 3.4, 0.5 + i * 1.0, sin(a) * 3.4))
		# 塔顶平台
		_cyl(root, 4.2, 4.2, 0.8, Vector3(0, h + 0.4, 0), wood, 12)
		_add_collider(root, Vector3(8.0, 0.8, 8.0), Vector3(0, h + 0.4, 0))
		# 塔顶栏杆
		for i in range(8):
			var a := (float(i) / 8.0) * TAU
			_box(root, Vector3(0.25, 1.2, 0.25), Vector3(cos(a) * 4.0, h + 1.3, sin(a) * 4.0), wood)
		# 尖顶小亭
		_cyl(root, 0.0, 4.6, 4.0, Vector3(0, h + 3.2, 0), roof, 8)
		# 顶部发光水晶（解锁提示）
		var crystal := _sphere(root, 0.5, 1.0, Vector3(0, h + 1.6, 0), _mat(Color(1.0, 0.86, 0.4), 0.2, 0.4), 8)
		crystal.add_to_group("tower_crystals")
		# 塔顶交互检测区
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 5.0
		cs.shape = sphere
		area.add_child(cs)
		area.position = Vector3(0, h + 1.5, 0)
		area.collision_layer = 0
		area.collision_mask = 2
		root.add_child(area)
		var tid := str(t["id"])
		var tname := str(t["name"])
		area.body_entered.connect(func(body):
			if body.is_in_group("player"):
				_on_tower_summit(tid, tname, Vector3(p.x, y, p.y))
		)

func _on_tower_summit(tower_id: String, tower_name: String, pos: Vector3) -> void:
	if EventBus.get_meta("tower_" + tower_id, false):
		return
	EventBus.set_meta("tower_" + tower_id, true)
	EventBus.notify.emit("登上 %s，区域地图已点亮！" % tower_name)
	AudioManager.play_sfx("achievement", pos)
	EventBus.map_revealed.emit(pos, 260.0)
	EventBus.landmark_discovered.emit(tower_id, tower_name)
	AchievementManager.notify_tower_climbed(tower_id)

# ---------------- 营火 ----------------
func _build_campfires() -> void:
	var spots := [
		Vector3(4.0, 0.0, 8.0),
		Vector3(-290.0, 0.0, -210.0),
		Vector3(330.0, 0.0, -300.0),
		Vector3(-500.0, 0.0, -590.0),
		Vector3(620.0, 0.0, 400.0),
		Vector3(-370.0, 0.0, 370.0),
	]
	for i in range(spots.size()):
		var p: Vector3 = spots[i]
		var y := _ground(p.x, p.z)
		var root := Node3D.new()
		root.name = "Campfire_%d" % i
		root.position = Vector3(p.x, y, p.z)
		add_child(root)
		var stone := _mat(Color(0.55, 0.54, 0.52))
		var wood := _mat(Color(0.36, 0.25, 0.16))
		for k in range(6):
			var a := float(k) / 6.0 * TAU
			_sphere(root, 0.28, 0.35, Vector3(cos(a) * 0.75, 0.12, sin(a) * 0.75), stone, 6)
		for k in range(3):
			_box(root, Vector3(0.16, 0.8, 0.16), Vector3(0, 0.35, 0), wood, Vector3(0.5, k * 1.05, 0.2))
		var flame := _sphere(root, 0.35, 0.9, Vector3(0, 0.85, 0), _mat(Color(1.0, 0.55, 0.15), 0.4, 0.0), 8)
		flame.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.65, 0.3)
		light.light_energy = 2.0
		light.omni_range = 10.0
		light.position = Vector3(0, 1.2, 0)
		root.add_child(light)
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 3.0
		cs.shape = sphere
		area.add_child(cs)
		area.position = Vector3(0, 1.0, 0)
		area.collision_layer = 0
		area.collision_mask = 2
		root.add_child(area)
		var cid := "campfire_%d" % i
		var cpos := Vector3(p.x, y, p.z)
		area.body_entered.connect(func(body):
			if body.is_in_group("player"):
				_on_campfire_enter(cid, cpos, body)
		)

func _on_campfire_enter(campfire_id: String, pos: Vector3, body: Node) -> void:
	if EventBus.get_meta("campfire_active_" + campfire_id, false):
		return
	EventBus.set_meta("campfire_active_" + campfire_id, true)
	if body.has_method("heal"):
		body.heal(body.get_max_hp())
		body.restore_stamina(body.get_max_stamina())
	var main := get_tree().get_first_node_in_group("main_world")
	if main and main.has_method("set_respawn_point"):
		main.set_respawn_point(pos + Vector3.UP * 0.6)
	EventBus.campfire_activated.emit(campfire_id)
	EventBus.notify.emit("营火已激活：生命恢复，已设为复活点")

# ---------------- 可采集物：草药 / 矿石 / 野果 / 鱼 ----------------
func _build_collectibles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261222
	var herb_mat := _mat(Color(0.86, 0.3, 0.35))
	var herb_blue := _mat(Color(0.38, 0.58, 0.95))
	var ore_mat := _mat(Color(0.55, 0.58, 0.64), 0.5, 0.5)
	var mythril_mat := _mat(Color(0.55, 0.8, 0.95), 0.3, 0.7)
	var berry_mat := _mat(Color(0.72, 0.22, 0.3))
	var root := Node3D.new()
	root.name = "Collectibles"
	add_child(root)
	# 在各群系周围生成
	var clusters := [
		{"center": Vector2(0, -20), "r": 120.0, "count": 18, "type": "herb_red"},
		{"center": Vector2(-320, -220), "r": 140.0, "count": 22, "type": "herb_red"},
		{"center": Vector2(-320, -220), "r": 140.0, "count": 12, "type": "herb_blue"},
		{"center": Vector2(360, -320), "r": 150.0, "count": 18, "type": "iron_ore"},
		{"center": Vector2(-520, -620), "r": 130.0, "count": 14, "type": "mythril_ore"},
		{"center": Vector2(640, 420), "r": 160.0, "count": 14, "type": "river_fish"},
		{"center": Vector2(-380, 380), "r": 140.0, "count": 12, "type": "iron_ore"},
		{"center": Vector2(0, -20), "r": 100.0, "count": 14, "type": "wild_berry"},
	]
	for cl in clusters:
		var c: Vector2 = cl["center"]
		var r: float = cl["r"]
		var item_type: String = cl["type"]
		for i in range(int(cl["count"])):
			var a := rng.randf_range(0.0, TAU)
			var d := rng.randf_range(10.0, r)
			var x := c.x + cos(a) * d
			var z := c.y + sin(a) * d
			var y := _ground(x, z)
			if item_type == "river_fish":
				# 鱼放在港湾浅水/码头附近
				y = 0.6
			var node := Node3D.new()
			node.position = Vector3(x, y, z)
			root.add_child(node)
			var visual := MeshInstance3D.new()
			match item_type:
				"herb_red", "herb_blue":
					var m := SphereMesh.new()
					m.radius = 0.28
					m.height = 0.5
					visual.mesh = m
					visual.material_override = herb_mat if item_type == "herb_red" else herb_blue
					visual.position.y = 0.3
				"iron_ore", "mythril_ore":
					var m := BoxMesh.new()
					m.size = Vector3(0.8, 0.65, 0.7)
					visual.mesh = m
					visual.material_override = ore_mat if item_type == "iron_ore" else mythril_mat
					visual.position.y = 0.3
					visual.rotation = Vector3(0.2, rng.randf() * TAU, 0.15)
				"wild_berry":
					var m := SphereMesh.new()
					m.radius = 0.3
					m.height = 0.45
					visual.mesh = m
					visual.material_override = berry_mat
					visual.position.y = 0.35
				"river_fish":
					var m := BoxMesh.new()
					m.size = Vector3(0.15, 0.15, 0.55)
					visual.mesh = m
					visual.material_override = _mat(Color(0.55, 0.72, 0.85))
					visual.position.y = 0.15
			node.add_child(visual)
			var area := Area3D.new()
			var cs := CollisionShape3D.new()
			var sphere := SphereShape3D.new()
			sphere.radius = 1.6
			cs.shape = sphere
			area.add_child(cs)
			area.position = Vector3(0, 0.6, 0)
			area.collision_layer = 0
			area.collision_mask = 2
			node.add_child(area)
			area.body_entered.connect(func(body):
				if not node.visible or not body.is_in_group("player"):
					return
				node.visible = false
				InventoryManager.add_item(item_type, 1)
				AudioManager.play_sfx("collect", node.global_position)
				# 60 秒后重新生长
				var t := get_tree().create_timer(60.0)
				t.timeout.connect(func(): if is_instance_valid(node): node.visible = true)
			)

# ---------------- 遗迹宝箱 ----------------
func _build_ruin_chests() -> void:
	var spots := [
		Vector3(340.0, 0.0, -340.0),
		Vector3(-400.0, 0.0, 420.0),
		Vector3(-540.0, 0.0, -650.0),
		Vector3(620.0, 0.0, 460.0),
		Vector3(-300.0, 0.0, -180.0),
	]
	var wood := _mat(Color(0.48, 0.32, 0.18))
	var gold := _mat(Color(0.95, 0.78, 0.3), 0.3, 0.7)
	for i in range(spots.size()):
		var p: Vector3 = spots[i]
		var y := _ground(p.x, p.z)
		var root := Node3D.new()
		root.name = "RuinChest_%d" % i
		root.position = Vector3(p.x, y, p.z)
		add_child(root)
		_box(root, Vector3(1.2, 0.7, 0.8), Vector3(0, 0.35, 0), wood)
		_box(root, Vector3(1.26, 0.18, 0.86), Vector3(0, 0.75, 0), wood)
		_box(root, Vector3(1.28, 0.1, 0.88), Vector3(0, 0.62, 0), gold)
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 2.5
		cs.shape = sphere
		area.add_child(cs)
		area.position = Vector3(0, 0.8, 0)
		area.collision_layer = 0
		area.collision_mask = 2
		root.add_child(area)
		var chest_id := "chest_%d" % i
		area.body_entered.connect(func(body):
			if EventBus.get_meta(chest_id, false) or not body.is_in_group("player"):
				return
			EventBus.set_meta(chest_id, true)
			AudioManager.play_sfx("chest_open", p)
			EventBus.notify.emit("发现遗迹宝箱！")
			InventoryManager.add_gold(30)
			EventBus.loot_dropped.emit("healing_potion", 1, p)
			EventBus.loot_dropped.emit("iron_ore", 2, p)
			if i == 0:
				InventoryManager.unlock_weapon("greatsword")
			elif i == 1:
				InventoryManager.unlock_weapon("spear")
			elif i == 2:
				InventoryManager.unlock_weapon("sword_shield")
			root.queue_free()
		)
