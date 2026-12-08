# Story 009: Death drops load, unit count

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 9

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Goal & fail state and Challenge:*

- [ ] O₂ or Warmth reaching 0 shows a "signal lost" screen for about 2.8 s.
- [ ] The carried load drops as a cache where the player fell.
- [ ] A new unit wakes in the airlock cradle: "SUIT UNIT 07 ONLINE", then 08 and so on.
- [ ] Walking to the cache picks the load back up.
- [ ] Dying is never a run-ender; the terraform meter and machines are untouched.
- [ ] Respawn delay reads from the data file.

---

## Implementation Notes

- The first respawn is unit 07 (the clue in story 010 reads the unit number).

---

## Out of Scope

- Story 010: the clues themselves

---

## Files

- `src/player/respawn.gd` (new, unit number, death, cache, wake, pickup)
- `src/world/cache.gd` (new, cache prop with beacon)
- `src/ui/signal_lost.gd` (new, SIGNAL LOST static screen)
- `src/player/player.gd` (input lock, wake in the cradle)
- `src/player/needs.gd` (refill)
- `src/player/player_hud.gd` (cache marker)
- `src/world/crater.gd` (death block validation, Respawn, --die_in and --cache)
- `src/data/tuning.json` (death block)
- `.gd.uid` files beside the new scripts (Godot-generated)
- Evidence: `production/qa/evidence/story-009-death-and-units/`
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-002-needs-hud.md`, `story-008-day-night-cold.md`
- Unlocks: `story-010-robot-clues.md`

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 6/6 passing
**Deviations**: None beyond shared files (`player.gd`, `needs.gd`, `player_hud.gd`, `crater.gd`, `tuning.json`) also carrying later stories' edits
**Test Evidence**: waived at qa.level minimal (screenshots in `production/qa/evidence/story-009-death-and-units/`)
**Reviewed by**: self, no independent review

## Calls beyond the design
- A second death while a cache is out merges both loads into one cache (`src/player/respawn.gd`) · kept 2026-12-09
- Death screen is static noise with "SIGNAL LOST / RECONNECTING" and a progress bar (`src/ui/signal_lost.gd`) · kept 2026-12-09
- Cache is a crate with a cyan beam and a HUD distance marker (`src/world/cache.gd`, `src/player/player_hud.gd`) · kept 2026-12-09
- Pickup within 2 m (`src/data/tuning.json` death.pickup_radius) · kept 2026-12-09
