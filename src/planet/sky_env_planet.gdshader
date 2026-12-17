shader_type sky;
// sky_env_planet: the sky over the spherical Mars (ADR-0002 decision 7, story 053). Author: Claude, for Breathable.
// Target: Forward+ (desktop), one sky pass per frame, no texture reads; budget: a handful of dot products per pixel.
// The horizon-to-zenith gradient follows the local up at the camera (`up_dir`, set every frame by PlanetView), day
// and night follow the sun's height above that horizon, and `in_space` (0 on the ground, 1 above the atmosphere)
// fades the sky to black so the planet shows against space.

// Sun height (dot with up) where night ends and full day begins.
const float NIGHT_END = -0.12;
const float DAY_FULL = 0.25;
// View height (dot with up) where the horizon colour starts and the zenith colour is reached.
const float HORIZON_FROM = -0.05;
const float ZENITH_AT = 0.6;
// How close to the sun the blue sunset glow reaches, and how much of it daylight keeps.
const float GLOW_FROM = 0.985;
const float GLOW_DAY_KEEP = 0.3;
const float SUN_BRIGHTNESS = 4.0;
const float SUN_EDGE = 0.00025;

group_uniforms frame;
uniform vec3 up_dir = vec3(0.0, 1.0, 0.0);
uniform float in_space : hint_range(0.0, 1.0) = 0.0;
group_uniforms;

group_uniforms colours;
uniform vec3 day_zenith : source_color = vec3(0.79, 0.57, 0.36);
uniform vec3 day_horizon : source_color = vec3(0.92, 0.73, 0.49);
uniform vec3 night_zenith : source_color = vec3(0.01, 0.01, 0.02);
uniform vec3 night_horizon : source_color = vec3(0.04, 0.03, 0.04);
uniform vec3 sunset_glow : source_color = vec3(0.35, 0.45, 0.65);
uniform vec3 sun_color : source_color = vec3(1.0, 0.94, 0.86);
// Cosine of the sun disc's angular radius.
uniform float sun_size : hint_range(0.999, 1.0) = 0.9997;
group_uniforms;

void sky() {
	float e = dot(EYEDIR, up_dir);
	float sun_up = LIGHT0_ENABLED ? dot(LIGHT0_DIRECTION, up_dir) : -1.0;
	float day = smoothstep(NIGHT_END, DAY_FULL, sun_up);
	float toward_sun = LIGHT0_ENABLED ? dot(EYEDIR, LIGHT0_DIRECTION) : -1.0;
	vec3 zenith = mix(night_zenith, day_zenith, day);
	vec3 horizon = mix(night_horizon, day_horizon, day);
	vec3 col = mix(horizon, zenith, smoothstep(HORIZON_FROM, ZENITH_AT, e));
	col += sunset_glow * smoothstep(GLOW_FROM, 1.0, toward_sun) * (1.0 - day * (1.0 - GLOW_DAY_KEEP));
	col = mix(col, vec3(0.0), in_space);
	col += sun_color * SUN_BRIGHTNESS * smoothstep(sun_size, sun_size + SUN_EDGE, toward_sun);
	COLOR = col;
}
