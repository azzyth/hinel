shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Dusk Steampunk Cobblestone paving with wet-puddle roughness contrast for Distrik Kuningan.
global uniform bool is_mobile_tier;

uniform vec3 stone_dark : source_color = vec3(0.13, 0.12, 0.14);
uniform vec3 stone_light : source_color = vec3(0.26, 0.23, 0.24);
uniform vec3 mortar_col : source_color = vec3(0.06, 0.055, 0.07);
uniform float tile_scale = 1.65;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	vec2 p = world_pos.xz * tile_scale;
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.45;
	vec2 cell = floor(p);
	vec2 f = fract(p);

	float seed = hash21(cell);
	vec2 dist_edge = min(f, 1.0 - f);
	float cobble = smoothstep(0.05, 0.14, min(dist_edge.x, dist_edge.y));
	float micro = is_mobile_tier ? 0.5 : noise2(world_pos.xz * 7.0);
	float puddle = is_mobile_tier ? 0.0 : smoothstep(0.58, 0.78, noise2(world_pos.xz * 0.28 + vec2(3.1, 7.4)));

	vec3 col = mix(stone_dark, stone_light, seed * 0.7 + micro * 0.3);
	col = mix(mortar_col, col, cobble);
	col *= mix(1.0, 0.72, puddle);

	ALBEDO = col;
	ROUGHNESS = mix(mix(0.92, 0.68 + (1.0 - micro) * 0.2, cobble), 0.14, puddle);
	METALLIC = mix(0.06, 0.22, puddle);
	AO = mix(0.45, 1.0, cobble);
}
