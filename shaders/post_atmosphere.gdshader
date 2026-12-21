shader_type canvas_item;

// 风格化后期氛围叠加（Mobile 渲染器友好）
// 1. 轻微暖阳丁达尔光晕（画面右上角）
// 2. 极克制的电影感暗角

uniform float vignette_strength : hint_range(0.0, 0.6) = 0.18;
uniform float sun_beam_strength : hint_range(0.0, 0.4) = 0.14;
uniform vec2 sun_screen_pos = vec2(0.76, 0.18);
uniform vec3 sun_beam_color : source_color = vec3(1.0, 0.94, 0.78);

void fragment() {
	vec2 uv = UV;
	// 1. 柔和的斜向丁达尔光束
	vec2 to_sun = uv - sun_screen_pos;
	float dist_sun = length(to_sun * vec2(1.4, 1.0));
	float angle = atan(to_sun.y, to_sun.x);
	float rays = pow(max(sin(angle * 7.0 + TIME * 0.18) * 0.5 + 0.5, 0.0), 3.0);
	float beam = exp(-dist_sun * 2.4) * (0.55 + rays * 0.45) * sun_beam_strength;

	// 2. 轻微暗角
	vec2 centered = uv - 0.5;
	float vig = smoothstep(0.38, 0.88, length(centered * vec2(1.15, 1.0)));

	// 输出半透明叠加色：光束偏暖白，边缘略微压暗
	vec3 col = mix(vec3(0.08, 0.12, 0.22), sun_beam_color, clamp(beam * 4.5, 0.0, 1.0));
	float alpha = clamp(vig * vignette_strength + beam, 0.0, 0.45);
	COLOR = vec4(col, alpha);
}
