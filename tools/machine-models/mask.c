// Bakes a machine's mask, the picture laid over its whole skin that says how each spot has aged: how open it is to the sky in
// red (a closed room lets little of it in), how near a worn edge in green, how sooty in blue, and how rust-streaked (on bare sheet: how heat-tinted) in alpha.
//   mask <in.bin> <out.png> [rays a spot, 144] [1: what lies below the ground is as dark as what lies on it]     (machine_kit.gd writes the .bin; all of it little-endian 32-bit)
#include "../look-textures/bake.h"
typedef struct { V3 p, n; float u, v; } Vert;
typedef struct { int32_t a, b, c, patch; } Tri;
typedef struct { int32_t small; float x, y, w, h; } Patch;
typedef struct { V3 a, b, n; float reach, power; } Edge;
typedef struct { int32_t kind; V3 a, b; float reach, wide, power; } Source;
enum { SOOT, DRIP, HEAT, STAIN, DRIFT };
typedef struct { V3 lo; int32_t first; V3 hi; int32_t count; } Node;    // count 0: its children are `first` and the next
typedef struct { V3 p, n; int patch; float near; } Texel;
static const float AWAY = .55f, GROUND = .55f, LIFT = .0012f, ROOM = 7.f, INDOORS = .30f;    // INDOORS: what is left of the sky's light in a closed room of up to ROOM metres
static int sunk, rays = 144, side, nv, nt, np, ne, ns, nn, solid;    // solid: triangles that hide the sky; the others stand in for fine rows seen from afar
static Vert *vs; static Tri *ts; static Patch *ps; static Edge *es; static Source *ss; static Node *nodes; static int *order; static V3 *mid; static Texel *tx; static float *val; static uint8_t *got;

static inline V3 sub(V3 a, V3 b) { V3 v = {a.x - b.x, a.y - b.y, a.z - b.z}; return v; }
static inline V3 add(V3 a, V3 b) { V3 v = {a.x + b.x, a.y + b.y, a.z + b.z}; return v; }
static inline float dot3(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline V3 cross3(V3 a, V3 b) { V3 v = {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; return v; }
static inline float len3(V3 a) { return sqrtf(dot3(a, a)); }
static inline V3 unit(V3 a) { float l = len3(a); return l > 1e-12f ? mul3(a, 1 / l) : (V3){0, 1, 0}; }
static inline float axis(V3 a, int k) { return k == 0 ? a.x : k == 1 ? a.y : a.z; }

// The machine as a tree of boxes, split where rays are likeliest to be spared; children lie side by side.
#define BINS 14
typedef struct { V3 a, e1, e2, n; } Face;
static Face *faces;
static V3 low3(V3 a, V3 b) { return (V3){fminf(a.x, b.x), fminf(a.y, b.y), fminf(a.z, b.z)}; }
static V3 high3(V3 a, V3 b) { return (V3){fmaxf(a.x, b.x), fmaxf(a.y, b.y), fmaxf(a.z, b.z)}; }
static float skin_of(V3 lo, V3 hi) { V3 s = sub(hi, lo); return s.x < 0 ? 0 : s.x * s.y + s.y * s.z + s.z * s.x; }
static void bound(Node *n) {
	n->lo = (V3){1e9f, 1e9f, 1e9f}; n->hi = (V3){-1e9f, -1e9f, -1e9f};
	for (int i = n->first; i < n->first + n->count; i++) { Tri t = ts[order[i]]; int id[3] = {t.a, t.b, t.c}; for (int k = 0; k < 3; k++) { n->lo = low3(n->lo, vs[id[k]].p); n->hi = high3(n->hi, vs[id[k]].p); } }
}
static void split(int me) {
	Node n = nodes[me]; if (n.count <= 2) return; V3 lo = {1e9f, 1e9f, 1e9f}, hi = {-1e9f, -1e9f, -1e9f};
	for (int i = n.first; i < n.first + n.count; i++) { lo = low3(lo, mid[order[i]]); hi = high3(hi, mid[order[i]]); }
	float best = n.count * skin_of(n.lo, n.hi), cut = 0; int way = -1;
	for (int k = 0; k < 3; k++) {
		float from = axis(lo, k), size = axis(hi, k) - from; if (size < 1e-7f) continue; V3 bl[BINS], bh[BINS]; int num[BINS] = {0}; for (int b = 0; b < BINS; b++) { bl[b] = (V3){1e9f, 1e9f, 1e9f}; bh[b] = (V3){-1e9f, -1e9f, -1e9f}; }
		for (int i = n.first; i < n.first + n.count; i++) { int b = (axis(mid[order[i]], k) - from) / size * BINS; if (b >= BINS) b = BINS - 1; num[b]++; Tri t = ts[order[i]]; int id[3] = {t.a, t.b, t.c}; for (int c = 0; c < 3; c++) { bl[b] = low3(bl[b], vs[id[c]].p); bh[b] = high3(bh[b], vs[id[c]].p); } }
		for (int s = 1; s < BINS; s++) { V3 al = {1e9f, 1e9f, 1e9f}, ah = {-1e9f, -1e9f, -1e9f}, cl = al, ch = ah; int an = 0, cn = 0; for (int b = 0; b < BINS; b++) { if (b < s) { al = low3(al, bl[b]); ah = high3(ah, bh[b]); an += num[b]; } else { cl = low3(cl, bl[b]); ch = high3(ch, bh[b]); cn += num[b]; } }
			if (!an || !cn) continue; float cost = an * skin_of(al, ah) + cn * skin_of(cl, ch) + skin_of(n.lo, n.hi); if (cost < best) { best = cost; way = k; cut = from + size * s / BINS; } } }
	if (way < 0) return; int i = n.first, j = n.first + n.count - 1; while (i <= j) { if (axis(mid[order[i]], way) < cut) i++; else { int t = order[i]; order[i] = order[j]; order[j] = t; j--; } }
	int left = i - n.first; if (!left || left == n.count) return; int kid = nn; nn += 2; nodes[kid].first = n.first; nodes[kid].count = left; nodes[kid + 1].first = i; nodes[kid + 1].count = n.count - left; bound(&nodes[kid]); bound(&nodes[kid + 1]); nodes[me].first = kid; nodes[me].count = 0; split(kid); split(kid + 1);
}
static void plant(void) {
	nodes[0].first = 0; nodes[0].count = solid; nn = 1; bound(&nodes[0]); split(0); faces = malloc(sizeof(Face) * (nt + 1));
	for (int i = 0; i < solid; i++) { Tri t = ts[order[i]]; V3 a = vs[t.a].p; faces[i] = (Face){a, sub(vs[t.b].p, a), sub(vs[t.c].p, a), vs[t.a].n}; }
}
static inline float enter(const Node *n, V3 o, V3 inv, float far) {
	float a = (n->lo.x - o.x) * inv.x, b = (n->hi.x - o.x) * inv.x, t0 = fminf(a, b), t1 = fmaxf(a, b);
	a = (n->lo.y - o.y) * inv.y; b = (n->hi.y - o.y) * inv.y; t0 = fmaxf(t0, fminf(a, b)); t1 = fminf(t1, fmaxf(a, b));
	a = (n->lo.z - o.z) * inv.z; b = (n->hi.z - o.z) * inv.z; t0 = fmaxf(t0, fminf(a, b)); t1 = fminf(t1, fmaxf(a, b)); return t1 >= fmaxf(t0, 0) && t0 < far ? fmaxf(t0, 0) : 1e9f;
}
// Distance to the first thing along `d` from `o`, or `far`; `back` is set when it is seen from behind.
static float shoot(V3 o, V3 d, float far, int *back) {
	int st[96], sp = 0; float when[96]; V3 inv = {1 / (fabsf(d.x) < 1e-9f ? 1e-9f : d.x), 1 / (fabsf(d.y) < 1e-9f ? 1e-9f : d.y), 1 / (fabsf(d.z) < 1e-9f ? 1e-9f : d.z)}; float best = far; if (back) *back = 0;
	when[0] = enter(&nodes[0], o, inv, best); st[sp++] = 0;
	while (sp) { sp--; if (when[sp] >= best) continue; const Node *n = &nodes[st[sp]];
		if (!n->count) { int l = n->first; float a = enter(&nodes[l], o, inv, best), b = enter(&nodes[l + 1], o, inv, best); int near_right = b < a; float far_t = near_right ? a : b, near_t = near_right ? b : a; if (far_t < best) { st[sp] = near_right ? l : l + 1; when[sp++] = far_t; } if (near_t < best) { st[sp] = near_right ? l + 1 : l; when[sp++] = near_t; } continue; }
		for (int i = n->first; i < n->first + n->count; i++) { const Face *t = &faces[i]; V3 q = cross3(d, t->e2); float det = dot3(t->e1, q); if (fabsf(det) < 1e-14f) continue; float f = 1 / det; V3 s = sub(o, t->a); float u = f * dot3(s, q); if (u < 0 || u > 1) continue; V3 r = cross3(s, t->e1); float v = f * dot3(d, r); if (v < 0 || u + v > 1) continue; float k = f * dot3(t->e2, r);
			if (k > 1e-5f && k < best) { best = k; if (back) *back = dot3(t->n, d) > 0; } } }
	return best;
}
static V3 near_on(V3 a, V3 b, V3 p) { V3 ab = sub(b, a); float l = dot3(ab, ab), t = l > 1e-12f ? clampf(dot3(sub(p, a), ab) / l, 0, 1) : 0; return add(a, mul3(ab, t)); }

// Worn edges by cells of space, so a spot asks only those that can reach it.
#define CELLS 40
static V3 glo; static float gstep; static int *gstart, *glist;
static inline int cell_of(float v, float lo) { int c = (int)((v - lo) / gstep); return c < 0 ? 0 : c >= CELLS ? CELLS - 1 : c; }
static void grid(void) {
	V3 hi = nodes[0].hi; glo = nodes[0].lo; gstep = fmaxf(fmaxf(hi.x - glo.x, hi.y - glo.y), hi.z - glo.z) / CELLS + 1e-6f; int n = CELLS * CELLS * CELLS; gstart = calloc(n + 1, 4); glist = 0;
	for (int pass = 0; pass < 2; pass++) { int *fill = 0; if (pass) { for (int i = 0; i < n; i++) gstart[i + 1] += gstart[i]; glist = malloc((gstart[n] + 1) * 4); fill = calloc(n, 4); }
		for (int i = 0; i < ne; i++) { Edge e = es[i]; float r = e.reach; int x0 = cell_of(fminf(e.a.x, e.b.x) - r, glo.x), x1 = cell_of(fmaxf(e.a.x, e.b.x) + r, glo.x), y0 = cell_of(fminf(e.a.y, e.b.y) - r, glo.y), y1 = cell_of(fmaxf(e.a.y, e.b.y) + r, glo.y), z0 = cell_of(fminf(e.a.z, e.b.z) - r, glo.z), z1 = cell_of(fmaxf(e.a.z, e.b.z) + r, glo.z);
			for (int z = z0; z <= z1; z++) for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) { int c = (z * CELLS + y) * CELLS + x; if (pass) glist[gstart[c] + fill[c]++] = i; else gstart[c + 1]++; } }
		free(fill); }
}
static float edge_at(V3 p, V3 n) {
	int c = (cell_of(p.z, glo.z) * CELLS + cell_of(p.y, glo.y)) * CELLS + cell_of(p.x, glo.x); float best = 0;
	for (int i = gstart[c]; i < gstart[c + 1]; i++) { Edge *e = &es[glist[i]]; if (dot3(n, e->n) < .05f) continue; float d = len3(sub(p, near_on(e->a, e->b, p))), k = e->power * (1 - d / e->reach); if (k > best) best = k; }
	return best;
}
static void judge(V3 p, V3 n, int count, uint32_t seed, float *out) {
	V3 o = add(p, mul3(n, LIFT)), t = unit(fabsf(n.y) < .9f ? cross3(n, (V3){0, 1, 0}) : cross3(n, (V3){1, 0, 0})), b = cross3(n, t); float shut = 0, spin = f01(h32(seed)); int behind = 0, met = 0;
	for (int i = 0; i < count; i++) { float r2 = (i + .5f) / count, a = 6.2831853f * (i * .61803399f + spin), r = sqrtf(r2), z = sqrtf(1 - r2); V3 d = add(add(mul3(t, r * cosf(a)), mul3(b, r * sinf(a))), mul3(n, z)); int back; float k = shoot(o, d, ROOM, &back);
		if (back && k < AWAY) behind++; if (k < ROOM) met++; float hide = k < AWAY ? 1 - k / AWAY : 0; if (d.y < 0) { float g = -(sunk ? fmaxf(o.y, 0) : o.y) / d.y; if (g < k && g >= 0) hide = fmaxf(hide, GROUND * (1 - g / AWAY)); } shut += hide; }
	float walled = clampf((met / (float)count - .62f) / .34f, 0, 1); out[0] = (1 - shut / count) * (1 - (1 - INDOORS) * walled * walled * (3 - 2 * walled)); out[1] = edge_at(p, n); out[2] = 0; out[3] = 0; out[4] = behind > count * .55f;
	for (int i = 0; i < ns; i++) { Source *s = &ss[i]; V3 q = near_on(s->a, s->b, p), d = sub(p, q); float k = 0;
		if (s->kind == DRIP) { float fall = q.y - p.y, wide = hypotf(d.x, d.z); if (fall < -.004f || fall > s->reach || wide > s->wide * 2.5f || fabsf(n.y) > .85f) continue; k = s->power * powf(1 - fmaxf(fall, 0) / s->reach, 1.2f) * expf(-(wide * wide) / (s->wide * s->wide)); if (k > out[3]) out[3] = k; continue; }
		// smoke climbs: above its source a spot counts as nearer, below it as farther
		V3 e = {d.x, d.y > 0 ? d.y * s->wide : d.y * 1.5f, d.z}; float far = len3(e); if (far > s->reach) continue; float l = len3(d); V3 to = l > 1e-5f ? mul3(d, -1 / l) : n; float face = clampf(.55f + .75f * dot3(n, to), .12f, 1); k = s->power * powf(1 - far / s->reach, .85f);
		if (s->kind == STAIN) { k *= clampf(.4f + n.x * d.x / (l + 1e-5f) + n.y * d.y / (l + 1e-5f) + n.z * d.z / (l + 1e-5f) + .6f, 0, 1); if (k > out[3]) out[3] = k; continue; }
		if (s->kind == DRIFT) { if (dot3(n, d) > .004f) continue; if (k > out[3]) out[3] = k; continue; }
		if (s->kind == HEAT) { if (k > out[3]) out[3] = k; continue; }
		if (l > .02f && shoot(o, to, l - .012f, 0) < l - .012f) k *= .45f; k *= face; if (k > out[2]) out[2] = k; }
}
static void texel_row(int y, void *c) { for (int x = 0; x < side; x++) { int i = y * side + x; if (tx[i].patch < 0 || ps[tx[i].patch].small) continue; float o[5]; judge(tx[i].p, unit(tx[i].n), rays, i, o); memcpy(&val[i * 4], o, 16); got[i] = o[4] ? 1 : 2; } }
static int *pfirst, *plist;
static void small_row(int k, void *c) {
	if (!ps[k].small) return; int from = pfirst[k], count = pfirst[k + 1] - from; if (!count) return; float sum[4] = {0, 0, 0, 0}; int used = 0, step = count > 24 ? count / 24 : 1;
	for (int i = 0; i < count; i += step) { Vert *v = &vs[plist[from + i]]; float o[5]; judge(v->p, unit(v->n), rays / 4 + 8, k * 31 + i, o); if (o[4]) continue; for (int j = 0; j < 4; j++) sum[j] += o[j]; used++; }
	for (int y = ps[k].y; y < ps[k].y + ps[k].h; y++) for (int x = ps[k].x; x < ps[k].x + ps[k].w; x++) { if (x < 0 || y < 0 || x >= side || y >= side) continue; int i = y * side + x; for (int j = 0; j < 4; j++) val[i * 4 + j] = used ? sum[j] / used : (j == 0 ? .5f : 0); got[i] = 2; }
}
static void raster(int id) {
	Tri t = ts[id]; if (ps[t.patch].small) return; Vert *a = &vs[t.a], *b = &vs[t.b], *c = &vs[t.c]; float x0 = fminf(a->u, fminf(b->u, c->u)) - 1.5f, x1 = fmaxf(a->u, fmaxf(b->u, c->u)) + 1.5f, y0 = fminf(a->v, fminf(b->v, c->v)) - 1.5f, y1 = fmaxf(a->v, fmaxf(b->v, c->v)) + 1.5f;
	float area = (b->u - a->u) * (c->v - a->v) - (b->v - a->v) * (c->u - a->u);
	for (int y = fmaxf(0, floorf(y0)); y <= y1 && y < side; y++) for (int x = fmaxf(0, floorf(x0)); x <= x1 && x < side; x++) {
		float px = x + .5f, py = y + .5f, w0, w1, w2, off = 0; if (fabsf(area) > 1e-9f) { w1 = ((px - a->u) * (c->v - a->v) - (py - a->v) * (c->u - a->u)) / area; w2 = ((b->u - a->u) * (py - a->v) - (b->v - a->v) * (px - a->u)) / area; w0 = 1 - w1 - w2; } else w0 = w1 = w2 = -1;
		if (w0 < 0 || w1 < 0 || w2 < 0) { Vert *q[3] = {a, b, c}; float best = 1e9f; for (int k = 0; k < 3; k++) { Vert *m = q[k], *n = q[(k + 1) % 3]; float ex = n->u - m->u, ey = n->v - m->v, l = ex * ex + ey * ey, s = l > 1e-12f ? clampf(((px - m->u) * ex + (py - m->v) * ey) / l, 0, 1) : 0, d = hypotf(m->u + ex * s - px, m->v + ey * s - py); if (d < best) { best = d; float w[3] = {0, 0, 0}; w[k] = 1 - s; w[(k + 1) % 3] = s; w0 = w[0]; w1 = w[1]; w2 = w[2]; } } off = best; if (off > 1.45f) continue; }
		Texel *e = &tx[y * side + x]; if (e->patch >= 0 && e->near <= off) continue; e->patch = t.patch; e->near = off; e->p = add(add(mul3(a->p, w0), mul3(b->p, w1)), mul3(c->p, w2)); e->n = add(add(mul3(a->n, w0), mul3(b->n, w1)), mul3(c->n, w2)); }
}
static void *rd(FILE *f, size_t each, int n) { void *p = malloc(each * n + 16); if (fread(p, each, n, f) != (size_t)n) { fprintf(stderr, "short file\n"); exit(1); } return p; }
int main(int argc, char **argv) {
	FILE *f = argc > 2 ? fopen(argv[1], "rb") : 0; if (!f) { fprintf(stderr, "usage: mask in.bin out.png [rays]\n"); return 2; } if (argc > 3) rays = atoi(argv[3]); if (argc > 4) sunk = atoi(argv[4]); int32_t h[6]; if (fread(h, 4, 6, f) != 6) return 1; side = h[0]; nv = h[1]; nt = h[2]; np = h[3]; ne = h[4]; ns = h[5];
	vs = rd(f, sizeof(Vert), nv); ts = rd(f, sizeof(Tri), nt); ps = rd(f, sizeof(Patch), np); es = rd(f, sizeof(Edge), ne); ss = rd(f, sizeof(Source), ns); fclose(f);
	order = malloc(nt * 4); mid = malloc(sizeof(V3) * nt); nodes = malloc(sizeof(Node) * (nt * 2 + 2)); for (int i = 0; i < nt; i++) { if (ts[i].patch < 0) ts[i].patch = -1 - ts[i].patch; else order[solid++] = i; mid[i] = add(add(vs[ts[i].a].p, vs[ts[i].b].p), vs[ts[i].c].p); } plant(); grid();
	int all = side * side; tx = malloc(sizeof(Texel) * all); val = calloc(all * 4, 4); got = calloc(all, 1); for (int i = 0; i < all; i++) { tx[i].patch = -1; tx[i].near = 9; } for (int i = 0; i < nt; i++) raster(i);
	rows(side, texel_row, 0); pfirst = calloc(np + 2, 4); int *of = malloc(nv * 4); for (int i = 0; i < nv; i++) of[i] = -1; for (int i = 0; i < nt; i++) { of[ts[i].a] = of[ts[i].b] = of[ts[i].c] = ts[i].patch; } for (int i = 0; i < nv; i++) if (of[i] >= 0) pfirst[of[i] + 1]++; for (int i = 0; i < np; i++) pfirst[i + 1] += pfirst[i]; plist = malloc(nv * 4 + 4); int *fill = calloc(np + 1, 4); for (int i = 0; i < nv; i++) if (of[i] >= 0) plist[pfirst[of[i]] + fill[of[i]]++] = i; rows(np, small_row, 0);
	int used = 0, buried = 0; for (int i = 0; i < all; i++) { used += got[i] == 2; buried += got[i] == 1; }
	// spots nobody sees and the gaps between patches take the look of their neighbours
	for (int pass = 0; pass < 24; pass++) { uint8_t *was = malloc(all); memcpy(was, got, all); for (int y = 0; y < side; y++) for (int x = 0; x < side; x++) { int i = y * side + x; if (was[i] == 2) continue; float s[4] = {0, 0, 0, 0}; int n = 0; for (int b = -1; b <= 1; b++) for (int a = -1; a <= 1; a++) { int X = x + a, Y = y + b; if (X < 0 || Y < 0 || X >= side || Y >= side || was[Y * side + X] != 2) continue; for (int k = 0; k < 4; k++) s[k] += val[(Y * side + X) * 4 + k]; n++; } if (n) { for (int k = 0; k < 4; k++) val[i * 4 + k] = s[k] / n; got[i] = 2; } } free(was); }
	uint8_t *px = malloc(all * 4); for (int i = 0; i < all * 4; i++) px[i] = clampf(got[i / 4] ? val[i] : (i % 4 ? 0 : 1), 0, 1) * 255 + .5f; png(argv[2], side, 4, px); printf("mask %d px, %d spots used (%.0f%%), %d hidden, %d edges, %d sources\n", side, used, 100.f * used / all, buried, ne, ns); return 0;
}
