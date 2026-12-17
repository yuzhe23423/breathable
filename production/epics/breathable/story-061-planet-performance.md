# Story 061: Planet performance pass

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Polish
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (acceptance criterion 6)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 Performance Implications and Validation Criteria — ≤ 16.7 ms average on the ground,
from 9 km up and during the 12 s hop; tile bookkeeping under 5 ms in flight (the spike reached 28 ms); no leaks.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: a native extension is used only if GDScript cannot meet the budget, after measuring

**Control Manifest Rules (this layer)**: N/A (no control manifest)

Make the whole planet hold 60 fps on the dev machine with everything built.

---

## Acceptance Criteria

- [ ] A scripted tour (each site, the open planet, 9 km up, the 12 s hop at 300 m) averages ≤ 16.7 ms a frame on the dev
  machine with a built home base; the test fails above that.
- [ ] Tile bookkeeping stays under 5 ms in every frame of the hop.
- [ ] No ground tile pops in nearer than 300 m while walking.
- [ ] Quitting after visiting every site prints no leaked instances.

## Out of Scope

- Other hardware (no target spec is set).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Performance test at `tests/integration/planet/planet_perf_test.gd` with its thresholds, and the tour log in
`production/qa/evidence/story-061-planet-performance/`.

## Dependencies
- `production/epics/breathable/story-060-planet-map-hopper.md`

## Files

- `src/planet/planet_tiles.gd`: morph data per vertex (`build_tile`), sliding between levels one at a time
  (`_refine`, `_merge_toward`, `_advance_morphs`), upload budget, cached split data, ranked queue, batched eviction;
  stats `frame_ms`, `frame_max_ms`, `pop_min_m`, `reset_peaks`
- `src/planet/planet_morph.gdshaderinc` (new), `src/planet/spatial_env_planet_ground.gdshader` + `.uid` (new: the open
  planet's tile material, was a StandardMaterial3D), `src/terraform/ground.gdshader` (slides site tiles on the planet)
- `src/planet/planet_tour.gd` + `.uid` (new: the scripted tour), `src/world/crater.gd` (`--tour`, `--view`, map
  relief prebake, `--map_reveal_all`, `--map_walk` out and back)
- `src/ui/map_screen.gd` (`bake_relief`, `prebake`, reliefs kept per terrain), `src/planet/planet_map.gd`
  (`reveal_all`), `src/travel/site_manager.gd` (far sites hidden past `site_view_radius`)
- `src/data/tuning.json` (`planet.tour`, `morph_seconds`, `upload_budget_ms`, `refine_move_ratio`,
  `site_view_radius`), `src/planet/planet_view.gd` (keys)
- `tests/integration/planet/planet_perf_test.gd` + `.uid` (new), `tests/integration/planet/tile_morph_test.gd` + `.uid`
  (new), `tests/integration/planet/planet_map_hopper_test.gd` (relief baked ahead)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/planet_perf_test.gd` (4,
  runs the tour in its own window; skipped on CI) and `tests/integration/planet/tile_morph_test.gd` (5), passing.
  Seen failing first: tiles changed level in plain view 0–260 m away (the ADR's split distances put the finest swaps
  100–200 m out); a tile split again while still sliding in; under load, tiles jumped two levels at once when finer
  ones were already built. Each test was watched failing against the code before its fix.
- Found by the tour and fixed: walking into another site froze the game 2–15 s (map relief re-baked; story 060's
  record); tile bookkeeping reached 40–78 ms in the hop (now ≤ 4 ms).
- Run result: OBSERVED — `production/qa/evidence/story-061-planet-performance/tour-log.txt`: the windowed tour with a
  built home base averaged 11.5 ms a frame over 4,510 frames; the hop's worst bookkeeping frame was 3.96 ms; no level
  change showed as a jump on any leg; exit printed no leaks. An earlier run that evening, with other programs using
  about 3 cores, averaged 17.4 ms; the flat game at home measured 18.2 ms then, so the result depends on the machine
  being quiet.
- Own calls:
  - Pop-in is removed by sliding tiles between levels over 0.6 s (`planet.morph_seconds`), one level at a time,
    instead of moving the split distance (the ADR's `split_k` 2.4 stays). A level change can lag up to 0.6 s per level
    when tiles arrive late. The slide data adds about 20 bytes a vertex (about 100 MB at the 700-tile cache).
  - The tour (`planet.tour`): home 4 s, a 12 s walk east from home, each far site 4 s, the open planet at 20°S 330°E,
    9 km over home, and the 12 s hop home → Olympus at 300 m; each leg settles before it is measured.
  - "A built home base" in the test is a sealed 4 × 4 room, a solar panel, battery, pole, O2 generator and crate.
  - Finished tiles become meshes within 2 ms a frame (`planet.upload_budget_ms`); a frame either uploads or chooses
    tiles, not both; above the ground tiles are chosen again after the camera moves 5% of its height
    (`planet.refine_move_ratio`).
  - A far site's objects are not drawn past 2.5 km (`planet.site_view_radius`): past the horizon from the ground and
    from 300 m up.
  - Not changed: building a finest tile's collision still costs up to about 9 ms in some walking frames (two bodies a
    frame, `planet.bodies_per_frame`); no criterion covers it.
