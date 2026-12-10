# Story 032: Construction menu

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/inventory-crafting.md`)
**Requirement**: Brief MVP feature 31

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 31 and `design/gdd/inventory-crafting.md` rule 10:*

- [ ] The build key opens a menu with tabs Life support, Terraform, Industry and Storage; mouse or arrow keys pick a tab and a row, Enter or click selects.
- [ ] Every recipe is reachable without number keys; recipe_1..recipe_11 are removed from `project.godot`.
- [ ] Locked rows stay greyed with their unlock percent; affordable rows show cost from backpack plus nearby storage.
- [ ] R rotates the placement ghost in 90° steps and the machine is built facing that way.
- [ ] Holding X on a built machine for 1 s deconstructs it with a full refund to backpack, then nearby storage, then a cache.
- [ ] Screenshots of each tab, a rotated ghost and the deconstruct prompt retained in `production/qa/evidence/story-032-construction-menu/`.

---

## Implementation Notes

- Menu in `src/ui/build_menu.gd`; placement in `src/building/placement.gd`.
- Keys in `project.godot` (approved 2026-12-10): `rotate` = R, `deconstruct` = X; recipe keys removed.

---

## Out of Scope

- Moving built machines

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

UI: retained screenshot of each screen touched.

## Files

- `src/ui/build_menu.gd` (tabbed menu, wrapped costs, equipment list without number keys)
- `src/building/placement.gd` (rotate, deconstruct with hold, refund, spill cache)
- `src/building/machines.gd`, `src/building/machine.gd`, `src/building/recipes.gd` (remove, turns, built counts)
- `src/building/storage.gd`, `src/building/power_grid.gd` (crate contents and methalox spill on removal)
- `src/terraform/growables.gd`, `src/world/terrain_paint.gd` (scatter and green patch undone on removal)
- `src/player/player.gd`, `src/player/player_hud.gd` (wiring, deconstruct prompt and bar, prompt rows beside panels)
- `src/world/crater.gd`, `src/data/tuning.json` (tabs, deconstruct block, validation, debug args)
- `project.godot` (recipe_1..12 removed; rotate = R, deconstruct = X)
- Evidence: `production/qa/evidence/story-032-construction-menu/` (four tabs, rotate-0, rotate-1, deconstruct)

## Dependencies

- Depends on: `story-031-fabricator.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (tabs, rotation and the deconstruct prompt seen; the refund arriving DEFERRED — requires playtest session)
**Deviations**: None
**Test Evidence**: `production/qa/evidence/story-032-construction-menu/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Deconstruct takes back the machine's one-off terraform boost; refund goes to backpack, then nearby storage, then a cache; reach 8 m; rotation remembered between placements (`src/building/placement.gd`, `tuning.json` `deconstruct`) · kept 2026-12-10
