shader_type spatial;
// ice: clear, cloudy and frosted ice, and pale crystals. Author: Claude, for Breathable.
// What lies inside is found by following the bent line of sight in: fracture sheets at set depths and clouds of bubbles
// farther down, so the inside slides against the surface as the eye moves. On the surface lie frost and scratches, and
// the ground's dust on top and round the foot. Vertex colours (authored as sRGB) tint each part.
// Target: Forward+ on a desktop GPU; budget: 5 texture reads.

#include "res://src/look/mars_light.gdshaderinc"

global uniform vec3 mars_dust_color;
global uniform bool mars_round;

group_uniforms ice;
uniform vec3 tint : source_color = vec3(1.0);
// How much of the inside is milky, how much frost lies on the faces, and how much light comes through from behind.
uniform float milky : hint_range(0.0, 1.0) = 0.45;
uniform float frosted : hint_range(0.0, 1.0) = 0.35;
uniform float through : hint_range(0.0, 1.0) = 0.5;
uniform float glow : hint_range(0.0, 4.0) = 0.0;
uniform float dust : hint_range(0.0, 1.0) = 0.4;
// Metres between fracture sheets.
uniform float gap : hint_range(0.02, 4.0) = 0.16;
uniform sampler2D ground_noise : filter_linear_mipmap, repeat_enable;
// Scuffs in red, grime in green, unevenness in blue.
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms;

varying vec3 v_at;
varying vec3 v_normal;
varying vec3 v_world_normal;
varying vec3 v_eye;
varying float v_foot;
varying flat vec3 v_up;
varying vec3 v_base;

const float BEND = 1.0 / 1.31;
// The way the two families of fracture sheets face.
const vec3 SHEET_A = vec3(0.84, 0.31, 0.45);
const vec3 SHEET_B = vec3(-0.42, 0.38, 0.82);
// Depths in fracture gaps past which nothing more is seen, and where the bubbles lie.
const float SHEET_REACH = 1.3;
const float CLOUD_DEPTH = 0.9;
const float BANK = 0.07;
const vec3 FROST = vec3(0.80, 0.84, 0.88);
// Share of the authored colours' strength that is kept.
const float VIVID = 0.62;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_at = VERTEX * size;
	v_normal = NORMAL;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec3 eye = CAMERA_POSITION_WORLD - world;
	v_eye = vec3(dot(eye, MODEL_MATRIX[0].xyz) / size.x, dot(eye, MODEL_MATRIX[1].xyz) / size.y, dot(eye, MODEL_MATRIX[2].xyz) / size.z);
	v_up = mars_round ? normalize(world) : vec3(0.0, 1.0, 0.0);
	v_foot = v_at.y;
	vec3 own = srgb_to_linear(COLOR.rgb) * tint;
	v_base = mix(vec3(dot(own, LUMINANCE)), own, VIVID);
}

// The two coordinates of `p` on the plane a face of normal `side` (its size on each axis) looks out of most.
vec2 flat_on(vec3 p, vec3 side) {
	return side.y > max(side.x, side.z) ? p.xz : (side.x > side.z ? p.zy : p.xy);
}

// How brightly the nearest sheet facing `way` shows along `into` from `at`.
float sheet(vec3 at, vec3 into, vec3 way, vec2 at_dx, vec2 at_dy) {
	float along = dot(into, way);
	float s = dot(at, way) / gap;
	float far = (along > 0.0 ? ceil(s) - s : s - floor(s)) / max(abs(along), 0.08);
	vec3 hit = at + into * far * gap;
	vec2 uv = hit.xz * 0.7 + hit.yy * vec2(0.61, 0.37) + floor(s) * 0.37;
	vec4 torn = textureGrad(ground_noise, uv, at_dx, at_dy);
	return smoothstep(0.54, 0.80, torn.r * 0.5 + torn.g * 0.5) * smoothstep(SHEET_REACH, 0.0, far);
}

void fragment() {
	vec3 n = normalize(v_normal);
	vec3 side = abs(n);
	vec3 into = refract(-normalize(v_eye), n, BEND);
	vec2 on = flat_on(v_at, side);
	vec2 on_dx = dFdx(on);
	vec2 on_dy = dFdy(on);

	float cracks = sheet(v_at, into, SHEET_A, on_dx, on_dy) * 0.5 + sheet(v_at, into, SHEET_B, on_dx, on_dy) * 0.4;
	vec3 deep_at = v_at + into * gap * CLOUD_DEPTH;
	vec4 cloud = textureGrad(ground_noise, flat_on(deep_at, side) * 1.4 + 0.31, on_dx * 1.4, on_dy * 1.4);
	float bubbles = clamp(milky + (cloud.r * 0.35 + cloud.g * 0.35 + cloud.b * 0.30 - 0.5) * 0.9, 0.0, 1.0);
	vec4 near = textureGrad(wear_map, on * 1.7, on_dx * 1.7, on_dy * 1.7);
	vec4 wide = textureGrad(ground_noise, on * 2.1 + 0.17, on_dx * 2.1, on_dy * 2.1);

	vec3 world_n = normalize(v_world_normal);
	vec3 clear_ice = v_base * sqrt(v_base) * mix(0.42, 0.72, milky);
	vec3 white = mix(v_base, FROST, 0.45);
	vec3 body = mix(clear_ice, white, clamp(bubbles * 0.85 + cracks, 0.0, 1.0));
	// Frost gathers on what looks up, in fine grains, and lies in every scratch.
	float rime = clamp(frosted * (0.55 + 0.75 * max(dot(world_n, v_up), 0.0)) + (wide.g * 0.5 + near.b * 0.5 - 0.5) * 0.7 * sqrt(frosted)
		+ near.r * 0.35 * frosted, 0.0, 1.0);
	body = mix(body, FROST * (0.80 + 0.25 * near.b), rime * 0.85);

	float lying = smoothstep(0.55, 1.0, dot(world_n, v_up) + (near.g - 0.5) * 0.9) * dust;
	lying = max(lying, (1.0 - smoothstep(-0.02, BANK * 2.6, v_foot + (wide.g - 0.5) * BANK * 2.0)) * min(dust * 2.0, 0.92));
	ALBEDO = mix(body, mars_dust_color * (0.8 + 0.4 * near.b), lying);
	ROUGHNESS = clamp(mix(mix(0.06 + 0.10 * near.b, 0.62, rime), 0.95, lying), 0.05, 1.0);
	SPECULAR = 0.5;
	BACKLIGHT = v_base * through * (1.0 - lying) * (1.0 - 0.5 * bubbles);
	EMISSION = v_base * glow * (0.6 + 0.8 * bubbles) * (1.0 - lying);
}
