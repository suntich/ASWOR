# ASWOR 架构设计文档（M1）

## 1. 引擎与渲染方案
- **引擎**：Godot 4.3 Stable（GDScript）
- **渲染器**：Mobile（Vulkan Mobile），兼顾 Android 中端设备流畅度与风格化光影表现。
- **纹理压缩**：启用 `ETC2 / ASTC`。
- **画质适配**：通过 `SettingsManager` 控制 `scaling_3d_scale` 与帧率上限（30/60fps），并预留省电模式。

## 2. 目录结构
- `.github/workflows/`：GitHub Actions 自动构建 Android Debug APK。
- `scenes/`：主场景、角色场景、UI 场景。
- `scripts/autoload/`：全局单例（`EventBus`、`SettingsManager`、`SaveManager`、`AudioManager`）。
- `scripts/player/`：第三人称角色状态机、跟随镜头。
- `scripts/world/`：程序化地形生成、地标构建、主世界控制。
- `scripts/ui/`：虚拟摇杆、HUD 控制器。
- `shaders/`：风格化天空着色器、地形着色器。
- `data/`：后续放置怪物、武器、物品的 JSON/Resource 配置。
- `assets/`：后续放置免版权音频与贴图资源。
- `docs/`：设计文档。

## 3. 核心数据流
- **输入解耦**：键盘/手柄通过 `Input Map` 直接读取；手机端虚拟摇杆与右侧滑动视角通过 `EventBus` 发送 `touch_move_changed` / `touch_camera_dragged` 信号，按钮通过 `player_action_requested` 转发给 `PlayerController`。
- **UI 解耦**：`PlayerController` 通过 `EventBus` 广播血量与体力变化，`HUD` 订阅更新，不直接相互引用。
