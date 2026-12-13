shader_type canvas_item;
// A raised picture with round corners, a dark foot for the name, a metal edge and a light around it.

uniform vec2 size = vec2(100.0);
// Room kept around the card for its light.
uniform float pad = 12.0;
uniform float radius = 10.0;
uniform float foot : hint_range(0.0, 1.0) = 0.45;
uniform vec4 accent : source_color = vec4(1.0);
uniform vec4 edge : source_color = vec4(0.76, 0.6, 0.32, 1.0);
// 0 at rest, 1 chosen.
uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float hover : hint_range(0.0, 1.0) = 0.0;

// Distance to the card: negative inside.
float card(vec2 at, vec2 extent) {
	vec2 q = abs(at) - extent + radius;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	vec2 extent = size * 0.5 - pad;
	float far = card(at, extent);
	vec2 inside = at / (extent * 2.0) + 0.5;
	vec3 picture = texture(TEXTURE, UV).rgb;
	picture *= mix(mix(0.62, 0.9, hover), 1.08, lit);
	// The foot takes the color of the hero once chosen.
	float low = smoothstep(1.0 - foot, 1.0, inside.y);
	picture = mix(picture, mix(vec3(0.02, 0.045, 0.065), accent.rgb * 0.26, lit), low * 0.94);
	// A light that runs along the top.
	picture += accent.rgb * lit * 0.22 * smoothstep(0.16, 0.0, inside.y);
	// Bevel: the border catches the light on top and falls in shade below.
	picture += vec3(mix(0.2, -0.3, inside.y)) * smoothstep(-7.0, -1.5, far);
	float width = mix(1.3, 2.6, lit);
	vec3 rim = mix(edge.rgb * mix(0.62, 1.1, hover), mix(accent.rgb, vec3(1.0), 0.3), lit);
	rim *= mix(1.25, 0.75, inside.y);
	float line = smoothstep(-width - 0.7, -width + 0.3, far);
	float shape = 1.0 - smoothstep(-0.6, 0.6, far);
	float light = exp(-max(far, 0.0) * 0.32) * (lit * (0.62 + 0.1 * sin(TIME * 2.4)) + hover * 0.18) * smoothstep(pad, pad * 0.4, far);
	// Shadow cast under the card.
	float shade = (1.0 - smoothstep(-3.0, 7.0, card(at - vec2(0.0, 5.0), extent))) * 0.55;
	vec4 around = mix(vec4(0.0, 0.0, 0.0, shade), vec4(accent.rgb, light), clamp(light / max(light + shade, 0.001), 0.0, 1.0));
	around.a = max(light, shade);
	COLOR = mix(around, vec4(mix(picture, rim, line), 1.0), shape);
}
