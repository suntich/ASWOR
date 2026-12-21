# M2 风格化渲染与美术规范

## 1. 着色器清单
- `shaders/stylized_sky.gdshader`：新海诚/宫崎骏风格天空（饱和深蓝→浅蓝渐变、体积积云、高空环形卷云、太阳光晕）。
- `shaders/terrain_stylized.gdshader`：两阶柔和卡通光影，金色麦田 + 绿色丘陵 + 蜿蜒石板小路 + 缓慢移动的云影。
- `shaders/stylized_grass.gdshader`：基于 `MultiMeshInstance3D` 的金色草浪顶点风场着色器，草尖暖黄、草根冷蓝阴影。
- `shaders/post_atmosphere.gdshader`：轻量级屏幕空间后处理叠加（柔和斜向丁达尔光束 + 轻微暗角），兼容 Godot Mobile 渲染器。

## 2. 场景组成
- `scripts/world/grass_field.gd`：2400 株金色草叶 GPU 实例化，自动避开石板小路。
- `scripts/world/flower_field.gd`：红色罂粟、白色雏菊、蓝色矢车菊 3 层野花实例化。
- `scripts/world/ambient_life.gd`：盘旋振翅的白色飞鸟群与飘落的金色叶片/花瓣粒子。
- `scripts/world/landmark_builder.gd`：起始区域农舍（半木梁、烟囱、暖黄窗户、木门）、旋转风车、高架拱桥、木质围栏与风格化树木。
