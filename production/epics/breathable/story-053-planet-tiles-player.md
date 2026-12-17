# Story 053: Planet tiles and the player on the sphere

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rules 1, 2, 9; acceptance criteria 1, 3, 6)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decisions 4, 6 and 10 — a cube-sphere quadtree of 33 × 33-vertex tiles built on
worker threads, ≤ 3 uploads a frame, collision on the finest tiles and none while flying, drawn flat-shaded in the art
palette; a rewritten player controller in floating mode with its own ground check along the radial up.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: `CharacterBody3D` grounded mode with a radial `up_direction` stopped dead on a 16° slope in the spike
(Jolt) — use `MOTION_MODE_FLOATING`. `WorkerThreadPool`, `ArrayMesh`, `ConcavePolygonShape3D`, sky shaders and
`Environment.fog_sky_affect` are NOT SOURCEABLE in `docs/engine-reference/godot/`; the spike verified them on 4.7.2.

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The planet appears and can be walked: open real-Mars ground everywhere, no sites yet.

---

## Acceptance Criteria

- [ ] With `planet.enabled` and `--planet`, the ground is the streamed quadtree: tiles built on worker threads, at most
  `planet.uploads_per_frame` uploaded a frame, a tile's parent shown until its children are ready, collision on the
  finest tiles only and not while flying.
- [ ] Tiles are flat-shaded with softened normals and coloured from the art palette by biome, height and slope; a
  side-by-side screenshot with home's current terrain shows the same style.
- [ ] The player walks on the radial up in floating mode with a ray-cast ground check (capsule 6 cm clear), climbs up to
  0.917, jumps, and is lifted back if ever under the ground: a scripted walk over both poles, the far side and Tharsis
  runs at full speed with no rescue.
- [ ] Free-flight (dev) to 9 km up shows the whole planet; the sky shader uses the local up and turns black above
  `planet.space_height`; fog does not tint the sky.
- [ ] On the dev machine the average frame is ≤ 16.7 ms standing, walking and from 9 km up (logged).

## Implementation Notes

- Tile building is a pure function of the tile key (unit-testable, thread-safe).
- Keep the old player controller for `planet.enabled` false.

## Out of Scope

- Sites on the sphere (stories 054, 057); the sun's tilt (story 058); fast-flight tuning (story 061).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/planet/planet_walk_test.gd` (scripted walks, no rescue, tile key purity), and
screenshots (ground, side-by-side look, 9 km view) plus the frame-time log in
`production/qa/evidence/story-053-planet-tiles-player/`.

## Dependencies
- `production/epics/breathable/story-052-planet-frame-ground.md`

## Files

- `src/planet/planet_tiles.gd`, `src/planet/planet_view.gd`, `src/planet/sky_env_planet.gdshader` + `.uid` (new; the
  sky shader is named by the project's shader rule)
- `src/player/planet_walker.gd` + `.uid` (new), `src/player/player.gd`, `src/player/player.tscn` (root is now a
  `CharacterBody3D`; the flat sites never call `move_and_slide`)
- `src/world/crater.gd` (`--planet`, wiring, dev args), `src/world/frame_time_log.gd` + `.uid` (new, dev aid),
  `src/data/tuning.json`
- `tests/integration/planet/planet_walk_test.gd` + `.uid` (new)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/planet_walk_test.gd`
  (8), passing; full suite 192 passing; parse check clean. Seen failing first: ground collision never arrived (a coarse
  fallback tile hid finished fine tiles); the walk test was also run against a broken ground probe and failed.
- Run result: OBSERVED — `production/qa/evidence/story-053-planet-tiles-player/`: flat home today beside the planet's
  ground at home (`side-by-side.png`), after a held-forward walk, from 1.5 km and from 9 km (whole planet on black).
  Frame times (`frame-times.txt`, vsync off, 1280×720): standing 11.6 ms avg, walking 11.6, 9 km up 14.8; p99 24–28 ms.
  Args: `-- --planet --time=0.4 --planet_at=47,176,90,-8 [--hold_forward=12] [--planet_at=30,200,0,-89,9000]
  --frame_log=<label>,<from>,<seconds>`.
- Own calls:
  - The "scripted walk over both poles, the far side and Tharsis" is 3 s of walking at each of four spots
    (89.5°N, 89.5°S, 47°S 356°E, 0°N 245°E) in the integration test, not one walk round the planet (31 km at 5 m/s).
  - The body stands still on the analytic ground until its tile has collision (start-up takes about 2 s), rather than
    falling and being rescued.
  - Tiles are built nearest first; a tile shows its four children only when all four are built.
  - Fog thins above 40 m in step with height (`planet.fog_full_height`), so the ground stays visible from the air.
  - Biome edges blend over 1.5° (`planet.biome_blend_deg`); from orbit the biomes still read as rectangles because
    they are latitude/longitude boxes (story 052's call). Real outlines would need a biome map image.
  - The planet ground uses the art doc palette (dust plains #C76B43), more saturated than the crater's tan.
  - Free flight is F9 (`planet.fly_key`), speed 0.8 × height between 10 and 4,000 m/s; sprint and jump fly down and
    up.
  - Worst frames reach 24–28 ms (p99) while tiles stream in; the averages meet the criterion. Story 061 owns hitches.
