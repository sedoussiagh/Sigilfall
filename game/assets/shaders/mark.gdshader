shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Marks on the tiles. A filled tile is light in the middle, so the ground shows, with a bright rounded edge;
// lines stay as they are. Both breathe a little, in a wave across the board.

uniform vec4 color : source_color = vec4(1.0);
// 0: filled tile (a plane with UVs), 1: lines.
uniform int style = 0;
// How much it breathes: 0 = still.
uniform float pulse = 0.0;
// How much the middle of a filled tile covers the ground.
uniform float fill = 0.55;

varying vec3 tile;

void vertex() {
	tile = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	float wave = 1.0 + pulse * sin(TIME * 2.6 - (tile.x + tile.z) * 0.8);
	float alpha = color.a * wave;
	vec3 paint = color.rgb;
	if (style == 0) {
		vec2 p = abs(UV * 2.0 - 1.0);
		float round_ = 0.24;
		vec2 corner = p - vec2(1.0 - round_);
		float edge = length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - round_;
		float soft = fwidth(edge) * 1.5 + 0.004;
		float inside = 1.0 - smoothstep(-soft, 0.0, edge);
		float rim = smoothstep(-0.22, -0.03, edge);
		// A thin dark line on the very edge: the mark reads on light ground (tactical view, snow) as on dark.
		float contour = smoothstep(-0.07, -0.035, edge);
		alpha = min(1.0, alpha * inside * (fill + 0.6 * rim) + inside * contour * 0.35);
		paint = mix(paint, min(paint * 1.3 + 0.08, vec3(1.0)), rim * 0.6);
		paint = mix(paint, paint * 0.35, contour);
	}
	ALBEDO = paint;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
