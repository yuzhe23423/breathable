class_name ItemModel
extends RefCounted
## The made items and equipment rebuilt from their approved pictures and image-to-3D scans (the image-to-godot skill,
## step 2), for the menu icons: each item's parts are gathered by material class in a ModelKit, so an item draws in
## one to four meshes. `color` is the item's `items` colour from tuning.json.
##
## Implements: the item pictures approved on the model approval board, 2026-12-21.


## Every made item and equipment piece. Ores have their own models (`OreModel`).
const TYPES := ["boots", "tank", "methalox", "iron_plate", "co2", "biomass", "al_sheet", "seal", "solar_cell",
	"ptank", "o2_canister", "atmo_core", "brick", "circuit", "fabricator_kit", "fertiliser",
	"glass_panel", "heavy_tank", "jetpack", "motor", "nozzle", "nutrient_pack", "rack", "reactor",
	"sulfur_concrete", "wire", "polymer", "paste", "basalt_fibre", "clay_soil"]
const WHITE := MachineModels.WHITE
const ORANGE := MachineModels.ORANGE
const DARK := MachineModels.DARK
const GREY := MachineModels.GREY
const STEEL := Color("9aa1ab")
const CYAN := MachineModels.CYAN
const LED := Color("4ff07a")
const GOLD := Color("e0b84a")
const SIDES := 14
## Items built facing +z but shown turned, so the menu's view from the front right matches their picture: the
## jetpack faces right, its waist loop showing on the left behind its plate.
const FACING := {"jetpack": PI * 0.5}

static var _looks: Dictionary = {}  # material class -> its Material, see `_shared_looks`


## True when `id` is built here.
static func builds(id: String) -> bool:
	return id in TYPES


## The model of item `id` (one of `TYPES`) in its colour `color`, standing on y = 0 and centred on the origin.
static func build(id: String, color: Color) -> Node3D:
	var kit := ModelKit.new()
	match id:
		"boots":
			_boots(kit)
		"tank":
			_tank(kit)
		"jetpack":
			_jetpack(kit)
		"rack":
			_rack(kit)
		"methalox":
			_methalox(kit, color)
		"iron_plate":
			_iron_plate(kit, color)
		"glass_panel":
			_glass_panel(kit, color)
		"sulfur_concrete":
			_sulfur_concrete(kit, color)
		"co2":
			_co2(kit, color)
		"biomass":
			_biomass(kit, color)
		"brick":
			_brick(kit, color)
		"al_sheet":
			_al_sheet(kit, color)
		"wire":
			_wire(kit, color)
		"polymer":
			_polymer(kit, color)
		"circuit":
			_circuit(kit, color)
		"seal":
			_seal(kit, color)
		"motor":
			_motor(kit, color)
		"solar_cell":
			_solar_cell(kit, color)
		"ptank":
			_ptank(kit, color)
		"reactor":
			_reactor(kit, color)
		"nozzle":
			_nozzle(kit, color)
		"nutrient_pack":
			_nutrient_pack(kit, color)
		"o2_canister":
			_o2_canister(kit, color)
		"paste":
			_paste(kit, color)
		"basalt_fibre":
			_basalt_fibre(kit, color)
		"clay_soil":
			_clay_soil(kit, color)
		"fertiliser":
			_fertiliser(kit, color)
		"heavy_tank":
			_heavy_tank(kit, color)
		"atmo_core":
			_atmo_core(kit, color)
		"fabricator_kit":
			_fabricator_kit(kit)
		_:
			push_error("ItemModel: no model for item '%s'" % id)
			return Node3D.new()
	var model := kit.build(_shared_looks())
	model.rotation.y = FACING.get(id, 0.0)
	return model


## The material of each class, one set for every item. They are kept because the menu frees each item once its icon is
## drawn: with the last material of a kind the engine drops its shader, waits for its compiling to end, and compiles
## it again for the next item, which froze the game's first seconds.
static func _shared_looks() -> Dictionary:
	if _looks.is_empty():
		var metal := ModelKit.material(Color.WHITE, 0.4)
		metal.metallic = 0.25
		var glow := ShaderMaterial.new()
		glow.shader = _glow_shader()
		var glass := ModelKit.material(Color.WHITE, 0.05)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.metallic_specular = 0.9
		_looks = {"paint": ModelKit.material(Color.WHITE, 0.6), "metal": metal, "glow": glow, "glass": glass,
			"gloss": ModelKit.material(Color.WHITE, 0.3)}
	return _looks


# Servo boots (scan measured 2026-12-22): a pair of chunky white boots side by side, toes forward. A rounded, faceted toe
# rises over the instep into a flared shaft with a thick orange cuff, on a dark lugged sole with an arch under the
# instep; an orange cap wraps the heel. An orange-edged grey tongue runs up the instep, a thick grey strap arches over
# it, and on both sides a bolted linkage joins the strap to a plate on the shaft, over a cog at the ankle.
const BOOT_FOOT := [  # half of a foot outline, toe to heel: share of the half length, share of the half width
	Vector2(1.0, 0.45), Vector2(0.86, 0.83), Vector2(0.5, 1.0), Vector2(0.0, 0.92), Vector2(-0.5, 0.9), Vector2(-0.86, 0.82),
	Vector2(-1.0, 0.48)]
const BOOT_RINGS := [  # height, heel z, toe z, half width, roundness (0 a foot outline, 1 an ellipse)
	[0.19, -0.5, 0.5, 0.215, 0.0], [0.26, -0.505, 0.485, 0.213, 0.0], [0.31, -0.495, 0.445, 0.203, 0.1],
	[0.345, -0.485, 0.385, 0.187, 0.2], [0.37, -0.475, 0.3, 0.18, 0.35], [0.42, -0.45, 0.205, 0.183, 0.6],
	[0.49, -0.425, 0.12, 0.183, 0.85], [0.57, -0.425, 0.05, 0.19, 1.0], [0.87, -0.455, 0.06, 0.23, 1.0]]
const BOOT_GREY := Color("8d8e94")
const BOOT_SOLE := Color("3b3d43")


static func _boots(kit: ModelKit) -> void:
	var rings: Array[PackedVector3Array] = []
	for r: Array in BOOT_RINGS:
		rings.append(_boot_ring(r[0], r[1], r[2], r[3], r[4]))
	var body := ModelKit.Geo.new()
	for k in rings.size() - 1:
		body.merge(_band(rings[k], rings[k + 1]))
	var boot := ModelKit.new()
	boot.add("paint", body, Transform3D.IDENTITY, WHITE)
	_boot_sole(boot)
	_boot_heel(boot, rings)
	_boot_cuff(boot)
	_boot_tongue(boot, body)
	var half := PackedFloat32Array([0.058, 0.07, 0.076, 0.078, 0.078, 0.076, 0.07, 0.058])
	boot.add("paint", _sweep(PackedVector3Array([Vector3(-0.24, 0.3, 0.025), Vector3(-0.2, 0.395, 0.075), Vector3(-0.14,
		0.465, 0.11), Vector3(-0.055, 0.513, 0.135), Vector3(0.055, 0.513, 0.135), Vector3(0.14, 0.465, 0.11), Vector3(0.2,
		0.395, 0.075), Vector3(0.24, 0.3, 0.025)]), Vector3(0.0, -0.62, 0.78), half, 0.036, Vector3(0.0, 0.3, 0.05)),
		Transform3D.IDENTITY, BOOT_GREY)
	boot.add("paint", _sweep(PackedVector3Array([Vector3(0.238, 0.53, -0.3), Vector3(0.21, 0.53, -0.4), Vector3(0.1, 0.53,
		-0.462), Vector3(-0.1, 0.53, -0.462), Vector3(-0.21, 0.53, -0.4), Vector3(-0.238, 0.53, -0.3)]), Vector3.UP,
		PackedFloat32Array([0.028, 0.028, 0.028, 0.028, 0.028, 0.028]), 0.024, Vector3(0.0, 0.53, -0.2)),
		Transform3D.IDENTITY, BOOT_GREY.darkened(0.08))
	var linkage := ModelKit.new()
	_boot_linkage(linkage)
	boot.merge(linkage)
	boot.merge(linkage, Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO))
	for side: float in [-1.0, 1.0]:
		kit.merge(boot, ModelKit.at(side * 0.335, 0.0, 0.0))


## One level outline of a boot at height `y`, 14 points from the toe round by +x to the heel and back.
static func _boot_ring(y: float, back: float, front: float, half: float, roundness: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in 14:
		var k := i if i < 7 else 13 - i
		var a := (k + 0.5) * PI / 7.0
		var p: Vector2 = (BOOT_FOOT[k] as Vector2).lerp(Vector2(cos(a), sin(a)), roundness)
		ring.append(Vector3(p.y * half * (1.0 if i < 7 else -1.0), y, lerpf(back, front, (p.x + 1.0) * 0.5)))
	return ring


## A boot's sole: a continuous welt with a bevelled top edge on two tread blocks, forefoot and heel, with an arch open
## between them, and thick lugs round both.
static func _boot_sole(kit: ModelKit) -> void:
	var outline := PackedVector2Array()
	for p in _boot_ring(0.0, -0.515, 0.515, 0.24, 0.0):
		outline.append(Vector2(p.x, p.z))
	var welt := ModelKit.loft(ModelKit.inset(outline, 0.012), outline, 0.02, false)
	welt.merge(_lifted(ModelKit.loft(outline, outline, 0.065, false), 0.02))
	welt.merge(_lifted(ModelKit.loft(outline, ModelKit.inset(outline, 0.022), 0.025), 0.085))
	welt.merge(_facing_down(_flat(ModelKit.inset(outline, 0.012))))
	kit.add("paint", welt, ModelKit.at(0.0, 0.095, 0.0), BOOT_SOLE)
	for block: Array in [[0.04, 1.0], [-1.0, -0.12]]:
		var cut := PackedVector2Array([Vector2(-1.0, block[0]), Vector2(1.0, block[0]), Vector2(1.0, block[1]),
			Vector2(-1.0, block[1])])
		var tread := Geometry2D.intersect_polygons(ModelKit.inset(outline, 0.006), cut)
		kit.add("paint", ModelKit.prism(tread[0], 0.1), ModelKit.at(0.0, 0.012, 0.0), BOOT_SOLE.darkened(0.25))
	var n := outline.size()
	var total := 0.0
	for i in n:
		total += outline[i].distance_to(outline[(i + 1) % n])
	var count := 19
	var lug := ModelKit.box(0.088, 0.128, 0.05, 0.014)
	for k in count:
		var s := (k + 0.5) * total / count
		var edge := 0
		while s > outline[edge].distance_to(outline[(edge + 1) % n]):
			s -= outline[edge].distance_to(outline[(edge + 1) % n])
			edge += 1
		var dir := (outline[(edge + 1) % n] - outline[edge]).normalized()
		var p := outline[edge] + dir * s
		if p.y > -0.13 and p.y < 0.05:
			continue
		kit.add("paint", lug, Transform3D(Basis(Vector3(dir.x, 0.0, dir.y),
			Vector3.UP, Vector3(-dir.y, 0.0, dir.x)), Vector3(p.x, 0.0, p.y)), BOOT_SOLE.lightened(0.04))


## The orange cap round a boot's heel: the body's own back faces, moved out a little and closed at the edges.
static func _boot_heel(kit: ModelKit, rings: Array[PackedVector3Array]) -> void:
	var g := ModelKit.Geo.new()
	var axis := Vector3(0.0, 0.0, -0.22)
	var out := func(p: Vector3) -> Vector3:
		return p + (Vector3(p.x, 0.0, p.z) - axis).normalized() * 0.018
	for k in 5:
		for i in range(4, 9):
			var a := _heel_corner(rings, k, i)
			var b := _heel_corner(rings, k, i + 1)
			var c := _heel_corner(rings, k + 1, i + 1)
			var d := _heel_corner(rings, k + 1, i)
			_face(g, out.call(a), out.call(b), out.call(c), out.call(d), (a + b) * 0.5 - axis - Vector3.UP * a.y)
			if k == 4:
				_face(g, out.call(d), out.call(c), c, d, Vector3.UP)
			if i == 4:
				_face(g, out.call(a), out.call(d), d, a, Vector3.BACK)
			if i == 8:
				_face(g, out.call(b), out.call(c), c, b, Vector3.BACK)
	kit.add("paint", g, Transform3D.IDENTITY, ORANGE)


## Corner `i` of a heel cap on ring `k`; the two front edges (corners 4 and 9) reach further forward towards the sole.
static func _heel_corner(rings: Array[PackedVector3Array], k: int, i: int) -> Vector3:
	if i != 4 and i != 9:
		return rings[k][i]
	return rings[k][i].lerp(rings[k][3 if i == 4 else 10], 0.3 * (1.0 - k / 5.0))


## The thick orange cuff at the top of a boot's shaft, open, with a dark lining.
static func _boot_cuff(kit: ModelKit) -> void:
	var low := _boot_ring(0.855, -0.473, 0.076, 0.247, 1.0)
	var high := _boot_ring(0.975, -0.48, 0.083, 0.254, 1.0)
	var rim := _boot_ring(0.987, -0.472, 0.075, 0.246, 1.0)
	var lip := _boot_ring(0.987, -0.422, 0.025, 0.196, 1.0)
	var floor_ring := _boot_ring(0.925, -0.415, 0.018, 0.189, 1.0)
	var g := _band(low, high)
	g.merge(_band(high, rim))
	for i in rim.size():
		var j := (i + 1) % rim.size()
		_face(g, rim[i], rim[j], lip[j], lip[i], Vector3.UP)
		_face(g, lip[i], lip[j], floor_ring[j], floor_ring[i], Vector3(-lip[i].x, 0.0, -0.2 - lip[i].z))
		_face(g, low[i], low[j], Vector3(low[j].x * 0.85, 0.855, lerpf(-0.2, low[j].z, 0.85)), Vector3(low[i].x * 0.85, 0.855,
			lerpf(-0.2, low[i].z, 0.85)), Vector3.DOWN)
	kit.add("paint", g, Transform3D.IDENTITY, ORANGE)
	var lining := PackedVector2Array()
	for p in floor_ring:
		lining.append(Vector2(p.x, p.z))
	kit.add("paint", _flat(lining), ModelKit.at(0.0, 0.926, 0.0), BOOT_SOLE.darkened(0.2))


## The grey tongue up a boot's instep with its orange edging, and the orange line across the foot of the shaft above it.
static func _boot_tongue(kit: ModelKit, body: ModelKit.Geo) -> void:
	kit.add("paint", _draped(body, [-0.145, -0.05, 0.05, 0.145], [0.262, 0.2, 0.15, 0.1, 0.065], 0.012), Transform3D.IDENTITY,
		BOOT_GREY.lightened(0.06))
	kit.add("paint", _draped(body, [-0.168, -0.05, 0.05, 0.168], [0.29, 0.25], 0.026), Transform3D.IDENTITY, ORANGE)
	for x: float in [-0.151, 0.151]:
		kit.add("paint", _draped(body, [x - 0.017, x + 0.017], [0.29, 0.23, 0.18, 0.13, 0.08], 0.026), Transform3D.IDENTITY, ORANGE)
	var line := PackedVector3Array()
	var panel := ModelKit.Geo.new()
	var lows := PackedVector3Array()
	var tops := PackedVector3Array()
	for step: Array in [[-1.42, 0.4], [-1.36, 0.47], [-1.1, 0.525], [-0.75, 0.585], [-0.3, 0.63], [0.3, 0.63], [0.75, 0.585], [1.1, 0.525],
			[1.36, 0.47], [1.42, 0.4]]:
		line.append(_on_shaft(step[0], step[1], 0.006))
		lows.append(_on_shaft(step[0], minf(0.45, step[1]), 0.012))
		tops.append(_on_shaft(step[0], step[1], 0.012))
	for i in line.size() - 1:
		_face(panel, lows[i], lows[i + 1], tops[i + 1], tops[i], Vector3(tops[i].x + tops[i + 1].x, 0.2, 0.4))
	kit.add("paint", panel, Transform3D.IDENTITY, BOOT_GREY.darkened(0.06))
	var half := PackedFloat32Array()
	half.resize(line.size())
	half.fill(0.019)
	kit.add("paint", _sweep(line, Vector3.UP, half, 0.024, Vector3(0.0, 0.55, -0.2)), Transform3D.IDENTITY, ORANGE)


## The point at `angle` (radians from the toe towards +x) and height `y` on a boot's shaft, `out` off its surface.
static func _on_shaft(angle: float, y: float, out: float) -> Vector3:
	var k := 0
	while k < BOOT_RINGS.size() - 2 and BOOT_RINGS[k + 1][0] < y:
		k += 1
	var low: Array = BOOT_RINGS[k]
	var high: Array = BOOT_RINGS[k + 1]
	var f := (y - float(low[0])) / (float(high[0]) - float(low[0]))
	var back := lerpf(low[1], high[1], f)
	var front := lerpf(low[2], high[2], f)
	return Vector3(sin(angle) * (lerpf(low[3], high[3], f) + out), y, (back + front) * 0.5 + cos(angle) * ((front - back) * 0.5 + out))


## The linkage on the +x side of a boot: a cog on a dark disc at the ankle, a bolted plate high on the shaft with an arm
## hanging from it, and a slotted bar from the strap's end up to the bar round the back.
static func _boot_linkage(kit: ModelKit) -> void:
	# footprints are (z, y) as seen from the side, extruded outwards (+x)
	var side := func(x: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(x, 0.0, 0.0))
	var disc := func(at: Vector2, r: float, sides: int) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for p in ModelKit.ngon(sides, r):
			pts.append(p + at)
		return pts
	var link := func(a: Vector2, b: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		var along := (b - a).angle()
		for k in 12:
			var turn := along + PI * 0.5 + PI * (k % 6) / 5.0 + (0.0 if k < 6 else PI)
			pts.append((a if k < 6 else b) + Vector2.from_angle(turn) * r)
		return pts
	var ankle := Vector2(-0.095, 0.43)
	var strap_end := Vector2(0.025, 0.3)
	var rear := Vector2(-0.3, 0.53)
	var plate_bolt := Vector2(-0.17, 0.775)
	kit.add("paint", ModelKit.prism(disc.call(ankle, 0.115, 14), 0.045, 0.008), side.call(0.165), BOOT_SOLE.darkened(0.3))
	var cog := PackedVector2Array()
	for k in 40:
		cog.append(ankle + Vector2.from_angle(TAU * (k + 0.5) / 40.0) * (0.09 if k % 4 < 2 else 0.068))
	kit.add("paint", ModelKit.prism(cog, 0.022), side.call(0.21), BOOT_GREY.lightened(0.12))
	var plate := PackedVector2Array()
	for p in ModelKit.cut_corners(ModelKit.rect(0.2, 0.235), 0.03):
		plate.append(p + Vector2(-0.17, 0.735))
	kit.add("paint", ModelKit.prism(plate, 0.045, 0.01), side.call(0.195), BOOT_GREY.darkened(0.08))
	kit.add("paint", ModelKit.prism(link.call(plate_bolt, Vector2(-0.19, 0.44), 0.043), 0.022, 0.005), side.call(0.236),
		BOOT_GREY)
	kit.add("paint", ModelKit.prism(link.call(strap_end, rear, 0.05), 0.028, 0.007), side.call(0.256), BOOT_GREY.lightened(0.04))
	for slot: Array in [[0.16, 0.3], [0.62, 0.72]]:
		kit.add("paint", ModelKit.prism(link.call(strap_end.lerp(rear, slot[0]), strap_end.lerp(rear, slot[1]), 0.015), 0.004),
			side.call(0.28), BOOT_SOLE)
	for bolt: Array in [[strap_end, 0.06, 0.24], [rear, 0.052, 0.252], [plate_bolt, 0.054, 0.24]]:
		kit.add("paint", ModelKit.prism(disc.call(bolt[0], bolt[1], 10), 0.05, 0.008), side.call(bolt[2]), BOOT_GREY)
		kit.add("paint", ModelKit.prism(disc.call(bolt[0], 0.032, 6), 0.026, 0.006), side.call(bolt[2] + 0.048),
			BOOT_GREY.lightened(0.16))
	kit.add("paint", ModelKit.prism(disc.call(strap_end.lerp(rear, 0.46), 0.024, 6), 0.02, 0.005), side.call(0.28),
		BOOT_GREY.lightened(0.16))


## A strip `thick` deep along `path`, reaching `half[i]` to each side of point i along `across`, its outer edges bevelled;
## its outer face is the one away from `inside`.
static func _sweep(path: PackedVector3Array, across: Vector3, half: PackedFloat32Array, thick: float,
		inside: Vector3) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	var side := across.normalized()
	var sections: Array[PackedVector3Array] = []
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var normal := side.cross(along).normalized()
		if normal.dot(path[i] - inside) < 0.0:
			normal = -normal
		var h := half[i]
		var bevel := minf(thick * 0.4, h * 0.4)
		sections.append(PackedVector3Array([path[i] - side * h, path[i] - side * h + normal * (thick - bevel),
			path[i] - side * (h - bevel) + normal * thick, path[i] + side * (h - bevel) + normal * thick,
			path[i] + side * h + normal * (thick - bevel), path[i] + side * h]))
	for i in sections.size() - 1:
		var a := sections[i]
		var b := sections[i + 1]
		var mid := Vector3.ZERO
		for v in a:
			mid += v / 12.0
		for v in b:
			mid += v / 12.0
		for j in 6:
			var m := (j + 1) % 6
			_face(g, a[j], a[m], b[m], b[j], (a[j] + a[m] + b[m] + b[j]) * 0.25 - mid)
	for end: Array in [[sections[0], sections[1]], [sections[-1], sections[-2]]]:
		var s: PackedVector3Array = end[0]
		var away: Vector3 = s[0] - (end[1] as PackedVector3Array)[0]
		for j in range(1, 5):
			g.tri(s[0], s[j], s[j + 1], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, away)
	return g


## A panel laid over the top of `body` on the grid `xs` by `zs`, `lift` above it, with sides reaching down into it.
static func _draped(body: ModelKit.Geo, xs: Array, zs: Array, lift: float) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	var rows: Array[PackedVector3Array] = []
	for z: float in zs:
		var row := PackedVector3Array()
		for x: float in xs:
			row.append(Vector3(x, _top_of(body, x, z) + lift, z))
		rows.append(row)
	var down := Vector3.DOWN * (lift + 0.02)
	for r in rows.size() - 1:
		for c in xs.size() - 1:
			_face(g, rows[r][c], rows[r][c + 1], rows[r + 1][c + 1], rows[r + 1][c], Vector3.UP)
		for c: int in [0, xs.size() - 1]:
			_face(g, rows[r][c], rows[r + 1][c], rows[r + 1][c] + down, rows[r][c] + down, Vector3.LEFT if c == 0 else Vector3.RIGHT)
	for r: int in [0, rows.size() - 1]:
		for c in xs.size() - 1:
			_face(g, rows[r][c], rows[r][c + 1], rows[r][c + 1] + down, rows[r][c] + down,
				Vector3(0.0, 0.0, zs[r] - zs[rows.size() - 1 - r]))
	return g


## The highest point of `geo` above (x, z), 0 where it has none.
static func _top_of(geo: ModelKit.Geo, x: float, z: float) -> float:
	var best := 0.0
	var p := Vector2(x, z)
	for i in range(0, geo.verts.size(), 3):
		var a := geo.verts[i]
		var b := geo.verts[i + 1]
		var c := geo.verts[i + 2]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ac := Vector2(c.x - a.x, c.z - a.z)
		var area := ab.cross(ac)
		if absf(area) < 1e-9:
			continue
		var ap := p - Vector2(a.x, a.z)
		var u := ap.cross(ac) / area
		var v := ab.cross(ap) / area
		if u >= -0.001 and v >= -0.001 and u + v <= 1.001:
			best = maxf(best, a.y + (b.y - a.y) * u + (c.y - a.y) * v)
	return best


## Adds the quad a-b-c-d, facing `out`, to `g`.
static func _face(g: ModelKit.Geo, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	g.quad(a, b, c, d, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, out)


## The wall between two rings of the same length, each face turned away from the rings' middle.
static func _band(lower: PackedVector3Array, upper: PackedVector3Array) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	var mid := Vector3.ZERO
	for v in lower:
		mid += v / lower.size()
	for i in lower.size():
		var j := (i + 1) % lower.size()
		var centre := (lower[i] + lower[j] + upper[j] + upper[i]) * 0.25
		_face(g, lower[i], lower[j], upper[j], upper[i], centre - Vector3(mid.x, centre.y, mid.z))
	return g


## `geo` turned to face the other way (in place) and returned, for undersides.
static func _facing_down(geo: ModelKit.Geo) -> ModelKit.Geo:
	for i in range(0, geo.verts.size(), 3):
		var v := geo.verts[i + 1]
		geo.verts[i + 1] = geo.verts[i + 2]
		geo.verts[i + 2] = v
	return geo


# Bigger O2 tank: a tall white cylinder with a rounded shoulder, a glowing cyan band and two orange bands, on a dark
# foot ring, with a grey valve on top and a grey grip on its side.
static func _tank(kit: ModelKit) -> void:
	kit.add("paint", ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(0.66, 0.66), 0.2), 0.06, 0.01),
		Transform3D.IDENTITY, DARK)
	kit.add("paint", _cyl(0.31, 0.1, SIDES, 0.02), ModelKit.at(0.0, 0.05, 0.0), DARK.lightened(0.1))
	kit.add("paint", _capsule(0.29, 0.86, 0.22, 0.0), ModelKit.at(0.0, 0.12, 0.0), WHITE)
	kit.add("glow", _cyl(0.296, 0.06, SIDES), ModelKit.at(0.0, 0.8, 0.0), CYAN)
	kit.add("paint", _cyl(0.296, 0.17, SIDES), ModelKit.at(0.0, 0.4, 0.0), ORANGE)
	kit.add("paint", _cyl(0.296, 0.05, SIDES), ModelKit.at(0.0, 0.18, 0.0), ORANGE)
	kit.add("paint", _cyl(0.2, 0.05, SIDES), ModelKit.at(0.0, 1.15, 0.0), ORANGE)
	_valve(kit, Vector3(0.0, 1.19, 0.0), STEEL)
	kit.add("metal", ModelKit.box(0.16, 0.05, 0.06, 0.01), ModelKit.at(0.0, 0.26, 0.3), GREY)


# Jetpack: two pale grey tanks, faceted and tapered at both ends, each ringed by two thin orange lines and ending in a
# dark bell nozzle, stand on an orange back plate with cut corners. A finned grey manifold runs from the left tank's
# cap to a fan box on the right tank; grey clamps hold the tanks' outer sides; a green light sits on the left tank; an
# orange waist strap loops round behind the plate with grey fittings and a buckle.
static func _jetpack(kit: ModelKit) -> void:
	kit.add("paint", _upright(ModelKit.cut_corners(ModelKit.rect(0.83, 1.0), 0.1), 0.07, 0.015),
		ModelKit.at(0.0, 0.12, -0.2), ORANGE)
	kit.add("paint", _upright(ModelKit.cut_corners(ModelKit.rect(0.7, 0.86), 0.08), 0.02, 0.006),
		ModelKit.at(0.0, 0.19, -0.215), GREY)
	var tank := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.15, 0.07), Vector2(0.18, 0.14),
		Vector2(0.18, 0.79), Vector2(0.15, 0.87), Vector2(0.09, 0.92), Vector2(0.0, 0.92)])
	for x: float in [-0.2, 0.2]:
		kit.add("paint", ModelKit.lathe(tank, 10), ModelKit.at(x, 0.13, 0.0), Color("e2e1de"))
		for y: float in [0.38, 0.79]:
			kit.add("paint", _cyl(0.184, 0.016, 10), ModelKit.at(x, y, 0.0), ORANGE)
		kit.add("paint", ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.125, 0.0), Vector2(0.118, 0.04),
			Vector2(0.09, 0.09), Vector2(0.06, 0.13), Vector2(0.0, 0.13)]), 10), ModelKit.at(x, 0.0, 0.0), GREY)
		kit.add("metal", ModelKit.box(0.05, 0.2, 0.12, 0.01), ModelKit.at(x * 1.97, 0.48, -0.08), STEEL)
		kit.add("metal", ModelKit.box(0.03, 0.12, 0.07, 0.008), ModelKit.at(x * 2.1, 0.52, -0.08), STEEL.darkened(0.15))
	kit.add("metal", _cyl(0.065, 0.06, 8, 0.015), ModelKit.at(-0.2, 1.04, 0.0), STEEL)
	kit.add("metal", ModelKit.box(0.3, 0.05, 0.09, 0.01), ModelKit.at(-0.02, 1.02, -0.07), STEEL)
	for k in 6:
		kit.add("metal", ModelKit.box(0.014, 0.07, 0.09), ModelKit.at(-0.13 + k * 0.03, 1.06, -0.07), Color("d8d8d8"))
	kit.add("metal", ModelKit.box(0.17, 0.07, 0.17, 0.012), ModelKit.at(0.2, 1.03, 0.0), STEEL)
	kit.add("paint", _cyl(0.06, 0.01, 10), ModelKit.at(0.2, 1.095, 0.0), DARK.darkened(0.3))
	kit.add("metal", ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 0.03)]), 8),
		ModelKit.at(0.2, 1.1, 0.0), GREY)
	for k in 3:
		kit.add("metal", ModelKit.box(0.11, 0.008, 0.014), ModelKit.at(0.2, 1.101, 0.0, k * PI / 3.0), GREY)
	kit.add("glow", _cyl(0.02, 0.02, 8), _turn(Vector3.RIGHT, PI * 0.5, Vector3(-0.14, 0.93, 0.155)), LED)
	var loop := ModelKit.cut_corners(ModelKit.rect(0.98, 0.62), 0.18)
	kit.add("paint", ModelKit.prism(loop, 0.1, 0.0, [ModelKit.inset(loop, 0.035)]), ModelKit.at(0.0, 0.22, -0.5),
		ORANGE)
	for x: float in [-0.44, 0.44]:
		kit.add("metal", ModelKit.box(0.07, 0.12, 0.09, 0.01), ModelKit.at(x, 0.21, -0.22), GREY)
	kit.add("metal", ModelKit.box(0.2, 0.12, 0.05, 0.01), ModelKit.at(0.0, 0.21, -0.81), GREY)


# Cargo rack: two side frames, each one loop of dark square tube with cut corners, joined by rails along the top and
# across the back; three grey shelves with turned-down front lips; dark wall brackets with holes behind and ear tabs
# on the sides; and on the middle shelf a white cooler with orange corner bumpers, an orange seam and latch, ribs on
# its lid and a grey side handle.
static func _rack(kit: ModelKit) -> void:
	var frame := DARK.darkened(0.25)
	var loop := [Vector2(-0.16, 0.0), Vector2(0.16, 0.0), Vector2(0.26, 0.1), Vector2(0.26, 1.2), Vector2(0.16, 1.3),
		Vector2(-0.16, 1.3), Vector2(-0.26, 1.2), Vector2(-0.26, 0.1)]
	for x: float in [-0.46, 0.46]:
		for k in loop.size():
			var a: Vector2 = loop[k]
			var b: Vector2 = loop[(k + 1) % loop.size()]
			var a3 := Vector3(x, a.y + (0.025 if a.y < 0.5 else -0.025), a.x)
			var b3 := Vector3(x, b.y + (0.025 if b.y < 0.5 else -0.025), b.x)
			_tube(kit, "metal", a3, b3, 0.05, frame, Vector3.RIGHT)
		for at: Vector2 in [Vector2(1.1, -0.2), Vector2(0.4, -0.2)]:
			kit.add("metal", ModelKit.box(0.07, 0.08, 0.03, 0.008), ModelKit.at(x * 1.1, at.x, at.y), frame)
			kit.add("paint", ModelKit.box(0.075, 0.03, 0.032), ModelKit.at(x * 1.12, at.x + 0.03, at.y), Color("1e1e21"))
	for z: float in [-0.16, 0.16]:
		_tube(kit, "metal", Vector3(-0.46, 1.275, z), Vector3(0.46, 1.275, z), 0.045, frame, Vector3.UP)
	for y: float in [0.4, 1.12]:
		_tube(kit, "metal", Vector3(-0.46, y, -0.235), Vector3(0.46, y, -0.235), 0.04, frame, Vector3.UP)
		for x: float in [-0.22, 0.22]:
			kit.add("metal", ModelKit.box(0.08, 0.24, 0.02, 0.006), ModelKit.at(x, y - 0.14, -0.27), frame)
			for k in 2:
				kit.add("paint", ModelKit.box(0.025, 0.025, 0.024), ModelKit.at(x, y - 0.1 + k * 0.1, -0.27),
					Color("1e1e21"))
	var shelf := Color("7d7e82")
	for y: float in [0.15, 0.57, 0.99]:
		kit.add("metal", ModelKit.box(0.88, 0.03, 0.5, 0.006), ModelKit.at(0.0, y, -0.01), shelf)
		kit.add("metal", ModelKit.box(0.88, 0.055, 0.02, 0.004), ModelKit.at(0.0, y - 0.025, 0.235), shelf.darkened(0.1))
	var crate := ModelKit.at(-0.05, 0.6, 0.0)
	kit.add("paint", ModelKit.box(0.5, 0.26, 0.34, 0.03), crate, WHITE)
	kit.add("paint", ModelKit.box(0.515, 0.03, 0.355, 0.01), crate * ModelKit.at(0.0, 0.17, 0.0), ORANGE)
	for x: float in [-0.23, 0.23]:
		for z: float in [-0.15, 0.15]:
			kit.add("paint", ModelKit.box(0.055, 0.27, 0.055, 0.018), crate * ModelKit.at(x * 1.02, -0.003, z * 1.03), ORANGE)
	for k in 3:
		kit.add("paint", ModelKit.box(0.3, 0.014, 0.04, 0.004), crate * ModelKit.at(0.0, 0.26, -0.09 + k * 0.09),
			WHITE.darkened(0.04))
	kit.add("paint", ModelKit.box(0.13, 0.05, 0.025, 0.006), crate * ModelKit.at(0.0, 0.13, 0.175), ORANGE)
	kit.add("metal", ModelKit.box(0.025, 0.06, 0.14, 0.006), crate * ModelKit.at(0.26, 0.1, 0.0), GREY)


## A square tube `size` thick from `a` to `b` in material class `cls`; `up` must not lie along the tube.
static func _tube(kit: ModelKit, cls: String, a: Vector3, b: Vector3, size: float, tint: Color, up: Vector3) -> void:
	var along := b - a
	kit.add(cls, ModelKit.box(size, size, along.length() + size), Transform3D(Basis.looking_at(along, up),
		(a + b) * 0.5 - Basis.looking_at(along, up).y * size * 0.5), tint)


# Methalox: a squat white fuel tank with a pale blue band, a grey foot ring and shoulder cap, and an orange valve cap.
static func _methalox(kit: ModelKit, color: Color) -> void:
	kit.add("metal", _cyl(0.37, 0.1, SIDES), Transform3D.IDENTITY, STEEL)
	kit.add("paint", _capsule(0.36, 0.64, 0.24, 0.0), ModelKit.at(0.0, 0.1, 0.0), WHITE)
	kit.add("paint", _cyl(0.366, 0.13, SIDES), ModelKit.at(0.0, 0.44, 0.0), color)
	kit.add("metal", ModelKit.lathe(PackedVector2Array([Vector2(0.37, 0.0), Vector2(0.37, 0.03), Vector2(0.22, 0.15),
		Vector2(0.0, 0.15)]), SIDES), ModelKit.at(0.0, 0.82, 0.0), STEEL)
	for k in 6:
		var a := k * TAU / 6.0
		kit.add("metal", ModelKit.box(0.04, 0.03, 0.04), ModelKit.at(cos(a) * 0.27, 0.91, sin(a) * 0.27, -a), GREY)
	kit.add("paint", _cyl(0.07, 0.12, 8), ModelKit.at(0.0, 0.97, 0.0), ORANGE)
	kit.add("paint", _cyl(0.11, 0.06, 8, 0.015), ModelKit.at(0.0, 1.09, 0.0), ORANGE)


# Iron plate: two thick grey plates with cut corners, one above the other, held apart by bolts with dark nuts.
static func _iron_plate(kit: ModelKit, color: Color) -> void:
	var steel := color.darkened(0.28)
	var plate := ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(1.0, 1.0), 0.1), 0.13, 0.025)
	kit.add("metal", plate, Transform3D.IDENTITY, steel.darkened(0.06))
	kit.add("metal", plate, ModelKit.at(0.0, 0.24, 0.0), steel)
	for at: Vector2 in [Vector2(-0.34, -0.34), Vector2(0.34, -0.34), Vector2(-0.34, 0.34), Vector2(0.34, 0.34),
			Vector2(0.0, -0.3), Vector2(0.3, 0.05), Vector2(-0.3, 0.0), Vector2(0.0, 0.3)]:
		kit.add("metal", _cyl(0.065, 0.05, 6, 0.012), ModelKit.at(at.x, 0.37, at.y), DARK)
		kit.add("metal", _cyl(0.03, 0.035, 6), ModelKit.at(at.x, 0.42, at.y), GREY)
		kit.add("metal", _cyl(0.06, 0.11, 6, 0.012), ModelKit.at(at.x, 0.13, at.y), DARK.lightened(0.05))


# Glass panel: a see-through teal pane with two long faint streaks across it, set back in a cream frame with cut
# corners and a darker reveal round its inner edge, standing upright.
static func _glass_panel(kit: ModelKit, color: Color) -> void:
	var outer := ModelKit.cut_corners(ModelKit.rect(1.08, 0.82), 0.05)
	var opening := ModelKit.inset(outer, 0.07)
	kit.add("paint", _upright(outer, 0.08, 0.0, [opening]), ModelKit.at(0.0, 0.0, -0.04), Color("e8e3d6"))
	kit.add("paint", _upright(opening, 0.05, 0.0, [ModelKit.inset(opening, 0.018)]), ModelKit.at(0.0, 0.07, -0.02),
		color.darkened(0.35))
	kit.add("glass", _upright(ModelKit.inset(opening, 0.005), 0.016, 0.0), ModelKit.at(0.0, 0.075, -0.008),
		Color(color.darkened(0.22), 0.72))
	for s: Array in [[0.06, 0.035, 0.62], [0.16, 0.015, 0.5]]:
		kit.add("glass", ModelKit.box(s[1], s[2], 0.004), Transform3D(Basis(Vector3.BACK, -0.5),
			Vector3(s[0], 0.12, 0.009)), Color(0.85, 1.0, 0.96, 0.4))


# Sulfur concrete: a plain cast ochre block, its top edges and upright corners chamfered and its bottom edge sharp,
# with small flat specks of red and grey grit on every face.
static func _sulfur_concrete(kit: ModelKit, color: Color) -> void:
	var w := 1.0
	var h := 0.6
	var d := 0.6
	var outline := ModelKit.cut_corners(ModelKit.rect(w, d), 0.035)
	var block := ModelKit.prism(outline, h - 0.035)
	block.merge(_lifted(ModelKit.loft(outline, ModelKit.inset(outline, 0.035), 0.035), h - 0.035))
	kit.add("paint", block, Transform3D.IDENTITY, color)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var grit: Array[Color] = [Color("9a3a2e"), Color("8a8986"), Color("7d3328"), Color("9b9a95")]
	# Each face: its outward normal, an axis along it, the other axis along it, its centre, half-sizes, speck count.
	var faces := [[Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3(0.0, h, 0.0), Vector2(w * 0.5 - 0.06, d * 0.5 - 0.06), 70],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP, Vector3(0.0, h * 0.5, d * 0.5), Vector2(w * 0.5 - 0.05, h * 0.5 - 0.05), 60],
		[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, Vector3(0.0, h * 0.5, -d * 0.5), Vector2(w * 0.5 - 0.05, h * 0.5 - 0.05),
			60],
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP, Vector3(w * 0.5, h * 0.5, 0.0), Vector2(d * 0.5 - 0.05, h * 0.5 - 0.05), 36],
		[Vector3.LEFT, Vector3.BACK, Vector3.UP, Vector3(-w * 0.5, h * 0.5, 0.0), Vector2(d * 0.5 - 0.05, h * 0.5 - 0.05), 36]]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var half: Vector2 = f[4]
		for k: int in f[5]:
			var spot: Vector3 = f[3] + u * rng.randf_range(-half.x, half.x) + v * rng.randf_range(-half.y, half.y) + n * 0.002
			kit.add("paint", _flat(ModelKit.ngon(5, rng.randf_range(0.006, 0.011))), Transform3D(Basis(u, n, u.cross(n)) *
				Basis(Vector3.UP, rng.randf() * TAU), spot), grit[rng.randi() % grit.size()])


# CO2: a slim eight-sided blue-grey cylinder with a glowing cyan band, on a wide grey eight-sided foot, with a valve.
static func _co2(kit: ModelKit, color: Color) -> void:
	kit.add("metal", ModelKit.prism(ModelKit.ngon(8, 0.34), 0.05, 0.01), Transform3D.IDENTITY, STEEL)
	kit.add("metal", ModelKit.prism(ModelKit.ngon(8, 0.25), 0.07, 0.01), ModelKit.at(0.0, 0.05, 0.0), GREY)
	kit.add("paint", ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.21, 0.0), Vector2(0.21, 0.8),
		Vector2(0.17, 0.88), Vector2(0.09, 0.93), Vector2(0.0, 0.93)]), 8), ModelKit.at(0.0, 0.12, 0.0),
		color.darkened(0.22))
	kit.add("glow", _cyl(0.216, 0.14, 8), ModelKit.at(0.0, 0.56, 0.0), CYAN)
	_valve(kit, Vector3(0.0, 1.04, 0.0), STEEL)


# Biomass: a square brown tray with corner feet, heaped with lumpy green growth.
static func _biomass(kit: ModelKit, color: Color) -> void:
	var tray := Color("6b4a2e")
	var outline := ModelKit.cut_corners(ModelKit.rect(1.0, 1.0), 0.06)
	kit.add("paint", ModelKit.prism(outline, 0.06, 0.01), Transform3D.IDENTITY, tray)
	kit.add("paint", ModelKit.prism(outline, 0.12, 0.01, [ModelKit.inset(outline, 0.07)]), ModelKit.at(0.0, 0.06, 0.0),
		tray.lightened(0.08))
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			kit.add("paint", _cyl(0.045, 0.05, 6), ModelKit.at(x, 0.02, z), tray.darkened(0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 14:
		var a := k * 2.4
		var d := sqrt((k + 0.5) / 14.0) * 0.32
		var r := rng.randf_range(0.11, 0.15)
		kit.add("paint", _ball(r, 7, 4), ModelKit.at(cos(a) * d, 0.1 + r * 0.7 + (0.06 if d < 0.15 else 0.0), sin(a) * d,
			rng.randf() * TAU), color.lerp(Color("3f8a34"), rng.randf()).lightened(rng.randf_range(0.0, 0.12)))


# Regolith brick: two courses of red bricks, two on top with chamfered edges and a half, a whole and a half below,
# with thin pale mortar lines between them.
static func _brick(kit: ModelKit, color: Color) -> void:
	var red := color.lerp(Color("b8482a"), 0.6)
	kit.add("paint", ModelKit.box(0.92, 0.66, 0.555), ModelKit.at(0.0, 0.005, 0.0), Color("e6cfb0"))
	for b: Array in [[-0.36, 0.0, 0.22, 0.015], [0.0, 0.0, 0.46, 0.015], [0.36, 0.0, 0.22, 0.015],
			[-0.24, 0.34, 0.46, 0.03], [0.24, 0.34, 0.46, 0.03]]:
		kit.add("paint", ModelKit.box(b[2], 0.32 if b[1] == 0.0 else 0.33, 0.575, b[3]), ModelKit.at(b[0], b[1], 0.0),
			red.darkened(0.02 if b[1] > 0.0 else 0.1))


# Aluminium sheet: a stack of four thin pale sheets with rounded corners, each a little out of line.
static func _al_sheet(kit: ModelKit, color: Color) -> void:
	var sheet := ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(1.0, 0.78), 0.08), 0.05, 0.012)
	for k in 4:
		kit.add("metal", sheet, ModelKit.at(-0.03 * k, 0.065 * k, 0.03 * k, -0.06 * k), color.darkened(0.12 - k * 0.03))


# Wire: a spool of copper wire between dark flanges, lying on its side.
static func _wire(kit: ModelKit, color: Color) -> void:
	var side := func(y: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.28 - y, 0.42, 0.0))
	for y: float in [-0.03, 0.5]:
		kit.add("paint", ModelKit.ring(0.15, 0.42, 0.09, 12), side.call(y), DARK)
	kit.add("paint", ModelKit.ring(0.1, 0.33, 0.44, 12), side.call(0.06), color.darkened(0.08))
	for k in 9:
		kit.add("paint", ModelKit.ring(0.33, 0.337, 0.012, 12), side.call(0.1 + k * 0.046), color.darkened(0.3))
	kit.add("paint", ModelKit.ring(0.12, 0.15, 0.62, 12), side.call(-0.03), DARK.darkened(0.3))


# Polymer: three glossy cream ingots, two side by side and one lying across them, each with raked sides, cut corners, a
# chamfered rim and a shallow sunk panel on top, with three smooth pellets spilled in front.
static func _polymer(kit: ModelKit, color: Color) -> void:
	var cream := color.lerp(Color("d8ccb4"), 0.7).darkened(0.08)
	for i: Array in [[-0.21, 0.0, 0.06, 0.03], [0.21, 0.0, 0.0, 0.0], [-0.02, 0.255, -0.02, -0.07]]:
		_ingot(kit, 0.4, 0.86, 0.255, ModelKit.at(i[0], i[1], i[2], i[3]), cream)
	for p: Vector2 in [Vector2(0.5, 0.42), Vector2(0.54, 0.24), Vector2(0.62, 0.38)]:
		kit.add("gloss", _ball(0.058, 10, 6), ModelKit.at(p.x, 0.042, p.y, 0.0, Vector3(1.0, 0.75, 1.0)), cream)


## A cast ingot `w` x `l` at its foot and `h` tall, standing at `place`: raked sides, cut corners, a chamfered rim and a
## shallow panel, a little darker, sunk into its top.
static func _ingot(kit: ModelKit, w: float, l: float, h: float, place: Transform3D, tint: Color) -> void:
	var foot := ModelKit.cut_corners(ModelKit.rect(w, l), 0.045)
	var shoulder := ModelKit.cut_corners(ModelKit.rect(w - 0.07, l - 0.08), 0.045)
	var rim := ModelKit.inset(shoulder, 0.025)
	var lip := ModelKit.inset(shoulder, 0.07)
	var panel := ModelKit.inset(shoulder, 0.08)
	var edge := 0.025
	var sunk := 0.035
	var body := ModelKit.loft(foot, shoulder, h - edge, false)
	body.merge(_lifted(ModelKit.loft(shoulder, rim, edge, false), h - edge))
	var recess := _lifted(_flat(panel), h - sunk)
	var n := rim.size()
	for i in n:
		var j := (i + 1) % n
		body.quad(Vector3(rim[i].x, h, rim[i].y), Vector3(rim[j].x, h, rim[j].y), Vector3(lip[j].x, h, lip[j].y),
			Vector3(lip[i].x, h, lip[i].y), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector3.UP)
		var mid := (lip[i] + lip[j]) * 0.5
		recess.quad(Vector3(lip[i].x, h, lip[i].y), Vector3(lip[j].x, h, lip[j].y), Vector3(panel[j].x, h - sunk, panel[j].y),
			Vector3(panel[i].x, h - sunk, panel[i].y), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO,
			Vector3(-mid.x, 0.1, -mid.y))
	kit.add("gloss", body, place, tint)
	kit.add("gloss", recess, place, tint.darkened(0.12))


# Circuit board: a green board with cut corners carrying three dark chips with gold pins all round, a dozen small
# dark parts with gold ends, a grey crystal and a dark coil block; bundles of gold traces run from the chips with 45
# degree bends to round pads along the front edge and to the sides. At its edges: a gold D connector on the right,
# gold edge fingers at the back, and grey pin headers with gold pins sticking out.
static func _circuit(kit: ModelKit, color: Color) -> void:
	var top := 0.05
	kit.add("paint", ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(1.0, 0.98), 0.06), top, 0.01), Transform3D.IDENTITY,
		color)
	var chip := DARK.darkened(0.3)
	_chip(kit, Vector2(0.02, -0.15), Vector2(0.24, 0.24), 7, 7, top, chip)
	_chip(kit, Vector2(-0.21, 0.12), Vector2(0.27, 0.16), 4, 8, top, chip)
	_chip(kit, Vector2(-0.3, -0.33), Vector2(0.14, 0.14), 5, 5, top, chip)
	for c: Array in [[0.3, -0.2, 0.16, 0.1, 0.0], [0.24, 0.3, 0.09, 0.06, 0.0], [0.36, 0.33, 0.08, 0.05, 0.5],
			[0.02, 0.37, 0.07, 0.05, 0.0], [0.13, 0.4, 0.05, 0.03, 0.0], [-0.44, -0.04, 0.07, 0.05, 0.0],
			[-0.12, -0.42, 0.05, 0.03, 0.0], [0.25, -0.4, 0.05, 0.03, 0.0], [0.2, 0.08, 0.06, 0.04, 0.0],
			[-0.05, 0.25, 0.05, 0.03, 0.0], [0.41, -0.06, 0.05, 0.03, 0.0], [-0.42, 0.33, 0.05, 0.03, 0.0]]:
		var tall: float = 0.07 if c[2] > 0.12 else 0.03
		kit.add("paint", ModelKit.box(c[2], tall, c[3], 0.004), ModelKit.at(c[0], top, c[1], c[4]), chip)
		for s: float in [-1.0, 1.0]:
			kit.add("paint", ModelKit.box(0.014, tall * 0.7, c[3] * 0.9), ModelKit.at(c[0], top, c[1], c[4]) *
				ModelKit.at(s * (c[2] * 0.5 + 0.005), 0.0, 0.0), GOLD)
	kit.add("metal", ModelKit.box(0.06, 0.06, 0.06, 0.008), ModelKit.at(-0.25, top, 0.34), STEEL)
	kit.add("metal", ModelKit.box(0.04, 0.07, 0.04, 0.006), ModelKit.at(0.17, top, -0.0), STEEL)
	# traces: polylines on the board, from chip pins out to pads and edges
	var lines := []
	for k in 6:
		var x := -0.06 + k * 0.03
		lines.append([Vector2(x, -0.02), Vector2(x, 0.18 - k * 0.012), Vector2(x - 0.14 + k * 0.02, 0.32 - k * 0.012),
			Vector2(x - 0.14 + k * 0.02, 0.43)])
	for k in 5:
		var z := -0.24 + k * 0.03
		lines.append([Vector2(0.15, z), Vector2(0.3, z), Vector2(0.38, z - 0.08), Vector2(0.47, z - 0.08)])
	for k in 4:
		var x := -0.3 + k * 0.035
		lines.append([Vector2(x, 0.21), Vector2(x, 0.3), Vector2(x + 0.06, 0.36), Vector2(x + 0.06, 0.43)])
	for k in 4:
		var z := -0.24 + k * 0.03
		lines.append([Vector2(-0.11, z), Vector2(-0.18, z), Vector2(-0.24, z + 0.06), Vector2(-0.24, 0.03)])
	for k in 3:
		var x := -0.34 + k * 0.03
		lines.append([Vector2(x, -0.25), Vector2(x, -0.1), Vector2(x - 0.08, -0.02), Vector2(-0.46, -0.02 + k * 0.0)])
	for k in 4:
		var z := 0.2 + k * 0.03
		lines.append([Vector2(0.12, z - 0.12), Vector2(0.28, z), Vector2(0.44, z)])
	for line: Array in lines:
		_trace(kit, line, top + 0.002, 0.011, GOLD)
	for k in 9:
		kit.add("paint", _flat(ModelKit.ngon(8, 0.016)), ModelKit.at(-0.2 + k * 0.035, top + 0.003, 0.445), GOLD)
	# edges: D connector (right), fingers (back), pin headers
	kit.add("metal", ModelKit.box(0.11, 0.08, 0.3, 0.025), ModelKit.at(0.52, 0.0, 0.08), GOLD)
	kit.add("paint", ModelKit.box(0.02, 0.045, 0.24, 0.006), ModelKit.at(0.575, 0.017, 0.08), DARK.darkened(0.4))
	for k in 9:
		kit.add("metal", ModelKit.box(0.012, 0.012, 0.012), ModelKit.at(0.585, 0.035, -0.02 + k * 0.025), GOLD)
	for k in 4:
		kit.add("metal", ModelKit.box(0.07, 0.012, 0.11), ModelKit.at(0.06 + k * 0.085, 0.02, -0.52), GOLD)
	for h: Array in [[Vector2(-0.3, -0.47), 0.0, 3], [Vector2(-0.47, 0.18), PI * 0.5, 4], [Vector2(-0.3, 0.47), PI, 4],
			[Vector2(0.4, -0.45), 0.0, 3]]:
		var place := ModelKit.at(h[0].x, top, h[0].y, h[1])
		kit.add("metal", ModelKit.box(0.2, 0.035, 0.04, 0.006), place, STEEL)
		for k: int in h[2]:
			kit.add("metal", ModelKit.box(0.016, 0.016, 0.1), place * ModelKit.at(-0.06 + k * 0.12 / (h[2] - 1), 0.01,
				-0.05), GOLD)


## A dark chip `size` across on the board at `at` (x, z) with its base on `y`, and gold pins round it: `nx` along
## each x side and `nz` along each z side.
static func _chip(kit: ModelKit, at: Vector2, size: Vector2, nx: int, nz: int, y: float, tint: Color) -> void:
	kit.add("paint", ModelKit.box(size.x, 0.035, size.y, 0.006), ModelKit.at(at.x, y, at.y), tint)
	for k in nx:
		var x := at.x - size.x * 0.4 + size.x * 0.8 * k / maxf(nx - 1, 1)
		for s: float in [-1.0, 1.0]:
			kit.add("paint", ModelKit.box(0.012, 0.012, 0.035), ModelKit.at(x, y, at.y + s * (size.y * 0.5 + 0.01)), GOLD)
	for k in nz:
		var z := at.y - size.y * 0.4 + size.y * 0.8 * k / maxf(nz - 1, 1)
		for s: float in [-1.0, 1.0]:
			kit.add("paint", ModelKit.box(0.035, 0.012, 0.012), ModelKit.at(at.x + s * (size.x * 0.5 + 0.01), y, z), GOLD)


## A flat gold trace `w` wide along the polyline `points` (x, z) at height `y`.
static func _trace(kit: ModelKit, points: Array, y: float, w: float, tint: Color) -> void:
	for k in points.size() - 1:
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var mid := (a + b) * 0.5
		kit.add("paint", _flat(ModelKit.rect(w, a.distance_to(b) + w)), ModelKit.at(mid.x, y, mid.y,
			atan2(b.x - a.x, b.y - a.y)), tint)


# Seal: a wide flat dark ring with chamfered edges round a raised orange inner ring.
static func _seal(kit: ModelKit, color: Color) -> void:
	kit.add("paint", ModelKit.lathe(PackedVector2Array([Vector2(0.37, 0.0), Vector2(0.5, 0.0), Vector2(0.56, 0.05),
		Vector2(0.56, 0.15), Vector2(0.5, 0.2), Vector2(0.37, 0.2), Vector2(0.37, 0.0)]), 18), Transform3D.IDENTITY,
		color)
	kit.add("paint", ModelKit.lathe(PackedVector2Array([Vector2(0.28, 0.01), Vector2(0.37, 0.01), Vector2(0.37, 0.19),
		Vector2(0.28, 0.19), Vector2(0.28, 0.01)]), 18), Transform3D.IDENTITY, ORANGE)


# Motor: a twelve-sided blue-grey body lying along its shaft, with seam lines and a chamfered back end, a thick
# orange front cap with a raised hub, four bolts and a hexagonal steel shaft; a grey lifting eye on top, a dark
# terminal box on its shoulder and a small blue light by the cap; on a grey foot web over a base plate with four
# bolt holes.
static func _motor(kit: ModelKit, color: Color) -> void:
	var y := 0.38
	var r := 0.29
	var along := func(z: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, y, z))
	var foot := GREY.darkened(0.1)
	kit.add("paint", ModelKit.box(0.52, 0.05, 0.6, 0.012), ModelKit.at(0.0, 0.0, -0.12), foot)
	for x: float in [-0.19, 0.19]:
		for z: float in [-0.36, 0.12]:
			kit.add("paint", _flat(ModelKit.ngon(6, 0.026)), ModelKit.at(x, 0.052, z), DARK.darkened(0.4))
	kit.add("paint", ModelKit.loft(ModelKit.rect(0.36, 0.34), ModelKit.rect(0.2, 0.34), 0.1), ModelKit.at(0.0, 0.05,
		-0.12), foot)
	var body := color.lightened(0.15)
	kit.add("paint", _cyl(r, 0.7, 12, 0.045), along.call(-0.5), body)
	for z: float in [-0.4, 0.17]:
		kit.add("paint", _cyl(r + 0.004, 0.014, 12), along.call(z), body.darkened(0.18))
	kit.add("paint", _cyl(r + 0.015, 0.17, 12, 0.025), along.call(0.19), ORANGE)
	kit.add("paint", _cyl(0.13, 0.05, 12, 0.012), along.call(0.35), ORANGE.darkened(0.06))
	kit.add("metal", _cyl(0.05, 0.27, 6), along.call(0.36), STEEL)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		kit.add("metal", _cyl(0.022, 0.016, 6), along.call(0.355) * ModelKit.at(cos(a) * 0.23, 0.0, sin(a) * 0.23), GREY)
	kit.add("metal", _cyl(0.035, 0.03, 6), ModelKit.at(0.0, y + r - 0.01, 0.1), GREY)
	kit.add("metal", ModelKit.ring(0.03, 0.052, 0.024, 8), Transform3D(Basis(Vector3.BACK, PI * 0.5),
		Vector3(0.012, y + r + 0.07, 0.1)), STEEL)
	kit.add("paint", ModelKit.box(0.14, 0.1, 0.15, 0.015), Transform3D(Basis(Vector3.BACK, 0.75),
		Vector3(-0.17, y + 0.17, 0.06)), DARK)
	kit.add("glow", ModelKit.box(0.012, 0.045, 0.012), Transform3D(Basis(Vector3.BACK, -0.55),
		Vector3(0.25, y + 0.15, 0.12)), Color("4aa8ff"))


# Solar cell: a blue cell panel ruled with white lines in a white frame with orange corners, tilted up on a grey
# bracket over a dark plate on an orange base, with two cyan lights on its lower edge.
static func _solar_cell(kit: ModelKit, color: Color) -> void:
	kit.add("paint", ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(0.92, 0.74), 0.06), 0.08, 0.02),
		Transform3D.IDENTITY, ORANGE)
	kit.add("paint", ModelKit.box(0.76, 0.05, 0.58, 0.01), ModelKit.at(0.0, 0.08, 0.0), DARK)
	for x: float in [-0.3, 0.3]:
		for s: float in [-1.0, 1.0]:
			kit.add("metal", ModelKit.box(0.05, 0.36, 0.06), Transform3D(Basis(Vector3.RIGHT, -s * 0.42),
				Vector3(x, 0.12, s * 0.15)), STEEL)
		kit.add("metal", _cyl(0.05, 0.04, 8), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.02, 0.44, 0.0)),
			DARK)
	var tilt := Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0.0, 0.44, 0.0))
	kit.add("paint", ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(0.86, 0.68), 0.06), 0.06, 0.015), tilt, WHITE)
	kit.add("paint", ModelKit.box(0.68, 0.012, 0.5), tilt * ModelKit.at(0.0, 0.06, -0.02), color.darkened(0.15))
	for k in 3:
		kit.add("paint", ModelKit.box(0.006, 0.006, 0.5), tilt * ModelKit.at(-0.17 + k * 0.17, 0.072, -0.02), WHITE)
	for k in 4:
		kit.add("paint", ModelKit.box(0.68, 0.006, 0.006), tilt * ModelKit.at(0.0, 0.072, -0.2 + k * 0.12), WHITE)
	for x: float in [-0.43, 0.43]:
		for z: float in [-0.33, 0.33]:
			kit.add("paint", ModelKit.box(0.1, 0.06, 0.1, 0.01), tilt * ModelKit.at(x * 0.95, 0.0, z * 0.95), ORANGE)
	for x: float in [-0.12, 0.12]:
		kit.add("glow", ModelKit.box(0.1, 0.02, 0.02), tilt * ModelKit.at(x, 0.03, 0.335), CYAN)


# Pressure tank: a white tank lying on its side with two orange bands, on orange saddle feet, with a grey valve
# wheel on top and a grey pipe at one end.
static func _ptank(kit: ModelKit, _color: Color) -> void:
	var lying := func(x: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x, 0.4, 0.0))
	kit.add("paint", _capsule(0.3, 0.66, 0.2, 0.2), lying.call(-0.53), WHITE)
	for x: float in [-0.24, 0.18]:
		kit.add("paint", _cyl(0.306, 0.08, SIDES), lying.call(x), ORANGE)
		kit.add("paint", ModelKit.box(0.12, 0.2, 0.44, 0.02), ModelKit.at(x + 0.04, 0.0, 0.0), ORANGE)
	kit.add("metal", _cyl(0.04, 0.1, 8), ModelKit.at(0.0, 0.68, 0.0), STEEL)
	kit.add("metal", ModelKit.ring(0.06, 0.1, 0.03, 10), ModelKit.at(0.0, 0.78, 0.0), STEEL)
	kit.add("metal", ModelKit.box(0.18, 0.02, 0.025), ModelKit.at(0.0, 0.785, 0.0), STEEL)
	kit.add("metal", ModelKit.box(0.16, 0.05, 0.05), ModelKit.at(-0.6, 0.38, 0.12), GREY)
	kit.add("metal", ModelKit.box(0.05, 0.05, 0.24), ModelKit.at(-0.66, 0.38, 0.0), GREY)


# Reactor core: a dark cylinder with an orange band and a white collar on an orange eight-sided base, with four
# glowing green rods standing out of its top.
static func _reactor(kit: ModelKit, color: Color) -> void:
	kit.add("paint", ModelKit.prism(ModelKit.ngon(8, 0.44), 0.08, 0.02), Transform3D.IDENTITY, ORANGE)
	kit.add("paint", ModelKit.prism(ModelKit.ngon(8, 0.36), 0.06, 0.01), ModelKit.at(0.0, 0.08, 0.0), DARK)
	kit.add("metal", _cyl(0.32, 0.06, SIDES, 0.015), ModelKit.at(0.0, 0.14, 0.0), STEEL)
	kit.add("paint", _cyl(0.29, 0.56, SIDES), ModelKit.at(0.0, 0.2, 0.0), GREY)
	kit.add("paint", _cyl(0.296, 0.17, SIDES), ModelKit.at(0.0, 0.38, 0.0), ORANGE)
	kit.add("paint", _cyl(0.34, 0.22, SIDES, 0.03), ModelKit.at(0.0, 0.74, 0.0), WHITE)
	kit.add("paint", _cyl(0.25, 0.01, SIDES), ModelKit.at(0.0, 0.96, 0.0), DARK)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		kit.add("glow", ModelKit.prism(ModelKit.ngon(6, 0.065), 0.26 + k * 0.035, 0.02),
			ModelKit.at(cos(a) * 0.15, 0.94, sin(a) * 0.15, a), color.darkened(0.15))
	kit.add("glow", _cyl(0.03, 0.02, 8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.85, 0.34)), LED)


# Rocket nozzle: a tall grey bell, steep and then narrower, rising from a short skirt edged with two light raised
# rings and ringed with small bolts at its foot, pinched at a narrow throat under a thick orange cup with a cream
# inside.
static func _nozzle(kit: ModelKit, color: Color) -> void:
	kit.add("metal", ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.43, 0.0), Vector2(0.425, 0.16),
		Vector2(0.405, 0.2), Vector2(0.28, 0.62), Vector2(0.17, 0.9), Vector2(0.115, 0.96), Vector2(0.115, 0.995),
		Vector2(0.0, 0.995)]), 16), Transform3D.IDENTITY, color)
	for ring: Array in [[0.0, 0.045, 0.452], [0.155, 0.04, 0.442]]:
		kit.add("metal", _cyl(ring[2], ring[1], 16, 0.008), ModelKit.at(0.0, ring[0], 0.0), color.lightened(0.28))
	for k in 8:
		var a := k * TAU / 8.0 + PI / 16.0
		kit.add("metal", _cyl(0.018, 0.022, 6), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5),
			Vector3(sin(a) * 0.444, 0.022, cos(a) * 0.444)), GREY)
	kit.add("paint", ModelKit.lathe(PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.27, 0.03), Vector2(0.285, 0.165),
		Vector2(0.275, 0.185), Vector2(0.225, 0.185)]), 16), ModelKit.at(0.0, 0.98, 0.0), ORANGE)
	kit.add("paint", ModelKit.lathe(PackedVector2Array([Vector2(0.225, 0.185), Vector2(0.19, 0.05), Vector2(0.0, 0.04)]), 16),
		ModelKit.at(0.0, 0.98, 0.0), Color("efe9dc"))


# Nutrient pack: a flat pale-grey pouch with broad chamfers round its front and back faces, narrowing at its cut
# corners to a grey spout with a dark collar; a wide orange band round its middle carries a white wheat ear, with a
# green light above it.
static func _nutrient_pack(kit: ModelKit, color: Color) -> void:
	var thick := 0.2
	var front := thick * 0.5
	var outline := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.31, 0.11), Vector2(0.31, 0.7), Vector2(0.2, 0.86),
			Vector2(0.08, 0.88), Vector2(-0.08, 0.88), Vector2(-0.2, 0.86), Vector2(-0.31, 0.7), Vector2(-0.31, 0.11)]:
		outline.append(Vector2(q.x, -q.y))
	kit.add("paint", _upright(outline, thick, 0.07), ModelKit.at(0.0, 0.0, -front), color.lightened(0.15))
	kit.add("paint", ModelKit.prism(ModelKit.cut_corners(ModelKit.rect(0.635, thick + 0.016), 0.07), 0.33, 0.0),
		ModelKit.at(0.0, 0.27, 0.0), ORANGE)
	var face := Basis(Vector3.RIGHT, PI * 0.5)
	var mark := front + 0.009
	kit.add("paint", _flat(ModelKit.rect(0.016, 0.2)), Transform3D(face, Vector3(0.0, 0.4, mark)), WHITE)
	var grain := PackedVector2Array([Vector2(0.0, -0.036), Vector2(0.017, 0.0), Vector2(0.0, 0.036), Vector2(-0.017, 0.0)])
	for k in 4:
		for s: float in [-1.0, 1.0]:
			kit.add("paint", _flat(grain), Transform3D(face * Basis(Vector3.UP, s * 0.6),
				Vector3(s * 0.026, 0.42 + k * 0.038, mark)), WHITE)
	kit.add("paint", _flat(grain), Transform3D(face, Vector3(0.0, 0.56, mark)), WHITE)
	kit.add("glow", _cyl(0.02, 0.012, 8), _turn(Vector3.RIGHT, PI * 0.5, Vector3(0.0, 0.655, front - 0.003)), LED)
	kit.add("paint", _cyl(0.062, 0.025, 8), ModelKit.at(0.0, 0.87, 0.0), DARK)
	kit.add("metal", _cyl(0.055, 0.1, 8, 0.015), ModelKit.at(0.0, 0.89, 0.0), WHITE.darkened(0.1))


# Fabricator kit: a white case standing on corner feet with dark pads, its lid's top edges broadly chamfered over an
# orange seam band; two orange straps run over the lid and down the front and back, each with a grey buckle below
# the seam; a grey-bezelled cyan screen on the front shows a wrench and a gear; a grey U handle sits on the lid.
static func _fabricator_kit(kit: ModelKit) -> void:
	var w := 0.9
	var d := 0.86
	var case := WHITE.darkened(0.02)
	kit.add("paint", ModelKit.box(w, 0.53, d, 0.02), ModelKit.at(0.0, 0.07, 0.0), case)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := ModelKit.at(x * (w * 0.5 - 0.08), 0.0, z * (d * 0.5 - 0.08))
			kit.add("paint", ModelKit.box(0.16, 0.08, 0.16, 0.01), at, case)
			kit.add("paint", ModelKit.box(0.14, 0.012, 0.14), at, DARK.darkened(0.3))
	kit.add("paint", ModelKit.box(w + 0.02, 0.035, d + 0.02, 0.006), ModelKit.at(0.0, 0.6, 0.0), ORANGE)
	var lid := ModelKit.cut_corners(ModelKit.rect(w, d), 0.02)
	var top := ModelKit.prism(lid, 0.15)
	top.merge(_lifted(ModelKit.loft(lid, ModelKit.cut_corners(ModelKit.rect(w - 0.14, d - 0.14), 0.02), 0.08), 0.15))
	kit.add("paint", top, ModelKit.at(0.0, 0.635, 0.0), case)
	var slope := atan2(0.08, 0.07)
	for x: float in [-0.24, 0.24]:
		kit.add("paint", ModelKit.box(0.1, 0.012, d - 0.14), ModelKit.at(x, 0.865, 0.0), ORANGE)
		for s: float in [-1.0, 1.0]:
			kit.add("paint", ModelKit.box(0.1, 0.012, 0.11), Transform3D(Basis(Vector3.RIGHT, s * slope),
				Vector3(x, 0.82, s * (d * 0.5 - 0.033))), ORANGE)
			kit.add("paint", ModelKit.box(0.1, 0.72, 0.012), ModelKit.at(x, 0.07, s * (d * 0.5 + 0.004)), ORANGE)
		kit.add("metal", ModelKit.box(0.15, 0.075, 0.03, 0.01), ModelKit.at(x, 0.4, d * 0.5 + 0.012), GREY)
		kit.add("paint", ModelKit.box(0.11, 0.035, 0.032), ModelKit.at(x, 0.42, d * 0.5 + 0.012), DARK)
	kit.add("metal", ModelKit.box(0.25, 0.2, 0.02, 0.012), ModelKit.at(0.0, 0.3, d * 0.5 + 0.005), GREY)
	kit.add("glow", ModelKit.box(0.21, 0.16, 0.01), ModelKit.at(0.0, 0.32, d * 0.5 + 0.015), Color("35c8e0"))
	var screen := Basis(Vector3.RIGHT, PI * 0.5)
	var on := d * 0.5 + 0.021
	var ink := Color("1d6f80")
	kit.add("paint", _flat(ModelKit.rect(0.02, 0.1)), Transform3D(screen * Basis(Vector3.UP, 0.75), Vector3(-0.035, 0.4, on)),
		ink)
	kit.add("paint", _flat(ModelKit.ngon(6, 0.022)), Transform3D(screen, Vector3(-0.07, 0.435, on)), ink)
	kit.add("paint", _flat(ModelKit.ngon(8, 0.03)), Transform3D(screen, Vector3(0.05, 0.41, on)), ink)
	kit.add("paint", _flat(ModelKit.rect(0.12, 0.008)), Transform3D(screen, Vector3(0.02, 0.355, on)), ink)
	for x: float in [-0.13, 0.13]:
		kit.add("metal", ModelKit.box(0.065, 0.025, 0.065, 0.008), ModelKit.at(x, 0.87, 0.0), GREY)
		kit.add("metal", ModelKit.box(0.04, 0.1, 0.04, 0.006), ModelKit.at(x, 0.89, 0.0), STEEL)
	kit.add("metal", ModelKit.box(0.3, 0.04, 0.045, 0.01), ModelKit.at(0.0, 0.975, 0.0), STEEL)


# O2 canister: a slim white canister with a glowing cyan band and an orange band low down, on a dark foot ring, with
# a steel valve and gauge on top.
static func _o2_canister(kit: ModelKit, _color: Color) -> void:
	kit.add("paint", _cyl(0.21, 0.12, SIDES, 0.02), Transform3D.IDENTITY, DARK)
	kit.add("paint", _capsule(0.2, 0.68, 0.14, 0.0), ModelKit.at(0.0, 0.1, 0.0), WHITE)
	kit.add("paint", _cyl(0.206, 0.1, SIDES), ModelKit.at(0.0, 0.2, 0.0), ORANGE)
	kit.add("glow", _cyl(0.206, 0.05, SIDES), ModelKit.at(0.0, 0.6, 0.0), CYAN)
	_valve(kit, Vector3(0.0, 0.92, 0.0), STEEL)
	kit.add("metal", _cyl(0.05, 0.02, 10), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 1.07, 0.06)), WHITE)


# Nutrient paste: a swirl of olive-green paste piped onto a white faceted plate, its ridges winding up to a small
# peak. The plate has a flat rim and a shallow sunk middle.
static func _paste(kit: ModelKit, color: Color) -> void:
	kit.add("paint", ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(0.6, 0.06),
		Vector2(0.6, 0.1), Vector2(0.585, 0.115), Vector2(0.53, 0.115), Vector2(0.47, 0.07), Vector2(0.0, 0.07)]), 20),
		Transform3D.IDENTITY, WHITE)
	var green := Color("84923a").lerp(color, 0.12)
	var ridges := 5
	var per := 6
	var steps := 16
	var rings: Array[PackedVector3Array] = []
	for k in steps:
		var f := float(k) / steps
		var r := 0.4 * pow(1.0 - f, 0.85) * (1.0 + 0.55 * f * (1.0 - f)) + 0.012
		var deep := 0.34 * sin(minf(f * 4.0 + 0.35, 1.0) * PI * 0.5)
		var ring := PackedVector3Array()
		for i in ridges * per:
			var a := TAU * i / (ridges * per) + f * 3.3
			var bulge := absf(sin(PI * (i % per) / per))
			var d := r * (1.0 - deep * (1.0 - bulge))
			ring.append(Vector3(cos(a) * d, 0.07 + 0.52 * f, sin(a) * d))
		rings.append(ring)
	var g := ModelKit.Geo.new()
	for k in steps:
		for i in ridges * per:
			var j := (i + 1) % (ridges * per)
			var low := rings[k]
			var out := Vector3(low[i].x + low[j].x, 0.12, low[i].z + low[j].z)
			if k == steps - 1:
				g.tri(low[i], low[j], Vector3(0.0, 0.61, 0.0), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, out)
			else:
				g.quad(low[j], rings[k + 1][j], rings[k + 1][i], low[i], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO,
					Vector2.ZERO, out)
	kit.add("gloss", g, Transform3D.IDENTITY, green)


# Basalt fibre: a spool of dark basalt fibre standing between grey flanges, its windings ridged, with two lighter
# bands.
static func _basalt_fibre(kit: ModelKit, color: Color) -> void:
	for y: float in [0.0, 0.62]:
		kit.add("metal", _cyl(0.46, 0.07, 12, 0.015), ModelKit.at(0.0, y, 0.0), STEEL)
	kit.add("metal", ModelKit.ring(0.08, 0.15, 0.06, 12), ModelKit.at(0.0, 0.69, 0.0), STEEL.darkened(0.1))
	kit.add("paint", _cyl(0.38, 0.55, 12), ModelKit.at(0.0, 0.07, 0.0), color)
	for k in 11:
		kit.add("paint", _cyl(0.384, 0.012, 12), ModelKit.at(0.0, 0.1 + k * 0.047, 0.0), color.darkened(0.25))
	for y: float in [0.24, 0.42]:
		kit.add("paint", _cyl(0.388, 0.065, 12), ModelKit.at(0.0, y, 0.0), color.lightened(0.38))


# Clay soil: a deep square grey tray with cut corners, heaped with lumpy faceted brown soil that rises a little above
# its rim in the middle, with small clods lying on it.
static func _clay_soil(kit: ModelKit, color: Color) -> void:
	var outline := ModelKit.cut_corners(ModelKit.rect(1.0, 1.0), 0.08)
	kit.add("metal", ModelKit.prism(outline, 0.27, 0.012, [ModelKit.inset(outline, 0.07)]), Transform3D.IDENTITY,
		STEEL.darkened(0.05))
	kit.add("metal", ModelKit.prism(ModelKit.inset(outline, 0.06), 0.05), Transform3D.IDENTITY, STEEL.darkened(0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var half := 0.44
	var n := 9
	var heights := []
	for i in n:
		var row := []
		for j in n:
			var x := -half + 2.0 * half * i / (n - 1)
			var z := -half + 2.0 * half * j / (n - 1)
			var edge := maxf(absf(x), absf(z)) / half
			row.append(0.2 + 0.1 * pow(1.0 - edge, 0.7) + rng.randf_range(-0.018, 0.018))
		heights.append(row)
	var soil := ModelKit.Geo.new()
	var p := func(i: int, j: int) -> Vector3:
		return Vector3(-half + 2.0 * half * i / (n - 1), heights[i][j], -half + 2.0 * half * j / (n - 1))
	for i in n - 1:
		for j in n - 1:
			soil.tri(p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector3.UP)
			soil.tri(p.call(i, j), p.call(i + 1, j + 1), p.call(i, j + 1), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector3.UP)
	kit.add("paint", soil, Transform3D.IDENTITY, color)
	kit.add("paint", ModelKit.prism(ModelKit.inset(outline, 0.065), 0.2), Transform3D.IDENTITY, color.darkened(0.1))
	for c: Array in [[-0.2, -0.04, 0.045], [0.16, -0.14, 0.05], [0.0, -0.2, 0.025], [-0.07, 0.1, 0.022],
			[0.17, 0.1, 0.03], [-0.24, 0.22, 0.02], [0.27, -0.27, 0.018]]:
		var at := Vector2(c[0], c[1])
		var i := clampi(roundi((at.x + half) / (2.0 * half) * (n - 1)), 0, n - 1)
		var j := clampi(roundi((at.y + half) / (2.0 * half) * (n - 1)), 0, n - 1)
		kit.add("paint", _ball(c[2], 7, 4), ModelKit.at(at.x, heights[i][j] + c[2] * 0.35, at.y, rng.randf() * TAU,
			Vector3(1.0, 0.75, 1.0)), color.darkened(0.12))


# Sulfate fertiliser: a pale yellow paper sack, its sides crumpled into uneven facets, bulging a little at the middle
# and narrowing to a flattened top folded over twice towards the back; a green label band round its middle follows
# the crumples and carries a darker green mark.
static func _fertiliser(kit: ModelKit, color: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# rings up the sack: height, width, depth
	var rings := [[0.0, 0.5, 0.3], [0.07, 0.6, 0.38], [0.24, 0.64, 0.41], [0.46, 0.63, 0.4], [0.64, 0.6, 0.36],
		[0.74, 0.58, 0.26], [0.8, 0.58, 0.1]]
	var outlines: Array[PackedVector2Array] = []
	for r: Array in rings:
		var o := ModelKit.cut_corners(ModelKit.rect(r[1], r[2]), minf(0.07, r[2] * 0.3))
		for k in o.size():
			o[k] += Vector2(rng.randf_range(-0.014, 0.014), rng.randf_range(-0.012, 0.012))
		outlines.append(o)
	var sack := ModelKit.Geo.new()
	for k in rings.size() - 1:
		sack.merge(_lifted(ModelKit.loft(outlines[k], outlines[k + 1], rings[k + 1][0] - rings[k][0],
			k == rings.size() - 2), rings[k][0]))
	kit.add("paint", sack, Transform3D.IDENTITY, color)
	kit.add("paint", ModelKit.box(0.62, 0.05, 0.22, 0.015), Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0.0, 0.78, 0.02)),
		color.darkened(0.04))
	kit.add("paint", ModelKit.box(0.59, 0.045, 0.19, 0.015), Transform3D(Basis(Vector3.RIGHT, 0.18),
		Vector3(0.0, 0.825, 0.045)), color.darkened(0.09))
	# the band hugs the crumpled sides: outlines between the rings, pushed out a little
	var at_height := func(y: float) -> PackedVector2Array:
		var k := 0
		while k < rings.size() - 2 and rings[k + 1][0] < y:
			k += 1
		var f := clampf((y - rings[k][0]) / (rings[k + 1][0] - rings[k][0]), 0.0, 1.0)
		var o := PackedVector2Array()
		for i in outlines[k].size():
			o.append(outlines[k][i].lerp(outlines[k + 1][i], f) * 1.03)
		return o
	var green := Color("4fae4a")
	var band := ModelKit.loft(at_height.call(0.25), at_height.call(0.46), 0.21, false)
	band.merge(_lifted(ModelKit.loft(at_height.call(0.46), at_height.call(0.5), 0.04, false), 0.21))
	kit.add("paint", band, ModelKit.at(0.0, 0.25, 0.0), green)
	var front := 0.0
	for q in at_height.call(0.38):
		front = maxf(front, q.y)
	var face := Basis(Vector3.RIGHT, PI * 0.5)
	var ink := green.darkened(0.35)
	for bar: Array in [[-0.1, 0.42, 0.08, 0.014], [-0.1, 0.34, 0.08, 0.014], [-0.133, 0.38, 0.014, 0.08],
			[-0.067, 0.38, 0.014, 0.08], [-0.1, 0.38, 0.03, 0.03]]:
		kit.add("paint", _flat(ModelKit.rect(bar[2], bar[3])), Transform3D(face, Vector3(bar[0], bar[1], front + 0.003)), ink)
	for stroke: Array in [[0.0, 0.37, 0.016, 0.08, 0.6], [0.055, 0.385, 0.016, 0.11, -0.55], [0.1, 0.42, 0.016, 0.045, 0.9]]:
		kit.add("paint", _flat(ModelKit.rect(stroke[2], stroke[3])), Transform3D(face * Basis(Vector3.UP, stroke[4]),
			Vector3(stroke[0], stroke[1], front + 0.003)), ink)


# Heavy tank: a big white tank with domed ends lying front to back on an orange pallet (notched cross bearers, deck
# runners and saddle blocks), bound by four dark basalt-fibre bands. On top an orange valve on a bolted flange with
# grey side pipes and a spoked handwheel; a grey elbow pipe curls down from its front dome; a green light on its side.
static func _heavy_tank(kit: ModelKit, _color: Color) -> void:
	var y := 0.55
	var r := 0.36
	for z: float in [-0.42, 0.0, 0.42]:
		for x: float in [-0.36, 0.0, 0.36]:
			kit.add("paint", ModelKit.box(0.18, 0.1, 0.14, 0.012), ModelKit.at(x, 0.0, z), ORANGE.darkened(0.12))
		kit.add("paint", ModelKit.box(0.9, 0.045, 0.14, 0.01), ModelKit.at(0.0, 0.1, z), ORANGE)
		kit.add("paint", ModelKit.box(0.5, 0.1, 0.12, 0.015), ModelKit.at(0.0, 0.145, z), ORANGE.darkened(0.05))
	for x: float in [-0.3, 0.3]:
		kit.add("paint", ModelKit.box(0.16, 0.045, 1.0, 0.01), ModelKit.at(x, 0.145, 0.0), ORANGE)
	var lying := func(z: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, y, z))
	kit.add("paint", _capsule(r, 0.76, 0.24, 0.24), lying.call(-0.62), WHITE)
	for z: float in [-0.33, -0.11, 0.11, 0.33]:
		kit.add("paint", _cyl(r + 0.01, 0.085, SIDES), lying.call(z - 0.04), Color("2e2e31"))
	var top := y + r
	kit.add("paint", _cyl(0.1, 0.03, 8, 0.008), ModelKit.at(0.0, top - 0.01, -0.08), ORANGE)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		kit.add("metal", _cyl(0.014, 0.015, 6), ModelKit.at(sin(a) * 0.075, top + 0.02, -0.08 + cos(a) * 0.075), GREY)
	kit.add("paint", _cyl(0.06, 0.1, 6), ModelKit.at(0.0, top + 0.02, -0.08), ORANGE)
	for s: float in [-1.0, 1.0]:
		_pipe(kit, [Vector3(s * 0.05, top + 0.08, -0.08), Vector3(s * 0.13, top + 0.08, -0.08),
			Vector3(s * 0.13, top + 0.02, -0.08)], 0.018, STEEL)
	kit.add("paint", _cyl(0.02, 0.08, 6), ModelKit.at(0.0, top + 0.12, -0.08), ORANGE)
	kit.add("paint", ModelKit.ring(0.085, 0.115, 0.03, 12), ModelKit.at(0.0, top + 0.19, -0.08), ORANGE)
	for a: float in [PI * 0.25, -PI * 0.25]:
		kit.add("paint", ModelKit.box(0.21, 0.02, 0.022), ModelKit.at(0.0, top + 0.195, -0.08, a), ORANGE)
	kit.add("metal", _cyl(0.025, 0.04, 6), ModelKit.at(0.0, top + 0.19, -0.08), STEEL)
	var face := 0.6
	kit.add("metal", _cyl(0.07, 0.03, 8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.12, y + 0.08, face - 0.02)),
		GREY)
	_pipe(kit, [Vector3(-0.12, y + 0.08, face), Vector3(-0.12, y + 0.08, face + 0.1), Vector3(-0.12, 0.32, face + 0.1),
		Vector3(-0.12, 0.32, face - 0.05)], 0.04, STEEL)
	kit.add("metal", _cyl(0.065, 0.03, 8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.12, 0.32, face - 0.08)),
		GREY)
	kit.add("glow", _cyl(0.022, 0.02, 8), Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(r - 0.01, y - 0.05, 0.22)),
		LED)


## A metal pipe `r` thick through `points`, with a ball at each bend.
static func _pipe(kit: ModelKit, points: Array, r: float, tint: Color) -> void:
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		kit.add("metal", _cyl(r, a.distance_to(b), 8), Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), a),
			tint)
		if k > 0:
			kit.add("metal", _ball(r * 1.08, 8, 4), ModelKit.at(a.x, a.y, a.z), tint)


# Atmosphere factory core: a glowing cyan glass tube, faceted with darker stripes, standing between two round dark
# plates with bolts on top and dark collars where the tube enters; four orange posts stand at the plates' edges and
# a yellow ring floats round the tube's middle.
static func _atmo_core(kit: ModelKit, color: Color) -> void:
	var plate := Color("4d4e55")
	kit.add("paint", _cyl(0.46, 0.13, 16, 0.025), Transform3D.IDENTITY, plate)
	kit.add("paint", _cyl(0.3, 0.06, 16, 0.012), ModelKit.at(0.0, 0.13, 0.0), plate.darkened(0.25))
	kit.add("paint", _cyl(0.46, 0.12, 16, 0.025), ModelKit.at(0.0, 0.94, 0.0), plate)
	kit.add("paint", _cyl(0.3, 0.05, 16, 0.012), ModelKit.at(0.0, 0.89, 0.0), plate.darkened(0.25))
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		kit.add("metal", _cyl(0.022, 0.018, 6), ModelKit.at(sin(a) * 0.36, 1.06, cos(a) * 0.36), GREY)
		kit.add("paint", ModelKit.box(0.085, 1.1, 0.085, 0.012), ModelKit.at(sin(a + PI * 0.25) * 0.45, -0.01,
			cos(a + PI * 0.25) * 0.45, a + PI * 0.25), ORANGE)
	kit.add("glow", _cyl(0.2, 0.7, 12), ModelKit.at(0.0, 0.19, 0.0), color.darkened(0.08))
	for k in 6:
		var a := k * TAU / 6.0 + PI / 12.0
		kit.add("paint", ModelKit.box(0.035, 0.7, 0.012), ModelKit.at(sin(a) * 0.2, 0.19, cos(a) * 0.2, a),
			color.darkened(0.45))
	kit.add("paint", ModelKit.ring(0.27, 0.33, 0.1, 16), ModelKit.at(0.0, 0.5, 0.0), MachineModels.SULFUR)


## Lights, screens and cores: each part shines in its own vertex colour, so one draw can hold a green light and a
## cyan screen.
static func _glow_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform float energy = 0.9;
void fragment() {
	vec3 c = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, step(COLOR.rgb, vec3(0.04045)));
	ALBEDO = c;
	EMISSION = c * energy;
	ROUGHNESS = 0.3;
}
"""
	return shader


## A `sides`-sided cylinder of radius `r` and height `h` standing on the origin, its edges chamfered by `bevel`. Its
## facets line up with `_capsule`'s, so a band round a tank sits flat on it.
static func _cyl(r: float, h: float, sides: int, bevel := 0.0) -> ModelKit.Geo:
	var b := minf(bevel, minf(r, h) * 0.4)
	if b <= 0.0:
		return ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, h), Vector2(0.0, h)]), sides)
	return ModelKit.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(r - b, 0.0), Vector2(r, b), Vector2(r, h - b),
		Vector2(r - b, h), Vector2(0.0, h)]), sides)


## A closed tank of radius `r` standing on the origin: a domed bottom `low` tall (flat when 0), a straight side
## `body` tall and a domed top `top` tall.
static func _capsule(r: float, body: float, top: float, low: float) -> ModelKit.Geo:
	var p := PackedVector2Array()
	if low > 0.0:
		for k in 4:
			var t := float(k) / 3.0 * PI * 0.5
			p.append(Vector2(sin(t) * r, low * (1.0 - cos(t))))
	else:
		p.append_array([Vector2(0.0, 0.0), Vector2(r, 0.0)])
	for k in 4:
		var t := float(k) / 3.0 * PI * 0.5
		p.append(Vector2(cos(t) * r, low + body + sin(t) * top))
	p.append(Vector2(0.0, low + body + top))
	return ModelKit.lathe(p, SIDES)


## A faceted ball of radius `r` centred on the origin.
static func _ball(r: float, sides: int, rings: int) -> ModelKit.Geo:
	var p := PackedVector2Array()
	for k in rings + 1:
		var t := float(k) / rings * PI
		p.append(Vector2(sin(t) * r, -cos(t) * r))
	return ModelKit.lathe(p, sides)


## A flat outline lying on y = 0, facing up: a fleck or a painted mark.
static func _flat(points: PackedVector2Array) -> ModelKit.Geo:
	var g := ModelKit.Geo.new()
	for i in range(1, points.size() - 1):
		g.tri(Vector3(points[0].x, 0.0, points[0].y), Vector3(points[i].x, 0.0, points[i].y),
			Vector3(points[i + 1].x, 0.0, points[i + 1].y), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector3.UP)
	return g


## `geo` moved up by `y` (in place) and returned, to stack lofts.
static func _lifted(geo: ModelKit.Geo, y: float) -> ModelKit.Geo:
	for i in geo.verts.size():
		geo.verts[i].y += y
	return geo


## A flat outline stood up: `points` (x, z) become (x, y) and the slab is `thick` deep towards +Z from z = 0, its
## lowest point on y = 0.
static func _upright(points: PackedVector2Array, thick: float, bevel: float, holes: Array = []) -> ModelKit.Geo:
	var g := ModelKit.prism(points, thick, bevel, holes)
	var low := INF
	for p in points:
		low = minf(low, -p.y)
	var turn := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -low, 0.0))
	for i in g.verts.size():
		g.verts[i] = turn * g.verts[i]
	return g


## A placement turned `angle` about `axis` and moved to `at`.
static func _turn(axis: Vector3, angle: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis(axis, angle), at)


## A grey tank valve standing on `at`: a neck, a block, a cross handle and a side outlet.
static func _valve(kit: ModelKit, at: Vector3, tint: Color) -> void:
	kit.add("metal", _cyl(0.055, 0.1, 8), ModelKit.at(at.x, at.y, at.z), tint)
	kit.add("metal", ModelKit.box(0.1, 0.1, 0.1, 0.015), ModelKit.at(at.x, at.y + 0.1, at.z), tint)
	kit.add("metal", _cyl(0.02, 0.05, 6), ModelKit.at(at.x, at.y + 0.2, at.z), tint.darkened(0.15))
	kit.add("metal", ModelKit.ring(0.06, 0.1, 0.03, 10), ModelKit.at(at.x, at.y + 0.24, at.z), tint.darkened(0.15))
	kit.add("metal", ModelKit.box(0.18, 0.02, 0.025), ModelKit.at(at.x, at.y + 0.245, at.z), tint.darkened(0.15))
	kit.add("metal", _cyl(0.03, 0.1, 8), _turn(Vector3.BACK, -PI * 0.5, Vector3(at.x + 0.04, at.y + 0.15, at.z)),
		tint.darkened(0.1))
