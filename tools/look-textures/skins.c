// Bakes the skins machines are made of (MachineSkins): for each, colour with a wear map (`<name>_a.png`: where paint flakes,
// steel rusts, brick takes soot first, spread evenly over 0..1) and normal, roughness and metal (`<name>_n.png`).
#include "bake.h"
#define R 1024
typedef struct { V3 c; float h, rough, metal, wear; } Px;      // h in millimetres
typedef Px (*Skin)(float u, float v, int x, int y);
static Map scratch, scuffs, scores, wear_map, height;
static Px *px;

// Spreads a map's values evenly over 0..1, so that "wear > 1 - k" covers the share k of the surface.
static int cmpf(const void *a, const void *b) { float d = *(const float *)a - *(const float *)b; return d < 0 ? -1 : d > 0; }
static void even(Map m) {
	size_t n = (size_t)m.n * m.n; int k = 0; float s[4096]; float *t = malloc(65536 * 4); Rng r = {5};
	for (int i = 0; i < 65536; i++) t[i] = m.d[(size_t)(rnd(&r) * (n - 1))];
	qsort(t, 65536, 4, cmpf); for (k = 0; k < 4096; k++) s[k] = t[k * 16]; free(t);
	for (size_t i = 0; i < n; i++) { int lo = 0, hi = 4095; float v = m.d[i]; while (lo < hi) { int mid = (lo + hi) / 2; if (s[mid] < v) lo = mid + 1; else hi = mid; } m.d[i] = lo / 4095.f; }
}
static void line(Map m, Rng *r, float x, float y, float dir, float len, float w, float a) {
	float bend = rr(r, -.0025f, .0025f); int n = len;
	for (int i = 0; i < n; i++) {
		float fade = sinf(3.14159f * (i + .5f) / n) * a; int ix = floorf(x), iy = floorf(y);
		for (int b = -2; b <= 2; b++) for (int q = -2; q <= 2; q++) {
			float d = hypotf(ix + q + .5f - x, iy + b + .5f - y), k = fade * clampf(w - d + .5f, 0, 1);
			float *t = &m.d[wrap(iy + b, m.n) * m.n + wrap(ix + q, m.n)]; if (k > *t) *t = k; }
		x += cosf(dir); y += sinf(dir); dir += bend; }
}
static void scratches(Map m, uint32_t seed, int count, int bundles) {
	Rng r = {seed}; memset(m.d, 0, (size_t)m.n * m.n * 4);
	for (int i = 0; i < count; i++) line(m, &r, rnd(&r) * m.n, rnd(&r) * m.n, rnd(&r) * 6.283f, rr(&r, 12, 120), rr(&r, .15f, .6f), rr(&r, .15f, .6f));
	for (int i = 0; i < count / 24; i++) line(m, &r, rnd(&r) * m.n, rnd(&r) * m.n, rnd(&r) * 6.283f, rr(&r, 80, 380), rr(&r, .4f, 1.3f), rr(&r, .5f, 1));
	for (int b = 0; b < bundles; b++) {
		float cx = rnd(&r) * m.n, cy = rnd(&r) * m.n, dir = rnd(&r) * 6.283f, big = rr(&r, 14, 60);
		int each = rr(&r, 8, 34); for (int i = 0; i < each; i++) line(m, &r, cx + rr(&r, -big, big), cy + rr(&r, -big, big), dir + rr(&r, -.12f, .12f), rr(&r, 12, 70), rr(&r, .1f, .5f), rr(&r, .2f, .8f)); }
}
// Deep dark scratches as something hard leaves them: a few side by side, and short nicks between.
static void gouges(Map m, uint32_t seed) {
	Rng r = {seed}; memset(m.d, 0, (size_t)m.n * m.n * 4);
	for (int b = 0; b < 9; b++) {
		float cx = rnd(&r) * m.n, cy = rnd(&r) * m.n, dir = rr(&r, .8f, 1.5f) * (rnd(&r) < .3f ? -1 : 1), len = rr(&r, 60, 210); int each = rr(&r, 2, 6);
		for (int i = 0; i < each; i++) { float off = (i - each * .5f) * rr(&r, 9, 17), slip = rr(&r, -.35f, .35f) * len; line(m, &r, cx - sinf(dir) * off + cosf(dir) * slip, cy + cosf(dir) * off + sinf(dir) * slip, dir + rr(&r, -.05f, .05f), len * rr(&r, .35f, 1.f), rr(&r, .45f, 1.05f), rr(&r, .55f, 1.f)); }
	}
	for (int i = 0; i < 26; i++) line(m, &r, rnd(&r) * m.n, rnd(&r) * m.n, rnd(&r) * 6.283f, rr(&r, 7, 26), rr(&r, .7f, 1.5f), rr(&r, .5f, 1.f));
}
static float n01(float v) { return clampf(.5f + v * .8f, 0, 1); }
static V3 grey(float g) { V3 v = {g, g, g}; return v; }
static V3 rgb(float r, float g, float b) { V3 v = {r, g, b}; return v; }
// Rust from dark scale to fresh orange, t 0..1.
static V3 rust_tone(float t) {
	V3 a = {.032f, .015f, .010f}, b = {.105f, .040f, .018f}, c = {.260f, .098f, .034f}, d = {.420f, .185f, .070f};
	return t < .35f ? mix3(a, b, t / .35f) : t < .75f ? mix3(b, c, (t - .35f) / .4f) : mix3(c, d, (t - .75f) / .25f);
}

// --- where each skin wears first ---
static void flake_row(int y, void *c) {
	for (int x = 0; x < R; x++) {
		float u = (x + .5f) / R, v = (y + .5f) / R, wx = fbm(u, v, 40, 3, .6f, 21), wy = fbm(u, v, 40, 3, .6f, 22);
		Cell big = worley(u + .010f * wx, v + .010f * wy, 74, 74, 1, 23), small = worley(u + .006f * wy, v + .006f * wx, 190, 190, 1, 24);
		wear_map.d[y * R + x] = .68f * fbm(u, v, 8, 5, .56f, 25) + .20f * (f01(h32(big.id)) - .5f) + .07f * (f01(h32(small.id)) - .5f) + .05f * fbm(u, v, 90, 3, .6f, 26); }
}
static void rust_row(int y, void *c) {
	for (int x = 0; x < R; x++) { float u = (x + .5f) / R, v = (y + .5f) / R;
		wear_map.d[y * R + x] = .6f * fbm(u, v, 6, 6, .62f, 31) + .35f * fbm(u, v, 26, 5, .66f, 32) + .10f * (.5f - worley(u, v, 120, 120, 1, 33).f1); }
}
// Loose grains of dust, clinging in small heaps: which lie down first. Soil has no wear of its own, so its map carries them.
static void grain_row(int y, void *c) {
	for (int x = 0; x < R; x++) {
		float u = (x + .5f) / R, v = (y + .5f) / R, wx = fbm(u, v, 90, 3, .6f, 181), wy = fbm(u, v, 90, 3, .6f, 182);
		Cell fine = worley(u, v, 350, 350, 1, 183), heap = worley(u + .003f * wx, v + .003f * wy, 128, 128, 1, 184);
		wear_map.d[y * R + x] = .50f * (f01(h32(fine.id)) - .5f) + .42f * (f01(h32(heap.id)) - .5f) + .34f * fbm(u, v, 14, 5, .6f, 185); }
}
static void cloud_row(int y, void *c) {
	for (int x = 0; x < R; x++) { float u = (x + .5f) / R, v = (y + .5f) / R;
		wear_map.d[y * R + x] = .65f * fbm(u, v, 7, 6, .60f, 41) + .30f * fbm(u, v, 30, 4, .62f, 42); }
}

// --- the skins; painted ones hold a multiplier for the part's own colour, metals their own colour ---
static Px paint(float u, float v, int x, int y) {
	float cloud = fbm(u, v, 5, 5, .55f, 51), peel = fbm(u, v, 165, 2, .5f, 52), wavy = fbm(u, v, 3, 3, .5f, 53), mott = fbm(u, v, 40, 4, .6f, 54);
	float s = at(scratch, x, y), f = at(scuffs, x, y) * sstep(-.05f, .30f, fbm(u, v, 6, 4, .6f, 55));
	Cell nib = worley(u, v, 120, 120, 1, 56); float dot = f01(h32(nib.id)) < .13f ? sstep(.13f, .05f, nib.f1) : 0;
	Px p; float t = .95f + .06f * cloud + .035f * mott + .10f * s + .05f * f - .40f * dot;
	p.c = grey(clampf(t, 0, 1)); p.h = .009f * peel + .34f * wavy - .020f * s - .010f * f + .03f * dot - .05f * at(scores, x, y);
	p.rough = clampf(.36f + .26f * n01(cloud) + .05f * mott + .22f * f + .20f * s, .2f, .95f); p.metal = at(scores, x, y); p.wear = at(wear_map, x, y); return p;
}
static Px rusted(float u, float v, int x, int y) {
	float w = at(wear_map, x, y), fine = fbm(u, v, 130, 3, .65f, 61), mid = fbm(u, v, 34, 4, .62f, 62), s = at(scratch, x, y);
	float r = sstep(.50f, .84f, w + .24f * mid + .10f * fine), t = clampf(.48f + .55f * mid + .42f * fine + .18f * (w - .5f), 0, 1);
	Cell pit = worley(u + .004f * mid, v + .004f * fine, 95, 95, 1, 63); float hole = f01(h32(pit.id)) < .4f ? sstep(.34f, .10f, pit.f1) * r : 0;
	V3 steel = mix3(rgb(.092f, .088f, .092f), rgb(.250f, .240f, .238f), clampf(.45f + .8f * mid + .5f * fine + .5f * s, 0, 1));
	Px p; p.c = mul3(mix3(steel, rust_tone(t), r), 1 - .55f * hole);
	p.h = .10f * r * (.6f + fine) + .05f * mid - .16f * hole - .015f * s * (1 - r); p.rough = lerpf(.50f + .12f * mid - .10f * s, .90f + .06f * fine, r); p.metal = .62f * (1 - r); p.wear = w; return p;
}
static Px steel(float u, float v, int x, int y) {
	float cloud = fbm(u, v, 5, 6, .60f, 71), mid = fbm(u, v, 28, 5, .62f, 72), fine = fbm(u, v, 150, 3, .7f, 73), s = at(scratch, x, y), f = at(scuffs, x, y), w = at(wear_map, x, y);
	float scale = sstep(.38f, .62f, n01(cloud + .35f * mid)), roll = fbm(u * 1.f, v, 64, 2, .5f, 74);
	V3 c = mix3(rgb(.330f, .322f, .308f), rgb(.186f, .188f, .190f), scale); c = mul3(c, 1 + .30f * mid + .16f * fine); c = mix3(c, rgb(.50f, .49f, .475f), clampf(.65f * s + .45f * f * (1 - .4f * scale), 0, .85f));
	float r = sstep(.90f, .985f, w); c = mix3(c, rust_tone(clampf(.55f + .5f * mid + .5f * fine, 0, 1)), r * .85f);
	Px p; p.c = c; p.h = .035f * scale * (1 + fine) + .02f * fine + .10f * fbm(u, v, 9, 3, .5f, 75) - .02f * s - .01f * f + .05f * r + .006f * roll;
	p.rough = clampf(lerpf(.40f, .60f, scale) + .10f * mid + .06f * fine - .08f * s + .35f * r, .25f, .95f); p.metal = lerpf(.78f, .42f, scale) * (1 - r); p.wear = w; return p;
}
static Px sheet(float u, float v, int x, int y) {
	float brush = 0, amp = 1, sum = 0; for (int o = 0; o < 4; o++, amp *= .7f) { int per = 96 << o; float k = perlin(u * 3 * (1 + o), v * per, per * 3, 81 + o); (void)k; brush += amp * k; sum += amp; } brush /= sum;
	float smudge = fbm(u, v, 5, 5, .58f, 86), mid = fbm(u, v, 22, 4, .6f, 87), s = at(scratch, x, y), f = at(scuffs, x, y); Cell sp = worley(u + .02f * mid, v + .02f * smudge, 34, 34, 1, 88); float spangle = f01(h32(sp.id)) - .5f;
	Px p; float g = .470f * (1 + .24f * brush + .10f * spangle + .10f * smudge + .06f * mid) + .10f * s + .04f * f; p.c = mul3(rgb(1.f, .985f, .962f), clampf(g, 0, .9f));
	p.h = .0035f * brush + .55f * fbm(u, v, 3, 3, .5f, 89) + .02f * mid - .02f * s; p.rough = clampf(.38f + .16f * brush + .15f * smudge + .05f * spangle + .10f * f, .16f, .8f); p.metal = .90f; p.wear = at(wear_map, x, y); return p;
}
static Px cast(float u, float v, int x, int y) {
	float w = at(wear_map, x, y), mid = fbm(u, v, 18, 5, .62f, 91), fine = fbm(u, v, 110, 3, .7f, 92), s = at(scratch, x, y); Cell g = worley(u, v, 150, 150, 1, 93); float grain = .5f - g.f1;
	Cell pit = worley(u + .016f * mid, v + .016f * fine, 46, 46, 1, 94); float hole = f01(h32(pit.id)) < .16f ? sstep(.34f, .06f, pit.f1 + .25f * fine) : 0, r = sstep(.84f, .97f, w + .05f * mid);
	V3 c = mul3(rgb(.236f, .232f, .224f), 1 + .45f * mid + .30f * fine + .25f * grain - .5f * hole); c = mix3(c, rgb(.36f, .35f, .335f), .6f * s); c = mix3(c, rust_tone(clampf(.5f + .5f * mid + .5f * fine, 0, 1)), r * .9f);
	Px p; p.c = c; p.h = .09f * grain + .06f * fine + .12f * mid - .25f * hole + .05f * r; p.rough = clampf(.56f + .14f * mid + .10f * fine - .10f * s + .30f * r, .3f, .97f); p.metal = .60f * (1 - r); p.wear = w; return p;
}
static Px brick(float u, float v, int x, int y) {
	float big = fbm(u, v, 5, 5, .55f, 101), mid = fbm(u, v, 24, 5, .65f, 102), fine = fbm(u, v, 130, 3, .7f, 103); Cell g = worley(u + .004f * mid, v, 88, 88, 1, 104), pit = worley(u + .030f * mid + .006f * fine, v + .024f * fine + .012f * mid, 34, 34, 1, 105), nick = worley(u + .008f * fine, v + .010f * mid, 105, 105, 1, 106);
	float id = f01(h32(g.id)), grain = id < .16f ? sstep(.36f, .12f, g.f1) : 0, light = id > .5f * .16f ? 0 : 1, deep = f01(h32(pit.id)), hole = deep < .30f ? sstep(.42f * (.35f + deep * 2.2f), .05f, pit.f1 + .30f * fine) : 0, small = f01(h32(nick.id)) < .22f ? sstep(.36f, .10f, nick.f1 + .2f * mid) : 0; hole = fmaxf(hole, sstep(.30f, .46f, fbm(u, v, 46, 4, .62f, 108)) * .8f);
	float crack = sstep(.965f, .995f, ridged(u, v, 5, 4, .5f, 107)) * sstep(0, .25f, big + .1f);
	float t = 1 + .26f * big + .30f * mid + .22f * fine; t = t * (1 - .62f * hole) * (1 - .40f * small) * (1 - .7f * crack); t += grain * (light ? .42f : -.36f);
	V3 c = rgb(t, t * (1 + .05f * mid), t * (1 + .10f * mid - .04f * big)); Px p; p.c = mul3(c, .72f);
	p.h = .55f * big + .34f * mid + .16f * fine + .22f * grain - 1.5f * hole - .5f * small - 1.1f * crack; p.rough = clampf(.90f + .08f * fine, 0, 1); p.metal = 0; p.wear = at(wear_map, x, y); return p;
}
static Px canvas(float u, float v, int x, int y) {
	const int T = 150; float X = u * T + .16f * perlin(u * 9, v * 9, 9, 111), Y = v * T + .16f * perlin(u * 9, v * 9, 9, 112); int ix = floorf(X), iy = floorf(Y); float fx = X - ix - .5f, fy = Y - iy - .5f; int over = (ix + iy) & 1;
	float ta = f01(h2(wrap(ix, T), 7, 113)) - .5f, tb = f01(h2(wrap(iy, T), 9, 114)) - .5f; ta += .8f * perlin(u * T, v * 12, 12 * T, 115); tb += .8f * perlin(u * 12, v * T, 12 * T, 116);
	float wa = .47f + .05f * ta, wb = .47f + .05f * tb, a = fabsf(fx) < wa ? sqrtf(fmaxf(0, 1 - fx * fx / (wa * wa))) : 0, b = fabsf(fy) < wb ? sqrtf(fmaxf(0, 1 - fy * fy / (wb * wb))) : 0;
	float ha = a * (over ? .72f + .28f * cosf(3.1416f * fy) : .60f - .28f * cosf(3.1416f * fy)), hb = b * (over ? .60f - .28f * cosf(3.1416f * fx) : .72f + .28f * cosf(3.1416f * fx)), h = fmaxf(ha, hb), own = ha > hb ? ta : tb;
	float strand = fbm(u, v, 420, 2, .6f, 117), cloud = fbm(u, v, 4, 5, .55f, 118); Px p; float t = .80f + .10f * own + .07f * strand + .08f * cloud - .42f * sstep(.62f, .20f, h);
	p.c = rgb(t, t * .990f, t * .970f); p.h = .22f * h + .02f * strand; p.rough = .93f; p.metal = 0; p.wear = at(wear_map, x, y); return p;
}
static Px chequer(float u, float v, int x, int y) {
	const int T = 12; float X = u * T, Y = v * T; int ix = floorf(X), iy = floorf(Y); float fx = X - ix - .5f, fy = Y - iy - .5f, k = .70710678f, a = (ix + iy) & 1 ? (fx + fy) * k : (fx - fy) * k, b = (ix + iy) & 1 ? (fx - fy) * k : (fx + fy) * k;
	float along = a / .46f, wide = .125f * (1 - along * along), rise = fabsf(along) < 1 ? sstep(0, .055f, wide - fabsf(b)) : 0;
	float mid = fbm(u, v, 24, 5, .62f, 121), fine = fbm(u, v, 140, 3, .7f, 122), cloud = fbm(u, v, 4, 5, .55f, 123), s = at(scratch, x, y), f = at(scuffs, x, y), w = at(wear_map, x, y);
	float worn = clampf(rise * (.72f + .18f * cloud + .18f * mid) + .4f * s + .3f * f, 0, 1), dirt = (1 - rise) * sstep(.45f, .85f, n01(cloud) + .3f * mid) * .22f;
	V3 c = mix3(rgb(.122f, .123f, .127f), rgb(.40f, .395f, .385f), worn); c = mul3(c, 1 + .25f * mid + .15f * fine); c = mix3(c, rgb(.095f, .078f, .064f), dirt * .25f);
	Px p; p.c = c; p.h = 1.25f * rise + .05f * mid + .04f * fine - .02f * s; p.rough = clampf(.58f - .22f * worn + .10f * mid + .30f * dirt, .24f, .97f); p.metal = .92f * (1 - .85f * dirt); p.wear = w; return p;
}
static Px rubber(float u, float v, int x, int y) {
	float mid = fbm(u, v, 14, 5, .6f, 131), fine = fbm(u, v, 170, 2, .6f, 132), s = at(scratch, x, y), f = at(scuffs, x, y); Cell g = worley(u, v, 170, 170, .9f, 133); float grain = sstep(0, .30f, g.f2 - g.f1);
	Px p; float t = .88f + .10f * mid + .05f * fine + .05f * grain + .55f * s + .30f * f; p.c = grey(clampf(t, 0, 1.4f) * .7f); p.h = .035f * grain + .012f * fine + .10f * mid - .02f * s; p.rough = clampf(.60f + .10f * mid - .06f * grain + .12f * f, .3f, 1); p.metal = 0; p.wear = at(wear_map, x, y); return p;
}
static Px braid(float u, float v, int x, int y) {
	const int T = 4; float A = (u + v) * T, B = (u - v) * T; int ia = floorf(A), ib = floorf(B); float fa = A - ia, fb = B - ib; int over = (ia + ib) & 1;
	float wa = fabsf(fa - .5f), wb = fabsf(fb - .5f), arch = sinf(3.1416f * fb), arch2 = sinf(3.1416f * fa);
	float ha = wa < .47f ? .55f + .45f * (over ? arch : -arch) : 0, hb = wb < .47f ? .55f + .45f * (over ? -arch2 : arch2) : 0; int top = ha > hb; float across = top ? fa : fb, wire = fabsf(sinf(3.1416f * 6 * across)), h = fmaxf(ha, hb);
	float t = .16f + .40f * wire * sstep(.25f, .75f, h) + .08f * fbm(u, v, 24, 3, .6f, 141); Px p; p.c = mul3(rgb(1, .98f, .95f), t); p.h = .55f * h + .16f * wire; p.rough = clampf(.62f - .28f * wire, .2f, 1); p.metal = .95f; p.wear = at(wear_map, x, y); return p;
}

// A weld laid along v, its middle at u = .5: lumps that overlap like fallen coins, bright where they stand proud, brown scale in
// the creases and along both toes.
static Px weld(float u, float v, int x, int y) {
	const int LUMPS = 12; float side = (u - .5f) * 2 + .16f * fbm(v, .3f, 9, 3, .6f, 151), across = fabsf(side);
	float pace = v * LUMPS + .42f * fbm(v, .7f, 6, 3, .6f, 152) - .55f * side * side + .10f * fbm(u, v, 20, 3, .6f, 153); int id = wrap((int)floorf(pace), LUMPS); float f = pace - floorf(pace), big = f01(h2(id, 3, 154));
	float lump = sstep(0, .16f, f) * (1 - .55f * f) * (.75f + .5f * big), body = sqrtf(clampf(1 - across * across, 0, 1)), fine = fbm(u, v, 60, 4, .65f, 155), scale = fbm(u, v, 9, 5, .62f, 156);
	float toe = sstep(.54f, .84f, across + .18f * fine + .10f * scale), crease = 1 - sstep(.02f, .26f, f), oxide = clampf(toe + .55f * crease * (1 - toe) + .62f * sstep(.12f, .50f, scale), 0, 1);
	Px p; V3 bright = mul3(rgb(.600f, .585f, .565f), .80f + .24f * lump + .10f * fine), brown = mul3(rgb(.150f, .082f, .050f), 1 + .8f * fine);
	p.c = mix3(bright, brown, oxide * .92f); p.h = .30f * body + .62f * lump * body + .10f * fine; p.rough = clampf(lerpf(.33f, .80f, oxide) + .12f * fine, .2f, 1); p.metal = .97f * (1 - .85f * oxide); p.wear = at(wear_map, x, y); return p;
}

// Cast concrete: pale paste with cloudy damp marks, the holes of trapped air, here and there a stone showing, faint board marks.
static Px concrete(float u, float v, int x, int y) {
	float big = fbm(u, v, 3, 5, .56f, 161), mid = fbm(u, v, 15, 5, .62f, 162), fine = fbm(u, v, 170, 3, .7f, 163), s = at(scratch, x, y), f = at(scuffs, x, y);
	Cell air = worley(u + .008f * mid, v + .008f * fine, 34, 34, 1, 164), pin = worley(u + .003f * fine, v + .003f * mid, 120, 120, 1, 165), agg = worley(u + .004f * mid, v, 78, 78, 1, 166);
	float size = f01(h32(air.id ^ 91)), hole = f01(h32(air.id)) < .17f ? sstep(.24f * (.25f + size), .06f, air.f1 + .04f * fine) : 0, dot = f01(h32(pin.id)) < .20f ? sstep(.34f, .08f, pin.f1) : 0;
	Cell gap = worley(u + .010f * mid, v + .010f * fine, 11, 11, 1, 168); float wide = .065f + .065f * f01(h32(gap.id ^ 23)), deep = f01(h32(gap.id)) < .11f ? sstep(wide, wide * .72f, gap.f1 + .016f * fine) : 0;
	float stone = f01(h32(agg.id)) < .10f ? sstep(.36f, .16f, agg.f1 + .10f * mid) : 0, kind = f01(h32(agg.id ^ 57)) - .5f, board = fbm(u * 1.f, v, 7, 2, .4f, 167);
	float t = .80f * (1 + .20f * big + .16f * mid + .16f * fine) + .05f * board; t = t * (1 - (.50f + .46f * size) * hole) * (1 - .38f * dot) * (1 - .95f * deep) + stone * kind * .20f + .10f * f + .08f * s;
	Px p; t = clampf(t, .03f, 1.1f); p.c = rgb(t, t * (.985f + .010f * mid), t * (.955f + .02f * big));
	p.h = .50f * big + .16f * mid + .10f * fine + .10f * stone - 2.2f * hole - 3.2f * deep - .55f * dot - .03f * s; p.rough = clampf(.86f + .07f * fine - .10f * f + .06f * hole, .4f, 1); p.metal = 0; p.wear = at(wear_map, x, y); return p;
}
// How high a crumb of soil stands under one spot, 0 in the cracks round it: a worn lump tilted its own way, and only the share `many` of the cells has one.
static float crumb(Cell c, float many, float crack, float rough) {
	uint32_t k = h32(c.id); if (f01(k) > many) return 0;
	float tilt = (f01(h32(k ^ 7)) - .5f) * c.dx + (f01(h32(k ^ 19)) - .5f) * c.dy, size = f01(h32(k ^ 31)), wide = .42f + .38f * size;
	return sstep(0, crack, c.f2 - c.f1 + .05f * rough) * sstep(wide, wide * .40f, c.f1 + .16f * rough) * clampf(.55f + .45f * size + 1.1f * tilt + .22f * rough, .15f, 1.2f);
}
// Turned garden soil: worn clods and crumbs of every size with dark hollows between them, the odd pale grain, a few straws of root.
static Px soil(float u, float v, int x, int y) {
	float big = fbm(u, v, 5, 5, .56f, 171), mid = fbm(u, v, 22, 5, .62f, 172), fine = fbm(u, v, 160, 3, .7f, 173), grit = fbm(u, v, 64, 4, .72f, 177);
	Cell a = worley(u + .020f * mid + .006f * grit, v + .020f * fbm(u, v, 24, 4, .62f, 178), 13, 13, 1, 174), b = worley(u + .009f * grit, v + .009f * fbm(u, v, 58, 4, .7f, 179), 31, 31, 1, 175), c = worley(u + .003f * fine, v + .003f * grit, 92, 92, 1, 176);
	float ca = crumb(a, .55f, .30f, grit), cb = crumb(b, .62f, .32f, grit), cc = sstep(.60f, .12f, c.f1 + .12f * fine) * (.30f + .70f * f01(h32(c.id)));
	float bed = .17f * cc + .13f * mid + .09f * grit + .07f * fine, on = ca > .02f ? .22f + .66f * ca + .40f * bed : 0, by = cb > .02f ? .12f + .36f * cb + .45f * bed : 0, h = fmaxf(bed, fmaxf(on, by));
	float own = on >= h ? f01(h32(a.id ^ 33)) : by >= h ? f01(h32(b.id ^ 33)) : f01(h32(c.id ^ 33));
	float dry = clampf(.10f + .62f * h + .30f * big + .34f * (own - .5f) + .26f * grit, 0, 1), root = at(scratch, x, y) * sstep(.25f, .6f, h);
	float pit = sstep(.20f, -.06f, h) * .85f, pale = f01(h32(c.id ^ 77)) < .007f ? sstep(.32f, .20f, c.f1) : 0;
	V3 k = mix3(rgb(.018f, .0112f, .0078f), rgb(.135f, .088f, .060f), dry); k = mul3(k, (1 + .30f * mid + .55f * fine) * (1 - pit)); k = mix3(k, rgb(.24f, .17f, .10f), .5f * root); k = mix3(k, rgb(.30f, .24f, .18f), pale);
	Px p; p.c = k; p.h = 11.f * h + 1.2f * pale; p.rough = clampf(.95f - .10f * sstep(.25f, .02f, h) + .05f * fine, .5f, 1); p.metal = 0; p.wear = at(wear_map, x, y); return p;
}

static Skin skin; static uint8_t *pa, *pn; static float mm;
static void fill_row(int y, void *c) { for (int x = 0; x < R; x++) { Px p = skin((x + .5f) / R, (y + .5f) / R, x, y); px[y * R + x] = p; height.d[y * R + x] = p.h; } }
static void out_row(int y, void *c) {
	for (int x = 0; x < R; x++) { Px p = px[y * R + x]; float dx = (at(height, x + 1, y) - at(height, x - 1, y)) / (2 * mm), dy = (at(height, x, y + 1) - at(height, x, y - 1)) / (2 * mm), il = 1 / sqrtf(1 + dx * dx + dy * dy);
		uint8_t *a = pa + (y * R + x) * 4, *n = pn + (y * R + x) * 4; a[0] = srgb(p.c.x) * 255 + .5f; a[1] = srgb(p.c.y) * 255 + .5f; a[2] = srgb(p.c.z) * 255 + .5f; a[3] = clampf(p.wear, 0, 1) * 255 + .5f;
		n[0] = clampf(-dx * il * .5f + .5f, 0, 1) * 255 + .5f; n[1] = clampf(-dy * il * .5f + .5f, 0, 1) * 255 + .5f; n[2] = clampf(p.rough, 0, 1) * 255 + .5f; n[3] = clampf(p.metal, 0, 1) * 255 + .5f; }
}
typedef struct { const char *name; Skin fn; RowFn wear; float tile; int lines, bundles; uint32_t seed; } Kind;
int main(int argc, char **argv) {
	// Metres one repeat covers; MachineSkins.TILE and spatial_env_machine.gdshader carry the same numbers.
	Kind kinds[] = {{"paint", paint, flake_row, .8f, 260, 26, 501}, {"rusted", rusted, rust_row, .8f, 200, 10, 502}, {"steel", steel, rust_row, .8f, 700, 40, 503}, {"sheet", sheet, cloud_row, .8f, 220, 18, 504}, {"cast", cast, rust_row, .4f, 120, 6, 505},
		{"brick", brick, cloud_row, .5f, 0, 0, 506}, {"canvas", canvas, cloud_row, .24f, 0, 0, 507}, {"chequer", chequer, rust_row, .36f, 380, 40, 508}, {"rubber", rubber, cloud_row, .3f, 60, 8, 509}, {"braid", braid, cloud_row, .04f, 0, 0, 510}, {"weld", weld, rust_row, .08f, 0, 0, 511}, {"concrete", concrete, flake_row, 1.f, 70, 14, 512}, {"soil", soil, grain_row, .4f, 60, 0, 513}};
	scratch = map_new(R); scuffs = map_new(R); scores = map_new(R); gouges(scores, 601); wear_map = map_new(R); height = map_new(R); px = malloc(sizeof(Px) * R * R); pa = malloc(R * R * 4); pn = malloc(R * R * 4); char path[256];
	for (size_t k = 0; k < sizeof kinds / sizeof *kinds; k++) { Kind q = kinds[k]; if (argc > 1 && !strstr(argv[1], q.name)) continue;
		scratches(scratch, q.seed, q.lines, 0); scratches(scuffs, q.seed + 50, 0, q.bundles); rows(R, q.wear, 0); even(wear_map); skin = q.fn; mm = q.tile * 1000 / R; rows(R, fill_row, 0); rows(R, out_row, 0);
		snprintf(path, sizeof path, "out/%s_a.png", q.name); png(path, R, 4, pa); snprintf(path, sizeof path, "out/%s_n.png", q.name); png(path, R, 4, pn); double s[3] = {0, 0, 0}, m = 0, ro = 0; for (int i = 0; i < R * R; i++) { s[0] += px[i].c.x; s[1] += px[i].c.y; s[2] += px[i].c.z; m += px[i].metal; ro += px[i].rough; }
		printf("%-8s mean colour %.3f %.3f %.3f  rough %.2f  metal %.2f\n", q.name, s[0] / R / R, s[1] / R / R, s[2] / R / R, ro / R / R, m / R / R); }
	return 0;
}
