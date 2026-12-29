shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 grid_color : source_color = vec4(0.25, 0.75, 0.62, 0.85);
uniform vec4 bg_color : source_color = vec4(0.05, 0.12, 0.15, 0.55);
uniform float grid_density : hint_range(2.0, 32.0) = 10.0;
uniform float pulse_speed : hint_range(0.0, 6.0) = 1.6;

void fragment() {
	vec2 g = abs(fract(UV * grid_density - 0.5) - 0.5) / fwidth(UV * grid_density);
	float line = 1.0 - min(min(g.x, g.y), 1.0);
	float pulse = 0.8 + 0.2 * sin(TIME * pulse_speed + UV.y * 6.2831);
	vec3 col = mix(bg_color.rgb, grid_color.rgb * pulse, line);
	ALBEDO = col;
	ALPHA = clamp(mix(bg_color.a, grid_color.a, line), 0.0, 1.0);
}
