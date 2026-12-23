// Shared helpers for the texture baker: tileable noise, wrap-around images, PNG writing, normals and occlusion.
#include <math.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>
#define THREADS 6
typedef struct { float x, y, z; } V3;
static inline float clampf(float v, float a, float b) { return v < a ? a : v > b ? b : v; }
static inline float lerpf(float a, float b, float t) { return a + (b - a) * t; }
static inline float sstep(float a, float b, float x) { float t = clampf((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
static inline uint32_t h32(uint32_t x) { x ^= x >> 16; x *= 0x7feb352dU; x ^= x >> 15; x *= 0x846ca68bU; x ^= x >> 16; return x; }
static inline uint32_t h2(int x, int y, uint32_t s) { return h32((uint32_t)x * 0x9E3779B1U ^ h32((uint32_t)y * 0x85EBCA77U ^ h32(s + 0x1234567U))); }
static inline float f01(uint32_t h) { return (h >> 8) * (1.0f / 16777216.0f); }
typedef struct { uint32_t s; } Rng;
static inline float rnd(Rng *r) { r->s = r->s * 1664525U + 1013904223U; return f01(h32(r->s)); }
static inline float rr(Rng *r, float a, float b) { return a + (b - a) * rnd(r); }
static inline int wrap(int a, int n) { a %= n; return a < 0 ? a + n : a; }
// Gradient noise with an integer period, about -1..1.
static float perlin(float x, float y, int per, uint32_t s) {
	int ix = (int)floorf(x), iy = (int)floorf(y);
	float fx = x - ix, fy = y - iy, v[4];
	for (int k = 0; k < 4; k++) {
		int ox = k & 1, oy = k >> 1;
		float a = f01(h2(wrap(ix + ox, per), wrap(iy + oy, per), s)) * 6.2831853f;
		v[k] = cosf(a) * (fx - ox) + sinf(a) * (fy - oy);
	}
	float u = fx * fx * fx * (fx * (fx * 6 - 15) + 10), w = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
	return 1.5f * lerpf(lerpf(v[0], v[1], u), lerpf(v[2], v[3], u), w);
}
// u, v in 0..1 over the tile.
static float fbm(float u, float v, int per, int oct, float gain, uint32_t s) {
	float a = 1, sum = 0, n = 0;
	for (int o = 0; o < oct; o++, per *= 2, a *= gain) { sum += a * perlin(u * per, v * per, per, s + o * 101); n += a; }
	return sum / n;
}
static float ridged(float u, float v, int per, int oct, float gain, uint32_t s) {
	float a = 1, sum = 0, n = 0;
	for (int o = 0; o < oct; o++, per *= 2, a *= gain) { sum += a * (1 - fabsf(perlin(u * per, v * per, per, s + o * 77))); n += a; }
	return sum / n;
}
// Tileable cell noise: nearest and second distance, the nearest cell's id and the offset to its point.
typedef struct { float f1, f2; uint32_t id; float dx, dy; } Cell;
static Cell worley(float u, float v, int px, int py, float jitter, uint32_t s) {
	float x = u * px, y = v * py; int ix = (int)floorf(x), iy = (int)floorf(y);
	Cell c = {9, 9, 0, 0, 0};
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		uint32_t h = h2(wrap(ix + i, px), wrap(iy + j, py), s);
		float cx = ix + i + 0.5f + (f01(h) - 0.5f) * jitter, cy = iy + j + 0.5f + (f01(h32(h)) - 0.5f) * jitter;
		float dx = x - cx, dy = y - cy, d = sqrtf(dx * dx + dy * dy);
		if (d < c.f1) { c.f2 = c.f1; c.f1 = d; c.id = h; c.dx = dx; c.dy = dy; } else if (d < c.f2) c.f2 = d;
	}
	return c;
}
typedef struct { int n; float *d; } Map;   // n x n floats
static Map map_new(int n) { Map m = {n, calloc((size_t)n * n, 4)}; return m; }
static inline float at(Map m, int x, int y) { return m.d[(size_t)wrap(y, m.n) * m.n + wrap(x, m.n)]; }
// Runs fn(row) over every row on several threads.
typedef void (*RowFn)(int y, void *ctx);
typedef struct { RowFn fn; void *ctx; int n; int *next; pthread_mutex_t *mu; } Job;
static void *job_run(void *p) { Job *j = p; for (;;) { pthread_mutex_lock(j->mu); int y = (*j->next)++; pthread_mutex_unlock(j->mu); if (y >= j->n) return NULL; j->fn(y, j->ctx); } }
static void rows(int n, RowFn fn, void *ctx) {
	pthread_t t[THREADS]; pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER; int next = 0; Job j = {fn, ctx, n, &next, &mu};
	for (int i = 0; i < THREADS; i++) pthread_create(&t[i], NULL, job_run, &j);
	for (int i = 0; i < THREADS; i++) pthread_join(t[i], NULL);
}
static void blur1(Map m, int r) { // one wrapped box blur each way
	Map t = map_new(m.n); int n = m.n;
	for (int y = 0; y < n; y++) { float s = 0; for (int k = -r; k <= r; k++) s += at(m, k, y); for (int x = 0; x < n; x++) { t.d[y * n + x] = s / (2 * r + 1); s += at(m, x + r + 1, y) - at(m, x - r, y); } }
	for (int x = 0; x < n; x++) { float s = 0; for (int k = -r; k <= r; k++) s += at(t, x, k); for (int y = 0; y < n; y++) { m.d[y * n + x] = s / (2 * r + 1); s += at(t, x, y + r + 1) - at(t, x, y - r); } }
	free(t.d);
}
static float srgb(float c) { c = clampf(c, 0, 1); return c <= 0.0031308f ? c * 12.92f : 1.055f * powf(c, 1 / 2.4f) - 0.055f; }
static float lin(float c) { return c <= 0.04045f ? c / 12.92f : powf((c + 0.055f) / 1.055f, 2.4f); }
static V3 hex(uint32_t c) { V3 v = {lin(((c >> 16) & 255) / 255.f), lin(((c >> 8) & 255) / 255.f), lin((c & 255) / 255.f)}; return v; }
static V3 mix3(V3 a, V3 b, float t) { V3 v = {lerpf(a.x, b.x, t), lerpf(a.y, b.y, t), lerpf(a.z, b.z, t)}; return v; }
static V3 mul3(V3 a, float k) { V3 v = {a.x * k, a.y * k, a.z * k}; return v; }
static void png(const char *path, int n, int ch, const uint8_t *px) {
	FILE *f = fopen(path, "wb"); static const uint8_t sig[8] = {137, 80, 78, 71, 13, 10, 26, 10}; fwrite(sig, 1, 8, f);
	size_t raw = (size_t)n * (n * ch + 1); uint8_t *r = malloc(raw);
	for (int y = 0; y < n; y++) { uint8_t *o = r + (size_t)y * (n * ch + 1); o[0] = 1; const uint8_t *in = px + (size_t)y * n * ch; for (int i = 0; i < n * ch; i++) o[1 + i] = in[i] - (i >= ch ? in[i - ch] : 0); }
	uLongf zn = compressBound(raw); uint8_t *z = malloc(zn); compress2(z, &zn, r, raw, 6);
	uint8_t ih[13] = {n >> 24, n >> 16, n >> 8, n, n >> 24, n >> 16, n >> 8, n, 8, ch == 4 ? 6 : 2, 0, 0, 0};
	const char *ty[3] = {"IHDR", "IDAT", "IEND"}; const uint8_t *da[3] = {ih, z, ih}; size_t ln[3] = {13, zn, 0};
	for (int k = 0; k < 3; k++) { uint32_t l = ln[k]; uint8_t b[4] = {l >> 24, l >> 16, l >> 8, l}; fwrite(b, 1, 4, f); fwrite(ty[k], 1, 4, f); fwrite(da[k], 1, l, f); uLong c = crc32(0, (const uint8_t *)ty[k], 4); if (l) c = crc32(c, da[k], l); uint8_t e[4] = {c >> 24, c >> 16, c >> 8, c}; fwrite(e, 1, 4, f); }
	fclose(f); free(r); free(z);
}
