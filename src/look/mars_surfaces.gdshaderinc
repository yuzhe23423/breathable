// The pictures of Mars's surfaces and the tone its ground is drawn in, shared by the ground and the rocks on it.
#include "res://src/look/mars_light.gdshaderinc"

group_uniforms surfaces;
uniform sampler2DArray ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray ground_normal : filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms;

// How much of the ground's authored colour is kept, and how bright it is.
global uniform float mars_ground_saturation;
global uniform float mars_ground_value;
// How far lichen has spread over stone, 0 to 1.
global uniform float mars_lichen;

// Slices of the two arrays (LookTextures.Ground).
const float REGOLITH = 0.0;
const float GRAVEL = 1.0;
const float SAND = 2.0;
const float STRATA = 3.0;
const float STONE = 4.0;
const float FIELD = 5.0;
const float MOSS = 6.0;
// Average linear colour of the slices, so each only varies the colour it is laid over.
const vec3 SAND_MEAN = vec3(0.400, 0.186, 0.079);
const vec3 STRATA_MEAN = vec3(0.226, 0.118, 0.066);
const vec3 STONE_MEAN = vec3(0.197, 0.111, 0.072);
const vec3 MOSS_MEAN = vec3(0.142, 0.177, 0.043);

// Lichen comes in rust, olive and ochre crusts.
const vec3 LICHEN_RUST = vec3(0.150, 0.075, 0.040);
const vec3 LICHEN_OLIVE = vec3(0.120, 0.125, 0.052);
const vec3 LICHEN_OCHRE = vec3(0.180, 0.140, 0.062);
// Metres one repeat of the cushion picture covers when it is read as lichen.
const float LICHEN_TILE = 1.7;
// What soil keeps of its colour once it is damp and alive.
const vec3 DAMP_EARTH = vec3(0.42, 0.36, 0.29);

// Lichen of the share `take` (0..1) at `uv` (metres along the surface): its colour, and in alpha how much it covers.
// `own` 0..1 picks which crust grows there.
vec4 lichen_at(vec2 uv, vec2 uv_dx, vec2 uv_dy, float take, float own) {
	vec4 crust = textureGrad(ground_albedo, vec3(uv / LICHEN_TILE, MOSS), uv_dx / LICHEN_TILE, uv_dy / LICHEN_TILE);
	vec3 tint = mix(mix(LICHEN_RUST, LICHEN_OLIVE, smoothstep(0.25, 0.45, own)), LICHEN_OCHRE, smoothstep(0.60, 0.80, own));
	return vec4(tint * (0.55 + 0.9 * crust.a), smoothstep(0.0, 0.16, crust.a + take * 0.9 - 1.0));
}

// Beds in a tall wall: how far they rise and sink along it (metres, by waves this many radians a metre long); how much
// some are squeezed and others pulled, in beds, by waves over this many of them; and how much the size of one row of the
// rock's picture may differ from the next.
const vec2 BED_RISE = vec2(2.4, 0.9);
const vec2 BED_RISE_WAVE = vec2(0.017, 0.061);
const vec2 BED_PULL = vec2(0.50, 0.20);
const vec2 BED_PULL_WAVE = vec2(0.80, 1.90);
const float ROW_SIZE = 0.35;

// The height at which a bed standing at `height` lies in even layers, `along` metres along the wall.
float bed_height_at(float along, float height) {
	return height + dot(BED_RISE, sin(along * BED_RISE_WAVE + vec2(0.0, height * 0.02)));
}

// Beds counted by the even count `k`, made uneven: thin and thick ones by turns.
float uneven(float k) {
	return k + dot(BED_PULL, sin(k * BED_PULL_WAVE + vec2(0.0, 1.3)));
}

// Where a wall reads the picture of layered rock, a repeat of which covers `tile` metres: `along` metres along it and
// `height` metres up. Its rows differ in height, and each is shifted along the wall and drawn at a size of its own, so
// neither the beds nor the cracks of one line up with the next. `z` and `w` are how many times as fast the picture runs
// along the wall and up it.
vec4 wall_row(float along, float height, float tile) {
	float k = -bed_height_at(along, height) / tile;
	float v = uneven(k);
	float own = fract(sin(floor(v) * 12.9898 + tile) * 43758.5453);
	float size = 1.0 + ROW_SIZE * (own * 2.0 - 1.0);
	return vec4(along / tile * size + own * 7.0, v, size, 1.0 + dot(BED_PULL * BED_PULL_WAVE, cos(k * BED_PULL_WAVE + vec2(0.0, 1.3))));
}

vec3 ground_tone(vec3 c) {
	return mix(vec3(dot(c, LUMINANCE)), c, mars_ground_saturation) * mars_ground_value;
}
