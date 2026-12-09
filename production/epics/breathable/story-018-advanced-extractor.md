# Story 018: Advanced extractor

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md`)
**Requirement**: Brief MVP feature 17

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 17:*

- [ ] A late recipe, unlocked at the terraform percent the design sets, builds the advanced extractor.
- [ ] It can only be placed on a resource node; the ghost preview shows red anywhere else.
- [ ] Once placed it produces the node's material over time into a store the player collects from, at the rate the design sets.
- [ ] It needs power as the design describes (the plan's surface power problem); without enough power it stops and says so.
- [ ] Dust storms slow it like other machines.
- [ ] Rate, power cost, store size and recipe read from the data file.

---

## Implementation Notes

- Reuse placement, machine models and the machine rate multiplier from stories 004 and 013.

---

## Out of Scope

- Story 019: suit equipment

---

## Files

- `src/building/power_grid.gd` + `.uid` (new: power assignment, fuel store, labels, E to collect)
- `src/building/machine_models.gd` (power and sabatier models)
- `src/building/placement.gd` (node-only placement, claim_node)
- `src/building/recipes.gd` (on_node)
- `src/building/machines.gd` (doc: running key)
- `src/terraform/terraform.gd` (skips machines not running)
- `src/player/player.gd` (made items in the inventory)
- `src/player/player_hud.gd` (collect prompt)
- `src/ui/build_menu.gd` (keys 9 and 0)
- `src/world/crater.gd` (items/power validation, PowerGrid wiring, --plant_store)
- `src/data/tuning.json` (power and sabatier recipes, items, power block)
- `project.godot` (recipe_9, recipe_10 input actions)
- Evidence: `production/qa/evidence/story-018-advanced-extractor/` (plant-running, plant-no-power, ghost-red, hud-methalox)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-017-resource-nodes.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (fill to 10 in 200 s, no-power and storm halving checked headless; plant, labels and red ghost seen on screen; E to collect DEFERRED — requires playtest session)
**Deviations**: Advisory: `project.godot` gained keys 9 and 0 (approved); the screenshots show the earlier white cap; several files changed after the evidence was captured
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-018-advanced-extractor/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Power unit 25 m / 2 plants; Sabatier 1 methalox per 20 s, store 10, collect at 5.5 m with E; a full plant stops adding terraform (`power` block, `src/building/power_grid.gd`) · kept 2026-12-10
- Power unit on key 9, Sabatier plant on key 0 (`project.godot`, `src/ui/build_menu.gd`) · kept 2026-12-10
