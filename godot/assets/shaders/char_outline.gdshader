shader_type spatial;
render_mode cull_front, unshaded;

// Inverted-hull ink outline for the skinned characters (next_pass of char_pbr.gdshader).

uniform float outline_width : hint_range(0.0, 0.05) = 0.0045;
uniform vec3 outline_color : source_color = vec3(0.094, 0.063, 0.078);

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color;
}
