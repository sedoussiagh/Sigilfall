shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Foam around a rock standing in the water, on a square laid on the water (MultiMesh).
// INSTANCE_CUSTOM: x radius of the rock, y half the width of the square. Only the pixels near a rock pay for it.

uniform vec4 color : source_color = vec4(1.0);
uniform float strength = 0.7;
varying vec2 size;
varying float seed;

void vertex() {
	size = INSTANCE_CUSTOM.xy;
	seed = float(INSTANCE_ID);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * size.y;
	float near = length(p) - size.x;
	float ring = 0.08 + 0.05 * sin(atan(p.y, p.x) * 5.0 + TIME * 1.3 + seed);
	ALBEDO = color.rgb;
	ALPHA = strength * (1.0 - smoothstep(ring, ring + 0.05, near)) * smoothstep(-0.3, -0.05, near);
}
