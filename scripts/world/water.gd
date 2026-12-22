class_name WaterSurface
extends MeshInstance3D
## 风格化水面：覆盖滨海港湾浅水区，带波浪顶点动画、岸边泡沫与反光着色。

func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(700.0, 700.0)
	plane.subdivide_width = 48
	plane.subdivide_depth = 48
	mesh = plane
	position = Vector3(640.0, 0.4, 420.0)
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform vec3 deep_color : source_color = vec3(0.08, 0.32, 0.46);
uniform vec3 shallow_color : source_color = vec3(0.24, 0.62, 0.7);
uniform vec3 foam_color : source_color = vec3(0.95, 0.98, 0.98);
uniform float wave_height = 0.35;
uniform float wave_speed = 1.2;
varying vec3 world_pos;
varying float wave_v;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w1 = sin(wp.x * 0.08 + TIME * wave_speed) * wave_height;
	float w2 = cos(wp.z * 0.11 - TIME * wave_speed * 0.8) * wave_height * 0.6;
	VERTEX.y += w1 + w2;
	world_pos = wp;
	wave_v = (w1 + w2) / wave_height;
}
void fragment() {
	float dist = length(world_pos.xz - vec2(640.0, 420.0));
	float edge = smoothstep(120.0, 300.0, dist);
	vec3 col = mix(shallow_color, deep_color, edge);
	float foam = smoothstep(0.55, 0.9, sin(world_pos.x * 0.35 + TIME * 1.5) * 0.5 + 0.5) * (0.25 + wave_v * 0.25);
	col = mix(col, foam_color, clamp(foam, 0.0, 0.75));
	ALBEDO = col;
	ROUGHNESS = 0.12;
	METALLIC = 0.1;
	ALPHA = 0.86;
}
"""
	mat.shader = shader
	material_override = mat
