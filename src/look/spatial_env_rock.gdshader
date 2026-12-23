shader_type spatial;
render_mode specular_disabled;
// rock: loose Mars rock, from pebbles to boulders (RockShapes drawn by RockRows). Author: Claude, for Breathable.
// Broken stone read along the rock's own axes, so its grain turns with it and no two rocks match; dust in the ground's
// colour on the top faces and banked round the foot; worn edges a little lighter.
// Per rock: COLOR.rgb its colour, INSTANCE_CUSTOM.rgb the ground's colour (both authored as sRGB) and .a the height of the
// ground against the rock's middle.
// Target: Forward+ on a desktop GPU; budget: 2 to 6 texture reads, 1 more once lichen spreads.

#include "res://src/look/stone_grain.gdshaderinc"

// True when the ground is the round planet, whose centre is the world's origin.
global uniform bool mars_round;
group_uniforms rock;
// Metres one repeat of the stone covers.
uniform float tile : hint_range(0.2, 6.0) = 1.3;
uniform float bump : hint_range(0.0, 3.0) = 1.8;
uniform float dust_amount : hint_range(0.0, 1.0) = 0.34;
uniform float edge_wear : hint_range(0.0, 1.0) = 0.22;
group_uniforms;

varying vec3 v_at;
varying vec3 v_normal;
varying vec3 v_world_normal;
varying float v_foot;
varying float v_rise;
varying flat vec3 v_x;
varying flat vec3 v_y;
varying flat vec3 v_z;
varying flat vec3 v_up;
varying flat vec3 v_dust;
varying flat float v_own;

// Height of the dust bank round the foot, in metres.
const float BANK = 0.07;
// How much the picture's light and dark are spread, and the shade of its lowest and highest spots.
const float CONTRAST = 1.5;
const vec2 PITS = vec2(0.58, 1.10);

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	v_at = VERTEX * size + vec3(own * 7.0, own * 13.0, own * 3.0);
	v_normal = NORMAL;
	v_own = fract(own * 7.31);
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_x = MODEL_MATRIX[0].xyz / size.x;
	v_y = MODEL_MATRIX[1].xyz / size.y;
	v_z = MODEL_MATRIX[2].xyz / size.z;
	v_up = mars_round ? normalize(MODEL_MATRIX[3].xyz) : vec3(0.0, 1.0, 0.0);
	v_foot = dot(world - MODEL_MATRIX[3].xyz, v_up) - INSTANCE_CUSTOM.a;
	v_dust = ground_tone(srgb_to_linear(INSTANCE_CUSTOM.rgb));
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

void fragment() {
	Grain g = read_grain(v_at, v_normal, tile);
	vec3 normal = normalize(v_world_normal + (v_x * g.tilt.x + v_y * g.tilt.y + v_z * g.tilt.z) * bump);
	vec3 stone = pow(g.color, vec3(CONTRAST)) * COLOR.rgb * mix(PITS.x, PITS.y, g.high) * (1.0 + edge_wear * (1.0 - COLOR.a));
	if (mars_lichen > 0.0) {
		// Read on the plane the face looks along most; it likes the upper sides.
		vec3 side = abs(v_normal);
		vec2 uv = side.y > max(side.x, side.z) ? v_at.xz : (side.x > side.z ? v_at.zy : v_at.xy);
		vec3 at_dx = dFdx(v_at);
		vec3 at_dy = dFdy(v_at);
		vec2 uv_dx = side.y > max(side.x, side.z) ? at_dx.xz : (side.x > side.z ? at_dx.zy : at_dx.xy);
		vec2 uv_dy = side.y > max(side.x, side.z) ? at_dy.xz : (side.x > side.z ? at_dy.zy : at_dy.xy);
		vec4 lichen = lichen_at(uv, uv_dx, uv_dy, mars_lichen * (0.30 + 0.26 * dot(normal, v_up)), v_own);
		stone = mix(stone, lichen.rgb, lichen.a);
	}
	// Dust gathers in the low spots of the top faces first, and against the foot.
	float dust = smoothstep(0.62, 1.0, dot(normal, v_up) + (0.5 - g.high) * 0.55) * dust_amount;
	dust = max(dust, (1.0 - smoothstep(0.0, BANK, v_foot + (0.5 - g.high) * BANK)) * 0.9);
	ALBEDO = mix(stone, v_dust * mix(vec3(1.0), DAMP_EARTH, mars_lichen) * (0.8 + 0.4 * g.high), dust);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.95;
	AO = clamp(g.open, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.35;
}

void light() {
	DIFFUSE_LIGHT += dusty_scatter(NORMAL, LIGHT, VIEW, 0.85, 0.25) * ATTENUATION * LIGHT_COLOR / PI;
}
