shader_type spatial;
// beacon: a lit lamp behind a moulded lens, bright where one looks straight into it and deep-coloured at its rim.
// Author: Claude, for Breathable. Target: Forward+; budget: no texture reads.
render_mode shadows_disabled;

uniform vec3 core : source_color = vec3(1.0, 0.56, 0.06);
uniform vec3 rim : source_color = vec3(0.84, 0.18, 0.0);
uniform float energy : hint_range(0.0, 8.0) = 1.3;
// Moulded ribs round the lens.
uniform float ribs = 0.022;

void fragment() {
	float into = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rib = 0.5 + 0.5 * cos(UV.y / ribs * TAU);
	ALBEDO = rim * 0.35;
	ROUGHNESS = 0.12;
	SPECULAR = 0.55;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * sin(UV.y / ribs * TAU) * 0.10);
	EMISSION = mix(rim * 0.55, core, pow(into, 1.8) * (0.72 + 0.28 * rib)) * energy;
}
