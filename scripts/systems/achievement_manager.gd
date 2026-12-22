extends Node
## 成就管理器（Autoload）：监听击杀、探索、收集事件，解锁成就并提示。

var achievements: Array[Dictionary] = [
	{"id": "slime_slayer_100", "name": "史莱姆克星", "desc": "击败 100 只史莱姆", "unlocked": false},
	{"id": "all_towers", "name": "登高望远", "desc": "登上所有观景塔", "unlocked": false},
	{"id": "first_landmark", "name": "旅人初见", "desc": "发现第一处地标", "unlocked": false},
	{"id": "all_landmarks", "name": "奇观巡礼", "desc": "发现全部 6 处奇观地标", "unlocked": false},
	{"id": "first_blood", "name": "初战告捷", "desc": "击败第一只怪物", "unlocked": false},
	{"id": "boss_slayer", "name": "巨像终结者", "desc": "击败巨像守卫", "unlocked": false},
	{"id": "explorer_50", "name": "探索者", "desc": "地图探索度达到 50%", "unlocked": false},
	{"id": "collector", "name": "收藏家", "desc": "收集 10 种不同物品", "unlocked": false},
	{"id": "level_10", "name": "历练成长", "desc": "角色等级达到 10 级", "unlocked": false},
	{"id": "rider", "name": "策马奔腾", "desc": "骑马奔跑 500 米", "unlocked": false},
]

var _kill_total: int = 0
var _slime_kills: int = 0
var _towers_climbed: Array[String] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.landmark_discovered.connect(_on_landmark_discovered)
	EventBus.player_level_up.connect(_on_level_up)
	EventBus.item_collected.connect(func(_id, _c): _check_collector())
	InventoryManager.inventory_changed.connect(_check_collector)

func _unlock(id: String) -> void:
	for a in achievements:
		if a["id"] == id:
			if not a["unlocked"]:
				a["unlocked"] = true
				EventBus.notify.emit("成就达成：" + str(a["name"]))
				AudioManager.play_sfx("achievement")
			return

func get_all() -> Array[Dictionary]:
	return achievements

func notify_kill(monster_id: String) -> void:
	_kill_total += 1
	if monster_id in ["slime", "fire_slime", "ice_slime", "poison_slime", "giant_slime"]:
		_slime_kills += 1
	if _kill_total >= 1:
		_unlock("first_blood")
	if _slime_kills >= 100:
		_unlock("slime_slayer_100")
	if monster_id == "colossus_guardian":
		_unlock("boss_slayer")

func _on_landmark_discovered(_id: String, _name: String) -> void:
	_unlock("first_landmark")
	var discovered: Array = SaveManager.current_data.get("discovered_landmarks", [])
	if discovered.size() >= 6:
		_unlock("all_landmarks")

func _on_level_up(level: int) -> void:
	if level >= 10:
		_unlock("level_10")

func _check_collector() -> void:
	if InventoryManager.items.size() >= 10:
		_unlock("collector")

func notify_tower_climbed(tower_id: String) -> void:
	if not _towers_climbed.has(tower_id):
		_towers_climbed.append(tower_id)
	var total := 0
	for n in get_tree().get_nodes_in_group("watchtowers"):
		total += 1
	if total > 0 and _towers_climbed.size() >= total:
		_unlock("all_towers")

func notify_exploration(percent: float) -> void:
	if percent >= 50.0:
		_unlock("explorer_50")

func notify_ride_distance(meters: float) -> void:
	if meters >= 500.0:
		_unlock("rider")
