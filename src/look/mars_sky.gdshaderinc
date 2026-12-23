// The light of Mars's dusty air, shared by the flat sites' sky and the planet's: dust scatters sunlight forward, so the
// sky brightens round the sun, and it lets blue through best close to it, so a low sun sits in a blue glow.

// How strongly the dust throws light forward, for the wide halo and the tight one, and each one's weight.
const float HALO_WIDE = 0.62;
const float HALO_WIDE_WEIGHT = 1.5;
const float HALO_TIGHT = 0.86;
const float HALO_TIGHT_WEIGHT = 0.32;
const vec3 HALO_NOON = vec3(1.0, 0.86, 0.68);
const vec3 HALO_DUSK = vec3(1.0, 0.72, 0.48);
const vec3 HALO_BLUE = vec3(0.50, 0.72, 1.0);
// Angle in radians of the sun's edge and of its soft rim: the sun looks a third smaller from Mars than from Earth.
const float SUN_EDGE = 0.0046;
const float SUN_RIM = 0.0056;
const vec3 SUN_NOON = vec3(1.0, 0.95, 0.88);
const vec3 SUN_DUSK = vec3(0.85, 0.92, 1.0);
const float SUN_ENERGY = 60.0;
const float SPHERE_AREA = 12.566;

// Share of light dust turns by an angle of cosine `mu` (Henyey-Greenstein; `g` 0 even .. 1 straight on).
float dust_phase(float mu, float g) {
	return (1.0 - g * g) / (SPHERE_AREA * pow(max(1.0 + g * g - 2.0 * g * mu, 0.0001), 1.5));
}

// Light the dust adds looking `mu` (cosine) away from the sun at a height of `up` over the horizon; `dusk` is 1 with the
// sun on the horizon.
vec3 sun_halo(float mu, float up, float dusk) {
	float light = dust_phase(mu, HALO_WIDE) * HALO_WIDE_WEIGHT + dust_phase(mu, HALO_TIGHT) * HALO_TIGHT_WEIGHT;
	float near = smoothstep(mix(0.94, 0.80, dusk), 0.998, mu);
	vec3 tint = mix(mix(HALO_NOON, HALO_DUSK, dusk), HALO_BLUE, near * mix(0.25, 0.85, dusk));
	return tint * light * smoothstep(-0.16, 0.02, up) * mix(0.42, 0.62, dusk);
}

// The sun's own disc.
vec3 sun_disc(float mu, float dusk) {
	return mix(SUN_NOON, SUN_DUSK, dusk) * SUN_ENERGY * (1.0 - smoothstep(SUN_EDGE, SUN_RIM, acos(clamp(mu, -1.0, 1.0))));
}
