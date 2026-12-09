# Story 014: Bigger map

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md`, written by `/design-system expansion` before this story is built)
**Requirement**: Brief MVP feature 13

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 13 and Challenge:*

- [ ] The crater stays the home area, and a far region joins it, reachable on foot.
- [ ] A round trip from the habitat to the far region and back is not possible on one starting O₂ tank without a refill on the way or better equipment.
- [ ] The compass, deposit markers and cache marker work anywhere on the bigger map.
- [ ] The day/night cycle, fog, dust storms and terraform look cover the whole map.
- [ ] Map size and the region's position read from the data file.
- [ ] The 20–30 minute climb to 100% still holds for a player who never leaves the crater.

---

## Implementation Notes

- Follow `design/gdd/expansion.md` for the map layout and distances.

---

## Out of Scope

- Story 015: the region's look and deposits
- Story 019: suit equipment

---

## Files

- `src/world/terrain.gd` (rim pass, cap plateau, mesh extended north, clamp_to_play_area)
- `src/player/player.gd` (play-area clamp from the terrain)
- `src/world/crater.gd` (world.north validation)
- `src/data/tuning.json` (world.north block)
- Evidence: `production/qa/evidence/story-014-bigger-map/` (pass, cap-arrival, overview, cap-storm, cap-night)
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `design/gdd/expansion.md` (via `/design-system expansion`)
- Unlocks: `story-015-resource-region.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (behaviour DEFERRED — requires playtest session: walking to the regions, O₂ round trip, 20–30 minute crater climb; compass, markers, fog and storms seen on screen)
**Deviations**: Advisory: stories 020–022 reshaped the map after this story (three regions, then an open map with no passes as the only route), so the "no round trip on one tank" rule now depends on distance and shelters; the pass and cap-arrival shots show the earlier look; `terrain.gd`, `crater.gd` and `tuning.json` changed after the evidence was captured
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-014-bigger-map/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- North is −z; regions about 230 m out; the old corridor clamp replaced by one 345 m soft boundary in story 022 (`src/world/terrain.gd`, `world.boundary`) · kept 2026-12-10
- Ground mesh: 1.5 m cells within ±165 m, 3 m cells out to ±396 m with pinned seams (`world.boundary.fine_half`, `coarse_cell`) · kept 2026-12-10
