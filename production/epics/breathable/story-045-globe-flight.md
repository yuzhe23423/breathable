# Story 045: Globe screen and flight

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rules 9, 11; acceptance criterion 3)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: N/A — a screen and a short sequence on top of story 044's switch
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

Choosing where to go: a turning Mars with the five sites on it, the cost of each hop, and the flight that takes the player there.

---

## Acceptance Criteria

- [ ] FLY on the hopper screen opens a slowly turning, draggable Mars globe with a marker for each site; hovering a marker shows its name, distance from here and the fuel for the hop.
- [ ] A site the tank cannot reach shows its fuel in red and cannot be confirmed, and the screen says how much more methalox is needed.
- [ ] Confirming spends the fuel and plays a flight of about `travel.flight_seconds` (12 s): launch burn, the arc drawn over the globe, landing burn; game time moves on by story 043's formula.

## Implementation Notes

- The globe is drawn from data (a sphere with site markers); no external planet texture is required.

## Out of Scope

- The switch itself (story 044); the sites' terrain (stories 047–048).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Retained screenshots of the globe, a red unaffordable site and mid-flight in `production/qa/evidence/story-045-globe-flight/`.

## Dependencies
- `production/epics/breathable/story-043-site-catalogue-fuel.md`
- `production/epics/breathable/story-044-site-switching.md`

## Files

- `src/travel/globe_rules.gd`, `src/ui/globe_screen.gd`, `src/travel/flight.gd` + `.uid` (new: fly rule and sphere maths, the globe screen, the flight sequence)
- `src/ui/hopper_screen.gd` (FLY opens the globe), `src/building/hopper.gd` (burn fuel), `src/world/day_night.gd` (advance hours)
- `src/player/player.gd`, `src/world/crater.gd`, `src/data/tuning.json` (globe wiring, validation, --globe_test, --open=globe, --globe_pick, --fly)
- `tests/unit/travel/globe_rules_test.gd` + `.uid` (10 tests)
- Evidence: `production/qa/evidence/story-045-globe-flight/`
- Look to fix: the launch burn shows the player standing outside watching the hopper, which does not lift; the arc lift (0.2) is subtle; the cabin is cramped with an opaque window (from 041)
