# Story 035: Base building

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/base-building.md`)
**Requirement**: Brief MVP feature 34

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 34 and `design/gdd/base-building.md` rules 5–8:*

- [ ] A Base tab offers foundation, wall, window wall, roof, airlock door and cradle at their costs; pieces snap to a 3 m grid and R rotates walls.
- [ ] A 2×2 room with all outer edges closed, one airlock door and all roofs shows SEALED; O₂ refills at 20/s and Warmth at 10/s inside.
- [ ] Removing any wall or roof unseals the room at once and the HUD names what is missing.
- [ ] The airlock door opens for the player and seals behind them.
- [ ] Pieces deconstruct with a full refund; a foundation under a station refuses with "remove the station first".
- [ ] A room with a cradle is a wake-up point.
- [ ] Every number lives in the data file; screenshots of a room being built, SEALED and an unsealed room retained in `production/qa/evidence/story-035-base-building/`.

---

## Implementation Notes

- Placement and deconstruct from story 032; models in the house style (white panels, orange trim).

---

## Out of Scope

- Multi-storey building; power cables

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots.

## Files

- `src/building/rooms.gd` + `.uid` (new: seal check)
- `src/building/base_pieces.gd` + `.uid` (new: piece data, models, door, collision, floor queries, --room builder)
- `src/building/placement.gd`, `src/building/machine_models.gd`, `src/building/recipes.gd` (cell and edge snapping, piece models, per-recipe cost growth)
- `src/player/player.gd`, `src/player/needs.gd`, `src/player/player_hud.gd`, `src/player/respawn.gd` (room refill, SEALED / missing line, cradle wake points)
- `src/world/crater.gd`, `src/data/tuning.json` (base block, Base tab, validation, debug args)
- Evidence: `production/qa/evidence/story-035-base-building/` (base-tab, room-outside, room-inside-sealed, room-open, ghost-wall)

## Dependencies

- Depends on: `story-034-materials-tiers.md`
- Unlocks: `story-039-power-grid.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: closed on the user's play and "close all" (DEFERRED to play: instant unseal on removal, door closing behind, full refund, cradle wake-up)
**Deviations**: None
**Test Evidence**: `production/qa/evidence/story-035-base-building/` (tests waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Flat piece costs (`cost_growth` 1.0); foundations level to the cell's highest ground + 0.15 m; foundation removal refused under a roof, wall or station; walls block, roofs can be stood on, jetpack can pass up through a roof; cradle counts only in a sealed room; MISSING WALL / MISSING ROOF / NO AIRLOCK order · kept 2026-12-10
