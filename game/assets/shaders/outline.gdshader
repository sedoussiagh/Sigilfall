shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// Dark outline: the mesh, slightly larger, seen from inside. Grows from the center so that
// boxes stay closed at the corners: use it on convex, centered meshes.

uniform vec4 color : source_color = vec4(0.07, 0.06, 0.1, 1.0);
uniform float width = 0.022;
instance uniform float fade : hint_range(0.0, 1.0), instance_index(0) = 1.0;

void vertex() {
	VERTEX += normalize(VERTEX + vec3(0.0001)) * width;
}

void fragment() {
	if (fade < 0.95) {
		discard;
	}
	ALBEDO = color.rgb;
}
