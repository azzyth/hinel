shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Volumetric Diagonal God-Ray Shaft Shader (Indivisible sunbeam & workshop light shaft style).
// Uses soft depth intersection on PC GPU (Forward+) and fast fake additive beams on Mobile tiers.

global uniform bool is_mobile_tier;
global uniform float global_wind_strength;

uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;

uniform vec4 ray_color : source_color = vec4(1.0, 0.89, 0.60, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.34;
uniform float softness : hint_range(0.2, 4.0) = 1.6;
uniform float caustic_speed : hint_range(0.0, 2.0) = 0.22;
uniform float dust_shimmer : hint_range(0.0, 1.0) = 0.35;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

void fragment() {
	// Horizontal soft beam profile & vertical fade at top/bottom
	float edge_x = 1.0 - abs(UV.x * 2.0 - 1.0);
	edge_x = pow(clamp(edge_x, 0.0, 1.0), 1.65);

	float fade_top = smoothstep(0.0, 0.22, UV.y);
	float fade_bot = smoothstep(1.0, 0.55, UV.y);
	float vertical = fade_top * fade_bot;

	// Grazing-angle fade so crossed planes stay smooth without sharp slices
	float view_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.65);

	// Scrolling light streaks & dust shimmer inside beam
	float t = TIME * caustic_speed * (1.0 + global_wind_strength * 0.25);
	float streak = 0.72 + 0.28 * sin(UV.x * 16.0 + t * 2.2) * cos(UV.x * 7.0 - t * 1.1);
	float dust = 1.0;
	if (!is_mobile_tier) {
		float n = vnoise(vec2(UV.x * 8.0 + t * 0.6, UV.y * 5.0 - t * 1.4));
		dust = mix(1.0, 0.65 + n * 0.75, dust_shimmer);
	}

	// Soft depth-buffer floor/wall intersection on PC GPU (skipped on Mobile for speed)
	float depth_fade = 1.0;
	if (!is_mobile_tier) {
		float raw_d = texture(depth_tex, SCREEN_UV).x;
		vec4 upos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw_d, 1.0);
		float scene_z = -upos.z / max(0.0001, upos.w);
		float frag_z = -VERTEX.z;
		depth_fade = clamp((scene_z - frag_z) / max(0.1, softness), 0.0, 1.0);
	}

	float alpha = edge_x * vertical * view_fade * streak * dust * depth_fade * opacity;
	ALBEDO = ray_color.rgb * alpha * 1.35;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
