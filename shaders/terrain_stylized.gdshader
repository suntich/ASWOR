shader_type spatial;
render_mode cull_back, diffuse_toon, specular_toon;

// 风格化地形着色器：金色麦田 + 绿色丘陵 + 蜿蜒石板小路 + 野花斑点
// 阴影偏冷蓝，受光面偏暖黄

uniform vec3 grass_green : source_color = vec3(0.43, 0.61, 0.24);
uniform vec3 wheat_gold : source_color = vec3(0.84, 0.67, 0.26);
uniform vec3 path_stone : source_color = vec3(0.76, 0.71, 0.60);
uniform vec3 path_edge : source_color = vec3(0.56, 0.50, 0.38);
uniform vec3 poppy_red : source_color = vec3(0.86, 0.28, 0.24);
uniform vec3 shadow_tint : source_color = vec3(0.32, 0.42, 0.62);
uniform float cloud_shadow_strength : hint_range(0.0, 0.5) = 0.22;
uniform float cloud_shadow_speed : hint_range(0.0, 0.1) = 0.018;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float macro = noise2(wp * 0.012);
	float detail = noise2(wp * 0.22);

	// 基础：绿色草地 + 金色麦田混合
	float wheat_mask = smoothstep(0.38, 0.7, macro + (detail - 0.5) * 0.25);
	// 起始区域（0,-20 附近）以金色麦田为主
	float start_zone = 1.0 - smoothstep(90.0, 260.0, length(wp - vec2(0.0, -20.0)));
	wheat_mask = clamp(mix(wheat_mask, 0.9, start_zone * 0.8), 0.0, 1.0);
	vec3 base_col = mix(grass_green, wheat_gold, wheat_mask);

	// 群系色调
	// 野花丘陵：红花点缀更多
	float flower_zone = 1.0 - smoothstep(120.0, 260.0, length(wp - vec2(-320.0, -220.0)));
	float flower_n = hash21(floor(wp * 1.2));
	float flower_mask = smoothstep(0.94, 0.995, flower_n) * (0.25 + flower_zone * 0.7);
	base_col = mix(base_col, poppy_red, flower_mask * 0.75);
	float daisy_mask = smoothstep(0.93, 0.99, hash21(floor(wp * 1.1 + vec2(37.0, 11.0))));
	base_col = mix(base_col, vec3(0.97, 0.96, 0.9), daisy_mask * 0.45 * flower_zone);

	// 巨像山谷：偏灰白岩石
	float valley_zone = 1.0 - smoothstep(140.0, 300.0, length(wp - vec2(360.0, -320.0)));
	float rock_n = noise2(wp * 0.07);
	base_col = mix(base_col, mix(vec3(0.62, 0.61, 0.58), vec3(0.48, 0.48, 0.46), rock_n), smoothstep(0.35, 0.75, valley_zone + (rock_n - 0.5) * 0.6) * 0.65);

	// 云海高地：偏冷青白
	float cloud_zone = 1.0 - smoothstep(150.0, 300.0, length(wp - vec2(-520.0, -620.0)));
	base_col = mix(base_col, vec3(0.72, 0.82, 0.84), smoothstep(0.3, 0.85, cloud_zone) * 0.55);

	// 古城废墟：偏灰暗
	float ruins_zone = 1.0 - smoothstep(120.0, 260.0, length(wp - vec2(-380.0, 380.0)));
	base_col = mix(base_col, mix(vec3(0.42, 0.42, 0.4), vec3(0.3, 0.34, 0.3), rock_n), smoothstep(0.3, 0.8, ruins_zone) * 0.6);

	// 滨海港湾：沙滩与浅水
	float harbor_zone = 1.0 - smoothstep(140.0, 320.0, length(wp - vec2(640.0, 420.0)));
	float beach = smoothstep(0.15, 0.55, harbor_zone) * (1.0 - smoothstep(0.55, 0.9, harbor_zone));
	base_col = mix(base_col, vec3(0.86, 0.78, 0.58), beach * 0.85);
	float water = smoothstep(0.72, 0.95, harbor_zone);
	base_col = mix(base_col, vec3(0.16, 0.46, 0.58), water * 0.85);

	// 蜿蜒石板小路：贯穿起始区域向山城延伸
	float path_center_x = sin(wp.y * 0.011) * 16.0 + sin(wp.y * 0.023) * 7.0;
	float dist_to_path = abs(wp.x - path_center_x);
	float path_range = smoothstep(-900.0, -800.0, wp.y) * (1.0 - smoothstep(80.0, 140.0, wp.y));
	float path_mask = (1.0 - smoothstep(1.8, 3.6, dist_to_path)) * path_range;
	float stone_pattern = smoothstep(0.2, 0.8, noise2(wp * 1.6));
	vec3 road_col = mix(path_edge, path_stone, stone_pattern);
	base_col = mix(base_col, road_col, path_mask);

	// 河流：沿世界河道下切区域显示浅水
	float river_x = sin(wp.y * 0.008) * 90.0 + 180.0 + (wp.y - 300.0) * 0.45;
	float river_dist = abs(wp.x - river_x);
	float river_range = smoothstep(-520.0, -480.0, wp.y) * (1.0 - smoothstep(620.0, 680.0, wp.y));
	float river_mask = (1.0 - smoothstep(3.0, 14.0, river_dist)) * river_range;
	base_col = mix(base_col, vec3(0.2, 0.52, 0.66), river_mask * 0.85);

	// 缓慢移动的云影
	vec2 cloud_uv = wp * 0.012 + vec2(TIME * cloud_shadow_speed, TIME * cloud_shadow_speed * 0.45);
	float cloud_mask = smoothstep(0.46, 0.78, noise2(cloud_uv) * 0.7 + noise2(cloud_uv * 2.1) * 0.3);
	base_col = mix(base_col, base_col * mix(vec3(1.0), vec3(0.68, 0.78, 0.94), cloud_shadow_strength * 2.2), cloud_mask);

	ALBEDO = base_col;
	ROUGHNESS = mix(0.88, 0.72, path_mask);
	SPECULAR = 0.08;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// 柔和两阶卡通光影，严格控制亮度防止 Mobile 渲染器过曝
	float lit = smoothstep(-0.10, 0.25, ndl);
	vec3 direct = LIGHT_COLOR * ATTENUATION * lit * 0.72;
	vec3 ambient_shadow = shadow_tint * (1.0 - lit) * 0.32;
	DIFFUSE_LIGHT += (direct + ambient_shadow) * ALBEDO;
}
