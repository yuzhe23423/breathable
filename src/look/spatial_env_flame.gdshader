shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// flame: rocket exhaust, drawn on a cone hanging from its nozzle at the mesh's origin and reaching `reach` metres down.
// Author: Claude, for Breathable. Vertex colours (sRGB) give its hue; it is brightest at the nozzle, thins toward its tip
// and its rim, and streaks of brighter gas run down it.
// Target: Forward+ on a desktop GPU; budget: 1 texture read.

#include "res://src/look/mars_light.gdshaderinc"

group_uniforms flame;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float reach : hint_range(0.1, 20.0) = 1.5;
uniform float energy : hint_range(0.0, 20.0) = 5.0;
// Lengths of the flame the streaks run each second.
uniform float speed : hint_range(0.0, 10.0) = 2.6;
group_uniforms;

varying vec3 v_local;

void vertex() {
	v_local = VERTEX;
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

void fragment() {
	float down = clamp(-v_local.y / reach, 0.0, 1.0);
	float streak = texture(noise_map, vec2(atan(v_local.x, v_local.z) * 0.32, down * 0.55 - TIME * speed)).g;
	float body = pow(abs(dot(NORMAL, VIEW)), 1.6);
	ALBEDO = COLOR.rgb * energy * (0.55 + 0.9 * streak);
	ALPHA = clamp(body * pow(1.0 - down, 1.3) * (0.5 + 0.7 * streak), 0.0, 1.0) * COLOR.a;
}
