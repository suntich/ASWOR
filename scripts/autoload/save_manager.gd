extends Node
## 存档管理器：支持自动存档与手动存档（位置、生命、体力、已发现地标、探索度）

const SAVE_PATH := "user://save_slot_0.json"

var current_data: Dictionary = {
	"version": 1,
	"player_pos": [0.0, 2.0, 0.0],
	"player_yaw": 0.0,
	"hp": 100.0,
	"max_hp": 100.0,
	"level": 1,
	"exp": 0,
	"discovered_landmarks": [],
	"last_campfire": [0.0, 2.0, 0.0],
}

func save_game(extra_data: Dictionary = {}) -> bool:
	for k in extra_data.keys():
		current_data[k] = extra_data[k]
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: 无法写入存档文件 " + SAVE_PATH)
		return false
	file.store_string(JSON.stringify(current_data, "\t"))
	file.close()
	return true

func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return current_data.duplicate(true)
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return current_data.duplicate(true)
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			current_data[k] = parsed[k]
	return current_data.duplicate(true)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)
