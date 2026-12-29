shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Surreal Inverted Mind Realm Slate Floor with glowing chalk-equation grid and violet edge cracks.
global uniform bool is_mobile_tier;

uniform vec3 slate_dark : source_color = vec3(0.075, 0.045, 0.125);
uniform vec3 slate_mid : source_color = vec3(0.14, 0.085, 0.22);
uniform vec3 grid_teal : source_color = vec3(0.25, 0.78, 0.65);
uniform vec3 crack_violet : source_color = vec3(0.68, 0.24, 0.88);

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.1);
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
	vec2 p = world_pos.xz;
	float n = is_mobile_tier ? 0.45 : noise2(p * 1.4);
	float fine = is_mobile_tier ? 0.5 : noise2(p * 6.0);

	vec2 g = abs(fract(p * 0.5 - 0.5) - 0.5);
	float major_line = 1.0 - smoothstep(0.0, 0.028, min(g.x, g.y));
	vec2 sg = abs(fract(p * 2.0 - 0.5) - 0.5);
	float sub_line = is_mobile_tier ? 0.0 : (1.0 - smoothstep(0.0, 0.025, min(sg.x, sg.y))) * 0.3;

	float crack = is_mobile_tier ? 0.0 : smoothstep(0.76, 0.84, noise2(p * 0.7 + vec2(n * 1.5, -n)));
	float pulse = 0.75 + 0.25 * sin(TIME * 1.8 + p.x * 0.4 + p.y * 0.3);

	ALBEDO = mix(slate_dark, slate_mid, n * 0.65 + fine * 0.35);
	ROUGHNESS = clamp(0.45 + (1.0 - fine) * 0.35, 0.3, 0.88);
	METALLIC = 0.18;
	EMISSION = (grid_teal * (major_line * 0.65 + sub_line) + crack_violet * crack * 0.85) * pulse;
}
