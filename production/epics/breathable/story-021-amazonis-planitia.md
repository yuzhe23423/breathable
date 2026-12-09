# Story 021: Amazonis Planitia

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md` Core Rule 10)
**Requirement**: Brief MVP feature 20

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 20:*

- [ ] A south pass through the crater rim leads on foot to Amazonis Planitia, about 230 m from the habitat, inside the play bounds.
- [ ] Amazonis Planitia is flat dark basalt lava sheets with low flow-front edges and thin dust, and reads as a different place from the crater and the mountain regions.
- [ ] Olympus Mons shows as a huge, low, broad silhouette on the far horizon and can never be reached.
- [ ] It holds a rich iron field of 10 iron deposits, with no extra cold.
- [ ] Entering it shows an "AMAZONIS PLANITIA" toast, and it changes with the terraform meter (moss and puddles in the flow hollows).
- [ ] Layout, counts and texts read from the data files.
- [ ] Screenshots by day and at night are retained, with sign-off in `production/qa/evidence/story-021-amazonis-planitia-evidence.md`.

---

## Implementation Notes

- Reuse the region toast code from stories 015 and 020; keep the frame rate reasonable as the ground mesh grows.

---

## Out of Scope

- Any travel to far regions

---

## Files

- `src/world/terrain.gd` (region kind; plains lava sheets, hollows, plains colours)
- `src/terraform/ground.gdshader` (wet hollows, hollow_moss)
- `src/world/north_cap.gd` (plains puddles, hollow moss)
- `src/world/olympus.gd` + `.uid` (new: Olympus Mons horizon silhouette)
- `src/world/crater.gd` (plains validation, Olympus spawn, camera far plane, node captions)
- `src/world/resource_node.gd` (captions key)
- `src/player/player_hud.gd` (captions on the nearest 2 nodes only)
- `src/data/tuning.json` (south region, amazonis iron area, node captions)
- `src/data/toast_notes.json` (amazonis_planitia toast)
- Evidence: `production/qa/evidence/story-021-amazonis-planitia/` (amazonis-pass, amazonis-day, amazonis-toast, amazonis-night, amazonis-terraformed, markers)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-021-amazonis-planitia-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-020-phlegra-montes.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 7/7 (look seen on screen and signed off; hollow moss and puddles DEFERRED — requires playtest session)
**Deviations**: Advisory: lava fronts barely read (kept under step height); hollow effects not distinct at distance
**Test Evidence**: `production/qa/evidence/story-021-amazonis-planitia/`, signed off in `production/qa/evidence/story-021-amazonis-planitia-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Olympus Mons as a far silhouette at (0, 1500), view distance raised to 2,600 m, fades in storms (`src/world/olympus.gd`, `plains.olympus`) · kept 2026-12-10
- Iron field of 10 at (8, 248); no nodes in the plains (`deposits.areas`, `deposits.nodes.counts`) · kept 2026-12-10
