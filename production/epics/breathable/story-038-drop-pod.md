# Story 038: Drop pod start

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
**Requirement**: Brief MVP feature 37

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 37 and `design/gdd/base-building.md` rules 1–4:*

- [ ] A new game starts in a 2.5 m drop pod at the crater floor; no habitat stands in the crater.
- [ ] The pod refills O₂ (30/s) and Warmth (15/s) inside and has an 8-slot locker holding the starter kit on the first unit only.
- [ ] The cradle's stencil shows the unit number and goes up at the hatch for each new unit; a REFUEL port and a UNITS 01–12 manifest plate are in the pod; empty bunks and name tags are gone.
- [ ] The next unit wakes at the nearest pod, cradle room or outpost shelter.
- [ ] The ending's helmet-off and pull-back starts from the pod (or the room the unit is in).
- [ ] Brief lines about the habitat, bunks and airlock are reworded to the pod.
- [ ] Screenshots of the pod outside, inside with the kit, and the clues retained in `production/qa/evidence/story-038-drop-pod/`.

---

## Implementation Notes

- Remove the habitat dome, its dispenser, terminal, locker and fabricator; move their roles to the pod and the crafted stations.

---

## Out of Scope

- A second pod or pod upgrades

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots.

## Files

- `src/world/drop_pod.gd` + `.uid` (new: pod shell, hatch, cradle stencil, REFUEL port, manifest plate, supply locker, fabricator slot)
- `src/world/habitat.gd` + `.uid` (removed)
- `src/world/crater.gd`, `src/data/tuning.json` (pod block, starter kit, new items, al_sheet_fab recipe, --unit, --pod_fab)
- `src/player/player.gd`, `src/player/needs.gd`, `src/player/respawn.gd`, `src/player/player_hud.gd` (pod refill, item use, overflow to nearest storage)
- `src/building/fabricator.gd`, `src/building/storage.gd`, `src/building/power_grid.gd`, `src/building/placement.gd` (habitat references moved to the pod)
- `src/world/dust_storm.gd`, `src/world/deposit_respawn.gd`, `src/terraform/growables.gd`, `src/world/rock_scatter.gd`, `src/world/terrain.gd` (habitat references renamed)
- `src/story/clues.gd`, `src/story/ending.gd`, `src/data/clues.json`, `src/data/ending.json`, `src/data/terminal_logs.json`, `src/data/toast_notes.json` (clues and ending from the pod)
- `src/ui/inventory_panel.gd`, `src/ui/terminal_panel.gd`, `src/ui/transfer_screen.gd`, `src/ui/fabricator_screen.gd`, `src/ui/item_icons.gd` (use items, terminal title, small-locker width, wrapped recipe rows, kit and canister renders)
- `design/game-brief.md` (habitat lines reworded to the pod)
- Evidence: `production/qa/evidence/story-038-drop-pod/`

## Dependencies

- Depends on: `story-037-food-chain.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: closed on the user's play and "close all" (DEFERRED to play: pod refill rates, kit and canister use, unit number rising after a death, ending from the pod)
**Deviations**: added fabricator recipe `al_sheet_fab` (3 al_ore → 1 al_sheet, 10 s) so a first sealed room is reachable from the pod alone
**Test Evidence**: `production/qa/evidence/story-038-drop-pod/` (tests waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Pod 2.5 m read as radius (5 m across); finished parts overflow to the nearest storage within 20 m, else WAITING; Enter uses items (canister +100 O₂); a kit-placed fabricator refunds its full cost; no built-in terminal; REFUEL port does the dispenser's job; ending at the sealed room you stand in, else outside the hatch · kept 2026-12-10
