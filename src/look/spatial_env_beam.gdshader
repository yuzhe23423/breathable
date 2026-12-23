shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// beam: a shaft of light standing on the ground, so a place can be found from afar. Author: Claude, for Breathable.
// The mesh is a round column `tall` metres high from the origin up; the light is thickest along its middle and fades
// toward its top. It widens with distance so that it never thins to nothing far off.
// Target: Forward+ on a desktop GPU; budget: no texture reads.

group_uniforms beam;
uniform vec3 color : source_color = vec3(1.0);
uniform float energy : hint_range(0.0, 10.0) = 1.4;
uniform float tall = 14.0;
// The beam grows by this share of its distance to the eye, in radii.
uniform float widen : hint_range(0.0, 1.0) = 0.035;
group_uniforms;

varying float v_up;

void vertex() {
	v_up = clamp(VERTEX.y / tall, 0.0, 1.0);
	float away = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	VERTEX.xz *= 1.0 + away * widen;
}

void fragment() {
	float middle = pow(abs(dot(normalize(NORMAL), VIEW)), 2.5);
	ALBEDO = color * energy;
	ALPHA = middle * pow(1.0 - v_up, 1.5) * 0.8;
}
