shader_type canvas_item;
// The 3D picture on the screen: stronger colors, darker corners, and a colder, darker world while an ultimate is prepared.
// Also, at no cost when unused: a short blur out from a hard blow, and the air that trembles over fire.

uniform float corners = 0.5;
uniform float contrast = 1.06;
uniform float saturation = 1.14;
uniform float gloom : hint_range(0.0, 1.0) = 0.0;
// Grade of the map: what the dark parts and the bright parts lean to (WorldMap.grade_tints). White = none.
uniform vec3 shadow_tint = vec3(1.0);
uniform vec3 light_tint = vec3(1.0);
// Blow: where (0 to 1 on the picture) and how hard. 0 = none.
uniform vec2 blur_at = vec2(0.5);
uniform float blur = 0.0;
// Hot places: xy where, z radius (in heights of the picture), w strength. w = 0: none.
uniform vec4 heat[4];
uniform float aspect = 1.7778;

vec2 bent(vec2 uv) {
	vec2 shift = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 place = heat[i];
		if (place.w > 0.001) {
			// Taller than wide, and higher than the fire: hot air rises.
			vec2 away = (uv - place.xy + vec2(0.0, place.z * 0.35)) * vec2(aspect, 0.75);
			float r = length(away) / place.z;
			if (r < 1.0) {
				float weight = (1.0 - r) * (1.0 - r) * place.w;
				shift += vec2(sin(uv.y * 170.0 + TIME * 12.0 + uv.x * 23.0), cos(uv.x * 150.0 + uv.y * 40.0 - TIME * 9.0) * 0.6) * weight;
			}
		}
	}
	return uv + shift * 0.004;
}

void fragment() {
	vec2 uv = bent(UV);
	vec3 color;
	if (blur > 0.001) {
		// Eight looks back towards the blow: the farther from it, the longer the streak.
		vec2 way = (uv - blur_at) * blur * 0.03;
		// Each pixel starts at its own place between two looks: a smooth streak, not copies in steps.
		float jitter = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
		color = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			color += texture(TEXTURE, uv - way * (float(i) + jitter) / 8.0).rgb;
		}
		color /= 8.0;
	} else {
		color = texture(TEXTURE, uv).rgb;
	}
	vec2 away = (UV - vec2(0.5)) * vec2(1.15, 1.0);
	float edge = smoothstep(0.32, 0.8, length(away));
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(0.5), mix(vec3(grey), color, saturation), contrast);
	color *= mix(shadow_tint, light_tint, smoothstep(0.08, 0.65, grey));
	color = mix(color, vec3(grey) * vec3(0.8, 0.9, 1.15), gloom * 0.35 * (1.0 - smoothstep(0.75, 1.0, max(color.r, color.b))));
	COLOR = vec4(max(color, 0.0) * (1.0 - edge * min(1.0, corners + gloom * 0.35)), 1.0);
}
