shader_type sky;

// Pusat Frontal — Real-Time Animated Cosmic Singularity Vortex Sky Shader.
// Swirls deep obsidian (#090312), violet (#5C1B87), and electric magenta (#EA4CFF) plasma arms
// overhead while keeping a crisp HINEL-0 teal counter-glow along the lower horizon.

global uniform float global_wind_strength;
global uniform bool is_mobile_tier;

uniform vec3 core_obsidian : source_color = vec3(0.035, 0.012, 0.071);
uniform vec3 swirl_violet : source_color = vec3(0.361, 0.106, 0.529);
uniform vec3 arm_magenta : source_color = vec3(0.918, 0.298, 1.0);
uniform vec3 horizon_teal : source_color = vec3(0.247, 0.749, 0.624);
uniform float spin_speed : hint_range(0.05, 2.0) = 0.42;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.19);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	// Project upper hemisphere around the cosmic vortex eye slightly north of zenith
	vec3 eye_dir = normalize(vec3(0.08, 0.76, -0.64));
	float align = clamp(dot(dir, eye_dir), -1.0, 1.0);

	// Tangent basis around vortex eye
	vec3 right_v = normalize(cross(vec3(0.0, 1.0, 0.0), eye_dir));
	vec3 up_v = cross(eye_dir, right_v);
	vec2 plane = vec2(dot(dir, right_v), dot(dir, up_v));
	float rad = length(plane);
	float ang = atan(plane.y, plane.x);

	float t = TIME * spin_speed * (1.0 + global_wind_strength * 0.18);
	float twist = ang + (2.6 / (rad + 0.22)) - t * 1.4;
	float arms = sin(twist * 3.0) * 0.5 + 0.5;
	float fine_arms = is_mobile_tier ? arms : (sin(twist * 6.0 + rad * 5.0 - t * 2.1) * 0.5 + 0.5);

	float vortex_mask = smoothstep(-0.15, 0.85, align);
	float event_horizon = smoothstep(0.11, 0.24, rad);
	float rim_ring = smoothstep(0.28, 0.16, rad) * smoothstep(0.06, 0.15, rad);

	vec3 col = mix(core_obsidian, swirl_violet, clamp(arms * 0.75 * vortex_mask, 0.0, 1.0));
	col = mix(col, arm_magenta, clamp(pow(arms * fine_arms, 1.6) * vortex_mask * 0.85, 0.0, 1.0));
	col += arm_magenta * rim_ring * 1.45;
	col *= mix(0.08, 1.0, event_horizon);

	// Subtle distant starfield in outer void (PC GPU full, simplified on Mobile)
	if (!is_mobile_tier && rad > 0.28) {
		vec2 star_uv = floor(dir.xz / max(0.25, abs(dir.y) + 0.25) * 42.0);
		float s = step(0.986, hash21(star_uv));
		col += vec3(0.85, 0.75, 1.0) * s * 0.65 * smoothstep(0.0, 0.4, dir.y);
	}

	// Lower horizon HINEL-0 teal counter-glow
	float horiz = exp(-abs(dir.y) * 6.5);
	col += horizon_teal * horiz * 0.28;
	col = mix(core_obsidian * 0.6, col, smoothstep(-0.35, 0.08, dir.y));

	COLOR = col;
}
