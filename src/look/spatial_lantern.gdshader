shader_type spatial;
// lantern: a bulb burning behind tinted glass. The glass takes the colour of its corners. With a `bulb_size` it is clear: what stands
// in it is worked out per pixel, not built, so one looks through its front at a ribbed bulb, past that at the floor it stands on or at the
// glass behind. Without, the glass is frosted and only the bulb's glow shows, in the middle of the lamp from every side.
// Author: Claude, for Breathable. Target: Forward+; budget: no texture reads.
render_mode shadows_disabled;

// How far a bulb's light reaches in the glass: across and up, in metres. Its middle, in the machine's own space, comes with the
// corners of the glass: UV holds x and z, UV2.x holds y.
instance uniform vec2 bulb_reach = vec2(0.05, 0.08);
// The bulb behind clear glass: its radius, half its height, and how far under its middle the floor of the lamp lies, in metres.
instance uniform vec3 bulb_size = vec3(0.0);
uniform float energy : hint_range(0.0, 8.0) = 1.3;

varying vec3 v_tint;
varying vec3 v_middle;

// How deep the colour of one wall of clear glass is, and what it lets through of any colour, both seen straight on; light runs at most
// this many times as far along a wall as straight across it.
const float DEEP = 0.42;
const float CLEAR = 0.93;
const float LONGEST = 4.5;
// The wall itself, seen from its edge, begins at this share of the lamp's radius.
const vec2 WALL = vec2(0.90, 0.95);
const vec3 WIRE = vec3(1.0, 0.80, 0.44);
const float WIRE_LIGHT = 2.6;
const float RIBS = 4.0;
// The floor of the lamp (linear), and how much of the bulb's light reaches it beside the bulb.
const vec3 FLOOR_COLOR = vec3(0.42, 0.40, 0.37);
const float FLOOR_LIGHT = 0.75;
const float HALO = 0.55;
// What stands behind the lamp is taken to be this bright.
const float BEHIND = 0.50;

void vertex() {
	v_tint = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	v_middle = (MODELVIEW_MATRIX * vec4(UV.x, UV2.x, UV.y, 1.0)).xyz;
}

void fragment() {
	vec3 up = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 way = normalize(VERTEX);
	vec3 aside = v_middle - VERTEX;
	aside -= way * dot(aside, way);
	float rise = dot(aside, up);
	float far = pow(rise / bulb_reach.y, 2.0) + pow(length(aside - up * rise) / bulb_reach.x, 2.0);
	vec3 pale = v_tint / max(max(v_tint.r, v_tint.g), v_tint.b);
	SPECULAR = 0.55;
	if (bulb_size.x <= 0.0) {
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		ALBEDO = v_tint * 0.30;
		ROUGHNESS = 0.10;
		// Seen straight through the bulb is paler than its glass; round it the glass glows in its own colour. In amber glass a hot wire
		// burns, in blue glass a softer light.
		float hot = smoothstep(0.3, 0.7, pale.r);
		vec3 wire = mix(pale, mix(vec3(0.60, 1.0, 1.0), vec3(1.0, 0.86, 0.55), hot), 0.42) * mix(0.42, 1.5, hot);
		EMISSION = (v_tint * (0.12 + 0.75 * exp(-far * 0.35) + 0.30 * edge) + wire * exp(-far * 2.0)) * energy;
	} else {
		// The line of sight in the lamp's own upright frame, from where it enters the glass; its axis runs through the bulb.
		vec3 from = VERTEX - v_middle;
		float height = dot(from, up);
		vec3 level = from - up * height;
		float climb = dot(way, up);
		vec3 onward = way - up * climb;
		float a = max(dot(onward, onward), 1e-4);
		float b = dot(level, onward);
		float round_it = length(level);
		float miss = sqrt(max(round_it * round_it - b * b / a, 0.0));
		// How far in it meets the bulb's side, and how close it comes to the ball that closes the bulb's top.
		float r = bulb_size.x;
		float inside = max(1.0 - miss * miss / (r * r), 0.0);
		float side_at = height + (-b / a - r * sqrt(inside / a)) * climb;
		float top_miss = length(cross(from - up * bulb_size.y, way));
		float soft = max(fwidth(miss) + fwidth(height) * 0.5, 1e-5);
		float side = smoothstep(r + soft, r - soft, miss) * smoothstep(bulb_size.y + soft, bulb_size.y - soft, side_at) * step(-bulb_size.z, side_at);
		float top = smoothstep(r + soft, r - soft, top_miss);
		float bulb = max(side, top);
		float rib = 0.5 + 0.5 * cos(side_at * PI * RIBS / bulb_size.y);
		float ribbed = side * smoothstep(0.30, 0.10, fwidth(side_at) * RIBS / bulb_size.y);
		float shine = (0.62 + 0.38 * sqrt(max(inside, 0.0))) * mix(1.0, 0.70 + 0.42 * rib, ribbed);
		// The floor of the lamp, lit by the bulb that stands on it.
		float below = climb < -1e-3 ? (-bulb_size.z - height) / climb : -1.0;
		float out_there = length(level + onward * max(below, 0.0));
		float ground = below > 0.0 ? smoothstep(round_it, round_it * 0.96, out_there) * (1.0 - bulb) : 0.0;
		float lit = FLOOR_LIGHT / (1.0 + pow(out_there / (r * 1.6), 2.0));
		// Both walls of glass tint what comes through them, deepest where one looks along them.
		float facing = clamp(dot(NORMAL, VIEW), 0.01, 1.0);
		float along = min(1.0 / facing, LONGEST) + 1.6 * smoothstep(WALL.x, WALL.y, miss / max(round_it, 1e-4));
		vec3 wall = pow(max(pale, vec3(0.002)), vec3(DEEP * along)) * pow(CLEAR, along);
		ALBEDO = wall * mix(pow(max(pale, vec3(0.002)), vec3(DEEP)) * BEHIND, FLOOR_COLOR, ground) * (1.0 - bulb);
		ROUGHNESS = 0.05;
		vec3 halo = pale * HALO * exp(-far * 0.9);
		EMISSION = (wall * (WIRE * (WIRE_LIGHT * shine * bulb + ground * lit * WIRE_LIGHT * 0.30)) + halo * (1.0 - 0.6 * bulb)) * energy;
	}
}
