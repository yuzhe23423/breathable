class_name MachineModels
extends RefCounted
## Low-poly, flat-shaded models of the 12 machines, centred on their footprint with the ground
## at y = 0. Palette follows the pod (white shell, orange trim) with one accent per machine.
## Meshes and materials are built once per machine id and shared by every instance. Fans and rotors
## sit under pivots tagged `SPIN_META`, status lights carry `BLINK_META`, and `STEAM_VENTS` lists where
## steam rises; `Machine` animates them while the machine runs.
##
## Implements: design/game-brief.md (Look and references, Features item 4).

const WHITE := Color("e8e4dc")
const SHADE := Color("d6d1c6")
const ORANGE := Color("e0742a")
const GREY := Color("5d5e66")
const DARK := Color("4b4a50")
const CYAN := Color("7fe8ff")
const FLAME := Color("ff5a14")
const ICE_BLUE := Color("a8e4ff")
const SOLAR_BLUE := Color("2f5fb0")
const GLASS := Color(0.7, 0.95, 0.85, 0.35)
const LEAF := Color("4fae4a")
const SPROUT := Color("5ed04a")
const SULFUR := Color("ecd13c")
const LIME := Color("8be04e")
const ALGAE := Color("2f8a3a")
const SOIL := Color("4a3426")
const STICK := Color("7a5230")
## Local position of the oxygen generator's vent stack top, where vapour rises.
const O2GEN_VENT := Vector3(0.3, 3.55, 0.0)
## Local position of the tip of the seeder's spout, where green bits spray out.
const SEEDER_SPOUT := Vector3(0.38, 0.92, 0.0)
## Meta key on the nursery's sapling pivots (one Node3D per sapling at its base, in growth order).
const SAPLING_META := &"sapling"
## Outpost shelter dome: wall radius in metres and half-width of its doorway (facing +z, through the airlock).
const SHELTER_RADIUS := 3.0
const SHELTER_DOOR_HALF_WIDTH := 0.9
const SHELTER_SEGMENTS := 10
const SHELTER_RINGS := 4
const SHELTER_DOOR_RINGS := 2
const WINDOW_WARM := Color("ffd59a")
const MATTRESS := Color("6f7d8c")
const GROW_PINK := Color("ff7ad9")
const PANEL_SKY := Color("9cc4ec")
const STATUS_GREEN := Color("7dff8a")
const BRICK := Color("6a4034")
const FURNACE := Color("ff7a2a")
## Base pieces are modelled for a cell this many metres wide and walls this tall; `BasePieces` scales them to the
## tuned grid and wall height. Edge pieces run along x, centred on the edge; every piece stands on y = 0 (floor top).
const PIECE_SIZE := 3.0
## Meta on the airlock's door pivot; `BasePieces` slides it along x to open the door.
const DOOR_META := &"door"
## Width of the airlock's doorway, in model metres.
const DOOR_WIDTH := 1.3
## Meta key on spinning pivots (fans, rotors); its value is the pivot's speed as a multiple of the tuned
## fan speed. Each pivot spins about its own y axis.
const SPIN_META := &"spin"
## Meta key on the status-light meshes that blink while the machine runs.
const BLINK_META := &"blink"
## Local positions where steam rises from a running machine, per machine id.
const STEAM_VENTS := {
	"melter": [Vector3(-1.0, 3.1, -0.9)],
	"processor": [Vector3(0.0, 5.9, 0.0)],
	"power": [Vector3(0.0, 2.6, 0.0)],
	"sabatier": [Vector3(3.5, 6.65, 0.0)],
	"atmo_factory": [Vector3(0.0, 7.6, 0.0), Vector3(2.6, 3.9, -2.2), Vector3(-2.6, 3.9, -2.2)],
}
## Height of the launch pad's slab top above the ground at its centre; the hopper's legs stand on it.
const PAD_TOP := 0.3
## Height of the hopper's cabin floor above the ground at its centre, and the half-width of the cabin inside its walls.
const HOPPER_CABIN_FLOOR := 1.9
const HOPPER_CABIN_HALF := 1.0
## Half-width of the cabin to the outside of its walls, and the height of its roof above the floor.
const HOPPER_CABIN_OUTER := HOPPER_CABIN_HALF + 0.08
const HOPPER_CABIN_ROOF := 2.0
## Half-width of the doorway in the cabin's front (+z) wall, and how far the landing in front of it reaches out.
const HOPPER_DOOR_HALF := 0.5
const HOPPER_LANDING := 0.55
## Half-width of the ladder below the door and how far out from the front wall it stands.
const HOPPER_LADDER_HALF := 0.25
const HOPPER_LADDER_OUT := 0.5
## Where the four legs meet the pad, from the centre on each axis, and how thick their feet are.
const HOPPER_LEG_SPREAD := 1.5
const HOPPER_LEG_RADIUS := 0.24
const FAN_BLADES := 3
const FAN_PITCH := 0.35

static var _parts: Dictionary = {}
static var _materials: Dictionary = {}


## Builds a node with the model of machine `id`. When `override` is given every part uses it
## (the ghost) and casts no shadow.
static func build(id: String, override: Material = null) -> Node3D:
	if not _parts.has(id):
		_parts[id] = _make_parts(id)
	var root := Node3D.new()
	var pivots: Dictionary[String, Node3D] = {}
	for part: Dictionary in _parts[id]:
		var node := MeshInstance3D.new()
		node.mesh = part["mesh"]
		node.transform = part["transform"]
		if override != null:
			node.material_override = override
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			node.material_override = part["material"]
			if part.has("blink"):
				node.set_meta(BLINK_META, true)
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not part.has("group"):
			root.add_child(node)
			continue
		var group: String = part["group"]
		if not pivots.has(group):
			var pivot := Node3D.new()
			pivot.transform = part["pivot"]
			pivot.set_meta(part["meta"], part["meta_value"])
			root.add_child(pivot)
			pivots[group] = pivot
		node.transform = pivots[group].transform.affine_inverse() * node.transform
		pivots[group].add_child(node)
	return root


static func _make_parts(id: String) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	match id:
		"o2gen":
			_box(parts, Vector3(1.8, 0.5, 1.8), Vector3(0.0, -0.05, 0.0), ORANGE)
			_cyl(parts, 0.7, 0.7, 2.0, Vector3(0.0, 1.2, 0.0), WHITE)
			_cyl(parts, 0.25, 0.7, 0.5, Vector3(0.0, 2.45, 0.0), SHADE)
			_cyl(parts, 0.74, 0.74, 0.14, Vector3(0.0, 1.0, 0.0), ORANGE)
			_cyl(parts, 0.12, 0.12, 1.1, Vector3(0.3, 2.95, 0.0), GREY, 6)
			_box(parts, Vector3(0.32, 0.08, 0.32), Vector3(0.3, 3.52, 0.0), ORANGE)
			for side in [-1.0, 1.0]:
				_box(parts, Vector3(0.5, 0.14, 0.05), Vector3(0.0, 1.5, side * 0.71), CYAN, 1.5)
				_cyl(parts, 0.36, 0.36, 0.12, Vector3(side * 0.7, 1.55, 0.0), SHADE, 8, 0.0, Vector3(0.0, 0.0, 90.0))
				_fan(parts, Vector3(side * 0.78, 1.55, 0.0), Vector3(0.0, 0.0, 90.0), 0.3, "fan%d" % int(side), side)
			_cyl(parts, 0.2, 0.2, 1.3, Vector3(-0.55, 0.85, -0.55), SHADE, 6)
			_cyl(parts, 0.22, 0.22, 0.08, Vector3(-0.55, 1.2, -0.55), ORANGE, 6)
			_status(parts, Vector3(0.5, 2.05, 0.5))
		"heater":
			_box(parts, Vector3(1.8, 0.5, 1.8), Vector3(0.0, -0.05, 0.0), ORANGE)
			_box(parts, Vector3(1.7, 0.9, 1.4), Vector3(0.0, 0.65, 0.0), WHITE)
			_box(parts, Vector3(1.8, 0.1, 1.5), Vector3(0.0, 1.15, 0.0), ORANGE)
			_box(parts, Vector3(0.5, 0.35, 0.5), Vector3(-0.45, 1.38, 0.0), GREY)
			for side in [-1.0, 1.0]:
				_box(parts, Vector3(1.4, 0.65, 0.06), Vector3(0.0, 0.65, side * 0.71), DARK)
				for y in [0.42, 0.58, 0.74, 0.9]:
					_box(parts, Vector3(1.3, 0.07, 0.05), Vector3(0.0, y, side * 0.74), FLAME, 2.5)
			for i in 6:
				_box(parts, Vector3(0.05, 0.45, 1.1), Vector3(0.1 + 0.13 * i, 1.42, 0.0), SHADE)
				_box(parts, Vector3(0.07, 0.05, 1.1), Vector3(0.1 + 0.13 * i, 1.66, 0.0), FLAME, 1.8)
			_fan(parts, Vector3(-0.45, 1.58, 0.0), Vector3.ZERO, 0.2, "fan", 1.5)
			_status(parts, Vector3(-0.8, 1.25, 0.55))
		"melter":
			_box(parts, Vector3(2.8, 0.5, 2.8), Vector3(0.0, -0.05, 0.0), ORANGE)
			for k in 3:
				var a := float(k) / 3.0 * TAU
				_cyl(parts, 0.12, 0.12, 0.7, Vector3(sin(a) * 0.9, 0.55, cos(a) * 0.9), GREY, 6)
			_cyl(parts, 1.6, 1.0, 0.6, Vector3(0.0, 1.2, 0.0), WHITE, 10)
			_cyl(parts, 1.66, 1.66, 0.08, Vector3(0.0, 1.54, 0.0), ORANGE, 10)
			_cyl(parts, 1.4, 1.4, 0.05, Vector3(0.0, 1.5, 0.0), ICE_BLUE, 10, 0.7)
			_cyl(parts, 0.13, 0.13, 0.9, Vector3(1.5, 1.0, 0.0), ORANGE, 6, 0.0, Vector3(0.0, 0.0, 90.0))
			_cyl(parts, 0.13, 0.13, 0.9, Vector3(1.85, 0.55, 0.0), ORANGE, 6)
			_cyl(parts, 0.16, 0.2, 1.8, Vector3(-1.0, 2.1, -0.9), GREY, 6)
			_cyl(parts, 0.23, 0.23, 0.12, Vector3(-1.0, 3.0, -0.9), ORANGE, 6)
			_cyl(parts, 0.23, 0.23, 0.12, Vector3(-1.0, 2.4, -0.9), ORANGE, 6)
			_status(parts, Vector3(1.85, 1.05, 0.0))
		"mirror":
			_box(parts, Vector3(1.6, 0.5, 1.6), Vector3(0.0, -0.05, 0.0), ORANGE)
			_cyl(parts, 0.5, 0.5, 0.6, Vector3(0.0, 0.5, 0.0), WHITE)
			_cyl(parts, 0.12, 0.12, 3.4, Vector3(0.0, 2.2, 0.0), GREY, 6)
			_box(parts, Vector3(0.3, 0.3, 0.3), Vector3(0.0, 3.9, 0.0), ORANGE)
			_box(parts, Vector3(3.4, 0.08, 2.4), Vector3(0.0, 4.2, 0.0), ORANGE, 0.0, Vector3(35.0, 0.0, 0.0))
			var tilt := _basis(Vector3(35.0, 0.0, 0.0))
			for i in [-1.0, 1.0]:
				for j in [-1.0, 1.0]:
					var panel := BoxMesh.new()
					panel.size = Vector3(1.5, 0.1, 1.0)
					_push(parts, panel, Transform3D(tilt, Vector3(0.0, 4.24, 0.04) + tilt * Vector3(i * 0.79, 0.0, j * 0.53)),
						PANEL_SKY, 0.5)
			_box(parts, Vector3(0.6, 0.4, 0.3), Vector3(0.0, 3.75, -0.3), GREY)
			_box(parts, Vector3(0.4, 0.5, 0.4), Vector3(0.0, 3.55, 0.35), DARK)
			_status(parts, Vector3(0.0, 0.85, 0.42))
		"greenhouse":
			_box(parts, Vector3(5.4, 0.5, 4.0), Vector3(0.0, -0.05, 0.0), ORANGE)
			_box(parts, Vector3(4.4, 0.45, 2.6), Vector3(0.0, 0.45, 0.0), SOIL)
			for i in 5:
				for side in [-1.0, 1.0]:
					_cyl(parts, 0.0, 0.45, 0.9, Vector3(-1.8 + 0.9 * i, 1.0, side * 0.5), LEAF if i % 2 == 0 else SPROUT, 5, 0.15)
			_cyl(parts, 1.9, 1.9, 5.0, Vector3(0.0, 0.2, 0.0), GLASS, 8, 0.0, Vector3(0.0, 0.0, 90.0))
			for i in 5:
				_torus(parts, 1.86, 1.96, Vector3(-2.4 + 1.2 * i, 0.2, 0.0), ORANGE, Vector3(0.0, 0.0, 90.0))
			_box(parts, Vector3(0.1, 1.4, 1.0), Vector3(-2.52, 0.9, 0.0), SHADE)
			_box(parts, Vector3(0.12, 1.5, 0.12), Vector3(-2.54, 0.95, 0.55), ORANGE)
			_box(parts, Vector3(0.12, 1.5, 0.12), Vector3(-2.54, 0.95, -0.55), ORANGE)
			_fan(parts, Vector3(2.54, 1.15, 0.0), Vector3(0.0, 0.0, 90.0), 0.3, "fan")
			_status(parts, Vector3(2.55, 0.3, 1.6))
		"processor":
			_box(parts, Vector3(2.6, 0.5, 2.6), Vector3(0.0, -0.05, 0.0), ORANGE)
			_cyl(parts, 0.6, 0.85, 3.6, Vector3(0.0, 2.0, 0.0), WHITE)
			_cyl(parts, 0.84, 0.84, 0.2, Vector3(0.0, 0.9, 0.0), SULFUR, 8, 0.4)
			_cyl(parts, 0.72, 0.72, 0.2, Vector3(0.0, 2.2, 0.0), SULFUR, 8, 0.4)
			_torus(parts, 1.05, 1.3, Vector3(0.0, 3.0, 0.0), ORANGE)
			_box(parts, Vector3(2.2, 0.05, 0.2), Vector3(0.0, 3.0, 0.0), DARK)
			_box(parts, Vector3(0.2, 0.05, 2.2), Vector3(0.0, 3.0, 0.0), DARK)
			_tag(parts, 2, "rotor", Transform3D(Basis(), Vector3(0.0, 3.0, 0.0)), SPIN_META, 0.5)
			for k in 4:
				var a := (float(k) + 0.5) / 4.0 * TAU
				for y in [1.3, 1.6, 1.9]:
					var r: float = 0.85 - 0.25 * (y - 0.2) / 3.6 + 0.02
					_box(parts, Vector3(0.4, 0.05, 0.08), Vector3(cos(a) * r, y, -sin(a) * r), DARK, 0.0,
						Vector3(0.0, rad_to_deg(a) + 90.0, 0.0))
			_status(parts, Vector3(0.0, 4.05, 0.56))
			_cyl(parts, 0.55, 0.55, 0.5, Vector3(0.0, 4.05, 0.0), SHADE)
			_cyl(parts, 0.28, 0.28, 1.5, Vector3(0.0, 5.0, 0.0), GREY, 6)
			_cyl(parts, 0.34, 0.34, 0.1, Vector3(0.0, 5.8, 0.0), ORANGE, 6)
			_box(parts, Vector3(0.5, 0.9, 0.5), Vector3(-0.95, 0.65, 0.0), ORANGE)
		"atmo_factory":
			_box(parts, Vector3(7.6, 0.5, 7.6), Vector3(0.0, -0.05, 0.0), ORANGE)
			_box(parts, Vector3(7.0, 0.12, 7.0), Vector3(0.0, 0.25, 0.0), GREY)
			_cyl(parts, 1.3, 1.9, 7.0, Vector3(0.0, 3.8, 0.0), WHITE, 12)
			for y: float in [1.6, 3.4]:
				_cyl(parts, 1.86 - (y - 0.3) * 0.086, 1.86 - (y - 0.3) * 0.086, 0.24, Vector3(0.0, y, 0.0), SULFUR, 12, 0.4)
			for y: float in [5.2, 6.6]:
				_torus(parts, 1.35 + (7.3 - y) * 0.086, 1.55 + (7.3 - y) * 0.086, Vector3(0.0, y, 0.0), ORANGE)
			_torus(parts, 1.6, 1.85, Vector3(0.0, 7.35, 0.0), ORANGE)
			_box(parts, Vector3(3.2, 0.06, 0.24), Vector3(0.0, 7.35, 0.0), DARK)
			_box(parts, Vector3(0.24, 0.06, 3.2), Vector3(0.0, 7.35, 0.0), DARK)
			_tag(parts, 2, "rotor", Transform3D(Basis(), Vector3(0.0, 7.35, 0.0)), SPIN_META, 0.4)
			for sx: float in [-1.0, 1.0]:
				_cyl(parts, 0.95, 0.95, 3.2, Vector3(sx * 2.6, 1.95, -2.2), WHITE, 10)
				_cyl(parts, 0.4, 0.95, 0.4, Vector3(sx * 2.6, 3.75, -2.2), SHADE, 10)
				_cyl(parts, 0.97, 0.97, 0.3, Vector3(sx * 2.6, 2.4, -2.2), CYAN, 10, 0.5)
				_cyl(parts, 0.16, 0.16, 1.6, Vector3(sx * 1.55, 1.3, -1.3), GREY, 6, 0.0, Vector3(0.0, sx * 40.0, 90.0))
				_box(parts, Vector3(1.9, 2.2, 1.0), Vector3(sx * 2.6, 1.3, 2.4), SHADE)
				_fan(parts, Vector3(sx * 2.6, 1.4, 2.92), Vector3(90.0, 0.0, 0.0), 0.75, "fan_%d" % int(sx + 1.0))
			_status(parts, Vector3(0.0, 1.0, 2.0))
		"seeder":
			_box(parts, Vector3(1.8, 0.4, 1.8), Vector3(0.0, -0.1, 0.0), ORANGE)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_cyl(parts, 0.06, 0.06, 1.5, Vector3(sx * 0.6, 0.95, sz * 0.6), GREY, 5)
			_cyl(parts, 0.9, 0.2, 1.1, Vector3(0.0, 2.1, 0.0), WHITE)
			_cyl(parts, 0.95, 0.95, 0.08, Vector3(0.0, 2.68, 0.0), ORANGE)
			_cyl(parts, 0.85, 0.85, 0.04, Vector3(0.0, 2.64, 0.0), LIME, 8, 0.8)
			_cyl(parts, 0.09, 0.09, 0.7, Vector3(0.2, 1.22, 0.0), DARK, 5, 0.0, Vector3(0.0, 0.0, 31.0))
			_cyl(parts, 0.04, 0.05, 1.4, Vector3(0.0, 3.42, 0.0), GREY, 5)
			_box(parts, Vector3(0.9, 0.05, 0.05), Vector3(0.0, 3.85, 0.0), ORANGE)
			for side in [-1.0, 1.0]:
				_cyl(parts, 0.03, 0.07, 0.16, Vector3(side * 0.45, 3.77, 0.0), DARK, 5)
			_status(parts, Vector3(0.0, 4.16, 0.0))
		"nursery":
			_box(parts, Vector3(3.4, 1.2, 2.2), Vector3(0.0, 0.3, 0.0), SHADE)
			_box(parts, Vector3(3.5, 0.1, 2.3), Vector3(0.0, 0.95, 0.0), ORANGE)
			_box(parts, Vector3(3.1, 0.12, 1.9), Vector3(0.0, 1.0, 0.0), SOIL)
			for i in 4:
				for j in 2:
					var height := 1.0 + 0.25 * float((i * 3 + j) % 3)
					var at := Vector3(-1.2 + 0.8 * i, 1.0, -0.5 + 1.0 * j)
					_cyl(parts, 0.035, 0.035, height, at + Vector3(0.0, height * 0.5, 0.0), STICK, 4)
					_cyl(parts, 0.0, 0.3, 0.45, at + Vector3(0.0, height + 0.15, 0.0), SPROUT, 5, 0.2)
					_tag(parts, 2, "sapling%d" % (i * 2 + j), Transform3D(Basis(), at), SAPLING_META, true)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_cyl(parts, 0.04, 0.04, 2.1, Vector3(sx * 1.55, 2.05, sz * 0.95), GREY, 4)
				_box(parts, Vector3(3.2, 0.06, 0.08), Vector3(0.0, 3.1, sx * 0.95), ORANGE)
				_box(parts, Vector3(0.06, 0.06, 2.0), Vector3(sx * 1.55, 3.1, 0.0), ORANGE)
				_box(parts, Vector3(3.0, 0.04, 0.12), Vector3(0.0, 3.06, sx * 0.5), GROW_PINK, 1.6)
			_status(parts, Vector3(1.72, 0.6, 0.8))
		"co2x":
			_box(parts, Vector3(1.6, 0.4, 1.6), Vector3(0.0, -0.05, 0.0), ORANGE)
			_box(parts, Vector3(1.3, 1.1, 1.1), Vector3(0.0, 0.7, 0.0), WHITE)
			_box(parts, Vector3(1.36, 0.1, 1.16), Vector3(0.0, 1.0, 0.0), ORANGE)
			_cyl(parts, 0.5, 0.5, 0.25, Vector3(0.0, 1.38, 0.0), SHADE, 10)
			_fan(parts, Vector3(0.0, 1.53, 0.0), Vector3.ZERO, 0.42, "fan", 1.2)
			for side in [-1.0, 1.0]:
				for y in [0.45, 0.6, 0.75]:
					_box(parts, Vector3(0.9, 0.06, 0.04), Vector3(0.0, y, side * 0.56), DARK)
				_cyl(parts, 0.22, 0.22, 0.9, Vector3(side * 0.82, 0.6, -0.2), GREY, 8)
				_cyl(parts, 0.23, 0.23, 0.1, Vector3(side * 0.82, 0.75, -0.2), CYAN, 8, 1.2)
			_status(parts, Vector3(0.45, 1.3, 0.45))
		"power":
			_box(parts, Vector3(3.2, 0.5, 3.2), Vector3(0.0, -0.05, 0.0), ORANGE)
			_cyl(parts, 1.1, 1.2, 1.5, Vector3(0.0, 0.95, 0.0), WHITE, 10)
			_cyl(parts, 1.24, 1.24, 0.14, Vector3(0.0, 0.7, 0.0), ORANGE, 10)
			_cyl(parts, 0.55, 1.1, 0.45, Vector3(0.0, 1.92, 0.0), SHADE, 10)
			_cyl(parts, 0.3, 0.3, 0.35, Vector3(0.0, 2.3, 0.0), GREY, 6)
			_cyl(parts, 0.36, 0.36, 0.08, Vector3(0.0, 2.5, 0.0), ORANGE, 6)
			for k in 8:
				var a := float(k) / 8.0 * TAU
				_box(parts, Vector3(0.7, 1.1, 0.06), Vector3(cos(a) * 1.5, 0.95, -sin(a) * 1.5), DARK, 0.0,
					Vector3(0.0, rad_to_deg(a), 0.0))
				_box(parts, Vector3(0.7, 0.06, 0.1), Vector3(cos(a) * 1.5, 1.53, -sin(a) * 1.5), ORANGE, 0.0,
					Vector3(0.0, rad_to_deg(a), 0.0))
			for k in 4:
				var a := (float(k) + 0.5) / 4.0 * TAU
				_box(parts, Vector3(0.06, 0.12, 0.4), Vector3(cos(a) * 1.13, 1.2, -sin(a) * 1.13), CYAN, 1.5,
					Vector3(0.0, rad_to_deg(a), 0.0))
			_cyl(parts, 1.13, 1.13, 0.08, Vector3(0.0, 1.45, 0.0), ORANGE, 10)
			for side in [-1.0, 1.0]:
				_box(parts, Vector3(0.5, 0.12, 0.3), Vector3(side * 1.75, 0.9, 0.0), GREY)
				_box(parts, Vector3(0.06, 1.5, 2.4), Vector3(side * 2.05, 1.55, 0.0), DARK)
				for k in 5:
					_box(parts, Vector3(0.1, 1.5, 0.05), Vector3(side * 2.05, 1.55, -1.0 + 0.5 * k), SHADE)
			_status(parts, Vector3(0.6, 1.95, 0.5))
		"solar":
			_box(parts, Vector3(0.7, 0.3, 0.7), Vector3(0.0, 0.05, 0.0), ORANGE)
			_cyl(parts, 0.1, 0.12, 1.3, Vector3(0.0, 0.8, 0.0), GREY, 6)
			_box(parts, Vector3(0.5, 0.1, 0.2), Vector3(0.0, 1.45, 0.0), DARK)
			_box(parts, Vector3(2.3, 0.08, 1.6), Vector3(0.0, 1.55, 0.0), DARK, 0.0, Vector3(-30.0, 0.0, 0.0))
			_box(parts, Vector3(2.18, 0.05, 1.48), Vector3(0.0, 1.6, -0.03), SOLAR_BLUE, 0.15, Vector3(-30.0, 0.0, 0.0))
			for k in 3:
				_box(parts, Vector3(0.03, 0.06, 1.5), Vector3(-0.55 + 0.55 * k, 1.61, -0.03), PANEL_SKY, 0.0,
					Vector3(-30.0, 0.0, 0.0))
		"battery":
			_box(parts, Vector3(1.5, 0.14, 1.1), Vector3(0.0, 0.07, 0.0), DARK)
			_box(parts, Vector3(1.36, 1.0, 0.96), Vector3(0.0, 0.64, 0.0), WHITE)
			for y in [0.34, 0.94]:
				_box(parts, Vector3(1.4, 0.12, 1.0), Vector3(0.0, y, 0.0), ORANGE)
			_box(parts, Vector3(0.5, 0.14, 0.04), Vector3(0.0, 0.64, 0.49), CYAN, 1.6)
			for x in [-0.4, 0.4]:
				_cyl(parts, 0.08, 0.08, 0.14, Vector3(x, 1.2, 0.0), GREY, 6)
			_status(parts, Vector3(0.45, 1.2, 0.3))
		"pole":
			_box(parts, Vector3(0.5, 0.2, 0.5), Vector3(0.0, 0.05, 0.0), GREY)
			_cyl(parts, 0.07, 0.09, 4.0, Vector3(0.0, 2.1, 0.0), SHADE, 6)
			_box(parts, Vector3(1.0, 0.08, 0.08), Vector3(0.0, 3.7, 0.0), DARK)
			for x in [-0.45, 0.45]:
				_cyl(parts, 0.05, 0.05, 0.2, Vector3(x, 3.82, 0.0), WHITE, 6)
			_cyl(parts, 0.15, 0.13, 0.25, Vector3(0.0, 4.2, 0.0), ORANGE, 8, 0.6)
		"sabatier":
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_box(parts, Vector3(0.7, 0.3, 0.7), Vector3(sx * 3.5, 0.05, sz * 3.5), ORANGE)
					_cyl(parts, 0.14, 0.14, 2.9, Vector3(sx * 3.5, 1.5, sz * 3.5), GREY, 6)
			for side in [-1.0, 1.0]:
				_box(parts, Vector3(7.4, 0.3, 0.5), Vector3(0.0, 3.05, side * 3.5), WHITE)
				_box(parts, Vector3(0.5, 0.3, 7.4), Vector3(side * 3.5, 3.05, 0.0), WHITE)
				_cyl(parts, 0.7, 0.7, 4.6, Vector3(0.0, 3.9, side * 3.5), WHITE, 8, 0.0, Vector3(90.0, 0.0, 90.0))
				_cyl(parts, 0.4, 0.7, 0.3, Vector3(2.45, 3.9, side * 3.5), SHADE, 8, 0.0, Vector3(0.0, 0.0, -90.0))
				_cyl(parts, 0.4, 0.7, 0.3, Vector3(-2.45, 3.9, side * 3.5), SHADE, 8, 0.0, Vector3(0.0, 0.0, 90.0))
				for x in [-1.4, 1.4]:
					_cyl(parts, 0.74, 0.74, 0.14, Vector3(x, 3.9, side * 3.5), ORANGE, 8, 0.0, Vector3(0.0, 0.0, 90.0))
				_box(parts, Vector3(0.9, 0.1, 0.05), Vector3(0.0, 3.9, side * 4.21), ICE_BLUE, 1.2)
			_cyl(parts, 0.55, 0.55, 2.2, Vector3(3.5, 4.3, 0.0), WHITE, 8)
			_cyl(parts, 0.2, 0.55, 0.3, Vector3(3.5, 5.55, 0.0), ORANGE, 8)
			_cyl(parts, 0.1, 0.1, 1.0, Vector3(3.5, 6.1, 0.0), GREY, 5)
			_cyl(parts, 0.12, 0.12, 1.9, Vector3(0.0, 2.75, 0.0), GREY, 6)
			_cyl(parts, 0.3, 0.3, 0.3, Vector3(0.0, 1.8, 0.0), ORANGE, 6)
			_cyl(parts, 0.09, 0.09, 7.0, Vector3(0.0, 3.6, 0.0), GREY, 5, 0.0, Vector3(90.0, 0.0, 0.0))
			_cyl(parts, 0.09, 0.09, 3.5, Vector3(1.75, 3.6, 0.0), GREY, 5, 0.0, Vector3(0.0, 0.0, 90.0))
			_box(parts, Vector3(0.36, 0.36, 0.36), Vector3(0.0, 3.6, 0.0), ORANGE)
			_fan(parts, Vector3(0.0, 2.3, 0.0), Vector3.ZERO, 0.4, "pump", 0.8)
			_status(parts, Vector3(0.0, 3.85, 0.0))
		"crate":
			_box(parts, Vector3(1.7, 0.12, 1.3), Vector3(0.0, 0.06, 0.0), DARK)
			_box(parts, Vector3(1.6, 0.9, 1.2), Vector3(0.0, 0.57, 0.0), WHITE)
			_box(parts, Vector3(1.62, 0.08, 1.22), Vector3(0.0, 0.55, 0.0), SHADE)
			_box(parts, Vector3(1.7, 0.12, 1.3), Vector3(0.0, 1.08, 0.0), ORANGE)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_box(parts, Vector3(0.1, 0.95, 0.1), Vector3(sx * 0.8, 0.57, sz * 0.6), ORANGE)
				_box(parts, Vector3(0.06, 0.08, 0.4), Vector3(sx * 0.83, 0.82, 0.0), GREY)
				_box(parts, Vector3(0.12, 0.16, 0.05), Vector3(sx * 0.3, 1.0, 0.62), GREY)
			_box(parts, Vector3(0.42, 0.16, 0.04), Vector3(0.0, 0.76, 0.62), CYAN, 1.2)
		"launch_pad":
			_box(parts, Vector3(6.0, PAD_TOP + 1.0, 6.0), Vector3(0.0, (PAD_TOP - 1.0) * 0.5, 0.0), SHADE)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(5.4, 0.02, 0.22), Vector3(0.0, PAD_TOP + 0.01, side * 2.6), ORANGE)
				_box(parts, Vector3(0.22, 0.02, 5.4), Vector3(side * 2.6, PAD_TOP + 0.01, 0.0), ORANGE)
				for sz: float in [-1.0, 1.0]:
					_cyl(parts, 0.09, 0.11, 0.3, Vector3(side * 2.75, PAD_TOP + 0.15, sz * 2.75), GREY, 6)
					_cyl(parts, 0.1, 0.1, 0.12, Vector3(side * 2.75, PAD_TOP + 0.36, sz * 2.75), FLAME, 6, 2.5)
			_torus(parts, 1.5, 1.7, Vector3(0.0, PAD_TOP - 0.09, 0.0), ORANGE)
			_box(parts, Vector3(1.4, 0.02, 0.2), Vector3(0.0, PAD_TOP + 0.01, 0.0), DARK)
			_box(parts, Vector3(0.2, 0.02, 1.4), Vector3(0.0, PAD_TOP + 0.01, 0.0), DARK)
		"hopper":
			var f := HOPPER_CABIN_FLOOR
			var w := HOPPER_CABIN_OUTER
			var door := HOPPER_DOOR_HALF
			var ladder := w + HOPPER_LADDER_OUT
			_cyl(parts, 0.32, 0.6, 0.6, Vector3(0.0, PAD_TOP + 0.5, 0.0), DARK, 10)
			_cyl(parts, 0.85, 0.95, f - PAD_TOP - 0.75, Vector3(0.0, (f + PAD_TOP + 0.75) * 0.5, 0.0), WHITE, 8)
			_cyl(parts, 0.97, 0.97, 0.14, Vector3(0.0, PAD_TOP + 1.0, 0.0), ORANGE, 8)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					_cyl(parts, 0.06, 0.06, 1.5, Vector3(sx * 1.15, PAD_TOP + 0.75, sz * 1.15), GREY, 6, 0.0,
						Vector3(-sz * 30.0, 0.0, sx * 30.0))
					_cyl(parts, 0.22, HOPPER_LEG_RADIUS, 0.08, Vector3(sx * HOPPER_LEG_SPREAD, PAD_TOP + 0.04,
						sz * HOPPER_LEG_SPREAD), ORANGE, 8)
			_box(parts, Vector3(2.0 * w, 0.12, 2.0 * w), Vector3(0.0, f - 0.06, 0.0), SHADE)
			_box(parts, Vector3(2.0 * w, 0.14, 2.0 * w), Vector3(0.0, f + 0.05, 0.0), ORANGE)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(0.08, 2.0, 2.0 * w), Vector3(side * (w - 0.04), f + 1.0, 0.0), WHITE)
			_box(parts, Vector3(2.0 * w, 2.0, 0.08), Vector3(0.0, f + 1.0, -(w - 0.04)), WHITE)
			for sx: float in [-1.0, 1.0]:
				_box(parts, Vector3(w - door, 2.0, 0.08), Vector3(sx * (w + door) * 0.5, f + 1.0, w - 0.04), WHITE)
			_box(parts, Vector3(2.0 * door, 0.3, 0.08), Vector3(0.0, f + 1.85, w - 0.04), WHITE)
			_box(parts, Vector3(2.0 * door - 0.06, 0.05, 0.8), Vector3(0.0, f + 2.02, w + 0.36), ORANGE, 0.0,
				Vector3(-14.0, 0.0, 0.0))
			_box(parts, Vector3(1.0, 0.5, 0.12), Vector3(0.0, f + 1.25, -(w - 0.04)), CYAN, 0.6)
			_box(parts, Vector3(0.12, 0.45, 0.8), Vector3(w - 0.04, f + 1.25, 0.0), CYAN, 0.6)
			_box(parts, Vector3(2.0 * w + 0.04, 0.14, 2.0 * w + 0.04), Vector3(0.0, f + 2.0, 0.0), ORANGE)
			_cyl(parts, 0.35, w * 1.25, 0.45, Vector3(0.0, f + 2.3, 0.0), WHITE, 8, 0.0, Vector3(0.0, 22.5, 0.0))
			_cyl(parts, 0.06, 0.06, 0.5, Vector3(0.3, f + 2.75, 0.0), GREY, 6)
			_box(parts, Vector3(1.2, 0.04, 0.3), Vector3(0.0, f + 1.9, 0.0), WINDOW_WARM, 1.5)
			_box(parts, Vector3(1.2, 0.6, 0.4), Vector3(0.0, f + 0.6, -(w - 0.28)), GREY)
			_box(parts, Vector3(0.9, 0.04, 0.3), Vector3(0.0, f + 0.92, -(w - 0.3)), CYAN, 1.2, Vector3(-30.0, 0.0, 0.0))
			_box(parts, Vector3(2.0 * door, 0.06, HOPPER_LANDING - 0.05), Vector3(0.0, f - 0.03, w + (HOPPER_LANDING + 0.05) * 0.5), GREY)
			for sx: float in [-1.0, 1.0]:
				_box(parts, Vector3(0.05, f - PAD_TOP, 0.05), Vector3(sx * HOPPER_LADDER_HALF, (f + PAD_TOP) * 0.5, ladder), GREY)
			for i in 5:
				_box(parts, Vector3(2.0 * HOPPER_LADDER_HALF, 0.04, 0.04), Vector3(0.0, PAD_TOP + 0.3 * (i + 1), ladder), GREY)
		"foundation":
			var c := PIECE_SIZE
			_box(parts, Vector3(c, 1.2, c), Vector3(0.0, -0.6, 0.0), SHADE)
			_box(parts, Vector3(c - 0.3, 0.04, c - 0.3), Vector3(0.0, 0.02, 0.0), GREY)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(c + 0.02, 0.12, 0.12), Vector3(0.0, -0.1, side * c * 0.5), ORANGE)
				_box(parts, Vector3(0.12, 0.12, c + 0.02), Vector3(side * c * 0.5, -0.1, 0.0), ORANGE)
		"wall":
			var c := PIECE_SIZE
			_box(parts, Vector3(c, c, 0.2), Vector3(0.0, c * 0.5, 0.0), WHITE)
			_box(parts, Vector3(c, 0.16, 0.26), Vector3(0.0, 0.08, 0.0), ORANGE)
			_box(parts, Vector3(c, 0.16, 0.26), Vector3(0.0, c - 0.08, 0.0), ORANGE)
			_box(parts, Vector3(c - 0.6, 0.06, 0.22), Vector3(0.0, c * 0.5, 0.0), SHADE)
			for x: float in [-c * 0.5, c * 0.5]:
				_box(parts, Vector3(0.24, c, 0.26), Vector3(x, c * 0.5, 0.0), ORANGE)
		"window_wall":
			var c := PIECE_SIZE
			_box(parts, Vector3(c, 0.9, 0.2), Vector3(0.0, 0.45, 0.0), WHITE)
			_box(parts, Vector3(c, 0.6, 0.2), Vector3(0.0, c - 0.3, 0.0), WHITE)
			for x: float in [-c * 0.5 + 0.2, c * 0.5 - 0.2]:
				_box(parts, Vector3(0.4, c - 1.5, 0.2), Vector3(x, 1.65, 0.0), WHITE)
			_box(parts, Vector3(0.08, c - 1.5, 0.22), Vector3(0.0, 1.65, 0.0), GREY)
			_box(parts, Vector3(c, 0.16, 0.26), Vector3(0.0, 0.08, 0.0), ORANGE)
			_box(parts, Vector3(c, 0.16, 0.26), Vector3(0.0, c - 0.08, 0.0), ORANGE)
			for x: float in [-c * 0.5, c * 0.5]:
				_box(parts, Vector3(0.24, c, 0.26), Vector3(x, c * 0.5, 0.0), ORANGE)
			_box(parts, Vector3(c - 0.8, c - 1.5, 0.06), Vector3(0.0, 1.65, 0.0), GLASS)
		"roof":
			var c := PIECE_SIZE
			_box(parts, Vector3(c, 0.16, c), Vector3(0.0, c + 0.08, 0.0), WHITE)
			_box(parts, Vector3(c - 0.4, 0.05, c - 0.4), Vector3(0.0, c + 0.18, 0.0), SHADE)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(c, 0.08, 0.1), Vector3(0.0, c + 0.2, side * (c * 0.5 - 0.05)), ORANGE)
			_box(parts, Vector3(0.8, 0.04, 0.8), Vector3(0.0, c - 0.02, 0.0), WINDOW_WARM, 2.0)
		"airlock":
			var c := PIECE_SIZE
			var side_w := (c - DOOR_WIDTH) * 0.5
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(side_w, c, 0.3), Vector3(side * (DOOR_WIDTH + side_w) * 0.5, c * 0.5, 0.0), WHITE)
				_box(parts, Vector3(0.14, 2.3, 0.36), Vector3(side * (DOOR_WIDTH * 0.5 + 0.07), 1.15, 0.0), ORANGE)
				_box(parts, Vector3(0.24, c, 0.3), Vector3(side * c * 0.5, c * 0.5, 0.0), ORANGE)
			_box(parts, Vector3(DOOR_WIDTH, c - 2.3, 0.3), Vector3(0.0, 2.3 + (c - 2.3) * 0.5, 0.0), WHITE)
			_box(parts, Vector3(DOOR_WIDTH + 0.28, 0.14, 0.36), Vector3(0.0, 2.37, 0.0), ORANGE)
			_box(parts, Vector3(0.5, 0.1, 0.06), Vector3(0.0, 2.65, 0.17), CYAN, 1.5)
			_box(parts, Vector3(0.5, 0.1, 0.06), Vector3(0.0, 2.65, -0.17), CYAN, 1.5)
			_box(parts, Vector3(DOOR_WIDTH, 0.12, 0.32), Vector3(0.0, 0.06, 0.0), ORANGE)
			_box(parts, Vector3(DOOR_WIDTH - 0.02, 2.2, 0.12), Vector3(0.0, 1.22, 0.0), GREY)
			_box(parts, Vector3(DOOR_WIDTH - 0.3, 0.12, 0.14), Vector3(0.0, 1.5, 0.0), ORANGE)
			_box(parts, Vector3(0.3, 0.7, 0.14), Vector3(0.0, 1.0, 0.0), DARK)
			_tag(parts, 3, "door", Transform3D.IDENTITY, DOOR_META, true)
		"fabricator":
			_box(parts, Vector3(1.5, 0.1, 0.9), Vector3(0.0, 0.05, 0.0), GREY)
			_box(parts, Vector3(1.4, 0.8, 0.8), Vector3(0.0, 0.5, 0.0), WHITE)
			_box(parts, Vector3(1.5, 0.08, 0.9), Vector3(0.0, 0.94, 0.0), ORANGE)
			_box(parts, Vector3(0.8, 0.05, 0.5), Vector3(0.0, 1.0, 0.05), DARK)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(0.14, 1.0, 0.3), Vector3(side * 0.6, 1.48, -0.2), WHITE)
				_box(parts, Vector3(0.5, 0.04, 0.02), Vector3(side * 0.33, 0.62, 0.41), DARK)
			_box(parts, Vector3(1.4, 0.18, 0.36), Vector3(0.0, 2.04, -0.17), ORANGE)
			_box(parts, Vector3(0.12, 0.35, 0.12), Vector3(0.0, 1.78, 0.0), DARK)
			_box(parts, Vector3(0.5, 0.14, 0.36), Vector3(0.0, 1.55, 0.02), SHADE)
			_box(parts, Vector3(0.9, 0.04, 0.08), Vector3(0.0, 1.93, 0.02), WINDOW_WARM, 2.0)
		"smelter":
			_box(parts, Vector3(1.4, 0.1, 1.0), Vector3(0.0, 0.05, 0.0), GREY)
			_box(parts, Vector3(1.3, 0.85, 0.9), Vector3(0.0, 0.52, 0.0), BRICK)
			_box(parts, Vector3(1.4, 0.1, 1.0), Vector3(0.0, 0.99, 0.0), ORANGE)
			_box(parts, Vector3(1.0, 0.3, 0.7), Vector3(0.0, 1.19, -0.08), SHADE)
			_box(parts, Vector3(0.24, 0.9, 0.24), Vector3(0.35, 1.75, -0.2), DARK)
			_box(parts, Vector3(0.3, 0.06, 0.3), Vector3(0.35, 2.2, -0.2), ORANGE)
			_box(parts, Vector3(0.7, 0.4, 0.04), Vector3(0.0, 0.55, 0.45), DARK)
			_box(parts, Vector3(0.56, 0.28, 0.04), Vector3(0.0, 0.55, 0.47), FURNACE, 3.0)
			_box(parts, Vector3(0.9, 0.05, 0.2), Vector3(0.0, 0.33, 0.52), GREY)
		"printer":
			_box(parts, Vector3(1.3, 0.1, 0.9), Vector3(0.0, 0.05, 0.0), GREY)
			_box(parts, Vector3(1.2, 0.6, 0.8), Vector3(0.0, 0.4, 0.0), WHITE)
			_box(parts, Vector3(1.2, 0.08, 0.8), Vector3(0.0, 0.74, 0.0), ORANGE)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(0.1, 0.8, 0.7), Vector3(side * 0.55, 1.18, 0.0), WHITE)
			_box(parts, Vector3(1.2, 0.14, 0.8), Vector3(0.0, 1.62, 0.0), SHADE)
			_box(parts, Vector3(1.0, 0.04, 0.6), Vector3(0.0, 0.8, 0.0), DARK)
			_box(parts, Vector3(0.9, 0.06, 0.08), Vector3(0.0, 1.35, 0.0), GREY)
			_box(parts, Vector3(0.2, 0.2, 0.2), Vector3(0.12, 1.25, 0.0), ORANGE)
			_cyl(parts, 0.02, 0.05, 0.14, Vector3(0.12, 1.09, 0.0), DARK, 6)
			_box(parts, Vector3(0.36, 0.05, 0.24), Vector3(0.12, 0.85, 0.0), LIME, 0.8)
			_cyl(parts, 0.14, 0.14, 0.5, Vector3(-0.4, 1.95, -0.2), LIME, 8, 0.5)
			_cyl(parts, 0.15, 0.15, 0.06, Vector3(-0.4, 2.2, -0.2), GREY, 8)
			_box(parts, Vector3(0.7, 0.05, 0.03), Vector3(0.0, 0.5, 0.41), CYAN, 1.5)
		"bioreactor":
			_box(parts, Vector3(1.4, 0.14, 1.2), Vector3(0.0, 0.07, 0.0), GREY)
			_cyl(parts, 0.5, 0.5, 0.12, Vector3(-0.15, 0.2, 0.0), ORANGE, 12)
			_cyl(parts, 0.4, 0.4, 1.5, Vector3(-0.15, 1.0, 0.0), ALGAE, 12, 0.6)
			_cyl(parts, 0.47, 0.47, 1.7, Vector3(-0.15, 1.05, 0.0), GLASS, 12)
			_cyl(parts, 0.5, 0.5, 0.12, Vector3(-0.15, 1.95, 0.0), ORANGE, 12)
			_cyl(parts, 0.2, 0.3, 0.2, Vector3(-0.15, 2.1, 0.0), GREY, 8)
			for y: float in [0.6, 1.0, 1.4]:
				_cyl(parts, 0.06, 0.06, 0.06, Vector3(-0.05, y, 0.3), Color(ALGAE.lightened(0.5), 0.9), 6, 1.0)
			_box(parts, Vector3(0.4, 0.8, 0.5), Vector3(0.48, 0.54, 0.1), WHITE)
			_box(parts, Vector3(0.3, 0.12, 0.03), Vector3(0.48, 0.75, 0.36), CYAN, 1.5)
			_cyl(parts, 0.05, 0.05, 1.5, Vector3(0.48, 1.6, -0.2), DARK, 6, 0.0, Vector3(0.0, 0.0, 0.0))
			_cyl(parts, 0.05, 0.05, 0.6, Vector3(0.2, 2.3, -0.2), DARK, 6, 0.0, Vector3(0.0, 0.0, 90.0))
			_cyl(parts, 0.05, 0.05, 0.55, Vector3(0.3, 0.3, 0.25), LIME, 6, 0.4, Vector3(0.0, 0.0, 90.0))
		"assembler":
			_box(parts, Vector3(1.5, 0.1, 0.9), Vector3(0.0, 0.05, 0.0), GREY)
			_box(parts, Vector3(1.4, 0.7, 0.8), Vector3(0.0, 0.45, 0.0), WHITE)
			_box(parts, Vector3(1.3, 0.05, 0.7), Vector3(0.0, 0.82, 0.0), DARK)
			_box(parts, Vector3(1.0, 0.06, 0.03), Vector3(0.0, 0.6, 0.41), CYAN, 1.5)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(0.12, 1.5, 0.14), Vector3(side * 0.7, 1.55, -0.3), WHITE)
			_box(parts, Vector3(1.6, 0.14, 0.2), Vector3(0.0, 2.33, -0.3), ORANGE)
			_box(parts, Vector3(0.3, 0.24, 0.3), Vector3(0.25, 2.2, -0.2), SHADE)
			_box(parts, Vector3(0.1, 0.6, 0.1), Vector3(0.25, 1.9, -0.05), DARK, 0.0, Vector3(-28.6, 0.0, 0.0))
			_box(parts, Vector3(0.08, 0.5, 0.08), Vector3(0.25, 1.45, 0.12), DARK, 0.0, Vector3(20.0, 0.0, 0.0))
			_box(parts, Vector3(0.22, 0.06, 0.14), Vector3(0.25, 1.2, 0.05), ORANGE)
			_box(parts, Vector3(0.3, 0.12, 0.25), Vector3(0.25, 0.9, 0.05), SHADE)
		"storage_locker":
			_box(parts, Vector3(1.5, 0.1, 0.7), Vector3(0.0, 0.05, 0.0), GREY)
			_box(parts, Vector3(1.4, 1.95, 0.6), Vector3(0.0, 1.075, 0.0), WHITE)
			_box(parts, Vector3(1.5, 0.1, 0.7), Vector3(0.0, 2.1, 0.0), ORANGE)
			_box(parts, Vector3(1.42, 0.1, 0.62), Vector3(0.0, 0.45, 0.0), ORANGE)
			_box(parts, Vector3(0.03, 1.8, 0.02), Vector3(0.0, 1.1, 0.31), DARK)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(0.05, 0.32, 0.06), Vector3(side * 0.1, 1.15, 0.33), ORANGE)
				for y: float in [1.72, 1.82]:
					_box(parts, Vector3(0.4, 0.04, 0.02), Vector3(side * 0.38, y, 0.31), DARK)
			_box(parts, Vector3(0.26, 0.16, 0.02), Vector3(0.4, 1.35, 0.31), CYAN, 1.0)
		"terminal":
			_box(parts, Vector3(1.3, 0.95, 0.7), Vector3(0.0, 0.475, 0.0), GREY)
			_box(parts, Vector3(1.4, 0.08, 0.8), Vector3(0.0, 0.99, 0.0), ORANGE)
			_box(parts, Vector3(0.7, 0.04, 0.22), Vector3(0.0, 1.05, 0.2), DARK)
			_box(parts, Vector3(0.12, 0.5, 0.12), Vector3(0.0, 1.28, -0.15), DARK)
			_box(parts, Vector3(1.0, 0.65, 0.08), Vector3(0.0, 1.65, -0.1), DARK, 0.0, Vector3(-18.0, 0.0, 0.0))
			_box(parts, Vector3(0.88, 0.52, 0.03), Vector3(0.0, 1.664, -0.057), CYAN, 1.0, Vector3(-18.0, 0.0, 0.0))
		"cradle":
			_box(parts, Vector3(1.6, 0.12, 2.4), Vector3(0.0, 0.06, 0.0), DARK)
			_box(parts, Vector3(1.8, 2.2, 0.2), Vector3(0.0, 1.1, -1.3), ORANGE)
			for side: float in [-1.0, 1.0]:
				_box(parts, Vector3(0.15, 0.9, 2.4), Vector3(side * 0.9, 0.5, 0.0), ORANGE)
			_box(parts, Vector3(1.2, 0.08, 0.05), Vector3(0.0, 1.9, -1.19), CYAN, 1.5)
		"shelter":
			var r := SHELTER_RADIUS
			_add(parts, _shelter_dome(), Vector3.ZERO, WHITE, 0.0, Vector3.ZERO, true)
			_cyl(parts, r - 0.1, r - 0.1, 0.08, Vector3(0.0, 0.04, 0.0), GREY, SHELTER_SEGMENTS)
			var trim_e := float(SHELTER_DOOR_RINGS) / SHELTER_RINGS * PI * 0.5
			_torus(parts, r * cos(trim_e) - 0.08, r * cos(trim_e) + 0.08, Vector3(0.0, r * sin(trim_e), 0.0), ORANGE)
			_cyl(parts, 0.06, 0.06, 0.9, Vector3(0.0, r + 0.4, 0.0), GREY, 5)
			_box(parts, Vector3(0.14, 0.14, 0.14), Vector3(0.0, r + 0.88, 0.0), ORANGE, 1.5)
			var door_z := r * cos(PI / SHELTER_SEGMENTS)
			for side in [-1.0, 1.0]:
				_box(parts, Vector3(0.12, 2.2, 1.5), Vector3(side * (SHELTER_DOOR_HALF_WIDTH + 0.06), 1.1, door_z + 0.65), SHADE)
				_box(parts, Vector3(0.2, 2.3, 0.2), Vector3(side * (SHELTER_DOOR_HALF_WIDTH + 0.1), 1.15, door_z + 1.4), ORANGE)
				var a: float = side * deg_to_rad(90.0)
				_box(parts, Vector3(0.9, 0.5, 0.08), Vector3(sin(a) * 2.66, 1.45, cos(a) * 2.66), WINDOW_WARM, 2.2,
					Vector3(0.0, rad_to_deg(a), 0.0))
			_box(parts, Vector3(2.2, 0.14, 1.6), Vector3(0.0, 2.25, door_z + 0.65), WHITE)
			_box(parts, Vector3(2.2, 0.2, 0.2), Vector3(0.0, 2.35, door_z + 1.4), ORANGE)
			_box(parts, Vector3(1.6, 0.1, 0.06), Vector3(0.0, 2.0, door_z + 1.45), WINDOW_WARM, 2.2)
			_box(parts, Vector3(1.6, 0.15, 0.5), Vector3(0.0, 0.07, door_z + 1.75), GREY)
			var tank_a := deg_to_rad(135.0)
			_cyl(parts, 0.3, 0.3, 1.4, Vector3(sin(tank_a) * 3.35, 0.7, cos(tank_a) * 3.35), WHITE, 8)
			_cyl(parts, 0.32, 0.32, 0.12, Vector3(sin(tank_a) * 3.35, 1.0, cos(tank_a) * 3.35), ORANGE, 8)
			var pole_a := deg_to_rad(-120.0)
			var pole := Vector3(sin(pole_a) * 3.7, 0.0, cos(pole_a) * 3.7)
			_cyl(parts, 0.05, 0.05, 2.0, pole + Vector3(0.0, 1.0, 0.0), GREY, 5)
			_box(parts, Vector3(1.2, 0.05, 0.8), pole + Vector3(0.0, 2.05, 0.0), SOLAR_BLUE, 0.5, Vector3(30.0, -120.0, 0.0))
			_box(parts, Vector3(1.8, 0.3, 0.75), Vector3(0.0, 0.25, -2.0), SHADE)
			_box(parts, Vector3(1.7, 0.12, 0.65), Vector3(0.0, 0.46, -2.0), MATTRESS)
			_box(parts, Vector3(0.35, 0.1, 0.5), Vector3(-0.65, 0.56, -2.0), WHITE)
			_box(parts, Vector3(0.5, 0.8, 1.0), Vector3(-2.05, 0.4, -0.9), WHITE)
			_box(parts, Vector3(0.52, 0.06, 1.02), Vector3(-2.05, 0.82, -0.9), ORANGE)
			_box(parts, Vector3(0.05, 0.4, 0.7), Vector3(-2.1, 1.1, -0.9), CYAN, 1.2, Vector3(0.0, 0.0, -15.0))
			_box(parts, Vector3(0.5, 0.4, 0.5), Vector3(1.9, 0.2, -1.3), ORANGE)
			_box(parts, Vector3(0.5, 0.06, 0.5), Vector3(0.0, r - 0.35, 0.0), WINDOW_WARM, 2.5)
	return parts


## The shelter's low-poly hemisphere, flat shaded, open for the doorway on +z: the segment centred
## on +z is left out of the lowest `SHELTER_DOOR_RINGS` rings.
static func _shelter_dome() -> ArrayMesh:
	var r := SHELTER_RADIUS
	var seg := TAU / SHELTER_SEGMENTS
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in SHELTER_RINGS:
		var e0 := float(k) / SHELTER_RINGS * PI * 0.5
		var e1 := float(k + 1) / SHELTER_RINGS * PI * 0.5
		for i in SHELTER_SEGMENTS:
			if i == 0 and k < SHELTER_DOOR_RINGS:
				continue
			var a0 := (i - 0.5) * seg
			var a1 := (i + 0.5) * seg
			var p00 := Vector3(sin(a0) * cos(e0), sin(e0), cos(a0) * cos(e0)) * r
			var p10 := Vector3(sin(a1) * cos(e0), sin(e0), cos(a1) * cos(e0)) * r
			var p01 := Vector3(sin(a0) * cos(e1), sin(e1), cos(a0) * cos(e1)) * r
			var p11 := Vector3(sin(a1) * cos(e1), sin(e1), cos(a1) * cos(e1)) * r
			for v in [p00, p01, p10, p10, p01, p11]:
				st.add_vertex(v)
	return st.commit()


static func _box(parts: Array[Dictionary], size: Vector3, at: Vector3, color: Color,
		glow: float = 0.0, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add(parts, mesh, at, color, glow, rot_deg)


static func _cyl(parts: Array[Dictionary], top: float, bottom: float, height: float, at: Vector3,
		color: Color, segments: int = 8, glow: float = 0.0, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	_add(parts, mesh, at, color, glow, rot_deg)


static func _torus(parts: Array[Dictionary], inner: float, outer: float, at: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 10
	mesh.ring_segments = 4
	_add(parts, mesh, at, color, 0.0, rot_deg)


## A fan spinning about the axis that `rot_deg` turns +y into, in an orange ring of radius `radius`; its
## hub and blades form spin group `group` turning at `speed` times the tuned fan speed.
static func _fan(parts: Array[Dictionary], at: Vector3, rot_deg: Vector3, radius: float, group: String,
		speed: float = 1.0) -> void:
	_torus(parts, radius, radius + 0.07, at, ORANGE, rot_deg)
	var pivot := Transform3D(_basis(rot_deg), at)
	_cyl(parts, radius * 0.22, radius * 0.22, 0.1, at, DARK, 6, 0.0, rot_deg)
	for k in FAN_BLADES:
		var turn := Basis(Vector3.UP, float(k) / FAN_BLADES * TAU)
		var blade := BoxMesh.new()
		blade.size = Vector3(radius * 0.85, 0.03, radius * 0.3)
		_push(parts, blade, pivot * Transform3D(turn * Basis(Vector3.RIGHT, FAN_PITCH), turn * Vector3(radius * 0.5, 0.0, 0.0)), GREY, 0.0)
	_tag(parts, FAN_BLADES + 1, group, pivot, SPIN_META, speed)


## A status light on a dark housing at `at`; the light is tagged to blink.
static func _status(parts: Array[Dictionary], at: Vector3) -> void:
	_box(parts, Vector3(0.18, 0.1, 0.18), at, DARK)
	_box(parts, Vector3(0.12, 0.1, 0.12), at + Vector3(0.0, 0.08, 0.0), STATUS_GREEN, 2.0)
	parts[-1]["blink"] = true


## Puts the last `count` parts under one pivot (`pivot`, in model space) that carries meta `meta` = `value`.
static func _tag(parts: Array[Dictionary], count: int, group: String, pivot: Transform3D, meta: StringName,
		value: Variant) -> void:
	for part: Dictionary in parts.slice(-count):
		part["group"] = group
		part["pivot"] = pivot
		part["meta"] = meta
		part["meta_value"] = value


static func _basis(rot_deg: Vector3) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z)))


static func _add(parts: Array[Dictionary], mesh: Mesh, at: Vector3, color: Color, glow: float,
		rot_deg: Vector3, double_sided: bool = false) -> void:
	_push(parts, mesh, Transform3D(_basis(rot_deg), at), color, glow, double_sided)


static func _push(parts: Array[Dictionary], mesh: Mesh, transform: Transform3D, color: Color, glow: float,
		double_sided: bool = false) -> void:
	var key := "%s/%s/%s" % [color.to_html(true), glow, double_sided]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		if double_sided:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.cull_mode = BaseMaterial3D.CULL_BACK
		if glow > 0.0:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = glow
		_materials[key] = mat
	parts.append({
		"mesh": FlatMesh.flatten(mesh),
		"material": _materials[key],
		"transform": transform})
