shader_type canvas_item;

// 轻量后处理叠层（Mobile 友好）：轻微暗角 + 太阳方向暖光晕，整体透明叠加
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.20;
uniform float sun_glow_strength : hint_range(0.0, 0.3) = 0.05;
uniform vec2 sun_screen_pos = vec2(0.7, 0.2);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.72);

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - 0.5;
	float vig = smoothstep(0.36, 0.86, length(centered * vec2(1.12, 1.0)));
	float glow = exp(-length((uv - sun_screen_pos) * vec2(1.6, 1.0)) * 3.2) * sun_glow_strength;
	vec3 col = mix(vec3(0.03, 0.05, 0.12), sun_color, clamp(glow * 6.0, 0.0, 1.0));
	float alpha = clamp(vig * vignette_strength + glow, 0.0, 0.4);
	COLOR = vec4(col, alpha);
}
