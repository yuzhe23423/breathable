shader_type spatial;
render_mode unshaded, shadows_disabled;
// machine_fire: the inside of a furnace, firebrick glowing from its hottest spot outward and breathing with the fire.
// Author: Claude, for Breathable. Per corner: UV in metres, COLOR.r how hot (0..1), COLOR.g how far in from the mouth (0..1).
// Target: Forward+ on a desktop GPU; budget: 3 texture reads.

uniform sampler2DArray skin_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float energy : hint_range(0.0, 16.0) = 2.7;

// MachineSkins.Stuff.BRICK, and metres one repeat of it covers here.
const float BRICK = 5.0;
const float TILE = 0.30;
// One firebrick with its joint, in metres.
const vec2 COURSE = vec2(0.115, 0.052);
const vec3 DULL = vec3(0.23, 0.030, 0.005);
const vec3 ORANGE = vec3(0.92, 0.215, 0.032);
const vec3 YELLOW = vec3(1.0, 0.54, 0.165);
const vec3 WHITE = vec3(1.0, 0.82, 0.50);

void fragment() {
	vec4 grain = texture(skin_colour, vec3(UV / TILE, BRICK));
	vec4 moving = texture(noise_map, UV / 0.60 + vec2(TIME * 0.017, TIME * 0.050));
	vec2 wall = UV / COURSE;
	wall.x += 0.5 * step(0.5, fract(wall.y * 0.5));
	vec2 to_joint = (0.5 - abs(fract(wall) - 0.5)) * COURSE;
	float joint = 1.0 - smoothstep(0.0015, 0.0050, min(to_joint.x, to_joint.y));
	float beat = 0.95 + 0.05 * sin(TIME * 6.1 + moving.r * 6.0) * sin(TIME * 2.3);
	float light = dot(grain.rgb, vec3(0.33));
	float heat = clamp(COLOR.r + (moving.g - 0.5) * 0.20 + (light - 0.66) * 0.30, 0.0, 1.0);
	vec3 c = mix(DULL, ORANGE, smoothstep(0.02, 0.34, heat));
	c = mix(c, YELLOW, smoothstep(0.34, 0.66, heat));
	c = mix(c, WHITE, smoothstep(0.66, 0.96, heat));
	// Joints and pits read dark where the brick is cooler and drown in the glow where it is hottest.
	float drowned = smoothstep(0.16, 0.70, heat);
	c *= mix(1.0, 0.42 + 0.8 * light, 1.0 - 0.85 * drowned) * (1.0 - joint * 0.45 * (1.0 - drowned));
	ALBEDO = c * energy * beat * mix(0.35, 1.15, heat) * mix(0.55, 1.0, COLOR.g);
}
