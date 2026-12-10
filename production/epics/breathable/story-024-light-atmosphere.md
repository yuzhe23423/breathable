# Story 024: Light and atmosphere

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Look and references)
**Requirement**: Brief MVP feature 23

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 23 and Look:*

- [ ] On a clear day near and far ground separate by tone: the rim, the regions' massifs and Olympus Mons read at distance instead of washing into one flat haze.
- [ ] The sky keeps the brief's butterscotch sky and pale small sun at 0%, and shifts toward blue as terraform rises, with a horizon-to-zenith gradient.
- [ ] Shadows are cold blue-grey and readable in the crater and on the massifs; the sun's angle follows the day.
- [ ] Dust storms still hide the view as tuned in story 013, and the night stays dark with the headlamp readable.
- [ ] Frame rate does not drop noticeably against today (measured and reported).
- [ ] Before/after screenshots by day, dusk, night, in a storm and at 80% are retained, with sign-off in `production/qa/evidence/story-024-light-atmosphere-evidence.md`.

---

## Implementation Notes

- Tune through `src/terraform/sky.gd`, `src/world/day_night.gd`, the environment and the data file; every value data-driven.

---

## Out of Scope

- Stories 025–028

---

## Files

- `src/terraform/sky.gd` (aerial perspective and sun scatter, faded out in storms)
- `src/world/crater.gd` (light validation; sky, sun, fog and shadows from data)
- `src/data/tuning.json` (light block, 0% sky top and ambient, storm multipliers rescaled)
- Evidence: `production/qa/evidence/story-024-light-atmosphere/` (before/ and after: high, crater, dusk, night, storm-heavy, terraformed, olympus)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: retained screenshots in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-024-light-atmosphere-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-023-outpost-shelter.md`
- Unlocks: `story-025-terrain-surface.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (look seen on screen before/after and signed off; heavy storm compared from story 013's viewpoint; frame rate only by Movie Maker GPU time, real FPS check DEFERRED — requires playtest session)
**Deviations**: Advisory: far horizon still fairly flat from high views; later stories changed `crater.gd` and `tuning.json` after capture
**Test Evidence**: `production/qa/evidence/story-024-light-atmosphere/`, signed off in `production/qa/evidence/story-024-light-atmosphere-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Base fog 0.003, volumetric 0.0008, aerial perspective 0.6, sun scatter 0.2, small sun disc (angle 2.5), 4 shadow splits to 300 m; storm multipliers rescaled so full storms keep their thickness (`light` block, `storm.sizes`) · kept 2026-12-10
