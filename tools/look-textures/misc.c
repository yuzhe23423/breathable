// Bakes the mask noise, the wear sheet for built things and the hull-panel set.
#include "bake.h"
#define R 1024
static uint8_t *px4, *pa, *pn, *pv;
static void noise_row(int y, void *c) {
	int n = *(int *)c;
	for (int x = 0; x < n; x++) { float u = (x + .5f) / n, v = (y + .5f) / n; float f[4] = {fbm(u, v, 4, 6, .55f, 1), fbm(u, v, 5, 6, .55f, 2), fbm(u, v, 7, 5, .6f, 3), ridged(u, v, 6, 5, .55f, 4) * 2 - 1.2f}; for (int k = 0; k < 4; k++) px4[(y * n + x) * 4 + k] = clampf(.5f + f[k] * .72f, 0, 1) * 255; }
}
static Map scr, chip;
static void line(Map m, Rng *r, float len, float w, float a) {
	float x = rnd(r) * R, y = rnd(r) * R, dir = rnd(r) * 6.2831853f, bend = rr(r, -.004f, .004f); int n = len;
	for (int i = 0; i < n; i++) { float fade = sinf(3.14159f * (i + .5f) / n) * a; int ix = floorf(x), iy = floorf(y); for (int b = -2; b <= 2; b++) for (int q = -2; q <= 2; q++) { float d = hypotf(ix + q + .5f - x, iy + b + .5f - y), k = fade * clampf(w - d + .5f, 0, 1); float *t = &m.d[wrap(iy + b, R) * R + wrap(ix + q, R)]; if (k > *t) *t = k; } x += cosf(dir); y += sinf(dir); dir += bend; }
}
static void wear_row(int y, void *c) {
	for (int x = 0; x < R; x++) {
		float u = (x + .5f) / R, v = (y + .5f) / R; float a = fbm(u, v, 6, 6, .62f, 11), b = fbm(u, v, 22, 5, .65f, 12), g = fbm(u, v, 5, 6, .6f, 13), s = fbm(u, v, 150, 3, .7f, 14);
		Cell k = worley(u + .01f * b, v + .01f * b, 60, 60, 1, 15); float ch = sstep(.42f, .30f, k.f1 + .35f * (0.5f - f01(h32(k.id))) + .25f * b) * sstep(.12f, .42f, a);
		float speck = f01(h2(x, y, 16)) > .985f ? .35f : 0; size_t q = (y * R + x) * 4;
		px4[q] = clampf(fmaxf(scr.d[y * R + x], ch), 0, 1) * 255;                            // chips and scratches
		px4[q + 1] = clampf(.5f + .55f * g + .22f * b + .12f * s + speck * .3f, 0, 1) * 255;    // dust and dirt clouds
		px4[q + 2] = clampf(.5f + .5f * fbm(u, v, 9, 5, .6f, 17) + .18f * s, 0, 1) * 255;       // smudged roughness
		px4[q + 3] = clampf(.5f + .30f * b + .34f * s, 0, 1) * 255;                             // fine bumps
	}
}
typedef struct { float x, y, w, h; int kind; uint32_t id; } Rect; static Rect rc[200]; static int nrc;
static void split(Rng *r, float x, float y, float w, float h, int depth) {
	float big = fmaxf(w, h); if (big > 1.21f || (depth < 5 && big > .62f && rnd(r) < .62f)) { float f = rnd(r) < .5f ? .5f : (rnd(r) < .5f ? .3333f : .6667f); if (w > h * 1.05f || (w > h * .95f && rnd(r) < .5f)) { split(r, x, y, w * f, h, depth + 1); split(r, x + w * f, y, w * (1 - f), h, depth + 1); } else { split(r, x, y, w, h * f, depth + 1); split(r, x, y + h * f, w, h * (1 - f), depth + 1); } return; }
	float k = rnd(r); int kind = w > .28f && h > .28f && k < .16f ? 1 : w > .34f && h > .34f && k < .36f ? 2 : k < .46f ? 3 : 0; rc[nrc++] = (Rect){x, y, w, h, kind, h32(r->s)};
}
static Map ph, pt; static float SIZE = 2.4f;
static float rbox(float x, float y, float hw, float hh, float r) { float qx = fabsf(x) - hw + r, qy = fabsf(y) - hh + r; return hypotf(fmaxf(qx, 0), fmaxf(qy, 0)) + fminf(fmaxf(qx, qy), 0) - r; }
static void panel_row(int y, void *c) {
	for (int x = 0; x < R; x++) {
		float X = (x + .5f) / R * SIZE, Y = (y + .5f) / R * SIZE; Rect *p = 0; for (int i = 0; i < nrc; i++) if (X >= rc[i].x && X < rc[i].x + rc[i].w && Y >= rc[i].y && Y < rc[i].y + rc[i].h) { p = &rc[i]; break; }
		float cx = X - p->x - p->w / 2, cy = Y - p->y - p->h / 2, d = -rbox(cx, cy, p->w / 2, p->h / 2, .012f); float h = 0, tone = .955f + .045f * f01(p->id); float u = X / SIZE, v = Y / SIZE;
		float groove = 1 - sstep(.0025f, .0065f, d); h -= .0045f * groove; tone *= 1 - .55f * groove; h += .0016f * sstep(0, .05f, d) + .0012f * fbm(u, v, 5, 3, .5f, 30);
		float sx = p->w / roundf(fmaxf(p->w / .13f, 2)), sy = p->h / roundf(fmaxf(p->h / .13f, 2)), bx = X - p->x, by = Y - p->y, in = .022f, best = 9;
		float gx = (floorf(bx / sx) + .5f) * sx, gy = (floorf(by / sy) + .5f) * sy; best = fminf(best, hypotf(bx - gx, by - in)); best = fminf(best, hypotf(bx - gx, by - p->h + in)); best = fminf(best, hypotf(bx - in, by - gy)); best = fminf(best, hypotf(bx - p->w + in, by - gy));
		float bolt = 1 - sstep(.0042f, .0062f, best), ring = (1 - sstep(.006f, .0085f, best)) * (1 - bolt); h += .0016f * bolt - .001f * ring; tone *= 1 - .22f * bolt - .30f * ring;
		if (p->kind == 1) { float e = rbox(cx, cy, p->w / 2 - .055f, p->h / 2 - .055f, .01f); if (e < 0) { float t = (Y - p->y) / .028f; t -= floorf(t); h += -.012f + .012f * sstep(0, .75f, t) * (1 - sstep(.8f, .9f, t)); tone *= .55f + .45f * sstep(.05f, .55f, t); } h += .002f * (1 - sstep(0, .008f, fabsf(e))); }
		if (p->kind == 2) { float e = rbox(cx, cy, p->w / 2 - .06f, p->h / 2 - .06f, .045f); float g = 1 - sstep(.002f, .006f, fabsf(e)); h -= .004f * g; tone *= 1 - .45f * g; if (e < 0) h += .003f; float l = rbox(cx - p->w / 2 + .11f, cy, .012f, .045f, .010f); h += .006f * (1 - sstep(-.003f, .003f, l)); tone *= 1 - .35f * (1 - sstep(-.002f, .002f, l)); }
		if (p->kind == 3) { float t = sinf((p->w > p->h ? Y : X) * 6.2831853f / .06f), e = d > .045f ? 1 : 0; h += .0032f * t * e; tone *= 1 - .06f * (1 - t) * e; }
		ph.d[y * R + x] = h; pt.d[y * R + x] = clampf(tone + .012f * fbm(u, v, 40, 3, .6f, 31), 0, 1);
	}
}
static void panel_out(int y, void *c) {
	float p = SIZE / R; for (int x = 0; x < R; x++) { float h = at(ph, x, y), dx = (at(ph, x + 1, y) - at(ph, x - 1, y)) / (2 * p) * .8f, dy = (at(ph, x, y + 1) - at(ph, x, y - 1)) / (2 * p) * .8f, il = 1 / sqrtf(1 + dx * dx + dy * dy); float occ = 0; static const int st[6] = {1, 2, 4, 7, 11, 17};
		for (int k = 0; k < 10; k++) { float a = k * .62831853f, b = 0; for (int m = 0; m < 6; m++) { int i = roundf(cosf(a) * st[m]), j = roundf(sinf(a) * st[m]); float t = (at(ph, x + i, y + j) - h) / (hypotf(i, j) * p); if (t > b) b = t; } occ += b / sqrtf(1 + b * b); }
		float ao = clampf(1 - occ / 10 * 1.2f, 0, 1), t = at(pt, x, y); uint8_t *n = pn + (y * R + x) * 4, *v = pv + (y * R + x) * 3; n[0] = (-dx * il * .5f + .5f) * 255 + .5f; n[1] = (-dy * il * .5f + .5f) * 255 + .5f; n[2] = t * 255; n[3] = ao * 255;
		float lit = fmaxf(0, (dx * .55f + dy * .45f + .7f) * il) * 1.15f + .3f * ao; for (int k = 0; k < 3; k++) v[k] = srgb(t * lit * .62f) * 255; }
}
int main() {
	int n = 512; px4 = malloc(R * R * 4); rows(n, noise_row, &n); png("out/noise.png", n, 4, px4);
	scr = map_new(R); Rng r = {77}; for (int i = 0; i < 420; i++) line(scr, &r, rr(&r, 14, 150), rr(&r, .2f, .9f), rr(&r, .15f, .8f)); for (int i = 0; i < 26; i++) line(scr, &r, rr(&r, 90, 420), rr(&r, .6f, 1.4f), rr(&r, .5f, 1));
	rows(R, wear_row, 0); png("out/wear.png", R, 4, px4);
	Rng q = {2027}; split(&q, 0, 0, SIZE, SIZE, 0); ph = map_new(R); pt = map_new(R); pn = malloc(R * R * 4); pv = malloc(R * R * 3); rows(R, panel_row, 0); rows(R, panel_out, 0); png("out/panel.png", R, 4, pn); png("out/panel_view.png", R, 3, pv); printf("%d panels\n", nrc); return 0;
}
