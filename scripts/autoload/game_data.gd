extends Node
## 全局数据表：从 data/*.json 读取武器、物品、配方、怪物配置（数据驱动，新增内容无需改代码）

var weapons: Dictionary = {}
var items: Dictionary = {}
var recipes: Array = []
var monsters: Dictionary = {}

func _ready() -> void:
	reload_all()

func reload_all() -> void:
	weapons = _load_dict("res://data/weapons.json")
	items = _load_dict("res://data/items.json")
	monsters = _load_dict("res://data/monsters.json")
	recipes = _load_array("res://data/recipes.json")

func _load_dict(path: String) -> Dictionary:
	var parsed: Variant = _parse_json(path)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	push_warning("GameData: 无法读取 " + path)
	return {}

func _load_array(path: String) -> Array:
	var parsed: Variant = _parse_json(path)
	if typeof(parsed) == TYPE_ARRAY:
		return parsed
	push_warning("GameData: 无法读取 " + path)
	return []

func _parse_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	return JSON.parse_string(text)

func get_item_name(item_id: String) -> String:
	if items.has(item_id):
		return str(items[item_id].get("name", item_id))
	return item_id
