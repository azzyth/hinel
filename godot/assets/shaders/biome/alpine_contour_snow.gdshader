shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Puncak Gradien — Crisp Alpine Snow & Topographical ML Loss-Landscape Contour Shader.
// Renders wind-swept mountain snow over terraced stone with glowing elevation contour lines,
// sunset peach-gold specular shimmer, and a marked Local Minimum Basin vs Global Minimum crest.

global uniform vec2 global_wind_dir;
global uniform float global_wind_strength;
global uniform vec3 biome_tint_color;
global uniform bool is_mobile_tier;

uniform vec4 snow_bright : source_color = vec4(0.88, 0.92, 0.98, 1.0);
uniform vec4 snow_shadow : source_color = vec4(0.56, 0.66, 0.82, 1.0);
uniform vec4 rock_slate : source_color = vec4(0.24, 0.27, 0.34, 1.0);
uniform vec3 contour_teal : source_color = vec3(0.247, 0.85, 0.78);
uniform vec3 basin_amber : source_color = vec3(1.0, 0.64, 0.28);

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	vec2 wdir = length(global_wind_dir) > 0.001 ? normalize(global_wind_dir) : vec2(0.96, -0.25);

	// Wind-carved snowdrift ripples
	float drift = vnoise(p * 0.38 + wdir * (TIME * 0.04 * global_wind_strength));
	float fine = is_mobile_tier ? drift : vnoise(p * 1.85);
	vec3 snow = mix(snow_shadow.rgb, snow_bright.rgb, clamp(drift * 0.72 + fine * 0.28, 0.0, 1.0));

	// Exposed alpine slate rock patches along path ridges
	float path_mask = smoothstep(2.1, 0.85, abs(p.y - sin(p.x * 0.18) * 1.4));
	vec3 ground = mix(snow, mix(rock_slate.rgb, snow_shadow.rgb, 0.38), path_mask * 0.65);

	// Mathematical loss-landscape topographical contour rings around Local Minimum (-4.5, 2.6) & Global Summit (6.5, -2.5)
	float d_local = length(p - vec2(-4.5, 2.6));
	float d_global = length(p - vec2(6.5, -2.5));
	float loss_field = min(d_local * 0.85, d_global * 0.65) + drift * 0.45;
	float contour_line = smoothstep(0.08, 0.015, abs(fract(loss_field * 0.55) - 0.5));
	float near_local = smoothstep(4.8, 1.2, d_local);
	vec3 line_col = mix(contour_teal, basin_amber, near_local);

	ground *= mix(vec3(1.0), biome_tint_color, 0.20);

	// Crisp alpine ice sparkle under golden sunset
	float sparkle = 0.0;
	if (!is_mobile_tier) {
		float sp = hash21(floor(p * 9.0));
		sparkle = step(0.975, sp) * (1.0 - path_mask) * 0.45;
	}

	ALBEDO = mix(ground, line_col * 0.75, contour_line * 0.55);
	METALLIC = 0.08;
	ROUGHNESS = mix(0.42, 0.72, path_mask) - sparkle * 0.2;
	SPECULAR = 0.72;
	EMISSION = line_col * contour_line * 0.52 + vec3(1.0, 0.88, 0.74) * sparkle;
}
