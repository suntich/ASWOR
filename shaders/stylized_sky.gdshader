shader_type sky;

// 新海诚 + 宫崎骏风格天空着色器
// 深蓝到浅蓝渐变 + 体积感积云 + 漩涡/环形卷云 + 太阳光晕

uniform vec3 zenith_color : source_color = vec3(0.122, 0.306, 0.604);   // #1F4E9A
uniform vec3 mid_sky_color : source_color = vec3(0.24, 0.52, 0.84);
uniform vec3 horizon_color : source_color = vec3(0.561, 0.757, 0.910);  // #8FC1E8
uniform vec3 ground_color : source_color = vec3(0.42, 0.52, 0.36);

uniform vec3 sun_color : source_color = vec3(1.0, 0.886, 0.690);        // #FFE2B0
uniform float sun_size : hint_range(0.005, 0.1) = 0.032;
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.973, 0.902);  // #FFF8E6
uniform vec3 cloud_shadow_color : source_color = vec3(0.431, 0.529, 0.659); // #6E87A8
uniform float cloud_speed : hint_range(0.0, 0.05) = 0.008;
uniform float cloud_coverage : hint_range(0.2, 0.8) = 0.46;
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 night_zenith : source_color = vec3(0.02, 0.04, 0.14);
uniform vec3 night_horizon : source_color = vec3(0.06, 0.1, 0.22);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = rot * p * 2.05;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;

	// 天空基础渐变
	vec3 col;
	if (y >= 0.0) {
		float h_factor = pow(1.0 - clamp(y, 0.0, 1.0), 2.2);
		float m_factor = smoothstep(0.0, 0.55, y);
		col = mix(mid_sky_color, zenith_color, m_factor);
		col = mix(col, horizon_color, h_factor * 0.85);
	} else {
		col = mix(horizon_color, ground_color, clamp(-y * 4.0, 0.0, 1.0));
	}

	// 太阳圆盘与柔和光晕（丁达尔氛围）
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	float sun_disc = smoothstep(1.0 - sun_size * 0.12, 1.0 - sun_size * 0.05, sun_dot);
	float sun_halo = pow(sun_dot, 16.0) * 0.45 + pow(sun_dot, 4.0) * 0.18;
	col += sun_color * (sun_disc * 1.4 + sun_halo);

	// 云层渲染
	if (y > 0.02) {
		float t = TIME * cloud_speed;
		vec2 uv = dir.xz / (y + 0.16);

		// 1. 远方高耸的积云（翻涌笔触感）
		float n_main = fbm(uv * 0.55 + vec2(t, t * 0.3));
		float n_detail = fbm(uv * 1.8 - vec2(t * 0.7, 0.0));
		float cloud_density = smoothstep(cloud_coverage, cloud_coverage + 0.24, n_main * 0.75 + n_detail * 0.35);
		// 云层在地平线附近自然淡出
		float horizon_fade = smoothstep(0.02, 0.18, y);
		cloud_density *= horizon_fade;

		// 简易体积受光（向太阳方向采样制造亮面与冷蓝阴影）
		vec2 sun_offset = sun_dir.xz * 0.18;
		float n_lit = fbm((uv + sun_offset) * 0.55 + vec2(t, t * 0.3));
		float light_val = clamp((n_main - n_lit) * 3.0 + 0.58 + sun_dot * 0.25, 0.0, 1.0);
		vec3 cloud_col = mix(cloud_shadow_color, cloud_lit_color, smoothstep(0.25, 0.82, light_val));
		// 逆光边缘银边
		cloud_col += sun_color * pow(sun_dot, 6.0) * 0.32;

		col = mix(col, cloud_col, cloud_density * 0.92);

		// 2. 高空环形/漩涡状卷云（呼应参考图）
		float r = length(uv * 0.22);
		float angle = atan(uv.y, uv.x) + r * 3.2 - t * 0.8;
		vec2 swirl_uv = vec2(cos(angle), sin(angle)) * r * 4.5;
		float swirl_mask = smoothstep(0.45, 0.85, y) * smoothstep(0.55, 0.78, fbm(swirl_uv + vec2(t * 0.2, 0.0)));
		float ring_band = smoothstep(0.18, 0.35, r) * (1.0 - smoothstep(0.45, 0.75, r));
		col = mix(col, mix(col, cloud_lit_color, 0.65), swirl_mask * ring_band * 0.45);
	}

	// 夜晚星空与银河
	if (night_amount > 0.01 && y > 0.0) {
		float star_scale = 220.0;
		vec2 star_uv = dir.xz / (y + 0.35) * star_scale;
		vec2 cell = floor(star_uv);
		vec2 f = fract(star_uv) - 0.5;
		float rnd = hash(cell);
		float star = step(0.9965, rnd) * smoothstep(0.42, 0.0, length(f + (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.5));
		float twinkle = 0.65 + 0.35 * sin(TIME * (2.0 + rnd * 4.0) + rnd * 40.0);
		// 银河：一条斜向的星云带
		float band = exp(-pow((dot(dir, normalize(vec3(0.55, 0.35, 0.75))) ) * 3.4, 2.0));
		float galaxy = band * (fbm(dir.xz * 6.0 + TIME * 0.002) * 0.8 + 0.2);
		col += vec3(0.85, 0.9, 1.0) * star * twinkle * 1.4 * night_amount * smoothstep(0.02, 0.25, y);
		col += vec3(0.32, 0.4, 0.72) * galaxy * 0.45 * night_amount;
		col += vec3(0.55, 0.42, 0.7) * galaxy * band * 0.18 * night_amount;
	}

	COLOR = col;
}
