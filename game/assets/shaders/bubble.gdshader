shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Shield: only the edge of the sphere is visible, so the hero stays readable. Each hero has its own look (HeroModel.SHIELDS):
// 0 glass, 1 gold plates (Kael), 2 flames (Pyra), 3 ice facets (Warden), 4 water (Nyra), 5 shadow smoke (Shade), 6 blood veins (Morgrave).

uniform vec4 color : source_color = vec4(0.56, 0.83, 1.0, 1.0);
uniform vec4 light : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int style = 0;
// 1 when it appears, back to 0: a short flash.
uniform float flash = 0.0;
// 1 shown, 0 gone: fades out when it breaks.
uniform float fade = 1.0;

varying vec3 local;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(0.45, 1.0, edge);
	float alpha = 0.05 + 0.75 * rim;
	vec3 tint = color.rgb;
	vec3 p = local;
	float t = TIME;
	if (style == 1) {
		// Gold plates: riveted seams, and a glint that sweeps over them.
		float around = atan(p.z, p.x);
		float seams = smoothstep(0.93, 1.0, max(abs(sin(around * 4.0)), abs(sin(p.y * 4.5))));
		float glint = smoothstep(0.85, 1.0, sin(p.y * 2.5 + p.x * 1.5 - t * 2.2));
		alpha += 0.35 * seams + 0.45 * glint * (0.3 + rim);
		tint = mix(tint, light.rgb, glint);
	} else if (style == 2) {
		// Flames that rise along the bubble, stronger at the bottom.
		// Tongues: the noise is stretched upwards and cut sharp; the glass between them stays dim.
		float n = noise(vec3(p.x * 5.0, p.y * 1.6 - t * 2.2, p.z * 5.0)) * 0.7 + noise(vec3(p.x * 11.0, p.y * 3.0 - t * 3.8, p.z * 11.0)) * 0.3;
		// The camera sees mostly the top of the bubble: the flames cover it all, a little thicker below.
		float low = 1.0 - smoothstep(-1.0, 1.0, p.y);
		float flames = smoothstep(0.44 - 0.1 * low, 0.56 - 0.1 * low, n);
		alpha = alpha * 0.45 + 1.1 * flames * (0.2 + 0.8 * smoothstep(0.2, 0.9, edge)) + 0.06 * sin(t * 13.0 + p.y * 3.0);
		tint = mix(tint, light.rgb, flames * flames);
	} else if (style == 3) {
		// Ice: flat facets that catch the light, frost at the bottom.
		vec3 facet = floor(NORMAL * 2.5 + 0.5);
		float shine = hash(facet + 3.0);
		float frost = smoothstep(-0.2, -0.85, p.y) * (0.6 + 0.4 * noise(p * 9.0));
		alpha += 0.28 * shine * (0.4 + rim) + 0.55 * frost;
		tint = mix(tint, light.rgb, max(shine * 0.5, frost));
	} else if (style == 4) {
		// Water: ripples running down, and moving light like at the bottom of a pool.
		float ripple = smoothstep(0.8, 1.0, sin(p.y * 12.0 + t * 3.0 + sin(atan(p.z, p.x) * 3.0 + t) * 0.8));
		float caustic = smoothstep(0.62, 0.8, noise(p * 4.0 + vec3(0.0, t * 0.7, t * 0.4)));
		alpha += 0.35 * ripple + 0.35 * caustic;
		tint = mix(tint, light.rgb, max(ripple, caustic) * 0.7);
	} else if (style == 5) {
		// Shadow: smoke that turns around the hero.
		float around = atan(p.z, p.x) + t * 0.9 + p.y * 1.8;
		float smoke = noise(vec3(cos(around) * 2.0, p.y * 2.2 - t * 0.3, sin(around) * 2.0));
		float wisps = smoothstep(0.45, 0.8, smoke);
		alpha = alpha * (0.5 + 0.8 * wisps) + 0.25 * wisps;
		tint = mix(tint, light.rgb, wisps * 0.4);
	} else if (style == 6) {
		// Blood: veins that beat like a heart.
		float vein = 1.0 - smoothstep(0.0, 0.06, abs(noise(p * 3.5) - 0.5));
		float beat = pow(0.5 + 0.5 * sin(t * 5.0), 4.0);
		alpha += vein * (0.25 + 0.6 * beat) + 0.12 * beat * rim;
		tint = mix(tint, light.rgb, vein * beat);
	}
	ALBEDO = mix(tint, vec3(1.0), flash * 0.6);
	ALPHA = clamp((alpha + flash * 0.6) * fade, 0.0, 1.0);
}
