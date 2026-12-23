shader_type spatial;
render_mode cull_disabled;
// leaf: grass tufts and leafy bushes (PlantShapes), swaying a little and lit through from behind. Author: Claude, for
// Breathable. Vertex colour shades each leaf, the instance colour tints the plant (both authored as sRGB).
// INSTANCE_CUSTOM is the terraform percent a plant starts to grow at, the percent it takes, a number of its own and 1
// while it shows. Plants shrink into the ground before `seen` metres, where they are finer than the screen.
// Target: Forward+ on a desktop GPU; budget: no texture reads.

#include "res://src/look/mars_light.gdshaderinc"

group_uniforms leaf;
uniform float percent : hint_range(0.0, 100.0) = 100.0;
uniform float sway : hint_range(0.0, 0.5) = 0.07;
uniform float seen : hint_range(1.0, 400.0) = 70.0;
uniform float rough : hint_range(0.0, 1.0) = 0.65;
uniform float through : hint_range(0.0, 1.0) = 0.45;
group_uniforms;

varying vec3 v_normal;

void vertex() {
	float grown = smoothstep(0.0, 1.0, clamp((percent - INSTANCE_CUSTOM.x) / INSTANCE_CUSTOM.y, 0.0, 1.0)) * INSTANCE_CUSTOM.w;
	vec3 root = MODEL_MATRIX[3].xyz;
	grown *= 1.0 - smoothstep(seen * 0.75, seen, distance(root, CAMERA_POSITION_WORLD));
	float high = VERTEX.y;
	float gust = sin(TIME * 1.1 + dot(root, vec3(0.31, 0.0, 0.23))) + 0.45 * sin(TIME * 2.9 + INSTANCE_CUSTOM.z * 40.0 + high * 2.0);
	VERTEX.xz += sway * gust * high * high * vec2(0.8, 0.5);
	VERTEX *= grown;
	v_normal = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * NORMAL, 0.0)).xyz);
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	// Both sides take the plant's own rounded light, so a leaf seen from below does not turn black.
	NORMAL = normalize(v_normal);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	BACKLIGHT = COLOR.rgb * through;
}
