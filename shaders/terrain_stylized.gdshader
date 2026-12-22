shader_type spatial;
render_mode cull_back, diffuse_toon, specular_toon;

// 地形着色器 v2：多尺度噪声混合出麦田金/草坡绿，石板路带边缘与石块纹理，雨天湿润反光。
uniform vec3 grass_green : source_color = vec3(0.30, 0.50, 0.18);
uniform vec3 grass_light : source_color = vec3(0.52, 0.68, 0.26);
uniform vec3 wheat_gold : source_color = vec3(0.86, 0.68, 0.28);
uniform vec3 wheat_deep : source_color = vec3(0.68, 0.48, 0.16);
uniform vec3 path_stone : source_color = vec3(0.80, 0.74, 0.62);
uniform vec3 path_edge : source_color = vec3(0.50, 0.44, 0.32);
uniform vec3 poppy_red : source_color = vec3(0.88, 0.26, 0.22);
uniform vec3 shadow_tint : source_color = vec3(0.30, 0.42, 0.64);
uniform float cloud_shadow_strength : hint_range(0.0, 0.6) = 0.30;
uniform float cloud_shadow_speed : hint_range(0.0, 0.1) = 0.018;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm2(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise2(p); p *= 2.03; a *= 0.5; }
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float macro = fbm2(wp * 0.012);
	float detail = fbm2(wp * 0.18);
	float fine = noise2(wp * 1.7);

	// 金色麦田与绿色草坡
	float wheat_mask = smoothstep(0.34, 0.68, macro + (detail - 0.5) * 0.35);
	float start_zone = 1.0 - smoothstep(90.0, 280.0, length(wp - vec2(0.0, -20.0)));
	wheat_mask = clamp(mix(wheat_mask, 0.92, start_zone * 0.85), 0.0, 1.0);
	vec3 green_col = mix(grass_green, grass_light, smoothstep(0.25, 0.75, detail));
	vec3 gold_col = mix(wheat_deep, wheat_gold, smoothstep(0.3, 0.75, fine * 0.5 + detail * 0.5));
	vec3 base_col = mix(green_col, gold_col, wheat_mask);

	// 野花丘陵：成片红花与白花点缀
	float flower_zone = 1.0 - smoothstep(120.0, 270.0, length(wp - vec2(-320.0, -220.0)));
	float flower_n = noise2(wp * 0.55 + vec2(13.0, 7.0));
	base_col = mix(base_col, poppy_red, smoothstep(0.68, 0.82, flower_n) * (0.15 + flower_zone * 0.7));
	base_col = mix(base_col, vec3(0.97, 0.96, 0.9), smoothstep(0.74, 0.86, noise2(wp * 0.6 + vec2(37.0, 11.0))) * 0.35 * flower_zone);

	// 巨像山谷：岩石
	float valley_zone = 1.0 - smoothstep(140.0, 310.0, length(wp - vec2(360.0, -320.0)));
	float rock_n = fbm2(wp * 0.06);
	base_col = mix(base_col, mix(vec3(0.64, 0.62, 0.58), vec3(0.46, 0.46, 0.44), rock_n), smoothstep(0.3, 0.72, valley_zone + (rock_n - 0.5) * 0.7) * 0.72);

	// 云海高地
	float cloud_zone = 1.0 - smoothstep(150.0, 310.0, length(wp - vec2(-520.0, -620.0)));
	base_col = mix(base_col, mix(vec3(0.74, 0.84, 0.82), vec3(0.58, 0.72, 0.74), detail), smoothstep(0.3, 0.85, cloud_zone) * 0.6);

	// 古城废墟
	float ruins_zone = 1.0 - smoothstep(120.0, 270.0, length(wp - vec2(-380.0, 380.0)));
	base_col = mix(base_col, mix(vec3(0.44, 0.44, 0.42), vec3(0.30, 0.34, 0.30), rock_n), smoothstep(0.3, 0.8, ruins_zone) * 0.65);

	// 滨海港湾：沙滩与浅水
	float harbor_zone = 1.0 - smoothstep(140.0, 330.0, length(wp - vec2(640.0, 420.0)));
	float beach = smoothstep(0.15, 0.55, harbor_zone) * (1.0 - smoothstep(0.55, 0.9, harbor_zone));
	base_col = mix(base_col, vec3(0.88, 0.80, 0.60), beach * 0.88);
	float water = smoothstep(0.72, 0.95, harbor_zone);
	base_col = mix(base_col, vec3(0.16, 0.46, 0.58), water * 0.88);

	// 蜿蜒石板路
	float path_center_x = sin(wp.y * 0.011) * 16.0 + sin(wp.y * 0.023) * 7.0;
	float dist_to_path = abs(wp.x - path_center_x);
	float path_range = smoothstep(-900.0, -800.0, wp.y) * (1.0 - smoothstep(80.0, 140.0, wp.y));
	float path_mask = (1.0 - smoothstep(1.7, 3.4, dist_to_path)) * path_range;
	float edge_mask = (1.0 - smoothstep(3.2, 4.6, dist_to_path)) * path_range;
	base_col = mix(base_col, path_edge, edge_mask * 0.5);
	float stone_pattern = smoothstep(0.25, 0.75, fbm2(wp * 1.4));
	vec3 road_col = mix(path_edge, path_stone, stone_pattern);
	base_col = mix(base_col, road_col, path_mask);

	// 河流
	float river_x = sin(wp.y * 0.008) * 90.0 + 180.0 + (wp.y - 300.0) * 0.45;
	float river_dist = abs(wp.x - river_x);
	float river_range = smoothstep(-520.0, -480.0, wp.y) * (1.0 - smoothstep(620.0, 680.0, wp.y));
	float river_mask = (1.0 - smoothstep(3.0, 14.0, river_dist)) * river_range;
	base_col = mix(base_col, vec3(0.20, 0.52, 0.66), river_mask * 0.85);

	// 移动云影
	vec2 cloud_uv = wp * 0.012 + vec2(TIME * cloud_shadow_speed, TIME * cloud_shadow_speed * 0.45);
	float cloud_mask = smoothstep(0.42, 0.76, fbm2(cloud_uv) * 0.75 + noise2(cloud_uv * 2.1) * 0.25);
	base_col *= mix(1.0, 0.68, cloud_mask * cloud_shadow_strength * 2.2);

	ALBEDO = base_col;
	ROUGHNESS = mix(0.9, 0.18, max(path_mask * 0.6, wetness * 0.7));
	SPECULAR = mix(0.06, 0.5, wetness);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.12, 0.28, ndl);
	vec3 direct = LIGHT_COLOR * ATTENUATION * lit * 0.78;
	vec3 ambient_shadow = shadow_tint * (1.0 - lit) * 0.34;
	DIFFUSE_LIGHT += (direct + ambient_shadow) * ALBEDO;
}
