shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Kaanul-Inspired Carved Energy Crystal Floor/Wall Tile Shader.
// Dark bevelled stone/iron slabs inlaid with pulsing teal circuit runes (#3FBF9F).

global uniform vec3 biome_tint_color;
global uniform bool is_mobile_tier;

uniform vec4 stone_base : source_color = vec4(0.14, 0.16, 0.19, 1.0);
uniform vec4 stone_bevel : source_color = vec4(0.24, 0.27, 0.30, 1.0);
uniform vec4 rune_color : source_color = vec4(0.247, 0.749, 0.624, 1.0);
uniform float tile_scale : hint_range(0.2, 4.0) = 0.75;
uniform float pulse_speed : hint_range(0.1, 4.0) = 1.25;
uniform float rune_intensity : hint_range(0.0, 5.0) = 2.4;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz * tile_scale;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 centered = abs(f - 0.5);

	// Outer bevel & recessed mortar
	float border = max(centered.x, centered.y);
	float mortar = smoothstep(0.47, 0.495, border);
	float bevel_hi = smoothstep(0.42, 0.465, border) * (1.0 - mortar);

	// Geometric Kaanul diamond + octagonal inlaid energy channel
	float diamond = abs(centered.x + centered.y - 0.38);
	float inner_sq = abs(border - 0.32);
	float rune_mask = smoothstep(0.032, 0.008, min(diamond, inner_sq));

	// Cross-tile conduit lines every 2nd tile
	float conduit_x = smoothstep(0.025, 0.006, centered.x) * step(0.5, mod(cell.x, 2.0));
	float conduit_z = smoothstep(0.025, 0.006, centered.y) * step(0.5, mod(cell.y, 2.0));
	rune_mask = max(rune_mask, max(conduit_x, conduit_z) * 0.85);

	float tile_var = (hash21(cell) - 0.5) * 0.07;
	vec3 col = mix(stone_base.rgb + tile_var, stone_bevel.rgb, bevel_hi * 0.75);
	col = mix(col, stone_base.rgb * 0.35, mortar);
	col *= mix(vec3(1.0), biome_tint_color, 0.22);

	// Traveling energy pulse along world diagonal
	float wave = 0.62 + 0.38 * sin(TIME * pulse_speed + (v_world_pos.x + v_world_pos.z) * 0.55);
	float em_mul = is_mobile_tier ? (rune_intensity * 0.8) : rune_intensity;

	ALBEDO = mix(col, rune_color.rgb * 0.45, rune_mask);
	METALLIC = mix(0.28, 0.12, mortar);
	ROUGHNESS = mix(0.46, 0.18, rune_mask);
	EMISSION = rune_color.rgb * rune_mask * wave * em_mul;
}
