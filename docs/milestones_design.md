# ASWOR 系统设计文档（M3–M8）

## 1. 代码架构总览
- **Autoload 单例**：`EventBus`（信号总线）、`SettingsManager`（设置）、`SaveManager`（存档）、`AudioManager`（程序化占位音频）、`GameData`（JSON 数据表）、`TimeFx`（顿帧/子弹时间）、`InputSetup`（键鼠/手柄补充映射）、`InventoryManager`（背包/装备/制作）、`LootManager`（掉落/经验/金币）、`AchievementManager`（成就）。
- **数据驱动**：`data/weapons.json`（5 种武器）、`data/monsters.json`（12 种怪物/首领）、`data/items.json`（素材/消耗品/装备）、`data/recipes.json`（营火制作）。新增内容只需改 JSON。
- **玩家**：`player_controller.gd` 战斗状态机（IDLE/MOVE/JUMP/FALL/DODGE/ATTACK/HEAVY/BLOCK/AIM/HIT/DEAD）；`camera_rig.gd` 第三人称镜头（SpringArm 避让、震屏、锁定）；`weapon_visual.gd` 程序化武器模型；`player_extra_movement.gd` 骑马/滑翔/攀爬。
- **怪物**：`enemy_base.gd` 通用 AI 状态机（PATROL/ALERT/CHASE/TELEGRAPH/ATTACK/RECOVER/RETREAT/RETURN/STUNNED/DEAD），含感知范围、视野锥、听觉、夜晚活跃、远距回收、掉落事件。子类：`slime.gd`、`wolf.gd`、`golem.gd`、`vine_flower.gd`、`wind_sprite.gd`、`skeleton_knight.gd`、`giant_turtle.gd`、`colossus_guardian.gd`。
- **世界**：`terrain_chunk.gd` 2km×2km 地形 + 128m 分块流式加载；`biome_landmarks.gd` 六大奇观与探索点；`biome_spawner.gd` 群系刷怪；`weather_system.gd` 昼夜与天气；`distant_scenery.gd` 远山与积云；`lod_manager.gd` 距离裁剪。
- **UI**：`hud_controller.gd`（血条/体力/摇杆/按钮）、`map_ui.gd`（小地图 + 全屏迷雾地图）、`backpack_ui.gd`（物品/装备/制作/图鉴/成就）、`settings_ui.gd`（画质/帧率/视野/灵敏度/音量/震动/省电）、`death_screen.gd`。

## 2. 战斗手感要点
- 轻攻击三连击（武器 combo 倍率），重击蓄力（0.25–1.0 蓄力比例映射伤害与体力消耗）。
- 命中触发 `TimeFx.hit_stop(0.055)` 顿帧 + 镜头震动 + 命中粒子 + 伤害数字（暴击变大变黄）。
- 闪避带 0.34s 无敌帧；无敌帧内被攻击判定命中触发完美闪避：`TimeFx.slow_motion(0.35, 1.2)` 子弹时间。
- 剑盾可格挡（正面减伤 65%），起手 0.28s 内为弹反窗口，弹反使周围敌人失衡 2s（骷髅骑士破防）。
- 弓箭带重力抛物线；风之精灵受到远程伤害追加 50%。

## 3. 世界与探索
- 六大群系中心与半径见 `biome_spawner.gd` / `terrain_chunk.gd::get_biome_at`。
- 奇观：巨像山谷石像头颅+肋骨白石、云海高地悬空拱桥+浮空弧陆、圆形山城+风车原野、滨海港口+白色拱桥帆船、浮空哥特大教堂、古城白色巨塔城墙群。
- 地图迷雾：32m 网格记录 `explored_cells`，玩家周围 70m 点亮，观景塔顶 260m 点亮，存入存档。
- 观景塔 6 座（螺旋台阶可走/爬），营火 6 处（回血并设为复活点），可采集物（草药/矿石/野果/鱼）60 秒重生，遗迹宝箱 5 处。

## 4. 性能策略（Mobile 渲染器）
- 地形 16×16 分块（128m），仅玩家周围 7×7 可见，3×3 碰撞。
- 草/花使用 MultiMesh GPU 实例化；LodManager 按画质距离裁剪。
- 怪物离玩家 85m 自动回收；粒子单次少量；无 Forward+ 专属特性。
- 画质档位映射 `Viewport.scaling_3d_scale` 与 `DirectionalLight3D.directional_shadow_max_distance`；省电模式强制 30fps 并降低缩放与阴影距离。
