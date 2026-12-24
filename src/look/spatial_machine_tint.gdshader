shader_type spatial;
// machine_tint: what coloured glass takes out of the light that comes through it. Drawn first; the pane itself, with what stands in it
// and its film of dust, comes over it (spatial_machine_glass). Author: Claude, for Breathable.
// Vertex colours (authored as sRGB) are what is left of white light seen straight through.
// Target: Forward+ on a desktop GPU; budget: no texture reads.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://src/look/mars_light.gdshaderinc"

// How much light bends going into glass.
const float BEND = 1.5;

varying vec3 v_through;

void vertex() {
	v_through = srgb_to_linear(COLOR.rgb);
}

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	// The flatter one looks along the pane, the longer the way through it.
	float inside = sqrt(1.0 - (1.0 - facing * facing) / (BEND * BEND));
	ALBEDO = pow(v_through, vec3(1.0 / inside));
}
