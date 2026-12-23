// Bakes the ground texture sets: each is <name>_a.png (albedo, height) and <name>_n.png (normal xy, roughness, occlusion).
#include "bake.h"
#define R 2048
#define OUT 1024
typedef struct { const char *name; float size; Map h, stone, rough; uint32_t *id; V3 *col; float range; } Set;
static uint32_t SEED = 7;

static Set set_new(const char *name, float size) {
	Set s = {name, size, map_new(R), map_new(R), map_new(R), calloc((size_t)R * R, 4), calloc((size_t)R * R, sizeof(V3)), 0};
	for (size_t q = 0; q < (size_t)R * R; q++) s.stone.d[q] = -1e3f;
	return s;
}
static inline float smin(float a, float b, float k) { float h = clampf(0.5f + 0.5f * (b - a) / k, 0, 1); return lerpf(b, a, h) - k * h * (1 - h); }

// One angular stone: a convex solid cut by random planes, seen from above, set into the ground at (cx, cy) metres.
static void stamp(Set *s, Rng *r, float cx, float cy, float D, float sink, float squash) {
	float px = s->size / R, rad = D * 0.5f; V3 n[20]; float d[20]; int np = 10 + (int)(rnd(r) * 8);
	for (int i = 0; i < np; i++) { float z = rr(r, -0.35f, 0.95f), a = rnd(r) * 6.2831853f, c = sqrtf(1 - z * z); n[i] = (V3){c * cosf(a), c * sinf(a), z}; d[i] = rad * rr(r, 0.70f, 1.0f); }
	float tilt = rnd(r) * 6.2831853f, ts = rr(r, 0, 0.28f); n[0] = (V3){ts * cosf(tilt), ts * sinf(tilt), sqrtf(1 - ts * ts)}; d[0] = rad * rr(r, 0.35f, 0.75f);
	float turn = rnd(r) * 6.2831853f, ct = cosf(turn), st = sinf(turn), stretch = rr(r, 0.68f, 1.0f), k = rad * 0.07f;
	int span = (int)(rad * 1.25f / px) + 2, ix = (int)(cx / px), iy = (int)(cy / px); uint32_t sid = h32(r->s) | 1;
	float base = at(s->h, ix, iy);
	for (int j = -span; j <= span; j++) for (int i = -span; i <= span; i++) {
		float x0 = (ix + i + 0.5f) * px - cx, y0 = (iy + j + 0.5f) * px - cy, x = (x0 * ct + y0 * st), y = (-x0 * st + y0 * ct) / stretch, z = 1e9f; int in = 1;
		for (int p = 0; p < np && in; p++) { float q = d[p] - n[p].x * x - n[p].y * y; if (n[p].z > 0.06f) z = z > 1e8f ? q / n[p].z : smin(z, q / n[p].z, k); else if (q < 0) in = 0; }
		if (!in) continue;
		float rough = D > 0.02f ? D * 0.035f * fbm(x0 / D * 0.9f + 3, y0 / D * 0.9f + 5, 4, 4, 0.55f, sid) : 0;
		float top = base + z * squash - sink * rad + rough; size_t q = (size_t)wrap(iy + j, R) * R + wrap(ix + i, R);
		if (top > s->h.d[q] && top > s->stone.d[q]) { s->stone.d[q] = top; s->id[q] = sid; }
	}
}
static void scatter(Set *s, uint32_t seed, float cover, float dmin, float dmax, float power, float sink, float squash, float clump) {
	Rng r = {h32(seed)}; float area = 0, want = cover * s->size * s->size; int guard = 0;
	float ratio = powf(dmin / dmax, power); int cap = 400000; float *ds = malloc(cap * 4); int n = 0;
	while (area < want && n < cap) { float D = dmin * powf(1 - rnd(&r) * (1 - ratio), -1 / power); ds[n++] = D; area += 0.6f * D * D; }
	for (int i = 0; i < n; i++) { // biggest first would hide small ones; draw small first, big last
		int m = i; for (int k = 0; k < 1; k++) m = i; (void)m; }
	int cmp(const void *a, const void *b);
	qsort(ds, n, 4, cmp);
	for (int i = 0; i < n && guard < 4000000; i++) {
		float x, y; int t = 0;
		do { x = rnd(&r) * s->size; y = rnd(&r) * s->size; guard++; } while (t++ < 12 && rnd(&r) > lerpf(1, sstep(-0.25f, 0.45f, fbm(x / s->size, y / s->size, 3, 3, 0.6f, seed + 5)), clump));
		stamp(s, &r, x, y, ds[i], sink * rr(&r, 0.5f, 1.4f), squash * rr(&r, 0.75f, 1.15f));
	}
	free(ds); printf("%s: %d stones\n", s->name, n);
}
int cmp(const void *a, const void *b) { float x = *(const float *)a, y = *(const float *)b; return x < y ? -1 : x > y; }

typedef struct { Set *s; int kind; } Ctx;
static void sand_row(int y, void *c) {
	Set *s = ((Ctx *)c)->s; int kind = ((Ctx *)c)->kind;
	for (int x = 0; x < R; x++) {
		float u = (x + 0.5f) / R, v = (y + 0.5f) / R, h = 0;
		if (kind == 0) { float clod = sstep(-0.15f, 0.5f, fbm(u, v, 5, 4, 0.55f, SEED + 13));
			h = 0.022f * fbm(u, v, 2, 5, 0.5f, SEED) + 0.0042f * fbm(u, v, 24, 4, 0.62f, SEED + 9) + clod * 0.0085f * (ridged(u, v, 34, 3, 0.55f, SEED + 14) - 0.6f); }
		if (kind == 1) { h = 0.014f * fbm(u, v, 3, 5, 0.5f, SEED + 20) + 0.004f * fbm(u, v, 30, 4, 0.6f, SEED + 29); }
		if (kind == 2) {
			float warp = 1.15f * fbm(u, v, 3, 3, 0.5f, SEED + 40) + 0.16f * fbm(u, v, 14, 2, 0.5f, SEED + 41), t = v * 22 + warp; t -= floorf(t);
			float prof = t < 0.68f ? sstep(0, 0.68f, t) : 1 - sstep(0.68f, 1, t), amp = 0.0065f * (0.55f + 0.45f * sstep(-0.5f, 0.5f, fbm(u, v, 4, 3, 0.5f, SEED + 43)));
			h = amp * prof + 0.016f * fbm(u, v, 2, 3, 0.45f, SEED + 44) + 0.0008f * fbm(u, v, 90, 3, 0.6f, SEED + 46);
		}
		// coarse grains
		int cells = (int)(s->size / 0.0085f); Cell g = worley(u, v, cells, cells, 0.9f, SEED + 60 + kind); float gr = 0.2f + 0.3f * f01(h32(g.id));
		float where = sstep(kind == 2 ? 0.25f : -0.25f, 0.5f, fbm(u, v, 5, 4, 0.6f, SEED + 63 + kind)) * (f01(h32(g.id ^ 77)) > 0.45f);
		h += where * 0.0085f * 0.55f * sqrtf(fmaxf(gr * gr - g.f1 * g.f1, 0));
		s->h.d[(size_t)y * R + x] = h;
	}
}
static const uint32_t STONES[10] = {0x54463d, 0x4a3b33, 0x65574d, 0x6f4d3a, 0x83583e, 0x7b6a5e, 0x96704f, 0x5d4e4a, 0x8a5237, 0xa98a6b};
static Map g_sandh;
static void color_row(int y, void *c) {
	Set *s = ((Ctx *)c)->s; int kind = ((Ctx *)c)->kind;
	V3 sand = hex(0xa9764e), red = hex(0x9a5f3c), pale = hex(0xc0936a), dust = hex(0xb78458);
	for (int x = 0; x < R; x++) {
		size_t q = (size_t)y * R + x; float u = (x + 0.5f) / R, v = (y + 0.5f) / R; uint32_t h = h2(x, y, 99);
		float lo = fbm(u, v, 3, 5, 0.6f, SEED + 80 + kind), hi = fbm(u, v, 160, 3, 0.7f, SEED + 82 + kind);
		V3 col = mix3(sand, lo > 0 ? pale : red, fabsf(lo) * 0.75f); float g = 1 + 0.16f * hi + 0.22f * (f01(h) - 0.5f);
		if (f01(h32(h)) > 0.982f) g *= 0.62f; else if (f01(h32(h ^ 5)) > 0.988f) g *= 1.3f;
		if (kind == 2) { float curv = s->h.d[q] - 0.25f * (at(s->h, x + 14, y) + at(s->h, x - 14, y) + at(s->h, x, y + 14) + at(s->h, x, y - 14)); g *= 1 + clampf(curv * 70, -0.16f, 0.13f); }
		col = mul3(col, g); float rough = 0.96f + 0.04f * hi;
		if (s->stone.d[q] > s->h.d[q]) {
			uint32_t id = s->id[q]; V3 st = hex(STONES[id % 10]); float up = (s->stone.d[q] - s->h.d[q]);
			float n1 = fbm(u, v, 40, 4, 0.6f, id & 1023), n2 = fbm(u, v, 200, 2, 0.6f, SEED + 90);
			st = mul3(st, (0.75f + 0.5f * f01(h32(id))) * (1 + 0.22f * n1 + 0.2f * n2));
			float coat = kind == 1 ? 0.06f : 0.18f, film = clampf(coat + (kind == 1 ? 0.62f : 0.5f) * f01(h32(id ^ 3)) * f01(h32(id ^ 3)) * sstep(-0.4f, 0.5f, n1) + 0.75f * (1 - sstep(0.0f, 0.007f, up)), 0, 0.9f);
			col = mix3(st, mul3(dust, 1 + 0.14f * n2), film); rough = lerpf(0.74f, 0.95f, film); s->h.d[q] = s->stone.d[q]; s->stone.d[q] = 1;
		} else s->stone.d[q] = 0;
		s->col[q] = col; s->rough.d[q] = rough;
	}
}
// Sand banked up round the stones: the stones' own height, blurred, added to the ground under them.
static void bank(Set *s, float amount, int r) {
	Map b = map_new(R);
	for (size_t q = 0; q < (size_t)R * R; q++) b.d[q] = s->stone.d[q] > s->h.d[q] ? s->stone.d[q] - s->h.d[q] : 0;
	blur1(b, r); blur1(b, r); for (size_t q = 0; q < (size_t)R * R; q++) s->h.d[q] += amount * b.d[q]; free(b.d);
}

// ---- rock surfaces
// Chiselled facets: the lowest of the tilted planes hung on the nearest cell points (broken-rock faces, no drawn outlines).
static float facet2(float u, float v, int per, int pery, float tilt, float drop, uint32_t s, uint32_t *id) {
	float x = u * per, y = v * pery, best = 1e9f; int ix = (int)floorf(x), iy = (int)floorf(y);
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		uint32_t h = h2(wrap(ix + i, per), wrap(iy + j, pery), s), g = h32(h), k = h32(g), l = h32(k); float dx = x - (ix + i + 0.5f + (f01(h) - 0.5f) * 0.9f), dy = y - (iy + j + 0.5f + (f01(g) - 0.5f) * 0.9f);
		float z = drop * f01(k) + tilt * ((f01(l) - 0.5f) * dx + (f01(h32(l)) - 0.5f) * dy) + 0.55f * (dx * dx + dy * dy); if (z < best) { best = z; *id = l; }
	}
	return best;
}
static float facet(float u, float v, int per, float tilt, float drop, uint32_t s, uint32_t *id) { return facet2(u, v, per, per, tilt, drop, s, id); }
static void stone_row(int y, void *c) { // weathered volcanic rock for boulders and outcrops
	Set *s = ((Ctx *)c)->s; V3 a = hex(0x75594a), b = hex(0x594a42), e = hex(0x8c6a52), dust = hex(0xb08560);
	for (int x = 0; x < R; x++) {
		size_t q = (size_t)y * R + x; float u = (x + 0.5f) / R, v = (y + 0.5f) / R; uint32_t i0, i1, i2;
		float w1 = fbm(u, v, 5, 5, 0.6f, 301), w2 = fbm(u, v, 5, 5, 0.6f, 302), wu = u + 0.018f * w1, wv = v + 0.018f * w2;
		float f0 = facet(wu, wv, 4, 1.5f, 0.55f, 310, &i0), f1 = facet(wu + 0.31f, wv + 0.17f, 10, 1.4f, 0.5f, 311, &i1), f2 = facet(wu, wv, 27, 1.2f, 0.5f, 312, &i2);
		float mid = fbm(u, v, 9, 6, 0.6f, 340), fine = fbm(u, v, 110, 4, 0.7f, 341), ro = ridged(u, v, 14, 5, 0.55f, 342);
		float h = 0.105f * f0 + 0.034f * f1 + 0.010f * f2 + 0.018f * mid + 0.012f * (ro - 0.6f) + 0.0022f * fine;
		Cell k = worley(wu + 0.01f * mid, wv + 0.01f * fine, 3, 3, 1, 350); float cr = (1 - sstep(0.004f, 0.035f, k.f2 - k.f1)) * sstep(0.1f, 0.5f, fbm(u, v, 3, 3, 0.5f, 351)); h -= 0.022f * cr;
		Cell p = worley(u + 0.004f * fine, v, 70, 70, 1, 330); float ps = 0.10f + 0.28f * f01(h32(p.id ^ 4)), pit = sstep(ps, ps * 0.4f, p.f1) * (f01(h32(p.id)) > 0.6f) * sstep(0.0f, 0.5f, fbm(u, v, 3, 4, 0.55f, 331)); h -= 0.012f * ps * pit;
		float t = clampf(0.5f + 0.22f * (f01(i0) - 0.5f) + 0.22f * (f01(i1) - 0.5f) + 0.55f * mid, 0, 1); V3 col = t < 0.5f ? mix3(b, a, t * 2) : mix3(a, e, t * 2 - 1);
		col = mul3(col, (1 + 0.30f * fine + 0.14f * (f01(h2(x, y, 8)) - 0.5f)) * (1 - 0.45f * cr) * (1 - 0.3f * pit));
		float film = sstep(-0.1f, 0.7f, fbm(u, v, 4, 6, 0.62f, 345)) * 0.5f; col = mix3(col, mul3(dust, 1 + 0.12f * fine), film);
		s->h.d[q] = h; s->col[q] = col; s->rough.d[q] = lerpf(0.80f, 0.96f, film) + 0.06f * fine; s->stone.d[q] = 1 - film;
	}
}
static float g_edge[64], g_out[64], g_tone[64]; static int g_layers;
static void strata_row(int y, void *c) { // layered cliff rock: v is height; beds stand out in broken ledges over chiselled faces
	Set *s = ((Ctx *)c)->s; V3 a = hex(0x8f6a50), b = hex(0x74543f), e = hex(0xa27c5d), d = hex(0x604a3e);
	for (int x = 0; x < R; x++) {
		size_t q = (size_t)y * R + x; float u = (x + 0.5f) / R, v0 = 1 - (y + 0.5f) / R; uint32_t i0, i1, i2;
		float big = fbm(u, v0, 2, 4, 0.5f, 401), rag = fbm(u, v0, 9, 6, 0.62f, 402), rag2 = fbm(u, v0, 9, 6, 0.62f, 403);
		float wu = u + 0.012f * rag, wv = v0 + 0.012f * rag2;
		float f0 = facet2(wu, wv, 5, 8, 1.5f, 0.6f, 410, &i0), f1 = facet2(wu + 0.21f, wv + 0.4f, 12, 19, 1.4f, 0.55f, 411, &i1), f2 = facet2(wu, wv, 34, 48, 1.2f, 0.5f, 412, &i2);
		float v = v0 + 0.024f * big + 0.0085f * rag + 0.010f * (f01(i0) - 0.5f) + 0.004f * (f01(i1) - 0.5f); v -= floorf(v); int k = 0; while (k < g_layers - 1 && v > g_edge[k + 1]) k++;
		float th = (g_edge[k + 1] - g_edge[k]) * s->size, up = (v - g_edge[k]) * s->size, down = th - up;
		float along = sstep(-0.30f, 0.45f, fbm(u, v0, 4, 5, 0.58f, 420 + k)), led = g_out[k] * along * sstep(0, 0.03f, up) * (0.35f + 0.65f * sstep(0, 0.16f, down));
		float mid = fbm(u, v0, 10, 6, 0.6f, 440), fine = fbm(u, v0, 130, 4, 0.7f, 441), ro = ridged(u, v0, 16, 5, 0.58f, 442), lam = sinf(v * s->size * 6.2831853f / 0.055f + 5 * mid) * sstep(-0.1f, 0.5f, rag2);
		float gully = sstep(0.15f, 0.7f, fbm(u + 0.03f * big, 0.3f, 8, 4, 0.6f, 446) + 0.35f * fbm(u, v0, 3, 3, 0.5f, 445));
		float h = 0.26f * f0 + 0.10f * f1 + 0.026f * f2 + led + 0.045f * mid + 0.04f * (ro - 0.6f) + 0.0035f * fine + 0.004f * lam + 0.10f * big - 0.14f * gully;
		float tone = clampf(0.5f + 0.34f * (g_tone[k] - 0.5f) + 0.16f * (f01(i0) - 0.5f) + 0.16f * (f01(i1) - 0.5f) + 0.5f * mid + 0.05f * lam, 0, 1);
		V3 col = tone < 0.33f ? mix3(d, b, tone * 3) : tone < 0.66f ? mix3(b, a, tone * 3 - 1) : mix3(a, e, tone * 3 - 2); float dark = (1 - sstep(0, 0.035f, up)) * 0.30f * along;
		col = mul3(col, (1 + 0.26f * fine + 0.12f * (f01(h2(x, y, 18)) - 0.5f)) * (1 - dark));
		s->h.d[q] = h; s->col[q] = col; s->rough.d[q] = 0.9f + 0.05f * fine; s->stone.d[q] = 1;
	}
}
static void strata_dust(Set *s) { // dust lying on the ledges (where the face leans back)
	V3 dust = hex(0xbd9068); float px = s->size / R;
	for (int y = 0; y < R; y++) for (int x = 0; x < R; x++) { size_t q = (size_t)y * R + x; float lean = (at(s->h, x, y + 5) - at(s->h, x, y - 5)) / (10 * px); float f = sstep(0.25f, 1.3f, lean) * 0.75f; s->col[q] = mix3(s->col[q], dust, f); s->stone.d[q] = 1 - f; }
}

typedef struct { Set *s; Map h; float px, gain; uint8_t *a, *n, *p; float lo, hi; } Post;
static void post_row(int y, void *c) {
	Post *o = c; Set *s = o->s; static const int step[9] = {1, 2, 3, 5, 8, 12, 18, 28, 42};
	for (int x = 0; x < OUT; x++) {
		V3 col = {0, 0, 0}; float rough = 0, mask = 0; for (int j = 0; j < 2; j++) for (int i = 0; i < 2; i++) { size_t q = (size_t)(y * 2 + j) * R + x * 2 + i; col.x += s->col[q].x / 4; col.y += s->col[q].y / 4; col.z += s->col[q].z / 4; rough += s->rough.d[q] / 4; mask += s->stone.d[q] / 4; }
		float h = at(o->h, x, y), dx = (at(o->h, x + 1, y) - at(o->h, x - 1, y)) / (2 * o->px) * o->gain, dy = (at(o->h, x, y + 1) - at(o->h, x, y - 1)) / (2 * o->px) * o->gain;
		float il = 1 / sqrtf(1 + dx * dx + dy * dy); V3 nn = {-dx * il, -dy * il, il}; float occ = 0;
		for (int k = 0; k < 14; k++) { float a = k * 6.2831853f / 14 + 0.2f, ca = cosf(a), sa = sinf(a), best = 0; for (int m = 0; m < 9; m++) { int dxp = (int)roundf(ca * step[m]), dyp = (int)roundf(sa * step[m]); float dd = sqrtf(dxp * dxp + dyp * dyp) * o->px; float t = (at(o->h, x + dxp, y + dyp) - h) / dd; if (t > best) best = t; } occ += best / sqrtf(1 + best * best); }
		float ao = powf(clampf(1 - occ / 14, 0, 1), 1.25f); size_t q = (size_t)(y * OUT + x);
		uint8_t *a = o->a + q * 4, *n = o->n + q * 4, *p = o->p + q * 3;
		a[0] = srgb(col.x) * 255 + 0.5f; a[1] = srgb(col.y) * 255 + 0.5f; a[2] = srgb(col.z) * 255 + 0.5f; a[3] = clampf((h - o->lo) / (o->hi - o->lo), 0, 1) * 255 + 0.5f;
		n[0] = (nn.x * 0.5f + 0.5f) * 255 + 0.5f; n[1] = (nn.y * 0.5f + 0.5f) * 255 + 0.5f; n[2] = clampf(rough, 0, 1) * 255 + 0.5f; n[3] = ao * 255 + 0.5f; (void)mask;
		float lit = fmaxf(0, nn.x * -0.55f + nn.y * -0.45f + nn.z * 0.70f) * 1.9f; V3 amb = {0.42f, 0.36f, 0.31f};
		p[0] = srgb(col.x * (lit + amb.x * ao)) * 255; p[1] = srgb(col.y * (lit * 0.94f + amb.y * ao)) * 255; p[2] = srgb(col.z * (lit * 0.86f + amb.z * ao)) * 255;
	}
}
static void finish(Set *s, float gain) {
	Post o = {s, map_new(OUT), s->size / OUT, gain, malloc(OUT * OUT * 4), malloc(OUT * OUT * 4), malloc(OUT * OUT * 3), 1e9f, -1e9f};
	for (int y = 0; y < OUT; y++) for (int x = 0; x < OUT; x++) { float h = 0; for (int j = 0; j < 2; j++) for (int i = 0; i < 2; i++) h += s->h.d[(size_t)(y * 2 + j) * R + x * 2 + i] / 4; o.h.d[y * OUT + x] = h; if (h < o.lo) o.lo = h; if (h > o.hi) o.hi = h; }
	rows(OUT, post_row, &o); char p[200];
	snprintf(p, 200, "out/%s_a.png", s->name); png(p, OUT, 4, o.a); snprintf(p, 200, "out/%s_n.png", s->name); png(p, OUT, 4, o.n); snprintf(p, 200, "out/%s_view.png", s->name); png(p, OUT, 3, o.p);
	double m[3] = {0, 0, 0}; for (size_t q = 0; q < (size_t)R * R; q++) { m[0] += s->col[q].x; m[1] += s->col[q].y; m[2] += s->col[q].z; }
	printf("%s: size %.1f m, height %.1f mm, mean linear %.4f %.4f %.4f\n", s->name, s->size, (o.hi - o.lo) * 1000, m[0] / R / R, m[1] / R / R, m[2] / R / R);
}
int main(int argc, char **argv) {
	const char *only = argc > 1 ? argv[1] : "";
	if (!*only || !strcmp(only, "regolith")) { Set s = set_new("regolith", 3); Ctx c = {&s, 0}; rows(R, sand_row, &c); scatter(&s, 11, 0.05f, 0.006f, 0.02f, 2.0f, 0.2f, 0.85f, 0.95f); scatter(&s, 12, 0.09f, 0.010f, 0.045f, 1.9f, 0.3f, 0.8f, 0.8f); bank(&s, 0.55f, 9); rows(R, color_row, &c); finish(&s, 1.15f); }
	if (!*only || !strcmp(only, "gravel")) { Set s = set_new("gravel", 3); Ctx c = {&s, 1}; rows(R, sand_row, &c); scatter(&s, 21, 0.25f, 0.006f, 0.02f, 1.8f, 0.1f, 0.85f, 0.4f); scatter(&s, 22, 0.80f, 0.012f, 0.062f, 1.7f, 0.18f, 0.8f, 0.45f); bank(&s, 0.35f, 7); rows(R, color_row, &c); finish(&s, 1.1f); }
	if (!*only || !strcmp(only, "sand")) { Set s = set_new("sand", 3); Ctx c = {&s, 2}; rows(R, sand_row, &c); scatter(&s, 31, 0.012f, 0.008f, 0.05f, 1.8f, 0.5f, 0.75f, 0.9f); bank(&s, 0.6f, 9); rows(R, color_row, &c); finish(&s, 1.3f); }
	if (!*only || !strcmp(only, "stone")) { Set s = set_new("stone", 2); Ctx c = {&s, 0}; rows(R, stone_row, &c); finish(&s, 1.0f); }
	if (!*only || !strcmp(only, "strata")) {
		Rng r = {4242}; g_layers = 17; float sum = 0, w[64]; for (int i = 0; i < g_layers; i++) { w[i] = 0.25f + powf(rnd(&r), 2.2f) * 2.4f; sum += w[i]; } g_edge[0] = 0;
		for (int i = 0; i < g_layers; i++) { g_edge[i + 1] = g_edge[i] + w[i] / sum; g_out[i] = 0.02f + 0.17f * powf(rnd(&r), 1.5f); g_tone[i] = rnd(&r); }
		Set s = set_new("strata", 6); Ctx c = {&s, 0}; rows(R, strata_row, &c); strata_dust(&s); finish(&s, 0.9f); }
	return 0;
}
