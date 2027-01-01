shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Still lake / cloud sea behind each map, with painted reflection streaks.
#include "res://assets/shaders/painted/painted_common.gdshaderinc"

uniform vec3 near_color : source_color = vec3(0.16, 0.40, 0.44);
uniform vec3 far_color : source_color = vec3(0.72, 0.88, 0.86);
uniform vec3 glint_color : source_color = vec3(0.95, 1.0, 0.95);
uniform float cloud_sea : hint_range(0.0, 1.0) = 0.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far_t = smoothstep(-6.0, -46.0, wpos.z);
	vec3 col = mix(near_color, far_color, far_t);
	if (cloud_sea > 0.5) {
		float n = p_fbm(wpos.xz * vec2(0.16, 0.34) + vec2(TIME * 0.06, 0.0));
		col = mix(col, glint_color, smoothstep(0.45, 0.72, n) * 0.85);
	} else {
		float wave = p_noise(vec2(wpos.x * 0.55 + sin(TIME * 0.4 + wpos.z) * 0.3, wpos.z * 3.2));
		col = mix(col, glint_color, smoothstep(0.72, 0.86, wave) * 0.55);
		col *= 0.9 + 0.2 * p_fbm(wpos.xz * vec2(0.22, 0.08));
	}
	ALBEDO = col;
}
