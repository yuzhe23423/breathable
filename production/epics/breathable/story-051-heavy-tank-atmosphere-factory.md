# Story 051: Heavy tank and atmosphere factory

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rules 19–20: heavy tank, atmosphere factory; acceptance criterion 8)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: N/A — an upgrade and a machine on existing systems
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The payoff of travel: a bigger tank for longer hops, and the last machine, which needs something from every site.

---

## Acceptance Criteria

- [ ] A heavy tank (4 basalt fibre + 2 pressure tank + 1 seal, assembler, 15 s) fitted at the pad raises the hopper's tank to 70.
- [ ] The atmosphere factory core (2 reactor core + 4 heavy tank + 4 sulfate fertiliser + 4 clay soil + 6 dry ice, assembler, 30 s) is made at the assembler.
- [ ] The atmosphere factory unlocks at 80%, places outdoors, draws 20 kW and terraforms at 4× the atmosphere processor's rate.

## Out of Scope

- Any change to the ending.

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/travel/heavy_tank_test.gd` or a playtest record; screenshots of the factory and the 70 tank in `production/qa/evidence/story-051-heavy-tank-atmosphere-factory/`.

## Dependencies
- `production/epics/breathable/story-050-cross-site-materials.md`
- `production/epics/breathable/story-042-hopper-tank-hold.md`

## Files

- `src/building/hopper.gd` (`tank_max`: `travel.tank_heavy` 70 once the entry has `heavy_tank`, else 40; `fit_heavy`: spends one heavy tank, once, keeps the fuel; `pour` fills to `tank_max`)
- `src/ui/hopper_screen.gd` (right-click a heavy tank in the backpack or hold to fit it; a green "HEAVY TANK FITTED · TANK 70" on the gauge, red when one is already fitted; gauge to `tank_max`), `src/ui/globe_screen.gd` (tank line to `tank_max`)
- `src/building/placement.gd` (`placement.outdoor_only` machines are red over base pieces, like the launch pad)
- `src/building/machine_models.gd` (atmosphere factory: tapered tower with a rotor, two side tanks, two intake fans, steam from three vents), `src/ui/item_icons.gd` (heavy tank and factory core renders; T4 badge colour)
- `src/world/crater.gd` (validates `tank_heavy`, `heavy_tank_item`, `heavy_fitted_format`, item tiers up to T4; debug `--fit_heavy` after `--open=hopper`)
- `src/data/tuning.json` (items heavy_tank T3 and atmo_core T4; both recipes at the assembler; `atmo_factory` recipe: footprint 4, unlock 80%, 1 core + 6 iron plate + 4 sulfur concrete; terraform rate 0.14 = 4 × processor 0.035; power load 20 kW; Terraform tab; travel tank_heavy 70 and texts)
- `tests/integration/travel/heavy_tank_test.gd` + `.uid` (11 tests; 126 in the suite, exit 0; with the fitted-once check removed from `Hopper.fit_heavy` the file gave exit 100)
- Evidence: `production/qa/evidence/story-051-heavy-tank-atmosphere-factory/` (heavy-tank-fitted, tank-50-of-70, factory-powered, factory-close; stamp.txt)
- Not shot: the factory's red ghost over base pieces (rule in `placement.gd`, no test). The factory's other build cost (6 iron plate, 4 sulfur concrete) is my choice; the GDD names only the core
