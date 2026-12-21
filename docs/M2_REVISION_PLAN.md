# ASWOR M2 画面返工详细方案（M2_REVISION_PLAN）

> **当前阶段说明**：本文档为第 1 步（只写文档，不改代码）。待方案确认后，将按第四节顺序逐项实现，每完成一项单独 commit。
>
> **参考图说明**：仓库中暂未创建 `docs/reference/` 目录（本次参考依据为对话中提供的 9 张参考图，对应任务描述中的 01/02 ~ 09）。后续如需在仓库内归档对比，建议将图片放入 `docs/reference/01.jpg` ~ `09.jpg`。
>
> **渲染器约束（Godot 4.3 Mobile）**：
> - Mobile 渲染器**不支持** Forward+ 专属的 Volumetric Fog（体积雾）、SSAO、SSIL、SDFGI、SSR。
> - 本文所有方案均基于 **Mobile 可用特性**设计：使用 Depth Fog（深度雾）替代体积雾、顶点/光照着色器替代 SSAO、全屏/广告牌假光束替代真体积光束、Baked/Procedural 对比色替代全局光照。
>
> **验证与截图约束**：
> - 当前开发沙盒未安装 Godot，**无法在本地运行引擎并截取游戏画面**。因此每项“已完成”在没有真机/PC 截图前均标记为“待截图验证”，并给出明确的人工/手机验证步骤。

---

## 1. 曝光与色调映射（最高优先级：定位整屏发白）

### (a) 现状
- 文件：`scenes/main.tscn`、`shaders/terrain_stylized.gdshader`、`shaders/stylized_grass.gdshader`、`shaders/post_atmosphere.gdshader`
- 关键参数与问题定位：
  1. **雾冲淡天空与近景**：`WorldEnvironment` 中 `fog_enabled = true`、`fog_density = 0.0018`、`fog_sky_affect = 0.25`，**未设置 `fog_depth_begin`**（默认近距离起雾），且 `fog_sky_affect > 0` 会把天空冲成一片白雾。
  2. **自定义 `light()` 叠加过曝**：`terrain_stylized.gdshader` 与 `stylized_grass.gdshader` 中均为 `DIFFUSE_LIGHT += light_col * 0.95;`，没有区分太阳光与环境光比例，与 `ambient_light_energy = 0.65`（`ambient_light_sky_contribution = 0.72`）及 `SunLight.light_energy = 1.25` 叠加后，地面亮度远超 1.0。
  3. **Glow 阈值过低**：`glow_enabled = true`、`glow_hdr_threshold = 0.95`、`glow_intensity = 0.42`、`glow_bloom = 0.12`，在 Mobile 渲染器下任何亮度接近 1.0 的像素（草地、天空、地面高光）都会触发全屏泛白。
  4. **后处理蒙层发白**：`PostAtmosphere`（`shaders/post_atmosphere.gdshader`）使用 `sun_beam_strength = 0.14` 叠加暖白 `ColorRect`，进一步抬高了画面暗部与中间调亮度。
  5. **色调映射未收紧**：`tonemap_mode = 2`（Filmic），未显式调低 `tonemap_exposure`，默认高光过渡偏平。

### (b) 目标
- 画面直方图呈现健康分布：既有深色阴影（云底、草根、树荫、农舍背光面），也有清晰暖黄高光（麦穗尖、受光白墙、云顶），**严禁出现整屏发白或灰雾蒙屏**。
- 量化参考：天空深蓝 `#1F4E9A`、地平线浅蓝 `#8FC1E8`、麦田金 `#D9A441` / 暗部 `#6B7A2A` 在截图取色时与目标色板偏差控制在肉眼可接受范围内。

### (c) 做法
- 在 `scenes/main.tscn` 中：
  - `tonemap_mode = 3`（ACES，色彩更扎实；若 Mobile 表现偏暗则回退 Filmic + `tonemap_exposure = 0.85`）。
  - `tonemap_exposure = 0.88`、`tonemap_white = 1.6`。
  - `glow_hdr_threshold = 1.45`、`glow_intensity = 0.18`、`glow_bloom = 0.04`（仅让太阳与极亮边缘微发光）。
  - `fog_sky_affect = 0.0`（雾绝不冲淡天空！）。
  - `ambient_light_energy = 0.38`、`SunLight.light_energy = 1.05`。
- 修正 `terrain_stylized.gdshader` 与 `stylized_grass.gdshader` 的 `light()`，控制输出在合理 LDR/HDR 范围：
  ```glsl
  void light() {
      float ndl = dot(NORMAL, LIGHT);
      float lit = smoothstep(-0.10, 0.25, ndl);
      // 用 clamp 避免叠加过曝，暗部使用冷蓝环境染色
      vec3 direct = LIGHT_COLOR * ATTENUATION * lit * 0.72;
      vec3 ambient_shadow = shadow_tint * (1.0 - lit) * 0.32;
      DIFFUSE_LIGHT += (direct + ambient_shadow) * ALBEDO;
  }
  ```
- 暂时关闭或大幅降低 `post_atmosphere.gdshader` 的 `sun_beam_strength`（从 `0.14` 降至 `0.06`），确保不会盖住场景主体。

### (d) 涉及文件
- `scenes/main.tscn`
- `shaders/terrain_stylized.gdshader`
- `shaders/stylized_grass.gdshader`
- `shaders/post_atmosphere.gdshader`

### (e) 验收
- 固定机位（起点小路望向山城尖塔）截图，对比参考图 01/02：天空清晰深蓝、地面能分出金黄麦田与绿色草坡、石板小路清晰可见、无白雾蒙屏。

---

## 2. 天空（深蓝渐变 + 体积感积云 + 弧形卷云）

### (a) 现状
- 文件：`shaders/stylized_sky.gdshader`
- 节点：`WorldEnvironment -> Sky -> ShaderMaterial`
- 当前参数：`zenith_color = (0.09, 0.27, 0.62)`、`mid_sky_color = (0.24, 0.52, 0.86)`、`horizon_color = (0.76, 0.88, 0.98)`、`cloud_coverage = 0.48`、`cloud_speed = 0.008`。
- 问题：因 `fog_sky_affect = 0.25` 与过曝，现有天空完全看不出颜色和云层；且积云仅为单层 4-octave FBM，缺乏厚实的“云底灰蓝 / 云顶暖白”立体分层和醒目的高空弧形卷云。

### (b) 目标
- 对照参考图 01/02、05、06：
  - 天顶深蓝 `#1F4E9A`（`vec3(0.122, 0.306, 0.604)`）渐变至地平线浅蓝 `#8FC1E8`（`vec3(0.561, 0.757, 0.910)`）。
  - **2 层积云**：远景巨大厚实积云团（云底偏灰蓝 `#6E87A8`，云顶受光暖白 `#FFF8E6`）+ 中景蓬松翻涌云边，随时间缓慢流动。
  - **1 层高空弧形/漩涡卷云**：呼应参考图 01、06 的笔触感弧线。

### (c) 做法
- 在 `stylized_sky.gdshader` 中：
  - 将色板严格对齐 `#1F4E9A` 与 `#8FC1E8`。
  - 使用 2 层不同缩放与速度的 FBM 叠加（第 1 层 `uv * 0.42` 主云团 4 octaves，第 2 层 `uv * 1.15` 边缘翻涌细节 3 octaves），并沿 `LIGHT0_DIRECTION` 偏移两次采样计算云层自阴影（法线/密度梯度）。
  - 弧形卷云使用极坐标扭曲带状噪声，仅在 `y > 0.38` 高空区域绘制，透明度控制在 `0.35~0.55`。
- **性能开销**：每像素约 10 次 2D hash-noise 计算，无 3D raymarch，中端 Android 手机上 GPU 耗时 < 1.2ms。

### (d) 涉及文件
- `shaders/stylized_sky.gdshader`
- `scenes/main.tscn`（确认 `fog_sky_affect = 0.0`）

### (e) 验收
- 仰视与平视两个固定机位截图，对比参考图 01/02：天空占比大、深蓝渐变明显、积云有清晰的暖白顶与灰蓝底、可见高空弧形卷云。

---

## 3. 光照与阴影（暖主光 + 冷阴影 + 移动云影）

### (a) 现状
- 文件：`scenes/main.tscn`（`SunLight`）、`shaders/terrain_stylized.gdshader`
- 参数：`SunLight.light_color = (1.0, 0.95, 0.83)`、`light_energy = 1.25`、`directional_shadow_mode = 1`（2 级级联）、`directional_shadow_max_distance = 140.0`、`shadow_bias = 0.08`、`cloud_shadow_strength = 0.22`。
- 问题：因过曝，冷暖明暗对比几乎消失，云影看不出效果。

### (b) 目标
- 对照参考图 01/02、04、05：
  - 暖色主光 `#FFE2B0`（`vec3(1.0, 0.886, 0.690)`），冷色阴影 `#5C7FA8`（`vec3(0.361, 0.498, 0.659)`）。
  - 建筑、风车、树木、角色投射清晰锐利且柔和的阴影。
  - 地面有明显的、缓缓移动的大块云影。

### (c) 做法
- `SunLight`：`light_color = Color(1.0, 0.886, 0.690)`、`light_energy = 1.1`、`directional_shadow_mode = 1`（2 splits 兼顾手机性能与中远景精度）、`directional_shadow_max_distance = 120.0`、`shadow_blur = 1.2`。
- `WorldEnvironment`：`ambient_light_color = Color(0.361, 0.498, 0.659)`、`ambient_light_energy = 0.36`、`ambient_light_sky_contribution = 0.45`。
- 云影：`terrain_stylized.gdshader` 与 `stylized_grass.gdshader` 共用统一世界坐标噪声采样公式，云影压暗系数设为 `0.62~1.0`（最大压暗 38%），速度与天空云层保持同向。

### (d) 涉及文件
- `scenes/main.tscn`
- `shaders/terrain_stylized.gdshader`
- `shaders/stylized_grass.gdshader`

### (e) 验收
- 观察起点农舍、围栏与远处丘陵的明暗面：受光面暖黄、背光面冷蓝；隔 5 秒截两张图对比可见云影在地面缓缓移动。

---

## 4. 雾与大气透视（Mobile 替代方案）

### (a) 现状
- 文件：`scenes/main.tscn`、`shaders/post_atmosphere.gdshader`
- 参数：`fog_enabled = true`、`fog_density = 0.0018`、`fog_light_color = (0.68, 0.82, 0.96)`、`fog_sky_affect = 0.25`，未配置深度雾起点。
- **Mobile 限制**：**做不到** Forward+ 的 Volumetric Fog（体积雾），因为 Godot 4 Mobile 渲染器不支持该管线。

### (b) 目标
- 近处 **0 ~ 50 米内完全无雾**，中景（50 ~ 220 米）逐渐显现蓝灰色大气透视，远景山脉（220 ~ 600 米）自然融入地平线浅蓝色 `#8FC1E8`。
- 太阳方向可见柔和的斜向假光束。

### (c) 做法（Mobile 替代方案）
- 启用 Godot Depth Fog 模式：`fog_mode = 1`（`FOG_MODE_DEPTH`）：
  - `fog_depth_begin = 55.0`
  - `fog_depth_end = 420.0`
  - `fog_depth_curve = 1.6`
  - `fog_light_color = Color(0.561, 0.757, 0.910)`（精确取自天空地平线色 `#8FC1E8`）
  - `fog_sky_affect = 0.0`
- 假光束：使用低开销 `shaders/post_atmosphere.gdshader`，根据太阳方向投射的屏幕位置动态调整（仅在面向太阳时增强）。

### (d) 涉及文件
- `scenes/main.tscn`
- `shaders/post_atmosphere.gdshader`

### (e) 验收
- 截图对比近景草地（锐利无雾）与远处山城/山脉（带明显蓝灰色空气感，且天空不被雾冲白）。

---

## 5. 地形（丘陵、下切河谷、远景山脉与分块）

### (a) 现状
- 文件：`scripts/world/terrain_chunk.gd`
- 参数：单块 `640m × 640m`，`subdivisions = 96`（约 9,409 顶点），单一 Simplex 噪声 + 两个侧坡 + 城堡山丘，无河谷、无远景山脉环带、无分块 LOD。

### (b) 目标
- 对照参考图 01/02、04、05：
  - 层次丰富的起伏丘陵（麦田缓坡）。
  - 一条清晰下切的蜿蜒河谷（预留水面高度）。
  - 远景一圈低起伏山脉作为地平线遮挡。
- 分块目标：M2 返工期先优化单块 `640m × 640m`（`subdivisions = 128`，约 16,641 顶点）+ 独立低模远景山脉环；M5 再拆分为 `128m × 128m` 多块流式加载与 2 级 LOD。

### (c) 做法
- 在 `terrain_chunk.gd` 的 `sample_height(x, z)` 中：
  - 使用 2 层噪声（大尺度缓坡 + 细节起伏）。
  - 添加一条蜿蜒河谷（如 `river_x = -65.0 + sin(z * 0.018) * 32.0`），平滑下切 `-6.5m`，后续放风格化水面。
  - 在距离原点 `r > 230m` 处平滑抬升远景山脉带。

### (d) 涉及文件
- `scripts/world/terrain_chunk.gd`
- `scenes/main.tscn`（后续可加简易水面节点）

### (e) 验收
- 高空俯视固定机位截图：可见清晰丘陵起伏、一条蜿蜒河谷、城堡山丘和远处环绕山脉。

---

## 6. 麦田与草（细长交叉面片 + 风吹浪涌 + 角色压弯）

### (a) 现状
- 文件：`scripts/world/grass_field.gd`、`shaders/stylized_grass.gdshader`
- 参数：`grass_count = 2400`，半径 `78m`，单片 `QuadMesh(0.52, 0.85)`（矩形方片），无压弯交互。
- 问题：面积大（约 19,000 m²）但只有 2400 片，平均每平方米不到 0.13 株，显得非常稀疏，且矩形方片缺乏草叶尖端。

### (b) 目标
- 对照参考图 01/02、05：
  - **高密度金色麦田感**：近景核心区（半径 `36m`）密度达到 **4~6 簇/m²**，每簇由 3 片交叉的细长三角/梯形草叶组成（视觉丰满度提升约 10 倍以上）。
  - 颜色从草根暗绿 `#6B7A2A` 渐变至草尖金黄 `#F2C45A`，随风成浪起伏，玩家走过时草叶会被向外压弯。
  - 性能预算：可见半径 `42m`，总实例数控制在 **3,500 簇**（移动端友好，低 Draw Call）。

### (c) 做法
- 在 `grass_field.gd` 中用 `ArrayMesh` 程序化构建**交叉三片细长尖头草簇网格**（底宽 `0.18m`，顶部收尖，总面数仅 6 个三角形/簇）。
- 在 `stylized_grass.gdshader` 中加入 `uniform vec3 player_pos;`：顶点距离玩家 `< 1.8m` 时向外侧和下方压弯（平滑衰减）。
- 由 `main_world.gd` 每帧更新 `player_pos` uniform。

### (d) 涉及文件
- `scripts/world/grass_field.gd`
- `shaders/stylized_grass.gdshader`
- `scripts/world/main_world.gd`

### (e) 验收
- 玩家站在麦田中的近景截图：草叶尖细、金黄茂密、不穿帮、不呈浅色方片；移动时周围草叶明显被压弯。

---

## 7. 野花与碎物

### (a) 现状
- 文件：`scripts/world/flower_field.gd`
- 参数：红罂粟 420、白雏菊 380、蓝花 260，使用均匀随机分布的低面 `SphereMesh`，无石块碎物，无噪声成簇分布。

### (b) 目标
- 对照参考图 01/02、04：
  - 红罂粟、白雏菊、蓝色小花**按噪声簇状分布**，集中在小路两侧与缓坡。
  - 补充草坡散落的灰白色风格化碎石（约 120 块），增强地面质感与尺度参照。

### (c) 做法
- 在 `flower_field.gd` 中引入 `FastNoiseLite` 簇状分布过滤（仅当噪声值 > `0.25` 时生成），花朵改为简易十字/多瓣花冠低模，并新增 `Rocks` `MultiMeshInstance3D`。

### (d) 涉及文件
- `scripts/world/flower_field.gd`

### (e) 验收
- 起点小路两侧近景截图：能明显看到成簇的红/白/蓝野花与散落石块。

---

## 8. 道路（泥土小路 + 石板路 + 草缘过渡）

### (a) 现状
- 文件：`shaders/terrain_stylized.gdshader`
- 做法：仅靠着色器里的 `sin(wp.y * 0.032)` 画出一条颜色带，边缘过渡生硬，且没有石板/车辙细节。

### (b) 目标
- 对照参考图 01/02、05：
  - 蜿蜒伸向远处山城的温暖泥土小路（`#B8A482` / `#96805F`），带不规则石板纹理与两侧杂草软过渡。

### (c) 做法
- 在 `terrain_stylized.gdshader` 中叠加 2 层高频噪声扰动道路宽度与边缘（制造自然不规则的泥土边缘），在道路中心点缀石板缝隙肌理，并与草地色做柔和混合。

### (d) 涉及文件
- `shaders/terrain_stylized.gdshader`

### (e) 验收
- 沿小路向山城望去的固定机位截图：道路边界自然、有石板与泥土质感、延伸感强。

---

## 9. 建筑与地标（3 大可远望地标 + 农舍 + 围栏）

### (a) 现状
- 文件：`scripts/world/landmark_builder.gd`
- 做法：纯基础几何体拼装（圆柱/方盒/棱柱）的城堡、3 座农舍、3 座风车、1 座拱桥与木围栏。因之前过曝被淹没在白雾中；且缺少参考图 04 的**巨型石像头颅峭壁**。

### (b) 目标
- 对照参考图 01/02、04、05，先落地 3 个鲜明可远望地标：
  1. **钟楼山城**（参考图 01/02、05）：多层白墙 `#E8E4DA`、红瓦顶 `#B8533A`、高耸哥特钟楼尖塔 + 周围城墙。
  2. **风车群**（参考图 05）：至少 5 座错落分布的木塔风车，扇叶带帆布横格细节并缓慢旋转。
  3. **巨型石像头颅峭壁**（参考图 04）：位于左侧远山，由层叠岩石拼装的巨人面庞轮廓 + 顶部绿色植被带 + 前方一排肋骨状白色巨石。
- 近景配套：白墙红瓦半木结构农舍、连续木栅栏。
- **资源策略**：M2 返工期采用精细化的**程序化低模拼装**（零外部依赖、APK 体积可控）；后续如需引入免费可商用 3D 模型（如 Kenney Fantasy Town Kit，CC0 授权；Poly Pizza / Sketchfab CC0 哥特塔楼），将在导入时注明来源与授权。

### (c) 做法
- 扩展 `landmark_builder.gd`，增加 `_build_colossus_cliff()`（巨像头颅与肋骨白石阵列），强化城堡多层塔楼与风车帆布扇叶，修正材质以配合新光照。

### (d) 涉及文件
- `scripts/world/landmark_builder.gd`

### (e) 验收
- 从起点分别朝前方（山城与风车）与左前方（巨像头颅峭壁）截图，均可清晰辨认地标轮廓与红白建筑配色。

---

## 10. 角色（低多边形人物 + 披风摆动 + 动画）

### (a) 现状
- 文件：`scenes/player/player.tscn`、`scripts/player/player_controller.gd`
- 做法：胶囊体 + 球头 + 矩形盒披风 + 矩形盒长剑，仅披风有简单正弦摇摆，无四肢、无行走/奔跑/跳跃动画。

### (b) 目标
- 替换为清晰可读的**低多边形人形角色**（头部、发型、躯干、披风、双臂、双腿、长剑），带待机呼吸、行走/奔跑摆臂迈腿、跳跃收腿、翻滚前倾的程序化动画。
- **动画来源**：M2 返工期采用轻量的**代码驱动骨架/节点关节程序化动画**（无需外部 `.glb` 绑定文件即可立刻生效）；后续 M3/M4 阶段可替换为 Mixamo（免费商用）或 KayKit（CC0 授权）的 `.glb` 角色与骨骼动画。

### (c) 做法
- 更新 `scenes/player/player.tscn`，拆出 `LeftArm`、`RightArm`、`LeftLeg`、`RightLeg`、`Hair`、`Cape` 节点；在 `player_controller.gd` 的 `_animate_character(delta)` 中根据速度与状态驱动关节旋转与披风摆动。

### (d) 涉及文件
- `scenes/player/player.tscn`
- `scripts/player/player_controller.gd`

### (e) 验收
- 待机、奔跑、跳跃三张截图对比：人物比例正常、有披风与剑、四肢动作明显。

---

## 11. 后处理（Mobile 兼容）

### (a) 现状
- 文件：`scenes/main.tscn`、`shaders/post_atmosphere.gdshader`
- 参数：`glow_intensity = 0.42`、`glow_bloom = 0.12`、`glow_hdr_threshold = 0.95`、`adjustment_contrast = 1.06`、`adjustment_saturation = 1.12`、`vignette_strength = 0.18`、`sun_beam_strength = 0.14`。

### (b) 目标
- **青橙对比色彩分级**、克制的 **Bloom**（只对太阳等极亮处生效）、轻微**暗角**。
- **轻微景深（DOF）**：Godot 4 Mobile 渲染器支持 CameraAttributesPractical 的近/远景深模糊，但中端手机开销较高，默认**高/极致档位开启极轻远景模糊（`dof_blur_far_distance = 160.0`、`dof_blur_amount = 0.04`）**，中/低档位关闭。

### (c) 做法
- `WorldEnvironment` 精确参数：
  - `tonemap_mode = 3` (ACES), `tonemap_exposure = 0.88`, `tonemap_white = 1.6`
  - `glow_enabled = true`, `glow_intensity = 0.18`, `glow_bloom = 0.04`, `glow_hdr_threshold = 1.45`
  - `adjustment_enabled = true`, `adjustment_brightness = 1.0`, `adjustment_contrast = 1.08`, `adjustment_saturation = 1.14`
- `post_atmosphere.gdshader`：`vignette_strength = 0.16`、`sun_beam_strength = 0.06`。

### (d) 涉及文件
- `scenes/main.tscn`
- `shaders/post_atmosphere.gdshader`

### (e) 验收
- 画面通透、色彩饱满但不过曝、边缘轻微收暗聚焦视线。

---

## 12. 生命感（飞鸟、蝴蝶、落叶、牛羊）

### (a) 现状
- 文件：`scripts/world/ambient_life.gd`
- 已有：18 只盘旋白鸟、64 颗飘落金叶/花瓣粒子。
- 缺失：蝴蝶、草坡吃草的牛羊。

### (b) 目标与性能预算
- **白色飞鸟群**：24 只（简单双翼网格，CPU 更新位置 < 0.1ms）。
- **飘落金叶/花瓣**：64 颗 `GPUParticles3D`（GPU < 0.2ms）。
- **彩蝶**：12 只在起点野花丛周围飞舞（低面片，CPU < 0.05ms）。
- **牛羊**：8 只低模白羊/奶牛在起点草坡缓慢游走/低头吃草（参考图 01/02）。

### (c) 做法
- 扩展 `scripts/world/ambient_life.gd`，增加 `_spawn_butterflies()` 与 `_spawn_livestock(terrain)`。

### (d) 涉及文件
- `scripts/world/ambient_life.gd`
- `scenes/main.tscn`（传入 `terrain_path`）

### (e) 验收
- 起点草坡远眺截图可见白鸟、飘落花瓣与远处吃草的牛羊剪影。

---

## 13. 美术资源与包体说明

### (a) 现状
- 当前 APK 约 50MB 左右，几乎全部是 Godot 4.3 Mobile 导出模板的引擎运行时（`libgodot_android.so` 约 40~45MB），项目本身几乎全是程序化着色器与脚本（< 200KB），**零外部贴图与模型**。

### (b) 目标与计划引入的免费可商用资源
1. **Kenney Nature Kit / Fantasy Town Kit**（CC0 公共领域）：用于农舍、风车、石墙、树木、岩石的高质量低模参考/替换。
2. **KayKit Adventurers**（CC0）：低多边形角色与武器模型（M3/M4 阶段引入）。
3. **程序化手绘贴图 / 纹理压缩**：导入贴图统一使用 `ETC2 / ASTC` 压缩，目标资源总包体在 M5 时扩充至约 80~150MB（以画面质感优先，而非刻意压缩体积）。

### (c) 做法
- 在 `assets/` 下按 `models/`、`textures/`、`audio/` 建目录并维护 `assets/CREDITS.md` 记录所有外部资源的来源 URL 与授权协议（CC0 / MIT）。

### (d) 涉及文件
- `assets/CREDITS.md`（新增）
- `docs/M2_REVISION_PLAN.md`

### (e) 验收
- 每次引入新资源均记录在 `assets/CREDITS.md`，确保无版权风险。

---

## 14. 性能与画质档位预算

### (a) 目标机型与帧率预算
- **目标**：中端 Android 手机（如骁龙 7 Gen 1 / 天玑 8100 级别）**30fps 稳定**，高端机型 **60fps**。
- **单帧 33.3ms（30fps）预算分配**：
  - 天空与大气：~1.5ms
  - 地形与云影：~4.0ms
  - 草地与野花 `MultiMesh`：~6.5ms
  - 建筑地标与阴影：~5.5ms
  - 角色、牛羊、粒子：~2.5ms
  - 后处理与 HUD：~2.5ms
  - 脚本/物理与余量：~10.8ms

### (b) 画质档位开关表
| 项目 | 低 (Low) | 中 (Medium，默认) | 高 (High) | 极致 (Ultra) |
| --- | --- | --- | --- | --- |
| 3D 分辨率缩放 | 0.70 | 0.85 | 1.00 | 1.00 |
| 目标帧率 | 30 | 60（省电 30） | 60 | 60 |
| 阴影距离 | 60m | 120m | 160m | 200m |
| 草地实例数 | 1,200 | 3,500 | 5,000 | 7,000 |
| 远景景深 (DOF) | 关 | 关 | 开（轻） | 开（轻） |
| 假光束与暗角 | 仅暗角 | 全开 | 全开 | 全开 |

### (c) 做法
- 后续在 `SettingsManager` 中将上述参数与档位联动，并在设置面板暴露切换选项。

### (d) 涉及文件
- `scripts/autoload/settings_manager.gd`

### (e) 验收
- 在手机端开启性能监测确认中端机平均帧率 ≥ 30fps，无明显掉帧或闪退。

---

## 后续执行顺序
确认本方案后，将严格按 **第 1 → 14 项** 的顺序逐项修改代码，每完成一项单独 commit，并在 `README.md` 更新进度表。
