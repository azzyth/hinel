shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// PBR character material: one texture atlas per character (albedo, baked tangent-space normal,
// ORM, and a mask with R = skin (backlight bleed), G = unused, B = emissive).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap;
uniform sampler2D mask_tex : hint_default_black, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_tint : source_color = vec3(1.0);
uniform float emission_boost = 2.0;
uniform float fill_light : hint_range(0.0, 0.5) = 0.07;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.22;
uniform float flash_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 1.0, 1.0);

global uniform bool is_mobile_tier;

uniform float halftone_strength : hint_range(0.0, 0.4) = 0.14;

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb * tint;
	vec3 orm = texture(orm_tex, UV).rgb;
	vec3 mask = texture(mask_tex, UV).rgb;
	// Subtle comic Ben-Day halftone dot accent in mid-dark recesses (PC tier)
	if (!is_mobile_tier && halftone_strength > 0.001) {
		float shadow_band = smoothstep(0.65, 0.18, orm.r);
		if (shadow_band > 0.05) {
			vec2 rot_p = vec2(FRAGCOORD.x + FRAGCOORD.y, FRAGCOORD.x - FRAGCOORD.y) * 0.24;
			vec2 cell = fract(rot_p) - 0.5;
			float dot_mask = 1.0 - step(0.32 * shadow_band, length(cell));
			base = mix(base, base * vec3(0.76, 0.72, 0.84), dot_mask * halftone_strength);
		}
	}
	ALBEDO = mix(base, flash_color, flash_mix);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	AO = orm.r;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = orm.g;
	METALLIC = orm.b * 0.75;
	SPECULAR = 0.4;
	// skin light bleed (screen-space SSS_STRENGTH stalls together with the outline pass and is Forward+ only)
	BACKLIGHT = vec3(0.42, 0.14, 0.09) * mask.r;
	RIM = rim_amount;
	RIM_TINT = 0.6;
	EMISSION = base * emission_tint * mask.b * emission_boost + base * fill_light + flash_color * flash_mix * 0.75;
}
