shader_type spatial;
render_mode unshaded, shadows_disabled;
// Outline of the models made in Blender: a larger copy, inside out, already in the mesh. Gone as soon as the model fades.

uniform vec4 color : source_color = vec4(0.07, 0.06, 0.1, 1.0);
instance uniform float fade : hint_range(0.0, 1.0), instance_index(0) = 1.0;

void fragment() {
	if (fade < 0.95) {
		discard;
	}
	ALBEDO = color.rgb;
}
