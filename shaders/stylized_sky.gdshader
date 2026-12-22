shader_type sky;

// ASWOR 天空着色器 v2：新海诚式饱和蓝天 + 巨大积云 + 高空卷云 + 太阳光晕 + 夜晚星空
uniform vec3 zenith_color : source_color = vec3(0.075, 0.22, 0.56);
uniform vec3 mid_sky_color : source_color = vec3(0.16, 0.42, 0.80);
uniform vec3 horizon_color : source_color = vec3(0.62, 0.82, 0.95);
uniform vec3 ground_color : source_color = vec3(0.32, 0.45, 0.38);
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.74);
uniform float sun_size : hint_range(0.005, 0.1) = 0.032;
uniform vec3 cloud_lit_color : source_color = vec3(1.0, 0.985, 0.94);
uniform vec3 cloud_mid_color : source_color = vec3(0.78, 0.86, 0.95);
uniform vec3 cloud_shadow_color : source_color = vec3(0.42, 0.54, 0.72);
uniform float cloud_speed : hint_range(0.0, 0.05) = 0.006;
uniform float cloud_coverage : hint_range(0.2, 0.85) = 0.44;
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = rot * p * 2.03;
		a *= 0.5;
	}
	return v;
}

// 积云密度：给一个"云团"偏移，生成底部平、顶部蓬松的云塔
float cloud_shape(vec2 p, vec2 center, float radius) {
	vec2 d = p - center;
	float d2 = dot(d, d) / (radius * radius);
	float base = exp(-d2 * 1.4);
	// 顶部凸起与底部裁剪，形成积云轮廓
	float billow = fbm(p * 1.7 + center * 3.1);
	float top = smoothstep(0.15, 0.85, billow + base * 0.55);
	float bottom_cut = smoothstep(-radius * 0.35, radius * 0.05, d.y);
	return clamp(base * top * bottom_cut, 0.0, 1.0);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;

	vec3 col;
	if (y >= 0.0) {
		float h = pow(1.0 - clamp(y, 0.0, 1.0), 3.2);
		float m = smoothstep(0.02, 0.62, y);
		col = mix(mid_sky_color, zenith_color, m);
		col = mix(col, horizon_color, h * 0.92);
	} else {
		col = mix(horizon_color, ground_color, clamp(-y * 5.0, 0.0, 1.0));
	}

	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_dot = max(dot(dir, sun_dir), 0.0);
	float sun_disc = smoothstep(1.0 - sun_size * 0.16, 1.0 - sun_size * 0.06, sun_dot);
	float sun_halo = pow(sun_dot, 48.0) * 0.55 + pow(sun_dot, 10.0) * 0.22 + pow(sun_dot, 3.0) * 0.08;
	col += sun_color * (sun_disc * 2.2 + sun_halo);

	if (y > 0.015) {
		float t = TIME * cloud_speed;
		// 云层投影到天穹平面
		vec2 p = dir.xz / (y + 0.28);
		vec2 drift = vec2(t, t * 0.35);

		// ---- 1. 主积云层：大块翻涌积云 ----
		vec2 q = p * 0.55 + drift;
		float warp = fbm(q * 0.7 + vec2(3.1, 1.7));
		vec2 wq = q + (vec2(warp, fbm(q * 0.7 + vec2(8.3, 2.8))) - 0.5) * 0.55;
		float n = fbm(wq * 1.25);
		float n2 = fbm(wq * 3.1 + vec2(-t * 0.6, t * 0.2));
		float density = n * 0.72 + n2 * 0.28;
		float cov = cloud_coverage;
		float alpha = smoothstep(cov, cov + 0.16, density);
		// 地平线附近云层更密更平，模拟远处云海
		float horizon_band = smoothstep(0.02, 0.14, y) * (1.0 - smoothstep(0.16, 0.42, y));
		alpha = max(alpha, horizon_band * smoothstep(cov - 0.12, cov + 0.08, density + 0.1));

		// 体积光照：朝太阳方向偏移采样，差值形成亮面/暗面
		vec2 to_sun = normalize(sun_dir.xz + vec2(0.0001)) * 0.16;
		float n_lit = fbm((wq + to_sun) * 1.25);
		float grad = clamp((n - n_lit) * 4.5 + 0.55, 0.0, 1.0);
		// 用高度给云顶增亮
		float top_light = smoothstep(cov + 0.04, cov + 0.30, density);
		float lit = clamp(grad * 0.65 + top_light * 0.55 + sun_dot * 0.25, 0.0, 1.0);
		vec3 cloud_col = mix(cloud_shadow_color, cloud_mid_color, smoothstep(0.05, 0.45, lit));
		cloud_col = mix(cloud_col, cloud_lit_color, smoothstep(0.42, 0.92, lit));
		// 逆光银边
		float rim = pow(clamp(1.0 - density, 0.0, 1.0), 2.0) * smoothstep(0.4, 0.95, lit);
		cloud_col += sun_color * rim * 0.35;
		cloud_col += sun_color * pow(sun_dot, 8.0) * 0.25;

		// 地平线淡出，避免生硬贴边
		float fade = smoothstep(0.015, 0.12, y);
		col = mix(col, cloud_col, clamp(alpha * 0.96 * fade, 0.0, 1.0));

		// ---- 2. 高耸云塔：几团向上堆叠的积云 ----
		vec2 tower_p = p * 0.9;
		float tower = cloud_shape(tower_p, vec2(-1.3, 0.9) + drift * 0.5, 0.55);
		tower = max(tower, cloud_shape(tower_p, vec2(0.8, 1.4) + drift * 0.5, 0.62));
		tower = max(tower, cloud_shape(tower_p, vec2(2.2, 0.7) + drift * 0.5, 0.48));
		tower *= smoothstep(0.06, 0.22, y);
		vec3 tower_col = mix(cloud_shadow_color, cloud_lit_color, clamp(0.45 + y * 1.2 + sun_dot * 0.25, 0.0, 1.0));
		col = mix(col, tower_col, tower * 0.72);

		// ---- 3. 高空弧形/漩涡卷云（参考图 1/6）----
		vec2 sp = dir.xz * 1.9;
		float r = length(sp);
		float ang = atan(sp.y, sp.x);
		float swirl = ang + r * 2.6 - t * 1.2;
		float arc = sin(swirl * 5.0 + fbm(sp * 2.2 + drift) * 4.0) * 0.5 + 0.5;
		float arc_mask = smoothstep(0.32, 0.55, r) * (1.0 - smoothstep(0.75, 1.15, r));
		arc_mask *= smoothstep(0.18, 0.42, y);
		float wisp = smoothstep(0.55, 0.95, arc * fbm(sp * 3.0 + drift * 0.6));
		vec3 wisp_col = mix(cloud_lit_color, col, 0.25);
		col = mix(col, wisp_col, wisp * arc_mask * 0.55);
	}

	// ---- 夜晚星空与银河 ----
	if (night_amount > 0.01 && y > 0.0) {
		float star_scale = 240.0;
		vec2 star_uv = dir.xz / (y + 0.35) * star_scale;
		vec2 cell = floor(star_uv);
		vec2 f = fract(star_uv) - 0.5;
		float rnd = hash(cell);
		float star = step(0.996, rnd) * smoothstep(0.45, 0.0, length(f + (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.6));
		float twinkle = 0.65 + 0.35 * sin(TIME * (2.0 + rnd * 4.0) + rnd * 40.0);
		float band = exp(-pow(dot(dir, normalize(vec3(0.55, 0.35, 0.75))) * 3.4, 2.0));
		float galaxy = band * (fbm(dir.xz * 6.0 + TIME * 0.002) * 0.8 + 0.2);
		col += vec3(0.85, 0.9, 1.0) * star * twinkle * 1.5 * night_amount * smoothstep(0.02, 0.25, y);
		col += vec3(0.32, 0.4, 0.72) * galaxy * 0.5 * night_amount;
		col += vec3(0.55, 0.42, 0.7) * galaxy * band * 0.2 * night_amount;
	}

	COLOR = col;
}
