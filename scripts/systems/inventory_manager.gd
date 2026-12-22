extends Node
## 背包与装备管理器（Autoload）：物品、金币、装备栏、武器解锁、使用消耗品、制作。

signal inventory_changed()
signal equipment_changed()

var items: Dictionary = {}          # item_id -> count
var gold: int = 0
var unlocked_weapons: Array[String] = ["longsword", "bow"]
var equipped_weapon: String = "longsword"
var equipped_armor: String = ""
var equipped_accessory: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.item_collected.connect(_on_item_collected)

func reset() -> void:
	items.clear()
	gold = 0
	unlocked_weapons = ["longsword", "bow"]
	equipped_weapon = "longsword"
	equipped_armor = ""
	equipped_accessory = ""
	_apply_equipment()
	inventory_changed.emit()
	equipment_changed.emit()

func add_item(item_id: String, count: int = 1) -> void:
	if not GameData.items.has(item_id):
		return
	items[item_id] = int(items.get(item_id, 0)) + count
	inventory_changed.emit()
	EventBus.notify.emit("获得 " + GameData.get_item_name(item_id) + " ×" + str(count))

func remove_item(item_id: String, count: int = 1) -> bool:
	if int(items.get(item_id, 0)) < count:
		return false
	items[item_id] = int(items.get(item_id, 0)) - count
	if int(items[item_id]) <= 0:
		items.erase(item_id)
	inventory_changed.emit()
	return true

func get_count(item_id: String) -> int:
	return int(items.get(item_id, 0))

func add_gold(amount: int) -> void:
	gold += amount
	EventBus.gold_changed.emit(gold)

func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	EventBus.gold_changed.emit(gold)
	return true

func _on_item_collected(item_id: String, count: int) -> void:
	add_item(item_id, count)

func unlock_weapon(weapon_id: String) -> void:
	if not unlocked_weapons.has(weapon_id):
		unlocked_weapons.append(weapon_id)
		inventory_changed.emit()

func equip_weapon(weapon_id: String) -> bool:
	if not unlocked_weapons.has(weapon_id) or not GameData.weapons.has(weapon_id):
		return false
	equipped_weapon = weapon_id
	_apply_equipment()
	equipment_changed.emit()
	return true

func equip_item(item_id: String) -> bool:
	if not GameData.items.has(item_id):
		return false
	var item: Dictionary = GameData.items[item_id]
	var t := str(item.get("type", ""))
	if t == "armor":
		equipped_armor = item_id
	elif t == "accessory":
		equipped_accessory = item_id
	else:
		return false
	_apply_equipment()
	equipment_changed.emit()
	return true

func use_item(item_id: String) -> bool:
	if not GameData.items.has(item_id) or get_count(item_id) <= 0:
		return false
	var item: Dictionary = GameData.items[item_id]
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not is_instance_valid(player):
		return false
	var used := false
	if item.has("heal") and player.has_method("heal"):
		player.heal(float(item["heal"]))
		used = true
	if item.has("stamina") and player.has_method("restore_stamina"):
		player.restore_stamina(float(item["stamina"]))
		used = true
	if used:
		remove_item(item_id, 1)
		EventBus.notify.emit("使用了 " + str(item.get("name", item_id)))
	return used

func _apply_equipment() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not is_instance_valid(player):
		return
	if player.has_method("equip_weapon"):
		player.equip_weapon(equipped_weapon)
	# 汇总装备属性加成
	var bonus_def := 0.0
	var bonus_atk := 0.0
	var bonus_stamina := 0.0
	var bonus_crit := 0.0
	var bonus_hp := 0.0
	if equipped_armor != "" and GameData.items.has(equipped_armor):
		bonus_def += float(GameData.items[equipped_armor].get("defense", 0.0))
	if equipped_accessory != "" and GameData.items.has(equipped_accessory):
		var acc: Dictionary = GameData.items[equipped_accessory]
		bonus_stamina += float(acc.get("stamina_bonus", 0.0))
		bonus_crit += float(acc.get("crit_bonus", 0.0))
		bonus_atk += float(acc.get("attack_bonus", 0.0))
		bonus_hp += float(acc.get("hp_bonus", 0.0))
	player.set("equip_bonus_defense", bonus_def)
	player.set("equip_bonus_attack", bonus_atk)
	player.set("equip_bonus_stamina", bonus_stamina)
	player.set("equip_bonus_crit", bonus_crit)
	player.set("equip_bonus_hp", bonus_hp)
	if player.has_method("refresh_equipment_stats"):
		player.refresh_equipment_stats()

func craft(recipe: Dictionary) -> bool:
	var result := str(recipe.get("result", ""))
	var gold_cost := int(recipe.get("gold", 0))
	if not spend_gold(gold_cost):
		EventBus.notify.emit("金币不足")
		return false
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for ing in ingredients.keys():
		if get_count(str(ing)) < int(ingredients[ing]):
			add_gold(gold_cost)
			EventBus.notify.emit("材料不足")
			return false
	for ing in ingredients.keys():
		remove_item(str(ing), int(ingredients[ing]))
	var count := int(recipe.get("count", 1))
	if GameData.weapons.has(result):
		unlock_weapon(result)
		EventBus.notify.emit("解锁武器：" + str(GameData.weapons[result].get("name", result)))
	else:
		add_item(result, count)
	return true

func to_save_dict() -> Dictionary:
	return {
		"items": items.duplicate(),
		"gold": gold,
		"unlocked_weapons": unlocked_weapons.duplicate(),
		"equipped_weapon": equipped_weapon,
		"equipped_armor": equipped_armor,
		"equipped_accessory": equipped_accessory,
	}

func from_save_dict(d: Dictionary) -> void:
	if d.has("items") and typeof(d["items"]) == TYPE_DICTIONARY:
		items = d["items"].duplicate()
	gold = int(d.get("gold", 0))
	if d.has("unlocked_weapons"):
		unlocked_weapons = []
		for w in d["unlocked_weapons"]:
			unlocked_weapons.append(str(w))
	if unlocked_weapons.is_empty():
		unlocked_weapons = ["longsword", "bow"]
	equipped_weapon = str(d.get("equipped_weapon", "longsword"))
	equipped_armor = str(d.get("equipped_armor", ""))
	equipped_accessory = str(d.get("equipped_accessory", ""))
	_apply_equipment()
	inventory_changed.emit()
	equipment_changed.emit()
