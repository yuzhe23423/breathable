shader_type spatial;
// mineral: what a deposit is made of: rock, clay, salt, crystals, metal-bearing ore and ice. Author: Claude, for Breathable.
// The mesh's vertex colours (authored as sRGB) give each part its colour; the broken-stone picture gives it grain, as much
// as `grain` says; dust in the ground's colour lies on top and banks against the foot. Ice and crystals let light
// `through`.
// Target: Forward+ on a desktop GPU; budget: 2 to 6 texture reads.

#include "res://src/look/stone_grain.gdshaderinc"

global uniform vec3 mars_dust_color;
global uniform bool mars_round;

group_uniforms mineral;
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough : hint_range(0.0, 1.0) = 0.9;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float grain : hint_range(0.0, 1.0) = 1.0;
uniform float glow : hint_range(0.0, 4.0) = 0.0;
uniform float through : hint_range(0.0, 1.0) = 0.0;
uniform float dust : hint_range(0.0, 1.0) = 0.5;
// Metres one repeat of the stone covers.
uniform float tile : hint_range(0.1, 6.0) = 0.9;
group_uniforms;

varying vec3 v_at;
varying vec3 v_normal;
varying vec3 v_world_normal;
varying float v_foot;
varying flat vec3 v_x;
varying flat vec3 v_y;
varying flat vec3 v_z;
varying flat vec3 v_up;
varying flat vec3 v_base;

// Height of the dust bank round the foot, in metres.
const float BANK = 0.06;
// Share of the authored colours' strength that is kept: minerals in the open are paler than their samples.
const float VIVID = 0.74;
const float BUMP = 1.5;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_at = VERTEX * size;
	v_normal = NORMAL;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_x = MODEL_MATRIX[0].xyz / size.x;
	v_y = MODEL_MATRIX[1].xyz / size.y;
	v_z = MODEL_MATRIX[2].xyz / size.z;
	v_up = mars_round ? normalize(world) : vec3(0.0, 1.0, 0.0);
	v_foot = v_at.y;
	vec3 own = srgb_to_linear(COLOR.rgb) * tint;
	v_base = mix(vec3(dot(own, LUMINANCE)), own, VIVID);
}

void fragment() {
	Grain g = read_grain(v_at, normalize(v_normal), tile);
	vec3 normal = normalize(v_world_normal + (v_x * g.tilt.x + v_y * g.tilt.y + v_z * g.tilt.z) * grain * BUMP);
	// The stone's own hue is mostly left out, so a yellow crust stays yellow.
	vec3 fleck = mix(vec3(dot(g.color, LUMINANCE)), g.color, 0.3);
	vec3 base = v_base * mix(vec3(1.0), fleck * mix(0.66, 1.08, g.high), grain);
	float lying = smoothstep(0.62, 1.0, dot(normal, v_up) + (0.5 - g.high) * 0.55) * dust;
	lying = max(lying, (1.0 - smoothstep(0.0, BANK, v_foot + (0.5 - g.high) * BANK)) * min(dust * 1.6, 0.9));
	ALBEDO = mix(base, mars_dust_color * (0.8 + 0.4 * g.high), lying);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = clamp(mix(rough * (0.8 + 0.4 * (1.0 - g.high) * grain + 0.2 * (1.0 - grain)), 0.95, lying), 0.05, 1.0);
	METALLIC = metal * (1.0 - lying);
	SPECULAR = 0.5;
	AO = mix(1.0, clamp(g.open, 0.0, 1.0), grain);
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = v_base * glow * (1.0 - lying);
	BACKLIGHT = v_base * through * (1.0 - lying);
}
