shader_type spatial;
render_mode unshaded, shadows_disabled;
// Flat water with slow bands of light. The sun doesn't move and the water is flat: `light` is the same everywhere.
// Around the board it foams along the edge and melts into the mist.

uniform vec4 deep : source_color = vec4(0.1, 0.28, 0.31, 1.0);
uniform vec4 light_band : source_color = vec4(0.2, 0.45, 0.46, 1.0);
uniform vec4 haze : source_color = vec4(0.2, 0.4, 0.45, 1.0);
// Half the size of the board; 0 = no mist.
uniform vec2 board = vec2(0.0);
uniform float foam = 0.0;
uniform vec3 light = vec3(1.0);
// Rocks standing in the water: x, z, radius. The water foams around them too.
uniform vec3 rocks[12];
uniform int rock_count = 0;
varying vec3 place;

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 corners = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(cell, vec2(1.0, 57.0))) * 43758.5453);
	return mix(mix(corners.x, corners.y, f.x), mix(corners.z, corners.w, f.x), f.y);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz * 0.9;
	float wave = sin(p.x + 1.6 * sin(p.y * 0.8 + TIME * 0.4)) + sin(p.y * 1.3 - 1.4 * sin(p.x * 0.7 - TIME * 0.3));
	vec3 color = mix(deep.rgb, light_band.rgb, smoothstep(1.45, 1.55, wave) * 0.6);
	if (board.x > 0.0) {
		float away = length(max(abs(place.xz) - board, 0.0));
		float edge = 0.28 + 0.12 * sin(place.x * 2.1 + place.z * 1.7 + TIME * 0.9);
		color = mix(color, light_band.rgb * 1.5, foam * (1.0 - smoothstep(edge, edge + 0.06, away)));
		for (int i = 0; i < rock_count; i++) {
			float near = length(place.xz - rocks[i].xy) - rocks[i].z;
			float ring = 0.08 + 0.05 * sin(atan(place.z - rocks[i].y, place.x - rocks[i].x) * 5.0 + TIME * 1.3 + float(i));
			color = mix(color, light_band.rgb * 1.5, foam * 0.7 * (1.0 - smoothstep(ring, ring + 0.05, near)) * smoothstep(-0.3, -0.05, near));
		}
		float bump = sin(place.x * 1.9 - TIME * 0.2) * sin(place.z * 1.6 + TIME * 0.15);
		float cloud = noise(place.xz * 0.24 + vec2(TIME * 0.05, TIME * 0.03)) * 0.85 + 0.08 + bump * 0.06;
		float mist = smoothstep(0.42, 0.62, cloud) * 0.45 * smoothstep(1.0, 5.0, away) + smoothstep(3.0, 13.0, away) * 0.9;
		color = mix(color, haze.rgb, min(mist, 1.0));
	}
	ALBEDO = color * light;
}
