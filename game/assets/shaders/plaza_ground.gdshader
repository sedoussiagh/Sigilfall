shader_type spatial;
// Ground of the plaza: one painted field, no tiles (PlazaScenery). Meadow, worn paths, a round of flagstones in the middle.
// Same two light bands as toon.gdshaderinc, so it sits with the heroes and the props.

#include "plaza_ground.gdshaderinc"

// The ground painted once (PlazaScenery bakes it): drawing it again for each pixel of each picture cost 3 ms.
uniform sampler2D baked : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_baked = false;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = use_baked ? texture(baked, UV).rgb : ground_color(world.xz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float facing = smoothstep(0.02, 0.08, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += facing * smoothstep(0.35, 0.6, ATTENUATION) * LIGHT_COLOR / PI;
}
