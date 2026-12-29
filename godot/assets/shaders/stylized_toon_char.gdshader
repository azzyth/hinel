shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Stylized 3-step quantized cel-shading character shader for HINEL.
// PC Tier: cold purple core shadows (#2B1E33), screen-space halftone/cross-hatching
// inside core shadow, sharp Fresnel rim light, and optional 10 FPS vertex boil.
// Mobile Tier (`is_mobile_tier = true`): fast 3-step toon + lightweight Fresnel rim,
// skipping vertex boil and screen-space halftone math.

global uniform bool is_mobile_tier;

uniform vec3 albedo_color : source_color = vec3(0.85, 0.80, 0.75);
uniform bool use_albedo_tex = false;
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;

uniform vec3 shadow_tint : source_color = vec3(0.169, 0.118, 0.200);
uniform vec3 rim_color : source_color = vec3(0.95, 0.85, 0.65);
uniform float rim_power : hint_range(1.0, 10.0) = 3.4;
uniform float rim_strength : hint_range(0.0, 2.5) = 0.72;

uniform float halftone_scale : hint_range(2.0, 16.0) = 5.5;
uniform float halftone_strength : hint_range(0.0, 0.6) = 0.24;

uniform float vertex_boil : hint_range(0.0, 0.08) = 0.0;

uniform vec3 emission_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;

uniform float flash_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 1.0, 1.0);

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx) * 2.0 - 1.0;
}

void vertex() {
	if (!is_mobile_tier && vertex_boil > 0.0001) {
		float qtime = floor(TIME * 10.0);
		vec3 qpos = floor(VERTEX * 128.0 + 0.5);
		vec3 jitter = hash33(qpos + vec3(qtime * 1.37, qtime * 2.91, qtime * 0.73));
		VERTEX += jitter * vertex_boil;
	}
}

void fragment() {
	vec3 base_col = albedo_color;
	if (use_albedo_tex) {
		vec4 tex_col = texture(albedo_tex, UV);
		base_col = mix(base_col, tex_col.rgb, tex_col.a);
	}
	ALBEDO = mix(base_col, flash_color, flash_mix);
	ROUGHNESS = 0.85;
	METALLIC = 0.0;
	SPECULAR = 0.15;
	EMISSION = emission_color * emission_energy + flash_color * flash_mix * 0.75;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = ndl * ATTENUATION;

	// 3-step quantized cel-shading: Core Shadow -> Base Tone -> Highlight
	float mid_band = smoothstep(0.05, 0.09, lit);
	float hi_band = smoothstep(0.54, 0.58, lit);
	float core_mask = 1.0 - mid_band;

	// PC Tier: Rotated 45-deg screen-space halftone dots + subtle cross-hatch ONLY inside Core Shadow.
	// Mobile Tier: Skip screen-space halftone math for fast 3-step cel shading.
	float shadow_pattern = 1.0;
	if (!is_mobile_tier) {
		vec2 fc = FRAGCOORD.xy / halftone_scale;
		vec2 rot_fc = vec2(fc.x * 0.70710678 - fc.y * 0.70710678, fc.x * 0.70710678 + fc.y * 0.70710678);
		vec2 cell = fract(rot_fc) - 0.5;
		float dot_mask = 1.0 - smoothstep(0.20, 0.29, length(cell));
		float hatch_line = 1.0 - smoothstep(0.07, 0.13, abs(cell.y));
		float pattern = max(dot_mask * 0.78, hatch_line * 0.42);
		shadow_pattern = 1.0 - pattern * halftone_strength * core_mask;
	}

	// Cold purple core-shadow tone, clean mid-tone, bright highlight step
	vec3 shadow_col = shadow_tint * shadow_pattern * 0.62;
	vec3 band_tone = mix(shadow_col, vec3(0.92), mid_band);
	band_tone = mix(band_tone, vec3(1.22), hi_band);

	vec3 light_contrib = (LIGHT_COLOR / PI) * ATTENUATION;
	DIFFUSE_LIGHT += band_tone * light_contrib;

	// Subtle cool-purple shadow tint lift in core shadow so dark fabrics still read halftone
	SPECULAR_LIGHT += shadow_tint * core_mask * shadow_pattern * 0.055 * light_contrib;

	// Sharp Fresnel silhouette rim light modulated by room LIGHT_COLOR
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float rim_step = smoothstep(0.30, 0.46, fresnel);
	float rim_light_mask = smoothstep(-0.25, 0.25, ndl) * ATTENUATION;
	vec3 clamped_light = clamp(LIGHT_COLOR / PI, vec3(0.0), vec3(1.8));
	SPECULAR_LIGHT += rim_color * rim_step * rim_strength * rim_light_mask * clamped_light;
}
