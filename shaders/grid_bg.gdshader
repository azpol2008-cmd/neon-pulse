shader_type canvas_item;

uniform vec2 cam_offset = vec2(0.0, 0.0);
uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform float time_sec = 0.0;
uniform float pulse_energy = 0.0;
uniform float danger_tint = 0.0;

void fragment() {
	vec2 world_pos = (UV - 0.5) * viewport_size + cam_offset;
	float cell_size = 64.0;
	vec2 cell = abs(fract(world_pos / cell_size - 0.5) - 0.5) / fwidth(world_pos / cell_size);
	float line = 1.0 - min(min(cell.x, cell.y), 1.0);

	float major_size = 256.0;
	vec2 major = abs(fract(world_pos / major_size - 0.5) - 0.5) / fwidth(world_pos / major_size);
	float major_line = 1.0 - min(min(major.x, major.y), 1.0);

	// Distance from screen center for subtle radar glow
	vec2 centered = UV - 0.5;
	float dist = length(centered);
	float wave = sin(dist * 16.0 - time_sec * 2.8) * 0.5 + 0.5;
	float ambient_wave = smoothstep(0.65, 1.0, wave) * (0.04 + pulse_energy * 0.14);

	// Base deep indigo space color
	vec3 bg = vec3(0.022, 0.026, 0.072);
	vec3 grid_col = mix(vec3(0.08, 0.24, 0.42), vec3(0.45, 0.12, 0.34), danger_tint);
	vec3 major_col = mix(vec3(0.12, 0.62, 0.85), vec3(0.95, 0.22, 0.42), danger_tint);

	vec3 col = bg;
	col += grid_col * line * (0.28 + pulse_energy * 0.18);
	col += major_col * major_line * (0.32 + pulse_energy * 0.28);
	col += major_col * ambient_wave * (0.35 + line * 0.65);

	// Subtle starfield dust dots in world space
	vec2 star_cell = floor(world_pos / 128.0);
	float h = fract(sin(dot(star_cell, vec2(127.1, 311.7))) * 43758.5453123);
	if (h > 0.78) {
		vec2 star_local = fract(world_pos / 128.0) - vec2(fract(h * 13.7), fract(h * 29.3));
		float sd = length(star_local);
		float twinkle = 0.5 + 0.5 * sin(time_sec * (1.5 + h * 3.0) + h * 6.28);
		float star = smoothstep(0.032, 0.0, sd) * twinkle * 0.45;
		col += vec3(0.4, 0.85, 1.0) * star;
	}

	// Edge vignette
	float vig = 1.0 - smoothstep(0.32, 0.88, dist);
	col *= mix(0.52, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
