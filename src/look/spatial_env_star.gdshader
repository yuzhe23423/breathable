shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// star: the night's stars, one point each. Author: Claude, for Breathable.
// Per star: COLOR.rgb its tint and .a its brightness; bright ones are drawn a little larger, faint ones stay a pixel.
// Target: Forward+ on a desktop GPU; budget: no texture reads.

group_uniforms star;
// 1 on a clear night, 0 by day and in a dust storm.
uniform float shown : hint_range(0.0, 1.0) = 0.0;
uniform float energy : hint_range(0.0, 16.0) = 5.0;
// Pixels across the brightest star on a screen REFERENCE pixels high.
uniform float point_size : hint_range(1.0, 8.0) = 3.2;
group_uniforms;

const float REFERENCE = 900.0;
const float LEAST = 1.3;
// The depth stars are drawn at: behind all there is, however far off (0 is the far plane).
const float BEHIND = 1e-7;

void vertex() {
	POINT_SIZE = max(point_size * sqrt(COLOR.a) * VIEWPORT_SIZE.y / REFERENCE, LEAST);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	POSITION.z = POSITION.w * BEHIND;
}

void fragment() {
	ALBEDO = COLOR.rgb * energy;
	ALPHA = shown * COLOR.a * smoothstep(1.0, 0.25, length(POINT_COORD * 2.0 - 1.0));
}
