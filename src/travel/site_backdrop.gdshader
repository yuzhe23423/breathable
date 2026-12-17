shader_type spatial;
render_mode fog_disabled, cull_back;
// Far ground of a preset site: baked vertex colours (authored as sRGB hex), lit by the sun, hazed by its own fog so
// it stays readable kilometres off. The haze builds at the scene's live fog `density` out to `seam` (where the
// walkable tiles end, so the two meet without a step) and at `haze_mult` of it beyond, toward `haze_color`.

uniform vec3 haze_color : source_color = vec3(0.8, 0.6, 0.45);
uniform float density = 0.003;
uniform float seam = 384.0;
uniform float haze_mult = 0.25;

varying float v_dist;

vec3 srgb_to_linear(vec3 c) {
	vec3 low = c / 12.92;
	vec3 high = pow((c + vec3(0.055)) / 1.055, vec3(2.4));
	return mix(high, low, step(c, vec3(0.04045)));
}

void vertex() {
	v_dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float depth = min(v_dist, seam) + max(v_dist - seam, 0.0) * haze_mult;
	float haze = 1.0 - exp(-density * depth);
	ALBEDO = srgb_to_linear(COLOR.rgb) * (1.0 - haze);
	EMISSION = haze_color * haze;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
