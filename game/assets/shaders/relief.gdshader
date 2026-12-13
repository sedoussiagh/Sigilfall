shader_type canvas_item;
// A carved plate: domed metal rim, groove, then a stone face. Lit from the top left, like the board.

uniform vec2 size = vec2(100.0);
// Room around the plate for its shadow and its glow.
uniform float pad = 4.0;
uniform float corner = 10.0;
uniform float rim = 4.0;
uniform float bevel = 5.0;
// 1 = the face stands out, -1 = it is sunk.
uniform float depth = 1.0;
uniform bool is_disc = false;
// Only the rim, to frame something behind.
uniform bool hollow = false;
// Radius of the rivets in the corners, 0 = none.
uniform float rivet = 0.0;
uniform vec4 face : source_color = vec4(0.14, 0.17, 0.24, 1.0);
uniform vec4 metal : source_color = vec4(0.78, 0.6, 0.32, 1.0);
uniform vec4 glow : source_color = vec4(0.0);

// Rough surface of the stone.
uniform sampler2D grain : repeat_enable, filter_linear;

const vec3 LIGHT_FROM = vec3(-0.42, -0.68, 0.6);

// Pixels from the edge, positive inside.
float inside(vec2 p) {
	vec2 half_size = size * 0.5 - pad;
	if (is_disc) {
		return min(half_size.x, half_size.y) - length(p);
	}
	// Round corners.
	float r = min(corner * 0.8, min(half_size.x, half_size.y));
	vec2 q = abs(p) - half_size + r;
	return -(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r);
}

float rivet_at(vec2 p) {
	if (rivet <= 0.0 || is_disc) {
		return 0.0;
	}
	vec2 from = abs(p) - (size * 0.5 - pad - rim - rivet - corner * 0.45);
	return sqrt(max(0.0, rivet * rivet - dot(from, from)));
}

float height(vec2 p) {
	float d = inside(p);
	if (d < rim) {
		return sin(clamp(d / rim, 0.0, 1.0) * PI) * rim * 0.55;
	}
	float stone = textureLod(grain, p / 128.0, 0.0).r * 1.6;
	return smoothstep(0.0, bevel, d - rim) * bevel * 0.6 * depth + stone + rivet_at(p) * 1.4;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float d = inside(p);
	float e = 1.0;
	float here = height(p);
	vec3 normal = normalize(vec3(here - height(p + vec2(e, 0)), here - height(p + vec2(0, e)), e));
	vec3 light = normalize(LIGHT_FROM);
	float lit = max(dot(normal, light), 0.0);
	float shine = pow(max(dot(normal, normalize(light + vec3(0, 0, 1))), 0.0), 26.0);
	vec3 color;
	if (d < rim || rivet_at(p) > 0.0) {
		color = metal.rgb * (0.28 + lit) * (0.92 + 0.16 * textureLod(grain, p / 40.0, 0.0).r) + vec3(1.0, 0.94, 0.8) * shine * 0.55;
	} else {
		color = face.rgb * (0.5 + 0.85 * lit) * mix(1.22, 0.78, UV.y) + face.rgb * shine * 0.25;
		// The rim throws its shadow on the face.
		color *= mix(0.55, 1.0, smoothstep(-1.0, 5.0, inside(p + vec2(-2.0, -3.0)) - rim));
		color += glow.rgb * glow.a * 0.35 * exp(-(d - rim) * 0.16);
	}
	// Dark line between the rim and the face.
	color *= mix(0.45, 1.0, smoothstep(0.0, 1.2, abs(d - rim)));
	float plate = smoothstep(-0.5, 0.7, d);
	if (hollow && d > rim) {
		color = vec3(0.0);
		plate = 0.65 * exp(-(min(d, inside(p + vec2(-2.0, -4.0))) - rim) * 0.35);
		plate = clamp(plate, 0.0, 0.8);
	}
	vec4 around = vec4(0.0, 0.0, 0.0, 0.55 * smoothstep(-pad, 1.0, inside(p - vec2(0.0, 1.5))));
	around = mix(around, vec4(glow.rgb, smoothstep(-pad, 0.0, d)), glow.a);
	if (d > 0.7) {
		around.a = 0.0;
	}
	COLOR = vec4(mix(around.rgb, color, plate), max(plate, around.a) * COLOR.a);
}
