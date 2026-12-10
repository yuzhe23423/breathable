# Story 039: Power grid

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
**Requirement**: Brief MVP feature 38

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 38 and `design/gdd/base-building.md` rules 17–22:*

- [ ] The pod power cell gives 5 kW; solar panels give 4 kW in full sun, follow the day curve to 0 at night and drop to ×0.5 / ×0.25 in light / heavy storms; battery banks store 40 kWh at up to 10 kW; the fission reactor gives a steady 30 kW and replaces the power unit.
- [ ] Sources, batteries and power poles link everything within 15 m into one grid; a pole within range of two grids joins them.
- [ ] Each load draws its kW from rule 18 while working; the Sabatier plant runs on grid power instead of a power unit within 25 m.
- [ ] When demand exceeds supply, life support is served first and every other load runs at the remaining share; batteries charge from surplus and discharge when short.
- [ ] Near a grid the visor shows supply / demand in kW and battery charge; POWER LOW shows when life support is short.
- [ ] Every number lives in the data file; screenshots of a solar field at noon and at night, a battery charging, the HUD gauge and POWER LOW retained in `production/qa/evidence/story-039-power-grid/`.

---

## Implementation Notes

- Generalise `src/building/power_grid.gd` (today: power units power Sabatier plants within 25 m). Day curve from `src/world/day_night.gd`; storm strength from `src/world/dust_storm.gd`.
- Build order: after story 035 (base building), before story 036 (crafted stations).

---

## Out of Scope

- Drawn cables; wind or geothermal power

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots.

## Files

- `src/building/grid_solver.gd` + `.uid` (new: grids, life-support-first allocation, batteries)
- `src/building/power_grid.gd` (sources, loads, shares, Sabatier on grid, HUD gauge picks the nearest grid)
- `src/building/producers.gd`, `src/terraform/terraform.gd`, `src/player/player.gd`, `src/player/needs.gd` (work and refill scaled by power share)
- `src/building/machine_models.gd` (solar panel, battery bank, power pole, reactor radiators)
- `src/player/player_hud.gd` (power gauge, battery bar, POWER LOW), `src/world/habitat.gd` (radius)
- `src/world/crater.gd`, `src/data/tuning.json` (power block, new recipes, Industry tab, --battery)
- Evidence: `production/qa/evidence/story-039-power-grid/` (solar-noon, solar-night, power-low, build-power)

## Dependencies

- Depends on: `story-035-base-building.md`
- Unlocks: `story-036-crafted-stations.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: closed on the user's play and "close all" (DEFERRED to play: a pole joining two grids, the reactor's steady 30 kW)
**Deviations**: HUD gauge fixed to show the nearest grid (was always the pod/habitat cell)
**Test Evidence**: `production/qa/evidence/story-039-power-grid/` (tests waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Battery time in game hours (full 40 kWh at 10 kW ≈ 30 s real); solar follows sun height (0 at sunrise/sunset); storms blend the solar factor by strength; full Sabatier/CO₂ stores stop drawing power; O₂ generator's personal refill works unpowered; NO POWER label only on Sabatier plants · kept 2026-12-10
