shader_type sky;
render_mode use_debanding;
// sky_env_mars: the dusty sky. Author: Claude, for Breathable. WorldLook sets the colours (terraform stage, night) and
// the light; the dust's glow follows the sun, thin cirrus drifts high up, and the air thickens toward the horizon, where
// the fog takes the same colour. On the round planet PlanetView turns it to the local up and lowers its horizon with
// height; above the air it is black but for a thin lit rim round the planet.
// Target: Forward+ on a desktop GPU; budget: 3 texture reads.

#include "res://src/look/mars_sky.gdshaderinc"

group_uniforms colours;
uniform vec3 sky_top_color : source_color = vec3(0.66, 0.50, 0.36);
uniform vec3 sky_horizon_color : source_color = vec3(0.92, 0.77, 0.58);
uniform vec3 ground_horizon_color : source_color = vec3(0.76, 0.62, 0.47);
uniform vec3 ground_bottom_color : source_color = vec3(0.49, 0.37, 0.24);
group_uniforms light;
uniform float energy : hint_range(0.0, 8.0) = 2.7;
// 1 in full daylight, 0 at night; 1 with the sun on the horizon; how much of the sky shows through a dust storm.
uniform float daylight : hint_range(0.0, 1.0) = 1.0;
uniform float dusk : hint_range(0.0, 1.0) = 0.0;
uniform float clear_air : hint_range(0.0, 1.0) = 1.0;
group_uniforms place;
// The local up, east along the ground, the up part of the way to the horizon (below 0 from high over the round planet),
// and 0 on the ground .. 1 above the air.
uniform vec3 up_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 east_dir = vec3(1.0, 0.0, 0.0);
uniform float horizon : hint_range(-1.0, 0.0) = 0.0;
uniform float in_space : hint_range(0.0, 1.0) = 0.0;
group_uniforms clouds;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.2;
uniform sampler2D cloud_noise : filter_linear_mipmap, repeat_enable;
group_uniforms;

// How quickly the horizon's haze thins with height, on the ground and seen from above the air, and what is left of its
// light there.
const float HAZE_POWER = 5.0;
const float RIM_POWER = 260.0;
const float RIM_LIGHT = 0.22;
// How far under the horizon its haze still shows.
const float HAZE_BELOW = 0.06;
// The cloud sheet as a flat ceiling: how far it reaches toward the horizon, and metres-free scales of its cover, its
// streaks and the bend in them.
const float CEILING_BEND = 0.16;
const float COVER_SCALE = 0.045;
const vec2 STREAK_SCALE = vec2(0.055, 0.19);
const mat2 WIND = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82));
const float STREAK_BEND = 0.09;
const vec3 CLOUD_WHITE = vec3(1.0, 0.97, 0.93);
const float GRAIN = 0.022;
// The Milky Way: the way its plane faces, two axes in that plane, how thin the band is, and its light.
const vec3 GALAXY = vec3(0.59, 0.34, 0.73);
const vec3 GALAXY_X = vec3(0.78, 0.0, -0.63);
const vec3 GALAXY_Y = vec3(-0.21, 0.94, -0.27);
const float GALAXY_THIN = 16.0;
const vec3 GALAXY_LIGHT = vec3(0.0050, 0.0054, 0.0066);

void sky() {
	float rise = dot(EYEDIR, up_dir);
	float up = (rise - horizon) / (1.0 - horizon);
	float air = 1.0 - in_space;
	vec3 haze = sky_horizon_color;
	if (in_space > 0.0) {
		// The sun's height over the spot where this line of sight comes closest to the planet.
		float sun_up = LIGHT0_ENABLED ? dot(normalize(up_dir - min(rise, 0.0) * EYEDIR), LIGHT0_DIRECTION) : -1.0;
		haze *= mix(1.0, RIM_LIGHT * smoothstep(-0.10, 0.25, sun_up), in_space);
	}
	vec3 col = mix(sky_top_color * air * air, haze, pow(1.0 - clamp(up, 0.0, 1.0), mix(HAZE_POWER, RIM_POWER, in_space)));
	vec3 below = mix(ground_bottom_color, ground_horizon_color, smoothstep(-0.30, 0.0, up)) * air;
	col = mix(below, col, smoothstep(-HAZE_BELOW, 0.0, up));
	float mu = LIGHT0_ENABLED ? dot(EYEDIR, LIGHT0_DIRECTION) : -1.0;
	float lit = daylight * clear_air;
	vec3 halo = LIGHT0_ENABLED ? sun_halo(mu, up, dusk) * air : vec3(0.0);
	col += halo * lit;
	if (up > 0.0) {
		vec2 at = WIND * vec2(dot(EYEDIR, east_dir), dot(EYEDIR, cross(east_dir, up_dir))) / (up + CEILING_BEND);
		vec4 wide = texture(cloud_noise, at * COVER_SCALE);
		float streak = texture(cloud_noise, at * STREAK_SCALE + (wide.gb - 0.5) * STREAK_BEND).r;
		float fine = texture(cloud_noise, at * STREAK_SCALE * 3.7 + (wide.rg - 0.5) * STREAK_BEND * 2.0).g;
		float body = smoothstep(0.62 - 0.34 * cloud_cover, 0.95, wide.r * 0.5 + streak * 0.45 + fine * 0.16);
		float cloud = body * cloud_cover * smoothstep(0.02, 0.22, up) * air;
		vec3 white = CLOUD_WHITE * dot(sky_horizon_color, vec3(0.30, 0.59, 0.11)) * 1.15 + halo * daylight * 0.8;
		col = mix(col, white, cloud * clear_air * 0.75);
	}
	if (!AT_CUBEMAP_PASS) {
		float dark = max((1.0 - daylight) * clear_air * smoothstep(0.02, 0.45, up), in_space);
		if (dark > 0.0) {
			float across = dot(EYEDIR, GALAXY);
			vec2 at = vec2(atan(dot(EYEDIR, GALAXY_Y), dot(EYEDIR, GALAXY_X)) / TAU * 3.0, across * 0.8);
			vec4 cloud = textureLod(cloud_noise, at, 1.0);
			float lanes = smoothstep(0.45, 0.70, textureLod(cloud_noise, at * 3.0 + 0.4, 1.0).g) * exp(-across * across * 90.0);
			float band = exp(-across * across * GALAXY_THIN) * (0.25 + 1.3 * cloud.r * cloud.g) * (1.0 - 0.75 * lanes);
			col += GALAXY_LIGHT * band * dark;
		}
		col += sun_disc(mu, dusk) * max(lit * step(-0.01, up), in_space);
		col *= 1.0 + (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) * GRAIN;
	}
	COLOR = col * energy;
}
