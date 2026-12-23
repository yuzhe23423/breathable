shader_type spatial;
render_mode skip_vertex_transform, specular_disabled, shadows_disabled;
// site backdrop: the far land of a travel site, kilometres of it, over the mesh's own colours (authored as sRGB): wide
// unevenness from the noise picture, and layered rock at landform scale on steep faces. Author: Claude, for Breathable.
// Mars's real haze would hide it, so the air past `seam` (where the walkable ground ends) counts for only `haze_mult`:
// each point keeps its place on the screen, but is handed to the fog and the light at the distance whose haze it should
// have, so the scene's fog and storms treat it like the ground it joins, without a step.
// Target: Forward+ on a desktop GPU; budget: 2 texture reads, 7 on steep faces, 11 where the rock's sizes change over.

#include "res://src/look/mars_surfaces.gdshaderinc"

group_uniforms backdrop;
uniform sampler2D ground_noise : filter_linear_mipmap, repeat_enable;
uniform float seam = 384.0;
uniform float haze_mult : hint_range(0.01, 1.0) = 0.25;
// Metres of height one pair of beds in a steep face takes, and the light and the dark bed against the face's own colour.
uniform float bed_height = 12.0;
uniform vec3 bed_light = vec3(1.2);
uniform vec3 bed_dark = vec3(0.8);
// A third, wider bed: the same, but none when its height is 0.
uniform float third_height = 0.0;
uniform vec3 third_bed = vec3(1.3);
group_uniforms;

varying vec3 v_at;
varying vec3 v_normal;

// Metres one repeat of the noise, and of the layered rock, covers out here.
const float WIDE_TILE = 430.0;
const float MIDDLE_TILE = 71.0;
const float CLIFF_TILE = 38.0;
// Farther off than this (from .. to, metres) the layered rock is drawn this much bigger, or it would blur away.
const vec2 CLIFF_FAR = vec2(420.0, 800.0);
const float CLIFF_FAR_TILE = 130.0;
// How much stronger than in its picture the rock is drawn: as on the walls that can be walked up to.
const float CLIFF_GAIN = 1.7;
// How dark the rock's cracks are.
const float CRACK_LIGHT = 0.45;
const vec3 FROST_FAR = vec3(0.60, 0.68, 0.74);
// How much of the unevenness between beds shows.
const float BED_OWN = 0.45;
const float BED_SHOWN = 0.55;

void vertex() {
	v_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = NORMAL;
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * view;
	float away = length(view.xyz);
	VERTEX = view.xyz * ((min(away, seam) + max(away - seam, 0.0) * haze_mult) / max(away, 0.001));
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

// Layered rock at `at` on a face turned `side` toward x, one repeat covering `tile` metres: its colour against the beds'
// mean, darker in its cracks, and how it leans the face.
void read_rock(vec3 at, vec3 at_dx, vec3 at_dy, float side, float tile, out vec3 face, out vec3 tilt) {
	vec4 x = wall_row(at.z, at.y, tile);
	vec4 z = wall_row(at.x, at.y, tile);
	vec2 x_dx = vec2(at_dx.z, -at_dx.y) * x.zw / tile;
	vec2 x_dy = vec2(at_dy.z, -at_dy.y) * x.zw / tile;
	vec2 z_dx = vec2(at_dx.x, -at_dx.y) * z.zw / tile;
	vec2 z_dy = vec2(at_dy.x, -at_dy.y) * z.zw / tile;
	face = mix(textureGrad(ground_albedo, vec3(z.xy, STRATA), z_dx, z_dy).rgb,
		textureGrad(ground_albedo, vec3(x.xy, STRATA), x_dx, x_dy).rgb, side) / STRATA_MEAN;
	vec4 nx = textureGrad(ground_normal, vec3(x.xy, STRATA), x_dx, x_dy);
	vec4 nz = textureGrad(ground_normal, vec3(z.xy, STRATA), z_dx, z_dy);
	tilt = mix(vec3(nz.x * 2.0 - 1.0, 1.0 - nz.y * 2.0, 0.0), vec3(0.0, 1.0 - nx.y * 2.0, nx.x * 2.0 - 1.0), side);
	face = max(mix(vec3(1.0), face, CLIFF_GAIN), vec3(0.1)) * mix(CRACK_LIGHT, 1.0, mix(nz.a, nx.a, side));
}

void fragment() {
	vec3 n = normalize(v_normal);
	vec4 wide = texture(ground_noise, v_at.xz / WIDE_TILE);
	vec4 middle = texture(ground_noise, v_at.xz / MIDDLE_TILE);
	vec3 base = ground_tone(COLOR.rgb);
	vec3 look = base * (0.72 + 0.34 * wide.r + 0.24 * middle.g);
	float steep = smoothstep(0.12, 0.30, 1.0 - n.y + (middle.a - 0.5) * 0.16);
	if (steep > 0.01) {
		vec3 at_dx = dFdx(v_at);
		vec3 at_dy = dFdy(v_at);
		float side = smoothstep(0.35, 0.65, abs(n.x) / (abs(n.x) + abs(n.z) + 0.001));
		float far = smoothstep(CLIFF_FAR.x, CLIFF_FAR.y, distance(v_at, CAMERA_POSITION_WORLD));
		vec3 face = vec3(0.0);
		vec3 tilt = vec3(0.0);
		if (far < 1.0) {
			read_rock(v_at, at_dx, at_dy, side, CLIFF_TILE, face, tilt);
		}
		if (far > 0.0) {
			vec3 far_face;
			vec3 far_tilt;
			read_rock(v_at, at_dx, at_dy, side, CLIFF_FAR_TILE, far_face, far_tilt);
			face = mix(face, far_face, far);
			tilt = mix(tilt, far_tilt, far);
		}
		// Beds too thin to be seen from here blend into the face's own colour.
		float bed = uneven(bed_height_at(v_at.x + v_at.z, v_at.y) / bed_height);
		float seen = 1.0 - clamp(fwidth(bed) * 1.6, 0.0, 1.0);
		float own = textureLod(ground_noise, vec2(0.37, bed * 0.061), 0.0).g;
		vec3 beds = mix(bed_light, bed_dark, smoothstep(-0.7, 0.7, sin(bed * TAU))) * (1.0 - BED_OWN * (own - 0.5) * 2.0);
		if (third_height > 0.0) {
			beds = mix(beds, third_bed, smoothstep(0.1, 0.8, sin(uneven(bed_height_at(v_at.x + v_at.z, v_at.y) / third_height) * TAU)));
		}
		look = mix(look, base * face * mix(vec3(1.0), beds, seen * BED_SHOWN) * (0.80 + 0.35 * middle.r) * 1.1, steep);
		n = normalize(n + tilt * 1.3 * steep);
	}
	// The colour's alpha is 1 where the ground is bare of frost.
	look = mix(look, FROST_FAR, (1.0 - COLOR.a) * (0.7 + 0.3 * middle.r));
	ALBEDO = clamp(look, vec3(0.0), vec3(1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += dusty_scatter(NORMAL, LIGHT, VIEW, 0.82, 0.30) * ATTENUATION * LIGHT_COLOR / PI;
}
