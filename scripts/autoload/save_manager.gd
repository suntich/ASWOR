extends Node
## 存档管理器：支持自动存档与手动存档（位置、等级、背包、装备、已发现地标、探索度、图鉴、成就）

const SAVE_PATH := "user://save_slot_0.json"
const MAP_FOG_PATH := "user://map_fog.dat"

var current_data: Dictionary = {
	"version": 2,
	"player_pos": [0.0, 2.0, 0.0],
	"player_yaw": 0.0,
	"hp": 100.0,
	"max_hp": 100.0,
	"level": 1,
	"exp": 0,
	"exp_next": 80,
	"bonus_hp": 0.0,
	"bonus_stamina": 0.0,
	"bonus_attack": 0.0,
	"bonus_defense": 0.0,
	"discovered_landmarks": [],
	"last_campfire": [0.0, 2.0, 0.0],
	"kill_counts": {},
	"inventory": {},
	"explored_cells": [],
	"bestiary": {},
	"achievements": [],
	"weather_state": {},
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

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func apply_to_game(data: Dictionary) -> void:
	# 应用等级与成长
	var player := get_tree().get_first_node_in_group("player")
	if player != null and is_instance_valid(player):
		player.level = int(data.get("level", 1))
		player.exp = int(data.get("exp", 0))
		player.exp_next = int(data.get("exp_next", 80))
		player.bonus_hp = float(data.get("bonus_hp", 0.0))
		player.bonus_stamina = float(data.get("bonus_stamina", 0.0))
		player.bonus_attack = float(data.get("bonus_attack", 0.0))
		player.bonus_defense = float(data.get("bonus_defense", 0.0))
		player.hp = minf(float(data.get("hp", player.get_max_hp())), player.get_max_hp())
		player.stamina = player.get_max_stamina()
		if data.has("player_yaw"):
			player._visual_root.rotation.y = float(data["player_yaw"])
		if player.has_method("_emit_vitals"):
			player._emit_vitals()
	# 应用背包
	var inv := get_node_or_null("/root/InventoryManager")
	if inv and inv.has_method("from_save_dict") and data.has("inventory"):
		inv.from_save_dict(data["inventory"])
	# 击杀统计
	var main := get_tree().get_first_node_in_group("main_world")
	if main and data.has("kill_counts"):
		main._kill_counts = data["kill_counts"]
	EventBus.set_meta("kill_counts", data.get("kill_counts", {}))
	EventBus.set_meta("discovered_landmarks", data.get("discovered_landmarks", []))
