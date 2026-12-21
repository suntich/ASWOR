extends Node
## 全局事件总线：用于解耦玩家、UI、世界系统与战斗系统之间的通信

# 玩家状态变化信号
signal player_hp_changed(current: float, maximum: float)
signal player_stamina_changed(current: float, maximum: float)
signal player_died()
signal player_action_requested(action_name: String)

# 移动与镜头输入（主要供触控摇杆与按钮转发）
signal touch_move_changed(direction: Vector2)
signal touch_camera_dragged(relative: Vector2)

# 世界与探索信号
signal region_entered(region_id: String, region_name: String)
signal landmark_discovered(landmark_id: String, landmark_name: String)
signal intro_cinematic_finished()

# 设置变更
signal settings_changed(key: String, value: Variant)
