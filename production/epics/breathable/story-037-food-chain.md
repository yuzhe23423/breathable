# Story 037: Food chain

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/base-building.md`)
**Requirement**: Brief MVP feature 36

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 36 and `design/gdd/base-building.md` rules 11–13:*

- [ ] The algae bioreactor (indoor station) turns 1 ice + 1 CO₂ into 2 biomass every 30 s, holds 10, drawing from storage in range.
- [ ] The CO₂ extractor and greenhouse biomass from story 034 feed the bioreactor and printer.
- [ ] The nutrient printer turns 1 biomass into 1 nutrient paste in 5 s.
- [ ] Eating a nutrient pack or paste restores 40 Hunger: E with one in the backpack, or automatically below 20 Hunger.
- [ ] Every number lives in the data file; screenshots of the extractor, bioreactor, printer and an eat message retained in `production/qa/evidence/story-037-food-chain/`.

---

## Implementation Notes

- The habitat dispenser stays until story 038; then Hunger comes only from packs and paste.

---

## Out of Scope

- Cooking, food variety

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots.

## Files

- `src/building/bioreactors.gd` + `.uid` (new: algae bioreactor, inputs from storage in range)
- `src/building/storage.gd` (take from storage only), `src/building/base_pieces.gd` (printer and bioreactor stations), `src/building/power_grid.gd` (idle stations draw nothing)
- `src/building/machine_models.gd`, `src/ui/item_icons.gd` (printer, bioreactor, pack and paste)
- `src/player/needs.gd`, `src/player/player.gd`, `src/ui/inventory_panel.gd` (eating: inventory, E, auto below 20)
- `src/world/crater.gd`, `src/data/tuning.json` (food block, printer recipe, station costs and loads, --bio_store)
- Evidence: `production/qa/evidence/story-037-food-chain/`

## Dependencies

- Depends on: `story-036-crafted-stations.md`
- Unlocks: `story-038-drop-pod.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: closed on the user's play and "close all" (DEFERRED to play: eating from the inventory and with E, the bioreactor's exact 30 s cycle)
**Deviations**: bioreactor is its own `Bioreactors` node, not a stations.gd entry
**Test Evidence**: `production/qa/evidence/story-037-food-chain/` (tests waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Paste eaten before packs; E eats with nothing else to use, "NOT HUNGRY" at full; bioreactor takes inputs from storage in range only, not terraform-sped, idle draws 0 kW; its label shows through walls; packs and paste stack to 10 · kept 2026-12-10
