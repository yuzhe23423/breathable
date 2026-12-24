class_name PlanetFrame
extends RefCounted
## Where things are on the spherical Mars: directions and latitude/longitude, distances along the ground, and the
## wrapping of a site's flat local map (metres east and south of its centre) onto the sphere. Pure static math with no
## scene access, so every planet system shares one convention and it can be tested on plain values.
##
## Convention: the north pole is +y, 0°N 0°E is +x, and east longitude turns counter-clockwise seen from above the
## north pole, so 0°N 90°E is -z. "Up" anywhere is the direction away from the planet's centre.
##
## Implements: design/gdd/walkable-planet.md (rules 1, 3, 4), docs/architecture/adr-0002-spherical-world.md
## (decisions 1, 2), story 052.

const _TINY := 1e-12


## Unit direction from the centre to latitude `lat` and longitude `lon` (degrees, east positive).
static func dir(lat: float, lon: float) -> Vector3:
	var la := deg_to_rad(lat)
	var lo := deg_to_rad(lon)
	return Vector3(cos(la) * cos(lo), sin(la), -cos(la) * sin(lo))


## Latitude and longitude (degrees; x latitude, y longitude east in 0..360) of the direction `d` (need not be unit).
static func lat_lon(d: Vector3) -> Vector2:
	var u := d.normalized()
	return Vector2(rad_to_deg(asin(clampf(u.y, -1.0, 1.0))), fposmod(rad_to_deg(atan2(-u.z, u.x)), 360.0))


## Unit vector pointing east along the ground at longitude `lon`.
static func east_of(lon: float) -> Vector3:
	var lo := deg_to_rad(lon)
	return Vector3(-sin(lo), 0.0, -cos(lo))


## Unit vector pointing north along the ground at `lat`, `lon`.
static func north_of(lat: float, lon: float) -> Vector3:
	var la := deg_to_rad(lat)
	var lo := deg_to_rad(lon)
	return Vector3(-sin(la) * cos(lo), cos(la), sin(la) * sin(lo))


## Distance along the ground between directions `a` and `b` on a sphere of `radius`. Uses atan2 of the cross and dot
## products, which stays exact for both tiny and near-opposite angles.
static func ground_distance(a: Vector3, b: Vector3, radius: float) -> float:
	var ua := a.normalized()
	var ub := b.normalized()
	return atan2(ua.cross(ub).length(), ua.dot(ub)) * radius


## A site's frame at its centre `lat`, `lon`: {centre, east, south} unit vectors. The local map's +x is east and +z
## south, as on the flat sites. Built from the site's own latitude, so it stays valid near the poles.
static func site_axes(lat: float, lon: float) -> Dictionary:
	return {"centre": dir(lat, lon), "east": east_of(lon), "south": -north_of(lat, lon)}


## Unit direction of the local-map point (`x` east, `z` south, metres) of the site with `axes`, wrapped onto a sphere
## of `radius`: the point `sqrt(x² + z²)` metres along the ground from the centre, in the bearing x and z give (an
## azimuthal equidistant map).
static func site_dir(axes: Dictionary, x: float, z: float, radius: float) -> Vector3:
	var c: Vector3 = axes["centre"]
	var s := sqrt(x * x + z * z)
	if s < 1e-9:
		return c
	var u: Vector3 = ((axes["east"] as Vector3) * x + (axes["south"] as Vector3) * z) / s
	var angle := s / radius
	return (c * cos(angle) + u * sin(angle)).normalized()


## World position of the local-map point (`x`, `z`) raised `h` metres above a sphere of `radius`.
static func site_to_world(axes: Dictionary, x: float, z: float, h: float, radius: float) -> Vector3:
	return site_dir(axes, x, z, radius) * (radius + h)


## Inverse of `site_to_world`: the local-map (x east, z south) of world point `p` and its height `h` above the sphere
## of `radius`, as Vector3(x, z, h).
static func world_to_site(axes: Dictionary, p: Vector3, radius: float) -> Vector3:
	var c: Vector3 = axes["centre"]
	var d := p.normalized()
	var along := d.dot(c)
	var t := d - c * along
	var tl := t.length()
	var h := p.length() - radius
	if tl < _TINY:
		return Vector3(0.0, 0.0, h)
	var u := t / tl
	var s := atan2(tl, along) * radius
	return Vector3(u.dot(axes["east"]) * s, u.dot(axes["south"]) * s, h)


## Basis standing upright at world point `p` (y away from the centre), its x and z following the site's east and south
## carried to that point, so objects keep the site grid's heading. Right-handed.
static func site_upright(axes: Dictionary, p: Vector3) -> Basis:
	var up := p.normalized()
	var east: Vector3 = axes["east"]
	east = (east - up * east.dot(up)).normalized()
	return Basis(east, up, east.cross(up))


## Basis standing upright at world point `p`, facing as close to `forward` as the ground allows (-z along it).
static func upright(p: Vector3, forward: Vector3) -> Basis:
	var up := p.normalized()
	var f := forward - up * forward.dot(up)
	if f.length() < 1e-6:
		f = up.cross(Vector3.RIGHT) if absf(up.x) < 0.9 else up.cross(Vector3.FORWARD)
	f = f.normalized()
	return Basis(f.cross(up), up, -f)
