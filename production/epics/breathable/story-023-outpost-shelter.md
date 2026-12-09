# Story 023: Outpost shelter

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md` Core Rule 12)
**Requirement**: Brief MVP feature 22

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 22:*

- [ ] An "Outpost shelter" recipe unlocks at 30% terraform and costs iron 12, rock 8, sulfur 2.
- [ ] It can be placed anywhere outside the crater rim on walkable ground; the ghost is red inside the crater, with the reason.
- [ ] Standing inside a built shelter refills O₂ and Warmth like the habitat.
- [ ] When a unit dies, the next one wakes at the nearest built shelter to where it died (the habitat counts as one), with its equipment; the death cache stays where the unit fell.
- [ ] Equipment is still crafted only at the main habitat.
- [ ] Refill rates, radius, costs and texts read from the data file.

---

## Implementation Notes

- Reuse the habitat's refill and the machine placement code.

---

## Out of Scope

- Crafting equipment at shelters

---

## Files

- `src/building/recipes.gd` (outside_rim)
- `src/building/placement.gd` (outside-the-rim check and reason)
- `src/building/machine_models.gd` (shelter dome model)
- `src/building/machine.gd` (shelter lamp)
- `src/player/player.gd` (is_sheltered_at, wake position, dome walls with an open doorway)
- `src/player/respawn.gd` (wake at the nearest shelter)
- `src/ui/build_menu.gd` (11th recipe on the - key)
- `src/world/terrain.gd` (inside_rim)
- `src/world/dust_storm.gd` (shelters count as indoors)
- `src/world/crater.gd` (shelter validation and wiring)
- `src/data/tuning.json` (shelter recipe, placement reason, shelter block, rate)
- `project.godot` (recipe_11 on the - key)
- Evidence: `production/qa/evidence/story-023-outpost-shelter/` (shelter, inside, ghost-red, wake)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-022-open-map.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (refill, waking at the nearest shelter vs the habitat, cache staying and storm indoor fade checked headless; shelter, inside, red ghost and wake seen on screen; the − key DEFERRED — requires playtest session)
**Deviations**: Advisory: `project.godot` gained the − key (approved); the window boxes were flattened after the first capture
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-023-outpost-shelter/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Dome 6 m, door faces south, indoor radius 2.6 m, habitat refill rates, on the − key (`src/building/machine_models.gd`, `shelter` block, `project.godot`) · kept 2026-12-10
- Ties go to the habitat; wake-up "SUIT UNIT 07" since numbering starts at 7 (`src/player/respawn.gd`, `death.first_respawn_unit`) · kept 2026-12-10
