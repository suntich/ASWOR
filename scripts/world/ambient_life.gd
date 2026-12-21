extends Node3D
## 环境生命感系统（M2）：白色飞鸟群与飘落的花瓣/金叶粒子

@export var bird_count: int = 18

var _birds: Array[Dictionary] = []
var _time: float = 0.0

func _ready() -> void:
	_spawn_birds()
	_spawn_petals()

func _process(delta: float) -> void:
	_time += delta
	for b in _birds:
		var node: Node3D = b["node"]
		var center: Vector3 = b["center"]
		var radius: float = b["radius"]
		var speed: float = b["speed"]
		var phase: float = b["phase"]
		var angle := _time * speed + phase
		var pos := center + Vector3(
			cos(angle) * radius,
			sin(angle * 2.0 + phase) * 2.4,
			sin(angle) * radius
		)
		node.position = pos
		node.rotation.y = -angle + PI * 0.5
		# 简易振翅
		var flap := sin(_time * 8.5 + phase) * 0.35
		var lw: Node3D = b["left_wing"]
		var rw: Node3D = b["right_wing"]
		lw.rotation.z = flap
		rw.rotation.z = -flap

func _spawn_birds() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.98, 0.96)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(1.1, 0.06, 0.32)

	var rng := RandomNumberGenerator.new()
	rng.seed = 9527

	for i in range(bird_count):
		var bird := Node3D.new()
		bird.name = "Bird_%d" % i

		var lw := MeshInstance3D.new()
		lw.mesh = wing_mesh
		lw.material_override = mat
		lw.position = Vector3(-0.52, 0.0, 0.0)
		bird.add_child(lw)

		var rw := MeshInstance3D.new()
		rw.mesh = wing_mesh
		rw.material_override = mat
		rw.position = Vector3(0.52, 0.0, 0.0)
		bird.add_child(rw)

		add_child(bird)
		_birds.append({
			"node": bird,
			"left_wing": lw,
			"right_wing": rw,
			"center": Vector3(rng.randf_range(-35.0, 45.0), rng.randf_range(38.0, 62.0), rng.randf_range(-160.0, -40.0)),
			"radius": rng.randf_range(18.0, 46.0),
			"speed": rng.randf_range(0.18, 0.34),
			"phase": rng.randf_range(0.0, TAU),
		})

func _spawn_petals() -> void:
	var particles := GPUParticles3D.new()
	particles.name = "DriftingPetals"
	particles.amount = 64
	particles.lifetime = 6.5
	particles.preprocess = 3.0
	particles.position = Vector3(0.0, 9.0, -14.0)

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(32.0, 6.0, 32.0)
	pmat.direction = Vector3(0.85, -0.35, 0.35)
	pmat.spread = 22.0
	pmat.initial_velocity_min = 1.2
	pmat.initial_velocity_max = 2.6
	pmat.gravity = Vector3(0.0, -0.45, 0.0)
	pmat.scale_min = 0.6
	pmat.scale_max = 1.3
	particles.process_material = pmat

	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.12)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.88, 0.56, 0.9)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	particles.draw_pass_1 = quad

	add_child(particles)
