extends Node
## 全局事件总线：用于解耦玩家、UI、世界系统与战斗系统之间的通信

# 玩家状态变化信号
signal player_hp_changed(current: float, maximum: float)
signal player_stamina_changed(current: float, maximum: float)
signal player_died()
signal player_respawned()
signal player_action_requested(action_name: String)
signal player_damaged(amount: float)
signal player_status_changed(status_text: String)

# 移动与镜头输入（主要供触控摇杆与按钮转发）
signal touch_move_changed(direction: Vector2)
signal touch_camera_dragged(relative: Vector2)
signal camera_shake_requested(amount: float)
signal lock_target_changed(target: Node)

# 战斗信号
signal damage_dealt(enemy: Node, amount: float, is_crit: bool)
signal enemy_killed(enemy: Node, info: Dictionary)
signal enemy_telegraph(enemy: Node, duration: float)
signal perfect_dodge()
signal weapon_changed(weapon_id: String)

# 背包 / 成长 / 掉落（M4 起使用）
signal item_collected(item_id: String, count: int)
signal loot_dropped(item_id: String, count: int, position: Vector3)
signal gold_changed(total: int)
signal exp_changed(level: int, exp: int, exp_next: int)
signal player_level_up(level: int)
signal notify(text: String)

# 世界与探索信号
signal region_entered(region_id: String, region_name: String)
signal landmark_discovered(landmark_id: String, landmark_name: String)
signal map_revealed(center: Vector3, radius: float)
signal campfire_activated(campfire_id: String)
signal intro_cinematic_finished()

# 设置变更
signal settings_changed(key: String, value: Variant)
