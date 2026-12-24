shader_type spatial;
// machine: every opaque surface of a baked machine (MachineSkins). Author: Claude, for Breathable.
// Per corner: UV in metres; COLOR.rgb the part's own colour (authored as sRGB) and .a how readily dust stays on it;
// CUSTOM0 its finish: which skin, how worn, how polished (0.5 as the skin is) and how strongly it glows; UV2 its place on
// the machine's mask. The mask (tools/machine-models/mask.c) says how open each spot is to the sky, how near a worn edge,
// how sooty and how rust-streaked. Over the skin lie flaked paint, rust, streaks, heat colours, soot, dirt in the corners
// and dust: a film everywhere, thick on what faces up, thicker still in a storm (`mars_hull_dust`).
// Target: Forward+ on a desktop GPU; budget: 5 texture reads, and up to 3 more where rust, streaks or soot show.

#include "res://src/look/mars_light.gdshaderinc"

// The colour of settled dust (linear), and how much a storm has added (0..1).
global uniform vec3 mars_dust_color;
global uniform float mars_hull_dust;
// True when the ground is the round planet, whose centre is the world's origin.
global uniform bool mars_round;

group_uniforms skins;
// Colour, and in alpha where the skin wears first; normal in red and green, roughness in blue, metal in alpha (paint, which
// has none, keeps its deep scratches there).
uniform sampler2DArray skin_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray skin_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_map : filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms machine;
uniform sampler2D mask_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float dust : hint_range(0.0, 1.0) = 0.6;
group_uniforms;

varying vec3 v_normal;
varying vec3 v_up;
varying float v_rise;
// The finish of the part (wear, polish), its skin and whether it belongs to a closed room, and the slice, relief and place on
// the skin that go with it: all one for a whole part, so they are looked up per corner.
varying flat vec2 v_finish;
varying flat ivec3 v_skin;
varying flat float v_relief;
varying vec2 v_at;
varying vec2 v_fall;
varying float v_glow;

// MachineSkins.Stuff and MachineSkins.TILE.
const int PAINT = 0;
const int RUSTED = 1;
const int STEEL = 2;
const int SHEET = 3;
const int CAST = 4;
const int BRICK = 5;
const int CANVAS = 6;
const int CHEQUER = 7;
const int RUBBER = 8;
const int BRAID = 9;
const int MARKS = 10;
const int BRUSHED = 11;
const int SEAM = 12;
const int WELD = 13;
const int MARKS_B = 14;
const int CONCRETE = 15;
const int SOIL = 16;
const int SLATS = 17;
// PAINT that is whole but for its chipped edges; dirt gathers on it only as readily as dust does.
const int COATED = 18;
// COATED with rust coming through it in fine specks, bright enough to light its own corners.
const int SPECKLED = 19;
// SLATS with bars running across them too, that take the share `v_finish.y` of their row.
const int GRID = 20;
// CONCRETE painted in the part's own colour; the stone under it shows where that has worn off.
const int MARKED = 21;
const float TILE[18] = float[](0.8, 0.8, 0.8, 0.8, 0.4, 0.5, 0.48, 0.60, 0.3, 0.04, 1.0, 0.8, 1.0, 0.08, 1.0, 1.0, 0.4, 1.0);
// The slice each is drawn from, and how deep its relief is drawn.
const int SLICE[18] = int[](0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 3, 10, 11, 12, 13, 14, 0);
const float RELIEF[18] = float[](1.0, 1.2, 1.0, 1.0, 1.0, 0.9, 0.9, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.2, 1.0, 1.0, 1.0, 0.0);
const float GLOW_MOST = 8.0;

// Added to a corner's skin when its machine is kept up (paint only chips along edges, and what the mask holds on top of a part
// is blown dust, not rust), when the skin lies turned a quarter, and when it belongs to a closed room.
const int NEAT = 32;
const int TURNED = 64;
const int INDOORS = 128;
// What the mask leaves of the sky's light in a closed room (INDOORS in mask.c), and how much dust is carried in.
const float ROOM_SKY = 0.30;
// How far the normal turns within a pixel where the rounding of an edge begins to give way to the flat face, and where only that shows.
const vec2 LIP_LOST = vec2(0.25, 0.55);
const float ROOM_DUST = 0.22;

// The least the mask must hold for streaks and for soot to show at all: below it their formulas come to nothing.
const float RAN_LEAST = 0.08;
const float SOOT_LEAST = 0.045;

// Metres one repeat of the wide and the middling noise covers, and of the noise that breaks up what runs down a face.
const float WIDE_TILE = 2.3;
const float MID_TILE = 0.62;
const vec2 RUN_TILE = vec2(0.17, 1.7);
// Paint: the share that has flaked off open faces and off worn edges, how wide the primer shows, and metres it is thick.
const float FLAKES_OPEN = 0.018;
const float FLAKES_EDGE = 0.86;
const float PRIMER = 0.045;
const float COAT = 0.00035;
// The dark between slats.
const vec3 GAP_COLOR = vec3(0.0060, 0.0056, 0.0053);
// How readily the corners of concrete break, what the stones and holes behind its skin are drawn from (the soil's crumbs, whose mean
// brightness this is), and how much of the powder lying on it is held in its pores however clean it is kept.
const float CHIPS = 0.92;
const float RUBBLE_MEAN = 0.052;
const float PORES_HOLD = 0.95;
// What lies there is mostly rust off the steel that stands on it. Fire scorches it brown, in soft clouds.
const vec3 RUST_POWDER = vec3(0.340, 0.132, 0.050);
const vec3 SCORCH_COLOR = vec3(0.082, 0.056, 0.038);
const float SCORCH = 0.78;
// Wide concrete lies two ways, in patches, so nothing on it comes back in rows: how much finer the second lies, and where it takes over.
const float SECOND = 0.87;
const vec2 SECOND_FROM = vec2(0.44, 0.56);
// The stone under paint (linear), its mean brightness on the skin, and how much of the paint is gone in the open and on edges.
const vec3 STONE_COLOR = vec3(0.640, 0.610, 0.575);
const float STONE_MEAN = 0.80;
const vec2 PAINT_GONE = vec2(0.05, 0.75);
// How near an edge bare steel rubs bright (the mask holds 1 on the edge itself).
const float RUB_FROM = 0.80;
const vec3 PRIMER_COLOR = vec3(0.085, 0.072, 0.062);
const vec3 BLOOM_COLOR = vec3(0.225, 0.092, 0.036);
const vec3 STREAK_COLOR = vec3(0.150, 0.062, 0.026);
// The mean colour of the brushed skin and of the weld beads.
const float BRUSHED_MEAN = 0.46;
const float WELD_MEAN = 0.50;
// Marks lie side by side on one sheet. Far off they are blurred over this share of it at most, or their neighbours bleed in.
const float MARK_BLUR = 0.0156;
// On coated paint the wash stays thin and warm.
const vec3 BLUSH_COLOR = vec3(0.76, 0.27, 0.075);
const vec2 BLUSH_FROM = vec2(0.10, 0.80);
const vec3 CRUST_COLOR = vec3(0.120, 0.056, 0.028);
const vec3 DIRT_COLOR = vec3(0.036, 0.027, 0.020);
const vec3 SCRATCH_COLOR = vec3(0.075, 0.064, 0.060);
const vec3 SOOT_COLOR = vec3(0.0105, 0.0098, 0.0092);
// What red dust worked into cloth lets through.
const vec3 GRIME_TINT = vec3(0.60, 0.315, 0.165);
// Dust lying on glass: how often its grain repeats over the mask, and how much it hides.
const float GRAINS = 60.0;
const float DRIFT = 0.80;
// Powder blown into corners: how much it hides and its colour. Its grains (in the alpha of the soil's colours, spread evenly
// over 0..1) are told apart until a pixel spans this many metres.
const float POWDER = 0.78;
const vec2 GRAIN_SEEN = vec2(0.0008, 0.0050);
const vec3 POWDER_COLOR = vec3(0.215, 0.082, 0.032);
// How worn paint must be before it flakes off open faces of a machine that is kept up, and before what shows under it is steel
// rubbed bright instead of dark primer.
const vec2 KEPT_UP = vec2(0.15, 0.40);
const vec2 RUBBED = vec2(0.50, 0.75);
const float COATED_RUBBED = 0.42;
// How bright it is there: a chip is dark primer at its rim, bare steel further in, where it is bare by the second amount or more.
const vec2 CORE_BRIGHT = vec2(0.10, 0.85);
const vec2 CORE_FROM = vec2(0.09, 0.34);
const vec3 RUBBED_COLOR = vec3(0.300, 0.285, 0.265);
// Rust that comes through paint in specks: the share of the face they cover where it is worst, and what holds how much of that.
const float SPECKS = 0.42;
const vec2 SPECKS_FROM = vec2(0.06, 1.0);
const vec3 SPECK_COLOR = vec3(0.110, 0.034, 0.014);
// How much of the wash round rust is left on such paint.
const float SPECKS_WASH = 0.35;
// Wind-blown dust climbs this many metres up from a thing's foot.
const float SKIRT = 0.45;
// Relief drawn from one pixel to the next breaks up beyond this many metres.
const vec2 STEP_SEEN = vec2(7.0, 2.5);

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_up = mars_round ? normalize(world) : vec3(0.0, 1.0, 0.0);
	// Every part is drawn in its machine's own space, so this holds while a fan turns.
	v_rise = VERTEX.y;
	int packed = int(CUSTOM0.r * 255.0 + 0.5);
	int skin = packed % NEAT;
	bool speckled = skin == SPECKLED;
	bool coated = speckled || skin == COATED;
	bool crossed = skin == GRID;
	if (coated) {
		skin = PAINT;
	} else if (crossed) {
		skin = SLATS;
	}
	bool marked = skin == MARKED;
	if (marked) {
		skin = CONCRETE;
	}
	v_skin = ivec3(skin, SLICE[skin], (packed >= INDOORS ? 1 : 0) + packed / NEAT % 2 * 2 + (coated ? 4 : 0) + (speckled ? 8 : 0) + (crossed ? 16 : 0) + (marked ? 32 : 0));
	v_relief = RELIEF[skin];
	v_at = UV / TILE[skin];
	// Metres across a face and down it, however its skin lies.
	v_fall = (packed % INDOORS >= TURNED ? UV.yx : UV) / RUN_TILE + 0.4;
	v_finish = CUSTOM0.gb;
	v_glow = CUSTOM0.a;
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

// The colours steel takes from heat, `t` 0 cold .. 1 hottest: straw, bronze, purple, blue, then grey scale.
vec3 heat_tint(float t) {
	vec3 c = mix(vec3(0.95), vec3(0.84, 0.71, 0.48), smoothstep(0.05, 0.25, t));
	c = mix(c, vec3(0.58, 0.46, 0.35), smoothstep(0.25, 0.42, t));
	c = mix(c, vec3(0.42, 0.38, 0.45), smoothstep(0.42, 0.54, t));
	c = mix(c, vec3(0.33, 0.41, 0.57), smoothstep(0.54, 0.70, t));
	return mix(c, vec3(0.38, 0.41, 0.45), smoothstep(0.76, 1.0, t));
}

// How much of the stretch 0..x the slats fill, one to each metre of `x` and `share` wide.
float filled(float x, float share) {
	return floor(x) * share + min(fract(x), share);
}

// Loose grains that cover the share `cover` of a face; far off, where none is told apart, simply that share.
float grains(float cover, vec2 at, vec2 across, vec2 down) {
	float grain = textureGrad(skin_colour, vec3(at, float(SLICE[SOIL])), across, down).a;
	float soft = mix(0.06, 0.5, smoothstep(GRAIN_SEEN.x, GRAIN_SEEN.y, max(length(across), length(down)) * TILE[SOIL]));
	return smoothstep(-soft, soft, grain + cover - 1.0);
}

void fragment() {
	int skin = v_skin.x;
	bool room = v_skin.z % 2 == 1;
	bool neat = v_skin.z % 4 >= 2;
	bool coated = v_skin.z % 8 >= 4;
	bool speckled = v_skin.z % 16 >= 8;
	bool printed = skin == MARKS || skin == MARKS_B;
	float worn = v_finish.x;
	vec3 at = vec3(v_at, float(v_skin.y));
	vec4 colour;
	vec4 relief;
	if (printed) {
		vec2 across = dFdx(at.xy);
		vec2 down = dFdy(at.xy);
		float sharp = min(1.0, MARK_BLUR / max(1e-6, max(length(across), length(down))));
		colour = textureGrad(skin_colour, at, across * sharp, down * sharp);
		relief = textureGrad(skin_relief, at, across * sharp, down * sharp);
	} else {
		colour = texture(skin_colour, at);
		relief = texture(skin_relief, at);
	}
	vec4 mask = texture(mask_map, UV2);
	vec4 wide = texture(noise_map, UV / WIDE_TILE + 0.13);
	vec4 mid = texture(noise_map, UV.yx / MID_TILE);
	if (skin == CONCRETE) {
		float second = smoothstep(SECOND_FROM.x, SECOND_FROM.y, wide.g);
		vec3 turned = vec3(at.yx * SECOND + 0.37, at.z);
		vec2 across = dFdx(turned.xy);
		vec2 down = dFdy(turned.xy);
		colour = mix(colour, textureGrad(skin_colour, turned, across, down), second);
		relief = mix(relief, textureGrad(skin_relief, turned, across, down).grba, second);
	}
	// Nothing has run down, or settled as soot, where the mask holds no more than this: what follows would come to nothing.
	bool ran = mask.a > RAN_LEAST;
	bool sooty = mask.b > SOOT_LEAST;
	vec2 run_across = dFdx(v_fall);
	vec2 run_down = dFdy(v_fall);
	vec4 run = ran || sooty ? textureGrad(noise_map, v_fall, run_across, run_down) : vec4(0.5);
	vec2 rust_across = dFdx(UV) / TILE[RUSTED];
	vec2 rust_down = dFdy(UV) / TILE[RUSTED];
	vec2 grain_at = skin == MARKS_B ? UV2 * GRAINS : UV / TILE[SOIL];
	vec2 grain_across = dFdx(grain_at);
	vec2 grain_down = dFdy(grain_at);
	float upward = dot(normalize(v_normal), v_up);
	// It lies on what faces up and clings more thinly to walls.
	float lying = neat ? mix(0.45, 1.0, smoothstep(0.35, 0.75, upward)) : 0.0;
	float open = mask.r;
	float shut = room ? max(0.0, 1.0 - open / ROOM_SKY) : 1.0 - open;

	vec3 base = colour.rgb * COLOR.rgb;
	float rough = relief.b;
	float metal = relief.a;
	vec2 bend = (relief.rg * 2.0 - 1.0) * v_relief;
	float depth = 0.0;
	bool cloth = skin == CANVAS || skin == SEAM;
	// Boots keep the raised diamonds of tread plate clean.
	float trodden = skin == CHEQUER ? smoothstep(0.17, 0.33, colour.r) : 0.0;

	if (skin == PAINT) {
		// Vivid paint chalks in the sun, unevenly.
		float grey = dot(base, LUMINANCE);
		base = mix(base, mix(vec3(grey), base, 0.82), smoothstep(0.40, 0.75, wide.r) * 0.7) * (0.84 + 0.30 * wide.b);
		float rubbed = coated ? COATED_RUBBED : neat ? smoothstep(RUBBED.x, RUBBED.y, worn) : 0.0;
		float edge = pow(mask.g, neat ? mix(6.0, 1.8, rubbed) : 2.4);
		float kept = coated ? 0.0 : neat ? smoothstep(KEPT_UP.x, KEPT_UP.y, worn) : 1.0;
		float want = worn * ((FLAKES_OPEN * smoothstep(0.35, 0.80, wide.g) + 0.08 * mask.a) * kept + FLAKES_EDGE * edge * (0.15 + 1.5 * mid.g));
		float bare = colour.a + want - 1.0;
		if (coated) {
			rubbed = mix(CORE_BRIGHT.x, CORE_BRIGHT.y, smoothstep(CORE_FROM.x, CORE_FROM.y, bare));
		}
		// Far off, a pixel spans whole flakes: what shows then is the share that is bare, never more.
		float soft = clamp(fwidth(bare), 0.004, 0.25);
		float share = min(1.0, want / soft);
		float gone = smoothstep(-soft, soft, bare) * share;
		float primer = smoothstep(-PRIMER - soft, -PRIMER * 0.4 + soft, bare) * share;
		base *= mix(vec3(1.0), vec3(0.60, 0.47, 0.38), smoothstep(-0.26, 0.0, bare) * worn * (coated ? edge : 1.0) * smoothstep(0.40, 0.66, mid.b) * 0.7);
		// Something hard has scored it here and there.
		float scratch = relief.a * smoothstep(0.36, 0.52, wide.r * 0.6 + mid.b * 0.4) * smoothstep(0.0, 0.06, worn);
		base = mix(base, SCRATCH_COLOR, scratch * 0.95);
		base = mix(base, PRIMER_COLOR * (0.8 + 0.4 * mid.r), primer * 0.9);
		rough = mix(rough, 0.72, primer);
		metal = 0.0;
		if (gone > 0.0) {
			vec3 rusted = vec3(UV / TILE[RUSTED] + 0.31, float(RUSTED));
			vec4 under = textureGrad(skin_colour, rusted, rust_across, rust_down);
			vec4 under_relief = textureGrad(skin_relief, rusted, rust_across, rust_down);
			// A machine that is kept up shows its dark primer there, not rust.
			under.rgb = mix(under.rgb, PRIMER_COLOR * (0.5 + 0.8 * under.g), neat ? 0.80 : 0.0);
			base = mix(base, mix(under.rgb, RUBBED_COLOR * (0.55 + 0.9 * mid.r), rubbed), gone);
			rough = mix(rough, mix(under_relief.b, 0.42, rubbed), gone);
			metal = mix(under_relief.a, 0.75, rubbed) * gone;
			bend = mix(bend, (under_relief.rg * 2.0 - 1.0) * RELIEF[RUSTED], gone);
		}
		depth = -COAT * (gone + 0.3 * primer);
	} else if (skin == STEEL || skin == CAST || skin == RUSTED || skin == CHEQUER || skin == BRUSHED) {
		// Bare steel rusts from its own weak spots, in corners and under what drips: a soft bloom round a flaking core.
		// Brushed steel and tread plate hold out longer: only where something weeps on them.
		bool stainless = skin == BRUSHED || skin == CHEQUER;
		float weak = stainless ? 0.34 * mask.a + 0.05 * shut : 0.06 + 0.30 * mask.a + 0.20 * shut * wide.g + 0.16 * (wide.r - 0.5);
		float rust = colour.a + worn * weak - 1.0 - (stainless ? 0.12 * (1.0 - mask.a) : 0.0);
		float bloom = smoothstep(-0.16, 0.10, rust) * (0.55 + 0.45 * mid.g);
		float core = smoothstep(0.02, 0.10, rust);
		base = mix(base, BLOOM_COLOR * (0.55 + 0.9 * mid.r), bloom * 0.62);
		if (core > 0.0) {
			vec4 under = textureGrad(skin_colour, vec3(UV / TILE[RUSTED] + 0.62, float(RUSTED)), rust_across, rust_down);
			base = mix(base, under.rgb * vec3(0.95, 0.80, 0.70), core * 0.75);
		}
		rough = mix(rough, 0.90, max(bloom * 0.7, core));
		metal *= 1.0 - max(bloom * 0.8, core);
		// Edges rub bright in a thin broken line.
		float rub = smoothstep(0.0, 0.14, mask.g + (colour.a - 0.5) * 0.42 + (mid.r - 0.5) * 0.45 - RUB_FROM) * (1.0 - bloom);
		base = mix(base, vec3(0.38, 0.372, 0.358), rub * 0.60);
		rough = mix(rough, 0.32, rub * 0.7);
		if (skin == BRUSHED) {
			// Handled and weathered: the grain dulled, cloudy, with darker grime wiped into it.
			base = mix(base, COLOR.rgb * BRUSHED_MEAN, 0.45 * (1.0 - max(bloom, core)));
			base *= 0.86 + 0.34 * wide.b - 0.16 * smoothstep(0.50, 0.80, mid.b * 0.6 + wide.g * 0.4);
			metal *= 0.80;
		}
	} else if (skin == WELD) {
		// A bead stays bright: what weeps from it stains the paint beside it.
		mask.a *= 0.30;
		shut *= 0.55;
		base *= 0.84 + 0.30 * wide.b;
		if (worn <= 0.0) {
			// This one was painted over.
			base = COLOR.rgb * clamp(colour.g / WELD_MEAN, 0.55, 1.15);
			rough = 0.52;
			metal = 0.0;
		}
	} else if (skin == SHEET) {
		// Heat colours lie in clouds; scale flecks the hottest steel.
		float hot = smoothstep(0.02, 0.14, mask.a);
		float heat = clamp(mask.a * 0.66 + (wide.r - 0.5) * 0.60 + (mid.g - 0.5) * 0.95, 0.0, 1.0) * hot;
		base *= heat_tint(heat) * (0.78 + 0.40 * wide.b);
		float fleck = smoothstep(0.86, 0.96, colour.a + 0.20 * (mid.b - 0.5)) * smoothstep(0.25, 0.6, mask.a);
		base = mix(base, vec3(0.060, 0.050, 0.044), fleck * 0.7);
		rough = mix(rough, 0.58, max(fleck, smoothstep(0.35, 0.9, heat) * 0.8));
		metal *= 1.0 - 0.7 * fleck - 0.25 * smoothstep(0.35, 0.9, heat);
	} else if (cloth) {
		// Stretched cloth pulls into soft folds, and red dust works into it along hoops and joints.
		bend += (vec2(wide.r, wide.b) - 0.5) * 0.16 + (vec2(mid.g, mid.r) - 0.5) * 0.10;
		float grime = smoothstep(0.05, 0.72, mask.a * (0.70 + 0.70 * mid.r + 0.35 * (mid.g - 0.5)) + (shut - 0.10) * 0.55 * (0.5 + wide.g));
		grime = max(grime, 0.26 * smoothstep(0.46, 0.80, wide.g * 0.6 + mid.b * 0.4)) * (room ? 0.35 : 1.0);
		base *= mix(vec3(0.90 + 0.18 * wide.b), GRIME_TINT, clamp(grime, 0.0, 1.0));
	} else if (skin == SLATS) {
		// A row of slats as seen from afar (`v_at.y` counts them, `worn` is the share of the row they take): what part of the pixel they fill.
		float span = max(fwidth(v_at.y), 1e-4);
		float gaps = 1.0 - (filled(v_at.y + span * 0.5, worn) - filled(v_at.y - span * 0.5, worn)) / span;
		if (v_skin.z % 32 >= 16) {
			float step = max(fwidth(v_at.x), 1e-4);
			gaps *= 1.0 - (filled(v_at.x + step * 0.5, v_finish.y) - filled(v_at.x - step * 0.5, v_finish.y)) / step;
		}
		base = mix(COLOR.rgb, GAP_COLOR, gaps);
		rough = 0.55;
		metal = 0.0;
	} else if (skin == CONCRETE) {
		// Corners break off and show the paler, rougher stone behind the smooth skin; damp has left darker clouds.
		float broken = smoothstep(-0.03, 0.05, colour.a + worn * CHIPS * pow(mask.g, 1.8) * (0.35 + 1.1 * mid.g) - 1.0) * smoothstep(0.0, 0.05, worn);
		bool marked = v_skin.z >= 32;
		vec3 stone = marked ? STONE_COLOR : COLOR.rgb;
		float damp = 0.80 + 0.30 * wide.b + 0.12 * wide.r;
		base = colour.rgb * stone * damp;
		rough = mix(rough, 0.95, broken);
		if (broken > 0.0) {
			vec3 crumbs = vec3(grain_at, float(SLICE[SOIL]));
			float rubble = textureGrad(skin_colour, crumbs, grain_across, grain_down).g / RUBBLE_MEAN;
			base = mix(base, stone * clamp(rubble * rubble * 0.62, 0.05, 0.95), broken);
			bend = mix(bend, textureGrad(skin_relief, crumbs, grain_across, grain_down).rg * 2.0 - 1.0, broken);
		}
		if (marked) {
			float gone = colour.a + worn * (PAINT_GONE.x * smoothstep(0.35, 0.75, mid.r) + PAINT_GONE.y * pow(mask.g, 1.8)) - 1.0;
			float left = (1.0 - smoothstep(-0.03, 0.05, gone)) * (1.0 - broken);
			base = mix(base, COLOR.rgb * clamp(colour.g / STONE_MEAN, 0.30, 1.15) * mix(1.0, damp, 0.5), left);
			rough = mix(rough, 0.66, left);
		}
	} else {
		base *= 0.84 + 0.30 * wide.b;
	}
	// Polished or matt against the skin's own finish.
	rough = clamp(rough + (0.5 - v_finish.y) * 0.7, 0.05, 1.0);

	// Water and rust have run down from bolts and seams: a thin wash, breaking into specks that close up into a brown crust.
	if (ran && skin != SHEET && skin != MARKS_B && !cloth) {
		float speck = printed ? 0.0 : (colour.a - 0.5) * smoothstep(0.0, 0.30, mask.a);
		float streak = smoothstep(coated ? BLUSH_FROM.x : 0.18, coated ? BLUSH_FROM.y : 1.05, mask.a * (0.35 + 1.30 * run.r) + speck * 0.35) * (0.75 + 0.5 * mid.b) * (1.0 - lying);
		float crust = smoothstep(0.62, 1.02, mask.a * (0.60 + 0.60 * mid.g) + speck * 0.80) * (1.0 - lying);
		if (speckled) {
			streak *= SPECKS_WASH;
			crust *= SPECKS_WASH;
		}
		base = mix(base, base * (coated ? BLUSH_COLOR : STREAK_COLOR * 4.0), streak * (coated ? 0.90 : 0.60));
		base = mix(base, STREAK_COLOR, streak * (coated ? 0.12 : 0.25));
		base = mix(base, CRUST_COLOR * (0.7 + 0.6 * mid.r), crust * 0.72);
		rough = mix(rough, 0.80, max(streak * 0.6, crust));
		metal *= 1.0 - max(0.8 * streak, crust);
		if (speckled) {
			float dots = grains(SPECKS * smoothstep(SPECKS_FROM.x, SPECKS_FROM.y, mask.a), grain_at, grain_across, grain_down);
			base = mix(base, SPECK_COLOR * (0.6 + 0.9 * mid.r), dots * 0.80);
			rough = mix(rough, 0.85, dots);
		}
	}
	// Dirt gathers where nothing wipes it away.
	float dirt = smoothstep(0.30, 1.0, shut * 1.15 + (wide.g - 0.5) * 0.55 + (mid.b - 0.5) * 0.45) * mix(0.45, 1.0, worn) * (cloth ? 0.35 : coated ? COLOR.a : 1.0);
	base = mix(base, base * 0.22 + DIRT_COLOR * 0.55, dirt * 0.80);
	rough = mix(rough, 0.90, dirt * 0.75);
	metal *= 1.0 - 0.75 * dirt;
	// Soot, blackest by its source and ragged at its rim: in clouds on brick, combed down smoother faces.
	float soot = 0.0;
	if (sooty && skin == CONCRETE) {
		soot = SCORCH * smoothstep(0.05, 1.0, mask.b * (0.80 + 0.40 * mid.b) + (wide.g - 0.5) * 0.25 * smoothstep(0.0, 0.3, mask.b));
		base = mix(base, SCORCH_COLOR * (0.7 + 0.6 * mid.g), soot);
	} else if (sooty) {
		float near = smoothstep(0.0, 0.20, mask.b);
		float comb = skin == BRICK ? mid.b * 0.6 + wide.g * 0.4 : skin == SHEET ? run.g : mix(run.g, mid.b, 0.6);
		soot = smoothstep(0.16, 0.82, mask.b * 1.20 + (mid.r - 0.5) * 0.60 * near + (comb - 0.5) * 0.80 * near);
		base = mix(base, SOOT_COLOR * (0.7 + 0.8 * mid.g), soot * 0.94);
		rough = mix(rough, 0.90, soot);
		metal *= 1.0 - soot;
	}

	if (lying > 0.0 && ran && !printed) {
		float powder = POWDER * lying * (skin == CONCRETE ? max(COLOR.a, PORES_HOLD) : COLOR.a) * grains(smoothstep(0.05, 1.0, mask.a), grain_at, grain_across, grain_down);
		base = mix(base, (skin == CONCRETE ? RUST_POWDER : POWDER_COLOR) * (0.75 + 0.5 * mid.r), powder);
		rough = mix(rough, 0.95, powder);
		metal *= 1.0 - powder;
	}
	// It lies thin in the open and thick where the wind drops it: in corners and at the foot of what stands up.
	float settled = smoothstep(0.35, 1.0, upward + (mid.g - 0.5) * 0.42) * (0.16 + 0.42 * wide.g + 0.90 * smoothstep(0.08, 0.75, shut));
	float film = smoothstep(0.45, 0.95, wide.g * 0.6 + mid.g * 0.4) * 0.16;
	float skirt = smoothstep(SKIRT, -0.05, v_rise + (mid.g - 0.5) * 0.35 + (wide.b - 0.5) * 0.35) * step(-0.2, v_rise) * 0.62;
	float amount = clamp(max(settled, max(film, skirt)), 0.0, 1.0) * dust * COLOR.a * (1.0 - 0.5 * soot) * (1.0 - 0.80 * trodden) * (room ? ROOM_DUST : 1.0);
	// On glass and labels nothing rusts: what the mask holds there is dust the wind has banked up.
	if (skin == MARKS_B && mask.a > 0.02) {
		// Half of it a film, half loose grains; glass shows through it even where it lies thickest.
		float banked = smoothstep(0.05, 1.35, mask.a);
		amount = max(amount, DRIFT * mix(banked, grains(banked, grain_at, grain_across, grain_down), 0.5) * COLOR.a);
	}
	// A storm coats every side, tops first.
	amount = max(amount, (room ? 0.0 : mars_hull_dust) * COLOR.a * clamp(0.55 + 0.45 * upward + (mid.g - 0.5) * 0.7, 0.0, 1.0));

	ALBEDO = mix(base, mars_dust_color * (0.85 + 0.3 * mid.g), amount);
	ROUGHNESS = clamp(mix(rough, 0.95, amount), 0.05, 1.0);
	METALLIC = clamp(metal, 0.0, 1.0) * (1.0 - amount);
	SPECULAR = 0.45;
	AO = mix(1.0, open, 0.92);
	if (speckled) {
		// Bright paint lights its own corners: what one face throws back reaches the next (Jimenez et al. 2016).
		float pale = dot(ALBEDO, LUMINANCE);
		AO = max(AO, ((AO * (2.0404 * pale - 0.3324) - 4.7951 * pale + 0.6417) * AO + 2.7552 * pale + 0.6903) * AO);
	}
	AO_LIGHT_AFFECT = 0.30;
	EMISSION = COLOR.rgb * (printed ? colour.rgb : vec3(0.7 + 0.6 * mid.r)) * v_glow * GLOW_MOST * (1.0 - amount);

	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	// Edges are round only in how they are shaded. Narrower than a pixel or so, that would show as a row of dots: faces stay flat up to there.
	vec3 facing = normalize(cross(dy, dx));
	NORMAL = normalize(mix(NORMAL, faceforward(facing, -VIEW, facing), smoothstep(LIP_LOST.x, LIP_LOST.y, length(fwidth(NORMAL)))));

	// Lean the normal by the skin's relief and by the step where paint ends.
	vec2 uv_dx = dFdx(UV);
	vec2 uv_dy = dFdy(UV);
	vec3 a = cross(dy, NORMAL);
	vec3 b = cross(NORMAL, dx);
	float det = dot(dx, a);
	float side = sign(det);
	vec3 t = (a * uv_dx.x + b * uv_dy.x) * side;
	vec3 s = (a * uv_dx.y + b * uv_dy.y) * side;
	vec3 n = NORMAL + (t * bend.x + s * bend.y) * inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-20)) * (1.0 - 0.7 * amount) * (1.0 - 0.5 * soot);
	float seen = smoothstep(STEP_SEEN.x, STEP_SEEN.y, -VERTEX.z);
	if (depth != 0.0 && seen > 0.0) {
		n -= (dFdx(depth) * a + dFdy(depth) * b) * side / max(abs(det), 1e-12) * seen;
	}
	NORMAL = normalize(n);
}
