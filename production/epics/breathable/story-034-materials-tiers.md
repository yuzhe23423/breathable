# Story 034: Materials and tiers

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/base-building.md`)
**Requirement**: Brief MVP feature 33

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 33 and `design/gdd/base-building.md` rules 14–16:*

- [ ] Silica sand (Amazonis dunes), aluminium ore (Phlegra highlands) and perchlorate salts (crater ice-basin edges) appear as minable deposits with their own low-poly shapes.
- [ ] The smelter and assembler exist as stations (placed inside the habitat until story 036 moves stations into sealed rooms) with queues like the fabricator.
- [ ] Every T1, T2 and T3 item in rule 15 can be made at its station from the listed inputs in the listed time; the fabricator gains brick, wire and silica glass.
- [ ] The machines and equipment in rule 16 use their new costs; greyed tiles name the missing item and the station that makes it.
- [ ] The CO₂ extractor (outdoor, 10%, 1 CO₂ every 15 s, holds 10, E to collect) and greenhouse biomass (1 every 60 s, holds 5) exist, so polymer can be made from the start of this story.
- [ ] Every item tile shows a T0–T3 badge and a render.
- [ ] Every number lives in the data file; screenshots of the new deposits, the smelter and assembler screens and a re-costed machine retained in `production/qa/evidence/story-034-materials-tiers/`.

---

## Implementation Notes

- CO₂ appears as an item here; its extractor comes in story 037. Polymer is made from biomass and CO₂.

---

## Out of Scope

- Base pieces (035), crafted stations other than smelter and assembler (036), food (037)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots.

## Files

- `src/building/fabricator.gd` (stations with their own recipe lists; `makes` field)
- `src/building/producers.gd` + `.uid` (new: CO₂ extractor and greenhouse biomass)
- `src/building/machine_models.gd` (CO₂ extractor model), `src/building/placement.gd` (any station screen blocks placing)
- `src/ui/fabricator_screen.gd` (station tiles, tier badges, taller recipe tiles), `src/ui/item_icons.gd` (13 new renders, tier badge), `src/ui/inventory_panel.gd`, `src/ui/transfer_screen.gd` (tier badges)
- `src/world/deposit.gd` (silica, aluminium ore, perchlorate models), `src/world/habitat.gd` (smelter and assembler)
- `src/player/player.gd` (stations, nearest-station interact), `src/player/player_hud.gd` (material list shows carried items, capped)
- `src/world/crater.gd` (station, producer and tier validation; late deposit areas on their own generator)
- `src/data/tuning.json` (stations, items, tiers, deposits, producers, re-costs)
- Evidence: `production/qa/evidence/story-034-materials-tiers/`

## Dependencies

- Depends on: `story-033-picture-grids.md`
- Unlocks: `story-035-base-building.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: closed on the user's play and "close all" (DEFERRED to play: fabricator brick/wire/silica-glass recipes, Sabatier/tank/jetpack re-costs, E-collect of CO₂ and biomass)
**Deviations**: `src/world/habitat.gd` changes superseded by its removal in story 038
**Test Evidence**: `production/qa/evidence/story-034-materials-tiers/` (tests waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Late deposit areas use their own generator (`deposits.after_nodes_seed_offset`) so seed-7 nodes stay put; HUD material list shows the 4 base materials plus carried ones, capped with "+N more"; recipe tiles one cost line taller · kept 2026-12-10
