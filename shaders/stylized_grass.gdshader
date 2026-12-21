shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;

// 风格化金色麦田与草地着色器（MultiMesh GPU 实例化）
// 支持风场波浪起伏、草尖暖黄高亮与草根冷蓝阴影

uniform vec3 base_color : source_color = vec3(0.420, 0.478, 0.165);   // #6B7A2A
uniform vec3 tip_color : source_color = vec3(0.949, 0.769, 0.353);    // #F2C45A
uniform vec3 shadow_tint : source_color = vec3(0.361, 0.498, 0.659);  // #5C7FA8
uniform vec2 wind_dir = vec2(0.8, 0.4);
uniform float wind_speed : hint_range(0.2, 4.0) = 1.6;
uniform float wind_strength : hint_range(0.0, 0.8) = 0.28;
uniform vec3 player_pos = vec3(0.0, -100.0, 0.0);

varying float v_height;

void vertex() {
	// UV.y 为 0（草尖）到 1（草根），转为 0（根）-> 1（尖）
	v_height = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 dir = normalize(wind_dir);
	float wave = sin(TIME * wind_speed + dot(world_pos.xz, dir) * 0.18);
	float gust = sin(TIME * (wind_speed * 0.45) + world_pos.x * 0.06 - world_pos.z * 0.05) * 0.5 + 0.5;
	float sway = (wave * 0.65 + gust * 0.55) * wind_strength * (v_height * v_height);
	VERTEX.x += dir.x * sway;
	VERTEX.z += dir.y * sway;

	// 角色走过时将草叶向外压弯
	vec2 to_grass = world_pos.xz - player_pos.xz;
	float pdist = length(to_grass);
	if (pdist < 1.9 && pdist > 0.001) {
		float push = (1.0 - pdist / 1.9) * 0.85 * v_height;
		vec2 push_dir = to_grass / pdist;
		VERTEX.x += push_dir.x * push;
		VERTEX.z += push_dir.y * push;
		VERTEX.y -= push * 0.38;
	}
}

void fragment() {
	vec3 col = mix(base_color, tip_color, smoothstep(0.15, 0.95, v_height));
	ALBEDO = col;
	ROUGHNESS = 0.86;
	SPECULAR = 0.06;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.20, 0.32, ndl);
	vec3 direct = LIGHT_COLOR * ATTENUATION * lit * 0.70;
	vec3 ambient_shadow = shadow_tint * (1.0 - lit) * 0.30;
	DIFFUSE_LIGHT += (direct + ambient_shadow) * ALBEDO;
}
