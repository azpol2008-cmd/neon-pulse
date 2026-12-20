shader_type canvas_item;

uniform float intensity = 0.35;
uniform float hurt_flash = 0.0;

void fragment() {
	highp vec2 uv = UV;
	float scan = sin(uv.y * 360.0 * 3.14159) * 0.5 + 0.5;
	float scan_alpha = (1.0 - scan) * 0.05 * intensity;

	vec2 c = uv - 0.5;
	float dist = length(c);
	float vig = smoothstep(0.42, 0.86, dist) * 0.36 * intensity;

	float hf = clamp(hurt_flash, 0.0, 1.0);
	float edge_hurt = smoothstep(0.18, 0.75, dist) * hf;
	float alpha = clamp(vig + scan_alpha + edge_hurt * 0.55, 0.0, 0.85);
	vec3 col = vec3(1.0, 0.12, 0.28) * clamp(edge_hurt * 1.2, 0.0, 1.0);

	COLOR = vec4(col, alpha);
}
