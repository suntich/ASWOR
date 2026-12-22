class_name MapUI
extends CanvasLayer
## 小地图（右上角实时绘制）+ 全屏地图（M 键或点击小地图打开）
## 未探索区域为迷雾，探索后逐渐点亮（按 32m 网格记录 explored_cells）；观景塔登顶解锁大范围区域。

const CELL_SIZE: float = 32.0
const WORLD_SIZE: float = 2048.0
const HALF_WORLD: float = 1024.0
const REVEAL_RADIUS: float = 70.0

var _minimap: Control
var _fullmap: Control
var _fullmap_root: Control
var _explored: Dictionary = {}       # "cx,cz" -> true
var _player: Node3D = null
var _reveal_timer: float = 0.0
var _full_open: bool = false
var _landmark_positions: Array = []

func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_explored()
	_setup_landmarks()
	_build_minimap()
	_build_fullmap()
	EventBus.map_revealed.connect(_on_map_revealed)
	EventBus.landmark_discovered.connect(func(_id, _n): _fullmap.queue_redraw())

func _load_explored() -> void:
	var cells: Array = SaveManager.current_data.get("explored_cells", [])
	for c in cells:
		_explored[str(c)] = true

func _setup_landmarks() -> void:
	_landmark_positions = [
		{"name": "金色麦田草原", "pos": Vector2(0, -20), "color": Color(0.95, 0.8, 0.3)},
		{"name": "野花丘陵", "pos": Vector2(-320, -220), "color": Color(0.9, 0.4, 0.4)},
		{"name": "巨像山谷", "pos": Vector2(360, -320), "color": Color(0.75, 0.75, 0.7)},
		{"name": "云海高地", "pos": Vector2(-520, -620), "color": Color(0.6, 0.85, 1.0)},
		{"name": "滨海港湾", "pos": Vector2(640, 420), "color": Color(0.3, 0.65, 0.85)},
		{"name": "古城废墟", "pos": Vector2(-380, 380), "color": Color(0.55, 0.55, 0.6)},
		{"name": "圆形山城", "pos": Vector2(0, -260), "color": Color(0.85, 0.5, 0.35)},
		{"name": "浮空大教堂", "pos": Vector2(-380, 220), "color": Color(0.95, 0.9, 0.75)},
	]

func _build_minimap() -> void:
	_minimap = Control.new()
	_minimap.name = "MinimapCanvas"
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.offset_left = -150.0
	_minimap.offset_top = 18.0
	_minimap.offset_right = -20.0
	_minimap.offset_bottom = 148.0
	_minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	_minimap.draw.connect(_draw_minimap)
	_minimap.gui_input.connect(_on_minimap_input)
	add_child(_minimap)

func _build_fullmap() -> void:
	_fullmap_root = Control.new()
	_fullmap_root.name = "FullMapRoot"
	_fullmap_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fullmap_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_fullmap_root.visible = false
	add_child(_fullmap_root)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.09, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fullmap_root.add_child(dim)

	_fullmap = Control.new()
	_fullmap.name = "FullMapCanvas"
	_fullmap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fullmap.offset_left = 80.0
	_fullmap.offset_right = -80.0
	_fullmap.offset_top = 70.0
	_fullmap.offset_bottom = -70.0
	_fullmap.draw.connect(_draw_fullmap)
	_fullmap_root.add_child(_fullmap)

	var title := Label.new()
	title.text = "世界地图（已探索区域点亮，点击任意处关闭）"
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_top = 20.0
	title.offset_left = -300.0
	title.offset_right = 300.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	_fullmap_root.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "关闭 (M)"
	close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = -150.0
	close_btn.offset_top = 16.0
	close_btn.offset_right = -24.0
	close_btn.offset_bottom = 60.0
	close_btn.pressed.connect(func(): _toggle_fullmap(false))
	_fullmap_root.add_child(close_btn)

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	_reveal_timer -= delta
	if _reveal_timer <= 0.0 and _player != null and is_instance_valid(_player):
		_reveal_timer = 0.6
		_reveal_around(_player.global_position, REVEAL_RADIUS)
		_persist_explored()
		_minimap.queue_redraw()
		if _full_open:
			_fullmap.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_M:
			_toggle_fullmap(not _full_open)

func _on_minimap_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_toggle_fullmap(true)

func _toggle_fullmap(open: bool) -> void:
	_full_open = open
	_fullmap_root.visible = open
	if open:
		_fullmap.queue_redraw()

func _cell_key(cx: int, cz: int) -> String:
	return "%d,%d" % [cx, cz]

func _world_to_cell(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor((x + HALF_WORLD) / CELL_SIZE)), int(floor((z + HALF_WORLD) / CELL_SIZE)))

func _reveal_around(pos: Vector3, radius: float) -> void:
	var min_cell := _world_to_cell(pos.x - radius, pos.z - radius)
	var max_cell := _world_to_cell(pos.x + radius, pos.z + radius)
	for cz in range(min_cell.y, max_cell.y + 1):
		for cx in range(min_cell.x, max_cell.x + 1):
			var wx := -HALF_WORLD + (cx + 0.5) * CELL_SIZE
			var wz := -HALF_WORLD + (cz + 0.5) * CELL_SIZE
			if Vector2(wx - pos.x, wz - pos.z).length() <= radius:
				_explored[_cell_key(cx, cz)] = true

func _on_map_revealed(center: Vector3, radius: float) -> void:
	_reveal_around(center, radius)
	_persist_explored()
	_minimap.queue_redraw()
	if _full_open:
		_fullmap.queue_redraw()

func _persist_explored() -> void:
	var cells: Array = _explored.keys()
	SaveManager.current_data["explored_cells"] = cells

func get_exploration_percent() -> float:
	var total_cells := int(WORLD_SIZE / CELL_SIZE) * int(WORLD_SIZE / CELL_SIZE)
	return clampf(float(_explored.size()) / float(total_cells) * 100.0, 0.0, 100.0)

func _biome_color_at(x: float, z: float) -> Color:
	if Vector2(x, z + 20.0).length() < 260.0:
		return Color(0.86, 0.7, 0.3)
	if Vector2(x + 320.0, z + 220.0).length() < 230.0:
		return Color(0.55, 0.72, 0.35)
	if Vector2(x - 360.0, z + 320.0).length() < 280.0:
		return Color(0.62, 0.62, 0.58)
	if Vector2(x + 520.0, z + 620.0).length() < 260.0:
		return Color(0.55, 0.75, 0.85)
	if Vector2(x - 640.0, z - 420.0).length() < 320.0:
		return Color(0.2, 0.5, 0.62)
	if Vector2(x + 380.0, z - 380.0).length() < 240.0:
		return Color(0.4, 0.4, 0.42)
	return Color(0.35, 0.55, 0.3)

func _draw_minimap() -> void:
	var size := _minimap.size
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 4.0
	_minimap.draw_circle(center, radius + 4.0, Color(0.1, 0.12, 0.16, 0.8))
	_minimap.draw_circle(center, radius, Color(0.16, 0.2, 0.26, 0.9))
	if _player == null or not is_instance_valid(_player):
		return
	var ppos := _player.global_position
	var range_m := 140.0
	var cell_px := CELL_SIZE / range_m * radius
	var pcell := _world_to_cell(ppos.x, ppos.z)
	var cell_radius := int(ceil(range_m / CELL_SIZE)) + 1
	for dz in range(-cell_radius, cell_radius + 1):
		for dx in range(-cell_radius, cell_radius + 1):
			var cx := pcell.x + dx
			var cz := pcell.y + dz
			if not _explored.has(_cell_key(cx, cz)):
				continue
			var wx := -HALF_WORLD + (cx + 0.5) * CELL_SIZE
			var wz := -HALF_WORLD + (cz + 0.5) * CELL_SIZE
			var sx := center.x + (wx - ppos.x) / range_m * radius
			var sy := center.y + (wz - ppos.z) / range_m * radius
			if Vector2(sx - center.x, sy - center.y).length() > radius:
				continue
			var col := _biome_color_at(wx, wz)
			_minimap.draw_rect(Rect2(sx - cell_px * 0.55, sy - cell_px * 0.55, cell_px * 1.1, cell_px * 1.1), col)
	# 地标点
	for lm in _landmark_positions:
		var p: Vector2 = lm["pos"]
		if Vector2(p.x - ppos.x, p.y - ppos.z).length() > range_m:
			continue
		var sx := center.x + (p.x - ppos.x) / range_m * radius
		var sy := center.y + (p.y - ppos.z) / range_m * radius
		_minimap.draw_circle(Vector2(sx, sy), 4.0, lm["color"])
	# 玩家箭头
	var yaw: float = _player.rotation.y if _player.get("rotation") != null else 0.0
	var rig := _player.get_node_or_null("CameraRig")
	if rig:
		yaw = rig.rotation.y
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-fwd.y, fwd.x)
	var tip := center + fwd * 10.0
	var left := center - fwd * 6.0 + side * 6.0
	var right := center - fwd * 6.0 - side * 6.0
	_minimap.draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(1.0, 0.95, 0.75))
	# 外圈
	_minimap.draw_arc(center, radius, 0.0, TAU, 48, Color(1.0, 0.95, 0.82, 0.75), 2.5)

func _draw_fullmap() -> void:
	var size := _fullmap.size
	var map_side := minf(size.x, size.y) - 20.0
	var origin := (size - Vector2(map_side, map_side)) * 0.5
	var scale := map_side / WORLD_SIZE
	_fullmap.draw_rect(Rect2(origin, Vector2(map_side, map_side)), Color(0.1, 0.14, 0.2, 0.95))
	var cols := int(WORLD_SIZE / CELL_SIZE)
	var cell_px := CELL_SIZE * scale
	for key in _explored.keys():
		var parts: PackedStringArray = str(key).split(",")
		if parts.size() != 2:
			continue
		var cx := int(parts[0])
		var cz := int(parts[1])
		var wx := -HALF_WORLD + (cx + 0.5) * CELL_SIZE
		var wz := -HALF_WORLD + (cz + 0.5) * CELL_SIZE
		var col := _biome_color_at(wx, wz)
		var rx := origin.x + (wx + HALF_WORLD) * scale - cell_px * 0.55
		var ry := origin.y + (wz + HALF_WORLD) * scale - cell_px * 0.55
		_fullmap.draw_rect(Rect2(rx, ry, cell_px * 1.1, cell_px * 1.1), col)
	# 地标图标与名称
	for lm in _landmark_positions:
		var p: Vector2 = lm["pos"]
		var sx := origin.x + (p.x + HALF_WORLD) * scale
		var sy := origin.y + (p.y + HALF_WORLD) * scale
		_fullmap.draw_circle(Vector2(sx, sy), 6.0, lm["color"])
		_fullmap.draw_string(ThemeDB.fallback_font, Vector2(sx + 8.0, sy + 4.0), str(lm["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.95, 0.85))
	# 玩家位置
	if _player != null and is_instance_valid(_player):
		var ppos := _player.global_position
		var sx := origin.x + (ppos.x + HALF_WORLD) * scale
		var sy := origin.y + (ppos.z + HALF_WORLD) * scale
		_fullmap.draw_circle(Vector2(sx, sy), 6.0, Color(1.0, 0.95, 0.75))
	# 边框与探索度
	_fullmap.draw_rect(Rect2(origin, Vector2(map_side, map_side)), Color(1.0, 0.9, 0.7, 0.7), false, 2.0)
	_fullmap.draw_string(ThemeDB.fallback_font, Vector2(origin.x, origin.y - 10.0), "探索度：%.1f%%" % get_exploration_percent(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.9, 0.7))
