shader_type spatial;
// hull: every painted, sheet, bare-metal, mirrored and solar-cell surface of a built thing. Author: Claude, for Breathable.
// Per corner: UV in metres; COLOR.rgb the part's colour (authored as sRGB) and .a 0 where an edge rubs bare; CUSTOM0 the
// part's finish (HullBuilder.finish_of): bare metal, pattern (sheet seams or solar cells), glow, roughness. Models
// tinted by corner colour alone (ModelKit) leave CUSTOM0 empty and set `rough` and `metal` for the whole material.
// Over it lie scuffs, paint chipped to bare metal along the edges, grime in wide patches, and dust: a film
// everywhere, thick on what faces up, thicker still in a storm (`mars_hull_dust`).
// Target: Forward+ on a desktop GPU; budget: 2 texture reads, 3 on sheets.

#include "res://src/look/mars_light.gdshaderinc"

// The colour of settled dust (linear), and how much a storm has added (0..1).
global uniform vec3 mars_dust_color;
global uniform float mars_hull_dust;
// True when the ground is the round planet, whose centre is the world's origin.
global uniform bool mars_round;

group_uniforms hull;
uniform float rough : hint_range(0.0, 1.0) = 0.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float wear : hint_range(0.0, 1.0) = 0.6;
uniform float dust : hint_range(0.0, 1.0) = 0.6;
// Scuffs in red, grime in green, unevenness in blue, over WEAR_TILE metres.
uniform sampler2D wear_map : filter_linear_mipmap_anisotropic, repeat_enable;
// Bend of the sheets in red and green, tone in blue, seam shade in alpha, over SEAM_TILE metres.
uniform sampler2D seam_map : filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms;

varying vec3 v_normal;
varying vec3 v_up;
varying float v_rise;
varying flat vec4 v_finish;

const float WEAR_TILE = 1.15;
const float GRIME_TILE = 4.1;
// HullBuilder.SEAM_REPEAT; CELL divides it evenly, so cells line up on every part.
const float SEAM_TILE = 2.4;
const float CELL = 0.16;
const float CELL_GAP = 0.012;
const float BUS_BAR = 0.004;
// HullBuilder.PATTERN_CELLS and PATTERN_SHEETS.
const float CELLS_FROM = 0.75;
const float SHEETS_FULL = 0.5;
// HullBuilder.GLOW_MOST, and how bright a lamp looks against sunlit ground.
const float GLOW_MOST = 4.0;
const float GLOW_GAIN = 1.6;
const vec3 BARE_METAL = vec3(0.33, 0.31, 0.29);
// Wind-blown dust climbs this many metres up from a thing's foot.
const float SKIRT = 0.75;
const vec3 CELL_COLOR = vec3(0.010, 0.016, 0.042);
const vec3 CELL_LINE = vec3(0.30);

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_up = mars_round ? normalize(world) : vec3(0.0, 1.0, 0.0);
	v_rise = dot(world - MODEL_MATRIX[3].xyz, v_up);
	v_finish = CUSTOM0;
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

// `n` leaned by `bend` along the directions `uv` runs in on the surface through `at` (all in view space).
vec3 lean(vec3 n, vec3 at_dx, vec3 at_dy, vec2 uv_dx, vec2 uv_dy, vec2 bend) {
	vec3 a = cross(at_dy, n);
	vec3 b = cross(n, at_dx);
	float side = sign(dot(at_dx, a));
	vec3 t = (a * uv_dx.x + b * uv_dy.x) * side;
	vec3 s = (a * uv_dx.y + b * uv_dy.y) * side;
	return normalize(n + (t * bend.x + s * bend.y) * inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-20)));
}

void fragment() {
	vec2 uv_dx = dFdx(UV);
	vec2 uv_dy = dFdy(UV);
	vec4 near = texture(wear_map, UV / WEAR_TILE);
	vec4 wide = texture(wear_map, UV.yx / GRIME_TILE);
	float bare = v_finish.r + metal;
	float roughness = v_finish.a + rough;
	float cells = step(CELLS_FROM, v_finish.g);
	float sheets = min(v_finish.g / SHEETS_FULL, 1.0) * (1.0 - cells);

	// Paint fades: vivid colours lose the most to the sun.
	vec3 base = COLOR.rgb;
	float most = max(base.r, max(base.g, base.b));
	float vivid = (most - min(base.r, min(base.g, base.b))) / max(most, 0.001);
	base = mix(vec3(dot(base, LUMINANCE)), base, 0.90) * mix(0.92, 0.74, vivid);
	roughness *= 0.72 + 0.36 * near.b + 0.20 * wide.b;
	float open = 1.0;
	vec2 bend = vec2(0.0);
	if (sheets > 0.0) {
		vec4 seam = textureGrad(seam_map, UV / SEAM_TILE, uv_dx / SEAM_TILE, uv_dy / SEAM_TILE);
		base *= mix(1.0, seam.b, sheets);
		open = mix(1.0, seam.a, sheets);
		bend = (seam.xy * 2.0 - 1.0) * sheets;
	}
	if (cells > 0.5) {
		vec2 q = UV / CELL;
		vec2 soft = (abs(uv_dx) + abs(uv_dy)) / CELL * 1.5;
		vec2 rim = min(fract(q), 1.0 - fract(q));
		float gap = 1.0 - min(smoothstep(CELL_GAP, CELL_GAP + soft.x, rim.x), smoothstep(CELL_GAP, CELL_GAP + soft.y, rim.y));
		float bar = 1.0 - smoothstep(BUS_BAR, BUS_BAR + soft.x * 2.5, abs(fract(q.x * 4.0) - 0.5) / 4.0);
		float tone = fract(sin(dot(floor(q), vec2(12.98, 78.23))) * 43758.5);
		base = mix(CELL_COLOR * (0.8 + 0.5 * tone), CELL_LINE, max(gap * 0.9, bar * 0.35));
	}

	// Worn edges and scuffs show the metal under the paint.
	float edge = 1.0 - COLOR.a;
	float rubbed = near.r * 0.95 + edge * (0.10 + 0.95 * smoothstep(0.42, 0.72, wide.g));
	float chip = smoothstep(0.50, 0.80, rubbed) * wear * (1.0 - cells);
	base = mix(base, BARE_METAL, chip);
	bare = mix(bare, 0.85, chip);
	roughness = mix(roughness, 0.42, chip);
	base *= 1.0 - 0.20 * smoothstep(0.45, 0.85, wide.g);

	float upward = dot(normalize(v_normal), v_up);
	float settled = smoothstep(0.30, 1.0, upward + (near.g - 0.5) * 0.8) * 0.78;
	float film = smoothstep(0.45, 0.95, wide.g * 0.6 + near.g * 0.4) * 0.26 + (1.0 - open) * 0.5;
	float skirt = smoothstep(SKIRT, -0.1, v_rise + (near.g - 0.5) * 0.5 + (wide.b - 0.5) * 0.4) * step(-0.2, v_rise) * 0.85;
	float amount = clamp(max(settled, max(film, skirt)), 0.0, 1.0) * dust * mix(1.0, 0.35, cells);
	// A storm coats every side, tops first.
	amount = max(amount, mars_hull_dust * clamp(0.55 + 0.45 * upward + (near.g - 0.5) * 0.7, 0.0, 1.0));
	// Lamps are kept clear.
	float glow = v_finish.b * GLOW_MOST;
	amount *= glow > 0.0 ? 0.2 : 1.0;
	ALBEDO = mix(base, mars_dust_color * (0.85 + 0.3 * near.g), amount);
	ROUGHNESS = clamp(mix(roughness, 0.95, amount), 0.05, 1.0);
	METALLIC = clamp(bare, 0.0, 1.0) * (1.0 - amount);
	SPECULAR = 0.45;
	AO = open;
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = COLOR.rgb * glow * GLOW_GAIN * (0.9 + 0.2 * near.b) * (1.0 - amount);
	NORMAL = lean(NORMAL, dFdx(VERTEX), dFdy(VERTEX), uv_dx, uv_dy, bend);
}
