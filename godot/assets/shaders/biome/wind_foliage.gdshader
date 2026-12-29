shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_schlick_ggx;

// Stylized Wind-Animated Foliage Shader (Indivisible emerald canopy & grass inspiration).
// Driven by global_wind_dir and organic gusting global_wind_strength.

global uniform vec2 global_wind_dir;
global uniform float global_wind_strength;
global uniform vec3 biome_tint_color;
global uniform bool is_mobile_tier;

uniform vec4 color_base : source_color = vec4(0.12, 0.38, 0.20, 1.0);
uniform vec4 color_tip : source_color = vec4(0.42, 0.78, 0.30, 1.0);
uniform vec3 backlight_color : source_color = vec3(0.55, 0.92, 0.34);
uniform float backlight_strength : hint_range(0.0, 2.0) = 0.65;
uniform float sway_amount : hint_range(0.0, 1.5) = 0.28;
uniform float sway_speed : hint_range(0.2, 6.0) = 2.1;
uniform float flutter_amount : hint_range(0.0, 0.4) = 0.06;

varying float v_height_mask;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Pin roots/base (y <= 0 or UV.y near 1), sway tips strongly
	float mask_uv = clamp(1.0 - UV.y, 0.0, 1.0);
	float mask_y = clamp(VERTEX.y * 0.9, 0.0, 1.0);
	v_height_mask = max(mask_uv, mask_y);

	vec2 wdir = length(global_wind_dir) > 0.001 ? normalize(global_wind_dir) : vec2(1.0, 0.0);
	float phase = TIME * sway_speed + world_pos.x * 0.55 + world_pos.z * 0.42;
	float primary_wave = sin(phase) * 0.65 + cos(phase * 0.47 + world_pos.x * 0.2) * 0.35;
	float gust_push = (0.35 + primary_wave * 0.65) * global_wind_strength * sway_amount;

	float bend = v_height_mask * v_height_mask;
	VERTEX.x += wdir.x * gust_push * bend;
	VERTEX.z += wdir.y * gust_push * bend;
	VERTEX.y -= abs(gust_push) * bend * 0.16;

	if (!is_mobile_tier) {
		float flutter = sin(TIME * (sway_speed * 3.1) + world_pos.x * 3.7 + world_pos.z * 2.9) * flutter_amount;
		VERTEX.x += flutter * bend * max(0.3, global_wind_strength);
	}
}

void fragment() {
	vec3 col = mix(color_base.rgb, color_tip.rgb, clamp(v_height_mask, 0.0, 1.0));
	col *= mix(vec3(1.0), biome_tint_color, 0.25);

	ALBEDO = col;
	ROUGHNESS = 0.68;
	METALLIC = 0.0;
	BACKLIGHT = backlight_color * backlight_strength * (0.4 + 0.6 * v_height_mask);

	// Subtle sunlit fresnel edge rim on canopy tips
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = backlight_color * rim * 0.12 * v_height_mask;
}
