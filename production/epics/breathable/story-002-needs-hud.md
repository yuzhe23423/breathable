# Story 002: Needs HUD on the visor

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: UI
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 2

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 2 and Look:*

- [ ] A scuffed-glass visor frame draws over the view, with a compass; text is readable at 1080p.
- [ ] Three bars show O₂, Warmth and Hunger, labelled "oxygen" and "hunger" while their glitch labels read PWR, TEMP.CORE and CELL when O₂ is low (green code glitch), and "HR -- bpm" shows on the visor.
- [ ] O₂ drains 1.8/s outdoors (about a 55 s tank), 1.5x when sprinting, and refills 30/s inside the habitat; Hunger drains about 0.17/s.
- [ ] A nutrient dispenser in the habitat refills Hunger and shows "REFUEL COMPLETE – CELL 100%".
- [ ] A terraform panel and a carried-materials panel show; the carried panel hides while the build menu is open.
- [ ] Empty Hunger multiplies O₂ drain by 1.6.
- [ ] Drain rates read from the data file.
- [ ] A screenshot of the HUD at full and low O₂ is retained in `production/qa/evidence/`.

---

## Implementation Notes

- HUD is a `CanvasLayer`; keep the visor frame drawn once. Low-O₂ glitch is visual only.

---

## Out of Scope

- Story 008: warmth drain at night
- Story 009: what happens at zero

---

## Files

- `project.godot` (interact action on E)
- `src/data/tuning.json` (needs block)
- `src/player/needs.gd` (new)
- `src/player/visor_frame.gd` (new)
- `src/player/player_hud.gd`
- `src/player/player.gd`
- `src/player/player.tscn`
- `src/world/habitat.gd` (dispenser, contains())
- `src/world/crater.gd` (needs validation, --needs arg)
- `.gd.uid` files beside the new scripts (Godot-generated)
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: a retained screenshot of each screen touched, in `production/qa/evidence/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `production/epics/breathable/story-001-walk-and-mine.md`
- Unlocks: `story-008-day-night-cold.md`, `story-009-death-and-units.md`, `story-010-robot-clues.md`

---

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 7/8 passing (1 deferred: carried panel hiding while the build menu is open, until story 003 adds the menu; the hook is `set_build_menu_open()` in `src/player/player_hud.gd`)
**Deviations**: ADVISORY — message time, dispenser aim threshold, glitch timing and dispenser position are constants in code, not in `tuning.json`; on-screen strings are in code (no localization system yet); `visor_frame.gd` draws degenerate shapes in a window under about 152x160 (fine at game size)
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-002-needs-hud/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Low-O₂ glitch threshold 25% (`src/data/tuning.json`) · kept 2026-12-08
- Dispenser at about (5.1, -3.6), no collision, E works within 2 m (`src/world/habitat.gd`, `src/data/tuning.json`) · kept 2026-12-08
- "E REFUEL" prompt needs aiming at the dispenser; E itself needs only range (`src/player/player.gd`) · kept 2026-12-08
- Hunger drains indoors too; the habitat radius, open door included, counts as indoors (`src/player/needs.gd`) · kept 2026-12-08
- Sprint drain only while moving; needs keep draining with the mouse released (`src/player/needs.gd`, `src/player/player.gd`) · kept 2026-12-08
- "REFUEL COMPLETE" message lasts 2.5 s in green (`src/player/player_hud.gd`) · kept 2026-12-08
- Glitch look: green text, re-scrambled every 0.08 s, 18% of letters swapped, small shake (`src/player/player_hud.gd`) · kept 2026-12-08
- Bar colours (O₂ cyan, Warmth orange, Hunger yellow), 18 px text, 84 px margin and the panel layout (`src/player/player_hud.gd`) · kept 2026-12-08
- Compass north is -z (`src/player/player_hud.gd`) · kept 2026-12-08
- Visor look: 36 px borders, chamfered corners, glare, 70 scuffs (`src/player/visor_frame.gd`) · kept 2026-12-08
- `--needs=o2,warmth,hunger` debug launch option (`src/world/crater.gd`) · kept 2026-12-08
