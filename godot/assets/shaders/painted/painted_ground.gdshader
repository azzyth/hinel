shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Irregular brush-painted flagstones with moss (or snow / ash) in the seams.
#include "res://assets/shaders/painted/painted_common.gdshaderinc"

uniform vec3 stone_a : source_color = vec3(0.56, 0.47, 0.38);
uniform vec3 stone_b : source_color = vec3(0.38, 0.33, 0.34);
uniform vec3 seam_color : source_color = vec3(0.20, 0.38, 0.18);
uniform float seam_glow = 0.0;
uniform float tile = 1.15;
varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 uv = abs(wnormal.y) > 0.5 ? wpos.xz : vec2(wpos.x + wpos.z, wpos.y * 1.7);
	vec2 p = uv / tile + vec2(p_noise(uv * 1.7), p_noise(uv * 1.7 + 7.0)) * 0.22;
	vec2 i = floor(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 pt = c + vec2(p_hash(c), p_hash(c + 31.0));
			float d = length(p - pt);
			if (d < d1) { d2 = d1; d1 = d; id = p_hash(c + 5.0); }
			else if (d < d2) { d2 = d; }
		}
	}
	float seam = 1.0 - smoothstep(0.02, 0.09, d2 - d1);
	float stroke = p_fbm(uv * vec2(2.2, 5.5));
	vec3 col = mix(stone_b, stone_a, clamp(id * 0.8 + (stroke - 0.5) * 0.9 + 0.1, 0.0, 1.0));
	col += vec3(0.07) * smoothstep(0.35, 0.12, d1);
	float moss = max(seam * 0.6, smoothstep(0.62, 0.74, p_fbm(uv * 0.55 + 3.0)) * 0.8);
	col = mix(col, seam_color * (0.75 + 0.6 * stroke), moss);
	ALBEDO = col;
	EMISSION = seam_color * seam * seam_glow * 0.5;
	ROUGHNESS = 1.0;
}
