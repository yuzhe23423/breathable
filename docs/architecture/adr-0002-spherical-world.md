# ADR-0002: Spherical world: a 5 km Mars of streamed ground tiles, sites wrapped onto the curve

## Status

Accepted (2026-12-16, by the user). Supersedes ADR-0001's "only the current site is in the tree, others detached";
ADR-0001's `SiteWorld` per site, game-wide systems on the root and `site_changed` stay.

## Date

2026-12-16

## Last Verified

2026-12-16 (against the spike `prototypes/walkable-planet-spike-2026-12-16/`, Godot 4.7.2, AMD Radeon Pro 555)

## Decision Makers

User (approves; chose wrapping the sites onto the curve over flat slabs, 2026-12-16), Claude (drafted)

## Summary

Mars becomes a sphere of 5,000 m radius shaped by NASA's MOLA elevation map, drawn as a cube-sphere quadtree of ground
tiles built on worker threads, with all five sites at their real latitude and longitude. Each site's ground is wrapped
onto the curve: its height and colour are still defined in its own local map (metres east and south of its landing
zone), but every point, deposit, machine and base piece is placed on the sphere by distance and bearing from the site's
centre, upright to the planet's centre. Sites far from the player stop processing, and one tilted sun gives every place
its own local time.

## Engine Compatibility

| Field | Value |
|---|---|
| Engine | Godot 4.7.2 |
| Domain | Physics (character, collision), rendering (meshes, sky shader, environment), threading |
| Knowledge risk | MEDIUM. `CharacterBody3D` motion modes, `WorkerThreadPool`, `ArrayMesh`, `ConcavePolygonShape3D`, `Environment.fog_sky_affect` and sky shaders are not covered by `docs/engine-reference/godot/` beyond the unchanged `CharacterBody3D` snippet in `modules/physics.md`: NOT SOURCEABLE there. Verified instead by running the spike on 4.7.2 (all worked as used; one behaviour, below, did not) |
| References consulted | `docs/engine-reference/godot/VERSION.md`, `modules/physics.md` (Jolt default, `CharacterBody3D` unchanged), `modules/rendering.md` |
| Post-cutoff APIs used | none intended |
| Verification required | the spike note's four findings; a headless run with no leaked instances after tiles are freed; collision tiles added and freed while the player walks; base pieces snapped on the curve leave no gaps |

**Spike finding that shapes this ADR**: with `up_direction` set away from the planet's centre, `CharacterBody3D` in
grounded mode stopped dead on a plain 16° slope (zero travel on every slide, Jolt). Floating mode plus the game's own
ray-cast ground check walked everywhere. The production player controller must be built that way.

## ADR Dependencies

- ADR-0001 (Accepted): `SiteWorld`, `SiteManager`, game-wide systems on the root, `site_changed`, the away simulation.
  This ADR keeps those and replaces "detach while away" and the flat world every site is built in.

## Context

### Problem Statement

`design/gdd/walkable-planet.md` makes Mars a small sphere the player can walk all the way round, with the real Mars
ground between five sites, each site wrapped onto the curve (rule 4), one real sun, and a hopper that will later fly
across the planet in view of it whole. Today each site is a flat play area with its own edge, backdrop, sky and sun,
and every system works in flat x/z metres with y up.

### Constraints

- The user's art and UI pipeline document asks to preserve existing gameplay and not rewrite systems unnecessarily.
  The user chose wrapping knowing it rewrites placement and the systems that assume a flat plane (2026-12-16); the
  rewrite is kept to positioning and orientation, and every rule those systems enforce (costs, rooms sealing, power
  ranges, deposit tables) stays as it is.
- Home's seed-7 generation must not change: its deposits and nodes keep the same local (x, z) positions.
- No save system yet; state lives for the session.
- Single-precision floats: everything stays within 5.2 km of the origin; tile meshes use their own origin.
- Visual direction: photorealistic ground, light and surfaces, as rover photographs show Mars (`design/game-brief.md`,
  Look; amended 2026-12-22 at the user's request, before that the same document's stylised low-poly, flat-shaded and
  vertex-coloured). Terrain still comes from procedural meshes, heightmaps and noise and keeps its palette as vertex
  colours, under pictures of regolith, gravel, sand and layered rock (`src/look/`). The planet must look like the same
  game.
- `standard` rigor.

### Requirements

- Walk anywhere on the sphere, over both poles and onto the far side, at full speed with no falling through.
- Average frame ≤ 16.7 ms on the ground, from 9 km up, and during a fast hop.
- Each site keeps its landforms, deposits, wreck and look, now on the curve.
- Building works anywhere a site allows it today, on the curve, with rooms that still seal.
- One sun; local time per place.

## Decision

1. **The planet frame.** `PlanetFrame` (new, static helpers, `src/planet/planet_frame.gd`): radius from
   `planet.radius` (5000 m); +y is the north pole; 0°N 0°E is +x; east longitude turns counter-clockwise seen from
   above the pole (`dir(lat, lon) = (cos lat cos lon, sin lat, −cos lat sin lon)`). It gives direction ↔ lat/lon,
   great-circle distance, and for each site its centre direction and east and south vectors. "Up" everywhere is the
   direction away from the planet's centre; there is no other up.

2. **Wrapping a site.** A site's local map (x east, z south, metres from its landing zone) maps onto the sphere by
   distance and bearing from the site's centre (an azimuthal equidistant map): the local point (x, z) is the point at
   ground distance √(x² + z²) from the centre, in the bearing given by x and z.
   `PlanetFrame.site_to_world(site, x, z, h)` returns that point raised `h` metres along its up, and `world_to_site`
   the inverse. Across a 384 m core, lengths stretch under 1% and the ground falls 15 m at the edge (30 m at a
   corner) below the site centre's tangent plane. This is the only bridge between a site's systems and the planet.

3. **The planet's ground** (`PlanetGround`, new): one function `height(dir)` in metres above the radius. On the open
   planet it is MOLA elevation (bilinear from `src/data/mola_4ppd.i16`, 1440 × 720, scaled
   `radius / 3389.5 km × planet.relief`) plus fractal noise. Inside a site it is the site's own height function at the
   wrapped local point, raised to the real ground's height at the site centre, faded into the real ground over
   `planet.blend` (400 m) by ground distance from the core (a round blend: the spike's square one showed from orbit).
   Amended 2026-12-17 at the user's request (sites still showed from above as discs of another colour): the colour
   blend's outer edge is ragged, ending up to `planet.site_edge_ragged` of the blend early by noise round the site
   (heights keep the round blend, so the walk into a site is no steeper), and from
   `planet.site_color_match_from` of the core outward the site's colours are scaled toward the real ground's tone
   round it (`planet.site_color_match` at the core's edge); the walkable core's ground is never faded.
   The site generators (`Terrain`, `SiteTerrain`) stay as the height and colour functions; their own meshes, edge
   rises, play clamps and far backdrops are no longer built.

4. **Streamed tiles** (`PlanetTiles`, new): a cube-sphere quadtree, 33 × 33 vertices per tile, split by camera
   distance (`SPLIT_K` 2.4 × tile arc), 7 levels on the open planet (finest cell about 1.9 m) and one more where a
   site's own mesh was finer (home's fine area, 1.5 m today → 0.95 m). Tile arrays are built on `WorkerThreadPool`
   tasks; the main thread uploads at most `planet.uploads_per_frame` (3) a frame; a tile shows its parent until its
   children exist; the finest tiles carry `ConcavePolygonShape3D` collision, not built while flying; skirts hide
   cracks between levels. Tiles are drawn in the game's look: flat-shaded facets with softened normals, vertex colours
   from the site's colour function inside a site and, outside, from real Mars's colour (the Viking colour mosaic,
   `src/data/mars_color_4ppd.rgb`, warmed by `planet.color_tint`) shaded by slope and height. Amended 2026-12-17 at
   the user's request ("please match the mars planet view, now just look square"): the first build coloured the
   outside by the art palette per biome box, which showed the biome boxes as squares from above.
   Amended 2026-12-22 at the user's request (photorealistic look): tiles are smooth sheets, one shared vertex per grid
   point with the slope's normal, and wear the sites' own ground surfaces and light
   (`src/look/mars_ground.gdshaderinc`); the flat-shaded facets are gone, the vertex colours stay.

5. **Everything placed on the curve.** Every object a site owns (deposits, nodes, rocks, the pod or wreck, the pad and
   hopper, machines, storage, base pieces, growables, ground paint) is positioned with `site_to_world` and stood
   upright to the planet. Systems keep their local (x, z) bookkeeping and their rules; only the line that turns a local
   position into a node transform changes. Specifically:
   - **Single objects** (a machine, a deposit, a storage unit) take the up of their own position.
   - **Base rooms** (pieces that snap together and must seal) are rigid: every piece of one connected structure shares
     the frame of the structure's first piece, placed by `site_to_world`. Over a 30 m structure the curve falls 9 cm
     from that frame, which the pieces' footings already cover; the seal check runs in that frame exactly as today.
   - **The placement ghost** ray-casts the ground along the local up, stands upright there and snaps to the grid of
     the structure it joins (or of a new one).
   - **Distances and ranges** (power poles, fill range, interaction, pull-from-storage) are measured between 3D
     positions, as now; on a 5 km sphere they differ from the local-map distance by under 1%.
   - **Storms, lights and particles** are oriented to the local up of where they are.

6. **The player controller is rewritten**: `CharacterBody3D` in `MOTION_MODE_FLOATING`, the game's own ray-cast ground
   check along the local up (capsule kept 6 cm clear), jump and gravity on that axis, a free-flight mode for
   development and the hopper, and a rescue that lifts a player who ends up under the ground. The 0.917 maximum
   climbable slope stays.

7. **Sun and time.** One `DirectionalLight3D` on the root. The sub-solar point follows the planet's rotation (one turn
   per `planet.sol_seconds`) and the 25.19° axial tilt through the Martian year, so the poles get long low sun in
   season and darkness in winter (the spike's untilted sun left both poles in permanent twilight). `DayNight` keeps the
   planet clock and gains `sun_dir()` and `local_hour(position)`; cold nights, solar output, sky and storms read the
   local sun elevation. The sky is one shader taking the local up, with fog's effect on the sky off
   (`fog_sky_affect` 0). Amended 2026-12-22: it is the sites' own sky (`src/look/sky_env_mars.gdshader`), turned to the
   local up; its horizon sinks with height, and space is black but for the thin lit rim of the air. The planet has no
   second sky.

8. **Which sites run.** All five `SiteWorld`s are in the tree. A site within `planet.active_radius` of the player
   along the ground runs; the others get `PROCESS_MODE_DISABLED` and are drawn as they are. The away simulation of
   ADR-0001 settles a site's time when it starts again. The current site is the nearest centre with
   `planet.switch_margin` hysteresis. Scene-wide group queries (`deposits` ×6, `resource_nodes` ×1) become per-site.

9. **Biomes.** A coarse biome map (`src/data/biomes.json`: the art document's five biomes as latitude and longitude
   polygons: volcanic highlands, canyon systems, polar ice, impact crater fields, dust plains) answers `biome_at(dir)`
   for the HUD's current biome and the deposit table between sites. (Tile and map colours come from the colour
   mosaic since the 2026-12-17 amendment to decision 4.)

10. **Seeing the planet.** The same quadtree draws the planet from any height; the sky turns black above about 6 km
    (`planet.space_height`). The hopper's later flight moves the camera along an arc over the same tiles; the map
    screen reads `PlanetGround` and `biome_at` for its globe and flat views.

### Architecture Diagram

```
Crater (root)
├── Player (floating controller, radial up), HUD, Screens, Map, DayNight (planet clock, tilt), Terraform, Clues
├── Sun (one light) + WorldEnvironment (local-up sky shader)
├── PlanetFrame   dir/lat-lon, site_to_world / world_to_site, up = away from centre
├── PlanetGround  height(dir): MOLA + noise, site height functions at wrapped points   ◄── biomes.json
├── PlanetTiles   cube-sphere quadtree draws everything, sites included; collision on the finest
├── SiteManager   nearest = current; far sites PROCESS_MODE_DISABLED
└── SiteWorld ×5  local (x, z) bookkeeping; each object's transform from site_to_world
```

### Key Interfaces

- `PlanetFrame.dir(lat, lon) -> Vector3`, `lat_lon(dir) -> Vector2`, `ground_distance(a, b) -> float`,
  `site_to_world(site, x, z, h) -> Vector3`, `world_to_site(site, p) -> Vector3` (x, z, h), `upright(p) -> Basis`.
- `PlanetGround.height(dir: Vector3) -> float`, `PlanetGround.biome_at(dir: Vector3) -> StringName`.
- `PlanetTiles.camera: Camera3D`, `stats` (shown, cached, pending).
- `DayNight.sun_dir() -> Vector3`, `DayNight.local_hour(p: Vector3) -> float`.
- `SiteManager.nearest(p: Vector3) -> SiteWorld`, `signal site_changed` (unchanged).

### Implementation Guidelines

1. A site's systems keep their rules and their local (x, z) numbers; the change in each is the line that makes a node
   transform, which goes through `site_to_world` / `upright`.
2. Every world-space height or up question goes through `PlanetGround` / `PlanetFrame`.
3. Tuning stays in `src/data/tuning.json` under a new `planet` block (`radius`, `relief`, `blend`, `active_radius`,
   `switch_margin`, `uploads_per_frame`, `sol_seconds`, `axial_tilt_deg`, `space_height`); biomes in
   `src/data/biomes.json`.
4. The tile builder is a pure function of its key, so it is unit-testable and thread-safe; site height and colour
   functions it calls must be too.
5. A `planet.enabled` flag keeps today's flat, detach-while-away travel working until home is proven on the sphere.

## Alternatives Considered

### Alternative 1: Flat joined world (sites 2–3 km apart, generated plains between)

- **Rejection reason**: the user chose a walkable sphere (2026-12-16); a flat world has no planet to see from the
  hopper.

### Alternative 2: Sites as flat tangent slabs on the sphere

- **Description**: keep each site a flat piece of ground resting on the planet at its location, blended into the
  sphere and its gravity over a 400 m ring; no site system changes.
- **Pros**: no rewrite of placement, rooms or deposits; the curve is never felt inside a site.
- **Cons**: the site floats up to 30 m above the true sphere at its corners; gravity bends inside the blend ring; the
  seam between site mesh and planet tiles is a new failure point.
- **Rejection reason**: the user chose wrapping the sites onto the curve (2026-12-16).

### Alternative 3: Planet as one baked heightmap mesh

- **Rejection reason**: no streaming; memory and mesh size at 1.9 m cells over a 31 km circumference; the spike proved
  the streamed quadtree at 6–8 ms a frame.

## Consequences

### Positive

- One ground, one up, one tile system for walking, building, flying and seeing the whole planet; no seams or floating
  sites.
- Sites keep their landforms, seeds and local bookkeeping.
- Far sites cost only drawing; the sun gives real day and night sides.

### Negative

- A rewrite of every place that turns a local position into a transform: placement and its ghost, base pieces and
  rooms, deposits, nodes, rocks, pod, wrecks, pad and hopper, machines, storage, growables, paint, storms, lights.
- Tests that assert positions in world space must move to local (x, z) via `world_to_site`.
- Site meshes are replaced by planet tiles drawing the site's height and colour, so each site's look must be
  re-verified on the tiles (home's polygon cells and pits; the four sites' landforms).
- Landforms bigger than a core (the polar trough wall, Olympus's pit arc, the Valles far wall, the Jezero fan) fade
  into real Mars ground.
- About 0.2% of the planet is too steep to climb at relief 5 (0.02% at relief 3), and standing on flat ground the
  horizon is about 130 m away.

### Neutral

- One clock for the planet; local time is derived.

## Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| A system still places something flat and it floats or sinks off the curve | High | Medium | a test walks every site's objects and asserts each sits within 5 cm of `PlanetGround` and upright to within 0.5° |
| Rooms stop sealing or pieces gap on the curve | Medium | High | rigid structure frames (decision 5); the existing seal tests run on a structure placed at a core edge |
| Site look changes when drawn by planet tiles | Medium | Medium | side-by-side screenshots of each site before and after, a story criterion |
| Site height functions are slow for worker-thread tiles | Medium | Medium | measure per-sample cost in story 1; cache per-tile; coarse tiles sample the real ground only |
| Frame spikes in fast flight (spike: bookkeeping up to 28 ms, hop average 15 ms) | Medium | Medium | cached splits, spread uploads, no collision while flying; native extension only if still needed |
| Seed 7 shifts | Low | High | home generated first and unchanged in local space; positions test compares local (x, z) |
| Machine or storage queries see other sites | Medium | Medium | decision 8 scopes the seven group queries; a test counts what home sees |

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| walkable-planet.md | Rule 1 sphere, up and gravity | decisions 1, 6 |
| walkable-planet.md | Rule 2 real ground | decision 3 (MOLA × relief) |
| walkable-planet.md | Rule 3 sites at true places | decisions 1, 2 |
| walkable-planet.md | Rule 4 sites wrapped on the curve | decisions 2, 3, 5 |
| walkable-planet.md | Rule 5 no edges | decision 3 (edge rise, clamp and backdrop no longer built) |
| walkable-planet.md | Rule 6 real sun, local time | decision 7 |
| walkable-planet.md | Rules 7–8 which sites run, one sky | decisions 7, 8 |
| walkable-planet.md | Rules 9–11 seeing the planet, hopper, map | decisions 4, 9, 10 |
| walkable-planet.md | Rule 13 home unchanged | guideline 1; home generated unchanged in local space |
| mars-travel.md | Rules 14–15 away simulation | decision 8 |
| game brief, Look (2026-12-22); art and UI pipeline (the user's document, outside the repo) | photorealistic ground, light and surfaces; palette, biome set, heightmap and noise terrain | decisions 4, 7, 9 and constraints |

## Performance Implications

- **CPU**: on the ground 6–8 ms a frame (spike, Radeon Pro 555, with a stand-in site); tile builds 24 ms each on worker
  threads, more inside sites whose height functions are heavier; bookkeeping must stay under 5 ms in flight (spike: up
  to 28 ms).
- **Memory**: about 700 cached tiles; site meshes are no longer built separately.
- **Load time**: 61 ms to read the elevation map, 363 ms for the 30 base tiles (spike).

## Migration Plan

Proposed story order (not yet written; the user decides):

1. `PlanetFrame` (with `site_to_world` / `world_to_site`), `PlanetGround`, MOLA and biome data, with unit tests.
2. `PlanetTiles` in the game's look, and the new player controller, on open ground.
3. Home on the sphere: its height and colour drawn by tiles, its deposits, nodes, rocks and pod placed through
   `site_to_world`; seed-7 local positions test; side-by-side look check.
4. Placement, the ghost and base rooms on the curve (rigid structure frames; seal tests at a core edge).
5. Machines, storage, power, growables, paint, storms and lights on the curve.
6. The other four sites, with their wrecks and deposits; side-by-side look checks.
7. One sun with tilt and local time; needs, solar and sky read it.
8. Sites run or pause by distance; per-site group queries.
9. Map and biomes on the HUD; the hopper lands in the same world.
10. Performance pass in flight; later, the hopper flight across the planet.

**Rollback plan**: the `planet.enabled` flag; off, ADR-0001's flat detach-while-away travel runs unchanged.

## Validation Criteria

- Seed-7 home node positions unchanged in home's local (x, z).
- Each site's landing zone at its latitude and longitude within 1 m along the ground.
- Every object of every site sits within 5 cm of the ground and upright to within 0.5°.
- A room built across a core edge seals; its pieces meet with no gap.
- A walk from home to each neighbouring site and on round the planet back to home: no fall, no step above the climb.
- Average frame ≤ 16.7 ms on the ground, from 9 km up, and during the 12 s hop; no leaked instances at quit.
- Side-by-side screenshots of each site before and after look the same in shape, shading and palette.

## Related

- `design/gdd/walkable-planet.md`, `design/gdd/mars-travel.md`
- `docs/architecture/adr-0001-site-architecture.md`
- `prototypes/walkable-planet-spike-2026-12-16/SPIKE-NOTE.md` and its `shots/`
- The user's art and UI pipeline document (`~/Downloads/mars_terraforming_art_ui_pipeline.md`, outside the repo)
