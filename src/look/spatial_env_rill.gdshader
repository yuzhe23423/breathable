shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// rill: meltwater a hand deep lying over the ground it is draped on: threads that run downhill, and shallow pools.
// Author: Claude, for Breathable. Per corner: UV.x is 0 along the middle and 1 at the bank, UV.y metres down the thread,
// UV2.x the terraform percent this stretch starts to fill at. Each stretch dampens the soil first, then fills from its
// middle over `takes` percent; noise breaks up the banks.
// Target: Forward+ on a desktop GPU; budget: 2 texture reads.

#include "res://src/look/water.gdshaderinc"

global uniform vec3 mars_sun_dir;
global uniform float mars_lichen;

group_uniforms rill;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.18, 0.64, 0.65);
uniform float percent : hint_range(0.0, 100.0) = 100.0;
uniform float takes : hint_range(0.1, 50.0) = 5.0;
// Metres a second the water runs along its thread; 0 for a pool.
uniform float flow : hint_range(0.0, 2.0) = 0.0;
group_uniforms;

varying vec3 v_at;
varying float v_start;

const vec3 WET_SOIL = vec3(0.062, 0.036, 0.021);
const float WET_SHOWN = 0.62;
// Metres deep along the middle of a full thread.
const float FULL_DEPTH = 0.16;

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_start = UV2.x;
}

void fragment() {
	float risen = smoothstep(0.0, 1.0, clamp((percent - v_start) / takes, 0.0, 1.0));
	vec2 ground = v_at.xz + vec2(v_at.y);
	float ragged = texture(noise_map, ground / 2.6).r * 0.65 + texture(noise_map, ground / 0.7).g * 0.35 - 0.5;
	float level = risen * 1.25 - UV.x * UV.x * 0.9 - 0.42 + ragged * 0.75;
	float damp = smoothstep(-0.38, -0.04, level) * step(0.001, risen);
	float wet = smoothstep(0.0, 0.05, level);
	vec2 lean = ripples(ground - vec2(0.0, 1.0) * TIME * flow * 0.4, length(fwidth(ground)), TIME * (1.0 + flow * 2.0)) * (1.0 + flow);
	vec3 across = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	vec3 along = normalize((VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec3 normal = normalize(NORMAL - (across * lean.x + along * lean.y) * wet);
	float facing = max(dot(normal, VIEW), 0.05);
	float body = 1.0 - exp(-MURK * max(level, 0.0) * FULL_DEPTH / facing);
	float shown = body + mirrored(facing) * (1.0 - body);
	// The bed under the water is wet soil too, so it stays dark right up to the bank.
	float bed = damp * WET_SHOWN;
	float all = mix(bed, shown + bed * (1.0 - shown), wet);
	ALBEDO = mix(WET_SOIL, tint * GLOW_BACK * body, wet * shown / max(all, 0.001));
	ALPHA = all;
	NORMAL = normal;
	ROUGHNESS = mix(0.45, WATER_ROUGH, wet);
	SPECULAR = WATER_SPECULAR;
	RADIANCE = land_in_mirror((INV_VIEW_MATRIX * vec4(reflect(-VIEW, normal), 0.0)).y, mars_sun_dir.y, mars_lichen) * vec4(1.0, 1.0, 1.0, wet);
}
