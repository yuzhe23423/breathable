class_name SiteFrame
extends RefCounted
## The bridge between a site's local map and the world (ADR-0002 decisions 2 and 5). A site's systems keep their
## local positions: x metres east and z metres south of the landing zone, y the height their own ground function
## gives. On the flat sites (planet off) local and world are the same. On the planet a local point is wrapped onto the
## sphere by distance and bearing from the site's centre, `lift` metres higher, so the site's centre stands on the
## real ground there; an object placed through the frame stands upright to the planet.
##
## An object placed with `place` remembers its local position (`local_position` reads it back), so code that
## compares positions in the local map keeps working whether the planet is on or not.
##
## Implements: design/gdd/walkable-planet.md (rules 3–5), docs/architecture/adr-0002-spherical-world.md (decisions
## 2, 5), story 054.

const LOCAL_META := &"site_local"

## True when the site is wrapped onto the planet; false on the flat sites.
var on_planet := false
## The site's centre and its east and south directions (`PlanetFrame.site_axes`).
var axes := {}
## The planet's radius in metres.
var radius := 0.0
## Metres added to local heights on the sphere.
var lift := 0.0


## The flat frame: local and world are the same.
static func flat() -> SiteFrame:
	return SiteFrame.new()


## The frame of a site centred at `lat`, `lon` (degrees) on a planet of `radius`, its local heights raised `lift`.
static func on_sphere(lat: float, lon: float, planet_radius: float, height_lift: float) -> SiteFrame:
	var frame := SiteFrame.new()
	frame.on_planet = true
	frame.axes = PlanetFrame.site_axes(lat, lon)
	frame.radius = planet_radius
	frame.lift = height_lift
	return frame


## The local position of `node`: the one it was placed at through a frame, else its world position (flat sites), or
## its own position while it is out of the tree.
static func local_position(node: Node3D) -> Vector3:
	if node.has_meta(LOCAL_META):
		return node.get_meta(LOCAL_META)
	return node.global_position if node.is_inside_tree() else node.position


## The ground position (x, z) of `node` in its site's local map (`local_position`).
static func feet_of(node: Node3D) -> Vector2:
	var at := local_position(node)
	return Vector2(at.x, at.z)


## World point of the local point `local`.
func to_world(local: Vector3) -> Vector3:
	if not on_planet:
		return local
	return PlanetFrame.site_to_world(axes, local.x, local.z, local.y + lift, radius)


## Local point of the world point `world`.
func to_local(world: Vector3) -> Vector3:
	if not on_planet:
		return world
	var s := PlanetFrame.world_to_site(axes, world, radius)
	return Vector3(s.x, s.z - lift, s.y)


## Basis that turns local directions (x east, y up, z south) into world ones at the local point `local`.
func basis_at(local: Vector3) -> Basis:
	if not on_planet:
		return Basis.IDENTITY
	return PlanetFrame.site_upright(axes, to_world(local))


## World transform of the local transform `local`: its origin wrapped onto the sphere, its axes stood upright there.
func transform_of(local: Transform3D) -> Transform3D:
	return Transform3D(basis_at(local.origin) * local.basis, to_world(local.origin))


## World transform of the local transform `local` carried rigidly by the frame of the local point `anchor`: pieces
## that share an anchor keep their exact local layout (no seams between them), sitting a little above the curve away
## from it (r² / 2R: 9 cm at 30 m).
func rigid_transform_of(local: Transform3D, anchor: Vector3) -> Transform3D:
	var at := Transform3D(basis_at(anchor), to_world(anchor))
	return at * Transform3D(local.basis, local.origin - anchor)


## Puts `node` at the local transform `local` carried by the frame of `anchor` (`rigid_transform_of`) and remembers
## its local position.
func place_rigid(node: Node3D, local: Transform3D, anchor: Vector3) -> void:
	_set_world(node, rigid_transform_of(local, anchor))
	node.set_meta(LOCAL_META, local.origin)


## Puts `node` (in the tree) at the local transform `local` and remembers its local position.
func place(node: Node3D, local: Transform3D) -> void:
	_set_world(node, transform_of(local))
	node.set_meta(LOCAL_META, local.origin)


## Places `node` at its current transform read as local (it was built in the flat local map).
func wrap(node: Node3D) -> void:
	place(node, _world_of(node))


## Wraps every instance of `instance`'s multimesh on its own (they spread across the site), the instance's own
## transform folded into each, then leaves the node at the world origin.
func wrap_multimesh(instance: MultiMeshInstance3D) -> void:
	var own := _world_of(instance)
	var mm := instance.multimesh
	var locals: Array[Transform3D] = []
	for i in mm.instance_count:
		locals.append(own * mm.get_instance_transform(i))
	place_multimesh(instance, locals)
	instance.set_meta(LOCAL_META, own.origin)


## Sets instance `i` of `instance`'s multimesh to the local transform `locals[i]` placed through the frame, leaves the
## node at the world origin and bounds it round the placed instances (they spread across the site).
func place_multimesh(instance: MultiMeshInstance3D, locals: Array[Transform3D]) -> void:
	var mm := instance.multimesh
	var aabb := AABB()
	for i in locals.size():
		var placed := transform_of(locals[i])
		mm.set_instance_transform(i, placed)
		aabb = AABB(placed.origin, Vector3.ZERO) if i == 0 else aabb.expand(placed.origin)
	_set_world(instance, Transform3D.IDENTITY)
	instance.custom_aabb = aabb.grow(mm.mesh.get_aabb().get_longest_axis_size() if mm.mesh != null else 1.0)


# A node's world transform; out of the tree (a site still building), its own transform, the site's root standing at
# the world origin.
static func _world_of(node: Node3D) -> Transform3D:
	return node.global_transform if node.is_inside_tree() else node.transform


static func _set_world(node: Node3D, world: Transform3D) -> void:
	if node.is_inside_tree():
		node.global_transform = world
	else:
		node.transform = world
