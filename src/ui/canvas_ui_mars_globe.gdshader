shader_type canvas_item;
render_mode unshaded;
// canvas_ui_mars_globe: Mars seen from space, on the landing-site picker and in a hop's coast. Author: Claude, for
// Breathable. An orthographic globe with the planet's real colours (Viking mosaic) lit by the sun over its real relief
// (MOLA grid), dust haze and thin ice cloud toward the sunlit edge, before the stars. MarsGlobe sets it up; the globe turns
// exactly as `GlobeRules.view_of` does.
// Target: Forward+ on a desktop GPU; budget: 9 colour and 16 height reads per pixel of the globe, none beside it.

group_uniforms maps;
// Both start at 90 N, 0 E; the heights are signed 16-bit metres, the low byte in red and the high byte in green.
uniform sampler2D colors : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D heights : filter_nearest, repeat_enable;
uniform vec3 tint = vec3(1.0, 0.92, 0.75);
group_uniforms view;
// The rectangle and, inside it, the globe's centre and radius, all in the canvas's own pixels.
uniform vec2 area = vec2(1000.0, 1000.0);
uniform vec2 centre = vec2(500.0, 500.0);
uniform float radius = 400.0;
// Turns a way in the picture (x right, y up, z to the viewer) into the planet's (x to 90 E, y to the north pole, z to 0 E).
uniform mat3 to_planet = mat3(1.0);
group_uniforms light;
// The way to the sun in the picture, how bright it is, and how much taller the relief looks than it is.
uniform vec3 sun = vec3(-0.55, 0.3, 0.75);
uniform float brightness : hint_range(0.0, 8.0) = 2.6;
uniform float relief : hint_range(0.0, 20.0) = 6.0;
uniform vec3 space_color : source_color = vec3(0.02, 0.02, 0.03);
uniform vec3 haze_color : source_color = vec3(0.90, 0.74, 0.56);
group_uniforms;

const float TURN = 6.28318530718;
const float PLANET_M = 3389500.0;
// The mosaic is more colourful and flatter than the eye would see the planet: how much its contrast is raised, how much
// of its colour is kept, and the dust's own cast.
const float DEPTH = 1.22;
const float VIVID = 0.70;
const vec3 BUTTERSCOTCH = vec3(1.0, 1.09, 0.84);
// How much the disc keeps its brightness toward the edge, as dusty ground does.
const float DUSTY = 0.6;
// Dust in the air: how thick, seen straight down; how high it reaches past the edge, as a share of the radius.
const float HAZE = 0.026;
const float HAZE_TOP = 0.0045;
// The air is blue where the sun is low.
const vec3 DUSK = vec3(0.50, 0.66, 0.90);
// Ice cloud: how much there is, its scale, and how much longer it is along the parallels.
const float CLOUD = 0.20;
const vec3 CLOUD_SCALE = vec3(4.3, 11.0, 4.3);
// Fine grain the mosaic is too coarse for.
const float GRAIN = 0.10;
const float GRAIN_SCALE = 95.0;
const float STAR_CELL = 13.0;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec2 s = vec2(0.0, 1.0);
	vec4 near = vec4(hash(i), hash(i + s.yxx), hash(i + s.xyx), hash(i + s.yyx));
	vec4 far = vec4(hash(i + s.xxy), hash(i + s.yxy), hash(i + s.xyy), hash(i + s.yyy));
	vec4 z = mix(near, far, f.z);
	vec2 y = mix(z.xy, z.zw, f.y);
	return mix(y.x, y.y, f.x);
}

float fractal(vec3 p) {
	return 0.52 * noise(p) + 0.29 * noise(p * 2.03 + 7.1) + 0.19 * noise(p * 4.11 + 3.7);
}

float height(ivec2 at, ivec2 size) {
	at.x = (at.x % size.x + size.x) % size.x;
	at.y = clamp(at.y, 0, size.y - 1);
	vec2 bytes = texelFetch(heights, at, 0).rg * 255.0;
	float h = bytes.r + bytes.g * 256.0;
	return h > 32767.5 ? h - 65536.0 : h;
}

// The ground's fall to the east and to the south at `uv`, per cell of the grid, smooth across the cells.
vec2 fall(vec2 uv) {
	ivec2 size = textureSize(heights, 0);
	vec2 q = uv * vec2(size) - 0.5;
	ivec2 base = ivec2(floor(q));
	vec2 f = q - floor(q);
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w[4] = {(1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0, (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0,
		(1.0 + 3.0 * f + 3.0 * f2 - 3.0 * f3) / 6.0, f3 / 6.0};
	vec2 d[4] = {(-1.0 + 2.0 * f - f2) * 0.5, (-4.0 * f + 3.0 * f2) * 0.5, (1.0 + 2.0 * f - 3.0 * f2) * 0.5, f2 * 0.5};
	vec2 slope = vec2(0.0);
	for (int j = 0; j < 4; j++) {
		for (int i = 0; i < 4; i++) {
			float h = height(base + ivec2(i - 1, j - 1), size);
			slope += h * vec2(d[i].x * w[j].y, w[i].x * d[j].y);
		}
	}
	return slope;
}

// The mosaic at `uv`, sharp where it is enlarged (Catmull-Rom) and averaged where it is shrunk.
vec3 ground(vec2 uv, vec2 along, vec2 down) {
	vec2 size = vec2(textureSize(colors, 0));
	float shrink = max(length(along * size), length(down * size));
	vec3 soft = textureGrad(colors, uv, along, down).rgb;
	float sharp = 1.0 - smoothstep(0.7, 1.1, shrink);
	if (sharp <= 0.0) {
		return soft;
	}
	vec2 q = uv * size;
	vec2 mid = floor(q - 0.5) + 0.5;
	vec2 f = q - mid;
	vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
	vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
	vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
	vec2 w3 = f * f * (-0.5 + 0.5 * f);
	vec2 w12 = w1 + w2;
	vec2 p0 = (mid - 1.0) / size;
	vec2 p3 = (mid + 2.0) / size;
	vec2 p12 = (mid + w2 / w12) / size;
	vec3 sum = textureLod(colors, vec2(p0.x, p0.y), 0.0).rgb * w0.x * w0.y;
	sum += textureLod(colors, vec2(p12.x, p0.y), 0.0).rgb * w12.x * w0.y;
	sum += textureLod(colors, vec2(p3.x, p0.y), 0.0).rgb * w3.x * w0.y;
	sum += textureLod(colors, vec2(p0.x, p12.y), 0.0).rgb * w0.x * w12.y;
	sum += textureLod(colors, vec2(p12.x, p12.y), 0.0).rgb * w12.x * w12.y;
	sum += textureLod(colors, vec2(p3.x, p12.y), 0.0).rgb * w3.x * w12.y;
	sum += textureLod(colors, vec2(p0.x, p3.y), 0.0).rgb * w0.x * w3.y;
	sum += textureLod(colors, vec2(p12.x, p3.y), 0.0).rgb * w12.x * w3.y;
	sum += textureLod(colors, vec2(p3.x, p3.y), 0.0).rgb * w3.x * w3.y;
	return mix(soft, max(sum, vec3(0.0)), sharp);
}

vec3 stars(vec2 at) {
	vec2 cell = floor(at / STAR_CELL);
	vec3 seed = vec3(cell, 5.0);
	float bright = pow(hash(seed), 48.0);
	vec2 spot = (cell + 0.2 + 0.6 * vec2(hash(seed + 1.7), hash(seed + 4.1))) * STAR_CELL;
	float size = 0.55 + 0.5 * bright;
	vec3 light = mix(vec3(1.0, 0.86, 0.72), vec3(0.78, 0.87, 1.0), hash(seed + 9.3));
	return light * bright * exp(-dot(at - spot, at - spot) / (size * size));
}

void fragment() {
	vec2 at = UV * area;
	vec2 p = (at - centre) / radius;
	p.y = -p.y;
	float r = length(p);
	float pixel = fwidth(r);
	vec3 sunward = normalize(sun);
	vec3 n = vec3(p, sqrt(max(1.0 - r * r, 0.0)));
	vec3 way = to_planet * n;
	vec2 uv = vec2(fract(atan(way.x, way.z) / TURN), acos(clamp(way.y, -1.0, 1.0)) / (0.5 * TURN));
	// Stepping over 0 E is a small step, not one round the planet.
	vec2 along = dFdx(uv);
	vec2 down = dFdy(uv);
	along.x -= round(along.x);
	down.x -= round(down.x);
	// The air past the edge shines where the sun reaches it.
	vec3 rim = r > 0.0 ? vec3(p / r, 0.0) : vec3(0.0, 0.0, 1.0);
	float edge_day = smoothstep(-0.30, 0.55, dot(rim, sunward));
	vec3 color = pow(space_color, vec3(2.2)) + stars(at);
	color += pow(haze_color, vec3(2.2)) * edge_day * exp(-max(r - 1.0, 0.0) / HAZE_TOP) * 0.30 * brightness;
	float disc = 1.0 - smoothstep(1.0 - pixel, 1.0 + pixel, r);
	if (disc > 0.0) {
		float high = dot(n, sunward);
		vec3 east = normalize(vec3(way.z, 0.0, -way.x) + vec3(1e-5, 0.0, 0.0));
		vec3 south = cross(east, way);
		float across = max(length(way.xz), 0.05);
		vec2 cells = vec2(textureSize(heights, 0));
		vec2 slope = fall(uv) / (PLANET_M * TURN * vec2(across / cells.x, 0.5 / cells.y));
		vec3 grain_at = way * GRAIN_SCALE;
		float grain = fractal(grain_at) - 0.5;
		vec3 up = normalize(way - relief * (east * slope.x + south * slope.y));
		float lit = max(dot(up, to_planet * sunward), 0.0) * smoothstep(-0.06, 0.12, high);
		// Lambert's law darkens the edge as chalk does; dust scatters back evenly (Lommel-Seeliger).
		lit *= mix(1.0, 2.0 / (max(high, 0.0) + n.z + 0.05), DUSTY);
		vec3 paint = pow(ground(uv, along, down) * tint, vec3(2.2 * DEPTH));
		float mean = dot(paint, vec3(0.30, 0.59, 0.11));
		paint = max(mix(vec3(mean), paint, VIVID), vec3(0.0)) * BUTTERSCOTCH * (1.0 + 2.0 * GRAIN * grain);
		vec3 body = paint * lit * brightness;
		// Ice cloud, thickest over high ground and toward the poles.
		float wisps = fractal(way * CLOUD_SCALE + 2.0 * fractal(way * 2.3));
		float ice = CLOUD * smoothstep(0.60, 0.92, wisps + 0.16 * way.y * way.y);
		float day = smoothstep(-0.10, 0.45, high);
		body = mix(body, vec3(0.62, 0.66, 0.70) * day * brightness * 0.5, ice * day);
		float air = 1.0 - exp(-HAZE / (n.z + 0.035));
		vec3 glow = mix(DUSK * 0.35, pow(haze_color, vec3(2.2)), smoothstep(-0.05, 0.40, high));
		body = mix(body, glow * brightness * 0.62, air * smoothstep(-0.14, 0.25, high));
		color = mix(color, body, disc);
	}
	// A photograph's soft shoulder, then back to the screen's own scale.
	color = color / (1.0 + 0.35 * color) * 1.12;
	COLOR.rgb = pow(clamp(color, vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2));
}
