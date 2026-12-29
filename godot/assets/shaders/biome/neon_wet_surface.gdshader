shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Steampunk-Neon Wet Street & Puddle Reflection Shader.
// Driven by global `biome_wetness`: puddles drop roughness to 0.08-0.18 for crisp SSR on PC GPU,
// while Mobile tiers render lightweight multi-neon specular reflections (cyan/magenta/amber).

global uniform float biome_wetness;
global uniform vec3 biome_tint_color;
global uniform bool is_mobile_tier;

uniform vec4 stone_dark : source_color = vec4(0.11, 0.11, 0.14, 1.0);
uniform vec4 stone_light : source_color = vec4(0.20, 0.19, 0.23, 1.0);
uniform vec3 neon_cyan : source_color = vec3(0.13, 1.0, 0.90);
uniform vec3 neon_magenta : source_color = vec3(1.0, 0.18, 0.58);
uniform vec3 neon_amber : source_color = vec3(1.0, 0.72, 0.20);
uniform float tile_density : hint_range(0.5, 4.0) = 1.6;
uniform float rain_ripple_strength : hint_range(0.0, 1.0) = 0.65;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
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
	vec2 p = v_world_pos.xz * tile_density;
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 cell = floor(p);
	vec2 f = fract(p);

	float rnd = hash21(cell);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float grout = 1.0 - smoothstep(0.04, 0.11, edge);

	vec3 stone = mix(stone_dark.rgb, stone_light.rgb, rnd);
	stone = mix(stone, stone_dark.rgb * 0.42, grout);

	// Organic puddle mask driven by global biome_wetness
	float pn = vnoise(v_world_pos.xz * 0.24) * 0.65 + vnoise(v_world_pos.xz * 0.62) * 0.35;
	float wet_thresh = mix(0.98, 0.36, clamp(biome_wetness, 0.0, 1.0));
	float puddle = smoothstep(wet_thresh, wet_thresh + 0.18, pn) * clamp(biome_wetness, 0.0, 1.0);

	// Wet stone darkens subtly and becomes glossy; puddles drop roughness to 0.08-0.16
	stone *= mix(1.0, 0.72, clamp(biome_wetness * 0.65 + puddle * 0.35, 0.0, 1.0));
	stone *= mix(vec3(1.0), biome_tint_color, 0.20);

	float dry_rough = mix(0.84, 0.62, rnd);
	float wet_rough = mix(dry_rough, 0.34, clamp(biome_wetness, 0.0, 1.0));
	float final_rough = mix(wet_rough, 0.10, puddle);

	// Animated rain ripples inside puddles (PC GPU full, simplified on Mobile)
	float ripple = 0.0;
	if (puddle > 0.15 && rain_ripple_strength > 0.05) {
		vec2 rc = floor(v_world_pos.xz * 1.4);
		vec2 rf = fract(v_world_pos.xz * 1.4) - 0.5;
		float rt = fract(TIME * 0.85 + hash21(rc));
		float d = length(rf);
		float ring = smoothstep(0.06, 0.0, abs(d - rt * 0.44)) * (1.0 - rt);
		ripple = ring * puddle * rain_ripple_strength;
	}

	// Subtle neon puddle reflection sheen (enhances SSR on PC; primary neon glow cue on Mobile!)
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	float zone_mix_c = smoothstep(-2.0, 6.0, sin(v_world_pos.x * 0.35 + 0.8) * 5.0);
	float zone_mix_m = smoothstep(-1.0, 5.0, cos(v_world_pos.x * 0.28 - v_world_pos.z * 0.32) * 5.0);
	vec3 neon_bounce = mix(neon_amber, neon_cyan, zone_mix_c);
	neon_bounce = mix(neon_bounce, neon_magenta, zone_mix_m * 0.55);
	float refl_strength = is_mobile_tier ? 0.52 : 0.26;
	vec3 puddle_sheen = neon_bounce * puddle * (fresnel * refl_strength + ripple * 0.45);

	ALBEDO = stone;
	METALLIC = mix(0.06, 0.22, puddle);
	ROUGHNESS = clamp(final_rough - ripple * 0.04, 0.08, 0.92);
	SPECULAR = mix(0.45, 0.88, puddle);
	EMISSION = puddle_sheen;
}
