shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// One parallax scenery card. The silhouette is painted procedurally, no textures.
// kind: 0 mountains, 1 treeline, 2 brass-domed ruins, 3 rooftops, 4 harbor, 5 forge, 6 floating shards, 7 cliffs with falls
#include "res://assets/shaders/painted/painted_common.gdshaderinc"

uniform int kind = 0;
uniform vec3 lit_color : source_color = vec3(0.4, 0.6, 0.45);
uniform vec3 shade_color : source_color = vec3(0.16, 0.3, 0.3);
uniform vec3 haze_color : source_color = vec3(0.8, 0.9, 0.88);
uniform vec3 accent_color : source_color = vec3(1.0, 0.75, 0.35);
uniform float haze : hint_range(0.0, 1.0) = 0.2;
uniform float seed = 1.0;
uniform vec2 card_size = vec2(60.0, 6.0);

// returns x = coverage, y = local light (0 shade .. 1 lit), z = accent glow
vec3 silhouette(float x, float y, float h) {
	float wob = (p_noise(vec2(x, y) * 2.6) - 0.5) * 0.28;
	if (kind == 0) {
		float ridge = h * (0.35 + 0.55 * p_fbm(vec2(x * 0.11 + seed, seed)) + 0.08 * p_noise(vec2(x * 0.9, seed)));
		float facet = p_fbm(vec2(x * 0.35 - y * 0.22, seed * 3.0));
		return vec3(step(y, ridge), smoothstep(0.35, 0.68, facet), 0.0);
	}
	if (kind == 1) {
		float cover = step(y, h * 0.30 + wob);
		float light = 0.15;
		float cw = 2.2;
		float i = floor(x / cw);
		for (int k = -2; k <= 2; k++) {
			float c = i + float(k);
			for (int j = 0; j < 3; j++) {
				vec2 r = vec2(p_hash(vec2(c, seed + float(j))), p_hash(vec2(c + 17.0, seed + float(j))));
				vec2 ctr = vec2((c + r.x) * cw, h * (0.28 + 0.44 * r.y) - float(j) * 0.35);
				float rad = 0.7 + 0.8 * p_hash(vec2(c * 3.0, seed + float(j)));
				vec2 d = vec2(x, y) - ctr;
				if (length(d) + wob * 1.5 < rad) {
					cover = 1.0;
					light = max(light, smoothstep(-0.25, 0.75, (d.y - d.x * 0.45) / rad));
				}
			}
		}
		return vec3(cover, light, 0.0);
	}
	if (kind == 2) {
		float cw = 5.5;
		float i = floor(x / cw);
		float fx = x - (i + 0.5) * cw;
		float wall = h * (0.16 + 0.06 * step(0.5, fract(x * 0.9)));
		float cover = step(y, wall + wob * 0.3);
		float glow = 0.0;
		float r = p_hash(vec2(i, seed));
		if (r > 0.25) {
			float top = h * (0.45 + 0.3 * r);
			float tier = floor(clamp(y / top, 0.0, 0.999) * 4.0);
			float half_w = 1.35 - tier * 0.23;
			cover = max(cover, step(y, top) * step(abs(fx), half_w));
			cover = max(cover, step(y, top + 0.12) * step(abs(fx), half_w * 0.5 + 0.1) * step(top - 0.1, y));
			float dome = length(vec2(fx, (y - top) * 1.15));
			cover = max(cover, step(dome, 0.62) * step(top, y));
			cover = max(cover, step(abs(fx), 0.07) * step(y, top + 1.4) * step(top, y));
			glow = step(abs(fx), 0.16) * step(abs(fract(y * 0.75) - 0.5), 0.16) * step(y, top - 0.4) * step(h * 0.2, y);
		}
		return vec3(cover, smoothstep(0.6, -0.9, fx) * 0.8 + 0.1 * p_noise(vec2(x, y) * 3.0), glow);
	}
	if (kind == 3 || kind == 5) {
		float cw = 2.4;
		float i = floor(x / cw);
		float fx = x - (i + 0.5) * cw;
		float r = p_hash(vec2(i, seed));
		float top = h * (0.25 + 0.38 * r);
		float roof = top + (1.15 - abs(fx)) * (kind == 3 ? 0.7 : 0.15);
		float cover = step(y, roof) * step(abs(fx), 1.18);
		cover = max(cover, step(y, h * 0.18));
		float chim_h = top + (kind == 5 ? 2.4 : 1.0);
		float chim = step(abs(fx - 0.55), kind == 5 ? 0.32 : 0.16) * step(y, chim_h) * step(0.35, p_hash(vec2(i + 4.0, seed)));
		cover = max(cover, chim);
		vec2 w = fract(vec2(fx * 1.5, y * 1.1));
		float glow = step(abs(w.x - 0.5), 0.17) * step(abs(w.y - 0.5), 0.22) * step(y, top - 0.25) * step(0.55, p_hash(floor(vec2(x * 1.5 + 3.0, y * 1.1))));
		if (kind == 5) glow = max(glow, chim * step(chim_h - 0.22, y));
		return vec3(cover, smoothstep(0.8, -0.8, fx) * 0.7, glow);
	}
	if (kind == 4) {
		float cw = 4.0;
		float i = floor(x / cw);
		float fx = x - (i + 0.5) * cw;
		float r = p_hash(vec2(i, seed));
		float cover = step(y, h * 0.22 + 0.12 * step(0.5, fract(x * 0.4)));
		float mh = h * (0.55 + 0.35 * r);
		if (r > 0.3) {
			cover = max(cover, step(abs(fx), 0.09) * step(y, mh));
			cover = max(cover, step(abs(y - mh * 0.82), 0.06) * step(abs(fx - 0.35), 1.1));
			float sail = (mh * 0.8 - y) * 0.55;
			cover = max(cover, step(0.1, fx) * step(fx, min(sail, 1.15)) * step(h * 0.28, y) * step(0.62, r));
		}
		return vec3(cover, smoothstep(0.3, -0.3, fx) * 0.6 + 0.2, 0.0);
	}
	if (kind == 6) {
		float cw = 3.6;
		float i = floor(x / cw);
		float cover = 0.0;
		float light = 0.0;
		for (int k = -1; k <= 1; k++) {
			float c = i + float(k);
			vec2 ctr = vec2((c + p_hash(vec2(c, seed))) * cw, h * (0.15 + 0.7 * p_hash(vec2(c + 5.0, seed))));
			float s = 0.5 + 1.1 * p_hash(vec2(c + 9.0, seed));
			vec2 d = (vec2(x, y) - ctr) / s;
			if (abs(d.x) * 1.5 + abs(d.y) * (d.y > 0.0 ? 2.2 : 0.75) + wob < 1.0) {
				cover = 1.0;
				light = smoothstep(-0.2, 0.2, d.x * -1.0 + d.y);
			}
		}
		return vec3(cover, light, 0.0);
	}
	float plateau = h * (0.45 + 0.4 * floor(p_noise(vec2(x * 0.22 + seed, 1.0)) * 4.0) / 4.0) + wob;
	float strata = smoothstep(0.3, 0.7, p_fbm(vec2(x * 0.5, y * 2.4 + seed)));
	float fall = step(abs(fract(x / 9.0 + p_hash(vec2(seed, 2.0))) - 0.5), 0.045) * step(y, plateau - 0.15);
	return vec3(step(y, plateau), strata, fall * (0.55 + 0.45 * p_noise(vec2(x * 14.0, y * 2.0 + TIME * 2.5))));
}

void fragment() {
	float x = UV.x * card_size.x;
	float y = (1.0 - UV.y) * card_size.y;
	vec3 s = silhouette(x, y, card_size.y);
	if (s.x < 0.5) discard;
	float stroke = p_fbm(vec2(x * 3.1 + y * 1.3, y * 6.5) + seed);
	vec3 col = mix(shade_color, lit_color, clamp(s.y * 0.85 + (stroke - 0.5) * 0.7 + 0.08, 0.0, 1.0));
	// rim light where the silhouette meets the sky
	float above = silhouette(x - 0.06, y + 0.14, card_size.y).x;
	col = mix(col, lit_color * 1.25, (1.0 - above) * 0.6);
	col = mix(col, accent_color, s.z);
	float mist = (1.0 - smoothstep(0.0, 0.55, y / card_size.y)) * 0.55;
	col = mix(col, haze_color, clamp(haze + mist * (1.0 - s.z), 0.0, 0.94));
	ALBEDO = col;
}
