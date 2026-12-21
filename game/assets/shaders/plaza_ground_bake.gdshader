shader_type canvas_item;
// Paints the ground of the plaza once into a picture (PlazaScenery._bake). UV 0 to 1 = the whole ground.

#define BAKE
#include "plaza_ground.gdshaderinc"

// Size of the ground in world units.
uniform vec2 extent = vec2(1.0);

void fragment() {
	COLOR = vec4(pow(ground_color((UV - vec2(0.5)) * extent), vec3(1.0 / 2.2)), 1.0);
}
