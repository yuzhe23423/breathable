# Story 006: Slow climb and respawning deposits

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
**Requirement**: Brief MVP feature 6

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 6 and Build order:*

- [ ] With the prototype's starting rates, 0 to 100% takes about 20–30 minutes of play and needs many machines, not a few.
- [ ] Per-machine rates, the 0.6 resistance and the 1.25 cost growth are in the data file and change the pace when edited.
- [ ] A mined-out deposit comes back after about 75 s elsewhere in its own area (ring, basin or mesa), so building more is always possible.
- [ ] Respawn positions use the seeded gameplay random source; the same seed gives the same layout.
- [ ] Later machines (seeder, nursery) cost rarer materials (sulfur, more ice) as in the recipe list.

---

## Implementation Notes

- Tune by the person's play, not by a script. Starting values: placeBoost 0.5, rates (per second): O₂ gen 0.008, heater 0.005, melter 0.012, mirror 0.01, greenhouse 0.016, seeder 0.02, nursery 0.025, processor 0.035.

---

## Out of Scope

- Story 005: the meter itself
- Story 007: scenery

---

## Files

- `src/world/deposit_respawn.gd` (new, one placement rule for the start layout and respawns, respawn timers)
- `src/world/crater.gd` (deposits through DepositRespawn, --respawn arg)
- `src/world/deposit.gd` (mined_out signal)
- `src/data/tuning.json` (deposits.respawn_seconds 75, deposits.ring)
- `.gd.uid` file beside the new script (Godot-generated)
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

- Depends on: `story-004-machine-placement.md`, `story-005-terraform-meter.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 5/5 passing (pace, respawn and seeded layout confirmed by the person's play)
**Deviations**: Advisory: `crater.gd` and `tuning.json` also carry edits from later stories
**Test Evidence**: waived at qa.level minimal
**Reviewed by**: self, no independent review

## Calls beyond the design
- Habitat ring centred at the origin, radius 14 to 28; respawns take a random free spot in the deposit's own area (`src/data/tuning.json` deposits.ring, `src/world/deposit_respawn.gd`) · kept 2026-12-08
