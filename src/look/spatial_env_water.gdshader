shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// water: the crater's lake, a level surface cut to its shore by the ground it lies in: clear at the edge, darker and more
// its own colour the deeper you look into it, the sky and the land round it in its mirror, ruffled in streaks by the wind.
// Author: Claude, for Breathable.
// The mesh is a flat disc of radius 1.
// Target: Forward+ on a desktop GPU; budget: 2 texture reads and 1 of the scene's depth.

#include "res://src/look/water.gdshaderinc"

global uniform vec3 mars_sun_dir;
global uniform float mars_lichen;

group_uniforms water;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.18, 0.64, 0.65);
group_uniforms;

varying vec2 v_ground;
varying vec2 v_disc;
varying vec3 v_across;
varying vec3 v_along;
varying vec3 v_up;

// The rim of the disc thins out from here, should the ground not cut it first.
const float DISC_RIM = 0.94;
// One repeat of the wind's streaks and of the gusts that ruffle them, in metres, and how fast they drift.
const float WIND_TILE = 70.0;
const vec2 WIND_DRIFT = vec2(0.0045, 0.0018);
const float GUST_TILE = 17.0;
const vec2 GUST_DRIFT = vec2(0.021, 0.006);

void vertex() {
	v_disc = VERTEX.xz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_across = normalize(MODEL_MATRIX[0].xyz);
	v_up = normalize(MODEL_MATRIX[1].xyz);
	v_along = normalize(MODEL_MATRIX[2].xyz);
	v_ground = vec2(dot(at, v_across), dot(at, v_along));
}

void fragment() {
	vec4 bed = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	float through = max(length(bed.xyz / bed.w) - length(VERTEX), 0.0);
	float grain = length(fwidth(v_ground));
	float wind = smoothstep(0.34, 0.70, texture(noise_map, v_ground * vec2(1.0, 2.6) / WIND_TILE + TIME * WIND_DRIFT).r * 0.5
		+ texture(noise_map, v_ground * vec2(1.0, 2.2) / GUST_TILE + TIME * GUST_DRIFT).g * 0.5);
	vec2 lean = ripples(v_ground, grain, TIME) * mix(0.45, 1.5, wind);
	vec3 normal = NORMAL - (VIEW_MATRIX * vec4(v_across * lean.x + v_along * lean.y, 0.0)).xyz;
	normal = normalize(normal + VIEW * FINE_TILT * mix(0.15, 1.0, wind) * smoothstep(0.02, 0.35, grain));
	float body = 1.0 - exp(-MURK * through);
	float shown = body + mirrored(dot(normal, VIEW)) * (1.0 - body);
	ALBEDO = tint * GLOW_BACK * body / max(shown, 0.001);
	ALPHA = shown * smoothstep(0.0, 0.03, through) * (1.0 - smoothstep(DISC_RIM, 1.0, length(v_disc)));
	NORMAL = normal;
	ROUGHNESS = WATER_ROUGH;
	SPECULAR = WATER_SPECULAR;
	RADIANCE = land_in_mirror(dot(reflect(-VIEW, normal), (VIEW_MATRIX * vec4(v_up, 0.0)).xyz), dot(mars_sun_dir, v_up), mars_lichen);
}
