# Story 011: Ending: helmet off, decommission

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 11

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Goal & fail state and Features item 11:*

- [ ] At 100% the ending plays (about 24 s): the visor lifts, "RESPIRATORY SYSTEM: NOT INSTALLED" shows, and the camera pulls back to the robot holding its helmet (a robot head under a gold-visor helmet).
- [ ] Three landers descend; "DECOMMISSIONING UNIT" shows; the eyes dim and the robot slumps.
- [ ] The screen fades with "Mars is breathable. They will never know who made it."
- [ ] A results screen shows clues caught out of 5; Enter returns to the title.
- [ ] A title screen starts the game; P or Esc pauses; R restarts from pause.
- [ ] A screenshot of each beat is retained in `production/qa/evidence/`, with sign-off in `production/qa/evidence/ending-reveal-evidence.md`.

---

## Implementation Notes

- The whole sequence is scripted on a timeline; input is locked during it.

---

## Out of Scope

- Story 010: the clues

---

## Files

- `project.godot` (pause P, restart R, confirm Enter)
- `src/story/ending.gd`, `src/story/ending.tscn` (new, 24 s ending timeline)
- `src/story/ending_robot.gd` (new, robot body holding the gold-visor helmet)
- `src/story/lander.gd` (new, three landers with flame and dust)
- `src/ui/ending_overlay.gd` (new, visor lift, NOT INSTALLED, DECOMMISSIONING, fade text)
- `src/ui/title.gd` (new, title over a slow crater orbit)
- `src/ui/results.gd` (new, clues caught, unit, time played)
- `src/ui/pause_menu.gd` (new, P/Esc pause, R restart)
- `src/data/ending.json` (new, ending and title texts)
- `src/data/tuning.json` (ending and title blocks)
- `src/world/crater.gd` (flow: title, ending, results, pause; --title --ending --ending_t --results --paused)
- `src/player/player.gd` (capture_mouse public)
- `.gd.uid` files beside the new scripts (Godot-generated)
- Evidence: `production/qa/evidence/story-011-ending-reveal/` and `production/qa/evidence/story-011-ending-reveal-evidence.md`
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/ending-reveal-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-005-terraform-meter.md`, `story-010-robot-clues.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 6/6 passing
**Deviations**: Advisory: `crater.gd` and `tuning.json` already hold this story's code from earlier commits
**Test Evidence**: `production/qa/evidence/story-011-ending-reveal/` (8 images), signed off in `production/qa/evidence/story-011-ending-reveal-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- The ending always switches the time of day to 0.42 (`src/data/tuning.json` ending.time_of_day) · kept 2026-12-09
- Results screen titled MISSION LOG, showing unit, clues and time played (`src/ui/results.gd`, `src/data/ending.json`) · kept 2026-12-09
- Title tagline "One suit, one habitat, one red crater to make green." (`src/data/ending.json`) · kept 2026-12-09
- White and orange robot with square eyes and an antenna; three landers at staggered times on flame and dust (`src/story/ending_robot.gd`, `src/story/lander.gd`, `ending.landers`) · kept 2026-12-09
