// Shared value-noise helpers for HINEL's original hand-painted look.
float p_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float p_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(p_hash(i), p_hash(i + vec2(1.0, 0.0)), u.x),
		mix(p_hash(i + vec2(0.0, 1.0)), p_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float p_fbm(vec2 p) {
	return p_noise(p) * 0.55 + p_noise(p * 2.13 + 5.2) * 0.29 + p_noise(p * 4.41 + 9.1) * 0.16;
}
