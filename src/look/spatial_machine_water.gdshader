shader_type spatial;
// machine_water: liquid standing in a machine's bowl or tank: murky in its own colour, the sky and the wall round it in its
// mirror, and small ripples that cross one another and never rest. Author: Claude, for Breathable.
// Vertex colours (authored as sRGB) tint it; UV is its place in the pool, 1 at the wall; CUSTOM0 says how high the wall stands
// over it (metres) and how far off it is (of POOL_MOST). It lies level in the machine's own space and hides what is under it.
// Target: Forward+ on a desktop GPU; budget: 1 texture read.

#include "res://src/look/water.gdshaderinc"

global uniform vec3 mars_sun_dir;

group_uniforms water;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
group_uniforms;

varying vec3 v_tint;
varying vec2 v_place;
varying flat vec2 v_pool;
varying vec3 v_across;
varying vec3 v_up;
varying vec3 v_along;

// BakedMachines.POOL_MOST.
const float POOL_MOST = 4.0;
// How much finer, steeper and faster its ripples are than the lake's.
const float FINE = 3.4;
const float STEEP = 2.6;
const float QUICK = 1.3;
// Rings run out from a little off its middle, where the warmth rises: their waves to a metre, speed, slope and how soon they die.
const vec2 RINGS_FROM = vec2(0.12, -0.10);
const vec4 RINGS = vec4(38.0, 2.6, 0.085, 1.6);
// How far a slope lightens or darkens the murk under it.
const vec2 SLOPE_SHADE = vec2(1.5, 1.9);
// Metres one repeat of its clouds covers, how fast they drift, and how far they darken and lighten it.
const float CLOUD_TILE = 2.6;
const vec2 CLOUD_DRIFT = vec2(0.0060, -0.0035);
const vec2 CLOUD_SHADE = vec2(0.78, 1.22);
// The wall in its mirror, in full sun, and the shade it throws on the water beside it: how dark, and how far out.
const vec3 WALL_COLOR = vec3(0.040, 0.046, 0.050);
const float WALL_SHADE = 0.55;
const float WALL_REACH = 0.22;

void vertex() {
	v_tint = srgb_to_linear(COLOR.rgb);
	v_place = UV;
	v_pool = vec2(CUSTOM0.g, CUSTOM0.b * POOL_MOST);
	v_across = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	v_up = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	v_along = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}

void fragment() {
	vec2 at = v_place * v_pool.y;
	vec2 lean = ripples(at * FINE, length(fwidth(at)) * FINE, TIME * QUICK) * STEEP;
	vec2 from = at - RINGS_FROM * v_pool.y;
	float off = length(from);
	lean += from / max(off, 1e-3) * cos(off * RINGS.x - TIME * RINGS.y) * RINGS.z * exp(-off * RINGS.w) * (1.0 - smoothstep(0.7, 2.0, fwidth(off) * RINGS.x));
	vec3 normal = normalize(v_up - v_across * lean.x - v_along * lean.y);
	vec4 cloud = texture(noise_map, at / CLOUD_TILE + TIME * CLOUD_DRIFT);
	float shade = mix(WALL_SHADE, 1.0, smoothstep(0.0, WALL_REACH, (1.0 - length(v_place)) * v_pool.y));
	ALBEDO = v_tint * mix(CLOUD_SHADE.x, CLOUD_SHADE.y, cloud.r * 0.6 + cloud.g * 0.4) * shade * clamp(1.0 + dot(lean, SLOPE_SHADE), 0.6, 1.5);
	NORMAL = normal;
	ROUGHNESS = WATER_ROUGH;
	SPECULAR = 0.5;
	// Light thrown back this way meets the wall `far` metres on, or passes over it.
	vec3 back = reflect(-VIEW, normal);
	vec2 way = vec2(dot(back, v_across), dot(back, v_along)) / v_pool.y;
	float a = max(dot(way, way), 1e-6);
	float b = dot(v_place, way);
	float far = (sqrt(max(b * b - a * (dot(v_place, v_place) - 1.0), 0.0)) - b) / a;
	float hidden = 1.0 - smoothstep(0.85, 1.10, dot(back, v_up) * far / max(v_pool.x, 1e-3));
	float lit = 0.02 + 0.9 * clamp(dot((VIEW_MATRIX * vec4(mars_sun_dir, 0.0)).xyz, v_up) * 1.8, 0.0, 1.0);
	RADIANCE = vec4(WALL_COLOR * lit, hidden);
}
