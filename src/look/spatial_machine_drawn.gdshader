shader_type spatial;
// machine_drawn: the thin lines where a machine's panels meet, scratches, and screws let in flush, laid over its faces. As shapes of
// their own they would break into dashes once thinner than a pixel; here each pixel takes the share of the line that lies in its view,
// however thin that is. Author: Claude, for Breathable.
// Per corner: VERTEX lies on the line, or in the middle of the screw; TANGENT runs across it and UV says which way the corner is moved
// from there (-1..1); UV2 holds half its width in metres and, for a line, how far dirt reaches out from its middle, for a screw how
// much its head is bare metal. COLOR (authored as sRGB) is the line, or the screw's head, and its alpha how plainly it shows.
// CUSTOM0 holds in r what it is; then for a line in g how thick that dirt lies, for a screw in g, b and a how much of its radius
// the head, the hollow in it and the socket take.
// Target: Forward+ on a desktop GPU; budget: no texture reads.
render_mode depth_draw_never, cull_back;

#include "res://src/look/mars_light.gdshaderinc"

// The colour of settled dust (linear), and how much a storm has added (0..1).
global uniform vec3 mars_dust_color;
global uniform float mars_hull_dust;

const int SCREW = 1;
// How far a pixel looks to either side of its middle for a line, in pixels: further than its own edge, so that a line running a little
// askew stays even instead of swelling and thinning like a rope.
const float LINE_VIEW = 1.0;
// The fewest pixels across that a screw is drawn; and how many times its real width a screw or a line takes up at most.
const float SCREW_LEAST = 1.3;
const float WIDEST = 14.0;
// Nearer than this (metres) nothing is measured.
const float NEAREST = 0.05;
// The gap round a screw's head, how dark the hollow in the head is against it, and the socket (linear).
const vec3 GAP_COLOR = vec3(0.036, 0.030, 0.025);
const float HOLLOW = 0.30;
const vec3 SOCKET_COLOR = vec3(0.0085, 0.0075, 0.0065);
// The share of a head's radius its rounded rim takes, and how far the normal leans out there and in to the hollow.
const float ROUND_SHARE = 0.16;
const vec2 LEAN = vec2(0.55, 0.45);
// How much of it a storm's dust covers.
const float STORM = 0.8;

varying vec2 v_place;
varying float v_half;
varying float v_faint;
varying float v_reach;
varying vec3 v_up;
varying flat vec4 v_kind;

void vertex() {
	bool screw = int(CUSTOM0.r * 255.0 + 0.5) == SCREW;
	v_kind = vec4(screw ? 1.0 : 0.0, CUSTOM0.gba);
	vec3 eye = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 across = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
	vec3 along = (MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz;
	// How many pixels one metre across, and one along, moves it on the screen.
	vec2 zoom = VIEWPORT_SIZE * 0.5 * vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]);
	bool level = PROJECTION_MATRIX[3][3] > 0.5;
	float deep = max(-eye.z, NEAREST);
	vec2 moved = zoom * (level ? across.xy : (across.xy * deep + eye.xy * across.z) / (deep * deep));
	vec2 run = zoom * (level ? along.xy : (along.xy * deep + eye.xy * along.z) / (deep * deep));
	float area = abs(moved.x * run.y - moved.y * run.x);
	float pixels = max(screw ? sqrt(area) : area / max(length(run), 1e-4), 1e-2);
	float real = UV2.x;
	v_half = screw ? min(max(real, 0.5 * SCREW_LEAST / pixels), real * WIDEST) : real;
	v_faint = real / v_half;
	v_faint *= v_faint;
	float margin = min((screw ? 1.0 : LINE_VIEW) / pixels, v_half * (screw ? 2.0 : WIDEST));
	if (!screw) {
		v_faint = min(margin * pixels / LINE_VIEW, 1.0);
	}
	// Dirt narrower than a few pixels is left out.
	v_reach = screw ? 0.0 : UV2.y;
	v_kind.y *= screw ? 1.0 : smoothstep(1.0, 3.0, (UV2.y - real) * pixels);
	float wide = max(v_half + margin, v_reach);
	v_place = UV * vec2(wide, screw ? wide : 1.0);
	VERTEX += TANGENT * v_place.x + (screw ? BINORMAL * v_place.y : vec3(0.0));
	v_up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	COLOR.rgb = srgb_to_linear(COLOR.rgb);
}

// How much of a pixel `px` metres wide lies inside an edge that is `inside` metres off.
float cover(float inside, float px) {
	return clamp(inside / px + 0.5, 0.0, 1.0);
}

// The share of what a pixel sees that lies before `at`, in pixels from its middle.
float before(float at) {
	return smoothstep(-LINE_VIEW, LINE_VIEW, at);
}

void fragment() {
	vec3 base = COLOR.rgb;
	float shows;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	if (v_kind.x < 0.5) {
		float off = abs(v_place.x);
		float px = max(length(vec2(dFdx(v_place.x), dFdy(v_place.x))), 1e-6);
		float dirt = clamp(1.0 - (off - v_half) / max(v_reach - v_half, 1e-5), 0.0, 1.0);
		shows = max((before((off + v_half) / px) - before((off - v_half) / px)) * v_faint, v_kind.y * dirt * dirt);
	} else {
		float off = length(v_place);
		float px = max(max(length(dFdx(v_place)), length(dFdy(v_place))), 1e-6);
		float head = cover(v_half * v_kind.y - off, px);
		float hollow = cover(v_half * v_kind.z - off, px);
		vec2 q = abs(v_place);
		float socket = cover(v_half * v_kind.w - max(q.x, q.x * 0.5 + q.y * 0.866), px);
		base = mix(GAP_COLOR, base, head);
		base = mix(base, COLOR.rgb * HOLLOW, hollow);
		base = mix(base, SOCKET_COLOR, socket);
		METALLIC = UV2.y * head * (1.0 - socket);
		ROUGHNESS = mix(0.85, 0.40, head * (1.0 - hollow));
		SPECULAR = 0.45;
		float rim = head * (1.0 - cover(v_half * (v_kind.y - ROUND_SHARE) - off, px));
		NORMAL = normalize(NORMAL + (TANGENT * v_place.x + BINORMAL * v_place.y) / max(off, 1e-5) * (LEAN.x * rim - LEAN.y * hollow * (1.0 - socket)));
		shows = cover(v_half - off, px) * v_faint;
	}
	float storm = mars_hull_dust * STORM * clamp(0.55 + 0.45 * dot(NORMAL, v_up), 0.0, 1.0);
	ALBEDO = mix(base, mars_dust_color, storm);
	METALLIC *= 1.0 - storm;
	ALPHA = shows * COLOR.a * (v_kind.x < 0.5 ? 1.0 - storm : 1.0);
}
