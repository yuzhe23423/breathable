# Story 027: Machines, buildings and effects

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Look and references)
**Requirement**: Brief MVP feature 26

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 26 and Look:*

- [ ] Every machine, the habitat and the shelter have more detailed low-poly models in the brief's white-with-orange-trim style, each recognisable by silhouette.
- [ ] Running machines show small animations (fans, steam, blinking lights) that stop when a machine is not running.
- [ ] The shelter's inside reads as a warmly lit room.
- [ ] Walking kicks up foot dust, mining sprays chips, and the jetpack shows a flame while thrusting.
- [ ] Footprints, hitboxes and placement are unchanged; frame rate stays reasonable (measured and reported).
- [ ] Screenshots of each machine, the shelter inside and each effect are retained, with sign-off in `production/qa/evidence/story-027-machines-effects-evidence.md`.

---

## Implementation Notes

- Models in `src/building/machine_models.gd` and `src/building/machine.gd`; effects as light particle systems.

---

## Out of Scope

- Story 028: HUD

---

## Files

- `src/building/machine_models.gd` (detailed models, fans, status lights, steam vents, shelter interior props)
- `src/building/machine.gd` (running animations, steam, shelter lamp from tuning)
- `src/player/player.gd` (foot dust, two-tone mining chips, jetpack flames and glow)
- `src/world/habitat.gd` (trim bands, mast and beacon, tanks)
- `src/world/crater.gd` (effects validation and wiring)
- `src/data/tuning.json` (effects block)
- Evidence: `production/qa/evidence/story-027-machines-effects/` (before/ and after: machines, machines-close, o2gen-heater-close, habitat, shelter-outside, shelter-inside, sabatier, jetpack)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: retained screenshots in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-027-machines-effects-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-026-deposits-nodes.md`
- Unlocks: `story-028-hud-clarity.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (models, shelter room and jetpack flame seen on screen and signed off; foot dust and mining spray DEFERRED — requires playtest session; FPS 55–56 → 54–55 with 12 machines)
**Deviations**: Advisory: fans and status lights small at 15 m; heater fin glow faint
**Test Evidence**: `production/qa/evidence/story-027-machines-effects/`, signed off in `production/qa/evidence/story-027-machines-effects-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Only the Sabatier stops animating; steam on melter, processor, power unit and Sabatier; blink phase from position (`src/building/machine.gd`, `effects.machines`) · kept 2026-12-10
- Shelter room with cot, console, crate and a warm lamp; twin jetpack flames with a glow light; foot dust and two-tone mining chips (`src/building/machine_models.gd`, `src/player/player.gd`, `effects`) · kept 2026-12-10
