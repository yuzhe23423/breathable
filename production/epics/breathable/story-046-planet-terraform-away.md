# Story 046: Planet-wide terraform and sites while away

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rules 14–16, Formulas "Away production"; acceptance criteria 5–6)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0001-site-architecture.md` (Accepted)
**ADR Decision Summary**: ADR-0001 — Site architecture. Each site's world lives under one `SiteWorld` node; only the current one is in the tree, others are detached with `remove_child` and kept in memory. Game-wide systems (player, HUD, screens, clock, planet terraform, clues) stay on the crater root and re-point on `SiteManager.site_changed`. Home is built first in today's order (seed 7 unchanged); other sites use their own `RandomNumberGenerator`. No serialisation.
**ADR Version**: 2026-12-14

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

One planet, one terraform %: every site's machines keep pushing it while the player is elsewhere, and producers keep filling up.

---

## Acceptance Criteria

- [ ] There is one terraform % for the planet; with an O₂ generator at another site and the player at home, 60 s raise it by that machine's rate for 60 s.
- [ ] A site's producers gain stock while away by elapsed seconds / `seconds_per_unit` × the power share at departure, up to their store limit: a Jezero Sabatier plant at 0 holds 10 after 200 s away.
- [ ] On arrival a site's look follows the planet % with its temperature offset (the pole thaws last).
- [ ] Unit tests cover the away terraform sum and the away production cap.

## Implementation Notes

- Keep the away maths in a pure function so the tests need no scene.

## Out of Scope

- Simulating power, storms or needs at a site the player is not at.

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Unit test at `tests/unit/travel/away_sites_test.gd`, passing (BLOCKING at `qa.level: standard`).

## Dependencies
- `production/epics/breathable/story-044-site-switching.md`

## Files

- `src/travel/away_sim.gd` + `.uid` (new: away production, machine rates, terraform gain, effective % with temperature offset)
- `src/travel/site_manager.gd`, `src/travel/site_world.gd` (injectable clock, depart/settle, `left_at`, `temperature_offset`)
- `src/terraform/terraform.gd` (planet % sums current and away sites; look takes the site's offset)
- `src/building/power_grid.gd`, `src/building/producers.gd`, `src/building/bioreactors.gd` (`note_departure`, `catch_up`)
- `src/world/crater.gd`, `src/data/tuning.json` (wiring, test site offset, validation)
- `tests/unit/travel/away_sites_test.gd` + `.uid` (12 tests, including a fake-clock SiteManager round trip)
- Run result: N/A — nothing changes on screen until a site has a non-zero temperature offset (stories 047–048)
