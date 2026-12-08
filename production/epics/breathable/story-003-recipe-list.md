# Story 003: Recipe list with missing-item hints

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: UI
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 3

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 3 and First minute:*

- [ ] Tab or B opens a build menu listing the 8 machines in order: oxygen generator, heater, ice melter, solar mirror, greenhouse, atmosphere processor, microbe seeder, tree nursery.
- [ ] Each row shows its cost; what can be built now is lit, the rest greyed.
- [ ] A greyed row names what is missing and where it is found (e.g. "needs 2 iron: rust-brown boulders").
- [ ] Recipes unlock at terraform thresholds (melter 5%, mirror 12%, greenhouse 20%, processor 40%, seeder 55%, nursery 70%); a fresh unlock is flagged in the objective hint.
- [ ] Keys 1–8 pick a recipe; each extra copy of a machine costs 1.25x more.
- [ ] The oxygen generator costs 3 ice and 2 iron for the first copy; all costs and thresholds read from the data file.
- [ ] A screenshot of the open menu is retained in `production/qa/evidence/`.

---

## Implementation Notes

- First-copy costs and unlocks start from `prototypes/breathable/config.js`; cost growth applies per copy built.

---

## Out of Scope

- Story 004: placing a machine
- Story 005: the terraform meter that drives unlocks

---

## Files

- `project.godot` (build_menu Tab/B, recipe_1..recipe_8 actions)
- `src/data/tuning.json` (recipes block)
- `src/building/recipes.gd` (new)
- `src/ui/build_menu.gd` (new)
- `src/player/player_hud.gd` (objective hint, menu-aware marker)
- `src/player/player.gd` (recipes and menu wiring, no mining while open)
- `src/player/player.tscn` (Hud/BuildMenu node)
- `src/world/crater.gd` (recipes validation, --menu --terraform --carry --built args)
- `.gd.uid` files beside the new scripts (Godot-generated)
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: a retained screenshot of each screen touched, in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/breathable/story-001-walk-and-mine.md`
- Unlocks: `story-004-machine-placement.md`

---

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 7/7 passing (key picks confirmed in play by the person; menu, costs, hints, unlocks and cost growth seen in retained shots). Also closes story 002's deferred criterion: the carried panel hides while the menu is open (`menu-start.png`).
**Deviations**: ADVISORY — menu layout and look numbers are constants in `src/ui/build_menu.gd`; on-screen strings are in code (no localization system yet); the open menu redraws every frame and recomputes costs each time (fine with 8 rows); with `--terraform=50` and no `--menu`, every unlocked recipe shows as NEW on the first frame (debug option only)
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-003-recipe-list/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Menu is a script-only node in the player scene, no scene file (`src/ui/build_menu.gd`, `src/player/player.tscn`) · kept 2026-12-08
- Esc closes the menu but keeps the mouse captured; the menu opens only while the mouse is captured (`src/ui/build_menu.gd`) · kept 2026-12-08
- Mining is ignored while the menu is open; movement, sprint and E still work (`src/player/player.gd`) · kept 2026-12-08
- Picked recipe stays selected after closing; recipe ids o2gen, heater, melter, mirror, greenhouse, processor, seeder, nursery (`src/building/recipes.gd`) · kept 2026-12-08
- Layout 680 px wide under the compass, 36 px rows, 18/14 px text; greyed `#a89c90`, orange selection, green "ready to build", "built N" (`src/ui/build_menu.gd`) · kept 2026-12-08
- Overflowing missing lists show "(+N more)" with the full list in the footer (`src/ui/build_menu.gd`) · kept 2026-12-08
- Lowercased material names in hints, whole-percent thresholds, cost growth rounded up (`src/building/recipes.gd`, `src/ui/build_menu.gd`) · kept 2026-12-08
- NEW RECIPES banner under the compass in orange, lasts until the menu is opened, several unlocks share one line (`src/ui/build_menu.gd`, `src/player/player_hud.gd`) · kept 2026-12-08
- Debug launch options `--menu`, `--terraform=`, `--carry=`, `--built=` (`src/world/crater.gd`) · kept 2026-12-08
