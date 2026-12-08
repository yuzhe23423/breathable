# Story 008: Day/night cycle and cold nights

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 8

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 8 and Challenge:*

- [ ] A full day lasts 180 s with a night about a third of it; play starts just before sunrise.
- [ ] The sun, sky, stars, two moons and a headlamp spotlight follow the cycle; nights are dark enough to need the lamp.
- [ ] At night Warmth drains 1.5/s and O₂ drains 1.3x faster; by day Warmth drains 0.25/s.
- [ ] The habitat or a heater field refills Warmth at 15/s.
- [ ] Day length, night fraction and drains read from the data file.

---

## Implementation Notes

- Start values from `prototypes/breathable/config.js`.

---

## Out of Scope

- Story 009: death at zero

---

## Files

- `src/world/day_night.gd` (new, sol clock: sun, stars, two moons, headlamp, night value, HUD clock)
- `src/terraform/sky.gd` (daylight blend on top of the terraform look)
- `src/player/needs.gd` (warmth drain day/night, O2 1.3x at night, habitat warmth refill, stage relief on both)
- `src/player/player.gd` (Needs gets the day block)
- `src/player/player_hud.gd` (SOL clock with sun or moon glyph)
- `src/world/crater.gd` (day block validation, DayNight, --time and --day_seconds)
- `src/data/tuning.json` (day block, needs.warmth_refill_hab)
- `.gd.uid` file beside the new script (Godot-generated)
- Evidence: `production/qa/evidence/story-008-day-night-cold/`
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

- Depends on: `story-002-needs-hud.md`
- Unlocks: `story-009-death-and-units.md`, `story-012-dust-storms-thin.md`

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 5/5 passing
**Deviations**: Advisory: a large white frost plate in the foreground of the screenshots; shared files (`needs.gd`, `player.gd`, `player_hud.gd`, `sky.gd`, `crater.gd`, `tuning.json`) also carry later stories' edits
**Test Evidence**: waived at qa.level minimal (screenshots in `production/qa/evidence/story-008-day-night-cold/`)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Drains blend through a short dusk and dawn ramp instead of switching at once (`src/data/tuning.json` day.drain_ramp 0.1) · kept 2026-12-08
- HUD clock reads "SOL 1 12:12" in 24 h format with a sun or moon glyph (`src/player/player_hud.gd`) · kept 2026-12-08
- Moons named Phobos and Deimos, 700 stars (`day.moons`, `day.stars`) · kept 2026-12-08
- Headlamp is a 30 degree spotlight with 40 m range (`day.lamp`) · kept 2026-12-08
