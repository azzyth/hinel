shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Hutan Keputusan — Painterly Emerald Mossy Ground, Stone Pathways, Forest Brook,
// and Wind-Swaying Leaf-Dappled Sunlight Cookie Shader (Indivisible exterior inspiration).

global uniform vec2 global_wind_dir;
global uniform float global_wind_strength;
global uniform vec3 biome_tint_color;
global uniform bool is_mobile_tier;

uniform vec4 moss_dark : source_color = vec4(0.11, 0.30, 0.16, 1.0);
uniform vec4 moss_bright : source_color = vec4(0.24, 0.56, 0.24, 1.0);
uniform vec4 stone_col : source_color = vec4(0.32, 0.36, 0.34, 1.0);
uniform vec4 sun_dapple_col : source_color = vec4(1.0, 0.96, 0.68, 1.0);
uniform vec4 brook_col : source_color = vec4(0.14, 0.58, 0.54, 1.0);
uniform float dapple_strength : hint_range(0.0, 1.0) = 0.42;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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

	// Organic mossy turf variation
	float n1 = vnoise(p * 0.32);
	float n2 = is_mobile_tier ? n1 : vnoise(p * 1.15);
	vec3 turf = mix(moss_dark.rgb, moss_bright.rgb, clamp(n1 * 0.65 + n2 * 0.35, 0.0, 1.0));

	// Flagstone decision trail along center X axis and northward branch to Mother Tree
	float main_path_d = abs(p.y - sin(p.x * 0.22) * 1.1);
	float branch_d = abs(p.x - 1.5) + max(0.0, p.y - 0.5) * 2.0;
	float path_mask = max(smoothstep(1.9, 0.9, main_path_d), smoothstep(2.2, 1.0, branch_d));
	vec2 tile_uv = p * 0.85;
	vec2 tf = fract(tile_uv);
	float tedge = min(min(tf.x, 1.0 - tf.x), min(tf.y, 1.0 - tf.y));
	float grout = 1.0 - smoothstep(0.05, 0.14, tedge);
	vec3 stone = mix(stone_col.rgb * (0.88 + 0.20 * hash21(floor(tile_uv))), moss_dark.rgb * 0.7, grout);

	// Winding sparkling emerald forest brook along the south glade
	float brook_curve = 4.3 + sin(p.x * 0.28 + 0.8) * 1.05;
	float brook_d = abs(p.y - brook_curve);
	float brook_mask = smoothstep(1.45, 0.55, brook_d);
	float ripple = sin(p.x * 3.2 - TIME * 2.4 + vnoise(p * 1.8) * 4.0) * 0.5 + 0.5;
	vec3 water = mix(brook_col.rgb, vec3(0.55, 0.96, 0.86), ripple * 0.35);

	vec3 col = mix(turf, stone, path_mask * 0.82);
	col = mix(col, water, brook_mask);

	// Swaying Leaf-Dappled Sunlight Cookie projected across the forest floor!
	vec2 wdir = length(global_wind_dir) > 0.001 ? normalize(global_wind_dir) : vec2(0.88, 0.45);
	vec2 sway_off = wdir * sin(TIME * (1.2 + global_wind_strength * 0.45) + p.x * 0.25) * 0.55;
	float canopy_a = vnoise((p + sway_off) * 0.48);
	float canopy_b = is_mobile_tier ? canopy_a : vnoise((p - sway_off * 0.7) * 1.15);
	float dapple = smoothstep(0.46, 0.76, canopy_a * 0.65 + canopy_b * 0.35);

	col = mix(col * 0.82, col * (1.0 + sun_dapple_col.rgb * dapple_strength), dapple);
	col *= mix(vec3(1.0), biome_tint_color, 0.18);

	ALBEDO = col;
	METALLIC = mix(0.02, 0.14, brook_mask);
	ROUGHNESS = mix(0.84, 0.14, brook_mask);
	EMISSION = sun_dapple_col.rgb * dapple * 0.09 + vec3(0.22, 0.76, 0.66) * brook_mask * ripple * 0.16;
}
