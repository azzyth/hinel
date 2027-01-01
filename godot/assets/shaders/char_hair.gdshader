shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Layered alpha cards: one shared strand texture, tinted with the character's hair colour.

uniform sampler2D strands : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.4, 0.25, 0.15);
uniform float fill_light : hint_range(0.0, 0.5) = 0.07;
uniform float flash_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 1.0, 1.0);

void fragment() {
	vec4 t = texture(strands, UV);
	vec3 base = tint * (t.r * 1.25);
	ALBEDO = mix(base, flash_color, flash_mix);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.45;
	ANISOTROPY = 0.7;
	ANISOTROPY_FLOW = vec2(0.0, 1.0);
	EMISSION = base * fill_light + flash_color * flash_mix * 0.75;
}
