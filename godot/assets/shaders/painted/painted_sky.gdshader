shader_type sky;
// Soft brush-painted sky with banded cumulus near the horizon.
#include "res://assets/shaders/painted/painted_common.gdshaderinc"

uniform vec3 top_color : source_color = vec3(0.35, 0.62, 0.82);
uniform vec3 horizon_color : source_color = vec3(0.86, 0.93, 0.86);
uniform vec3 ground_color : source_color = vec3(0.30, 0.42, 0.40);
uniform vec3 cloud_color : source_color = vec3(0.99, 0.97, 0.92);
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.6;
uniform float stars : hint_range(0.0, 1.0) = 0.0;

void sky() {
	float y = EYEDIR.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(0.0, 0.35, y));
	col = mix(col, ground_color, smoothstep(0.0, -0.25, y));
	vec2 c = vec2(atan(EYEDIR.x, -EYEDIR.z) * 5.0 + TIME * 0.006, y * 17.0);
	float n = p_fbm(c) + p_noise(c * 7.0) * 0.08;
	float band = smoothstep(-0.03, 0.04, y) * (1.0 - smoothstep(0.18, 0.5, y));
	float cloud = smoothstep(0.52, 0.60, n) * band * cloud_amount;
	col = mix(col, mix(cloud_color * 0.9, cloud_color, smoothstep(0.58, 0.72, n)), cloud);
	vec2 sc = vec2(atan(EYEDIR.x, -EYEDIR.z), y) * 90.0;
	col += vec3(step(0.985, p_hash(floor(sc))) * smoothstep(0.5, 0.1, length(fract(sc) - 0.5))) * stars;
	COLOR = col;
}
