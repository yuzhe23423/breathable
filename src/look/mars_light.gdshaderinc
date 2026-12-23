// Shared by every surface of the realistic look: colour conversion and the way dusty matter scatters light.
#ifndef MARS_LIGHT
#define MARS_LIGHT

const vec3 LUMINANCE = vec3(0.30, 0.59, 0.11);
const float SRGB_KNEE = 0.04045;

// The transfer curve StandardMaterial3D.vertex_color_is_srgb applies: vertex colours are authored as sRGB hex.
vec3 srgb_to_linear(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(SRGB_KNEE)));
}

// Light a rough, dusty surface throws back: flatter than a smooth matte one, and brighter looking away from the sun
// (a cheap Oren-Nayar). `base` and `back` split it between the two.
float dusty_scatter(vec3 normal, vec3 light, vec3 view, float base, float back) {
	float to_light = max(dot(normal, light), 0.0);
	float to_view = max(dot(normal, view), 0.0);
	float s = dot(light, view) - to_light * to_view;
	float t = mix(1.0, max(max(to_light, to_view), 0.001), step(0.0, s));
	return max(to_light * (base + back * s / t), 0.0);
}
#endif
