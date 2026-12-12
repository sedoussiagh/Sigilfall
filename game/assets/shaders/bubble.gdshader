shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Shield: only the edge of the sphere is visible, so the hero stays readable.

uniform vec4 color : source_color = vec4(0.56, 0.83, 1.0, 1.0);

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = color.rgb;
	ALPHA = 0.05 + 0.75 * smoothstep(0.45, 1.0, edge);
}
