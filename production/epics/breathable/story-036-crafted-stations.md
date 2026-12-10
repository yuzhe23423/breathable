# Story 036: Crafted stations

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
**Requirement**: Brief MVP feature 35

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 35 and `design/gdd/base-building.md` rules 9–10:*

- [ ] A Stations tab offers the fabricator, storage locker, terminal, smelter and assembler at their costs.
- [ ] Stations place only on a sealed room's floor; elsewhere they are refused with "only inside a sealed room".
- [ ] Equipment is crafted at any fabricator as a backpack item taking one slot; it is equipped from the inventory anywhere (with the install time) and unequipped back into a free slot; the cargo rack refuses to unequip while its extra slots hold items.
- [ ] The terminal shows the terraform notes and logs.
- [ ] Stations deconstruct with a full refund; a locker's contents drop as a cache.
- [ ] Screenshots of a furnished room and each station screen retained in `production/qa/evidence/story-036-crafted-stations/`.

---

## Implementation Notes

- The habitat's built-in fabricator, locker and terminal stay until story 038.

---

## Out of Scope

- New station kinds beyond the table

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots.

## Files

- `src/building/base_pieces.gd` (stations as room pieces: sealed-room rule, one per cell, keys, signals)
- `src/building/fabricator.gd`, `src/ui/fabricator_screen.gd` (equipment recipes at fabricators, locked refusal)
- `src/building/machine_models.gd` (fabricator, smelter, assembler, locker and terminal models)
- `src/building/placement.gd` (station refund with queued jobs, cache at floor height)
- `src/building/power_grid.gd` (placed stations as loads), `src/building/storage.gd` (placed lockers)
- `src/player/equipment.gd`, `src/player/player.gd`, `src/ui/inventory_panel.gd` (equipment as backpack items; equip and unequip; placed stations wired)
- `src/world/crater.gd`, `src/data/tuning.json` (Stations tab, station costs and loads, equipment items, debug args)
- Evidence: `production/qa/evidence/story-036-crafted-stations/`

## Dependencies

- Depends on: `story-039-power-grid.md`
- Unlocks: `story-037-food-chain.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: closed on the user's play and "close all" (DEFERRED to play: equip/unequip clicks, rack refusal, refunds, locker contents dropping, stations stopping when unsealed)
**Deviations**: suit bench dropped by the user's change (equipment made at the fabricator, carried until equipped); placed-station logic lives in player.gd and base_pieces.gd, not a new stations.gd
**Test Evidence**: `production/qa/evidence/story-036-crafted-stations/` (tests waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Queued jobs refunded when a station is removed; locker and terminal keep working in an unsealed room; duplicate equipment can be crafted ("ALREADY EQUIPPED"); equipment craft time 8 s; equipment items stack to 1 in the backpack · kept 2026-12-10
