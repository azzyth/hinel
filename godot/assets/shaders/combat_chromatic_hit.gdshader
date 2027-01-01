shader_type canvas_item;

// Brief edge chromatic aberration hit + ink impact contrast burst for HINEL combat.
// Zero cost when aberration_strength and impact_mix are 0 (node hides automatically).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float aberration_strength : hint_range(0.0, 0.04) = 0.0;
uniform float impact_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec3 impact_accent : source_color = vec3(0.247, 0.78, 0.64);
uniform vec3 impact_gold : source_color = vec3(1.0, 0.85, 0.36);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);
	vec2 dir = dist > 0.001 ? centered / dist : vec2(1.0, 0.0);

	float shift = aberration_strength * (0.35 + dist * 1.35);
	float r = texture(screen_tex, uv + dir * shift).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv - dir * shift).b;
	vec3 col = vec3(r, g, b);

	if (impact_mix > 0.001) {
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		// Comic ink-black / gold / teal 3-tone impact frame
		vec3 ink = vec3(0.03, 0.025, 0.04);
		vec3 poster = luma > 0.62 ? impact_gold : (luma > 0.32 ? impact_accent : ink);
		// Subtle radial comic halftone dots in impact frame
		vec2 cell = floor(FRAGCOORD.xy / 4.0);
		float checker = mod(cell.x + cell.y, 2.0);
		poster = mix(poster, ink, checker * 0.14);
		col = mix(col, poster, impact_mix);
	}

	COLOR = vec4(col, 1.0);
}
