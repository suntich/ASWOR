class_name BiomeLandmarks
extends Node3D
## 六大群系奇观地标与探索点构建器（M5 美术重做版）：
## 1 巨像头颅/肋骨 2 云海长拱桥 3 圆形山城与风车 4 沿海港口与白色拱桥 5 浮空哥特大教堂 6 白色巨塔城墙群
## 另含观景塔（登顶解锁地图）、营火（存档/恢复）、遗迹宝箱、可采集草药/矿石/野果/鱼。

var _terrain: TerrainGenerator
var _windmill_blades: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _time: float = 0.0
var _mat_wall: StandardMaterial3D
var _mat_plaster: StandardMaterial3D
var _mat_roof_red: StandardMaterial3D
var _mat_roof_slate: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_stone_dark: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_wood_dark: StandardMaterial3D
var _mat_win: StandardMaterial3D
var _mat_moss: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_white: StandardMaterial3D
var _mat_sail: StandardMaterial3D

func _ready() -> void:
	_terrain = get_tree().get_first_node_in_group("terrain") as TerrainGenerator
	if _terrain == null:
		_terrain = TerrainGenerator.new()
	_init_materials()
	_build_all()

func _init_materials() -> void:
	_mat_plaster = BuildingKit.mat(Color(0.93, 0.90, 0.82))
	_mat_wall = BuildingKit.mat(Color(0.86, 0.83, 0.76))
	_mat_roof_red = BuildingKit.mat(Color(0.70, 0.29, 0.20))
	_mat_roof_slate = BuildingKit.mat(Color(0.25, 0.31, 0.42))
	_mat_stone = BuildingKit.mat(Color(0.80, 0.77, 0.70))
	_mat_stone_dark = BuildingKit.mat(Color(0.55, 0.54, 0.50))
	_mat_wood = BuildingKit.mat(Color(0.45, 0.30, 0.18))
	_mat_wood_dark = BuildingKit.mat(Color(0.30, 0.20, 0.12))
	_mat_win = BuildingKit.mat(Color(1.0, 0.82, 0.45), 0.35, 0.1)
	_mat_moss = BuildingKit.mat(Color(0.27, 0.46, 0.22))
	_mat_gold = BuildingKit.mat(Color(0.93, 0.75, 0.30), 0.35, 0.6)
	_mat_white = BuildingKit.mat(Color(0.93, 0.92, 0.88))
	_mat_sail = BuildingKit.mat(Color(0.96, 0.94, 0.86))

func _process(delta: float) -> void:
	_time += delta
	for b in _windmill_blades:
		if is_instance_valid(b):
			b.rotate_z(delta * 0.55)
	for bird in _birds:
		if is_instance_valid(bird):
			var center: Vector3 = bird.get_meta("center")
			var r: float = bird.get_meta("radius")
			var speed: float = bird.get_meta("speed")
			var phase: float = bird.get_meta("phase")
			var a := _time * speed + phase
			bird.position = center + Vector3(cos(a) * r, sin(a * 2.0) * 3.0, sin(a) * r)
			bird.rotation.y = -a

func _ground(x: float, z: float) -> float:
	return _terrain.sample_height(x, z)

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
	# 农舍：带双坡红瓦屋顶、半木梁、拱窗、烟囱、门廊
	var spots := [[Vector2(-24, -30), 0.35], [Vector2(26, -46), -0.45], [Vector2(-18, -90), 0.2], [Vector2(40, -15), 0.7], [Vector2(-48, 5), -0.25], [Vector2(58, -70), 0.1]]
	for sp in spots:
		var p: Vector2 = sp[0]
		var y := _ground(p.x, p.y)
		var c := Node3D.new()
		c.position = Vector3(p.x, y - 0.15, p.y)
		c.rotation.y = sp[1]
		root.add_child(c)
		_build_cottage(c, 6.5, 4.4, 5.4)
	# 风车群
	for sp in [[Vector2(-50, -78), 0.5], [Vector2(56, -100), -0.3], [Vector2(-74, -122), 0.8], [Vector2(30, -140), 0.2], [Vector2(-110, -40), 0.1], [Vector2(88, -160), 0.4]]:
		_build_windmill(root, sp[0], sp[1])
	# 路径围栏
	_build_fences(root)
	# 树木（多球树冠 + 树干）
	_build_trees(root, [Vector2(-18, -22), Vector2(-34, -40), Vector2(22, -38), Vector2(38, -62), Vector2(-26, -84), Vector2(16, -112), Vector2(-60, -20), Vector2(60, -60), Vector2(-8, -150), Vector2(90, -20), Vector2(72, -18), Vector2(-86, -70)])
	# 牛羊
	_build_farm_animals(root, [Vector2(-20, -22), Vector2(24, -40), Vector2(-14, -86), Vector2(44, -10), Vector2(60, -90)])

func _build_cottage(parent: Node3D, w: float, h: float, d: float) -> void:
	# 主体白墙
	BuildingKit.box(parent, Vector3(w, h, d), Vector3(0, h * 0.5, 0), _mat_plaster)
	# 石砌基座
	BuildingKit.box(parent, Vector3(w + 0.25, 0.7, d + 0.25), Vector3(0, 0.35, 0), _mat_stone)
	# 半木梁（正面与侧面）
	BuildingKit.add_timber_frame(parent, Vector3(w, h, d), _mat_wood)
	# 双坡红瓦屋顶（屋脊沿 z 轴，正面山墙朝路）
	var roof := Node3D.new()
	roof.position = Vector3(0, h, 0)
	parent.add_child(roof)
	var roof_h := 2.8
	var slope := sqrt(pow(w * 0.5 + 0.4, 2.0) + roof_h * roof_h)
	var ang := atan2(roof_h, w * 0.5 + 0.4)
	for side in [-1.0, 1.0]:
		BuildingKit.box(roof, Vector3(slope, 0.22, d + 0.8), Vector3(side * (w * 0.25 + 0.1), roof_h * 0.5, 0), _mat_roof_red, Vector3(0, 0, side * -ang))
	# 前后山墙
	BuildingKit.prism(roof, Vector3(w, roof_h, 0.25), Vector3(0, roof_h * 0.5, d * 0.5 - 0.05), _mat_plaster)
	BuildingKit.prism(roof, Vector3(w, roof_h, 0.25), Vector3(0, roof_h * 0.5, -d * 0.5 + 0.05), _mat_plaster)
	# 屋脊木条
	BuildingKit.box(roof, Vector3(0.22, 0.22, d + 0.9), Vector3(0, roof_h + 0.08, 0), _mat_wood_dark)
	# 烟囱
	BuildingKit.box(parent, Vector3(0.8, 2.6, 0.8), Vector3(w * 0.28, h + roof_h * 0.55, -d * 0.2), _mat_stone)
	BuildingKit.box(parent, Vector3(0.95, 0.18, 0.95), Vector3(w * 0.28, h + roof_h * 0.55 + 1.35, -d * 0.2), _mat_stone_dark)
	# 正面门窗（朝 +z）
	BuildingKit.box(parent, Vector3(1.1, 2.0, 0.14), Vector3(0, 1.1, d * 0.5 + 0.05), _mat_wood_dark)
	BuildingKit.box(parent, Vector3(1.3, 0.16, 0.5), Vector3(0, 2.25, d * 0.5 + 0.25), _mat_wood)
	# 拱窗
	for wx in [-1.9, 1.9]:
		BuildingKit.box(parent, Vector3(0.9, 1.25, 0.1), Vector3(wx, 2.4, d * 0.5 + 0.06), _mat_win)
		BuildingKit.prism(parent, Vector3(0.9, 0.5, 0.1), Vector3(wx, 3.2, d * 0.5 + 0.06), _mat_win)
		BuildingKit.box(parent, Vector3(1.1, 0.1, 0.16), Vector3(wx, 1.72, d * 0.5 + 0.08), _mat_wood_dark)
	# 侧面窗
	for wz in [-1.0, 1.0]:
		BuildingKit.box(parent, Vector3(0.1, 1.1, 0.8), Vector3(w * 0.5 + 0.06, 2.5, wz), _mat_win)
		BuildingKit.box(parent, Vector3(0.1, 1.1, 0.8), Vector3(-w * 0.5 - 0.06, 2.5, wz), _mat_win)
	# 门廊小棚
	BuildingKit.box(parent, Vector3(2.2, 0.14, 1.0), Vector3(0, 2.55, d * 0.5 + 0.55), _mat_roof_red, Vector3(deg_to_rad(-15.0), 0, 0))
	for px in [-0.95, 0.95]:
		BuildingKit.box(parent, Vector3(0.14, 2.3, 0.14), Vector3(px, 1.15, d * 0.5 + 0.9), _mat_wood)
	# 窗下花箱
	BuildingKit.box(parent, Vector3(1.0, 0.22, 0.3), Vector3(-1.9, 1.72, d * 0.5 + 0.2), _mat_wood)
	BuildingKit.sphere(parent, 0.22, 0.3, Vector3(-1.9, 1.95, d * 0.5 + 0.2), BuildingKit.mat(Color(0.88, 0.3, 0.28)), 6)
	BuildingKit.add_box_collider(parent, Vector3(w, h + roof_h, d), Vector3(0, (h + roof_h) * 0.5, 0))

func _build_windmill(parent: Node3D, p: Vector2, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = Vector3(p.x, _ground(p.x, p.y) - 0.2, p.y)
	root.rotation.y = rot_y
	parent.add_child(root)
	# 石砌基座与白塔身
	BuildingKit.cyl(root, 2.5, 3.0, 3.0, Vector3(0, 1.5, 0), _mat_stone, 12)
	BuildingKit.cyl(root, 1.7, 2.4, 9.5, Vector3(0, 7.75, 0), _mat_plaster, 14)
	BuildingKit.cyl(root, 2.0, 2.0, 0.3, Vector3(0, 4.2, 0), _mat_wood, 14)
	# 红瓦帽顶
	BuildingKit.cyl(root, 0.0, 2.3, 3.4, Vector3(0, 14.2, 0), _mat_roof_red, 12)
	BuildingKit.sphere(root, 0.25, 0.5, Vector3(0, 16.0, 0), _mat_gold, 6)
	# 小窗与门
	BuildingKit.box(root, Vector3(0.7, 1.3, 0.14), Vector3(0, 2.2, 2.35), _mat_wood_dark)
	BuildingKit.box(root, Vector3(0.65, 0.9, 0.14), Vector3(0, 7.0, 2.05), _mat_win)
	# 四叶帆布风车
	var hub := BuildingKit.windmill_blades(root, Vector3(0.0, 11.6, 2.3), 1.0)
	_windmill_blades.append(hub)
	BuildingKit.cyl(root, 0.3, 0.3, 0.6, Vector3(0, 11.6, 2.3), _mat_wood_dark, 8)
	BuildingKit.add_box_collider(root, Vector3(4.0, 14.0, 4.0), Vector3(0, 7.0, 0))

func _build_fences(root: Node3D) -> void:
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.16, 1.1, 0.16)
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.08, 0.1, 3.2)
	for side: float in [-1.0, 1.0]:
		for i in range(18):
			var z := 6.0 - i * 3.2
			var path_x := sin(z * 0.011) * 16.0 + sin(z * 0.023) * 7.0
			var x := path_x + side * 3.6
			var y := _ground(x, z)
			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = _mat_wood
			post.position = Vector3(x, y + 0.5, z)
			root.add_child(post)
			if i < 17:
				for ry in [0.45, 0.82]:
					var rail := MeshInstance3D.new()
					rail.mesh = rail_mesh
					rail.material_override = _mat_wood
					rail.position = Vector3(x, y + ry, z - 1.6)
					root.add_child(rail)

func _build_trees(parent: Node3D, spots: Array) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.20
	trunk.bottom_radius = 0.38
	trunk.height = 3.4
	var crown_a := SphereMesh.new()
	crown_a.radius = 2.5
	crown_a.height = 4.4
	crown_a.radial_segments = 10
	crown_a.rings = 6
	var crown_b := SphereMesh.new()
	crown_b.radius = 1.8
	crown_b.height = 3.2
	crown_b.radial_segments = 10
	crown_b.rings = 5
	var leaf := BuildingKit.mat(Color(0.26, 0.50, 0.22))
	var leaf_light := BuildingKit.mat(Color(0.40, 0.62, 0.26))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	for spot in spots:
		var p: Vector2 = spot
		var y := _ground(p.x, p.y)
		var root := Node3D.new()
		root.position = Vector3(p.x, y - 0.2, p.y)
		parent.add_child(root)
		var s := rng.randf_range(0.85, 1.3)
		root.scale = Vector3.ONE * s
		var t := MeshInstance3D.new()
		t.mesh = trunk
		t.material_override = _mat_wood_dark
		t.position.y = 1.7
		root.add_child(t)
		var c1 := MeshInstance3D.new()
		c1.mesh = crown_a
		c1.material_override = leaf
		c1.position = Vector3(0, 4.6, 0)
		root.add_child(c1)
		var c2 := MeshInstance3D.new()
		c2.mesh = crown_b
		c2.material_override = leaf_light
		c2.position = Vector3(1.2, 5.4, -0.6)
		root.add_child(c2)
		var c3 := MeshInstance3D.new()
		c3.mesh = crown_b
		c3.material_override = leaf
		c3.position = Vector3(-1.1, 5.0, 0.7)
		root.add_child(c3)

func _build_farm_animals(parent: Node3D, spots: Array) -> void:
	var white := BuildingKit.mat(Color(0.96, 0.94, 0.88))
	var brown := BuildingKit.mat(Color(0.52, 0.36, 0.24))
	for spot in spots:
		var p: Vector2 = spot
		var y := _ground(p.x, p.y)
		for k in range(2):
			var a := Node3D.new()
			a.position = Vector3(p.x + k * 2.8, y, p.y + k * 1.6)
			a.rotation.y = k * 1.3
			parent.add_child(a)
			var col := white if k == 0 else brown
			BuildingKit.box(a, Vector3(0.7, 0.55, 1.2), Vector3(0, 0.72, 0), col)
			BuildingKit.box(a, Vector3(0.42, 0.42, 0.48), Vector3(0, 1.0, -0.72), col)
			for lx in [-0.22, 0.22]:
				for lz in [-0.4, 0.4]:
					BuildingKit.box(a, Vector3(0.13, 0.5, 0.13), Vector3(lx, 0.25, lz), brown if k == 0 else white)

# ---------------- 3. 圆形山城与高塔（z = -260） ----------------
func _build_circle_city() -> void:
	var root := Node3D.new()
	root.name = "CircleMountainCity"
	var cx := 0.0
	var cz := -260.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy - 1.5, cz)
	add_child(root)
	# 圆形外城墙
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 56.0
	cm.bottom_radius = 60.0
	cm.height = 11.0
	cm.radial_segments = 40
	cm.cap_top = false
	cm.cap_bottom = false
	ring.mesh = cm
	ring.material_override = _mat_stone
	ring.position.y = 5.5
	root.add_child(ring)
	# 城墙雉堞
	for i in range(48):
		var a := float(i) / 48.0 * TAU
		var r := 55.2
		BuildingKit.box(root, Vector3(2.0, 1.4, 2.4), Vector3(cos(a) * r, 11.7, sin(a) * r), _mat_stone, Vector3(0, -a, 0))
	# 城门（朝 +z 面向出生点）
	BuildingKit.box(root, Vector3(12.0, 14.0, 5.0), Vector3(0, 7.0, 57.0), _mat_stone)
	BuildingKit.box(root, Vector3(6.0, 8.0, 6.0), Vector3(0, 4.0, 58.0), _mat_wood_dark)
	BuildingKit.prism(root, Vector3(7.0, 3.0, 6.0), Vector3(0, 10.5, 58.0), _mat_stone_dark)
	# 城内红瓦房屋（沿环形街道两圈）
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for ring_i in range(2):
		var r_min := 14.0 + ring_i * 18.0
		var count := 20 if ring_i == 0 else 26
		for i in range(count):
			var ang := float(i) / float(count) * TAU + rng.randf_range(-0.05, 0.05)
			var r := r_min + rng.randf_range(0.0, 10.0)
			var hx := cos(ang) * r
			var hz := sin(ang) * r
			if absf(hx) < 7.0 and hz > 0.0 and r > 44.0:
				continue
			var base_y := 6.0 + (1.0 - r / 60.0) * 8.0
			var h := rng.randf_range(4.0, 7.0)
			var w := rng.randf_range(4.2, 5.6)
			var d := rng.randf_range(3.8, 5.0)
			var house := Node3D.new()
			house.position = Vector3(hx, base_y, hz)
			house.rotation.y = -ang + PI * 0.5
			root.add_child(house)
			BuildingKit.box(house, Vector3(w, h, d), Vector3(0, h * 0.5, 0), _mat_plaster)
			BuildingKit.gabled_roof(house, w + 0.8, d + 0.4, 2.2, Vector3(0, h, 0), _mat_roof_red if rng.randf() > 0.2 else _mat_roof_slate, _mat_plaster)
			BuildingKit.box(house, Vector3(0.6, 1.0, 0.1), Vector3(0, h * 0.55, d * 0.5 + 0.06), _mat_win)
	# 内城高台
	BuildingKit.cyl(root, 20.0, 26.0, 12.0, Vector3(0, 15.0, 0), _mat_stone, 24)
	# 主城堡底座
	BuildingKit.box(root, Vector3(18.0, 14.0, 16.0), Vector3(0, 28.0, 0), _mat_plaster)
	BuildingKit.add_arch_windows(root, 8.05, 7.0, 30.0, 4, _mat_win)
	BuildingKit.add_arch_windows(root, -8.05, 7.0, 30.0, 4, _mat_win)
	# 哥特主尖塔
	BuildingKit.cyl(root, 3.4, 4.6, 30.0, Vector3(2.0, 50.0, 0), _mat_plaster, 12)
	for i in range(4):
		var a := float(i) / 4.0 * TAU + PI * 0.25
		BuildingKit.cyl(root, 0.8, 1.1, 18.0, Vector3(2.0 + cos(a) * 4.2, 40.0, sin(a) * 4.2), _mat_plaster, 8)
		BuildingKit.cyl(root, 0.0, 1.2, 8.0, Vector3(2.0 + cos(a) * 4.2, 53.0, sin(a) * 4.2), _mat_roof_slate, 8)
	BuildingKit.cyl(root, 0.0, 4.6, 24.0, Vector3(2.0, 77.0, 0), _mat_roof_slate, 10)
	BuildingKit.sphere(root, 0.5, 1.0, Vector3(2.0, 89.5, 0), _mat_gold, 6)
	# 飞扶壁
	for side in [-1.0, 1.0]:
		for i in range(3):
			var bz := -8.0 + i * 8.0
			BuildingKit.box(root, Vector3(1.2, 16.0, 1.2), Vector3(side * 14.0, 26.0, bz), _mat_stone_dark)
			BuildingKit.box(root, Vector3(6.0, 1.0, 1.4), Vector3(side * 11.0, 33.0, bz), _mat_stone_dark, Vector3(0, 0, side * 0.45))
	# 卫塔群
	for off in [Vector3(-16, 16, 8), Vector3(16, 16, 6), Vector3(-10, 16, -12), Vector3(14, 16, -14), Vector3(-24, 12, -2), Vector3(22, 12, -6)]:
		BuildingKit.cyl(root, 2.4, 3.0, 20.0, off + Vector3(0, 10.0, 0), _mat_plaster, 10)
		for k in range(6):
			var a := float(k) / 6.0 * TAU
			BuildingKit.box(root, Vector3(1.0, 1.2, 1.0), off + Vector3(cos(a) * 2.6, 20.6, sin(a) * 2.6), _mat_stone)
		BuildingKit.cyl(root, 0.0, 3.0, 10.0, off + Vector3(0, 26.0, 0), _mat_roof_red, 10)
	# 拱形高架石桥（通往山城）
	_build_arch_bridge(root, Vector3(-30, 8, 22), Vector3(-105, 4, 118), 7, _mat_stone)
	# 城堡旗帜
	for fx in [-6.0, 6.0]:
		BuildingKit.box(root, Vector3(0.12, 6.0, 0.12), Vector3(fx, 36.0, 8.5), _mat_wood_dark)
		BuildingKit.box(root, Vector3(2.2, 1.3, 0.08), Vector3(fx + 1.1, 38.2, 8.5), _mat_roof_red)

func _build_arch_bridge(parent: Node3D, start: Vector3, end: Vector3, arches: int, mat: Material) -> void:
	var dir := end - start
	var length := dir.length()
	var mid := (start + end) * 0.5
	var yaw := atan2(dir.x, dir.z)
	var deck := Node3D.new()
	deck.position = mid
	deck.rotation.y = yaw
	parent.add_child(deck)
	BuildingKit.box(deck, Vector3(5.0, 1.6, length), Vector3(0, 0, 0), mat)
	BuildingKit.box(deck, Vector3(0.5, 0.9, length), Vector3(-2.4, 1.0, 0), _mat_stone_dark)
	BuildingKit.box(deck, Vector3(0.5, 0.9, length), Vector3(2.4, 1.0, 0), _mat_stone_dark)
	var spacing := length / float(arches)
	for i in range(arches + 1):
		var z := -length * 0.5 + i * spacing
		BuildingKit.box(deck, Vector3(4.2, 26.0, 3.2), Vector3(0, -13.5, z), mat)
		if i < arches:
			for k in range(5):
				var a := PI * float(k + 1) / 6.0
				var ay := -1.2 - sin(a) * 4.6
				var az := z + spacing * 0.5 - cos(a) * spacing * 0.42
				BuildingKit.box(deck, Vector3(3.6, 0.8, spacing * 0.22), Vector3(0, ay, az), mat, Vector3(0, 0, 0))
	BuildingKit.add_box_collider(deck, Vector3(5.0, 1.6, length), Vector3(0, 0, 0))

# ---------------- 2. 巨像山谷：石像头颅/巨人遗骸 + 肋骨状白石（x=360, z=-320） ----------------
func _build_colossus_landmark() -> void:
	var root := Node3D.new()
	root.name = "ColossusValley"
	var cx := 360.0
	var cz := -320.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy - 6.0, cz)
	add_child(root)
	# 巨像头颅主岩体（大球 + 眉骨 + 鼻梁 + 颧骨 + 下颌）
	BuildingKit.sphere(root, 25.0, 58.0, Vector3(0, 36.0, 0), _mat_stone, 20)
	BuildingKit.box(root, Vector3(30.0, 6.0, 16.0), Vector3(0, 47.0, -17.0), _mat_stone_dark, Vector3(deg_to_rad(-20.0), 0, 0))
	BuildingKit.box(root, Vector3(7.5, 20.0, 14.0), Vector3(0, 30.0, -23.0), _mat_stone, Vector3(deg_to_rad(22.0), 0, 0))
	BuildingKit.box(root, Vector3(20.0, 7.0, 15.0), Vector3(0, 15.0, -17.0), _mat_stone_dark)
	BuildingKit.box(root, Vector3(10.0, 8.0, 10.0), Vector3(0, 20.0, -25.0), _mat_stone)
	for side in [-1.0, 1.0]:
		BuildingKit.box(root, Vector3(9.0, 7.0, 8.0), Vector3(side * 14.0, 33.0, -18.0), _mat_stone)
		BuildingKit.sphere(root, 5.2, 6.0, Vector3(side * 9.0, 41.0, -20.0), BuildingKit.mat(Color(0.20, 0.24, 0.28)), 10)
	# 头顶苔藓与树木
	BuildingKit.sphere(root, 21.0, 14.0, Vector3(0, 63.0, 4.0), _mat_moss, 16)
	BuildingKit.sphere(root, 9.0, 6.0, Vector3(-15.0, 56.0, -6.0), _mat_moss, 10)
	BuildingKit.sphere(root, 10.0, 7.0, Vector3(16.0, 57.0, 2.0), _mat_moss, 10)
	for i in range(6):
		var bx := -18.0 + i * 7.2
		BuildingKit.cyl(root, 0.4, 0.75, 5.0, Vector3(bx, 67.0, 4.0), _mat_wood_dark, 6)
		BuildingKit.sphere(root, 3.2, 4.6, Vector3(bx, 71.5, 4.0), _mat_moss, 8)
	# 垂落藤蔓
	for i in range(8):
		var fx := -22.0 + i * 6.2
		BuildingKit.box(root, Vector3(0.7, 9.0 + (i % 3) * 3.0, 0.7), Vector3(fx, 40.0 - (i % 3) * 2.0, -22.5), _mat_moss)
	# 肋骨状巨大白石
	for i in range(14):
		var t := float(i) / 13.0
		var rx := -48.0 + i * 8.6
		var rz := 26.0 + sin(t * PI) * 18.0
		var h := 30.0 * (1.0 - t * 0.35)
		BuildingKit.box(root, Vector3(2.6, h, 4.8), Vector3(rx, h * 0.42, rz), _mat_stone, Vector3(deg_to_rad(-24.0), 0, deg_to_rad(20.0)))
		BuildingKit.box(root, Vector3(2.2, h * 0.72, 3.8), Vector3(rx + 2.0, h * 0.2, rz + 3.2), _mat_stone_dark, Vector3(deg_to_rad(-12.0), 0, deg_to_rad(32.0)))
	# 巨像守卫战斗场地石柱阵列
	for i in range(10):
		var a := float(i) / 10.0 * TAU
		var px := cos(a) * 26.0
		var pz := sin(a) * 26.0 + 24.0
		BuildingKit.box(root, Vector3(2.6, 13.0, 2.6), Vector3(px, 6.0, pz), _mat_stone_dark)
		BuildingKit.box(root, Vector3(3.6, 1.0, 3.6), Vector3(px, 13.2, pz), _mat_stone)
		BuildingKit.box(root, Vector3(3.0, 0.8, 3.0), Vector3(px, 0.4, pz), _mat_stone)
	# 遗迹石门
	BuildingKit.box(root, Vector3(2.0, 11.0, 2.0), Vector3(-56.0, 5.5, 36.0), _mat_stone)
	BuildingKit.box(root, Vector3(2.0, 11.0, 2.0), Vector3(-49.0, 5.5, 36.0), _mat_stone)
	BuildingKit.box(root, Vector3(9.0, 1.8, 2.4), Vector3(-52.5, 12.0, 36.0), _mat_stone)

# ---------------- 4. 云海高地：悬空长拱桥（x=-520, z=-620） ----------------
func _build_cloud_bridge() -> void:
	var root := Node3D.new()
	root.name = "CloudSeaBridge"
	var cx := -520.0
	var cz := -620.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy, cz)
	add_child(root)
	var bridge_len := 280.0
	var segs := 28
	for i in range(segs):
		var t := float(i) / float(segs - 1)
		var bz := -bridge_len * 0.5 + t * bridge_len
		var arch_y := sin(t * PI) * 16.0
		var b := Node3D.new()
		b.position = Vector3(0.0, arch_y, bz)
		root.add_child(b)
		BuildingKit.box(b, Vector3(7.0, 1.4, 11.0), Vector3(0, 0, 0), _mat_white)
		BuildingKit.box(b, Vector3(0.55, 1.3, 11.0), Vector3(-3.4, 1.15, 0), _mat_stone_dark)
		BuildingKit.box(b, Vector3(0.55, 1.3, 11.0), Vector3(3.4, 1.15, 0), _mat_stone_dark)
		for k in range(3):
			BuildingKit.box(b, Vector3(0.35, 2.0, 0.35), Vector3(-3.4, 2.4, -4.0 + k * 4.0), _mat_stone)
			BuildingKit.box(b, Vector3(0.35, 2.0, 0.35), Vector3(3.4, 2.4, -4.0 + k * 4.0), _mat_stone)
		if i % 2 == 0:
			BuildingKit.box(b, Vector3(2.6, 56.0, 2.6), Vector3(-2.4, -28.5, 0), _mat_stone)
			BuildingKit.box(b, Vector3(2.6, 56.0, 2.6), Vector3(2.4, -28.5, 0), _mat_stone)
			BuildingKit.box(b, Vector3(6.4, 1.2, 3.2), Vector3(0, -5.0, 0), _mat_stone_dark)
		if i % 2 == 0 and i < segs - 1:
			for k in range(3):
				var a := PI * float(k + 1) / 4.0
				BuildingKit.box(b, Vector3(5.8, 0.8, 4.2), Vector3(0, -sin(a) * 3.2 - 1.0, 5.0), _mat_stone_dark)
		BuildingKit.add_box_collider(b, Vector3(7.0, 1.4, 11.0), Vector3(0, 0, 0))
	# 桥头平台与拱门
	BuildingKit.box(root, Vector3(16.0, 1.6, 14.0), Vector3(0, 0, -bridge_len * 0.5 - 5.0), _mat_white)
	BuildingKit.box(root, Vector3(1.8, 13.0, 1.8), Vector3(-6.0, 6.5, -bridge_len * 0.5 - 10.0), _mat_white)
	BuildingKit.box(root, Vector3(1.8, 13.0, 1.8), Vector3(6.0, 6.5, -bridge_len * 0.5 - 10.0), _mat_white)
	BuildingKit.box(root, Vector3(14.0, 1.8, 2.2), Vector3(0, 13.6, -bridge_len * 0.5 - 10.0), _mat_white)
	# 远处浮空弧形陆地
	for i in range(3):
		var island := Node3D.new()
		island.position = Vector3(-260.0 + i * 200.0, 110.0 + i * 14.0, -220.0 - i * 130.0)
		root.add_child(island)
		BuildingKit.cyl(island, 54.0 - i * 7.0, 6.0, 38.0, Vector3(0, 0, 0), _mat_stone_dark, 16)
		BuildingKit.sphere(island, 50.0 - i * 6.0, 12.0, Vector3(0, 20.0, 0), BuildingKit.mat(Color(0.40, 0.60, 0.28)), 16)
		BuildingKit.cyl(island, 0.0, 4.5, 20.0, Vector3(6.0, 32.0, 0), _mat_white, 8)
		BuildingKit.cyl(island, 1.4, 2.0, 12.0, Vector3(-8.0, 28.0, 4.0), _mat_white, 8)
		BuildingKit.cyl(island, 0.0, 2.2, 8.0, Vector3(-8.0, 38.0, 4.0), _mat_roof_slate, 8)
		# 浮空岛底部垂落岩根
		for k in range(3):
			var a := float(k) / 3.0 * TAU + i
			BuildingKit.cyl(island, 0.6, 2.2, 22.0, Vector3(cos(a) * 16.0, -26.0, sin(a) * 16.0), _mat_stone_dark, 6)
	# 云海平面
	var cloud := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(700.0, 700.0)
	cloud.mesh = plane
	var cplane_mat := StandardMaterial3D.new()
	cplane_mat.albedo_color = Color(0.96, 0.97, 1.0, 0.82)
	cplane_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cplane_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud.material_override = cplane_mat
	cloud.position = Vector3(0.0, -26.0, 0.0)
	root.add_child(cloud)
	# 环绕鸟群
	for i in range(10):
		_add_bird(root, Vector3(0.0, 34.0 + (i % 3) * 4.0, 0.0), 34.0 + i * 4.0, 0.22 + i * 0.015, i * 0.7)

func _add_bird(root: Node3D, center: Vector3, radius: float, speed: float, phase: float) -> void:
	var bird := Node3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(1.3, 0.06, 0.36)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.98, 0.98, 0.96)
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		w.mesh = wm
		w.material_override = wmat
		w.position.x = side * 0.65
		bird.add_child(w)
	bird.set_meta("center", center)
	bird.set_meta("radius", radius)
	bird.set_meta("speed", speed)
	bird.set_meta("phase", phase)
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
	# 沿海小镇房屋
	for i in range(18):
		var a := float(i) / 18.0 * PI * 0.95 + 0.15
		var r := 58.0 + (i % 3) * 11.0
		var hx := cos(a) * r
		var hz := sin(a) * r
		var y := maxf(_ground(cx + hx, cz + hz) - cy, 0.0)
		var h := 4.5 + (i % 3) * 0.8
		var house := Node3D.new()
		house.position = Vector3(hx, y, hz)
		house.rotation.y = -a + PI * 0.5
		root.add_child(house)
		BuildingKit.box(house, Vector3(5.5, h, 4.8), Vector3(0, h * 0.5, 0), _mat_plaster)
		BuildingKit.gabled_roof(house, 6.4, 5.4, 2.4, Vector3(0, h, 0), _mat_roof_red, _mat_plaster)
		BuildingKit.box(house, Vector3(0.8, 1.0, 0.1), Vector3(0, h * 0.55, 2.46), _mat_win)
	# 港口木栈桥
	for i in range(5):
		var px := -44.0 + i * 17.0
		BuildingKit.box(root, Vector3(3.2, 0.4, 16.0), Vector3(px, 1.0, 44.0), _mat_wood)
		for pz in [36.0, 44.0, 52.0]:
			BuildingKit.box(root, Vector3(0.6, 3.4, 0.6), Vector3(px - 1.4, 0.6, pz), _mat_wood_dark)
			BuildingKit.box(root, Vector3(0.6, 3.4, 0.6), Vector3(px + 1.4, 0.6, pz), _mat_wood_dark)
	# 帆船
	for i in range(6):
		var boat := Node3D.new()
		boat.position = Vector3(-36.0 + i * 16.0, 0.7, 56.0 + (i % 2) * 14.0)
		boat.rotation.y = 0.35 * (i - 2)
		root.add_child(boat)
		BuildingKit.box(boat, Vector3(3.2, 1.2, 9.0), Vector3(0, 0.6, 0), _mat_wood_dark)
		BuildingKit.box(boat, Vector3(2.6, 0.4, 7.0), Vector3(0, 1.25, 0), _mat_wood)
		BuildingKit.cyl(boat, 0.13, 0.17, 10.0, Vector3(0, 5.5, -0.5), _mat_wood_dark, 6)
		var sail_mi := MeshInstance3D.new()
		var sm := PrismMesh.new()
		sm.size = Vector3(4.2, 6.8, 0.1)
		sail_mi.mesh = sm
		sail_mi.material_override = _mat_sail
		sail_mi.position = Vector3(0.0, 6.4, 0.5)
		sail_mi.rotation.y = PI * 0.5
		boat.add_child(sail_mi)
		var jib := MeshInstance3D.new()
		var jm := PrismMesh.new()
		jm.size = Vector3(2.2, 4.2, 0.08)
		jib.mesh = jm
		jib.material_override = _mat_sail
		jib.position = Vector3(0.0, 4.6, -2.2)
		jib.rotation.y = PI * 0.5
		boat.add_child(jib)
	# 巨型白色拱桥横跨海湾
	var bridge := Node3D.new()
	bridge.position = Vector3(-20.0, 2.0, 20.0)
	bridge.rotation.y = 0.45
	root.add_child(bridge)
	var span := 260.0
	var arches := 3
	var per_arch := span / float(arches)
	BuildingKit.box(bridge, Vector3(8.0, 2.2, span), Vector3(0, 26.0, 0), _mat_white)
	BuildingKit.box(bridge, Vector3(0.8, 1.4, span), Vector3(-4.0, 27.8, 0), _mat_stone)
	BuildingKit.box(bridge, Vector3(0.8, 1.4, span), Vector3(4.0, 27.8, 0), _mat_stone)
	for i in range(arches + 1):
		var z := -span * 0.5 + i * per_arch
		BuildingKit.box(bridge, Vector3(5.4, 28.0, 5.4), Vector3(0, 12.0, z), _mat_white)
		BuildingKit.box(bridge, Vector3(6.4, 1.2, 6.4), Vector3(0, 26.5, z), _mat_stone)
		if i < arches:
			for k in range(9):
				var a := PI * float(k) / 8.0
				BuildingKit.box(bridge, Vector3(4.6, 1.5, per_arch / 9.0 + 0.8), Vector3(0, 24.0 - sin(a) * 12.0, z + per_arch * 0.5 - cos(a) * per_arch * 0.46), _mat_white)
	BuildingKit.add_box_collider(bridge, Vector3(8.0, 2.2, span), Vector3(0, 26.0, 0))
	# 港口哥特尖塔
	BuildingKit.box(root, Vector3(9.0, 22.0, 9.0), Vector3(56.0, 12.0, -34.0), _mat_white)
	BuildingKit.add_arch_windows(root, -29.4, 3.6, 18.0, 2, _mat_win)
	BuildingKit.cyl(root, 0.0, 5.6, 18.0, Vector3(56.0, 32.0, -34.0), _mat_roof_slate, 8)
	# 灯塔
	BuildingKit.cyl(root, 1.6, 2.2, 14.0, Vector3(-62.0, 8.0, -40.0), _mat_white, 10)
	BuildingKit.cyl(root, 2.2, 2.2, 0.6, Vector3(-62.0, 15.2, -40.0), _mat_roof_red, 10)
	BuildingKit.cyl(root, 0.0, 2.4, 3.6, Vector3(-62.0, 17.4, -40.0), _mat_roof_red, 10)

# ---------------- 6. 浮空哥特大教堂（x=-380, z=380 附近高空） ----------------
func _build_floating_cathedral() -> void:
	var root := Node3D.new()
	root.name = "FloatingCathedral"
	var cx := -380.0
	var cz := 380.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy + 78.0, cz - 170.0)
	add_child(root)
	# 岩石根系托起的浮岛
	BuildingKit.sphere(root, 38.0, 20.0, Vector3(0, -3.0, 0), BuildingKit.mat(Color(0.42, 0.50, 0.38)), 16)
	BuildingKit.sphere(root, 28.0, 14.0, Vector3(-18.0, -1.0, 6.0), BuildingKit.mat(Color(0.36, 0.46, 0.34)), 12)
	for i in range(9):
		var a := float(i) / 9.0 * TAU
		var r := 9.0 + (i % 3) * 5.0
		var rx := cos(a) * r
		var rz := sin(a) * r
		BuildingKit.cyl(root, 1.2, 4.0 + (i % 2) * 1.8, 46.0, Vector3(rx, -30.0, rz), _mat_stone_dark, 7)
		BuildingKit.cyl(root, 0.4, 1.4, 18.0, Vector3(rx * 1.35, -61.0, rz * 1.35), _mat_stone_dark, 6)
	# 教堂主体
	BuildingKit.box(root, Vector3(20.0, 18.0, 36.0), Vector3(0, 15.0, 0), _mat_white)
	BuildingKit.gabled_roof(root, 22.0, 38.0, 7.0, Vector3(0, 24.0, 0), _mat_roof_slate, _mat_white)
	# 双塔
	for side in [-1.0, 1.0]:
		BuildingKit.box(root, Vector3(6.5, 32.0, 6.5), Vector3(side * 9.0, 28.0, -15.0), _mat_white)
		BuildingKit.cyl(root, 0.0, 5.0, 22.0, Vector3(side * 9.0, 55.0, -15.0), _mat_roof_slate, 4)
		# 玫瑰窗
		var rw := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 3.0
		cm.bottom_radius = 3.0
		cm.height = 0.3
		cm.radial_segments = 12
		rw.mesh = cm
		rw.material_override = _mat_win
		rw.rotation.x = PI * 0.5
		rw.position = Vector3(side * 9.0, 28.0, -18.4)
		root.add_child(rw)
		# 飞扶壁
		for i in range(3):
			var bz := -9.0 + i * 9.0
			BuildingKit.box(root, Vector3(1.3, 14.0, 1.3), Vector3(side * 14.5, 12.0, bz), _mat_stone_dark)
			BuildingKit.box(root, Vector3(6.0, 1.0, 1.5), Vector3(side * 11.5, 19.0, bz), _mat_stone_dark, Vector3(0, 0, side * 0.42))
	# 中殿尖塔与侧尖塔
	BuildingKit.cyl(root, 2.4, 3.4, 24.0, Vector3(0, 37.0, 8.0), _mat_white, 8)
	BuildingKit.cyl(root, 0.0, 3.2, 20.0, Vector3(0, 59.0, 8.0), _mat_roof_slate, 8)
	for side in [-1.0, 1.0]:
		BuildingKit.cyl(root, 1.2, 1.8, 12.0, Vector3(side * 9.0, 38.0, 8.0), _mat_white, 8)
		BuildingKit.cyl(root, 0.0, 2.0, 10.0, Vector3(side * 9.0, 49.0, 8.0), _mat_roof_slate, 8)
	# 环绕云团（半透明扁球）
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(0.97, 0.98, 1.0, 0.55)
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(7):
		var a := float(i) / 7.0 * TAU
		var cmi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 14.0
		sm.height = 7.0
		sm.radial_segments = 12
		sm.rings = 6
		cmi.mesh = sm
		cmi.material_override = cloud_mat
		cmi.position = Vector3(cos(a) * 46.0, -8.0 + (i % 2) * 5.0, sin(a) * 46.0)
		root.add_child(cmi)
	# 鸟群
	for i in range(8):
		_add_bird(root, Vector3(0.0, 22.0, 0.0), 50.0 + i * 3.0, 0.28 + i * 0.02, i * 1.1)

# ---------------- 7. 白色巨塔城墙群（古城废墟，x=-380, z=380） ----------------
func _build_white_towers() -> void:
	var root := Node3D.new()
	root.name = "AncientRuins"
	var cx := -380.0
	var cz := 380.0
	var cy := _ground(cx, cz)
	root.position = Vector3(cx, cy, cz)
	add_child(root)
	var tower_positions := [
		Vector3(-28, 0, -14), Vector3(0, 0, -26), Vector3(28, 0, -14),
		Vector3(-15, 0, 18), Vector3(17, 0, 20), Vector3(0, 0, 0),
	]
	for i in range(tower_positions.size()):
		var tp: Vector3 = tower_positions[i]
		var h := 38.0 + (i % 3) * 12.0
		BuildingKit.box(root, Vector3(9.5, h, 9.5), tp + Vector3(0, h * 0.5, 0), _mat_white)
		BuildingKit.box(root, Vector3(10.4, 1.2, 10.4), tp + Vector3(0, h + 0.4, 0), _mat_stone)
		# 雉堞
		for k in range(4):
			var off := Vector3(cos(k * PI * 0.5) * 4.4, h + 1.4, sin(k * PI * 0.5) * 4.4)
			BuildingKit.box(root, Vector3(2.8, 1.8, 2.8), tp + off, _mat_stone_dark)
		if i % 2 == 0:
			BuildingKit.cyl(root, 0.0, 5.6, 14.0, tp + Vector3(0, h + 7.0, 0), _mat_roof_slate, 4)
		# 塔身拱窗
		for w in range(4):
			for face in [-1.0, 1.0]:
				BuildingKit.box(root, Vector3(1.3, 2.8, 0.25), tp + Vector3(0, 8.0 + w * 8.0, face * 4.78), _mat_win if w % 2 == 0 else _mat_stone_dark)
		# 苔藓
		BuildingKit.box(root, Vector3(9.7, 0.6, 9.7), tp + Vector3(0, h + 0.2, 0), _mat_moss)
		# 旗帜
		BuildingKit.box(root, Vector3(0.1, 5.0, 0.1), tp + Vector3(4.2, h + 4.0, 0), _mat_wood_dark)
		BuildingKit.box(root, Vector3(1.8, 1.0, 0.08), tp + Vector3(5.1, h + 5.8, 0), _mat_roof_red)
	# 连接城墙
	for i in range(tower_positions.size() - 1):
		var a: Vector3 = tower_positions[i]
		var b: Vector3 = tower_positions[i + 1]
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var yaw := atan2(b.x - a.x, b.z - a.z)
		BuildingKit.box(root, Vector3(2.4, 16.0, length), mid + Vector3(0, 8.0, 0), _mat_white, Vector3(0, yaw, 0))
		for k in range(int(length / 5.0)):
			var t := (float(k) + 0.5) / float(int(length / 5.0))
			var p := a.lerp(b, t)
			BuildingKit.box(root, Vector3(1.6, 1.4, 1.6), p + Vector3(0, 16.8, 0), _mat_stone)
	# 废墟残柱与拱门
	for i in range(10):
		var a := float(i) / 10.0 * TAU
		var r := 36.0 + (i % 2) * 7.0
		var h := 8.0 + (i % 3) * 3.0
		BuildingKit.box(root, Vector3(2.4, h, 2.4), Vector3(cos(a) * r, h * 0.5, sin(a) * r), _mat_stone_dark)
		BuildingKit.box(root, Vector3(3.2, 0.8, 3.2), Vector3(cos(a) * r, h + 0.4, sin(a) * r), _mat_stone)
	# 哥特废墟大厅
	BuildingKit.box(root, Vector3(15.0, 13.0, 22.0), Vector3(42.0, 6.5, 36.0), _mat_white, Vector3(0, 0.4, 0))
	BuildingKit.gabled_roof(root, 16.0, 23.0, 6.0, Vector3(42.0, 13.0, 36.0), _mat_roof_slate, _mat_white)
	BuildingKit.cyl(root, 0.0, 4.6, 14.0, Vector3(42.0, 22.0, 36.0), _mat_roof_slate, 4)
	for i in range(10):
		_add_bird(root, Vector3(0.0, 42.0 + (i % 3) * 6.0, 0.0), 26.0 + i * 2.0, 0.28 + i * 0.025, i * 0.7)

# ---------------- 观景塔 ----------------
func _build_watchtowers() -> void:
	var tower_spots := [
		{"id": "tower_plain", "name": "金色原野观景塔", "pos": Vector2(-62.0, -132.0)},
		{"id": "tower_hills", "name": "野花丘陵观景塔", "pos": Vector2(-290.0, -190.0)},
		{"id": "tower_valley", "name": "巨像山谷观景塔", "pos": Vector2(300.0, -280.0)},
		{"id": "tower_cloud", "name": "云海高地观景塔", "pos": Vector2(-460.0, -560.0)},
		{"id": "tower_harbor", "name": "滨海港湾灯塔", "pos": Vector2(600.0, 380.0)},
		{"id": "tower_ruins", "name": "古城废墟观景塔", "pos": Vector2(-340.0, 350.0)},
	]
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
		# 石砌塔身（带收分）
		BuildingKit.cyl(root, 2.4, 3.4, h, Vector3(0, h * 0.5, 0), _mat_stone, 14)
		# 装饰石带与窗
		for band in [8.0, 16.0, 23.0]:
			BuildingKit.cyl(root, 2.65, 2.85, 0.5, Vector3(0, band, 0), _mat_stone_dark, 14)
		for w in range(3):
			BuildingKit.box(root, Vector3(0.7, 1.5, 0.2), Vector3(0, 5.0 + w * 7.0, -3.2 + w * 0.1), _mat_win)
		# 外挂螺旋台阶（可走/可爬）
		for i in range(int(h)):
			var a := float(i) * 0.55
			var sx := cos(a) * 3.4
			var sz := sin(a) * 3.4
			BuildingKit.box(root, Vector3(2.4, 0.35, 1.5), Vector3(sx, 0.5 + i * 1.0, sz), _mat_stone, Vector3(0, -a, 0))
			BuildingKit.add_box_collider(root, Vector3(2.4, 0.35, 1.5), Vector3(sx, 0.5 + i * 1.0, sz))
		# 塔顶木平台与栏杆
		BuildingKit.cyl(root, 4.4, 4.4, 0.7, Vector3(0, h + 0.35, 0), _mat_wood, 14)
		BuildingKit.add_box_collider(root, Vector3(8.4, 0.7, 8.4), Vector3(0, h + 0.35, 0))
		for i in range(12):
			var a := float(i) / 12.0 * TAU
			BuildingKit.box(root, Vector3(0.2, 1.2, 0.2), Vector3(cos(a) * 4.1, h + 1.3, sin(a) * 4.1), _mat_wood_dark)
		BuildingKit.cyl(root, 4.15, 4.15, 0.16, Vector3(0, h + 1.9, 0), _mat_wood_dark, 14)
		# 尖顶小亭
		BuildingKit.cyl(root, 0.0, 4.9, 4.6, Vector3(0, h + 4.2, 0), _mat_roof_red, 10)
		BuildingKit.sphere(root, 0.3, 0.6, Vector3(0, h + 6.6, 0), _mat_gold, 6)
		# 顶部发光水晶
		var crystal := BuildingKit.sphere(root, 0.45, 0.9, Vector3(0, h + 1.6, 0), BuildingKit.mat(Color(1.0, 0.86, 0.4), 0.2, 0.4), 8)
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
		for k in range(8):
			var a := float(k) / 8.0 * TAU
			BuildingKit.sphere(root, 0.26, 0.32, Vector3(cos(a) * 0.8, 0.12, sin(a) * 0.8), _mat_stone_dark, 6)
		for k in range(3):
			BuildingKit.box(root, Vector3(0.16, 0.85, 0.16), Vector3(0, 0.35, 0), _mat_wood_dark, Vector3(0.5, k * 1.05, 0.2))
		var flame_mat := StandardMaterial3D.new()
		flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame_mat.albedo_color = Color(1.0, 0.55, 0.15)
		flame_mat.emission_enabled = true
		flame_mat.emission = Color(1.0, 0.5, 0.15)
		flame_mat.emission_energy_multiplier = 1.5
		BuildingKit.sphere(root, 0.32, 0.9, Vector3(0, 0.85, 0), flame_mat, 8)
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
	var herb_mat := BuildingKit.mat(Color(0.88, 0.28, 0.32))
	var herb_blue := BuildingKit.mat(Color(0.36, 0.58, 0.96))
	var ore_mat := BuildingKit.mat(Color(0.55, 0.58, 0.64), 0.5, 0.5)
	var mythril_mat := BuildingKit.mat(Color(0.55, 0.8, 0.95), 0.3, 0.7)
	var berry_mat := BuildingKit.mat(Color(0.72, 0.22, 0.3))
	var root := Node3D.new()
	root.name = "Collectibles"
	add_child(root)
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
				y = 0.6
			var node := Node3D.new()
			node.position = Vector3(x, y, z)
			root.add_child(node)
			match item_type:
				"herb_red", "herb_blue":
					BuildingKit.sphere(node, 0.26, 0.46, Vector3(0, 0.3, 0), herb_mat if item_type == "herb_red" else herb_blue, 6)
					BuildingKit.box(node, Vector3(0.06, 0.34, 0.06), Vector3(0, 0.17, 0), _mat_moss)
				"iron_ore", "mythril_ore":
					var rock := BuildingKit.box(node, Vector3(0.8, 0.65, 0.7), Vector3(0, 0.3, 0), ore_mat if item_type == "iron_ore" else mythril_mat, Vector3(0.2, rng.randf() * TAU, 0.15))
					rock.rotation = Vector3(0.2, rng.randf() * TAU, 0.15)
				"wild_berry":
					BuildingKit.sphere(node, 0.28, 0.42, Vector3(0, 0.35, 0), berry_mat, 6)
					BuildingKit.box(node, Vector3(0.05, 0.3, 0.05), Vector3(0, 0.15, 0), _mat_wood_dark)
				"river_fish":
					BuildingKit.box(node, Vector3(0.15, 0.15, 0.55), Vector3(0, 0.15, 0), BuildingKit.mat(Color(0.55, 0.72, 0.85)))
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
	for i in range(spots.size()):
		var p: Vector3 = spots[i]
		var y := _ground(p.x, p.z)
		var root := Node3D.new()
		root.name = "RuinChest_%d" % i
		root.position = Vector3(p.x, y, p.z)
		add_child(root)
		BuildingKit.box(root, Vector3(1.2, 0.7, 0.8), Vector3(0, 0.35, 0), _mat_wood)
		BuildingKit.box(root, Vector3(1.26, 0.18, 0.86), Vector3(0, 0.75, 0), _mat_wood_dark)
		BuildingKit.box(root, Vector3(1.28, 0.1, 0.88), Vector3(0, 0.62, 0), _mat_gold)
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
