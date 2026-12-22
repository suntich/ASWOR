class_name TerrainGenerator
extends MeshInstance3D
## 程序化大地形生成器（M5 版）：2km × 2km 无缝世界，FastNoiseLite 基础起伏 + 手工群系高度修饰。
## 提供 sample_height(x, z) 供所有系统查询高度；内部按 128m 分块生成网格与碰撞，供流式加载使用。

const WORLD_SIZE: float = 2048.0
const HALF_WORLD: float = 1024.0
const CHUNK_SIZE: float = 128.0
const CHUNK_SUBDIV: int = 16

@export var terrain_size: float = 2048.0
@export var height_scale: float = 22.0
@export var terrain_material: Material

var _noise: FastNoiseLite
var _detail_noise: FastNoiseLite
var _ridge_noise: FastNoiseLite
var _chunks: Dictionary = {}          # chunk key Vector2i -> MeshInstance3D
var _chunk_data: Dictionary = {}      # key -> {mesh, body}
var _player: Node3D = null
var _stream_timer: float = 0.0
var stream_radius_chunks: int = 3     # 以玩家为中心 7x7 个 128m 分块可见
var _world_ready: bool = false

func _ready() -> void:
	add_to_group("terrain")
	_init_noise()
	_build_all_chunks()
	# 立即为出生点附近建立碰撞，避免开局下坠穿透
	var spawn_key := Vector2i(int(floor((0.0 + HALF_WORLD) / CHUNK_SIZE)), int(floor((12.0 + HALF_WORLD) / CHUNK_SIZE)))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := Vector2i(spawn_key.x + dx, spawn_key.y + dz)
			if _chunk_data.has(key):
				_ensure_collision(key)

func _init_noise() -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = 20261221
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.0032
	_noise.fractal_octaves = 4

	_detail_noise = FastNoiseLite.new()
	_detail_noise.seed = 77123
	_detail_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_detail_noise.frequency = 0.012
	_detail_noise.fractal_octaves = 2

	_ridge_noise = FastNoiseLite.new()
	_ridge_noise.seed = 99881
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge_noise.frequency = 0.0022
	_ridge_noise.fractal_octaves = 3

func sample_height(x: float, z: float) -> float:
	if _noise == null:
		_init_noise()
	# 基础起伏
	var n := _noise.get_noise_2d(x, z) * height_scale
	var detail := _detail_noise.get_noise_2d(x, z) * 1.4
	var h := n + detail

	# 起始金色麦田草原（中心 0, -20 附近）平缓
	var start_dist := Vector2(x - 0.0, z + 20.0).length()
	var start_flat := 1.0 - smoothstep(70.0, 220.0, start_dist)
	h = lerpf(h, h * 0.35 + 1.5, start_flat)

	# 蜿蜒石板小路（沿 z 轴延伸）
	var path_x := sin(z * 0.011) * 16.0 + sin(z * 0.023) * 7.0
	var dist_path := absf(x - path_x)
	var path_flatten := 1.0 - smoothstep(2.5, 9.0, dist_path)
	if z < 120.0 and z > -900.0:
		h = lerpf(h, h * 0.5, clampf(path_flatten, 0.0, 1.0) * 0.8)

	# 圆形山城高地（z = -260, x = 0 附近）
	var castle_dist := Vector2(x - 0.0, z + 260.0).length()
	var hill := clampf(1.0 - castle_dist / 120.0, 0.0, 1.0)
	h += hill * hill * 46.0

	# 野花丘陵（x = -320, z = -220）
	var flower_dist := Vector2(x + 320.0, z + 220.0).length()
	var fh := clampf(1.0 - flower_dist / 190.0, 0.0, 1.0)
	h += fh * fh * 24.0 + sin(x * 0.02) * cos(z * 0.02) * 3.0 * fh

	# 巨像山谷（x = 360, z = -320）两侧山脊夹着山谷
	var valley_x := x - 360.0
	var valley_z := z + 320.0
	var valley_mask := clampf(1.0 - Vector2(valley_x, valley_z).length() / 260.0, 0.0, 1.0)
	h += valley_mask * (absf(valley_x) * 0.35 + 18.0) * 0.9
	h -= valley_mask * 12.0

	# 云海高地（x = -520, z = -620）：高海拔台地
	var cloud_dist := Vector2(x + 520.0, z + 620.0).length()
	var ch := clampf(1.0 - cloud_dist / 230.0, 0.0, 1.0)
	h += smoothstep(0.0, 1.0, ch) * 85.0

	# 滨海港湾（x = 640, z = 420）：低洼浅水区
	var harbor_dist := Vector2(x - 640.0, z - 420.0).length()
	var hb := clampf(1.0 - harbor_dist / 300.0, 0.0, 1.0)
	h = lerpf(h, -8.0, smoothstep(0.0, 1.0, hb) * 0.95)

	# 古城废墟（x = -380, z = 380）：较平坦的台地
	var ruins_dist := Vector2(x + 380.0, z - 380.0).length()
	var hr := clampf(1.0 - ruins_dist / 200.0, 0.0, 1.0)
	h = lerpf(h, 8.0 + _ridge_noise.get_noise_2d(x, z) * 3.0, smoothstep(0.0, 1.0, hr) * 0.7)

	# 世界边缘抬升为远山，避免出现平直边界（软边界）
	var edge := maxf(absf(x), absf(z))
	if edge > HALF_WORLD - 160.0:
		var e := clampf((edge - (HALF_WORLD - 160.0)) / 160.0, 0.0, 1.0)
		h += e * e * 90.0

	# 河流：从云海高地流向滨海港湾的蜿蜒河道下切
	var river_x := sin(z * 0.008) * 90.0 + 180.0 + (z - 300.0) * 0.45
	if z > -500.0 and z < 650.0:
		var river_dist := absf(x - river_x)
		var river_cut := (1.0 - smoothstep(0.0, 26.0, river_dist))
		h -= river_cut * 12.0

	return h

func get_biome_at(x: float, z: float) -> String:
	var d_start := Vector2(x, z + 20.0).length()
	if d_start < 260.0:
		return "wheat_plain"
	if Vector2(x + 320.0, z + 220.0).length() < 230.0:
		return "flower_hills"
	if Vector2(x - 360.0, z + 320.0).length() < 280.0:
		return "colossus_valley"
	if Vector2(x + 520.0, z + 620.0).length() < 260.0:
		return "cloud_highland"
	if Vector2(x - 640.0, z - 420.0).length() < 320.0:
		return "coastal_harbor"
	if Vector2(x + 380.0, z - 380.0).length() < 240.0:
		return "ancient_ruins"
	return "wilds"

func _build_all_chunks() -> void:
	var count := int(WORLD_SIZE / CHUNK_SIZE)
	for cz in range(count):
		for cx in range(count):
			_build_chunk(Vector2i(cx, cz))
	_world_ready = true

func _build_chunk(key: Vector2i) -> void:
	var origin_x := -HALF_WORLD + float(key.x) * CHUNK_SIZE
	var origin_z := -HALF_WORLD + float(key.y) * CHUNK_SIZE
	var step := CHUNK_SIZE / float(CHUNK_SUBDIV)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(CHUNK_SUBDIV + 1):
		var z := origin_z + iz * step
		for ix in range(CHUNK_SUBDIV + 1):
			var x := origin_x + ix * step
			var y := sample_height(x, z)
			st.set_uv(Vector2((x + HALF_WORLD) / WORLD_SIZE, (z + HALF_WORLD) / WORLD_SIZE))
			st.add_vertex(Vector3(x, y, z))
	var stride := CHUNK_SUBDIV + 1
	for iz in range(CHUNK_SUBDIV):
		for ix in range(CHUNK_SUBDIV):
			var i0 := iz * stride + ix
			var i1 := i0 + 1
			var i2 := i0 + stride
			var i3 := i2 + 1
			st.add_index(i0)
			st.add_index(i1)
			st.add_index(i2)
			st.add_index(i1)
			st.add_index(i3)
			st.add_index(i2)
	st.generate_normals()
	var array_mesh := st.commit()
	var chunk := MeshInstance3D.new()
	chunk.name = "Chunk_%d_%d" % [key.x, key.y]
	chunk.mesh = array_mesh
	if terrain_material:
		chunk.material_override = terrain_material
	add_child(chunk)
	_chunk_data[key] = {"mesh": chunk, "body": null}

func _ensure_collision(key: Vector2i) -> void:
	var d: Dictionary = _chunk_data.get(key, {})
	if d.is_empty() or d.get("body") != null:
		return
	var chunk: MeshInstance3D = d["mesh"]
	var body := StaticBody3D.new()
	body.name = "Col_%d_%d" % [key.x, key.y]
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces((chunk.mesh as ArrayMesh).get_faces())
	col.shape = shape
	body.add_child(col)
	chunk.add_child(body)
	d["body"] = body
	_chunk_data[key] = d

func _remove_collision(key: Vector2i) -> void:
	var d: Dictionary = _chunk_data.get(key, {})
	if d.is_empty():
		return
	var body: Node = d.get("body")
	if body != null and is_instance_valid(body):
		body.queue_free()
	d["body"] = null
	_chunk_data[key] = d

func _process(delta: float) -> void:
	_stream_timer -= delta
	if _stream_timer > 0.0:
		return
	_stream_timer = 0.4
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	_stream_around(_player.global_position)

func _stream_around(pos: Vector3) -> void:
	var count := int(WORLD_SIZE / CHUNK_SIZE)
	var pcx := int(floor((pos.x + HALF_WORLD) / CHUNK_SIZE))
	var pcz := int(floor((pos.z + HALF_WORLD) / CHUNK_SIZE))
	# 可见范围：流式显示分块
	for key in _chunk_data.keys():
		var k: Vector2i = key
		var chunk: MeshInstance3D = _chunk_data[k]["mesh"]
		var dist_c := maxi(absi(k.x - pcx), absi(k.y - pcz))
		chunk.visible = dist_c <= stream_radius_chunks
	# 碰撞范围：玩家附近 3x3 分块
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := Vector2i(pcx + dx, pcz + dz)
			if key.x >= 0 and key.x < count and key.y >= 0 and key.y < count:
				_ensure_collision(key)
	# 回收远处碰撞（保留玩家周围 2 格缓冲）
	for key in _chunk_data.keys():
		var k: Vector2i = key
		if _chunk_data[k].get("body") != null:
			if maxi(absi(k.x - pcx), absi(k.y - pcz)) > 3:
				_remove_collision(k)
