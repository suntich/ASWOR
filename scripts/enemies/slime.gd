class_name Slime
extends EnemyBase
## 史莱姆：青绿色半透明果冻体，弹跳移动；被击中分裂为小史莱姆；亚种带火焰地面/减速/中毒。
## 巨型史莱姆（elite）会吞并附近小史莱姆变大，使用砸地范围攻击。

var _body: MeshInstance3D
var _inner: MeshInstance3D
var _squish_timer: float = 0.0
var _bounce_phase: float = 0.0
var _is_split_child: bool = false
var _is_giant: bool = false
var _slam_warning: MeshInstance3D = null

func _load_data() -> void:
	super._load_data()
	_is_giant = bool(data.get("elite", false))

func _build_visual() -> void:
	var color: Color = Color(0.25, 0.78, 0.62)
	if data.has("color"):
		var c: Array = data["color"]
		if c.size() >= 3:
			color = Color(c[0], c[1], c[2])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.18
	mat.metallic = 0.05
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.35
	mat.rim_enabled = true
	mat.rim = 0.6
	mat.rim_tint = 0.3
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON

	_body = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.75
	sphere.height = 1.15
	sphere.radial_segments = 16
	sphere.rings = 8
	_body.mesh = sphere
	_body.material_override = mat
	_body.position.y = 0.55
	_body.scale = Vector3(1.0, 0.85, 1.0)
	add_child(_body)

	# 半透明内核心
	_inner = MeshInstance3D.new()
	var core := SphereMesh.new()
	core.radius = 0.32
	core.height = 0.5
	core.radial_segments = 10
	core.rings = 5
	_inner.mesh = core
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(color.lightened(0.4), 0.55)
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_inner.material_override = core_mat
	_inner.position = Vector3(0.0, 0.48, 0.0)
	add_child(_inner)

	# 眼睛
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.09
		es.height = 0.16
		es.radial_segments = 8
		es.rings = 4
		eye.mesh = es
		var em := StandardMaterial3D.new()
		em.albedo_color = Color(0.08, 0.12, 0.12)
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye.material_override = em
		eye.position = Vector3(side * 0.22, 0.66, -0.62)
		add_child(eye)

	if _is_giant:
		# 巨型史莱姆头顶小皇冠
		var crown := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.25
		cm.bottom_radius = 0.34
		cm.height = 0.25
		cm.radial_segments = 8
		crown.mesh = cm
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.98, 0.82, 0.3)
		cmat.metallic = 0.6
		cmat.roughness = 0.3
		crown.material_override = cmat
		crown.position.y = 1.02
		add_child(crown)

func _custom_process(delta: float) -> void:
	if _body == null:
		return
	_squish_timer += delta
	_bounce_phase += delta * (3.0 if state != AIState.CHASE else 5.5)
	var squish := sin(_bounce_phase) * 0.12
	_body.scale = Vector3(1.0 + squish * 0.5, 0.85 - squish, 1.0 + squish * 0.5)
	if state == AIState.PATROL:
		# 果冻弹跳
		_body.position.y = 0.55 + absf(sin(_bounce_phase * 0.5)) * 0.12
	if _inner:
		_inner.position.y = 0.48 + sin(_squish_timer * 2.0) * 0.04
	if _is_giant:
		_try_swallow_slime()

func _try_swallow_slime() -> void:
	if _absorb_cooldown > 0.0:
		return
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other) or not (other is Slime):
			continue
		var s := other as Slime
		if s._is_giant or s._is_split_child:
			continue
		if global_position.distance_to(s.global_position) < 4.5:
			_absorb_cooldown = 2.0
			max_hp += 25.0
			hp = minf(max_hp, hp + 25.0)
			_base_scale *= 1.05
			scale = Vector3.ONE * _base_scale
			s._die()
			_show_alert_marker("吞并！", Color(1.0, 0.6, 0.2))
			break

func _perform_attack() -> void:
	if _is_giant:
		# 巨型史莱姆砸地范围攻击
		var forward := -global_transform.basis.z
		var center := global_position + forward * 1.8
		var radius := 3.6 * _base_scale * 0.6
		if player != null and is_instance_valid(player):
			if player.global_position.distance_to(center) <= radius + 1.0:
				if player.has_method("take_damage"):
					player.take_damage(damage, global_position, false, true)
		_spawn_slam_ring(center, radius)
		EventBus.camera_shake_requested.emit(0.4)
		AudioManager.play_sfx("slam", global_position)
		return
	super._perform_attack()
	# 亚种附加效果
	if data.has("fire_ground") and bool(data["fire_ground"]):
		_spawn_fire_patch(global_position)
	if data.has("slow") and player != null and is_instance_valid(player):
		if player.global_position.distance_to(global_position) <= attack_range + 0.8 and player.has_method("apply_status"):
			player.apply_status("slow", 2.5)
			EventBus.notify.emit("被冰霜减速！")
	if data.has("poison") and player != null and is_instance_valid(player):
		if player.global_position.distance_to(global_position) <= attack_range + 0.8 and player.has_method("apply_status"):
			player.apply_status("poison", 4.0, float(data["poison"]))
	if player != null and is_instance_valid(player) and player.global_position.distance_to(global_position) <= attack_range + 0.8:
		CombatUtils.spawn_hit_spark(get_tree().current_scene, player.global_position + Vector3.UP * 0.8, _get_body_color())

func _get_body_color() -> Color:
	if data.has("color"):
		var c: Array = data["color"]
		if c.size() >= 3:
			return Color(c[0], c[1], c[2])
	return Color(0.25, 0.78, 0.62)

func _spawn_slam_ring(center: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.2
	torus.outer_radius = radius
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(_get_body_color(), 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	ring.position = Vector3(center.x, global_position.y + 0.2, center.z)
	get_tree().current_scene.add_child(ring)
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.25, 0.2, 1.25), 0.3)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	tween.chain().tween_callback(ring.queue_free)

func _spawn_fire_patch(pos: Vector3) -> void:
	var patch := Node3D.new()
	patch.name = "FirePatch"
	patch.position = Vector3(pos.x, pos.y + 0.08, pos.z)
	get_tree().current_scene.add_child(patch)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.8
	cyl.bottom_radius = 1.8
	cyl.height = 0.08
	cyl.radial_segments = 16
	disc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.42, 0.12, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = mat
	patch.add_child(disc)
	var timer := Timer.new()
	timer.wait_time = 4.0
	timer.one_shot = true
	patch.add_child(timer)
	var tick := 0.0
	patch.set_meta("tick", tick)
	timer.timeout.connect(patch.queue_free)
	timer.start()
	# 用 tween 反复检测玩家
	var tween := patch.create_tween()
	tween.set_loops(8)
	tween.tween_callback(func():
		if player != null and is_instance_valid(player):
			var flat_d := Vector2(player.global_position.x - patch.global_position.x, player.global_position.z - patch.global_position.z).length()
			if flat_d < 1.8 and player.has_method("take_damage"):
				player.take_damage(6.0, patch.global_position, false, false)
	)
	tween.tween_interval(0.5)

func _on_damaged(_amount: float, _is_crit: bool, _attacker_pos: Vector3, _attacker: Node) -> void:
	# 受击果冻形变
	if _body:
		var t := _body.create_tween()
		t.tween_property(_body, "scale", Vector3(1.25, 0.7, 1.25), 0.06)
		t.tween_property(_body, "scale", Vector3(1.0, 0.85, 1.0), 0.12)

func _on_death_extra() -> void:
	if _is_split_child or is_elite:
		return
	var split_count := int(data.get("split", 0))
	if split_count <= 0 or hp > 0.0:
		# 若生命因伤害降到 0，则分裂；回巢恢复后不会分裂
		pass
	if _death_processed:
		var count := int(data.get("split", 0))
		if count <= 0:
			return
		var child_scale := float(data.get("split_scale", 0.62))
		var hp_ratio := float(data.get("split_hp_ratio", 0.5))
		for i in range(count):
			var child := Slime.new()
			child.monster_id = monster_id
			child._is_split_child = true
			child.level_scaling = level_scaling * child_scale
			var angle := (float(i) / float(count)) * TAU + randf() * 0.5
			var offset := Vector3(cos(angle), 0.0, sin(angle)) * (1.3 * _base_scale)
			child.spawn_point = global_position + offset
			get_tree().current_scene.add_child(child)
			child.global_position = global_position + offset + Vector3.UP * 0.6
			child.max_hp = max_hp * hp_ratio * child_scale
			child.hp = child.max_hp
			child._is_split_child = true
			child.scale = Vector3.ONE * child_scale * _base_scale
			child.hit_radius = maxf(0.35, child.hit_radius * child_scale)
			child.velocity = Vector3(cos(angle), 2.5, sin(angle)) * 3.0
			child._set_state(AIState.CHASE)
			child._aggro_timer = 8.0
