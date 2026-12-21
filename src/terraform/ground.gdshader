shader_type spatial;
// Crater ground: baked vertex colours (authored as sRGB hex) with a moss tint mixed in by a
// uniform, so the mesh is never rebuilt. Faces turn green one by one as `moss` rises 0..1, and
// faces inside a growing patch around a greening machine (`patches`: x, z, radius) turn green too.
// Frosted cap faces carry 1 - frost in the vertex alpha: as `cap_thaw` rises 0..1 their frost thins
// face by face to `thaw_color`, and moss takes them more slowly (`cap_moss_scale`).
// On the spherical Mars (`on_planet`, ADR-0002) the ground is planet tiles: UV2 carries the site's local (x, z) in
// place of the world's, up is away from the planet's centre, and UV.y is the site's blend weight, which fades every
// terraform effect out where the site's ground fades into the real ground. Tiles there geomorph between levels
// (planet_morph.gdshaderinc).

uniform float moss : hint_range(0.0, 1.0) = 0.0;
uniform float moss_strength : hint_range(0.0, 1.0) = 0.85;
uniform vec3 moss_dark : source_color = vec3(0.29, 0.48, 0.2);
uniform vec3 moss_light : source_color = vec3(0.53, 0.66, 0.3);
// Size must match TerrainPaint.MAX_PATCHES.
uniform vec4 patches[32];
uniform int patch_count = 0;
uniform float patch_strength : hint_range(0.0, 1.0) = 0.9;
uniform float cap_thaw : hint_range(0.0, 1.0) = 0.0;
uniform float thaw_strength : hint_range(0.0, 1.0) = 0.75;
uniform vec3 thaw_color : source_color = vec3(0.16, 0.24, 0.29);
uniform float cap_moss_scale : hint_range(0.0, 1.0) = 0.5;
// Plains lava-flow hollows carry their depth (0..1) in UV.x: they wet with `cap_thaw` like frost and
// take moss early as `hollow_moss` rises 0..1.
uniform float hollow_moss : hint_range(0.0, 1.0) = 0.0;
// A soft world-space grain (`world.surface` detail_*) varies the shade within a face up close, so big
// facets do not read as plain fills; it fades out by `detail_far` metres from the camera.
uniform float detail_amount : hint_range(0.0, 1.0) = 0.0;
uniform float detail_scale = 1.0;
uniform float detail_far = 40.0;

uniform bool on_planet = false;

varying flat float v_patch;
varying flat vec2 v_cell;
varying float v_up;
varying float v_hollow;
varying float v_site;

#include "res://src/planet/planet_morph.gdshaderinc"

// The ground's specular in a site (Godot's default, the flat game's look); on the planet it fades to the open
// planet's toward the site's edge.
const float SITE_SPECULAR = 0.5;

// Same transfer curve StandardMaterial3D.vertex_color_is_srgb applies.
vec3 srgb_to_linear(vec3 c) {
	vec3 low = c / 12.92;
	vec3 high = pow((c + vec3(0.055)) / 1.055, vec3(2.4));
	return mix(high, low, step(c, vec3(0.04045)));
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	if (on_planet) {
		morph_tile(VERTEX, NORMAL, COLOR, CUSTOM0, CUSTOM1, CUSTOM2);
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = on_planet ? UV2 : world.xz;
	v_patch = fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
	v_cell = p;
	v_up = on_planet ? dot(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize(world)) : NORMAL.y;
	v_hollow = UV.x;
	v_site = on_planet ? UV.y : 1.0;
}

void fragment() {
	vec3 base = srgb_to_linear(COLOR.rgb);
	float near = 1.0 - smoothstep(detail_far * 0.5, detail_far, length(VERTEX));
	float grain = 0.65 * value_noise(v_cell * detail_scale) + 0.35 * value_noise(v_cell * detail_scale * 3.1 + 17.0);
	base *= 1.0 + detail_amount * clamp((grain - 0.5) * 3.0, -1.0, 1.0) * near;
	float frost = 1.0 - COLOR.a;
	float thawed = clamp((cap_thaw - v_patch * 0.6) / 0.4, 0.0, 1.0);
	base = mix(base, thaw_color, max(frost, v_hollow) * thawed * thaw_strength * v_site);
	float covered = clamp((moss - v_patch * 0.6) / 0.4, 0.0, 1.0) * mix(1.0, cap_moss_scale, frost);
	covered = max(covered, v_hollow * clamp((hollow_moss - v_patch * 0.6) / 0.4, 0.0, 1.0));
	// Per-face position and jitter keep the patch edge ragged and low-poly.
	float patched = 0.0;
	for (int i = 0; i < patch_count; i++) {
		float edge = patches[i].z * (0.75 + 0.35 * v_patch);
		patched = max(patched, clamp((edge - distance(v_cell, patches[i].xy)) / 1.5, 0.0, 1.0));
	}
	float flat_ground = smoothstep(0.55, 0.85, v_up);
	vec3 green = mix(moss_dark, moss_light, v_patch);
	ALBEDO = mix(base, green, max(covered * moss_strength, patched * patch_strength) * flat_ground * v_site);
	ROUGHNESS = 1.0;
	SPECULAR = on_planet ? mix(PLANET_GROUND_SPECULAR, SITE_SPECULAR, v_site) : SITE_SPECULAR;
}
