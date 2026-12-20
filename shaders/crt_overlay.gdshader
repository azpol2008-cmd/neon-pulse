shader_type canvas_item;

uniform float intensity = 0.35;
uniform float hurt_flash = 0.0;

void fragment() {
	vec2 uv = UV;
	float scan = sin(uv.y * 720.0 * 3.14159) * 0.5 + 0.5;
	float scan_darken = 1.0 - (1.0 - scan) * 0.06 * intensity;

	vec2 c = uv - 0.5;
	float dist = length(c);
	float vig = smoothstep(0.42, 0.86, dist) * 0.38 * intensity;

	vec3 hurt_col = vec3(1.0, 0.12, 0.28) * smoothstep(0.18, 0.75, dist) * hurt_flash * 0.65;
	float alpha = clamp(vig + (1.0 - scan_darken) + hurt_flash * smoothstep(0.18, 0.75, dist) * 0.55, 0.0, 0.85);
	vec3 col = mix(vec3(0.0), hurt_col / max(alpha, 0.001), clamp(hurt_flash, 0.0, 1.0));

	COLOR = vec4(col, alpha);
}
