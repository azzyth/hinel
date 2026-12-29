shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Aged Steampunk Brick & Plaster Wall with dark wooden baseboard molding and crevice AO.
global uniform bool is_mobile_tier;

uniform vec3 brick_a : source_color = vec3(0.24, 0.13, 0.095);
uniform vec3 brick_b : source_color = vec3(0.18, 0.10, 0.08);
uniform vec3 mortar_col : source_color = vec3(0.09, 0.075, 0.065);
uniform vec3 baseboard_col : source_color = vec3(0.11, 0.075, 0.05);
uniform float baseboard_height = 0.85;
uniform float brick_scale = 2.6;

varying vec3 world_pos;
varying vec3 world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Project along dominant wall horizontal axis so both N/S and E/W walls tile cleanly.
	float horiz = abs(world_norm.x) > 0.5 ? world_pos.z : world_pos.x;
	float vert = world_pos.y;

	float grime = is_mobile_tier ? 0.5 : noise2(vec2(horiz * 0.9, vert * 0.9));
	float micro = is_mobile_tier ? 0.5 : noise2(vec2(horiz * 7.5, vert * 7.5));

	if (vert < baseboard_height) {
		float panel = smoothstep(0.0, 0.06, fract(horiz * 0.8)) * smoothstep(0.0, 0.06, 1.0 - fract(horiz * 0.8));
		float cap_trim = smoothstep(baseboard_height - 0.12, baseboard_height - 0.02, vert);
		vec3 col = mix(baseboard_col * 0.85, baseboard_col * 1.35, panel * 0.5 + cap_trim * 0.5);
		col *= (0.85 + 0.25 * micro);
		ALBEDO = col;
		ROUGHNESS = mix(0.62, 0.42, cap_trim);
		METALLIC = 0.08;
	} else {
		vec2 bp = vec2(horiz * brick_scale * 0.55, vert * brick_scale);
		float row = floor(bp.y);
		bp.x += mod(row, 2.0) * 0.5;
		vec2 cell = floor(bp);
		vec2 f = fract(bp);

		float b_seed = hash21(cell);
		float mortar_x = smoothstep(0.0, 0.07, f.x) * smoothstep(0.0, 0.07, 1.0 - f.x);
		float mortar_y = smoothstep(0.0, 0.11, f.y) * smoothstep(0.0, 0.11, 1.0 - f.y);
		float is_brick = mortar_x * mortar_y;

		vec3 b_col = mix(brick_a, brick_b, b_seed);
		b_col *= (0.78 + 0.34 * micro);
		// Subtle soot gradient near ceiling & bottom molding
		float soot = mix(0.74, 1.0, smoothstep(baseboard_height, baseboard_height + 0.7, vert));
		float top_ao = mix(1.0, 0.65, smoothstep(3.6, 5.0, vert));
		vec3 col = mix(mortar_col, b_col, is_brick) * (0.82 + 0.25 * grime) * soot * top_ao;

		ALBEDO = col;
		ROUGHNESS = mix(0.95, 0.72 + (1.0 - micro) * 0.2, is_brick);
		METALLIC = 0.05;
		AO = mix(0.45, 1.0, is_brick) * soot;
	}
}
