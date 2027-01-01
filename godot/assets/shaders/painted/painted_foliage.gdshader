shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Alpha-cut painted plants. shape: 0 grass tuft, 1 leaf clump, 2 flowering tuft, 3 hanging vine
#include "res://assets/shaders/painted/painted_common.gdshaderinc"

global uniform vec2 global_wind_dir;
global uniform float global_wind_strength;

uniform int shape = 0;
uniform vec3 color_base : source_color = vec3(0.07, 0.26, 0.17);
uniform vec3 color_tip : source_color = vec3(0.45, 0.72, 0.26);
uniform vec3 color_flower : source_color = vec3(0.98, 0.62, 0.55);
uniform float sway = 0.14;
varying float v_seed;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_seed = p_hash(floor(MODEL_MATRIX[3].xz * 3.7));
	float pin = shape == 3 ? UV.y : 1.0 - UV.y;
	float wave = sin(TIME * 1.8 + w.x * 0.6 + w.z * 0.45);
	vec2 d = global_wind_dir * (0.35 + 0.65 * wave) * global_wind_strength * sway * pin * pin;
	VERTEX.x += d.x;
	VERTEX.z += d.y;
}

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float cover = 0.0;
	float tone = p.y;
	float petal = 0.0;
	if (shape == 0 || shape == 2) {
		for (int k = 0; k < 7; k++) {
			float r = p_hash(vec2(float(k), v_seed * 31.0));
			float base = 0.2 + float(k) * 0.1;
			float len = (0.45 + 0.5 * r) * (1.0 - 1.8 * (base - 0.5) * (base - 0.5));
			float t = p.y / len;
			float cx = base + (float(k) - 3.0) * 0.06 * t * t + (r - 0.5) * 0.12 * t;
			if (t < 1.0 && abs(p.x - cx) < 0.045 * (1.0 - t * t)) {
				cover = 1.0;
				tone = t * (0.65 + 0.5 * r);
			}
			if (shape == 2 && k % 2 == 0) {
				vec2 q = p - vec2(base + (float(k) - 3.0) * 0.06, len);
				float a = atan(q.y, q.x);
				if (length(q) < 0.06 + 0.02 * cos(a * 5.0)) {
					cover = 1.0;
					petal = 1.0;
				}
			}
		}
	} else if (shape == 1) {
		for (int k = 0; k < 18; k++) {
			float r = p_hash(vec2(float(k), v_seed * 13.0));
			float r2 = p_hash(vec2(float(k) + 40.0, v_seed * 7.0));
			float a = float(k) * 2.4;
			float rad = 0.36 * sqrt(float(k) / 18.0);
			vec2 q = p - vec2(0.5 + cos(a) * rad, 0.5 + sin(a) * rad);
			float ang = a + (r - 0.5) * 1.6;
			q = vec2(q.x * cos(ang) + q.y * sin(ang), -q.x * sin(ang) + q.y * cos(ang));
			if (pow(q.x / 0.15, 2.0) + pow(q.y / 0.075, 2.0) < 1.0) {
				cover = 1.0;
				tone = clamp(p.y * 0.9 + (r2 - 0.5) * 0.65 - q.y * 2.0, 0.0, 1.0);
			}
		}
	} else {
		float cx = 0.5 + 0.16 * sin(UV.y * 9.0 + v_seed * 6.0);
		cover = step(abs(UV.x - cx), 0.03);
		float leaf = fract(UV.y * 9.0);
		float side = mod(floor(UV.y * 9.0), 2.0) * 2.0 - 1.0;
		vec2 q = vec2((UV.x - cx - side * 0.16) / 0.18, (leaf - 0.5) / 0.38);
		cover = max(cover, step(dot(q, q), 1.0));
		tone = 1.0 - UV.y * 0.6;
	}
	if (cover < 0.5) discard;
	vec3 col = mix(color_base, color_tip, clamp(tone, 0.0, 1.0));
	col *= 0.86 + 0.28 * p_noise(p * vec2(9.0, 14.0) + v_seed);
	col = mix(col, color_flower, petal);
	ALBEDO = col;
	EMISSION = col * 0.18;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.15, 0.85, 0.5, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
