class_name WeaponVisual
extends Node3D
## 武器外观构建器：根据武器 id 生成程序化低模武器，挂在角色右手挂点。

var _mat_steel: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_gold: StandardMaterial3D
var _mat_leather: StandardMaterial3D
var _mat_string: StandardMaterial3D
var _current_id: String = ""

func _ready() -> void:
	_init_materials()
	set_weapon("longsword")

func _init_materials() -> void:
	_mat_steel = _make_mat(Color(0.82, 0.85, 0.9), 0.35, 0.55)
	_mat_wood = _make_mat(Color(0.42, 0.29, 0.18), 0.85, 0.0)
	_mat_gold = _make_mat(Color(0.92, 0.74, 0.32), 0.4, 0.6)
	_mat_leather = _make_mat(Color(0.32, 0.2, 0.14), 0.9, 0.0)
	_mat_string = _make_mat(Color(0.95, 0.92, 0.82), 0.8, 0.0)

func _make_mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	return m

func set_weapon(weapon_id: String) -> void:
	if _current_id == weapon_id:
		return
	_current_id = weapon_id
	for c in get_children():
		c.queue_free()
	match weapon_id:
		"sword_shield":
			_build_blade(1.0, 0.075, 0.04)
			_build_guard(0.26, 0.06)
			_build_hilt(0.26)
			_build_shield()
		"greatsword":
			_build_blade(1.55, 0.13, 0.055)
			_build_guard(0.4, 0.08)
			_build_hilt(0.42)
		"spear":
			_build_shaft(1.9)
			_build_spear_head()
		"bow":
			_build_bow()
		_:
			_build_blade(0.95, 0.07, 0.04)
			_build_guard(0.22, 0.055)
			_build_hilt(0.24)

func _add_box(size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	m.mesh = box
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	add_child(m)
	return m

func _build_blade(length: float, width: float, thickness: float) -> void:
	_add_box(Vector3(width, length, thickness), Vector3(0.0, length * 0.5 + 0.06, 0.0), _mat_steel)
	# 剑尖
	var tip := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(width, 0.2, thickness)
	tip.mesh = prism
	tip.material_override = _mat_steel
	tip.position = Vector3(0.0, length + 0.16, 0.0)
	add_child(tip)

func _build_guard(width: float, thickness: float) -> void:
	_add_box(Vector3(width, 0.05, thickness), Vector3(0.0, 0.06, 0.0), _mat_gold)

func _build_hilt(length: float) -> void:
	_add_box(Vector3(0.05, length, 0.05), Vector3(0.0, 0.06 - length * 0.5, 0.0), _mat_leather)
	_add_box(Vector3(0.09, 0.08, 0.09), Vector3(0.0, 0.02 - length, 0.0), _mat_gold)

func _build_shaft(length: float) -> void:
	_add_box(Vector3(0.045, length, 0.045), Vector3(0.0, length * 0.5, 0.0), _mat_wood)

func _build_spear_head() -> void:
	_add_box(Vector3(0.11, 0.34, 0.04), Vector3(0.0, 1.9 + 0.2, 0.0), _mat_steel)
	var tip := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.11, 0.2, 0.04)
	tip.mesh = prism
	tip.material_override = _mat_steel
	tip.position = Vector3(0.0, 2.2, 0.0)
	add_child(tip)

func _build_shield() -> void:
	var shield := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.32
	cyl.bottom_radius = 0.32
	cyl.height = 0.06
	cyl.radial_segments = 10
	shield.mesh = cyl
	shield.material_override = _mat_steel
	shield.rotation.z = PI * 0.5
	shield.position = Vector3(-0.18, 0.35, 0.18)
	add_child(shield)
	var boss := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	boss.mesh = sphere
	boss.material_override = _mat_gold
	boss.position = Vector3(-0.24, 0.35, 0.18)
	add_child(boss)

func _build_bow() -> void:
	# 弓身：三段弯折木条 + 弓弦
	_add_box(Vector3(0.05, 0.55, 0.05), Vector3(0.0, 0.78, 0.0), _mat_wood, Vector3(0, 0, 0.25))
	_add_box(Vector3(0.05, 0.55, 0.05), Vector3(0.0, 0.24, 0.0), _mat_wood, Vector3(0, 0, -0.25))
	_add_box(Vector3(0.018, 1.05, 0.018), Vector3(0.13, 0.52, 0.0), _mat_string)
