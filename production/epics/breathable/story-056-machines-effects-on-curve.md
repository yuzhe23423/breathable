# Story 056: Machines, storage, power and effects on the curve

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rule 4; Interactions)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decision 5 — single objects take the up of their own position; ranges are measured
between 3D positions with unchanged values; storms, lights and particles are oriented to the local up.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none new beyond story 053

**Control Manifest Rules (this layer)**: N/A (no control manifest)

Everything that is not a base piece stands and works correctly on the curve.

---

## Acceptance Criteria

- [ ] Machines, storage, power poles, growables, ground paint and dropped stacks are placed upright through
  `site_to_world`, within 5 cm of the ground.
- [ ] Power-pole reach, the hopper's fill range, interaction and storage pull keep their values and work between 3D
  positions.
- [ ] Dust storms, lights and particles fall and point along the local up wherever they are.
- [ ] Every existing machine, storage, power, food-chain and terraform test passes.

## Out of Scope

- The other sites (057), the sun (058).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/planet/machines_on_curve_test.gd` (upright, on the ground, ranges), and
screenshots of a powered base and a dust storm on the planet in
`production/qa/evidence/story-056-machines-effects-on-curve/`.

## Dependencies
- `production/epics/breathable/story-055-building-on-curve.md`

## Files

- `src/building/power_grid.gd`, `src/building/producers.gd`, `src/building/bioreactors.gd`, `src/building/boosts.gd`
  (labels through the player's site frame; player feet in the local map)
- `src/building/machine.gd` (`stand_effects`), `src/building/placement.gd` (calls it on the planet)
- `src/terraform/growables.gd` (`frame`, `Kind.instance_transform`), `src/terraform/ground.gdshader` (`on_planet`:
  local x, z from UV2, up from the planet's centre, site weight in UV.y fading every terraform effect)
- `src/planet/planet_tiles.gd`, `src/planet/planet_ground.gd` (site looks per grid point: frost, hollow, weight, local
  x, z; the site's ground material on its tiles), `src/world/terrain.gd` (`face_look`, `relief_reach`)
- `src/world/dust_storm.gd`, `src/world/dust_wall.gd` (camera read in the local map, wall bent onto the curve, dust
  upright), `src/player/respawn.gd` (dropped stacks through the frame, local feet), `src/player/player.gd` (chips,
  pieces and dispenser aim along the body's up)
- `src/world/crater.gd` (home's frame built before anything is placed: `_prepare_planet`; frames handed to systems;
  `--evidence`)
- `src/building/storage.gd` not changed (its ranges are in the local map already)
- `tests/integration/planet/machines_on_curve_test.gd` + `.uid` (new)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/machines_on_curve_test.gd`
  (8), passing; the machine, storage, power, food-chain and terraform tests pass in the full suite. Seen failing
  first: interaction prompts showed while flying high over the pod; machines placed before the planet started stood
  5.8 km away (wrapped twice; the new start-up test was watched failing).
- Run result: OBSERVED — `production/qa/evidence/story-056-machines-effects-on-curve/`: a solar panel, battery, pole,
  O2 generator and crate upright on the curve, and the same base in a dust storm with the dust falling along the local
  up.
- Own calls:
  - Free flight turns interaction off (no prompts, mining, building or storage while flying).
  - Solar output uses the sun over the grid's site centre (also listed under story 058).
  - Machine particles keep their gravity along the local up by turning their gravity vector with the ground's basis,
    not by changing their emitters.
