shader_type canvas_item;
// A glass tube filled with liquid, in a metal sleeve.

uniform vec2 size = vec2(100.0, 18.0);
uniform float fill = 1.0;
// What has just been lost, still pale for a moment.
uniform float ghost = 1.0;
uniform vec4 liquid : source_color = vec4(0.83, 0.13, 0.18, 1.0);
uniform vec4 metal : source_color = vec4(0.78, 0.6, 0.32, 1.0);

void fragment() {
	vec2 p = UV * size;
	float radius = size.y * 0.5;
	// Distance to the edge of the tube, rounded at both ends.
	float d = radius - length(vec2(p.x - clamp(p.x, radius, size.x - radius), p.y - radius));
	float sleeve = 2.0;
	float across = clamp((p.y - sleeve) / (size.y - sleeve * 2.0), 0.0, 1.0);
	float bulge = sin(across * PI);
	float along = (p.x - sleeve) / (size.x - sleeve * 2.0);
	vec3 color = vec3(0.07, 0.035, 0.05) * (0.5 + bulge);
	if (along < ghost) {
		color = vec3(1.0, 0.86, 0.72) * (0.35 + 0.5 * bulge);
	}
	float edge = fill + sin(p.y * 0.7 + TIME * 2.5) * 0.8 / size.x;
	if (along < edge && fill > 0.0) {
		float flow = 0.5 + 0.5 * sin(p.x * 0.11 - TIME * 1.3 + sin(p.y * 0.5) * 0.8);
		color = liquid.rgb * (0.42 + 0.75 * bulge + 0.12 * flow);
		color += vec3(0.5, 0.37, 0.32) * (1.0 - smoothstep(0.0, 2.0, abs(along - fill) * size.x));
	}
	color += vec3(0.42) * (1.0 - smoothstep(0.0, 0.11, abs(across - 0.24))) * smoothstep(0.0, 6.0, d);
	color += vec3(0.08) * (1.0 - smoothstep(0.0, 0.1, abs(across - 0.86)));
	if (d < sleeve) {
		color = metal.rgb * mix(1.15, 0.35, UV.y);
	}
	COLOR = vec4(color, smoothstep(0.0, 1.0, d) * COLOR.a);
}
