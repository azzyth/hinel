shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Brushed Brass & Oxidized Copper metallic shader with noise-modulated roughness and patina.
global uniform bool is_mobile_tier;

uniform vec3 metal_base : source_color = vec3(0.78, 0.59, 0.21);
uniform vec3 patina_col : source_color = vec3(0.24, 0.36, 0.28);
uniform float metallic_val : hint_range(0.5, 1.0) = 0.88;
uniform float rough_min : hint_range(0.1, 0.6) = 0.25;
uniform float rough_max : hint_range(0.3, 0.85) = 0.55;
uniform float patina_amount : hint_range(0.0, 0.6) = 0.16;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz + vec2(world_pos.y * 0.7, world_pos.y * 1.1);
	float brush = is_mobile_tier ? 0.5 : noise2(vec2(p.x * 28.0, p.y * 4.5));
	float tarnish = is_mobile_tier ? 0.45 : noise2(p * 3.2);
	float patina_mask = smoothstep(0.62, 0.92, tarnish) * patina_amount;

	vec3 col = mix(metal_base * (0.86 + 0.24 * brush), patina_col, patina_mask);
	ALBEDO = col;
	METALLIC = mix(metallic_val, 0.25, patina_mask);
	ROUGHNESS = clamp(mix(rough_min, rough_max, tarnish * 0.65 + (1.0 - brush) * 0.35) + patina_mask * 0.3, 0.2, 0.92);
}
