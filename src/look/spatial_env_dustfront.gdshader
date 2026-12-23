shader_type spatial;
render_mode depth_draw_never, shadows_disabled, specular_disabled, cull_disabled, fog_disabled;
// dustfront: a storm front, a wall of dust kilometres long that boils upward and tears at the top. Author: Claude, for
// Breathable. Drawn on curved strips (DustWall): UV.x metres along the strip, UV.y 0 at its foot to 1 at its top, UV2.x
// its height in metres, COLOR.a how thick the strip is. Its billows are shaded by the way they face the sun, so the wall
// takes the hour's light.
// Target: Forward+ on a desktop GPU; budget: 5 texture reads a strip.

#include "res://src/look/mars_light.gdshaderinc"

group_uniforms front;
uniform vec3 color : source_color = vec3(0.66, 0.44, 0.25);
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
// Share of its height the top is torn away by.
uniform float ragged : hint_range(0.0, 1.0) = 0.4;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
group_uniforms;

varying vec3 v_out;
varying vec3 v_along;
varying vec3 v_up;

// Metres one repeat of the large and the small billows covers, and how fast they climb (repeats a second).
const float LARGE = 330.0;
const float SMALL = 104.0;
const vec2 CLIMB = vec2(0.0016, -0.0052);
// Metres between the two readings a billow's slope is taken from, and how round the billows look.
const float STEP = 9.0;
const float ROUND = 5.5;
const float WRAP = 0.45;
// The front stands in its own shade at the foot.
const float FOOT_DARK = 0.6;

void vertex() {
	v_out = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_along = normalize(mat3(MODEL_MATRIX) * TANGENT);
	v_up = normalize(cross(v_out, v_along));
}

float billow(vec2 at) {
	return texture(noise_map, at / LARGE + CLIMB * TIME).r;
}

void fragment() {
	vec2 at = vec2(UV.x, -UV.y * UV2.x);
	float large = billow(at);
	float small = texture(noise_map, at / SMALL + CLIMB * TIME * 2.6 + large * 0.12).g;
	float body = large * 0.68 + small * 0.32;
	vec2 slope = vec2(billow(at + vec2(STEP, 0.0)) - large, billow(at - vec2(0.0, STEP)) - large) * ROUND;
	slope += vec2(texture(noise_map, (at + vec2(STEP * 0.4, 0.0)) / SMALL + CLIMB * TIME * 2.6 + large * 0.12).g - small) * vec2(1.6, 0.8);
	vec3 n = normalize(v_out - v_along * slope.x - v_up * slope.y);
	float top = 1.0 - ragged * (1.15 - 1.5 * body) - UV.y;
	ALBEDO = color * (0.55 + 0.75 * body) * mix(FOOT_DARK, 1.0, smoothstep(0.0, 0.55, UV.y));
	ALPHA = opacity * COLOR.a * smoothstep(0.0, 0.22, top) * smoothstep(0.0, 0.12, UV.y + 0.05);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * max((dot(NORMAL, LIGHT) + WRAP) / (1.0 + WRAP), 0.0);
}
