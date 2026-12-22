class_name PlayerModel
extends Node3D
## 程序化人形角色模型与动作动画（无外部资源）：
## 构建头/发/躯干/腰带/双臂/双腿/靴/分段披风；根据玩家状态驱动行走、奔跑、跳跃、翻滚、攻击、受击与披风摆动。

var rig: Node3D
var torso: MeshInstance3D
var head: Node3D
var hair: MeshInstance3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var cape_root: Node3D
var cape_mid: Node3D
var cape_tip: Node3D
var scarf: Node3D
var belt: MeshInstance3D
var _anim_time: float = 0.0
var _blend: float = 0.0
var _last_yaw: float = 0.0
var _roll_t: float = 0.0
var _was_dodging: bool = false
var _player: PlayerController
var _weapon_pivot: Node3D

const TUNIC := Color(0.16, 0.36, 0.62)
const TUNIC_LIGHT := Color(0.30, 0.55, 0.80)
const SKIN := Color(0.96, 0.80, 0.68)
const HAIR := Color(0.48, 0.30, 0.16)
const LEATHER := Color(0.34, 0.22, 0.14)
const LEATHER_LIGHT := Color(0.52, 0.36, 0.22)
const CAPE := Color(0.10, 0.25, 0.48)
const CAPE_INNER := Color(0.72, 0.34, 0.22)
const STEEL := Color(0.82, 0.85, 0.90)
const GOLD := Color(0.93, 0.76, 0.34)

func _ready() -> void:
	_player = get_parent().get_parent() as PlayerController
	_build()

func _mat(color: Color, rough: float = 0.85, metal: float = 0.0, cull_disabled: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	if cull_disabled:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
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

func _cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, mat: Material, segs: int = 10) -> MeshInstance3D:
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

func _sphere(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, segs: int = 10, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = height
	sm.radial_segments = segs
	sm.rings = maxi(4, segs / 2)
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi

func _build() -> void:
	rig = Node3D.new()
	rig.name = "Rig"
	add_child(rig)

	var m_tunic := _mat(TUNIC)
	var m_tunic_light := _mat(TUNIC_LIGHT)
	var m_skin := _mat(SKIN, 0.75)
	var m_hair := _mat(HAIR, 0.9)
	var m_leather := _mat(LEATHER, 0.85)
	var m_leather_light := _mat(LEATHER_LIGHT, 0.85)
	var m_cape := _mat(CAPE, 0.9, 0.0, true)
	var m_cape_inner := _mat(CAPE_INNER, 0.9, 0.0, true)
	var m_gold := _mat(GOLD, 0.4, 0.55)
	var m_steel := _mat(STEEL, 0.3, 0.6)

	# ---------- 腿（髋关节为枢轴） ----------
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.16, 0.92, 0.0)
		rig.add_child(hip)
		# 大腿
		_cyl(hip, 0.13, 0.11, 0.46, Vector3(0, -0.23, 0), _mat(Color(0.22, 0.26, 0.34), 0.85), 8)
		# 小腿（护腿）
		_cyl(hip, 0.105, 0.085, 0.44, Vector3(0, -0.66, 0), m_leather, 8)
		# 靴子
		_box(hip, Vector3(0.19, 0.16, 0.34), Vector3(0, -0.92, -0.05), m_leather, Vector3.ZERO)
		_box(hip, Vector3(0.21, 0.12, 0.2), Vector3(0, -0.84, 0.02), m_leather_light)
		if side < 0.0:
			leg_l = hip
		else:
			leg_r = hip

	# ---------- 躯干 ----------
	torso = MeshInstance3D.new()
	var torso_mesh := CylinderMesh.new()
	torso_mesh.top_radius = 0.24
	torso_mesh.bottom_radius = 0.19
	torso_mesh.height = 0.52
	torso_mesh.radial_segments = 10
	torso.mesh = torso_mesh
	torso.material_override = m_tunic
	torso.position = Vector3(0, 1.20, 0)
	torso.scale = Vector3(1.0, 1.0, 0.72)
	rig.add_child(torso)
	# 胸甲/衣领
	_box(rig, Vector3(0.36, 0.2, 0.26), Vector3(0, 1.36, -0.02), m_tunic_light)
	# 腰带
	belt = _box(rig, Vector3(0.40, 0.09, 0.29), Vector3(0, 1.00, 0), m_leather)
	_box(rig, Vector3(0.11, 0.11, 0.32), Vector3(0, 1.00, 0), m_gold)
	# 斜挎带
	_box(rig, Vector3(0.07, 0.56, 0.28), Vector3(0.0, 1.22, 0.0), m_leather, Vector3(0, 0, 0.6))
	# 肩甲
	for side in [-1.0, 1.0]:
		_sphere(rig, 0.13, 0.18, Vector3(side * 0.30, 1.40, 0.0), m_leather_light, 8, Vector3(1.1, 0.75, 1.0))

	# ---------- 手臂（肩关节为枢轴） ----------
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.32, 1.38, 0.0)
		rig.add_child(shoulder)
		# 上臂
		_cyl(shoulder, 0.085, 0.075, 0.32, Vector3(0, -0.16, 0), m_tunic, 8)
		# 前臂（皮护腕）
		_cyl(shoulder, 0.072, 0.06, 0.30, Vector3(0, -0.46, 0), m_leather, 8)
		# 手
		_sphere(shoulder, 0.065, 0.12, Vector3(0, -0.64, 0), m_skin, 6)
		if side < 0.0:
			arm_l = shoulder
		else:
			arm_r = shoulder

	# ---------- 头部 ----------
	head = Node3D.new()
	head.position = Vector3(0, 1.56, 0)
	rig.add_child(head)
	_cyl(head, 0.07, 0.08, 0.12, Vector3(0, 0.02, 0), m_skin, 8)
	_sphere(head, 0.155, 0.31, Vector3(0, 0.19, 0), m_skin, 12, Vector3(0.95, 1.0, 0.95))
	# 头发：后脑与两侧
	_sphere(head, 0.165, 0.30, Vector3(0, 0.24, 0.035), m_hair, 12, Vector3(1.0, 0.95, 1.0))
	_sphere(head, 0.11, 0.22, Vector3(0, 0.13, 0.10), m_hair, 8, Vector3(1.0, 1.0, 0.9))
	# 刘海
	_box(head, Vector3(0.25, 0.07, 0.08), Vector3(0, 0.30, -0.12), m_hair, Vector3(deg_to_rad(18.0), 0, 0))
	# 发带
	_cyl(head, 0.16, 0.16, 0.045, Vector3(0, 0.29, 0.0), m_gold, 12)
	# 眼睛（正面 -z）
	for side in [-1.0, 1.0]:
		_box(head, Vector3(0.035, 0.05, 0.02), Vector3(side * 0.06, 0.19, -0.145), _mat(Color(0.10, 0.14, 0.22), 0.3), Vector3.ZERO)

	# ---------- 披风（分段可摆动，挂在背部 +z） ----------
	cape_root = Node3D.new()
	cape_root.name = "Cape"
	cape_root.position = Vector3(0, 1.42, 0.16)
	rig.add_child(cape_root)
	# 披风肩部
	var cape_shoulders := _box(cape_root, Vector3(0.52, 0.10, 0.05), Vector3(0, 0.02, 0.02), m_cape)
	# 中段
	cape_mid = Node3D.new()
	cape_mid.position = Vector3(0, -0.02, 0.02)
	cape_root.add_child(cape_mid)
	_box(cape_mid, Vector3(0.50, 0.46, 0.035), Vector3(0, -0.22, 0.02), m_cape)
	_box(cape_mid, Vector3(0.42, 0.42, 0.02), Vector3(0, -0.22, 0.04), m_cape_inner)
	# 下摆
	cape_tip = Node3D.new()
	cape_tip.position = Vector3(0, -0.44, 0.02)
	cape_mid.add_child(cape_tip)
	_box(cape_tip, Vector3(0.54, 0.42, 0.035), Vector3(0, -0.20, 0.02), m_cape)
	_box(cape_tip, Vector3(0.44, 0.38, 0.02), Vector3(0, -0.20, 0.04), m_cape_inner)
	# 披风金边
	_box(cape_tip, Vector3(0.56, 0.04, 0.045), Vector3(0, -0.40, 0.02), m_gold)

	# ---------- 围巾（飘动） ----------
	scarf = Node3D.new()
	scarf.position = Vector3(0.16, 1.44, 0.12)
	rig.add_child(scarf)
	_box(scarf, Vector3(0.10, 0.06, 0.46), Vector3(0, -0.02, 0.23), m_cape_inner)
	_box(scarf, Vector3(0.08, 0.05, 0.36), Vector3(0.04, -0.05, 0.55), m_cape_inner, Vector3(deg_to_rad(8.0), 0, 0))

	# 披风材质发光微调
	m_cape.rim_enabled = true
	m_cape.rim = 0.4

	# 武器挂点保持在 VisualRoot 下，每帧同步到右手位置
	_weapon_pivot = get_parent().get_node_or_null("VisualRoot/WeaponPivot") as Node3D

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_anim_time += delta
	var vel := _player.velocity
	var speed := Vector2(vel.x, vel.z).length()
	var state := _player.current_state
	var moving := speed > 0.4 and _player.is_on_floor()
	var run_blend := clampf(speed / _player.sprint_speed, 0.0, 1.0)
	_blend = lerpf(_blend, 1.0 if moving else 0.0, 8.0 * delta)

	# ---- 翻滚：整体前滚 ----
	if state == PlayerController.State.DODGE:
		_roll_t += delta / 0.32
		rig.rotation.x = clampf(_roll_t, 0.0, 1.0) * TAU
		rig.position.y = sin(clampf(_roll_t, 0.0, 1.0) * PI) * -0.15
		_was_dodging = true
	else:
		if _was_dodging:
			_was_dodging = false
			_roll_t = 0.0
			rig.rotation.x = 0.0
			rig.position.y = 0.0
		rig.rotation.x = lerp_angle(rig.rotation.x, 0.0, 12.0 * delta)

	# ---- 行走/奔跑循环 ----
	var stride_speed := 7.5 if run_blend < 0.7 else 10.5
	var phase := _anim_time * stride_speed
	var leg_amp := (0.55 + run_blend * 0.35) * _blend
	var arm_amp := (0.45 + run_blend * 0.45) * _blend
	if state == PlayerController.State.JUMP or state == PlayerController.State.FALL:
		# 跳跃/下落姿态
		leg_l.rotation.x = lerp_angle(leg_l.rotation.x, deg_to_rad(-28.0), 10.0 * delta)
		leg_r.rotation.x = lerp_angle(leg_r.rotation.x, deg_to_rad(22.0), 10.0 * delta)
		arm_l.rotation.x = lerp_angle(arm_l.rotation.x, deg_to_rad(-35.0), 10.0 * delta)
		arm_r.rotation.x = lerp_angle(arm_r.rotation.x, deg_to_rad(-20.0), 10.0 * delta)
		arm_l.rotation.z = lerp_angle(arm_l.rotation.z, deg_to_rad(25.0), 10.0 * delta)
		arm_r.rotation.z = lerp_angle(arm_r.rotation.z, deg_to_rad(-25.0), 10.0 * delta)
	elif state == PlayerController.State.ATTACK or state == PlayerController.State.HEAVY:
		# 攻击：躯干扭转 + 右臂前挥
		var swing := 1.0 - clampf(_player.attack_timer / maxf(_player.attack_duration, 0.01), 0.0, 1.0)
		var dir_sign := 1.0 if _player.attack_chain % 2 == 0 else -1.0
		var twist := lerp_angle(deg_to_rad(35.0 * dir_sign), deg_to_rad(-40.0 * dir_sign), swing)
		rig.rotation.y = lerp_angle(rig.rotation.y, twist * 0.6, 18.0 * delta)
		arm_r.rotation.x = lerp_angle(arm_r.rotation.x, deg_to_rad(-95.0 + swing * 150.0), 20.0 * delta)
		arm_r.rotation.z = lerp_angle(arm_r.rotation.z, deg_to_rad(-20.0 * dir_sign), 20.0 * delta)
		arm_l.rotation.x = lerp_angle(arm_l.rotation.x, deg_to_rad(35.0), 14.0 * delta)
		leg_l.rotation.x = lerp_angle(leg_l.rotation.x, deg_to_rad(-18.0), 14.0 * delta)
		leg_r.rotation.x = lerp_angle(leg_r.rotation.x, deg_to_rad(20.0), 14.0 * delta)
	elif state == PlayerController.State.BLOCK:
		arm_l.rotation.x = lerp_angle(arm_l.rotation.x, deg_to_rad(-70.0), 16.0 * delta)
		arm_r.rotation.x = lerp_angle(arm_r.rotation.x, deg_to_rad(-60.0), 16.0 * delta)
		leg_l.rotation.x = lerp_angle(leg_l.rotation.x, deg_to_rad(-12.0), 12.0 * delta)
		leg_r.rotation.x = lerp_angle(leg_r.rotation.x, deg_to_rad(14.0), 12.0 * delta)
		rig.rotation.y = lerp_angle(rig.rotation.y, 0.0, 12.0 * delta)
	elif state == PlayerController.State.DEAD:
		rig.rotation.x = lerp_angle(rig.rotation.x, deg_to_rad(-85.0), 8.0 * delta)
	else:
		# 待机呼吸 + 行走循环
		var breathe := sin(_anim_time * 2.2) * 0.012
		torso.position.y = 1.20 + breathe
		rig.rotation.y = lerp_angle(rig.rotation.y, 0.0, 12.0 * delta)
		var sw := sin(phase)
		var sw_opp := sin(phase + PI)
		leg_l.rotation.x = lerp_angle(leg_l.rotation.x, sw * leg_amp, 16.0 * delta)
		leg_r.rotation.x = lerp_angle(leg_r.rotation.x, sw_opp * leg_amp, 16.0 * delta)
		arm_l.rotation.x = lerp_angle(arm_l.rotation.x, sw_opp * arm_amp, 16.0 * delta)
		arm_r.rotation.x = lerp_angle(arm_r.rotation.x, sw * arm_amp * 0.8, 16.0 * delta)
		arm_l.rotation.z = lerp_angle(arm_l.rotation.z, deg_to_rad(8.0), 10.0 * delta)
		arm_r.rotation.z = lerp_angle(arm_r.rotation.z, deg_to_rad(-8.0), 10.0 * delta)
		# 奔跑时身体前倾
		rig.rotation.x = lerp_angle(rig.rotation.x, deg_to_rad(-10.0) * run_blend * _blend, 8.0 * delta)
		# 上下起伏
		if moving:
			rig.position.y = absf(sin(phase)) * 0.05 * (0.5 + run_blend)
		else:
			rig.position.y = lerp(rig.position.y, 0.0, 10.0 * delta)

	# ---- 武器挂点跟随右手 ----
	if _weapon_pivot != null and arm_r != null:
		var hand_xform := arm_r.global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-80.0), 0.0, 0.0)), Vector3(0.0, -0.66, -0.06))
		_weapon_pivot.global_transform = hand_xform

	# ---- 披风与围巾摆动 ----
	var wind := 0.25 + run_blend * 0.85
	var flutter := sin(_anim_time * (4.0 + speed * 0.5)) * 0.10
	cape_mid.rotation.x = lerp_angle(cape_mid.rotation.x, deg_to_rad(12.0 + wind * 34.0 + flutter * 20.0), 8.0 * delta)
	cape_tip.rotation.x = lerp_angle(cape_tip.rotation.x, deg_to_rad(8.0 + wind * 26.0 - flutter * 30.0), 8.0 * delta)
	cape_root.rotation.z = sin(_anim_time * 3.1) * 0.03
	scarf.rotation.y = sin(_anim_time * (5.0 + speed * 0.4)) * 0.35
	scarf.rotation.x = deg_to_rad(10.0 + wind * 25.0)
	# 跳跃时披风上飘
	if state == PlayerController.State.FALL:
		cape_mid.rotation.x = lerp_angle(cape_mid.rotation.x, deg_to_rad(55.0), 10.0 * delta)
		cape_tip.rotation.x = lerp_angle(cape_tip.rotation.x, deg_to_rad(40.0), 10.0 * delta)
