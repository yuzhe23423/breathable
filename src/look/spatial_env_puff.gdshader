shader_type spatial;
render_mode depth_draw_never, shadows_disabled, specular_disabled, cull_disabled;
// puff: dust, steam, smoke and mist, as soft cards that face the camera. Author: Claude, for Breathable.
// Drawn by particles (each one's colour and turn) or by a MultiMesh (instance colours). Fine dust throws most sunlight
// onward, so a cloud glows when the sun stands behind it and is dull with the sun at your back; it sits in shadow like
// anything else.
// Target: Forward+ on a desktop GPU; budget: 1 texture read, but cards overlap, so keep them few and small.

group_uniforms puff;
// White, its shape in alpha.
uniform sampler2D cloud : source_color, filter_linear_mipmap, repeat_disable;
// Multiplies every card's own colour and opacity.
uniform vec4 tint : source_color = vec4(1.0);
// How far a card is stretched along its height, for wind-blown streaks.
uniform float stretch : hint_range(0.1, 20.0) = 1.0;
// Keeps cards upright, for mist lying in a hollow, rather than facing the eye.
uniform bool upright = false;
// Cards thin out over this many metres before they reach the eye.
uniform float near_fade : hint_range(0.0, 10.0) = 0.8;
group_uniforms;

// How strongly the dust throws light onward (0 every way alike, 1 straight on), and the share it scatters.
const float ONWARD = 0.55;
const float SCATTER = 0.62;

varying float v_near;
// The picture's mipmap level, one for the whole card: some graphics cards misjudge it along the edge between a card's
// two triangles, which then shows as a dotted line.
varying flat float v_level;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz) * stretch, length(MODEL_MATRIX[2].xyz));
	float wide = VERTEX.x / (UV.x - 0.5) * size.x;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	if (upright) {
		up = normalize(MODEL_MATRIX[1].xyz);
		right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	}
	float turn = upright ? 0.0 : INSTANCE_CUSTOM.x;
	vec3 across = right * cos(turn) - up * sin(turn);
	vec3 along = right * sin(turn) + up * cos(turn);
	vec3 at = MODEL_MATRIX[3].xyz + across * VERTEX.x * size.x + along * VERTEX.y * size.y;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	v_near = near_fade > 0.0 ? smoothstep(0.1, 0.1 + near_fade, -VERTEX.z) : 1.0;
	float pixel = 2.0 * length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz) / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	v_level = log2(max(float(textureSize(cloud, 0).x) * pixel / wide, 1.0));
	COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, step(COLOR.rgb, vec3(0.04045)));
}

void fragment() {
	ALBEDO = COLOR.rgb * tint.rgb;
	ALPHA = textureLod(cloud, UV, v_level).a * COLOR.a * tint.a * v_near;
	ROUGHNESS = 1.0;
}

void light() {
	// Henyey-Greenstein, scaled so that light scattered evenly comes out as SCATTER.
	float on = dot(-VIEW, LIGHT);
	float base = 1.0 + ONWARD * ONWARD - 2.0 * ONWARD * on;
	float phase = (1.0 - ONWARD * ONWARD) / (base * sqrt(base));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * SCATTER * min(phase, 2.5);
}
