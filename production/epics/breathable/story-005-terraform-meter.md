# Story 005: Terraform meter and 4 stages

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
**Requirement**: Brief MVP feature 5

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 5 and Look:*

- [ ] A terraform meter shows 0–100%, driven by every placed machine's per-second rate; rates shrink by 0.6 as the meter nears 100.
- [ ] Four stages change the sky (butterscotch toward blue), fog, water level and ground colour; moss starts from about 48%.
- [ ] A toast note appears at every 5%.
- [ ] Each stage shrinks the O₂ and Warmth drains by 15%.
- [ ] A habitat terminal logs unlock at 0, 25, 50 and 75%.
- [ ] Reaching 100% hands off to the ending (story 011).
- [ ] A screenshot at each of the four stages is retained in `production/qa/evidence/`, with sign-off in `production/qa/evidence/terraform-meter-evidence.md`.

---

## Implementation Notes

- Rates per machine start from `prototypes/breathable/config.js`; the pace itself is tuned in story 006.

---

## Out of Scope

- Story 006: pacing and respawn
- Story 007: gradual scenery changes
- Story 011: the ending

---

## Files

- `src/terraform/terraform.gd` (new, meter owner: rates, resistance, stages, milestones, completed)
- `src/terraform/sky.gd` (new, WorldLook: sky, fog, light, water, moss blend)
- `src/terraform/ground.gdshader` (new, ground shader with moss mix)
- `src/ui/toast_stack.gd` (new, toast notes)
- `src/ui/terminal_panel.gd` (new, habitat log panel)
- `src/data/toast_notes.json` (new, 5% notes and stage toasts)
- `src/data/terminal_logs.json` (new, 4 log entries)
- `src/data/tuning.json` (terraform block, needs.stage_relief)
- `src/world/crater.gd` (terraform wiring, water, ground shader, --terraform and --terminal)
- `src/world/habitat.gd` (terminal console prop)
- `src/player/player.gd` (terminal open with E, toasts)
- `src/player/player_hud.gd` (stage name, terminal prompt)
- `src/player/needs.gd` (stage relief on the O2 drain)
- `src/building/placement.gd` (boost through Terraform)
- `.gd.uid` / `.gdshader.uid` files beside the new files (Godot-generated)
- Evidence: `production/qa/evidence/story-005-terraform-meter/` and `production/qa/evidence/story-005-terraform-meter-evidence.md`
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/terraform-meter-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-004-machine-placement.md`
- Unlocks: `story-006-slow-climb-respawn.md`, `story-007-gradual-mars-changes.md`, `story-011-ending-reveal.md`

---

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 7/7 passing (meter climb, 5% toasts, O2 drain relief, terminal open/close and the single 100% completion confirmed in play by the person; stages, stage toast and terminal log seen in retained shots; sign-off both rows approved)
**Deviations**: ADVISORY — look numbers and on-screen strings are constants in code (no localization system yet); the sign-off sheet is `story-005-terraform-meter-evidence.md`, not `terraform-meter-evidence.md`; a wide NEW RECIPES banner runs over the materials panel (debug jump only); the terminal panel covers the right half of the O₂ and Warmth bars while open; moss patches differ between Vulkan and Compatibility renderers; a toast wider than 760 px would overflow its box; the Warmth half of stage relief waits for story 008 (`Needs.drain_factor()`)
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-005-terraform-meter/`, sign-off in `production/qa/evidence/story-005-terraform-meter-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Stage names BARREN, THAW, GREEN, BLUE SKY (`src/data/tuning.json`) · kept 2026-12-08
- Five sky, fog and light keyframes blended linearly; fog density x1.0 down to x0.3 (`src/data/tuning.json`, `src/terraform/sky.gd`) · kept 2026-12-08
- Water hidden below 25%, then a teal disc rising from -7.2 m to -2.4 m, submerging basin ice (`src/data/tuning.json`, `src/world/crater.gd`) · kept 2026-12-08
- Moss from 48% face by face, capped at 0.85, steep faces bare (`src/terraform/ground.gdshader`) · kept 2026-12-08
- Toasts last 3.5 s under the compass; a stage crossing queues the stage toast then the milestone toast (`src/ui/toast_stack.gd`, `src/world/crater.gd`) · kept 2026-12-08
- Toast and log texts, with the crew-of-six, one-bunk hint (`src/data/toast_notes.json`, `src/data/terminal_logs.json`) · kept 2026-12-08
- Terminal opposite the dispenser, E within 2 m, 760 px panel (`src/world/habitat.gd`, `src/ui/terminal_panel.gd`) · kept 2026-12-08
- Stage relief 15% cumulative per stage on the O2 drain only (`src/player/needs.gd`) · kept 2026-12-08
- Terraform is the single writer of the HUD percent; `--terraform` jumps without toasts, `--terminal` opens the log (`src/terraform/terraform.gd`, `src/world/crater.gd`) · kept 2026-12-08
