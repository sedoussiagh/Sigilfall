shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
// Soft dark patch on the floor where something stands: the sun's shadow doesn't reach under it,
// this does, so heroes and stones sit on the board instead of floating over it. Drawn on a plane with UVs.

uniform float strength : hint_range(0.0, 1.0) = 0.45;
// 0 = round (heroes, barrels), 1 = square with round corners (blocks).
uniform float square : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = abs(UV - vec2(0.5)) * 2.0;
	float boxy = length(max(p - vec2(0.45), 0.0)) + 0.45;
	float d = mix(length(p), boxy, square);
	ALBEDO = vec3(0.0);
	ALPHA = strength * (1.0 - smoothstep(0.35, 1.0, d)) * COLOR.a;
}
