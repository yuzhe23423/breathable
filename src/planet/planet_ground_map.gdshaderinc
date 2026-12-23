// Lays the planet's surface out flat for its ground pictures: each cube face of the quadtree (PlanetTiles.FACES) gets
// its own metres, continuous over the face, so neighbouring tiles of any level share one pattern.

uniform float planet_radius = 5000.0;

// The ground-space place of a `world` point of the tile centred on `origin`, and the ground's axes there. The tile's
// centre picks the cube face.
vec3 planet_ground_at(vec3 world, vec3 origin, out vec3 east, out vec3 up, out vec3 south) {
	vec3 a = abs(origin);
	vec3 face = a.x > a.y && a.x > a.z ? vec3(sign(origin.x), 0.0, 0.0) : (a.y > a.z ? vec3(0.0, sign(origin.y), 0.0) : vec3(0.0, 0.0, sign(origin.z)));
	vec3 u = abs(face.y) > 0.5 ? vec3(1.0, 0.0, 0.0) : cross(vec3(0.0, 1.0, 0.0), face);
	vec3 v = cross(face, u);
	float height = length(world);
	up = world / height;
	float depth = dot(up, face);
	east = normalize(u - up * dot(u, up));
	south = normalize(v - up * dot(v, up));
	return vec3(atan(dot(up, u) / depth) * planet_radius, height - planet_radius, atan(dot(up, v) / depth) * planet_radius);
}
