shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// film: a thin patch lying on the ground, eaten away by noise at its rim: soot under a lander, lichen, melting snow.
// Author: Claude, for Breathable. The mesh is a disc or plate `reach` metres from its middle to its rim (drawn once or by
// a MultiMesh, whose instance colour tints it); the noise is read along the ground, so neighbours never match. A
// `wrapped` patch may bend with what it lies on: its UV runs -1 to 1 from rim to rim and its UV2 is in metres.
// Target: Forward+ on a desktop GPU; budget: 3 texture reads.

#include "res://src/look/mars_light.gdshaderinc"

group_uniforms film;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float cover : hint_range(0.0, 1.0) = 0.9;
uniform float rough : hint_range(0.0, 1.0) = 0.9;
uniform float ragged : hint_range(0.0, 1.0) = 0.55;
// How far the noise is drawn out into rays from the middle, for what an engine's blast leaves.
uniform float rays : hint_range(0.0, 1.0) = 0.0;
uniform float reach = 0.5;
// Metres the wide noise covers; the fine one covers about a quarter of it.
uniform float tile : hint_range(0.1, 8.0) = 2.3;
uniform bool wrapped = false;
group_uniforms;

varying vec2 v_local;
varying vec2 v_ground;

const float FINE = 0.265;
// How much of the patch's middle the noise leaves whole.
const float CORE = 0.62;
// Repeats of the noise round the patch and from its middle to its rim, for the rays.
const vec2 RAYS = vec2(3.0, 0.22);

void vertex() {
	v_local = VERTEX.xz / reach;
	// Along the patch itself, so it works on the round planet as well.
	vec3 across = normalize(MODEL_MATRIX[0].xyz);
	vec3 along = normalize(MODEL_MATRIX[2].xyz);
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_ground = vec2(dot(at, across), dot(at, along));
	if (wrapped) {
		v_local = UV;
		v_ground = UV2;
	}
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

void fragment() {
	vec4 wide = texture(noise_map, v_ground / tile);
	vec4 fine = texture(noise_map, v_ground / (tile * FINE));
	float n = wide.r * 0.5 + wide.g * 0.25 + fine.b * 0.25;
	float r = length(v_local);
	float ray = textureLod(noise_map, vec2(atan(v_local.y, v_local.x) / TAU, r) * RAYS, 1.0).g;
	n = mix(n, ray * 0.7 + n * 0.3, rays);
	ALBEDO = tint * COLOR.rgb * (0.75 + 0.45 * fine.r);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	ALPHA = smoothstep(0.02, 0.30, 1.0 - r - (CORE - n) * ragged * 1.6) * cover * COLOR.a * smoothstep(1.0, 0.92, r);
}
