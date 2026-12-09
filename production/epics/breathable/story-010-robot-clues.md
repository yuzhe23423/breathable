# Story 010: Hidden-robot clues

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 10

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 10 and Hooks:*

- [ ] At least five clues exist: unit numbers in the respawn text, four bunks with nameplates (VOSS, OKAFOR, LINDQVIST, one UNOCCUPIED, RESERVED), "refuel" and not "eat" at the dispenser, the PWR / TEMP.CORE / CELL visor glitches, and surviving a fall that should kill.
- [ ] A fall faster than about 9 m/s leaves the player unharmed and logs a clue.
- [ ] Each clue is recorded once in plain game state.
- [ ] The HUD says "oxygen" and "hunger" while the clues hint at battery and coolant.
- [ ] The results screen after the ending shows how many of the 5 clues were caught.
- [ ] Nothing says outright that the player is a robot before story 011.

---

## Implementation Notes

- Clue text is data, so it can be edited without code.

---

## Out of Scope

- Story 011: the reveal

---

## Files

- `src/story/clues.gd` (new, five clues recorded once, caught_count and total)
- `src/data/clues.json` (new, nameplates, refuel texts, fall message)
- `src/data/tuning.json` (clues block: fall speed, look range and angle)
- `src/player/player.gd` (refuelled and landed signals)
- `src/player/player_hud.gd` (refuel prompt text from data)
- `src/world/habitat.gd` (five bunks with nameplates)
- `src/world/crater.gd` (clues validation, Clues, --fall and --clues)
- `.gd.uid` file beside the new script (Godot-generated)
- Evidence: `production/qa/evidence/story-010-robot-clues/`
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

- Depends on: `story-002-needs-hud.md`, `story-009-death-and-units.md`
- Unlocks: `story-011-ending-reveal.md`

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 6/6 passing
**Deviations**: Advisory: the story text says "four bunks" but lists five and the build has five; `src/data/terminal_logs.json` says a crew of six with five unslept bunks, which implies six bunks
**Test Evidence**: waived at qa.level minimal (screenshots in `production/qa/evidence/story-010-robot-clues/`)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Five bunks in the habitat (`src/world/habitat.gd`, `src/data/clues.json`) · kept 2026-12-09
- Fall message format `IMPACT %.1f m/s · NO DAMAGE` (`src/data/clues.json`) · kept 2026-12-09
- Dispenser prompt "E  REFUEL" and message "REFUEL COMPLETE – CELL 100%" (`src/data/clues.json`) · kept 2026-12-09
- A nameplate counts as seen within 2.5 m and a 20 degree look cone (`src/data/tuning.json` clues block) · kept 2026-12-09
