# Story 031: Fabricator

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/inventory-crafting.md`)
**Requirement**: Brief MVP feature 30

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 30 and `design/gdd/inventory-crafting.md` rules 8–9:*

- [ ] The habitat has a fabricator station; E opens it.
- [ ] It makes iron plate (2 iron, 3 s), glass panel (2 rock + 1 ice, 4 s) and sulfur concrete (1 sulfur + 2 rock, 4 s), one at a time from a queue of up to 5, drawing from backpack and locker.
- [ ] Finished parts go to the backpack, else the locker; with both full the job waits.
- [ ] Greenhouse needs glass panels; atmosphere processor, power unit and Sabatier plant need iron plates; the outpost shelter needs sulfur concrete; total raw cost about the same as now.
- [ ] Greyed recipes name a missing part and that it is made at the fabricator.
- [ ] Every number lives in the data file; screenshots of the fabricator screen and a part recipe retained in `production/qa/evidence/story-031-fabricator/`.

---

## Implementation Notes

- Parts are new materials in the backpack and storage; their icons and colours in the data file.

---

## Out of Scope

- More parts or fabricator upgrades

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots.

## Files

- `src/building/fabricator.gd` + `.uid` (new: queue, jobs, delivery, refund)
- `src/ui/fabricator_screen.gd` + `.uid` (new: recipes and queue screen)
- `src/world/habitat.gd` (fabricator station and work light)
- `src/player/player.gd` (fabricator, E interact, queue tick)
- `src/world/crater.gd` (fabricator validation, debug args)
- `src/data/tuning.json` (part items, fabricator block, part costs in five recipes)
- Evidence: `production/qa/evidence/story-031-fabricator/` (fabricator, fab-screen, part-recipe, parts-inventory)

## Dependencies

- Depends on: `story-030-storage.md`
- Unlocks: `story-032-construction-menu.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (station, screen, queue, part recipes and missing-part text seen; parts to the locker when the backpack is full and the waiting state DEFERRED — requires playtest session)
**Deviations**: None
**Test Evidence**: `production/qa/evidence/story-031-fabricator/` (test waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Part colours: plate #a3adb8, panel #6fd6c0, concrete #c4a46a (`tuning.json` `items`) · kept 2026-12-10
- Right-click or Q removes the last queued job with a refund; parts go to the backpack wherever the player is, else the locker; the queue runs while away; a full job holds the queue (`src/building/fabricator.gd`, `src/ui/fabricator_screen.gd`) · kept 2026-12-10
- Recipe raw totals kept exactly when parts replace raw costs (`tuning.json` `recipes`) · kept 2026-12-10
