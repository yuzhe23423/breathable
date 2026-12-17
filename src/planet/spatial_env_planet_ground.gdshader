shader_type spatial;
// The planet's ground tiles outside the sites: the vertex colours (sRGB) as albedo, rough and matte, as the
// StandardMaterial3D the tiles used before, plus the geomorph between tile levels (planet_morph.gdshaderinc).

#include "res://src/planet/planet_morph.gdshaderinc"

group_uniforms surface;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float specular : hint_range(0.0, 1.0) = 0.2;
group_uniforms;

// Same transfer curve StandardMaterial3D.vertex_color_is_srgb applies.
const float SRGB_LINEAR_KNEE = 0.04045;

vec3 srgb_to_linear(vec3 c) {
	vec3 low = c / 12.92;
	vec3 high = pow((c + vec3(0.055)) / 1.055, vec3(2.4));
	return mix(high, low, step(c, vec3(SRGB_LINEAR_KNEE)));
}

void vertex() {
	morph_tile(VERTEX, NORMAL, COLOR, CUSTOM0, CUSTOM1, CUSTOM2);
}

void fragment() {
	ALBEDO = srgb_to_linear(COLOR.rgb);
	ROUGHNESS = roughness;
	SPECULAR = specular;
	METALLIC = 0.0;
}
