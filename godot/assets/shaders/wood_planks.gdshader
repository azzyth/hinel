shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Procedural Steampunk Workshop Wood Planks with grain, roughness contrast, and baked perimeter AO.
global uniform bool is_mobile_tier;

uniform vec3 wood_dark : source_color = vec3(0.14, 0.09, 0.055);
uniform vec3 wood_mid : source_color = vec3(0.27, 0.18, 0.11);
uniform vec3 wood_light : source_color = vec3(0.38, 0.25, 0.15);
uniform vec2 room_half_extents = vec2(7.5, 5.0);
uniform float plank_rows = 18.0;
uniform float plank_cols = 4.5;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float row_id = floor(p.y * (plank_rows / 10.0));
	float row_uv = fract(p.y * (plank_rows / 10.0));
	float stagger = hash21(vec2(row_id, 13.7)) * 3.0;
	float col_id = floor((p.x + stagger) * (plank_cols / 14.0));
	float col_uv = fract((p.x + stagger) * (plank_cols / 14.0));

	float plank_seed = hash21(vec2(row_id, col_id));
	float grain = is_mobile_tier ? plank_seed : value_noise(vec2(p.x * 1.6 + plank_seed * 12.0, p.y * 16.0 + plank_seed * 7.0));
	float fine_grain = is_mobile_tier ? 0.5 : value_noise(vec2(p.x * 5.0, p.y * 42.0 + plank_seed * 20.0));
	float rings = sin((p.y * 14.0 + grain * 3.5 + plank_seed * 6.28) * 1.8) * 0.5 + 0.5;

	float seam_h = smoothstep(0.0, 0.055, row_uv) * smoothstep(0.0, 0.055, 1.0 - row_uv);
	float seam_v = smoothstep(0.0, 0.022, col_uv) * smoothstep(0.0, 0.022, 1.0 - col_uv);
	float seam = seam_h * seam_v;

	vec3 base_col = mix(wood_dark, wood_mid, 0.35 + plank_seed * 0.55);
	base_col = mix(base_col, wood_light, rings * 0.35 + fine_grain * 0.22);
	base_col *= mix(0.28, 1.0, seam);

	// Subtle baked corner & perimeter wall AO
	vec2 norm_pos = abs(p) / max(room_half_extents, vec2(1.0));
	float edge_x = smoothstep(0.62, 1.02, norm_pos.x);
	float edge_z = smoothstep(0.58, 1.02, norm_pos.y);
	float corner_ao = 1.0 - clamp(edge_x * 0.42 + edge_z * 0.42 + edge_x * edge_z * 0.25, 0.0, 0.68);

	ALBEDO = base_col * corner_ao;
	ROUGHNESS = mix(0.92, clamp(0.46 + (1.0 - fine_grain) * 0.26 + plank_seed * 0.12, 0.38, 0.85), seam);
	METALLIC = 0.04;
	AO = corner_ao * mix(0.5, 1.0, seam);
}
