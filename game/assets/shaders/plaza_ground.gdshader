shader_type spatial;
// Ground of the plaza: one painted field, no tiles (PlazaScenery). Meadow, worn paths, a round of flagstones in the middle.
// Same two light bands as toon.gdshaderinc, so it sits with the heroes and the props.

uniform vec4 grass_dark : source_color = vec4(0.27, 0.42, 0.2, 1.0);
uniform vec4 grass_light : source_color = vec4(0.45, 0.6, 0.27, 1.0);
uniform vec4 soil : source_color = vec4(0.58, 0.47, 0.32, 1.0);
uniform vec4 stone : source_color = vec4(0.72, 0.68, 0.6, 1.0);
uniform vec4 stone_joint : source_color = vec4(0.45, 0.42, 0.38, 1.0);
// Flagstones around the middle, in world units.
uniform float square_radius = 3.2;
uniform float stone_size = 0.85;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.7 + 1.9) * 0.15;
}

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	// Meadow: big soft patches of two greens, small specks.
	float meadow = smoothstep(0.35, 0.7, fbm(p * 0.22));
	vec3 color = mix(grass_dark.rgb, grass_light.rgb, meadow);
	color *= 0.92 + 0.16 * hash(floor(p * 9.0));
	// Paths: a cross worn by walkers, wavy, from the middle to the four sides.
	float wobble = (fbm(p * 0.35 + 3.0) - 0.5) * 1.6;
	float path = min(abs(p.x + wobble), abs(p.y - wobble));
	float worn = 1.0 - smoothstep(0.45, 0.85, path + (fbm(p * 1.3) - 0.5) * 0.5);
	color = mix(color, soil.rgb * (0.9 + 0.2 * noise(p * 3.0)), worn);
	// Flagstones in the middle, with ragged edges where the grass takes over.
	float from_middle = length(p) + (fbm(p * 0.9) - 0.5) * 0.9;
	float paved = 1.0 - smoothstep(square_radius - 0.25, square_radius + 0.25, from_middle);
	vec2 cell = p / stone_size;
	vec2 row = vec2(cell.x + 0.5 * mod(floor(cell.y), 2.0), cell.y);
	vec2 in_stone = abs(fract(row) - 0.5);
	float joint = smoothstep(0.43, 0.48, max(in_stone.x, in_stone.y));
	vec3 flag = stone.rgb * (0.86 + 0.22 * hash(floor(row)));
	flag = mix(flag, stone_joint.rgb, joint);
	color = mix(color, flag, paved);
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = smoothstep(0.02, 0.08, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += facing * smoothstep(0.35, 0.6, ATTENUATION) * LIGHT_COLOR / PI;
}
