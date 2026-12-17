class_name GlobeRules
extends RefCounted
## Globe screen rules with no scene access, so they can be tested on plain values: whether a site can be picked
## for a hop, the orthographic projection of a point on Mars onto the turning globe, and the points of a flight arc.
##
## Implements: design/gdd/mars-travel.md (rules 9, 11), story 045.

## `can_fly` reason: the site is where the hopper stands.
const REASON_CURRENT := "current"
## `can_fly` reason: the site has no buildable preset yet.
const REASON_UNSURVEYED := "not_surveyed"
## `can_fly` reason: the tank holds less fuel than the hop costs.
const REASON_SHORT := "short"


## Whether a hop costing `fuel_needed` can be confirmed with `tank` methalox in the tank. Refused for the current
## site, then for a site not surveyed yet, then for a tank that falls short. Returns {ok: bool, reason: String (""
## or a REASON_ constant), short_by: int (methalox missing, 0 when the tank covers it, whatever the reason)}.
static func can_fly(tank: int, fuel_needed: int, is_current: bool, surveyed: bool) -> Dictionary:
	var short_by := maxi(fuel_needed - tank, 0)
	var reason := ""
	if is_current:
		reason = REASON_CURRENT
	elif not surveyed:
		reason = REASON_UNSURVEYED
	elif tank < fuel_needed:
		reason = REASON_SHORT
	return {"ok": reason == "", "reason": reason, "short_by": short_by}


## Orthographic view of the point at `lat`, `lon` (degrees, lon east) on a unit globe whose view centre is at
## longitude `lon0` and latitude `tilt` (degrees): x right, y up, z towards the viewer (z > 0 is the front face).
static func view_of(lat: float, lon: float, lon0: float, tilt: float) -> Vector3:
	var phi := deg_to_rad(lat)
	var dl := deg_to_rad(lon - lon0)
	var t := deg_to_rad(tilt)
	return Vector3(cos(phi) * sin(dl), cos(t) * sin(phi) - sin(t) * cos(phi) * cos(dl),
		sin(t) * sin(phi) + cos(t) * cos(phi) * cos(dl))


## The point a fraction `t` (0..1) along the great circle from site `a` to site `b` ({lat, lon} in degrees), as
## {lat, lon}.
static func arc_point(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var va := _unit(float(a["lat"]), float(a["lon"]))
	var vb := _unit(float(b["lat"]), float(b["lon"]))
	var v := va.slerp(vb, clampf(t, 0.0, 1.0)) if va.dot(vb) > -0.9999 else va
	return {"lat": rad_to_deg(asin(clampf(v.y, -1.0, 1.0))), "lon": fposmod(rad_to_deg(atan2(v.x, v.z)), 360.0)}


static func _unit(lat: float, lon: float) -> Vector3:
	var phi := deg_to_rad(lat)
	var lam := deg_to_rad(lon)
	return Vector3(cos(phi) * sin(lam), sin(phi), cos(phi) * cos(lam))
