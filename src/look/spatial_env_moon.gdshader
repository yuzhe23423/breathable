shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
// moon: a moon of Mars, its lit side in its mesh's own colours. Author: Claude, for Breathable.
// Target: Forward+ on a desktop GPU; budget: no texture reads.

group_uniforms moon;
// 1 on a clear night, 0 by day and in a dust storm.
uniform float shown : hint_range(0.0, 1.0) = 0.0;
group_uniforms;

// The depth it is drawn at: behind all there is, however far off (0 is the far plane), but before the stars.
const float BEHIND = 2e-7;

void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z = POSITION.w * BEHIND;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = shown;
}
