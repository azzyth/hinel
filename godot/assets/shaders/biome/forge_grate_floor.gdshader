shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// Benteng Besi — Forged Iron Grating Floor over Glowing Molten Furnace Trenches.
// Combines dark riveted iron plates with incandescent magma channels (#FF5428) flickering below
// and crisp cold specular highlights from patrolling security searchlights.

global uniform float global_wind_strength;
global uniform vec3 biome_tint_color;
global uniform bool is_mobile_tier;

uniform vec4 iron_dark : source_color = vec4(0.11, 0.10, 0.11, 1.0);
uniform vec4 iron_plate : source_color = vec4(0.19, 0.18, 0.19, 1.0);
uniform vec3 magma_hot : source_color = vec3(1.0, 0.36, 0.12);
uniform vec3 magma_core : source_color = vec3(1.0, 0.72, 0.24);
uniform float backprop_progress : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 31.17);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	vec2 grid = fract(p * 1.25);
	float seam = 1.0 - smoothstep(0.03, 0.08, min(min(grid.x, 1.0 - grid.x), min(grid.y, 1.0 - grid.y)));

	// Iron grate slits running across molten furnace trenches at z = -4.2 and z = +4.6
	float trench_a = smoothstep(1.35, 0.35, abs(p.y + 4.2));
	float trench_b = smoothstep(1.35, 0.35, abs(p.y - 4.6));
	float trench_mask = max(trench_a, trench_b);
	float bar = smoothstep(0.22, 0.34, abs(fract(p.x * 3.5) - 0.5));
	float grate_slot = trench_mask * (1.0 - bar);

	// Flickering molten heat pulse underneath grates
	float heat_wave = vnoise(p * 0.65 + vec2(0.0, -TIME * 0.45));
	float flicker = 0.72 + 0.28 * sin(TIME * 3.8 + heat_wave * 6.0);
	vec3 magma = mix(magma_hot, magma_core, clamp(heat_wave * flicker, 0.0, 1.0));

	// Backpropagation teal-gold conduit vein along center corridor lighting up as layers activate!
	float vein = smoothstep(0.32, 0.05, abs(p.y)) * backprop_progress;
	float flow = 0.65 + 0.35 * sin(p.x * 1.4 + TIME * 4.5); // flows RIGHT -> LEFT (backward!)
	vec3 vein_col = vec3(0.247, 0.88, 0.76) * vein * flow * 2.2;

	float plate_var = (hash21(floor(p * 1.25)) - 0.5) * 0.06;
	vec3 iron = mix(iron_plate.rgb + plate_var, iron_dark.rgb, seam);
	iron *= mix(vec3(1.0), biome_tint_color, 0.22);

	ALBEDO = mix(iron, magma * 0.35, grate_slot);
	METALLIC = mix(0.84, 0.15, grate_slot);
	ROUGHNESS = mix(0.42, 0.22, grate_slot);
	EMISSION = magma * grate_slot * (is_mobile_tier ? 1.55 : 2.2) * flicker + vein_col;
}
