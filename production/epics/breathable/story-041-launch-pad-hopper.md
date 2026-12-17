# Story 041: Launch pad and hopper

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rules 5, 6, 8; acceptance criterion 1)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: N/A — a new build piece and machine on the existing placement system; no architectural choice
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The first step of travel: an outdoor launch pad and a methalox hopper that can only stand on it. The hopper's cabin is a small shelter. Fuel, cargo and flying come in later stories.

---

## Acceptance Criteria

- [ ] At 70% terraform the Industry tab offers a launch pad (4 sulfur concrete + 4 iron plate, a 6 × 6 m slab) that places only outdoors on fairly flat ground.
- [ ] The methalox hopper (2 rocket nozzle + 4 pressure tank + 6 aluminium sheet + 2 circuit board + 1 seal, unlocked at 70%) places only on a pad, and only one hopper can exist; anywhere else the ghost is refused with a reason.
- [ ] Inside the hopper's cabin O₂ and Warmth refill at the pod's rates, with no power needed.
- [ ] Deconstructing a pad with the hopper on it is refused with "remove the hopper first".

## Implementation Notes

- Reuse the placement ghost, the base-piece flatness check and the pod's shelter refill.
- Costs, unlock percents, pad size and refusal texts go in `src/data/tuning.json`.

## Out of Scope

- The fuel tank, the cargo hold and the hopper screen (story 042); flying (stories 044–045).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/travel/launch_pad_test.gd` or a playtest record in `production/qa/playtests/`; screenshots of the pad, the hopper and the build menu in `production/qa/evidence/story-041-launch-pad-hopper/`.

## Dependencies
- None (stories 034–039 are Complete).

## Files

- `src/building/hopper.gd` + `.uid` (new: placement, removal and cabin rules as static functions; solid hull, legs, ladder and cabin walls; floor reached only up the ladder)
- `src/building/placement.gd` (hopper snaps to a pad; pad flatness and not-on-base check; pad remove refusal)
- `src/building/machine_models.gd` (launch pad and hopper models; open doorway with raised hatch, named cabin/ladder/leg geometry)
- `src/player/player.gd` (cabin floor and shelter; hopper collision and ladder climb)
- `src/world/crater.gd`, `src/data/tuning.json` (two recipes, Industry tab, `travel` block incl. `ladder_speed`, validation; `--hold_forward` debug aid)
- `tests/integration/travel/launch_pad_test.gd` + `.uid` (20 tests)
- Evidence: `production/qa/evidence/story-041-launch-pad-hopper/` (incl. hopper-open-doorway, hopper-ladder-climb, hopper-doorway-reached, hopper-cabin-console, hopper-side-blocked)
