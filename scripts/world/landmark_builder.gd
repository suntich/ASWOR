extends Node3D
## 起始区域地标构建器（M1 占位低模）
## 构建远处圆形山城与高耸尖塔、红瓦白墙农舍、旋转风车与高架拱桥轮廓。

@export var terrain_path: NodePath

var _terrain: TerrainGenerator
var _windmill_blades: Array[Node3D] = []

var _mat_wall: StandardMaterial3D
var _mat_roof_red: StandardMaterial3D
var _mat_roof_slate: StandardMaterial3D
var _mat_stone: StandardMaterial3D
var _mat_wood: StandardMaterial3D

func _ready() -> void:
	_init_materials()
	if terrain_path != NodePath():
		_terrain = get_node_or_null(terrain_path) as TerrainGenerator
	_build_castle_landmark(Vector2(18.0, -205.0))
	_build_cottage(Vector2(-24.0, -34.0), 0.35)
	_build_cottage(Vector2(28.0, -52.0), -0.45)
	_build_cottage(Vector2(-16.0, -96.0), 0.2)
	_build_windmill(Vector2(-48.0, -78.0), 0.5)
	_build_windmill(Vector2(54.0, -108.0), -0.3)
	_build_windmill(Vector2(-70.0, -124.0), 0.8)
	_build_aqueduct_bridge(Vector2(-56.0, -172.0))
	_build_colossus_cliff(Vector2(-150.0, -145.0))
	_build_path_fences()
	_build_stylized_trees()

func _process(delta: float) -> void:
	for blades in _windmill_blades:
		blades.rotate_z(delta * 0.65)

func _init_materials() -> void:
	_mat_wall = _make_mat(Color(0.92, 0.90, 0.84))
	_mat_roof_red = _make_mat(Color(0.72, 0.31, 0.22))
	_mat_roof_slate = _make_mat(Color(0.28, 0.33, 0.42))
	_mat_stone = _make_mat(Color(0.78, 0.76, 0.72))
	_mat_wood = _make_mat(Color(0.45, 0.32, 0.21))

func _make_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.88
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	return m

func _ground_y(pos_xz: Vector2) -> float:
	if _terrain:
		return _terrain.sample_height(pos_xz.x, pos_xz.y)
	return 0.0

func _build_castle_landmark(pos_xz: Vector2) -> void:
	var root := Node3D.new()
	root.name = "SpireCastle"
	var y := _ground_y(pos_xz)
	root.position = Vector3(pos_xz.x, y - 2.0, pos_xz.y)
	add_child(root)

	# 圆形外城墙
	var wall := MeshInstance3D.new()
	var wall_mesh := CylinderMesh.new()
	wall_mesh.top_radius = 44.0
	wall_mesh.bottom_radius = 48.0
	wall_mesh.height = 10.0
	wall_mesh.radial_segments = 24
	wall.mesh = wall_mesh
	wall.material_override = _mat_stone
	wall.position.y = 4.0
	root.add_child(wall)

	# 主城堡底座
	var keep := MeshInstance3D.new()
	var keep_mesh := BoxMesh.new()
	keep_mesh.size = Vector3(26.0, 20.0, 22.0)
	keep.mesh = keep_mesh
	keep.material_override = _mat_wall
	keep.position.y = 14.0
	root.add_child(keep)

	# 哥特式高耸主尖塔
	var spire_body := MeshInstance3D.new()
	var sb_mesh := CylinderMesh.new()
	sb_mesh.top_radius = 4.2
	sb_mesh.bottom_radius = 5.6
	sb_mesh.height = 38.0
	spire_body.mesh = sb_mesh
	spire_body.material_override = _mat_wall
	spire_body.position = Vector3(2.0, 34.0, 0.0)
	root.add_child(spire_body)

	var spire_roof := MeshInstance3D.new()
	var sr_mesh := CylinderMesh.new()
	sr_mesh.top_radius = 0.0
	sr_mesh.bottom_radius = 5.2
	sr_mesh.height = 24.0
	spire_roof.mesh = sr_mesh
	spire_roof.material_override = _mat_roof_slate
	spire_roof.position = Vector3(2.0, 64.0, 0.0)
	root.add_child(spire_roof)

	# 周围卫塔群
	var tower_offsets := [
		Vector3(-16.0, 12.0, 8.0),
		Vector3(16.0, 14.0, 6.0),
		Vector3(-10.0, 16.0, -12.0),
		Vector3(14.0, 10.0, -14.0),
		Vector3(-24.0, 9.0, -2.0),
	]
	for off in tower_offsets:
		var t_body := MeshInstance3D.new()
		var tb := CylinderMesh.new()
		tb.top_radius = 2.6
		tb.bottom_radius = 3.2
		tb.height = 18.0
		t_body.mesh = tb
		t_body.material_override = _mat_wall
		t_body.position = off + Vector3(0, 6, 0)
		root.add_child(t_body)

		var t_roof := MeshInstance3D.new()
		var tr := CylinderMesh.new()
		tr.top_radius = 0.0
		tr.bottom_radius = 3.3
		tr.height = 11.0
		t_roof.mesh = tr
		t_roof.material_override = _mat_roof_red
		t_roof.position = off + Vector3(0, 20.0, 0)
		root.add_child(t_roof)

func _build_cottage(pos_xz: Vector2, rot_y: float) -> void:
	var root := Node3D.new()
	root.name = "Cottage"
	root.position = Vector3(pos_xz.x, _ground_y(pos_xz) - 0.5, pos_xz.y)
	root.rotation.y = rot_y
	add_child(root)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(6.5, 4.2, 5.2)
	body.mesh = bm
	body.material_override = _mat_wall
	body.position.y = 2.1
	root.add_child(body)

	var roof := MeshInstance3D.new()
	var rm := PrismMesh.new()
	rm.size = Vector3(7.4, 3.0, 6.2)
	roof.mesh = rm
	roof.material_override = _mat_roof_red
	roof.position.y = 5.6
	root.add_child(roof)

	# 烟囱
	var chimney := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.95, 2.2, 0.95)
	chimney.mesh = cm
	chimney.material_override = _mat_stone
	chimney.position = Vector3(2.0, 6.2, -1.2)
	root.add_child(chimney)

	# 半木结构横梁
	var beam := MeshInstance3D.new()
	var bmm := BoxMesh.new()
	bmm.size = Vector3(6.7, 0.25, 5.4)
	beam.mesh = bmm
	beam.material_override = _mat_wood
	beam.position.y = 2.6
	root.add_child(beam)

	# 暖黄窗户与木门
	var win_mat := _make_mat(Color(0.96, 0.84, 0.56))
	var win_mesh := BoxMesh.new()
	win_mesh.size = Vector3(0.9, 1.0, 0.12)
	for wx in [-1.6, 1.6]:
		var win := MeshInstance3D.new()
		win.mesh = win_mesh
		win.material_override = win_mat
		win.position = Vector3(wx, 2.2, 2.62)
		root.add_child(win)

	var door := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(1.1, 2.0, 0.16)
	door.mesh = dm
	door.material_override = _mat_wood
	door.position = Vector3(0.0, 1.0, 2.62)
	root.add_child(door)

func _build_windmill(pos_xz: Vector2, rot_y: float) -> void:
	var root := Node3D.new()
	root.name = "Windmill"
	root.position = Vector3(pos_xz.x, _ground_y(pos_xz) - 0.5, pos_xz.y)
	root.rotation.y = rot_y
	add_child(root)

	var tower := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 1.6
	tm.bottom_radius = 2.8
	tm.height = 12.0
	tower.mesh = tm
	tower.material_override = _mat_wall
	tower.position.y = 6.0
	root.add_child(tower)

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 2.0
	cm.height = 2.8
	cap.mesh = cm
	cap.material_override = _mat_roof_red
	cap.position.y = 13.4
	root.add_child(cap)

	var hub := Node3D.new()
	hub.position = Vector3(0.0, 10.6, 2.0)
	root.add_child(hub)
	_windmill_blades.append(hub)

	for i in range(4):
		var blade := MeshInstance3D.new()
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(0.8, 6.5, 0.14)
		blade.mesh = bmesh
		blade.material_override = _mat_wood
		blade.rotation.z = i * PI * 0.5
		blade.position = Vector3(sin(i * PI * 0.5) * 3.4, cos(i * PI * 0.5) * 3.4, 0.0)
		hub.add_child(blade)

func _build_aqueduct_bridge(pos_xz: Vector2) -> void:
	var root := Node3D.new()
	root.name = "AqueductBridge"
	root.position = Vector3(pos_xz.x, _ground_y(pos_xz) - 2.0, pos_xz.y)
	root.rotation.y = 0.15
	add_child(root)

	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(58.0, 2.2, 4.5)
	deck.mesh = dm
	deck.material_override = _mat_stone
	deck.position.y = 18.0
	root.add_child(deck)

	for i in range(5):
		var pillar := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(3.2, 20.0, 4.2)
		pillar.mesh = pm
		pillar.material_override = _mat_stone
		pillar.position = Vector3(-24.0 + i * 12.0, 8.0, 0.0)
		root.add_child(pillar)

func _build_path_fences() -> void:
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.18, 1.15, 0.18)
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.1, 0.12, 3.2)

	for side: float in [-1.0, 1.0]:
		for i in range(10):
			var z := 4.0 - i * 3.2
			var path_x := sin(z * 0.032) * 14.0 + sin(z * 0.014) * 8.0
			var x := path_x + side * 3.8
			var y := _ground_y(Vector2(x, z))

			var post := MeshInstance3D.new()
			post.mesh = post_mesh
			post.material_override = _mat_wood
			post.position = Vector3(x, y + 0.5, z)
			add_child(post)

			if i < 9:
				var rail := MeshInstance3D.new()
				rail.mesh = rail_mesh
				rail.material_override = _mat_wood
				rail.position = Vector3(x, y + 0.78, z - 1.6)
				add_child(rail)

func _build_stylized_trees() -> void:
	var foliage_mat := _make_mat(Color(0.29, 0.52, 0.24))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.2

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 2.4
	crown_mesh.height = 4.2

	var tree_spots := [
		Vector2(-18.0, -24.0),
		Vector2(-32.0, -40.0),
		Vector2(20.0, -38.0),
		Vector2(36.0, -64.0),
		Vector2(-24.0, -82.0),
		Vector2(14.0, -112.0),
	]
	for spot in tree_spots:
		var root := Node3D.new()
		root.position = Vector3(spot.x, _ground_y(spot) - 0.2, spot.y)
		add_child(root)

		var trunk := MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.material_override = _mat_wood
		trunk.position.y = 1.6
		root.add_child(trunk)

		var crown := MeshInstance3D.new()
		crown.mesh = crown_mesh
		crown.material_override = foliage_mat
		crown.position.y = 4.2
		root.add_child(crown)

func _build_colossus_cliff(pos_xz: Vector2) -> void:
	var root := Node3D.new()
	root.name = "ColossusCliff"
	root.position = Vector3(pos_xz.x, _ground_y(pos_xz) - 6.0, pos_xz.y)
	root.rotation.y = 0.72
	add_child(root)

	var vine_mat := _make_mat(Color(0.28, 0.48, 0.23))

	# 巨像头颅主岩体（参考图 04）
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 22.0
	hm.height = 52.0
	head.mesh = hm
	head.material_override = _mat_stone
	head.position = Vector3(0.0, 26.0, 0.0)
	head.rotation.x = 0.35
	root.add_child(head)

	# 鼻梁与眉骨轮廓
	var nose := MeshInstance3D.new()
	var nm := PrismMesh.new()
	nm.size = Vector3(8.0, 14.0, 10.0)
	nose.mesh = nm
	nose.material_override = _mat_stone
	nose.position = Vector3(0.0, 23.0, 19.0)
	nose.rotation.x = 0.42
	root.add_child(nose)

	# 顶部藤蔓植被冠
	var moss := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 20.0
	mm.height = 14.0
	moss.mesh = mm
	moss.material_override = vine_mat
	moss.position = Vector3(0.0, 46.0, -4.0)
	root.add_child(moss)

	# 山谷一排肋骨状白色巨石
	var rib_mesh := BoxMesh.new()
	rib_mesh.size = Vector3(2.8, 22.0, 5.5)
	for i in range(9):
		var rib := MeshInstance3D.new()
		rib.mesh = rib_mesh
		rib.material_override = _mat_stone
		var t := float(i) / 8.0
		rib.position = Vector3(24.0 + i * 11.0, 4.0 - t * 3.0, 12.0 + sin(t * PI) * 8.0)
		rib.rotation.z = -0.35
		rib.scale = Vector3.ONE * (1.0 - t * 0.45)
		root.add_child(rib)
