shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Pelabuhan Data — Coastal Teal Sea Shader with Wind-Driven Waves, Pier Shoreline Foam,
// and Live Reactive Data-Leakage Caustics (cleans up as Leakage Valves are sealed!).

global uniform vec2 global_wind_dir;
global uniform float global_wind_strength;
global uniform vec3 biome_tint_color;
global uniform bool is_mobile_tier;

uniform vec4 deep_color : source_color = vec4(0.05, 0.14, 0.21, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.11, 0.35, 0.42, 1.0);
uniform vec3 foam_color : source_color = vec3(0.76, 0.90, 0.92);
uniform vec3 clean_teal_glow : source_color = vec3(0.247, 0.85, 0.72);
uniform vec3 leak_violet_glow : source_color = vec3(0.62, 0.26, 0.92);

uniform float leakage_level : hint_range(0.0, 1.0) = 1.0;
uniform float wave_height : hint_range(0.0, 0.6) = 0.16;
uniform float pier_edge_z : hint_range(-20.0, 20.0) = 5.4;
uniform vec2 pipe_origin_a = vec2(-7.2, -5.8);
uniform vec2 pipe_origin_b = vec2(-4.4, -5.8);

varying vec3 v_world_pos;
varying float v_wave_crest;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.17);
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
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 wdir = length(global_wind_dir) > 0.001 ? normalize(global_wind_dir) : vec2(1.0, 0.25);
	float spd = 1.15 + global_wind_strength * 0.55;

	float w1 = sin(dot(wpos.xz, wdir) * 0.62 + TIME * spd) * 0.6;
	float w2 = cos(dot(wpos.xz, vec2(-wdir.y, wdir.x)) * 0.95 - TIME * spd * 0.85) * 0.4;
	float disp = (w1 + w2) * wave_height;
	VERTEX.y += disp;

	v_wave_crest = clamp((w1 + w2) * 0.5 + 0.5, 0.0, 1.0);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv_flow = v_world_pos.xz * 0.28 + vec2(TIME * 0.14, TIME * 0.09);
	float c1 = vnoise(uv_flow * 2.2);
	float c2 = is_mobile_tier ? c1 : vnoise(uv_flow * 3.8 - vec2(TIME * 0.22, -TIME * 0.16));
	float caustic = pow(clamp(1.0 - abs(c1 - c2) * 2.4, 0.0, 1.0), 3.0);

	// Distance from pier edge & twin outflow pipes
	float dist_pier = abs(v_world_pos.z - pier_edge_z);
	float shore_foam = smoothstep(1.35, 0.08, dist_pier) * (0.55 + 0.45 * sin(TIME * 2.6 + v_world_pos.x * 1.6));
	float crest_foam = smoothstep(0.76, 0.96, v_wave_crest) * 0.35;

	float d_pipe_a = length(v_world_pos.xz - pipe_origin_a);
	float d_pipe_b = length(v_world_pos.xz - pipe_origin_b);
	float d_pipe = min(d_pipe_a, d_pipe_b);
	float plume = smoothstep(7.5, 0.4, d_pipe);

	vec3 base_sea = mix(deep_color.rgb, shallow_color.rgb, clamp(plume * 0.55 + (1.0 - smoothstep(0.0, 8.0, dist_pier)) * 0.45, 0.0, 1.0));
	base_sea = mix(base_sea, foam_color, clamp(shore_foam + crest_foam, 0.0, 0.85));
	base_sea *= mix(vec3(1.0), biome_tint_color, 0.20);

	// Outflow energy glow shifts from turbulent violet-teal contamination to pure clean teal as valves close!
	vec3 plume_col = mix(clean_teal_glow, mix(clean_teal_glow, leak_violet_glow, 0.58), leakage_level);
	float pulse = 0.72 + 0.28 * sin(TIME * 2.4 - d_pipe * 1.8);
	float glow_strength = mix(0.65, 1.65, leakage_level) * (is_mobile_tier ? 0.78 : 1.0);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	ALBEDO = base_sea + vec3(0.08, 0.14, 0.16) * fresnel;
	METALLIC = 0.12;
	ROUGHNESS = mix(0.14, 0.52, clamp(shore_foam, 0.0, 1.0));
	SPECULAR = 0.82;
	EMISSION = plume_col * (plume * (0.42 + caustic * 0.95) * pulse * glow_strength + caustic * 0.12);
}
