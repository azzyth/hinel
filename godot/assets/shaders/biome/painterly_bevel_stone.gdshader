shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Stylized Painterly Bevelled Stone Shader (Indivisible Kaanul & Exterior Ruins).
// Procedural block bevels + cavity AO + world-space top-projection for moss, snow, or workshop dust.

global uniform vec3 biome_tint_color;
global uniform float biome_wetness;
global uniform bool is_mobile_tier;

uniform vec4 stone_color_a : source_color = vec4(0.28, 0.30, 0.32, 1.0);
uniform vec4 stone_color_b : source_color = vec4(0.20, 0.22, 0.25, 1.0);
uniform vec4 top_cover_color : source_color = vec4(0.22, 0.50, 0.24, 1.0); // Moss (forest) or Snow (alpine)
uniform float top_cover_amount : hint_range(0.0, 1.0) = 0.0;
uniform float top_cover_sharpness : hint_range(0.1, 0.8) = 0.35;
uniform float block_scale : hint_range(0.2, 4.0) = 0.85;
uniform float bevel_strength : hint_range(0.0, 1.0) = 0.55;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 31.41);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Triplanar-friendly stone coordinates
	vec3 an = abs(v_world_normal);
	vec2 uv_stone = (an.y > 0.65) ? v_world_pos.xz : ((an.x > an.z) ? v_world_pos.zy : v_world_pos.xy);
	vec2 p = uv_stone * block_scale;
	float row = floor(p.y);
	p.x += mod(row, 2.0) * 0.5;
	vec2 cell = floor(p);
	vec2 f = fract(p);

	float rnd = hash21(cell);
	float edge_x = min(f.x, 1.0 - f.x);
	float edge_y = min(f.y, 1.0 - f.y);
	float edge = min(edge_x, edge_y);

	float crack = 1.0 - smoothstep(0.025, 0.075, edge);
	float bevel_rim = smoothstep(0.07, 0.14, edge) * (1.0 - smoothstep(0.14, 0.22, edge));

	vec3 base_stone = mix(stone_color_a.rgb, stone_color_b.rgb, rnd);
	base_stone += vec3(0.09) * bevel_rim * bevel_strength;
	base_stone *= mix(1.0, 0.42, crack * bevel_strength);

	// World-space top projection for moss / snow / dust
	float up_dot = clamp(dot(normalize(v_world_normal), vec3(0.0, 1.0, 0.0)), 0.0, 1.0);
	float noise_edge = (rnd - 0.5) * 0.22;
	float cover_mask = smoothstep(1.0 - top_cover_sharpness, 1.0 - top_cover_sharpness * 0.25, up_dot + noise_edge) * top_cover_amount;

	vec3 final_col = mix(base_stone, top_cover_color.rgb, cover_mask);
	final_col *= mix(vec3(1.0), biome_tint_color, 0.22);

	float wet_mod = clamp(biome_wetness * 0.35, 0.0, 0.35);
	ALBEDO = final_col * (1.0 - wet_mod * 0.35);
	METALLIC = 0.05;
	ROUGHNESS = clamp(mix(0.82, 0.66, cover_mask) - wet_mod, 0.28, 0.94);
}
