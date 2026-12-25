shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = length(uv * vec2(1.1, 1.0));
	float v = smoothstep(0.34, 0.92, d);
	COLOR = vec4(0.0, 0.01, 0.035, v * strength);
}
