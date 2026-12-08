# Story 007: Mars changes bit by bit

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 7

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 7 and Look:*

- [ ] As the meter rises, frost patches melt, mist gathers in the basin, puddles of teal water form, then lichen, moss, grass and shrubs appear a little at a time.
- [ ] Ground greens in a patch (about 14 m) around each greenhouse, seeder and nursery, growing to full size over about 150 s.
- [ ] Nursery saplings grow one after another (about 12 s apart); a seeder sprays green bits.
- [ ] Visible change is noticeable between any two 5% steps, not only at stage changes.
- [ ] Terrain recolours without hitching: repaint only when the meter moves enough, or every few seconds while a green patch grows.
- [ ] Visual-only randomness never uses the gameplay random source.
- [ ] Screenshots at about 10%, 30%, 60% and 90% are retained, with sign-off in `production/qa/evidence/gradual-mars-changes-evidence.md`.

---

## Implementation Notes

- Terrain colour is a shader or vertex colour pass, not one mesh swap per step.

---

## Out of Scope

- Story 005: sky and fog stages
- Story 011: the ending

---

## Files

- `src/terraform/growables.gd` (new, frost, mist, puddles, lichen, grass, shrubs as MultiMeshes driven by percent)
- `src/world/terrain_paint.gd` (new, green patches around greenhouses, seeders, nurseries)
- `src/terraform/ground.gdshader` (patch uniforms)
- `src/terraform/terraform.gd` (look_applied signal)
- `src/building/machine_models.gd` (sapling pivots, seeder spout)
- `src/building/machine.gd` (saplings grow in turn, seeder spray)
- `src/building/placement.gd` (growth and start age passed to machines)
- `src/world/crater.gd` (scenery validation, Growables and TerrainPaint, --patch_age)
- `src/data/tuning.json` (scenery block)
- `.gd.uid` files beside the new scripts (Godot-generated)
- Evidence: `production/qa/evidence/story-007-gradual-mars-changes/` and `production/qa/evidence/story-007-gradual-mars-changes-evidence.md`
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/gradual-mars-changes-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-005-terraform-meter.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 7/7 passing
**Deviations**: Advisory: a large white frost plate sits near the default viewpoint at low terraform; `crater.gd` and `tuning.json` also carry later stories' edits
**Test Evidence**: `production/qa/evidence/story-007-gradual-mars-changes/` (5 images), signed off in `production/qa/evidence/story-007-gradual-mars-changes-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- 170 frost plates in clumps, melting between 0% and 25% (`src/data/tuning.json` scenery.kinds.frost) · kept 2026-12-08
- Scenery stays clear of the habitat (11 m) and deposits (2 m) (`scenery.clear_habitat`, `scenery.clear_deposit`) · kept 2026-12-08
- Green patches reach 90% strength, repainted every 0.75 s while growing (`scenery.patches`) · kept 2026-12-08
- Seeder spray: 28 green bits per 3 s puff (`scenery.seeder`) · kept 2026-12-08
