shader_type canvas_item;

uniform highp vec2 cam_offset = vec2(0.0, 0.0);
uniform highp vec2 viewport_size = vec2(1280.0, 720.0);
uniform highp float time_sec = 0.0;
uniform float pulse_energy = 0.0;
uniform float danger_tint = 0.0;

void fragment() {
	highp vec2 world_pos = (UV - 0.5) * viewport_size + cam_offset;

	// Mobile-safe analytical grid lines (no fwidth division by zero or FP16 overflow)
	highp vec2 cell_uv = abs(fract(world_pos / 64.0 - 0.5) - 0.5);
	float cell_dist = min(cell_uv.x, cell_uv.y) * 64.0;
	float line = 1.0 - smoothstep(0.0, 1.6, cell_dist);

	highp vec2 major_uv = abs(fract(world_pos / 256.0 - 0.5) - 0.5);
	float major_dist = min(major_uv.x, major_uv.y) * 256.0;
	float major_line = 1.0 - smoothstep(0.0, 2.2, major_dist);

	// Distance from screen center for subtle radar wave
	vec2 centered = UV - 0.5;
	float dist = length(centered);
	float wave = sin(dist * 16.0 - mod(time_sec, 628.3185) * 2.8) * 0.5 + 0.5;
	float ambient_wave = smoothstep(0.65, 1.0, wave) * (0.04 + pulse_energy * 0.14);

	// Deep indigo space palette
	vec3 bg = vec3(0.022, 0.026, 0.072);
	vec3 grid_col = mix(vec3(0.08, 0.24, 0.42), vec3(0.45, 0.12, 0.34), danger_tint);
	vec3 major_col = mix(vec3(0.12, 0.62, 0.85), vec3(0.95, 0.22, 0.42), danger_tint);

	vec3 col = bg;
	col += grid_col * line * (0.30 + pulse_energy * 0.18);
	col += major_col * major_line * (0.36 + pulse_energy * 0.28);
	col += major_col * ambient_wave * (0.35 + line * 0.65);

	// Mobile-safe highp hash for starfield dust dots
	highp vec2 star_cell = mod(floor(world_pos / 128.0), 289.0);
	highp float h = fract(sin(dot(star_cell, vec2(12.9898, 78.233))) * 437.5854);
	if (h > 0.78) {
		highp vec2 star_local = fract(world_pos / 128.0) - vec2(fract(h * 13.7), fract(h * 29.3));
		float sd = length(star_local);
		float twinkle = 0.5 + 0.5 * sin(mod(time_sec, 628.3185) * (1.5 + h * 3.0) + h * 6.28);
		float star = smoothstep(0.032, 0.0, sd) * twinkle * 0.45;
		col += vec3(0.4, 0.85, 1.0) * star;
	}

	// Edge vignette
	float vig = 1.0 - smoothstep(0.32, 0.88, dist);
	col *= mix(0.52, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
