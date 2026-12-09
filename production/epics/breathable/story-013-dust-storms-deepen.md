# Story 013: Dust storms, built out

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: L
> **Build step**: deepen — dust storms
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-09

## Context

**GDD**: `design/gdd/dust-storms.md`
**Requirement**: Brief Your systems: dust storms

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*The brief puts weather that soaks, chills and spoils gear out of scope; you can drop this story:*

- [ ] Dust storms are built out as `design/gdd/dust-storms.md` describes.
- [ ] A screenshot is retained in `production/qa/evidence/`, with sign-off in `production/qa/evidence/dust-storms-deepen-evidence.md`.

---

## Implementation Notes

- Start with `/design-system dust-storms`; there is no design doc yet, so the story is built from your choices, not guesses.

---

## Out of Scope

- Story 012: the thin version it grows from

---

## Files

- `src/world/dust_storm.gd` (rewritten: seeded schedule, sizes by weight, Calm/Forecast/Active/Clearing/Halted/Over)
- `src/world/dust_wall.gd` (new, horizon dust wall during the forecast)
- `src/world/storm_wind.gd` (new, wind loop generated in code)
- `src/ui/visor_grit.gd` (new, grit specks on the visor edge)
- `src/world/crater.gd` (storm validation and wiring, storm texts, --storm_size)
- `src/terraform/sky.gd` (set_storm with size fog factors, geometric fog blend)
- `src/terraform/terraform.gd` (machine_rate_mult; placing boost unaffected)
- `src/building/machine.gd` (ochre dust overlay)
- `src/player/player_hud.gd` (STORM IN / STORM line under the SOL clock)
- `src/player/visor_frame.gd` (ring_points for the grit)
- `src/world/day_night.gd` (stars and moons fade in a storm)
- `src/player/needs.gd` (doc comment)
- `src/data/tuning.json` (storm block rebuilt)
- `src/data/toast_notes.json` (storm texts)
- `.gd.uid` files beside the three new scripts (Godot-generated)
- Evidence: `production/qa/evidence/story-013-dust-storms-deepen/` and `production/qa/evidence/story-013-dust-storms-deepen-evidence.md`
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/dust-storms-deepen-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-012-dust-storms-thin.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-09
**Criteria**: 2/2 passing
**Deviations**: Advisory: light fog x3.5 and heavy x70 where the GDD says x8 and x20 (heavy raised at the person's request); terraforming still thins storm fog; four headless "triangulation failed" errors not traced to a cause (engine check judged them pre-existing)
**Test Evidence**: `production/qa/evidence/story-013-dust-storms-deepen/` (13 images), signed off in `production/qa/evidence/story-013-dust-storms-deepen-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Fog: light x3.5, normal x14, heavy x70; geometric fog build-up; terraforming thins storm fog; streak strength 0.7/1.0/1.2 (`src/data/tuning.json` storm.sizes, `src/terraform/sky.gd`) · kept 2026-12-09
- Dust wall of 5 layers upwind over 150 degrees, colours a8703f day and 2b2119 night (`src/world/dust_wall.gd`, `storm.wall`) · kept 2026-12-09
- Machine dust tint b07a48 at up to 40%; 90 visor grit specks (`storm.machine_tint`, `storm.grit`) · kept 2026-12-09
- Toast bodies "Light storm coming. Keep your head down." and "Normal storm coming. Stay close and stay warm."; HUD line orange in the forecast and red in the storm; "STORM PASSED" as a body-only toast (`src/data/toast_notes.json`, `src/player/player_hud.gd`) · kept 2026-12-09
- Under the habitat dome fog, dust and grit fade out over 0.8 s and the wind drops to 30% (`storm.indoor_fade_seconds`, `storm.indoor_wind`, `src/world/dust_storm.gd`) · kept 2026-12-09
- Wind generated in code at -60/-30/-8 dB with gusts every 3-8 s; stars and moons dim in a storm; debug `--storm_size` (`storm.wind`, `src/world/day_night.gd`, `src/world/crater.gd`) · kept 2026-12-09
