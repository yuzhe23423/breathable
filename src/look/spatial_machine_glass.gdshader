shader_type spatial;
// machine_glass: the clear panes, tubes and windows of a machine. What stands behind shows through, dimmer where one looks along
// the wall of the glass; the sky, the sun and lamps stand in it at full strength however clear it is. Author: Claude, for Breathable.
// Vertex colours (authored as sRGB) are the tint of what the glass swallows, their alpha how readily dust stays on it; CUSTOM0
// holds in g the share of light it swallows seen straight on, in b how smooth it is and in a how much of its mirror a coating takes
// away. UV is its place in metres.
// Target: Forward+ on a desktop GPU; budget: 1 texture read.
render_mode cull_disabled, depth_draw_never;

#include "res://src/look/mars_light.gdshaderinc"

// The colour of settled dust (linear), and how much a storm has added (0..1).
global uniform vec3 mars_dust_color;
global uniform float mars_hull_dust;

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

varying vec3 v_tint;
varying vec3 v_up;
varying flat vec3 v_glass;

// The share of light one face of glass throws back seen straight on.
const float FACE = 0.040;
// Light runs at most this many times as far through its wall as straight across it.
const float LONGEST = 7.0;
// The film left by wiping: metres one repeat of it covers, how much it hides at least and at most, and how much rougher it is.
const float FILM_TILE = 0.7;
const vec2 FILM = vec2(0.004, 0.050);
const float FILM_ROUGH = 0.45;
// A storm's dust hides this much of it.
const float STORM = 0.85;

void vertex() {
	v_tint = srgb_to_linear(COLOR.rgb);
	v_glass = vec3(CUSTOM0.g, 1.0 - CUSTOM0.b, 1.0 - CUSTOM0.a);
	v_up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float once = FACE + (1.0 - FACE) * pow(1.0 - facing, 5.0);
	// Both faces of the wall throw light back.
	float mirror = 2.0 * once / (1.0 + once) * v_glass.z;
	float through = pow(1.0 - v_glass.x, min(1.0 / max(facing, 0.01), LONGEST));
	float hides = 1.0 - (1.0 - mirror) * through;
	vec4 wiped = texture(noise_map, UV / FILM_TILE);
	float film = mix(FILM.x, FILM.y, smoothstep(0.35, 0.80, wiped.r * 0.65 + wiped.b * 0.35)) * min(1.0 / max(facing, 0.01), 3.0);
	film = max(film, mars_hull_dust * STORM * clamp(0.6 + 0.4 * dot(NORMAL, v_up) + (wiped.g - 0.5) * 0.6, 0.0, 1.0)) * COLOR.a;
	float all = 1.0 - (1.0 - hides) * (1.0 - film);
	// Only the share `all` of what is worked out here is seen, so the mirror is a metal that much stronger.
	float metal = mirror * (1.0 - film) / all;
	ALPHA = all;
	METALLIC = metal;
	ALBEDO = mix(mix(v_tint, mars_dust_color, film / max(film + hides - mirror, 1e-4)), vec3(1.0), metal);
	ROUGHNESS = clamp(v_glass.y + film * FILM_ROUGH, 0.02, 1.0);
	SPECULAR = 0.0;
}
