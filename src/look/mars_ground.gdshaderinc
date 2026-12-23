// The look of Mars's ground, laid over a mesh's own colours. Every position and normal here is in ground space: x and z
// along the ground in metres, y the height, so the flat sites and the round planet share it.
//
// From fine to wide: regolith, gravel or rippled sand on a 3 m tile up close; the stone field, a 24 m tile whose painted
// stones show where the ground is stony (StoneField stands real stones on the same spots near the camera); the zone map,
// which says where stones and drifts lie; layered rock on steep faces. Small stones shade the ground behind them.
//
// Every texture read in a branch passes its own gradients. The branches skip reads whose result is known (far detail,
// absent surfaces, faces that are not steep): measured on the target GPU they pay for themselves.

#include "res://src/look/mars_surfaces.gdshaderinc"

group_uniforms surfaces;
uniform sampler2D ground_zones : filter_linear, repeat_enable;
uniform sampler2D ground_noise : filter_linear_mipmap, repeat_enable;
group_uniforms;

// Toward the sun, in world space.
global uniform vec3 mars_sun_dir;

// Metres one repeat covers.
const float DETAIL_TILE = 3.0;
const float FIELD_TILE = 24.0;
const float STRATA_TILE = 6.0;
// Layered rock seen from farther off than this (from .. to, metres) is drawn this much bigger, or its beds would blur away
// and its repeats show.
const vec2 CLIFF_FAR = vec2(95.0, 160.0);
const float CLIFF_FAR_TILE = 38.0;
// How much stronger its beds are drawn there, where the rock's own carving is plainer.
const float CLIFF_FAR_GAIN = 1.7;
const float STONE_TILE = 5.0;
// The zone map's two readings; LookTextures.stony_at repeats them on the processor.
const float ZONE_TILE = 83.0;
const float ZONE_TILE_B = 31.0;
const float ZONE_SHIFT = 0.37;
const float ZONE_BASE = 0.45;
const float ZONE_GAIN = 1.1;
const mat2 TURN = mat2(vec2(0.79, 0.61), vec2(-0.61, 0.79));
// The fine surfaces have averaged out by this distance and are no longer read.
const float DETAIL_FAR = 60.0;
// The stone field's painted stones come in over these distances, under the real ones.
const float PAINTED_FROM = 5.0;
const float PAINTED_FULL = 13.0;
const float FIELD_HIGH = 0.35;
// The field's alpha: up to `.x` how near a stone's foot is, from `.y` on a stone, the lighter the higher. The stones'
// linear light runs between the two values below, in the colour after it.
const vec2 FIELD_STONE = vec2(0.5, 0.7);
const vec2 FIELD_STONE_LIGHT = vec2(0.05, 0.38);
const vec3 FIELD_STONE_HUE = vec3(1.07, 0.99, 0.93);
// How much of the field's swells and wind tails shows in the soil's colour.
const float FIELD_SWELL = 0.6;
// The soil's mean height in the field's alpha, how dark the soil gets at a stone's foot, and how far painted stones lean.
const float FIELD_SOIL = 0.153;
const float FOOT_SHADE = 0.5;
// Share of that shade kept where real stones take over, so a spot whose stone was cleared away does not show.
const float FOOT_NEAR = 0.4;
const float STONE_LEAN = 0.4;
// Blue against red in the fine surfaces, from soil to stone, and how light their stones are drawn.
const vec2 PEBBLE_GREY = vec2(0.26, 0.42);
const float PEBBLE_TONE = 1.2;
// Relief of the fine surfaces in metres, by slice, for the shadows of their stones.
const vec3 DETAIL_RELIEF = vec3(0.039, 0.029, 0.030);
// Seen from high over the round planet (metres) the ground's pictures are smaller than a pixel: only its colour is left.
const vec2 PLAIN = vec2(700.0, 2200.0);
const float NEAR_SHADE = 10.0;
const float FIELD_SHADE = 70.0;
// Under plants that hide more than this share of it, the soil is only its plain colour.
const float HIDDEN = 0.70;
// From here on a face is all rock, and the soil under it is not read.
const float ALL_ROCK = 0.99;
// Layered rock is not read along an axis that would make up less than this share of it.
const float AXIS_LEAST = 0.10;

struct GroundLook {
	vec3 albedo;
	vec3 normal;
	float occlusion;
	float sunlit;
	float detail;
	float mottle;
	float grit;
	float patchy;
	float broad;
	float stony;
	float steep;
	// Whether plants leave enough of the soil in sight for its fine surfaces.
	bool open;
};

// Layered rock: its colour against the beds' mean, which way it leans the surface, and how open it is.
struct Cliff {
	vec3 color;
	vec3 tilt;
	float open;
};

// Adds `share` of layered rock to `sum`, read along the two horizontal axes and from above (weights `w`; an axis that
// weighs nothing is not read), with one repeat covering `tile` metres (`flat_tile` seen from above) and its beds drawn
// `gain` times as strong. With `rows` its repeats are broken up (`wall_row`).
void add_cliff(inout Cliff sum, vec3 at, vec3 at_dx, vec3 at_dy, vec3 w, float tile, float flat_tile, float share, float gain, bool rows) {
	Cliff rock_face = Cliff(vec3(0.0), vec3(0.0), 0.0);
	if (w.x > 0.0) {
		vec4 row = rows ? wall_row(at.z, at.y, tile) : vec4(at.z / tile, -at.y / tile, 1.0, 1.0);
		vec3 uv = vec3(row.xy, STRATA);
		vec2 uv_dx = vec2(at_dx.z, -at_dx.y) * row.zw / tile;
		vec2 uv_dy = vec2(at_dy.z, -at_dy.y) * row.zw / tile;
		vec4 bend = textureGrad(ground_normal, uv, uv_dx, uv_dy);
		rock_face.color += textureGrad(ground_albedo, uv, uv_dx, uv_dy).rgb / STRATA_MEAN * w.x;
		rock_face.tilt += vec3(0.0, 1.0 - bend.y * 2.0, bend.x * 2.0 - 1.0) * w.x;
		rock_face.open += bend.a * w.x;
	}
	if (w.z > 0.0) {
		vec4 row = rows ? wall_row(at.x, at.y, tile) : vec4(at.x / tile, -at.y / tile, 1.0, 1.0);
		vec3 uv = vec3(row.xy, STRATA);
		vec2 uv_dx = vec2(at_dx.x, -at_dx.y) * row.zw / tile;
		vec2 uv_dy = vec2(at_dy.x, -at_dy.y) * row.zw / tile;
		vec4 bend = textureGrad(ground_normal, uv, uv_dx, uv_dy);
		rock_face.color += textureGrad(ground_albedo, uv, uv_dx, uv_dy).rgb / STRATA_MEAN * w.z;
		rock_face.tilt += vec3(bend.x * 2.0 - 1.0, 1.0 - bend.y * 2.0, 0.0) * w.z;
		rock_face.open += bend.a * w.z;
	}
	if (w.y > 0.0) {
		vec3 uv = vec3(at.xz / flat_tile, STONE);
		vec4 bend = textureGrad(ground_normal, uv, at_dx.xz / flat_tile, at_dy.xz / flat_tile);
		rock_face.color += textureGrad(ground_albedo, uv, at_dx.xz / flat_tile, at_dy.xz / flat_tile).rgb / STONE_MEAN * w.y;
		rock_face.tilt += vec3(bend.x * 2.0 - 1.0, 0.0, bend.y * 2.0 - 1.0) * w.y;
		rock_face.open += bend.a * w.y;
	}
	sum.color += max(mix(vec3(1.0), rock_face.color, gain), vec3(0.1)) * share;
	sum.tilt += rock_face.tilt * gain * share;
	sum.open += rock_face.open * share;
}

// The mipmap of the ground's pictures whose pixels are about as big as the screen's: what the shadow readings are taken
// from. They need no anisotropic filtering, which is most of what a reading at a low angle costs.
float level_of(vec2 uv_dx, vec2 uv_dy) {
	float pixels = float(textureSize(ground_albedo, 0).x);
	return max(0.25 * log2(max(dot(uv_dx, uv_dx) * dot(uv_dy, uv_dy), 1e-20)) + log2(pixels), 0.0);
}

// How far the ground `s` metres toward the sun stands above the ray from `here`, as a share of the soft edge there.
float shaded_by(float there, float here, float s, float rise) {
	return (there - here - s * rise) / (0.002 + s * 0.14);
}

// The noise `lay_ground` breaks its edges up with, for the spot `p` (x, z).
vec4 ground_noise_at(vec2 p) {
	return texture(ground_noise, p / 9.7 + ZONE_SHIFT);
}

// `at` is the ground-space position, `n` its unit normal, `base` the mesh's own linear colour, `stones` how stony the
// site lets it be (0..1), `dist` metres from the eye, `sun` the direction of the sun in ground space, `noise` that of
// `ground_noise_at` and `grown` the share of the soil that plants hide (0..1).
GroundLook lay_ground(vec3 at, vec3 n, vec3 base, float stones, float dist, vec3 sun, vec4 noise, float grown) {
	GroundLook look;
	vec2 p = at.xz;
	vec3 at_dx = dFdx(at);
	vec3 at_dy = dFdy(at);
	vec4 zone = texture(ground_zones, p / ZONE_TILE);
	vec4 zone_b = texture(ground_zones, TURN * p / ZONE_TILE_B + ZONE_SHIFT);
	base = ground_tone(base);
	look.mottle = noise.r;
	look.grit = noise.g;
	look.patchy = zone_b.b;
	look.broad = zone.b;

	float slope = 1.0 - n.y;
	float steep = smoothstep(0.17, 0.33, slope + (noise.a - 0.5) * 0.12);
	float stony = clamp(zone.r * (ZONE_BASE + ZONE_GAIN * zone_b.r), 0.0, 1.0) * stones;
	float gravel = smoothstep(0.42, 0.74, stony + (noise.g - 0.5) * 0.35 + smoothstep(0.03, 0.16, slope) * 0.25);
	look.stony = max(gravel, steep);
	float drift = smoothstep(0.30, 0.62, zone.g + (noise.b - 0.5) * 0.3 - slope * 2.0) * (1.0 - gravel);

	// The stone field: soil swells, wind tails and stones. A stone hides where its threshold is above the ground's; the
	// soil runs on under it.
	look.open = grown * (1.0 - steep) < HIDDEN;
	bool open = look.open && steep < ALL_ROCK;
	vec2 field_uv = p / FIELD_TILE;
	vec2 field_dx = at_dx.xz / FIELD_TILE;
	vec2 field_dy = at_dy.xz / FIELD_TILE;
	vec4 field = vec4(SAND_MEAN, FIELD_SOIL);
	vec4 field_n = vec4(0.5, 0.5, 1.0, FIELD_SOIL);
	if (open) {
		field = textureGrad(ground_albedo, vec3(field_uv, FIELD), field_dx, field_dy);
		field_n = textureGrad(ground_normal, vec3(field_uv, FIELD), field_dx, field_dy);
	}
	float shown = smoothstep(field_n.b - 0.03, field_n.b + 0.03, stony);
	float far_off = smoothstep(PAINTED_FROM, PAINTED_FULL, dist);
	float painted = shown * far_off;
	float rock = smoothstep(FIELD_STONE.x, FIELD_STONE.y, field.a) * painted;
	float foot = min(field.a / FIELD_STONE.x, 1.0) * shown * (1.0 - rock) * mix(FOOT_NEAR, 1.0, far_off);
	vec3 swell = mix(vec3(1.0), field.rgb / SAND_MEAN, FIELD_SWELL) * (1.0 - FOOT_SHADE * foot);
	vec2 bend = field_n.xy * 2.0 - 1.0 + vec2(sin(field_n.b * 23.0), sin(field_n.b * 31.0 + 1.0)) * STONE_LEAN * rock;

	// The fine surfaces.
	vec2 uv = p / DETAIL_TILE;
	vec2 uv_dx = at_dx.xz / DETAIL_TILE;
	vec2 uv_dy = at_dy.xz / DETAIL_TILE;
	vec4 fine = vec4(SAND_MEAN, 0.4);
	vec4 fine_n = vec4(0.5, 0.5, 1.0, 1.0);
	float layer = REGOLITH;
	if (open && dist < DETAIL_FAR) {
		fine = textureGrad(ground_albedo, vec3(uv, REGOLITH), uv_dx, uv_dy);
		fine_n = textureGrad(ground_normal, vec3(uv, REGOLITH), uv_dx, uv_dy);
		if (gravel > 0.01) {
			vec4 g = textureGrad(ground_albedo, vec3(uv, GRAVEL), uv_dx, uv_dy);
			vec4 g_n = textureGrad(ground_normal, vec3(uv, GRAVEL), uv_dx, uv_dy);
			// The higher surface shows: stones rise through the dust first.
			float over = clamp((g.a + gravel * 1.3 - fine.a - 0.65) / 0.25 + 0.5, 0.0, 1.0) * smoothstep(0.0, 0.2, gravel);
			fine = mix(fine, g, over);
			fine_n = mix(fine_n, g_n, over);
			layer = mix(layer, GRAVEL, step(0.5, over));
		}
		if (drift > 0.01) {
			vec4 s = textureGrad(ground_albedo, vec3(uv * TURN, SAND), uv_dx * TURN, uv_dy * TURN);
			vec4 s_n = textureGrad(ground_normal, vec3(uv * TURN, SAND), uv_dx * TURN, uv_dy * TURN);
			s_n.xy = TURN * (s_n.xy * 2.0 - 1.0) * 0.5 + 0.5;
			fine = mix(fine, s, drift);
			fine_n = mix(fine_n, s_n, drift);
			layer = mix(layer, SAND, step(0.5, drift));
		}
	}
	// The soil takes the ground's own colour; the stones in it, greyer than any soil, keep theirs.
	vec3 grain = fine.rgb / SAND_MEAN;
	grain = mix(vec3(dot(grain, LUMINANCE)), grain, 0.25);
	vec3 soil = base * grain * swell * (0.84 + 0.32 * zone.b) * (0.90 + 0.20 * noise.g);
	float grey = min(fine.g, fine.b) / max(fine.r, 0.001);
	soil = mix(soil, mix(fine.rgb, soil, 0.25) * PEBBLE_TONE, smoothstep(PEBBLE_GREY.x, PEBBLE_GREY.y, grey) * (1.0 - rock));
	float light = mix(FIELD_STONE_LIGHT.x, FIELD_STONE_LIGHT.y, clamp((field.a - FIELD_STONE.y) / (1.0 - FIELD_STONE.y), 0.0, 1.0));
	vec3 stone_color = mix(FIELD_STONE_HUE * light, soil, 0.5);
	look.albedo = mix(soil, stone_color, rock);
	bend += (fine_n.xy * 2.0 - 1.0) * (1.0 - rock);
	look.normal = normalize(vec3(n.x + bend.x, n.y, n.z + bend.y));
	look.occlusion = mix(fine_n.a, 1.0, rock);
	look.detail = fine.a;
	look.steep = steep;

	if (steep > 0.01) {
		vec3 w = pow(abs(n), vec3(4.0));
		w.y *= 0.35;
		w = max(w / (w.x + w.y + w.z) - AXIS_LEAST, vec3(0.0));
		w /= w.x + w.y + w.z;
		Cliff rock_face = Cliff(vec3(0.0), vec3(0.0), 0.0);
		float far = smoothstep(CLIFF_FAR.x, CLIFF_FAR.y, dist);
		if (far < 1.0) {
			add_cliff(rock_face, at, at_dx, at_dy, w, STRATA_TILE, STONE_TILE, 1.0 - far, 1.0, false);
		}
		if (far > 0.0) {
			add_cliff(rock_face, at, at_dx, at_dy, w, CLIFF_FAR_TILE, CLIFF_FAR_TILE, far, CLIFF_FAR_GAIN, true);
		}
		// Broad dark and pale runs down the face.
		float streak = textureLod(ground_noise, vec2((at.x + at.z) * 0.023, at.y * 0.006), 1.0).b;
		vec3 cliff = base * rock_face.color * (0.88 + 0.36 * streak) * (0.88 + 0.24 * noise.r) * 1.15;
		look.albedo = mix(look.albedo, cliff, steep);
		look.normal = normalize(mix(look.normal, normalize(n + rock_face.tilt * 1.2), steep));
		look.occlusion = mix(look.occlusion, rock_face.open, steep);
	}

	// Small stones shade the ground behind them: four height readings toward the sun, in the fine surface up close and in
	// the stone field beyond it.
	float shade = 0.0;
	if (open && sun.y > 0.02 && steep < 0.5 && dist < FIELD_SHADE) {
		vec2 toward = normalize(sun.xz);
		float rise = sun.y / max(length(sun.xz), 0.05);
		if (dist < NEAR_SHADE) {
			float turned = step(1.5, layer);
			vec2 s_uv = mix(uv, uv * TURN, turned);
			float level = level_of(uv_dx, uv_dy);
			vec2 way = mix(toward, toward * TURN, turned) / DETAIL_TILE;
			float relief = layer < 0.5 ? DETAIL_RELIEF.x : (layer < 1.5 ? DETAIL_RELIEF.y : DETAIL_RELIEF.z);
			float here = textureLod(ground_albedo, vec3(s_uv, layer), level).a * relief;
			float a = textureLod(ground_albedo, vec3(s_uv + way * 0.008, layer), level).a * relief;
			float b = textureLod(ground_albedo, vec3(s_uv + way * 0.032, layer), level).a * relief;
			float c = textureLod(ground_albedo, vec3(s_uv + way * 0.072, layer), level).a * relief;
			float d = textureLod(ground_albedo, vec3(s_uv + way * 0.128, layer), level).a * relief;
			shade = max(max(shaded_by(a, here, 0.008, rise), shaded_by(b, here, 0.032, rise)),
				max(shaded_by(c, here, 0.072, rise), shaded_by(d, here, 0.128, rise)));
			shade = clamp(shade, 0.0, 1.0) * smoothstep(NEAR_SHADE, 6.0, dist);
		} else {
			vec2 way = toward / FIELD_TILE;
			float level = level_of(field_dx, field_dy);
			vec2 a = textureLod(ground_normal, vec3(field_uv + way * 0.05, FIELD), level).ba;
			vec2 b = textureLod(ground_normal, vec3(field_uv + way * 0.13, FIELD), level).ba;
			vec2 c = textureLod(ground_normal, vec3(field_uv + way * 0.26, FIELD), level).ba;
			vec2 d = textureLod(ground_normal, vec3(field_uv + way * 0.45, FIELD), level).ba;
			vec4 high = vec4(a.y, b.y, c.y, d.y) * step(vec4(0.01), vec4(a.x, b.x, c.x, d.x)) * step(vec4(a.x, b.x, c.x, d.x), vec4(stony));
			high *= FIELD_HIGH;
			float here = mix(FIELD_SOIL, field_n.a, shown) * FIELD_HIGH;
			shade = max(max(shaded_by(high.x, here, 0.05, rise), shaded_by(high.y, here, 0.13, rise)),
				max(shaded_by(high.z, here, 0.26, rise), shaded_by(high.w, here, 0.45, rise)));
			shade = clamp(shade, 0.0, 1.0) * smoothstep(NEAR_SHADE, 14.0, dist) * smoothstep(FIELD_SHADE, 45.0, dist);
		}
	}
	look.sunlit = 1.0 - shade;
	float plain = smoothstep(PLAIN.x, PLAIN.y, dist);
	look.albedo = mix(look.albedo, base, plain);
	look.normal = normalize(mix(look.normal, n, plain));
	return look;
}
