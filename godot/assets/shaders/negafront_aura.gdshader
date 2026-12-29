shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 base_color : source_color = vec4(0.18, 0.08, 0.28, 1.0);
uniform vec3 rim_color : source_color = vec3(0.75, 0.28, 0.92);
uniform float rim_power : hint_range(0.5, 8.0) = 2.6;
uniform float pulse_speed : hint_range(0.0, 8.0) = 2.2;
uniform float glitch_amp : hint_range(0.0, 0.12) = 0.02;

void vertex() {
	float wave = sin(VERTEX.y * 8.0 + TIME * pulse_speed * 2.0) * glitch_amp;
	VERTEX.x += wave;
}

void fragment() {
	ALBEDO = base_color.rgb;
	ROUGHNESS = 0.45;
	METALLIC = 0.2;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
	EMISSION = rim_color * fresnel * pulse * 1.6;
}
