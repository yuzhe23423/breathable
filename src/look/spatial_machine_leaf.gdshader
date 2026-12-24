shader_type spatial;
// machine_leaf: the living leaves of what grows inside a machine, lit through from behind. Author: Claude, for Breathable.
// Vertex colours (authored as sRGB) are the leaf's own colour, their alpha how open to the sky that spot is. UV is the place on the
// leaf: x from -1 at its left edge to 1 at its right, y from 0 at its stalk to 1 at its tip. CUSTOM0 holds in g how plainly its veins
// show, in b how smooth it is and in a how much light comes through it.
// Target: Forward+ on a desktop GPU; budget: 1 texture read.
render_mode cull_disabled;

#include "res://src/look/mars_light.gdshaderinc"

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

varying vec3 v_tone;
varying vec3 v_spot;
varying flat vec3 v_finish;

// Pairs of side veins along a leaf, and how far they run on toward its tip as they reach its edge.
const float VEINS = 6.5;
const float SWEEP = 0.24;
// The width of the middle vein at the stalk and at the tip, as a share of half the leaf's own.
const vec2 RIB = vec2(0.17, 0.030);
// Veins are this much paler than the leaf between them, and stand this high (metres).
const float PALE = 0.55;
const float PROUD = 0.0016;
// Metres one repeat of the mottling covers, and how much it lightens and darkens a leaf.
const float MOTTLE_TILE = 0.31;
const float MOTTLE = 0.34;
// The least light a spot deep in the plant keeps.
const float DEEP = 0.22;

void vertex() {
	v_tone = srgb_to_linear(COLOR.rgb);
	v_spot = VERTEX;
	v_finish = CUSTOM0.gba;
}

void fragment() {
	float side = abs(UV.x);
	float rib_wide = mix(RIB.x, RIB.y, UV.y);
	float rib = 1.0 - smoothstep(rib_wide * 0.45, rib_wide, side);
	float run = (UV.y - side * SWEEP) * VEINS;
	float blur = fwidth(run);
	float line = 1.0 - smoothstep(0.05, 0.17 + blur, abs(fract(run) - 0.5));
	float veins = max(rib, line * (1.0 - side * 0.55) * 0.6 * (1.0 - smoothstep(0.30, 0.90, blur))) * v_finish.x;
	vec3 mottled = texture(noise_map, vec2(v_spot.x + v_spot.y * 0.61, v_spot.z - v_spot.y * 0.47) / MOTTLE_TILE).rgb;
	vec3 tone = v_tone * (1.0 + MOTTLE * (mottled.r * 0.6 + mottled.b * 0.4 - 0.5) * 2.0);
	tone = mix(tone, tone * (1.0 + PALE) + vec3(0.030, 0.034, 0.016), veins);
	// The underside is duller and paler.
	tone = FRONT_FACING ? tone : mix(tone, vec3(dot(tone, vec3(0.3, 0.5, 0.2))) * vec3(0.98, 1.08, 0.86), 0.28) * 1.10;
	float open = mix(DEEP, 1.0, COLOR.a);

	// The leaf bulges between its veins.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 across = cross(dy, NORMAL);
	vec3 along = cross(NORMAL, dx);
	float turn = dot(dx, across);
	float high = -veins * PROUD * (FRONT_FACING ? 1.0 : -1.0);
	NORMAL = normalize(abs(turn) * NORMAL - sign(turn) * (dFdx(high) * across + dFdy(high) * along));

	ALBEDO = tone * open;
	AO = open;
	ROUGHNESS = clamp(1.0 - v_finish.y + (mottled.g - 0.5) * 0.16, 0.05, 1.0);
	SPECULAR = 0.42;
	BACKLIGHT = tone * vec3(0.92, 1.0, 0.55) * v_finish.z * open;
}
