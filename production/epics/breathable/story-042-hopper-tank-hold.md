# Story 042: Hopper tank and cargo hold

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rule 7)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: N/A — a screen on the existing transfer-screen pattern
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The hopper gets its screen: a methalox tank to fill and a cargo hold to load, both of which will travel with the player.

---

## Acceptance Criteria

- [ ] E at the hopper opens its screen with the backpack, a fuel tank (methalox only, 40) and a 12-slot cargo hold (stack limit 50).
- [ ] Methalox moves into the tank like any transfer; the tank refuses every other item with a message.
- [ ] A Sabatier plant within 15 m of the pad fills the tank from its store until the tank is full.
- [ ] The screen shows the tank level and a FLY button that stays disabled until story 045.

## Implementation Notes

- Build on `transfer_screen.gd` and `Storage` rather than a new grid; the hold counts as storage for nearby pull only when the player stands at the pad.
- Tank size, hold slots, stack limit and fill range go in `src/data/tuning.json`.

## Out of Scope

- Fuel costs, the globe and flying (stories 043–045).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Retained screenshots of the hopper screen (empty, part-filled tank, a refused item) in `production/qa/evidence/story-042-hopper-tank-hold/`.

## Dependencies
- `production/epics/breathable/story-041-launch-pad-hopper.md`

## Files

- `src/ui/hopper_screen.gd` + `.uid` (new: tank gauge, disabled FLY, in-panel refusals)
- `src/ui/transfer_screen.gd` (store-top and footer hooks)
- `src/building/hopper.gd` (tank fill rules), `src/building/storage.gd` (hopper hold unit, spill on removal)
- `src/building/power_grid.gd` (Sabatier within 15 m fills the tank)
- `src/player/player.gd`, `src/world/crater.gd`, `src/data/tuning.json` (screen wiring, validation, --tank, --open=hopper, --tank_try)
- `tests/unit/travel/hopper_tank_test.gd` + `.uid` (6 tests)
- Evidence: `production/qa/evidence/story-042-hopper-tank-hold/`
