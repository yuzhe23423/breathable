# Story 004: Machine placement with ghost preview

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 4

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 4 and First minute:*

- [ ] With a recipe picked, a ghost of the machine follows the aim point, snapped to a 2 m grid, tinted valid or invalid.
- [ ] An invalid spot says why (too steep, overlapping, inside the habitat, or missing materials).
- [ ] Left click, F or Enter places it, deducting the cost.
- [ ] All 8 machines exist as separate low-poly models with their own outline.
- [ ] A placed machine works: an oxygen generator refills O₂ 9/s within 7 m and hisses with a wisp of vapour; a heater warms within 8 m.
- [ ] Placing a machine adds 0.5% to the terraform meter at once (the first oxygen generator ticks it up, per the First minute).
- [ ] Placed machines are saved in plain data, not scene state.
- [ ] A screenshot of the ghost and of all 8 machines is retained in `production/qa/evidence/`.

---

## Implementation Notes

- Keep machine state as plain data; scene nodes are looked up from it.

---

## Out of Scope

- Story 005: terraform meter and stages
- Story 006: rates over time

---

## Files

- `project.godot` (place = Enter, cancel_place = right mouse)
- `src/data/tuning.json` (placement block, field rates/radii in needs, recipe footprints)
- `src/building/machines.gd` (new, plain-data machine list)
- `src/building/machine_models.gd` (new, 8 low-poly models)
- `src/building/machine.gd` (new, machine node, vapour and hiss)
- `src/building/placement.gd` (new, ghost, checks, placing)
- `src/player/needs.gd` (o2gen and heater fields)
- `src/player/player.gd` (machines, no mining while placing)
- `src/player/player_hud.gd` (placement note)
- `src/ui/build_menu.gd` (public reason, re-pick clears)
- `src/world/crater.gd` (validation, Placement, --place and --select args)
- `.gd.uid` files beside the new scripts (Godot-generated)
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-001-walk-and-mine.md`, `story-003-recipe-list.md`
- Unlocks: `story-005-terraform-meter.md`, `story-006-slow-climb-respawn.md`

---

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 8/8 passing (ghost, placing, missing-materials text, fields, hiss and the 0.5% boost confirmed in play by the person; invalid reasons, 8 models, vapour and heater warming seen in retained shots)
**Deviations**: ADVISORY — ghost colours, model sizes and accents, and vapour/hiss settings are constants in code; on-screen strings are in code (no localization system yet); the oxygen generator's hiss stream shows as a "2 instances leaked" warning at quit (exit-time only); the ghost stays visible while the mouse is released with Esc; the deposit list is fetched every frame during placement
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-004-machine-placement/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Right mouse or re-picking the recipe cancels placing; the selection stays after placing so several can be built (`src/building/placement.gd`, `src/ui/build_menu.gd`) · kept 2026-12-08
- Reach 12 m; sky aim hides the ghost with "not aimed at the ground"; beyond reach shows "too far" (`src/data/tuning.json`, `src/building/placement.gd`) · kept 2026-12-08
- Centre rounds to the 2 m grid; square footprints o2gen/heater/seeder 1 cell, melter/mirror/processor/nursery 2, greenhouse 3; no rotation (`src/data/tuning.json`) · kept 2026-12-08
- Too steep means more than 0.6 m height spread over the footprint (`src/data/tuning.json`) · kept 2026-12-08
- Check order reach, steep, habitat, machine, deposit, then locked/missing materials; hint wording in red or green (`src/building/placement.gd`) · kept 2026-12-08
- Field radius measured from the machine centre; indoors takes priority over the oxygen generator refill (`src/player/needs.gd`) · kept 2026-12-08
- Ghost colours: translucent green or red with a thin base pad (`src/building/placement.gd`) · kept 2026-12-08
- Model accents (cyan strip, orange coils, blue basin, blue panel, green plants, yellow bands, lime hopper, sapling sticks) and orange plinths (`src/building/machine_models.gd`) · kept 2026-12-08
- Vapour 10 particles for 2.6 s; looping hiss at -14 dB audible to 30 m (`src/building/machine.gd`) · kept 2026-12-08
- `--place=id:x:z` places free with no built count or boost; `--select=<id>` starts with a recipe picked (`src/world/crater.gd`) · kept 2026-12-08
- Build menu reason text shared with placement (`src/ui/build_menu.gd`) · kept 2026-12-08
