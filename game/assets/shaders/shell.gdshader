shader_type spatial;
render_mode unshaded, shadows_disabled;
// Outline of the models made in Blender: a larger copy, inside out, already in the mesh.

uniform vec4 color : source_color = vec4(0.07, 0.06, 0.1, 1.0);

void fragment() {
	ALBEDO = color.rgb;
}
