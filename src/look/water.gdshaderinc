// Shallow water, still or running, shared by the lake, the pools in the ground and the meltwater rills.
#include "res://src/look/mars_light.gdshaderinc"

// Light lost to silt per metre looked through, and how much of the water's own colour comes back out of deep water.
const float MURK = 3.2;
const float GLOW_BACK = 0.10;
// Water throws back this share of what falls straight on it.
const float MIRROR = 0.02;
const float WATER_ROUGH = 0.05;
const float WATER_SPECULAR = 0.35;

// The land round it in the water's mirror, bare and green, in full sun, and how high over the level it stands (the up
// part of the way the light is thrown back).
const vec3 LAND_BARE = vec3(0.260, 0.160, 0.100);
const vec3 LAND_GREEN = vec3(0.095, 0.110, 0.050);
const vec2 LAND_HIGH = vec2(0.03, 0.14);
const float LAND_SHOWS = 0.85;
// Ripples too fine to see still tilt the water, on the whole toward the eye, by up to this much.
const float FINE_TILT = 0.10;

// How far wind ripples lean the surface at `p` (metres along the water) as slopes along x and y: crossing wave trains
// bent by one another, each dropped once it is too fine for the screen, where a pixel covers `grain` metres.
vec2 ripples(vec2 p, float grain, float time) {
	vec2 q = p + 0.30 * vec2(sin(p.y * 0.83 + time * 0.37), cos(p.x * 0.71 - time * 0.29));
	vec4 k = vec4(5.3, 9.1, 16.7, 29.0);
	vec4 kept = 1.0 - smoothstep(vec4(0.7), vec4(2.0), grain * k);
	vec4 wave = cos(vec4(dot(q, vec2(0.86, 0.51)), dot(q, vec2(-0.42, 0.91)), dot(q, vec2(0.97, -0.24)), dot(q, vec2(0.13, 0.99))) * k
		+ time * vec4(1.7, 2.3, 3.4, 4.6)) * vec4(0.016, 0.014, 0.011, 0.009) * kept;
	return vec2(wave.x * 0.86 - wave.y * 0.42 + wave.z * 0.97 + wave.w * 0.13, wave.x * 0.51 + wave.y * 0.91 - wave.z * 0.24 + wave.w * 0.99);
}

// What stands in the mirror instead of the sky for light thrown back `up` parts up, with the sun `sun_high` parts up and
// `green` of the land grown over: its light, and in alpha how much of the sky it hides.
vec4 land_in_mirror(float up, float sun_high, float green) {
	float lit = 0.02 + 0.9 * clamp(sun_high * 1.8, 0.0, 1.0);
	return vec4(mix(LAND_BARE, LAND_GREEN, green) * lit, (1.0 - smoothstep(LAND_HIGH.x, LAND_HIGH.y, up)) * LAND_SHOWS);
}

// What is thrown back at the angle whose cosine is `facing`.
float mirrored(float facing) {
	return MIRROR + (1.0 - MIRROR) * pow(1.0 - clamp(facing, 0.0, 1.0), 5.0);
}
