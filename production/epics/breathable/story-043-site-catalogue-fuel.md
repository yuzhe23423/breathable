# Story 043: Site catalogue and hop fuel

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: S
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rule 1 positions, rules 10–11, Formulas)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: N/A — pure data and formulas, no scene access
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The numbers behind travel, as pure logic the globe and the flight will read: where each site is, how far apart they are, and what a hop costs.

---

## Acceptance Criteria

- [ ] The data file lists the five sites with their real positions (Arcadia 47°N 176°E, Olympus 18.4°N 226.8°E, Valles Marineris 7°S 290°E, north polar cap 86°N, Jezero 18.4°N 77.5°E), and a pure function gives the great-circle distance on a 3389.5 km Mars.
- [ ] Hop fuel = `base_fuel` + ceil(distance_km / `km_per_fuel`) with 4 and 250 from data: home to Olympus 16, to the pole 16, to Jezero 24, to Valles 31.
- [ ] Flight time in game hours = distance_km / 1000 × `hours_per_1000_km` (1 from data).
- [ ] Unit tests cover the four hops from home, a zero-distance hop and that distance is the same both ways.

## Implementation Notes

- A `class_name` on `RefCounted` with static functions, like `GridSolver`, so the tests need no scene.
- Every constant (radius, positions, base fuel, km per fuel, hours) lives in the `travel` block of `src/data/tuning.json`; the tests read their fixtures from constants in the test file.

## Out of Scope

- Using the numbers in a screen or a flight (stories 044–045).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Unit test at `tests/unit/travel/travel_fuel_test.gd`, passing (BLOCKING at `qa.level: standard`).

## Dependencies
- None.

## Files

- `src/travel/sites.gd` + `.uid` (new: great-circle distance, hop fuel, flight hours, site lookup)
- `src/data/tuning.json` (sites and fuel constants in the `travel` block)
- `src/world/crater.gd` (`_validate_sites`, required keys)
- `tests/unit/travel/travel_fuel_test.gd` + `.uid` (11 tests)
- Run result: N/A — no player-visible change; numbers are read by stories 044–045
