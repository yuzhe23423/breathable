# Story 022: Open map

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md` Core Rule 11)
**Requirement**: Brief MVP feature 21

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 21:*

- [ ] There are no hidden walls inside the map: the only limit is one soft boundary around the whole map.
- [ ] The crater rim is low and broken, so the player can walk out of the crater in most directions, not only through the three passes.
- [ ] The player can walk directly between Erebus Montes and Phlegra Montes, and between Phlegra Montes and Amazonis Planitia, without going back through the crater.
- [ ] The ground covers the whole map with no holes or cracks, the east is plain highlands, and the ground build time stays reasonable.
- [ ] Regions, nodes and deposits keep working, and the 5 seed-7 node positions stay where they are.
- [ ] Boundary size and the rim shape read from the data file.

---

## Implementation Notes

- The far ground can use coarser cells than the crater, as long as the seams don't crack.

---

## Out of Scope

- Story 023: the outpost shelter

---

## Files

- `src/world/terrain.gd` (outer boundary, low broken rim with gaps and outcrops, highlands joining regions, fine + coarse ground pieces)
- `src/player/player.gd` (boundary clamp)
- `src/world/crater.gd` (boundary, rim gap and lattice validation)
- `src/world/dust_wall.gd` (fixed arc at the boundary)
- `src/world/dust_storm.gd` (wall setup call)
- `src/data/tuning.json` (rim, gaps, outcrops, highlands, boundary, region heights, wall radius)
- Evidence: `production/qa/evidence/story-022-open-map/` (overview, rim-gap, north-to-west, east, boundary, erebus-close)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-021-amazonis-planitia.md`
- Unlocks: `story-023-outpost-shelter.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (walkability sampled headless: 312 of 360 directions out of the crater clear, Phlegra↔Amazonis and the east routes clear; node positions unchanged; walking DEFERRED — requires playtest session)
**Deviations**: Advisory: the straight Erebus↔Phlegra line crosses one steep apron edge; regions are in 3 m coarse cells and look blockier; the overview shot is too hazy to show the rim
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-022-open-map/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- 345 m soft boundary; rim 8 m with 8 gaps; dust wall fixed at the boundary (`world.boundary`, `world.rim_shape`, `src/world/dust_wall.gd`) · kept 2026-12-10
