shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

// Soft diegetic Fresnel rim highlight applied via material_overlay when Hinel enters
// proximity of an interactable prop, NPC, door, or boss altar.

uniform vec3 rim_color : source_color = vec3(1.0, 0.824, 0.290);
uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.85;
uniform float pulse_speed : hint_range(0.0, 8.0) = 3.2;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);
	ALBEDO = rim_color * (fresnel * rim_strength * pulse);
	ALPHA = clamp(fresnel * 0.92 * pulse, 0.0, 0.95);
}
