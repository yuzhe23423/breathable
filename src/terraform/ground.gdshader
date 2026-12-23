shader_type spatial;
render_mode specular_disabled;
// ground: a site's ground. Author: Claude, for Breathable. The mesh's vertex colours (authored as sRGB hex) carry the
// site's palette and mars_ground.gdshaderinc lays Mars's regolith, stones and rock over them; terraforming melts the
// lying frost and mixes in lichen and moss by uniforms, so the mesh is never rebuilt. Moss spreads patch by patch as
// `moss` rises 0..1, and round greening machines (`patches`: x, z, radius). As `pools` rises 0..1 meltwater fills the low spots, whose depth below the ground
// round them CUSTOM3.b carries, and the ground round the `lake` is wet.
// Frosted cap ground carries 1 - frost in the vertex alpha: as `cap_thaw` rises 0..1 its frost thins to `thaw_color`,
// and moss takes it more slowly (`cap_moss_scale`). CUSTOM3.r is how stony the ground is, CUSTOM3.g how open to the sky
// (carved cliffs darken in their recesses).
// On the spherical Mars (`on_planet`, ADR-0002) the ground is planet tiles: UV2 carries the site's local (x, z), up is
// away from the planet's centre, and UV.y is the site's blend weight, which fades every terraform effect out where the
// site's ground fades into the real ground. Tiles there geomorph between levels (planet_morph.gdshaderinc).
// Target: Forward+ on a desktop GPU; budget: about 20 texture reads near the eye, 6 far off or under moss.

#include "res://src/look/mars_ground.gdshaderinc"
#include "res://src/planet/planet_morph.gdshaderinc"
#include "res://src/planet/planet_ground_map.gdshaderinc"
#include "res://src/look/water.gdshaderinc"

group_uniforms pools;
uniform float pools : hint_range(0.0, 1.0) = 0.0;
uniform vec3 pool_color : source_color = vec3(0.18, 0.64, 0.65);
// The lake of a flat site: its middle (x, z), how far its wet shore may reach from there, and its level, all in metres.
uniform vec4 lake = vec4(0.0);
group_uniforms frost;
// Thin frost lying on home's ground: 1 before terraforming, melting patch by patch as it falls to 0.
uniform float frost_lying : hint_range(0.0, 1.0) = 0.0;
group_uniforms moss;
uniform float moss : hint_range(0.0, 1.0) = 0.0;
uniform float moss_strength : hint_range(0.0, 1.0) = 0.85;
uniform vec3 moss_dark : source_color = vec3(0.29, 0.48, 0.2);
uniform vec3 moss_light : source_color = vec3(0.53, 0.66, 0.3);
// Size must match TerrainPaint.MAX_PATCHES.
uniform vec4 patches[32];
uniform int patch_count = 0;
uniform float patch_strength : hint_range(0.0, 1.0) = 0.9;
group_uniforms thaw;
uniform float cap_thaw : hint_range(0.0, 1.0) = 0.0;
uniform float thaw_strength : hint_range(0.0, 1.0) = 0.75;
uniform vec3 thaw_color : source_color = vec3(0.16, 0.24, 0.29);
uniform float cap_moss_scale : hint_range(0.0, 1.0) = 0.5;
// Plains lava-flow hollows carry their depth (0..1) in UV.x: they wet with `cap_thaw` like frost and
// take moss early as `hollow_moss` rises 0..1.
uniform float hollow_moss : hint_range(0.0, 1.0) = 0.0;
group_uniforms;

uniform bool on_planet = false;

varying vec3 v_at;
varying vec3 v_normal;
varying vec2 v_local;
varying float v_hollow;
varying float v_site;
varying float v_stones;
varying float v_open;
varying float v_low;
varying vec3 v_east;
varying vec3 v_up;
varying vec3 v_south;
varying float v_sunlit;

// Bright, bluish water ice under thin dust.
const vec3 FROST_COLOR = vec3(0.60, 0.68, 0.74);
// Lying frost keeps to patches: this much of it is lost to the noise, and it holds out on ground that leans away from
// the noon sun and in the low spots between stones.
const float FROST_PATCHES = 0.70;
const float FROST_SHADE = 1.6;
const float FROST_LOW = 0.45;
const float FROST_BROAD = 0.5;
const float FROST_FADE = 0.30;
const vec2 FROST_THICK = vec2(0.66, 0.90);
// Between which values of the mesh's own frost it comes in, its edge at 0.5 (Terrain.ICE_SOFT); how much the noise and the
// stones break that edge up, where the frost changes by this much a metre (an even veil of frost has no edge); and how
// light frost is: at its darkest, and what the grains and the noise add.
const vec2 ICE_EDGE = vec2(0.44, 0.56);
const vec2 ICE_RAGGED = vec2(0.09, 0.09);
const vec2 ICE_LEAN = vec2(0.01, 0.03);
// Ice laid bare in a scarp against frost, and how much of the ground's dust lies in it at the most.
const vec3 ICE_TONE = vec3(0.70, 0.80, 0.90);
const float ICE_DUST = 0.55;
const vec3 FROST_LIGHT = vec3(0.70, 0.34, 0.20);
// Share of the moss's rise over which each spot greens; the rest staggers the spots.
const float GREENING = 0.4;
// Parched moss, how far it takes over in the driest patches, and how much less lichen a wall carries.
const vec3 MOSS_DRY = vec3(0.146, 0.102, 0.038);
const float PARCHED = 0.75;
const float WALL_LICHEN = 0.8;
// How ragged the moss's edge is.
const float MOSS_RAGGED = 0.8;
// Metres below the ground round it that CUSTOM3.b reads 1 for (Terrain.LOW_SPAN), how low a spot must lie to hold water
// before the first and at the last of the melt, and how much of that a slope takes off.
const float LOW_SPAN = 1.0;
const vec2 POOL_LOW = vec2(0.86, 0.42);
const float POOL_SLOPE = 9.0;
// Height over the water, in metres, up to which its bank is wet, and what is left of wet ground's colour.
const float BANK = 0.10;
const float SHORE = 0.35;
const vec3 WET = vec3(0.48, 0.44, 0.42);

void vertex() {
	if (on_planet) {
		morph_tile(VERTEX, NORMAL, COLOR, CUSTOM0, CUSTOM1, CUSTOM2);
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_at = world;
	v_east = vec3(1.0, 0.0, 0.0);
	v_up = vec3(0.0, 1.0, 0.0);
	v_south = vec3(0.0, 0.0, 1.0);
	v_local = world.xz;
	if (on_planet) {
		v_at = planet_ground_at(world, MODEL_MATRIX[3].xyz, v_east, v_up, v_south);
		v_local = UV2;
	}
	v_normal = vec3(dot(normal, v_east), dot(normal, v_up), dot(normal, v_south));
	v_hollow = UV.x;
	v_site = on_planet ? UV.y : 1.0;
	v_stones = CUSTOM3.r;
	v_open = CUSTOM3.g;
	v_low = CUSTOM3.b * LOW_SPAN;
}

// How far each spot has greened when the whole has risen to `amount`.
float spread(float amount, float mottle) {
	return clamp((amount - mottle * (1.0 - GREENING)) / GREENING, 0.0, 1.0);
}

void fragment() {
	vec3 sun = vec3(dot(mars_sun_dir, v_east), dot(mars_sun_dir, v_up), dot(mars_sun_dir, v_south));
	vec4 noise = ground_noise_at(v_at.xz);
	float frost = smoothstep(ICE_EDGE.x, ICE_EDGE.y, 1.0 - COLOR.a);
	float mottle = smoothstep(0.25, 0.75, noise.r);
	float covered = spread(moss, mottle) * mix(1.0, cap_moss_scale, frost);
	covered = max(covered, v_hollow * spread(hollow_moss, mottle));
	float patched = 0.0;
	for (int i = 0; i < patch_count; i++) {
		// Each patch's rim is broken up by the mottling.
		float edge = patches[i].z * (0.75 + 0.35 * mottle);
		patched = max(patched, clamp((edge - distance(v_local, patches[i].xy)) / 1.5, 0.0, 1.0));
	}
	float green = max(covered * moss_strength, patched * patch_strength) * v_site;
	GroundLook look = lay_ground(v_at, normalize(v_normal), srgb_to_linear(COLOR.rgb), v_stones, length(VERTEX), sun, noise, green);
	green *= 1.0 - look.steep;
	float grain = length(fwidth(v_at.xz));
	float edged = smoothstep(ICE_LEAN.x, ICE_LEAN.y, fwidth(COLOR.a) / max(grain, 0.0001));
	frost = smoothstep(ICE_EDGE.x, ICE_EDGE.y, 1.0 - COLOR.a + dot(vec2(look.mottle - 0.5, 0.5 - look.detail), ICE_RAGGED) * edged);
	vec3 rime = FROST_COLOR * (FROST_LIGHT.x + FROST_LIGHT.y * look.detail + FROST_LIGHT.z * look.grit);
	// Water keeps to the lowest spots; the stones and grit in it break its shore.
	float deep = -1.0;
	if (pools > 0.0) {
		deep = v_low - mix(POOL_LOW.x, POOL_LOW.y, pools) - (1.0 - v_normal.y) * POOL_SLOPE + (0.5 - look.detail) * 0.05
			+ (look.mottle - 0.5) * 0.08 - (1.0 - v_site) - frost;
	}
	float wet = smoothstep(-BANK, 0.0, deep);
	if (!on_planet && distance(v_local, lake.xy) < lake.z) {
		wet = max(wet, 1.0 - smoothstep(0.02, SHORE, v_at.y - lake.w + (look.mottle - 0.5) * 0.2));
	}
	vec3 earth = look.albedo * mix(vec3(1.0), DAMP_EARTH, moss * v_site * (1.0 - look.steep)) * mix(vec3(1.0), WET, wet);
	vec3 bare = mix(rime * ICE_TONE, earth, ICE_DUST * smoothstep(0.35, 0.65, look.patchy * 0.4 + look.mottle * 0.6));
	vec3 albedo = mix(earth, mix(rime, bare, edged), frost * 0.92);
	if (frost_lying > 0.0) {
		float cold = look.patchy * 0.6 + look.mottle * 0.4 - FROST_PATCHES - v_normal.z * FROST_SHADE + (0.5 - look.detail) * FROST_LOW
			+ (look.broad - 0.5) * FROST_BROAD;
		float lying = smoothstep(0.0, FROST_FADE, cold + (frost_lying - 1.0) * 0.6) * (1.0 - look.steep) * v_site;
		albedo = mix(albedo, rime, lying * mix(FROST_THICK.x, FROST_THICK.y, look.grit));
	}
	if (mars_lichen > 0.0 && look.stony > 0.05 && look.open) {
		// On a wall it is read along the wall and up it.
		vec3 at_dx = dFdx(v_at);
		vec3 at_dy = dFdy(v_at);
		bool wall = v_normal.y < 0.7;
		vec2 uv = wall ? vec2(v_at.x + v_at.z, v_at.y) : v_at.xz;
		vec2 uv_dx = wall ? vec2(at_dx.x + at_dx.z, at_dx.y) : at_dx.xz;
		vec2 uv_dy = wall ? vec2(at_dy.x + at_dy.z, at_dy.y) : at_dy.xz;
		float take = mars_lichen * look.stony * (0.40 + 0.30 * mottle);
		if (wall) {
			// It keeps to patches there, and to the ledges.
			vec4 where = textureGrad(ground_noise, uv / 7.0, uv_dx / 7.0, uv_dy / 7.0);
			take = mars_lichen * WALL_LICHEN * smoothstep(0.36, 0.80, where.r * 0.6 + where.g * 0.4 + max(look.normal.y, 0.0) * 0.25);
		}
		vec4 lichen = lichen_at(uv, uv_dx, uv_dy, take, look.patchy);
		albedo = mix(albedo, lichen.rgb, lichen.a * v_site);
	}
	float thawed = spread(cap_thaw, mottle);
	albedo = mix(albedo, thaw_color, max(frost, v_hollow) * thawed * thaw_strength * v_site);
	if (green > 0.01) {
		vec2 uv = v_at.xz / DETAIL_TILE;
		vec2 uv_dx = dFdx(v_at).xz / DETAIL_TILE;
		vec2 uv_dy = dFdy(v_at).xz / DETAIL_TILE;
		vec4 leaf = textureGrad(ground_albedo, vec3(uv, MOSS), uv_dx, uv_dy);
		vec4 leaf_n = textureGrad(ground_normal, vec3(uv, MOSS), uv_dx, uv_dy);
		// Cushions close over the soil from the high ones down.
		float over = smoothstep(0.0, 0.30, leaf.a + green * 1.25 + (look.grit - 0.5) * MOSS_RAGGED * (1.0 - green) - 1.0);
		vec3 tint = mix(moss_dark, moss_light, smoothstep(0.2, 0.8, leaf.a + (mottle - 0.5) * 0.5));
		tint = mix(tint, MOSS_DRY, smoothstep(0.45, 0.85, look.patchy + (0.5 - mottle) * 0.4) * PARCHED);
		albedo = mix(albedo, mix(vec3(dot(leaf.rgb / MOSS_MEAN, LUMINANCE)), leaf.rgb / MOSS_MEAN, 0.5) * tint, over);
		vec2 leaf_lean = leaf_n.xy * 2.0 - 1.0;
		look.normal = normalize(mix(look.normal, normalize(v_normal + vec3(leaf_lean.x, 0.0, leaf_lean.y)), over));
		look.occlusion = mix(look.occlusion, leaf_n.a, over);
	}
	float water = smoothstep(0.0, 0.015, deep);
	if (water > 0.0) {
		vec2 lean = ripples(v_at.xz, grain, TIME) * 0.6;
		vec3 still = normalize(vec3(-lean.x, 1.0, -lean.y));
		vec3 up = (VIEW_MATRIX * vec4(v_up, 0.0)).xyz;
		still = normalize(still + vec3(dot(VIEW, (VIEW_MATRIX * vec4(v_east, 0.0)).xyz), dot(VIEW, up), dot(VIEW, (VIEW_MATRIX * vec4(v_south, 0.0)).xyz))
			* FINE_TILT * 0.4 * smoothstep(0.02, 0.35, grain));
		float body = 1.0 - exp(-MURK * deep * 2.0 / max(dot(VIEW, up), 0.15));
		albedo = mix(albedo, mix(albedo * WET, pool_color * GLOW_BACK, body), water);
		look.normal = normalize(mix(look.normal, still, water));
		look.occlusion = mix(look.occlusion, 1.0, water);
		look.sunlit = mix(look.sunlit, 1.0, water);
		vec3 back = reflect(-VIEW, normalize((VIEW_MATRIX * vec4(v_east * still.x + v_up * still.y + v_south * still.z, 0.0)).xyz));
		RADIANCE = land_in_mirror(dot(back, up), sun.y, mars_lichen);
	}
	v_sunlit = look.sunlit;
	ALBEDO = clamp(albedo * v_open, vec3(0.0), vec3(1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(v_east * look.normal.x + v_up * look.normal.y + v_south * look.normal.z, 0.0)).xyz);
	ROUGHNESS = mix(mix(1.0, 0.55, wet * (1.0 - frost)), WATER_ROUGH, water);
	SPECULAR = mix(0.5, WATER_SPECULAR, water);
	AO = look.occlusion * v_open;
	AO_LIGHT_AFFECT = 0.3;
}

void light() {
	DIFFUSE_LIGHT += dusty_scatter(NORMAL, LIGHT, VIEW, 0.82, 0.30) * ATTENUATION * LIGHT_COLOR / PI * v_sunlit;
}
