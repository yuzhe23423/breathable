shader_type spatial;
render_mode specular_disabled;
// spatial_env_planet_ground: the round planet's ground outside the sites. Author: Claude, for Breathable. The tiles'
// vertex colours (real Mars's, sRGB) under the same regolith, stones and rock the sites wear (mars_ground.gdshaderinc),
// so a site's edge doesn't show, plus the geomorph between tile levels (planet_morph.gdshaderinc). CUSTOM3.r is how stony
// the ground is.
// Target: Forward+ on a desktop GPU; budget: about 20 texture reads near the eye, 6 far off.

#include "res://src/look/mars_ground.gdshaderinc"
#include "res://src/planet/planet_morph.gdshaderinc"
#include "res://src/planet/planet_ground_map.gdshaderinc"

varying vec3 v_at;
varying vec3 v_normal;
varying float v_stones;
varying vec3 v_east;
varying vec3 v_up;
varying vec3 v_south;
varying float v_sunlit;

void vertex() {
	morph_tile(VERTEX, NORMAL, COLOR, CUSTOM0, CUSTOM1, CUSTOM2);
	vec3 normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 east;
	vec3 up;
	vec3 south;
	v_at = planet_ground_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, MODEL_MATRIX[3].xyz, east, up, south);
	v_east = east;
	v_up = up;
	v_south = south;
	v_normal = vec3(dot(normal, east), dot(normal, up), dot(normal, south));
	v_stones = CUSTOM3.r;
}

void fragment() {
	vec3 sun = vec3(dot(mars_sun_dir, v_east), dot(mars_sun_dir, v_up), dot(mars_sun_dir, v_south));
	GroundLook look = lay_ground(v_at, normalize(v_normal), srgb_to_linear(COLOR.rgb), v_stones, length(VERTEX), sun,
		ground_noise_at(v_at.xz), 0.0);
	v_sunlit = look.sunlit;
	ALBEDO = clamp(look.albedo, vec3(0.0), vec3(1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(v_east * look.normal.x + v_up * look.normal.y + v_south * look.normal.z, 0.0)).xyz);
	ROUGHNESS = 1.0;
	AO = look.occlusion;
	AO_LIGHT_AFFECT = 0.3;
}

void light() {
	DIFFUSE_LIGHT += dusty_scatter(NORMAL, LIGHT, VIEW, 0.82, 0.30) * ATTENUATION * LIGHT_COLOR / PI * v_sunlit;
}
