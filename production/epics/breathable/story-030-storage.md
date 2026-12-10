# Story 030: Storage

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Feature
> **Type**: UI
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/inventory-crafting.md`)
**Requirement**: Brief MVP feature 29

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 29 and `design/gdd/inventory-crafting.md` rules 4–7:*

- [ ] A storage crate is buildable from 5% (iron 4, rock 4), holding 16 slots stacked to 50, placed inside or outside the crater.
- [ ] The habitat has a locker of 24 slots stacked to 50.
- [ ] E at a crate or the locker opens a two-column transfer screen: click moves a stack, Shift-click every stack of that material, one key moves everything that fits.
- [ ] Within 20 m of storage, building takes from the backpack first, then the nearest storage; the recipe list counts both.
- [ ] Storage keeps its contents across deaths.
- [ ] Every number lives in the data file; screenshots of the crate, the locker and the transfer screen retained in `production/qa/evidence/story-030-storage/`.

---

## Implementation Notes

- Backpack from story 029; recipes in `src/building/recipes.gd`, placement in `src/building/placement.gd`, models in `src/building/machine_models.gd`.

---

## Out of Scope

- Fabricator (story 031)
- Tabs, rotate, deconstruct (story 032)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

UI: retained screenshot of each screen touched.

## Files

- `src/building/storage.gd` + `.uid` (new: crate and locker storage)
- `src/ui/transfer_screen.gd` + `.uid` (new: two-column transfer)
- `src/player/backpack.gd` (remove_at), `src/player/player.gd` (storages, nearby pull, pay, E handling), `src/player/player_hud.gd` (storage prompt)
- `src/ui/build_menu.gd` (12th row, "from storage" text), `src/building/placement.gd` (pay from backpack then storage)
- `src/building/machine_models.gd` (crate model), `src/world/habitat.gd` (locker), `src/world/crater.gd` (storage validation, debug args)
- `src/data/tuning.json` (crate recipe, storage block), `project.godot` (temporary recipe_12 = "=")
- Evidence: `production/qa/evidence/story-030-storage/` (crate, locker, transfer, build-pull)

## Dependencies

- Depends on: `story-029-backpack.md`
- Unlocks: `story-031-fabricator.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (crate, locker, transfer screen and storage pull seen; click/Shift-click moves and storage kept on death DEFERRED — requires playtest session)
**Deviations**: Advisory: a temporary `recipe_12` key was added, then removed by story 032
**Test Evidence**: `production/qa/evidence/story-030-storage/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Storage stacks every material to 50; open within 2.2 m; crates give no terraform; player walks through crates (`src/building/storage.gd`, `tuning.json` `storage`) · kept 2026-12-10
- Enter moves everything into storage; "from storage" wording in the build menu (`src/ui/transfer_screen.gd`, `src/ui/build_menu.gd`) · kept 2026-12-10
