shader_type canvas_item;
// The 3D picture on the screen: stronger colors, darker corners, and a colder, darker world while an ultimate is prepared.

uniform float corners = 0.5;
uniform float contrast = 1.06;
uniform float saturation = 1.14;
uniform float gloom : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 color = texture(TEXTURE, UV).rgb;
	vec2 away = (UV - vec2(0.5)) * vec2(1.15, 1.0);
	float edge = smoothstep(0.32, 0.8, length(away));
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(0.5), mix(vec3(grey), color, saturation), contrast);
	color = mix(color, vec3(grey) * vec3(0.8, 0.9, 1.15), gloom * 0.35 * (1.0 - smoothstep(0.75, 1.0, max(color.r, color.b))));
	COLOR = vec4(max(color, 0.0) * (1.0 - edge * min(1.0, corners + gloom * 0.35)), 1.0);
}
