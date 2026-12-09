# Story 012: Dust storms, thin version

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: M
> **Build step**: thin — dust storms
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief Your systems: dust storms

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*The brief lists dust storms as later (guessed) and Out of scope; this is its simplest version, and you can drop it:*

- [ ] A storm starts at seeded intervals of a few minutes and lasts about 30 s, with a toast "STORM FRONT".
- [ ] During a storm, fog and dust thicken so far objects vanish, and Warmth drains faster.
- [ ] The storm clears and the view returns to normal.
- [ ] Storm timing and strength read from the data file.
- [ ] A screenshot during a storm is retained in `production/qa/evidence/`, with sign-off in `production/qa/evidence/dust-storms-thin-evidence.md`.

---

## Implementation Notes

- Wired to the existing day/night and fog code; no new systems.

---

## Out of Scope

- Story 013: the built-out version

---

## Files

- `src/world/dust_storm.gd` (new, seeded storm timing, ramp, blowing dust)
- `src/terraform/sky.gd` (storm fog blend on top of terraform and daylight)
- `src/player/needs.gd` (faster warmth drain in a storm)
- `src/world/crater.gd` (storm validation, DustStorm, STORM FRONT toast, storm cleared at the ending, --storm and --storm_in)
- `src/data/tuning.json` (storm block)
- `src/data/toast_notes.json` (STORM FRONT text)
- `.gd.uid` file beside the new script (Godot-generated)
- Evidence: `production/qa/evidence/story-012-dust-storms-thin/` and `production/qa/evidence/story-012-dust-storms-thin-evidence.md`
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/dust-storms-thin-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-008-day-night-cold.md`
- Unlocks: `story-013-dust-storms-deepen.md`

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 5/5 passing
**Deviations**: None
**Test Evidence**: `production/qa/evidence/story-012-dust-storms-thin/` (3 images), signed off in `production/qa/evidence/story-012-dust-storms-thin-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- First storm 4 to 6 minutes in, then every 4 to 7 minutes (`src/data/tuning.json` storm.first_after, storm.interval) · kept 2026-12-09
- 4 s ramps in and out, fog x14, Warmth drain x2.5, ochre colour b07a48 (`storm`) · kept 2026-12-09
- Toast "STORM FRONT / Dust coming over the rim. Stay close and stay warm." (`src/data/toast_notes.json`) · kept 2026-12-09
- 400 blowing dust streaks at a 70 degree wind direction (`storm.dust`) · kept 2026-12-09
- Any storm clears at once when the ending starts (`src/world/crater.gd`) · kept 2026-12-09
