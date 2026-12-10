# Story 025: Terrain surface

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Look and references)
**Requirement**: Brief MVP feature 24

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 24 and Look:*

- [ ] The three regions are built at the fine cell size (or an equally detailed method), so massifs and ice edges no longer look blocky.
- [ ] The ground shows colour and detail variation (rust and ochre, darker rock, lighter dust) instead of plain fills, keeping the low-poly style.
- [ ] Shading is softer: large flat facets no longer dominate close views.
- [ ] Rocks and boulders are scattered by data, sized and coloured per region, and never block walking paths or sit on deposits.
- [ ] Ground build time stays reasonable (measured and reported against today's ~3.5 s).
- [ ] Before/after screenshots of the crater, each region and close ground are retained, with sign-off in `production/qa/evidence/story-025-terrain-surface-evidence.md`.

---

## Implementation Notes

- Terrain in `src/world/terrain.gd` and `src/terraform/ground.gdshader`; scatter with the look-only generator.

---

## Out of Scope

- Story 026: deposits and nodes

---

## Files

- `src/world/terrain.gd` (33 m tiles, fine cells in the regions, threaded mesh build, softened flat normals, colour pass)
- `src/world/rock_scatter.gd` + `.uid` (new: rocks and boulders per region from data)
- `src/world/crater.gd` (surface and rocks validation, threaded build, rock scatter)
- `src/terraform/ground.gdshader` (distance-faded detail grain)
- `src/data/tuning.json` (world.surface, world.rocks, boundary tile, Olympus height 190)
- Evidence: `production/qa/evidence/story-025-terrain-surface/` (before/ and after: crater, close-ground, erebus, phlegra, amazonis, olympus)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: retained screenshots in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-025-terrain-surface-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-024-light-atmosphere.md`
- Unlocks: `story-026-deposits-nodes.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (look seen on screen before/after and signed off; build 2.3 s vs 3.7 s measured)
**Deviations**: Advisory: close views still show facets, softened; rocks have no collision; Olympus now large from the crater
**Test Evidence**: `production/qa/evidence/story-025-terrain-surface/`, signed off in `production/qa/evidence/story-025-terrain-surface-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Fine cells in 33 m tiles touching a region, built on worker threads; normals softened 0.6; grain 0.45; colour patches and jitter (`world.boundary.tile`, `world.surface`, `src/world/terrain.gd`) · kept 2026-12-10
- About 4,000 rocks and boulders per region set, no collision; Olympus height 190 (`world.rocks`, `src/world/rock_scatter.gd`, `plains.olympus`) · kept 2026-12-10
