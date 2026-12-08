shader_type spatial;
// Crater ground: baked vertex colours (authored as sRGB hex) with a moss tint mixed in by a
// uniform, so the mesh is never rebuilt. Faces turn green one by one as `moss` rises 0..1, and
// faces inside a growing patch around a greening machine (`patches`: x, z, radius) turn green too.

uniform float moss : hint_range(0.0, 1.0) = 0.0;
uniform float moss_strength : hint_range(0.0, 1.0) = 0.85;
uniform vec3 moss_dark : source_color = vec3(0.29, 0.48, 0.2);
uniform vec3 moss_light : source_color = vec3(0.53, 0.66, 0.3);
// Size must match TerrainPaint.MAX_PATCHES.
uniform vec4 patches[32];
uniform int patch_count = 0;
uniform float patch_strength : hint_range(0.0, 1.0) = 0.9;

varying flat float v_patch;
varying flat vec2 v_cell;
varying float v_up;

// Same transfer curve StandardMaterial3D.vertex_color_is_srgb applies.
vec3 srgb_to_linear(vec3 c) {
	vec3 low = c / 12.92;
	vec3 high = pow((c + vec3(0.055)) / 1.055, vec3(2.4));
	return mix(high, low, step(c, vec3(0.04045)));
}

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_patch = fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
	v_cell = p;
	v_up = NORMAL.y;
}

void fragment() {
	vec3 base = srgb_to_linear(COLOR.rgb);
	float covered = clamp((moss - v_patch * 0.6) / 0.4, 0.0, 1.0);
	// Per-face position and jitter keep the patch edge ragged and low-poly.
	float patched = 0.0;
	for (int i = 0; i < patch_count; i++) {
		float edge = patches[i].z * (0.75 + 0.35 * v_patch);
		patched = max(patched, clamp((edge - distance(v_cell, patches[i].xy)) / 1.5, 0.0, 1.0));
	}
	float flat_ground = smoothstep(0.55, 0.85, v_up);
	vec3 green = mix(moss_dark, moss_light, v_patch);
	ALBEDO = mix(base, green, max(covered * moss_strength, patched * patch_strength) * flat_ground);
	ROUGHNESS = 1.0;
}
