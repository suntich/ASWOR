# ASWOR —— 治愈系史诗风格 3D 开放世界（探索 + 战斗）

> “宫崎骏的温暖手绘感 + 新海诚的壮丽天空 + 塞尔达旷野之息的开阔世界”  
> 基于 **Godot 4.3（GDScript + Mobile 渲染器）** 开发的 Android 优先 3D 开放世界动作探索游戏。

---

## 进度清单

### 已完成（M1）
- [x] 项目骨架与规范目录结构（`scenes` / `scripts` / `shaders` / `ui` / `data` / `assets` / `docs`）
- [x] Godot 4.3 Mobile 渲染器配置与 Android 导出预设（`project.godot`、`export_presets.cfg`）
- [x] GitHub Actions 自动构建 Android Debug APK 工作流（`.github/workflows/build-android.yml`）
- [x] 全局 Autoload 系统：`EventBus`、`SettingsManager`、`SaveManager`、`AudioManager`（占位接口）
- [x] 风格化天空着色器（`stylized_sky.gdshader`：深蓝到浅蓝渐变、太阳光晕、积云与高空环形卷云）
- [x] 风格化地形着色器与程序化地形生成器（`terrain_stylized.gdshader` + `terrain_chunk.gd`：金色麦田、绿色丘陵、蜿蜒石板小路、野花点缀）
- [x] 起始区域低模奇观占位（远处圆形山城与高耸尖塔、红瓦白墙农舍、旋转风车、高架拱形石桥）
- [x] 首次进入电影化开场镜头（从高空缓缓下降到麦田小路）
- [x] 第三人称角色控制器（待机/移动/奔跑/跳跃/翻滚、披风摆动）与 `SpringArm3D` 平滑跟随镜头
- [x] 手机优先 HUD（血条、体力条、小地图区域标签、虚拟摇杆、右侧滑动视角、攻击/跳跃/闪避/技能/交互按钮）

### 已完成（M2）
- [x] 动态金色麦田与草地 GPU 实例化（`MultiMeshInstance3D` + `shaders/stylized_grass.gdshader`，支持风场波浪起伏、草尖暖黄高亮与冷蓝阴影，自动避开石板小路）
- [x] 地形缓慢移动的云影投影（`shaders/terrain_stylized.gdshader`）
- [x] 野花丛 GPU 实例化（`scripts/world/flower_field.gd`：红色罂粟、白色雏菊、蓝色小花）
- [x] 屏幕空间轻量后处理（`shaders/post_atmosphere.gdshader`：柔和丁达尔光束与轻微暗角，兼容 Mobile 渲染器）
- [x] 环境生命感系统（`scripts/world/ambient_life.gd`：盘旋的白色飞鸟群 + 飘落的金色叶片/花瓣粒子）
- [x] 起始区域美术细化（农舍半木结构横梁、烟囱、门窗色块，石板小路木质围栏、风格化圆冠树木）
- [x] M2 视觉规范文档（`docs/m2_visual_guide.md`）

### 进行中
- [ ] 无（等待下一步指示；注：**当前环境无法完成 Android APK 构建**，本地与自动打包需在具备 Godot 4.3 + Android SDK 的环境中执行）

### 待办（Roadmap）
- [ ] M3：完整战斗系统（三连击、蓄力重击、顿帧、屏幕微震、完美闪避子弹时间、伤害数字、史莱姆及其分裂机制）
- [ ] M4：其余 7 种怪物与 AI 行为树、掉落系统、背包与装备
- [ ] M5：2km × 2km 分块流式大地图、6 大生态群系、6 大奇观地标精细化、小地图与全屏地图迷雾、观景塔
- [ ] M6：骑马、滑翔翼、攀爬（含体力消耗）
- [ ] M7：昼夜循环、动态天气（晴/多云/雨/雾/雷暴）、动态配乐与环境音效接入、巨像守卫首领战、成就系统
- [ ] M8：LOD / 遮挡剔除 / 对象池性能优化、画质设置界面、省电模式、Release 发布与 APK 验收

---

## 运行方式

### 1. 电脑端本地调试
1. 下载并安装 **Godot 4.3 Stable**（Standard 版本即可）。
2. 打开 Godot，选择 **导入**，定位到本仓库根目录下的 `project.godot`。
3. 按 `F5` 运行主场景 `scenes/main.tscn`。

### 2. Android 构建方式
#### 自动构建（推荐）
每次推送代码到 `main` 或工作分支时，GitHub Actions（`.github/workflows/build-android.yml`）会自动下载 Godot 4.3 与导出模板，生成并上传 `ASWOR-debug-apk` Artifact。

#### 本地导出
1. 在 Godot 中安装 Android 导出模板，并配置好 Java 17、Android SDK 与 Debug Keystore。
2. 菜单选择 **项目 -> 导出 -> Android -> 导出项目**，输出路径为 `build/ASWOR-debug.apk`。

---

## 操作说明

| 操作 | 手机触控 | 键盘 / 鼠标 | 手柄 |
| --- | --- | --- | --- |
| 移动 | 左侧虚拟摇杆 | `W` `A` `S` `D` | 左摇杆 |
| 视角旋转 | 右侧空白区域滑动 | 按住鼠标右键拖动 | 右摇杆（待完善） |
| 奔跑 | （摇杆外推后续增强） | 按住 `Shift` | `LB` |
| 跳跃 | 右下角「跳跃」按钮 | `Space` | `A` |
| 闪避 / 翻滚 | 右下角「闪避」按钮 | `C` | `B` |
| 攻击 | 右下角「攻击」按钮 | 鼠标左键 | `X` |
| 交互 | 右下角「交互」按钮 | `E` | `Y` |
| 技能 | 右下角「技能」按钮 | `Q` | `RB` |

---

## 音频资源说明
当前 `scripts/autoload/audio_manager.gd` 为占位接口，尚未打包音频文件。后续 M7 阶段计划在 `assets/audio/` 下接入免版权/可商用的管弦乐、钢琴、风声、鸟鸣、水声与战斗音效资源。
