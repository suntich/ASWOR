class_name CombatUtils
extends RefCounted
## 战斗通用工具：扇形命中检测、伤害计算、伤害数字与命中特效生成。

static func in_arc(origin: Vector3, forward: Vector3, target: Vector3, radius: float, half_angle_deg: float) -> bool:
	var to_target := target - origin
	to_target.y = 0.0
	var flat_forward := forward
	flat_forward.y = 0.0
	if to_target.length() > radius:
		return false
	if to_target.length() < 0.05:
		return true
	if flat_forward.length() < 0.001:
		return true
	var angle := rad_to_deg(flat_forward.normalized().angle_to(to_target.normalized()))
	return angle <= half_angle_deg

static func roll_crit(crit_chance: float) -> bool:
	return randf() < clampf(crit_chance, 0.0, 1.0)

static func compute_damage(base: float, attack: float, defense: float, crit_mult: float, is_crit: bool, multiplier: float = 1.0) -> float:
	var raw := (base + attack * 0.6) * multiplier
	var reduced := raw * (100.0 / (100.0 + maxf(defense, 0.0)))
	if is_crit:
		reduced *= crit_mult
	return maxf(1.0, reduced)

static func spawn_damage_number(parent: Node, world_pos: Vector3, amount: float, is_crit: bool = false, color_override: Color = Color(0, 0, 0, 0)) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var label := Label3D.new()
	label.text = str(int(round(amount)))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.01
	label.font_size = 64 if is_crit else 46
	label.outline_size = 12
	label.outline_modulate = Color(0.1, 0.08, 0.06, 0.9)
	if color_override.a > 0.0:
		label.modulate = color_override
	else:
		label.modulate = Color(1.0, 0.85, 0.25) if is_crit else Color(1.0, 0.98, 0.92)
	label.position = world_pos + Vector3(randf_range(-0.25, 0.25), 0.35, randf_range(-0.25, 0.25))
	parent.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y + (1.4 if is_crit else 1.0), 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.65).set_delay(0.25)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.65).set_delay(0.25)
	tween.chain().tween_callback(label.queue_free)

static func spawn_hit_spark(parent: Node, world_pos: Vector3, color: Color = Color(1.0, 0.9, 0.55)) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var spark := Node3D.new()
	spark.position = world_pos
	parent.add_child(spark)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	mesh.radial_segments = 6
	mesh.rings = 3
	var dirs: Array[Vector3] = []
	for i in range(8):
		var dir := Vector3(randf_range(-1, 1), randf_range(0.1, 1.2), randf_range(-1, 1)).normalized()
		dirs.append(dir)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mat
		spark.add_child(m)
		var tween := m.create_tween()
		tween.set_parallel(true)
		tween.tween_property(m, "position", dir * randf_range(0.8, 1.6), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(m, "scale", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var free_tween := spark.create_tween()
	free_tween.tween_interval(0.35)
	free_tween.tween_callback(spark.queue_free)
