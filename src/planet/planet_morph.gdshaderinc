// Geomorph of the planet's ground tiles (story 061). Each vertex carries, in CUSTOM0.xyz, the move that puts it on its
// parent tile's surface, and in CUSTOM1.xyz and CUSTOM2 that parent facet's normal and sRGB colour. `morph` 0 draws
// the parent's surface, 1 the tile's own: a tile slides in from its parent's surface when it replaces it and back
// onto it before the parent returns, so no level change shows as a jump.

instance uniform float morph : hint_range(0.0, 1.0) = 1.0;

// The open planet's specular. A site's ground shader fades to it where the site's colour fades into the planet, so a
// tile drawn with the site's shader is lit like its planet neighbours there and shows no block from the air.
const float PLANET_GROUND_SPECULAR = 0.2;

void morph_tile(inout vec3 vertex, inout vec3 normal, inout vec4 color, vec4 to_parent, vec4 parent_normal,
		vec4 parent_color) {
	vertex += to_parent.xyz * (1.0 - morph);
	normal = normalize(mix(parent_normal.xyz, normal, morph));
	color = mix(parent_color, color, morph);
}
