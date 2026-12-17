# Story 054: Home on the sphere

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rules 3–5, 13; acceptance criterion 2)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decisions 2, 3 and 5 — a site's height and colour come from its own generator at the
wrapped local point, drawn by planet tiles; its own mesh, edge rise and boundary are not built; every object it owns is
placed through `site_to_world` and stood upright; the site fades into real ground over a round 400 m blend.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none new beyond story 053

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The home crater, as it is today, wrapped onto the planet at 47°N 176°E.

---

## Acceptance Criteria

- [ ] With the planet on, home's ground is drawn by planet tiles from `Terrain`'s height and colour at wrapped points
  (one extra tile level where home's fine area is); `Terrain` builds no mesh, edge rise or boundary.
- [ ] Home's deposits, nodes, rocks, water, mountains and pod are placed through `site_to_world`, upright; a seed-7
  run's local positions are unchanged (Erebus (55.94,-266.68), (59.43,-223.31), (16.03,-296.00); Phlegra
  (-191.11,51.29), (-259.30,-21.73)).
- [ ] Every home object sits within 5 cm of the ground and upright to within 0.5°.
- [ ] Home fades into the real ground over a round `planet.blend`; walking out in eight directions meets no step
  steeper than 0.917.
- [ ] Side-by-side screenshots of home before and after (pod, pits, polygon cells, Erebus, Phlegra, from above) show the
  same shapes, shading and palette.
- [ ] With `planet.enabled` false the game is unchanged and every existing test passes.

## Implementation Notes

- `Terrain`'s height and colour functions must be callable from worker threads (no shared mutable state).
- Tests that read world positions move to local (x, z) through `world_to_site`.

## Out of Scope

- Base building (055), machines and effects (056), the other sites (057).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/planet/home_on_sphere_test.gd` (seed-7 local positions, objects on the ground
and upright, walks out of home), and before/after screenshots in `production/qa/evidence/story-054-home-on-sphere/`.

## Dependencies
- `production/epics/breathable/story-053-planet-tiles-player.md`

## Files

- `src/world/terrain.gd` (`edge_rise`, `play_radius`; no mesh when the planet is on),
  `src/travel/site_terrain.gd` (`edge_rise`)
- `src/planet/site_frame.gd` + `.uid` (new: local ↔ world, `place`, `wrap`, `local_position`)
- `src/world/crater.gd`, `src/travel/site_world.gd` (`frame`; home wrapped; `--start` on the planet)
- `src/planet/planet_ground.gd` (`add_site`, `site_at`, `extra_levels_at`, round blend),
  `src/planet/planet_tiles.gd` (site colours, one extra level), `src/planet/planet_view.gd` (`force_planet`, keys)
- Local-position reads moved to `SiteFrame`: `src/player/player.gd` (`site_position`, `site_feet`, `site_frame`),
  `src/world/drop_pod.gd`, `src/world/deposit.gd`, `src/world/resource_node.gd`, `src/world/deposit_respawn.gd`,
  `src/world/north_cap.gd` (`frame` for channel growth), `src/ui/map_screen.gd`, `src/building/placement.gd`,
  `src/player/player_hud.gd`
- `src/data/tuning.json` (`planet.home_extra_levels`)
- Later fix: `src/world/crater.gd` `_wrap_home` leaves machines alone (start-up machines were wrapped twice);
  `src/ui/title.gd` (`next_args`, launch arguments for tests); test in
  `tests/integration/planet/machines_on_curve_test.gd`
- `tests/integration/planet/home_on_sphere_test.gd` + `.uid` (new); `tests/integration/planet/planet_walk_test.gd`
  (time-based wait)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/home_on_sphere_test.gd`
  (6), passing. Seen failing first: home's deposits were placed on the sphere twice (178 failures until `_wrap_home`
  left deposits to `_spawn_deposit`). Later found (story 061 evidence): machines present before the planet starts
  (`--place`) were also wrapped twice and stood 5.8 km away; fixed the same way, with
  `test_machines_placed_at_start_on_the_planet_stand_on_the_ground_where_placed` in
  `tests/integration/planet/machines_on_curve_test.gd`, watched failing first.
- Run result: OBSERVED — `production/qa/evidence/story-054-home-on-sphere/`: six flat/planet pairs from the same
  starts (pod, pits, polygon cells, Erebus, Phlegra, from above). The landforms, pod, deposits, nodes, rocks and ice
  match; the planet sky is a touch yellower. Arguments in `captures.txt`; stamp in `stamp.txt`.
- Own calls:
  - Home's own ground reaches its play radius plus `planet.site_margin` (25 m), then fades into the real ground over
    `planet.blend` (400 m, the ADR's value) as a round blend.
  - The "from above" flat shot is a frame of a 700 m fall (`--fall=700`): the flat game has no free flight.
  - On the planet, `--start=<x>,<z>,...` places the player at home's local (x, z) through home's frame.
