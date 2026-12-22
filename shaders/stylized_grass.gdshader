shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;

// 金色麦田草叶着色器：根部深绿、叶尖暖金；风浪按世界坐标传播；角色走过压弯。

uniform vec3 root_color : source_color = vec3(0.22, 0.38, 0.12);
uniform vec3 mid_color : source_color = vec3(0.55, 0.62, 0.20);
uniform vec3 tip_color : source_color = vec3(0.95, 0.78, 0.36);
uniform vec3 shadow_tint : source_color = vec3(0.36, 0.50, 0.66);
uniform vec2 wind_dir = vec2(0.8, 0.45);
uniform float wind_speed : hint_range(0.2, 4.0) = 1.5;
uniform float wind_strength : hint_range(0.0, 0.8) = 0.32;
uniform vec3 player_pos = vec3(0.0, -100.0, 0.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.0;

varying float v_height;

void vertex() {
	v_height = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 dir = normalize(wind_dir);
	// 多频风浪：大块麦浪 + 细碎抖动
	float wave = sin(TIME * wind_speed + dot(world_pos.xz, dir) * 0.16);
	float wave2 = sin(TIME * wind_speed * 2.1 + dot(world_pos.xz, vec2(-dir.y, dir.x)) * 0.35);
	float gust = sin(TIME * wind_speed * 0.4 + world_pos.x * 0.05 - world_pos.z * 0.04) * 0.5 + 0.5;
	float sway = (wave * 0.55 + wave2 * 0.18 + gust * 0.45) * wind_strength * (0.15 + v_height * v_height);
	VERTEX.x += dir.x * sway;
	VERTEX.z += dir.y * sway;
	// 风向的弯曲让草叶有弧度
	VERTEX.x += dir.x * v_height * v_height * 0.08;
	VERTEX.z += dir.y * v_height * v_height * 0.08;

	vec2 to_grass = world_pos.xz - player_pos.xz;
	float pdist = length(to_grass);
	if (pdist < 2.0 && pdist > 0.001) {
		float push = (1.0 - pdist / 2.0) * 0.95 * v_height;
		vec2 push_dir = to_grass / pdist;
		VERTEX.x += push_dir.x * push;
		VERTEX.z += push_dir.y * push;
		VERTEX.y -= push * 0.4;
	}
}

void fragment() {
	vec3 col = mix(root_color, mid_color, smoothstep(0.0, 0.45, v_height));
	col = mix(col, tip_color, smoothstep(0.45, 1.0, v_height));
	ALBEDO = col;
	ROUGHNESS = mix(0.86, 0.35, wetness);
	SPECULAR = mix(0.06, 0.35, wetness);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.15, 0.35, ndl);
	vec3 direct = LIGHT_COLOR * ATTENUATION * lit * 0.85;
	vec3 ambient_shadow = shadow_tint * (1.0 - lit) * 0.28;
	DIFFUSE_LIGHT += (direct + ambient_shadow) * ALBEDO;
}
