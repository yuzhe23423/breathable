// Broken stone read along a thing's own three axes, so its grain runs through it whichever way it lies.
#include "res://src/look/mars_surfaces.gdshaderinc"

// An axis a face looks along less than this is not read.
const float LEAST = 0.06;

struct Grain {
	// The stone's colour against its own average (1 is average), its relief 0..1, how open it is 0..1, and which way it
	// leans the surface, along the same axes `at` was given in.
	vec3 color;
	float high;
	float open;
	vec3 tilt;
};

// `at` is the spot in metres along the thing's axes, `n` its normal along them; one repeat of the stone covers `tile`.
Grain read_grain(vec3 at, vec3 n, float tile) {
	vec3 w = pow(abs(n), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = at / tile;
	vec3 p_dx = dFdx(at) / tile;
	vec3 p_dy = dFdy(at) / tile;
	Grain g = Grain(vec3(0.0), 0.0, 0.0, vec3(0.0));
	if (w.x > LEAST) {
		vec4 a = textureGrad(ground_albedo, vec3(p.zy, STONE), p_dx.zy, p_dy.zy);
		vec4 b = textureGrad(ground_normal, vec3(p.zy, STONE), p_dx.zy, p_dy.zy);
		g.color += a.rgb * w.x;
		g.high += a.a * w.x;
		g.open += b.a * w.x;
		g.tilt += vec3(0.0, b.y * 2.0 - 1.0, b.x * 2.0 - 1.0) * w.x;
	}
	if (w.y > LEAST) {
		vec4 a = textureGrad(ground_albedo, vec3(p.xz, STONE), p_dx.xz, p_dy.xz);
		vec4 b = textureGrad(ground_normal, vec3(p.xz, STONE), p_dx.xz, p_dy.xz);
		g.color += a.rgb * w.y;
		g.high += a.a * w.y;
		g.open += b.a * w.y;
		g.tilt += vec3(b.x * 2.0 - 1.0, 0.0, b.y * 2.0 - 1.0) * w.y;
	}
	if (w.z > LEAST) {
		vec4 a = textureGrad(ground_albedo, vec3(p.xy, STONE), p_dx.xy, p_dy.xy);
		vec4 b = textureGrad(ground_normal, vec3(p.xy, STONE), p_dx.xy, p_dy.xy);
		g.color += a.rgb * w.z;
		g.high += a.a * w.z;
		g.open += b.a * w.z;
		g.tilt += vec3(b.x * 2.0 - 1.0, b.y * 2.0 - 1.0, 0.0) * w.z;
	}
	g.color /= STONE_MEAN;
	return g;
}
