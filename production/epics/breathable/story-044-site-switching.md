# Story 044: Site switching

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rules 2–3, 11–13, 17; acceptance criteria 2 and 4)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0001-site-architecture.md` (Accepted)
**ADR Decision Summary**: ADR-0001 — Site architecture. Each site's world lives under one `SiteWorld` node; only the current one is in the tree, others are detached with `remove_child` and kept in memory. Game-wide systems (player, HUD, screens, clock, planet terraform, clues) stay on the crater root and re-point on `SiteManager.site_changed`. Home is built first in today's order (seed 7 unchanged); other sites use their own `RandomNumberGenerator`. No serialisation.
**ADR Version**: 2026-12-14

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: core Node API (`add_child`, `remove_child`, `free`) — NOT SOURCEABLE in `docs/engine-reference/godot/`; confirm by parse check and headless run that detached sites do not process and nothing leaks at quit

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The core of travel: leaving one play area and arriving in another, carrying only what the design allows, and finding home exactly as it was left.

---

## Acceptance Criteria

- [ ] Flying moves the player, the backpack, equipment, the cargo hold and the fuel left in the tank to the target site; nothing else travels.
- [ ] A first arrival lands at the site's landing zone; a later one lands on the player's pad there if one exists; if the spot is blocked, on the nearest clear flat ground within 40 m.
- [ ] Back at home every piece, machine and storage is as it was left, and a seed-7 run's node positions are unchanged (Erebus (55.94,-266.68), (59.43,-223.31), (16.03,-296.00); Phlegra (-191.11,51.29), (-259.30,-21.73)).
- [ ] A new unit wakes at the nearest shelter at the site where the last unit died, else at the home pod; the hopper stays where it was.

## Implementation Notes

- Until stories 047–048 add real sites, one plain test site (a flat preset) is enough to prove the switch.

## Out of Scope

- The globe screen and the flight sequence (story 045); production while away (story 046); the real site terrains (stories 047–048).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/travel/site_switch_test.gd` (round trip keeps home's pieces and node positions), plus screenshots of arrival and return in `production/qa/evidence/story-044-site-switching/`.

## Dependencies
- `production/epics/breathable/story-042-hopper-tank-hold.md`
- `production/epics/breathable/story-043-site-catalogue-fuel.md`
- `docs/architecture/adr-0001-site-architecture.md` (Accepted)

## Files

- `src/travel/site_world.gd`, `src/travel/site_manager.gd`, `src/travel/flat_terrain.gd` + `.uid` (new: SiteWorld, SiteManager, flat test terrain)
- `src/world/crater.gd` (home content moved under SiteWorld in today's order; SiteManager wiring; --travel, --travel_back; validation)
- `src/player/player.gd`, `src/player/respawn.gd`, `src/ui/map_screen.gd`, `src/world/day_night.gd`, `src/terraform/terraform.gd`, `src/story/clues.gd`, `src/building/placement.gd` (re-point on site_changed; pod null guards)
- `src/data/tuning.json` (landing search, arrival offset, home landing, test site)
- `tests/integration/travel/site_switch_test.gd` + `.uid` (3 tests)
- Evidence: `production/qa/evidence/story-044-site-switching/`
- Known gaps for later stories: death caches and dropped stacks live on the root (show on every site); map fog and pins are shared; placed workstations still point at home while away; HUD power and storm readouts not reset at a site without them
