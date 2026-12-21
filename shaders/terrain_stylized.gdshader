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
	float macro = noise2(wp * 0.035);
	float detail = noise2(wp * 0.22);

	// 金色麦田与绿色草坡混合
	float wheat_mask = smoothstep(0.35, 0.72, macro + (detail - 0.5) * 0.25);
	// 靠近起点附近（z 在 -80..60）以温暖金色麦田为主
	float start_zone = 1.0 - smoothstep(45.0, 140.0, length(wp - vec2(0.0, -10.0)));
	wheat_mask = clamp(mix(wheat_mask, 0.85, start_zone * 0.65), 0.0, 1.0);
	vec3 base_col = mix(grass_green, wheat_gold, wheat_mask);

	// 轻微的野花红色点缀
	float flower_n = hash21(floor(wp * 1.4));
	float flower_mask = smoothstep(0.965, 0.995, flower_n) * (1.0 - start_zone * 0.2);
	base_col = mix(base_col, poppy_red, flower_mask * 0.65);

	// 蜿蜒石板小路：沿 z 轴向远处山城延伸
	float path_center_x = sin(wp.y * 0.032) * 14.0 + sin(wp.y * 0.014) * 8.0;
	float dist_to_path = abs(wp.x - path_center_x);
	float path_range = smoothstep(-220.0, -180.0, wp.y) * (1.0 - smoothstep(40.0, 80.0, wp.y));
	float path_mask = (1.0 - smoothstep(1.8, 3.3, dist_to_path)) * path_range;
	float stone_pattern = smoothstep(0.2, 0.8, noise2(wp * 1.6));
	vec3 road_col = mix(path_edge, path_stone, stone_pattern);
	base_col = mix(base_col, road_col, path_mask);

	// 缓慢移动的云影（让大地有风吹云动的明暗层次）
	vec2 cloud_uv = wp * 0.014 + vec2(TIME * cloud_shadow_speed, TIME * cloud_shadow_speed * 0.45);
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
