# Story 019: Suit equipment

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md`)
**Requirement**: Brief MVP feature 18

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 18:*

- [ ] Equipment is crafted at the habitat from a list like the recipe list, each piece once.
- [ ] Faster walk raises walk and sprint speed by the amount the design sets.
- [ ] Bigger tank raises O₂ capacity by the amount the design sets, and the HUD bar shows the larger tank.
- [ ] The jetpack unlocks late and needs the rare resource; it gives short boosts that spend O₂ or fuel as the design sets, and cannot be used without it.
- [ ] Equipment survives death: a new unit wakes with it.
- [ ] Speeds, capacities, boost force, costs and unlock points read from the data file.

---

## Implementation Notes

- The clues frame the player as a robot: the design decides whether equipment reads as "suit gear" or "parts".

---

## Out of Scope

- Story 018: the extractor

---

## Files

- `src/player/equipment.gd` + `.uid` (new: Equipment ownership and stats)
- `src/player/player.gd` (boots speed, jetpack thrust and fuel burn, craft_equipment)
- `src/player/needs.gd` (O₂ capacity from the tank)
- `src/player/player_hud.gd` (longer O₂ bar, install line)
- `src/ui/build_menu.gd` (Equipment list inside the habitat)
- `src/world/crater.gd` (equipment validation, --equip, --craft, --hold_jump)
- `src/data/tuning.json` (equipment block)
- `src/data/toast_notes.json` (install lines)
- Evidence: `production/qa/evidence/story-019-suit-equipment/` (equipment-list, install-line, tank-hud, jetpack)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-016-rare-resource.md` (the jetpack needs it)
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (speeds, tank, jetpack fuel and equipment surviving death checked headless; list, install line, bar and jetpack seen on screen; feel DEFERRED — requires playtest session)
**Deviations**: Advisory: several files changed after the evidence was captured
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-019-suit-equipment/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Equipment list only inside the habitat; number keys craft at once (`src/ui/build_menu.gd`) · kept 2026-12-10
- Jetpack thrust adds to gravity (~26 m per full boost), hold jump from takeoff, fuel remainder carries over (`src/player/player.gd`) · kept 2026-12-10
- Longer O₂ bar for the big tank; install lines "ACTUATOR PACKAGE INSTALLED", "COOLANT RESERVOIR EXPANDED", "THRUSTER MODULE INSTALLED" (`src/player/player_hud.gd`, `src/data/toast_notes.json`) · kept 2026-12-10
