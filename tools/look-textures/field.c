// Bakes the wide stone field (24 m of ground seen from above, with a list of its stones), a moss carpet and the zone map
// that says where stones and drifts lie.
//   out/field_a.png  the soil, which runs on under the stones; alpha = up to RIM how near a stone's foot is, from ON_STONE on
//                    a stone, higher the lighter it is (LIGHT_LOW .. LIGHT_HIGH, linear)
//   out/field_n.png  the soil's normal xy, blue = the threshold of the stone here or whose foot is near (it shows where the
//                    ground is stonier than this), alpha = height above the lowest soil, FIELD_HIGH metres at full white
//   out/field_stones.json  tile (m), tones (sRGB hex) and [x, z, width, depth, yaw, threshold, tone] per stone; every
//                    painted stone is listed, so the game can stand a real one on it
//   out/moss_a.png, out/moss_n.png  as ground.c's sets
//   out/zones.png  red = stones, green = drifts, blue = tone, alpha = fine tone
#include "bake.h"
#define R 2048
#define OUT 1024
#define SIZE 24.0f
#define LISTED 0.06f
#define FIELD_HIGH 0.35f
#define RIM 0.5f
#define ON_STONE 0.7f
#define LIGHT_LOW 0.05f
#define LIGHT_HIGH 0.38f
static uint32_t SEED = 31;
static const uint32_t TONES[7] = {0x6d5a4e, 0x7d6a5c, 0x8a7768, 0x5d5049, 0x94796a, 0xa08a78, 0x70625a};
// The same stones as the game draws them, whose light turns every tone redder.
static const uint32_t REAL_TONES[7] = {0x5e5b5a, 0x6d6a68, 0x7b7875, 0x52504f, 0x807b78, 0x8c8784, 0x65625f};
static const float WIND_X = 0.92f, WIND_Y = 0.39f;
static inline float smin(float a, float b, float k) { float h = clampf(0.5f + 0.5f * (b - a) / k, 0, 1); return lerpf(b, a, h) - k * h * (1 - h); }
typedef struct { float x, y, D, turn, stretch, top, keep; uint32_t id; int tone; } Stone;
static Map soil, top, keep, tail; static uint32_t *ids; static V3 *col, *ground; static Stone *stones; static int count;

static void soil_row(int y, void *c) { (void)c;
	for (int x = 0; x < R; x++) {
		float u = (x + 0.5f) / R, v = (y + 0.5f) / R;
		float swell = 0.070f * fbm(u, v, 5, 5, 0.52f, SEED) + 0.030f * ridged(u + 0.01f * fbm(u, v, 9, 3, 0.5f, SEED + 3), v, 11, 4, 0.5f, SEED + 4);
		float clod = sstep(-0.1f, 0.5f, fbm(u, v, 14, 4, 0.55f, SEED + 6));
		soil.d[(size_t)y * R + x] = swell + 0.010f * fbm(u, v, 60, 4, 0.6f, SEED + 9) + clod * 0.014f * (ridged(u, v, 90, 3, 0.55f, SEED + 8) - 0.6f);
	}
}
// A convex solid cut by random planes, seen from above. Its flat drawing is what the game covers with a real stone.
static void stamp(Stone *s) {
	Rng r = {s->id}; float px = SIZE / R, rad = s->D * 0.5f; V3 n[20]; float d[20]; int np = 9 + (int)(rnd(&r) * 7);
	for (int i = 0; i < np; i++) { float z = rr(&r, -0.30f, 0.90f), a = rnd(&r) * 6.2831853f, c = sqrtf(1 - z * z); n[i] = (V3){c * cosf(a), c * sinf(a), z}; d[i] = rad * rr(&r, 0.74f, 1.0f); }
	float tilt = rnd(&r) * 6.2831853f, ts = rr(&r, 0, 0.30f); n[0] = (V3){ts * cosf(tilt), ts * sinf(tilt), sqrtf(1 - ts * ts)}; d[0] = rad * rr(&r, 0.45f, 0.85f);
	float ct = cosf(s->turn), st = sinf(s->turn), k = rad * 0.09f, sink = rr(&r, 0.10f, 0.35f) * rad; int span = (int)(rad * 1.3f / px) + 2, ix = (int)(s->x / px), iy = (int)(s->y / px);
	float base = at(soil, ix, iy), best = 0;
	for (int j = -span; j <= span; j++) for (int i = -span; i <= span; i++) {
		float x0 = (ix + i + 0.5f) * px - s->x, y0 = (iy + j + 0.5f) * px - s->y, x = x0 * ct + y0 * st, y = (-x0 * st + y0 * ct) / s->stretch, z = 1e9f; int in = 1;
		for (int p = 0; p < np && in; p++) { float q = d[p] - n[p].x * x - n[p].y * y; if (n[p].z > 0.06f) z = z > 1e8f ? q / n[p].z : smin(z, q / n[p].z, k); else if (q < 0) in = 0; }
		if (!in) continue;
		float up = z * 0.85f - sink + (s->D > 0.08f ? s->D * 0.03f * fbm(x0 / s->D * 0.9f + 3, y0 / s->D * 0.9f + 5, 4, 4, 0.55f, s->id) : 0);
		size_t q = (size_t)wrap(iy + j, R) * R + wrap(ix + i, R);
		if (up > 0.004f && base + up > soil.d[q] && base + up > top.d[q]) { top.d[q] = base + up; ids[q] = (uint32_t)(s - stones) + 1; keep.d[q] = s->keep; if (up > best) best = up; }
	}
	s->top = best;
	if (s->D < 0.12f) return;
	// The wind leaves a pale tail of dust behind it.
	float len = s->D * rr(&r, 1.6f, 3.4f); int reach = (int)(len / px) + 2;
	for (int j = -reach; j <= reach; j++) for (int i = -reach; i <= reach; i++) {
		float x0 = i * px, y0 = j * px, along = x0 * WIND_X + y0 * WIND_Y, side = fabsf(-x0 * WIND_Y + y0 * WIND_X); if (along < 0 || along > len) continue;
		float w = s->D * 0.42f * (1 - along / len); if (side > w) continue;
		size_t q = (size_t)wrap(iy + j, R) * R + wrap(ix + i, R); float t = (1 - side / w) * (1 - along / len) * 0.8f; if (t > tail.d[q]) tail.d[q] = t;
	}
}
static int by_size(const void *a, const void *b) { float x = ((const Stone *)a)->D, y = ((const Stone *)b)->D; return x < y ? -1 : x > y; }
static void color_row(int y, void *c) { (void)c;
	V3 sand = hex(0xa9764e), red = hex(0x9a5f3c), pale = hex(0xc0936a);
	for (int x = 0; x < R; x++) {
		size_t q = (size_t)y * R + x; float u = (x + 0.5f) / R, v = (y + 0.5f) / R; uint32_t h = h2(x, y, 99);
		float lo = fbm(u, v, 6, 6, 0.6f, SEED + 80), hi = fbm(u, v, 260, 3, 0.7f, SEED + 82);
		V3 s = mix3(sand, lo > 0 ? pale : red, fabsf(lo) * 0.8f); float g = 1 + 0.15f * hi + 0.20f * (f01(h) - 0.5f);
		if (f01(h32(h)) > 0.965f) g *= 0.66f; else if (f01(h32(h ^ 5)) > 0.985f) g *= 1.25f;
		s = mix3(mul3(s, g), mul3(pale, 1.06f), tail.d[q] * 0.7f); ground[q] = s;
		if (ids[q]) {
			Stone *k = &stones[ids[q] - 1]; float n1 = fbm(u, v, 200, 4, 0.6f, k->id & 1023);
			s = mul3(hex(TONES[k->tone]), 0.92f * (1 + 0.24f * n1 + 0.12f * (f01(h) - 0.5f)) * lerpf(0.84f, 1.18f, f01(h32(k->id ^ 9))));
		}
		col[q] = s;
	}
}
typedef struct { Map h; V3 *c; uint8_t *a, *n, *p; float lo, hi, px, gain; int plain; V3 gainc; Map mark, keep, high; } Post;
static void post_row(int y, void *ctx) {
	Post *o = ctx; static const int step[9] = {1, 2, 3, 5, 8, 12, 18, 28, 42};
	for (int x = 0; x < OUT; x++) {
		size_t q = (size_t)y * OUT + x; float h = o->h.d[q], dx = (at(o->h, x + 1, y) - at(o->h, x - 1, y)) / (2 * o->px) * o->gain, dy = (at(o->h, x, y + 1) - at(o->h, x, y - 1)) / (2 * o->px) * o->gain;
		float il = 1 / sqrtf(1 + dx * dx + dy * dy); V3 nn = {-dx * il, -dy * il, il}; float occ = 0;
		for (int k = 0; k < 16; k++) { float a = k * 6.2831853f / 16 + 0.2f, ca = cosf(a), sa = sinf(a), best = 0; for (int m = 0; m < 9; m++) { int ddx = (int)roundf(ca * step[m]), ddy = (int)roundf(sa * step[m]); float dd = sqrtf(ddx * ddx + ddy * ddy) * o->px, t = (at(o->h, x + ddx, y + ddy) - h) / dd; if (t > best) best = t; } occ += best / sqrtf(1 + best * best); }
		float ao = powf(clampf(1 - occ / 16, 0, 1), 1.3f); V3 c = o->c[q]; uint8_t *a = o->a + q * 4, *n = o->n + q * 4, *p = o->p + q * 3;
		if (!o->plain) { c.x *= o->gainc.x; c.y *= o->gainc.y; c.z *= o->gainc.z; c = mul3(c, lerpf(1, ao, 0.75f)); }
		a[0] = srgb(c.x) * 255 + 0.5f; a[1] = srgb(c.y) * 255 + 0.5f; a[2] = srgb(c.z) * 255 + 0.5f; a[3] = clampf(o->plain ? (h - o->lo) / (o->hi - o->lo) : o->mark.d[q], 0, 1) * 255 + 0.5f;
		n[0] = (nn.x * 0.5f + 0.5f) * 255 + 0.5f; n[1] = (nn.y * 0.5f + 0.5f) * 255 + 0.5f; n[2] = o->plain ? 240 : clampf(o->keep.d[q], 0, 1) * 255 + 0.5f; n[3] = (o->plain ? ao : clampf((o->high.d[q] - o->lo) / FIELD_HIGH, 0, 1)) * 255 + 0.5f;
		float lit = fmaxf(0, nn.x * -0.55f + nn.y * -0.45f + nn.z * 0.70f) * 1.9f;
		if (!o->plain) { float m = o->mark.d[q]; if (m >= ON_STONE) { float l = lerpf(LIGHT_LOW, LIGHT_HIGH, (m - ON_STONE) / (1 - ON_STONE)); c = (V3){l * 1.28f, l * 0.915f, l * 0.70f}; } else c = mul3(c, 1 - 0.45f * fminf(m / RIM, 1)); }
		p[0] = srgb(c.x * (lit + 0.42f * ao)) * 255; p[1] = srgb(c.y * (lit * 0.94f + 0.36f * ao)) * 255; p[2] = srgb(c.z * (lit * 0.86f + 0.31f * ao)) * 255;
	}
}
static void field(void) {
	soil = map_new(R); top = map_new(R); keep = map_new(R); tail = map_new(R); ids = calloc((size_t)R * R, 4); col = calloc((size_t)R * R, sizeof(V3)); ground = calloc((size_t)R * R, sizeof(V3));
	for (size_t q = 0; q < (size_t)R * R; q++) top.d[q] = -1e3f;
	rows(R, soil_row, NULL);
	// Rocks at least D across per square metre: L exp(-s D), as counted at the Viking landers.
	float L = 6.4f, s = 10.0f, dmin = 0.026f, dmax = 0.62f; Rng r = {h32(SEED)}; int want = (int)(SIZE * SIZE * L * (expf(-s * dmin) - expf(-s * dmax)));
	stones = calloc(want, sizeof(Stone)); float e0 = expf(-s * dmin), e1 = expf(-s * dmax); float *seedx = malloc(60 * 8);
	for (int i = 0; i < 60; i++) { seedx[i * 2] = rnd(&r) * SIZE; seedx[i * 2 + 1] = rnd(&r) * SIZE; }
	for (int i = 0; i < want; i++) {
		Stone *k = &stones[count++]; k->D = -logf(lerpf(e0, e1, rnd(&r))) / s; int g = (int)(rnd(&r) * 60); float a = rnd(&r) * 6.2831853f, far = sqrtf(-2 * logf(rnd(&r) + 1e-6f)) * 0.8f;
		if (rnd(&r) < 0.45f) { k->x = seedx[g * 2] + cosf(a) * far; k->y = seedx[g * 2 + 1] + sinf(a) * far; } else { k->x = rnd(&r) * SIZE; k->y = rnd(&r) * SIZE; }
		k->x -= floorf(k->x / SIZE) * SIZE; k->y -= floorf(k->y / SIZE) * SIZE; k->turn = rnd(&r) * 6.2831853f; k->stretch = rr(&r, 0.62f, 1.0f); k->keep = rr(&r, 0.04f, 0.98f); k->id = h32(r.s) | 1; k->tone = (int)(rnd(&r) * 7);
	}
	qsort(stones, count, sizeof(Stone), by_size); for (int i = 0; i < count; i++) if (stones[i].D >= LISTED) stamp(&stones[i]);
	// A stone that barely breaks the soil is not listed, so it is not painted either.
	for (size_t q = 0; q < (size_t)R * R; q++) if (ids[q] && stones[ids[q] - 1].top < 0.012f) ids[q] = 0;
	// Soil banked against the stones, then the stones set on it.
	Map b = map_new(R); for (size_t q = 0; q < (size_t)R * R; q++) b.d[q] = ids[q] ? fminf(top.d[q] - soil.d[q], 0.12f) : 0;
	blur1(b, 5); blur1(b, 5); for (size_t q = 0; q < (size_t)R * R; q++) { soil.d[q] += 0.45f * b.d[q] + 0.02f * tail.d[q]; if (ids[q] && top.d[q] <= soil.d[q]) ids[q] = 0; }
	rows(R, color_row, NULL);
	Post o = {map_new(OUT), calloc(OUT * OUT, sizeof(V3)), malloc(OUT * OUT * 4), malloc(OUT * OUT * 4), malloc(OUT * OUT * 3), 1e9f, -1e9f, SIZE / OUT, 1.0f, 0, {1, 1, 1}, map_new(OUT), map_new(OUT), map_new(OUT)};
	double m[3] = {0, 0, 0}, rk[3] = {0, 0, 0}, high = 0; int rocks = 0; Map fade = map_new(OUT);
	for (int y = 0; y < OUT; y++) for (int x = 0; x < OUT; x++) {
		size_t w = (size_t)y * OUT + x; int in = 0, big = 0; float h = 0, t = 0, kp = 0; V3 c = {0, 0, 0}, r1 = {0, 0, 0};
		for (int j = 0; j < 2; j++) for (int i = 0; i < 2; i++) {
			size_t q = (size_t)(y * 2 + j) * R + x * 2 + i; h += soil.d[q] / 4; c.x += ground[q].x / 4; c.y += ground[q].y / 4; c.z += ground[q].z / 4;
			if (ids[q]) { in++; big = ids[q]; t += top.d[q]; kp += keep.d[q]; r1.x += col[q].x; r1.y += col[q].y; r1.z += col[q].z; }
		}
		o.h.d[w] = h; o.high.d[w] = h; o.c[w] = c; m[0] += c.x; m[1] += c.y; m[2] += c.z; o.lo = fminf(o.lo, h); o.hi = fmaxf(o.hi, h); high += h;
		if (in < 2) continue;
		r1 = mul3(r1, 1.0f / in); float l = r1.x * 0.30f + r1.y * 0.59f + r1.z * 0.11f; rocks++; rk[0] += r1.x / l; rk[1] += r1.y / l; rk[2] += r1.z / l;
		o.high.d[w] = t / in; o.keep.d[w] = kp / in; o.mark.d[w] = ON_STONE + (1 - ON_STONE) * clampf((l - LIGHT_LOW) / (LIGHT_HIGH - LIGHT_LOW), 0, 1);
		fade.d[w] = o.px / clampf(stones[big - 1].D * 0.45f, 0.05f, 0.18f);
	}
	// The soil's average is the regolith set's, so laying the field over it changes no tone.
	size_t all = (size_t)OUT * OUT; o.gainc = (V3){0.400f / (m[0] / all), 0.186f / (m[1] / all), 0.079f / (m[2] / all)};
	// Round each stone's foot a rim fades out over about half the stone's width, carrying the stone's threshold.
	Map near = map_new(OUT); for (size_t q = 0; q < all; q++) near.d[q] = o.mark.d[q] >= ON_STONE;
	for (int pass = 0; pass < 9; pass++) {
		Map nb = map_new(OUT), kb = map_new(OUT), fb = map_new(OUT); memcpy(nb.d, near.d, all * 4); memcpy(kb.d, o.keep.d, all * 4); memcpy(fb.d, fade.d, all * 4);
		for (int y = 0; y < OUT; y++) for (int x = 0; x < OUT; x++) {
			size_t w = (size_t)y * OUT + x; if (o.mark.d[w] >= ON_STONE) continue;
			for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
				size_t v = (size_t)wrap(y + j, OUT) * OUT + wrap(x + i, OUT); if (near.d[v] <= 0) continue;
				float n = near.d[v] - fade.d[v] * (i && j ? 1.4142f : 1.0f); if (n > nb.d[w]) { nb.d[w] = n; kb.d[w] = o.keep.d[v]; fb.d[w] = fade.d[v]; }
			}
		}
		memcpy(near.d, nb.d, all * 4); memcpy(o.keep.d, kb.d, all * 4); memcpy(fade.d, fb.d, all * 4); free(nb.d); free(kb.d); free(fb.d);
	}
	for (size_t q = 0; q < all; q++) if (o.mark.d[q] < ON_STONE) o.mark.d[q] = RIM * near.d[q] * near.d[q];
	rows(OUT, post_row, &o); png("out/field_a.png", OUT, 4, o.a); png("out/field_n.png", OUT, 4, o.n); png("out/field_view.png", OUT, 3, o.p);
	FILE *f = fopen("out/field_stones.json", "w"); int listed = 0; fprintf(f, "{\n\"tile\": %.1f,\n\"tones\": [", SIZE);
	for (int i = 0; i < 7; i++) fprintf(f, "%s\"%06x\"", i ? ", " : "", REAL_TONES[i]);
	fprintf(f, "],\n\"stones\": [\n");
	for (int i = count - 1; i >= 0; i--) { Stone *k = &stones[i]; if (k->D < LISTED || k->top < 0.012f) continue; fprintf(f, "%s[%.2f, %.2f, %.3f, %.3f, %.2f, %.3f, %d]", listed ? ",\n" : "", k->x, k->y, k->D, k->D * k->stretch, k->turn, k->keep, k->tone); listed++; }
	fprintf(f, "\n]\n}\n"); fclose(f);
	printf("field: %d stones, %d listed, cover %.1f%%, soil height %.3f..%.3f mean share %.3f, rock hue %.3f %.3f %.3f\n", count, listed, 100.0 * rocks / all, o.lo, o.hi, (high / all - o.lo) / FIELD_HIGH, rk[0] / rocks, rk[1] / rocks, rk[2] / rocks);
}
static Map cushion, shade;
static void moss_row(int y, void *c) { Post *o = c;
	V3 deep = hex(0x46542c), mid = hex(0x74863f), tip = hex(0xaab06a), dry = hex(0xa08c5a), soilc = hex(0x7a5638);
	for (int x = 0; x < OUT; x++) {
		size_t q = (size_t)y * OUT + x; float u = (x + 0.5f) / OUT, v = (y + 0.5f) / OUT, w1 = 0.006f * fbm(u, v, 24, 3, 0.6f, 701), w2 = 0.006f * fbm(u, v, 24, 3, 0.6f, 702);
		Cell b = worley(u + w1, v + w2, 72, 72, 1, 704), d = worley(u + w2, v + w1, 190, 190, 1, 705);
		float sprig = clampf((b.f2 - b.f1) * 1.3f, 0, 1) * (0.35f + 0.65f * f01(b.id)), leaf = clampf((d.f2 - d.f1) * 1.8f, 0, 1) * (0.4f + 0.6f * f01(d.id)), fine = fbm(u, v, 200, 3, 0.7f, 706), cu = cushion.d[q];
		float lush = sstep(0.004f, 0.022f, cu), h = cu + lush * (0.0075f * sprig + 0.0045f * leaf) + 0.0018f * fine;
		float t = clampf(0.08f + 0.36f * sprig + 0.40f * leaf + 0.16f * fine + 6.0f * (cu - shade.d[q]), 0, 1); V3 k = t < 0.5f ? mix3(deep, mid, t * 2) : mix3(mid, tip, t * 2 - 1);
		k = mix3(k, dry, sstep(0.05f, 0.55f, fbm(u, v, 5, 5, 0.6f, 708)) * 0.6f); k = mix3(mul3(soilc, 0.8f + 0.4f * leaf), k, lush);
		o->h.d[q] = h; o->c[q] = mul3(k, 0.85f + 0.3f * f01(d.id));
	}
}
static void moss(void) {
	cushion = map_new(OUT); shade = map_new(OUT); Rng r = {h32(909)}; float px = 3.0f / OUT;
	for (int i = 0; i < 2600; i++) { // overlapping mounds, the big ones first
		float rad = i < 90 ? rr(&r, 0.16f, 0.34f) : i < 700 ? rr(&r, 0.05f, 0.14f) : rr(&r, 0.018f, 0.05f), cx = rnd(&r) * OUT, cy = rnd(&r) * OUT, tall = powf(rad, 0.75f) * rr(&r, 0.05f, 0.11f), sq = rr(&r, 0.7f, 1), a = rnd(&r) * 6.2831853f, ca = cosf(a), sa = sinf(a); int span = (int)(rad / px) + 1; float base = at(cushion, (int)cx, (int)cy) * 0.55f;
		for (int j = -span; j <= span; j++) for (int k = -span; k <= span; k++) { float x = (k * ca + j * sa) * px / rad, y = (-k * sa + j * ca) * px / rad / sq, d = x * x + y * y + 0.35f * perlin((cx + k) / 22.f, (cy + j) / 22.f, 4096, 77); if (d >= 1) continue; size_t q = (size_t)wrap((int)cy + j, OUT) * OUT + wrap((int)cx + k, OUT); float h = base + tall * sqrtf(1 - fmaxf(d, 0)), was = cushion.d[q]; cushion.d[q] = -smin(-was, -h, 0.006f); }
	}
	memcpy(shade.d, cushion.d, OUT * OUT * 4); blur1(shade, 14); blur1(shade, 14);
	Post o = {map_new(OUT), calloc(OUT * OUT, sizeof(V3)), malloc(OUT * OUT * 4), malloc(OUT * OUT * 4), malloc(OUT * OUT * 3), 1e9f, -1e9f, 3.0f / OUT, 1.0f, 1, {1, 1, 1}, {0}, {0}, {0}};
	rows(OUT, moss_row, &o); double m[3] = {0, 0, 0}; for (int q = 0; q < OUT * OUT; q++) { o.lo = fminf(o.lo, o.h.d[q]); o.hi = fmaxf(o.hi, o.h.d[q]); m[0] += o.c[q].x; m[1] += o.c[q].y; m[2] += o.c[q].z; }
	rows(OUT, post_row, &o); png("out/moss_a.png", OUT, 4, o.a); png("out/moss_n.png", OUT, 4, o.n); png("out/moss_view.png", OUT, 3, o.p); printf("moss: height %.1f mm, mean %.4f %.4f %.4f\n", (o.hi - o.lo) * 1000, m[0] / OUT / OUT, m[1] / OUT / OUT, m[2] / OUT / OUT);
}
static void zones(void) {
	enum { Z = 128 }; static uint8_t px[Z * Z * 4], view[Z * Z * 3]; double sum[4] = {0, 0, 0, 0};
	for (int y = 0; y < Z; y++) for (int x = 0; x < Z; x++) {
		float u = (x + 0.5f) / Z, v = (y + 0.5f) / Z, wx = u + 0.05f * fbm(u, v, 3, 3, 0.5f, 801), wy = v + 0.05f * fbm(u, v, 3, 3, 0.5f, 802);
		float s = fbm(wx, wy, 4, 4, 0.55f, 803), d = fbm(u * 1 + 0.03f * s, wy, 3, 4, 0.5f, 804); int q = y * Z + x;
		float c[4] = {0.10f + 0.90f * sstep(-0.32f, 0.42f, s), sstep(0.02f, 0.40f, d - 0.35f * s), 0.5f + 0.5f * fbm(u, v, 3, 5, 0.55f, 805), 0.5f + 0.5f * fbm(u, v, 9, 3, 0.55f, 806)};
		for (int k = 0; k < 4; k++) { px[q * 4 + k] = clampf(c[k], 0, 1) * 255 + 0.5f; sum[k] += c[k]; } for (int k = 0; k < 3; k++) view[q * 3 + k] = px[q * 4 + k];
	}
	png("out/zones.png", Z, 4, px); png("out/zones_view.png", Z, 3, view); printf("zones: means %.2f %.2f %.2f %.2f\n", sum[0] / Z / Z, sum[1] / Z / Z, sum[2] / Z / Z, sum[3] / Z / Z);
}
int main(int argc, char **argv) { const char *k = argc > 1 ? argv[1] : ""; if (!*k || !strcmp(k, "field")) field(); if (!*k || !strcmp(k, "moss")) moss(); if (!*k || !strcmp(k, "zones")) zones(); return 0; }
