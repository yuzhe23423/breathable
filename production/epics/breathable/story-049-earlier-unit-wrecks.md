# Story 049: Earlier units' wrecks

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: S
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rule 4; acceptance criterion 7)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: N/A — props and clues on the existing clue system
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

Every destination hides the wreck of a unit that came before, which feeds the robot story.

---

## Acceptance Criteria

- [ ] Each of the four sites has a wrecked earlier pod (UNIT 03 at the pole, UNIT 05 in Valles, UNIT 09 at Jezero, UNIT 11 on Olympus) with a log plate that counts as a clue when read.
- [ ] Each wreck gives one salvage item, once.
- [ ] The log lines live in `src/data/clues.json` as placeholders until the narrative writes them.

## Out of Scope

- Writing the four log lines (narrative).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/travel/wreck_clue_test.gd` or a playtest record; screenshots of each wreck in `production/qa/evidence/story-049-earlier-unit-wrecks/`.

## Dependencies
- `production/epics/breathable/story-047-polar-olympus-sites.md`
- `production/epics/breathable/story-048-valles-jezero-sites.md`

## Files

- `src/world/wreck.gd` (new: tilted, half-buried earlier pod with a "UNIT nn" stencil, a scorch disc draped over the terrain, debris, and a log plate standing beside it; E reads the plate, then salvages once)
- `src/story/clues.gd` (`add_ids`: the wreck plates count towards the clue total), `src/data/clues.json` (four placeholder log lines `wreck_03/05/09/11`)
- `src/data/tuning.json` (`travel.wrecks` shared block; a `wreck` block per preset: UNIT 03 polar 2 seal, UNIT 05 Valles 2 circuit board, UNIT 09 Jezero 3 aluminium sheet, UNIT 11 Olympus 1 pressure tank)
- `src/player/player.gd` (E on the wreck, prompt, body pushed out of its footprint), `src/travel/site_world.gd` (`wreck`), `src/world/crater.gd` (builds the wreck per preset site, validates the tuning and log lines; debug `--face`, `--read_wreck`, `--salvage_wreck`)
- `tests/integration/travel/wreck_clue_test.gd` + `.uid` (5 tests; 104 in the suite, exit 0; a broken once-only check gave exit 100)
- Evidence: `production/qa/evidence/story-049-earlier-unit-wrecks/` (wreck-polar, wreck-valles, wreck-jezero, wreck-olympus, wreck-plate, wreck-salvaged; stamp.txt)
- The read message covers the plate's own text in the close-up; the log lines stay placeholders until narrative writes them
