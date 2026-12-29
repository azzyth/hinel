shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Rotating glowing teal circuit / rune ring shader for HINEL-0's Calibration Bay & Shifter Plinth.
uniform vec3 ring_color : source_color = vec3(0.25, 0.85, 0.72);
uniform float speed : hint_range(-4.0, 4.0) = 0.85;
uniform float intensity : hint_range(0.5, 4.0) = 1.85;

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float a = atan(c.y, c.x);

	float outer = smoothstep(0.95, 0.91, r) * smoothstep(0.82, 0.86, r);
	float inner = smoothstep(0.68, 0.65, r) * smoothstep(0.58, 0.61, r);
	float ticks = step(0.35, sin((a + TIME * speed) * 16.0)) * smoothstep(0.84, 0.82, r) * smoothstep(0.66, 0.69, r);
	float runes = step(0.15, sin((a - TIME * speed * 1.4) * 8.0)) * smoothstep(0.56, 0.54, r) * smoothstep(0.42, 0.45, r);
	float core_glow = smoothstep(0.42, 0.0, r) * 0.25;

	float pulse = 0.82 + 0.18 * sin(TIME * 3.0);
	float mask = clamp(outer + inner + ticks * 0.8 + runes * 0.75 + core_glow, 0.0, 1.0);
	ALBEDO = ring_color * intensity * pulse;
	ALPHA = mask * 0.88;
}
