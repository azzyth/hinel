shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

// Inverted-hull dark ink outline shader paired as next_pass on stylized_toon_char.gdshader.
// Shares identical 10 FPS quantized micro vertex boil on PC; skips vertex boil on Mobile tier.

global uniform bool is_mobile_tier;

uniform float outline_width : hint_range(0.0, 0.08) = 0.015;
uniform vec3 outline_color : source_color = vec3(0.094, 0.063, 0.078);
uniform float vertex_boil : hint_range(0.0, 0.08) = 0.0;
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
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = mix(outline_color, flash_color, flash_mix * 0.45);
}
