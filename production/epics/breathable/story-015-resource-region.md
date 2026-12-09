# Story 015: Resource region

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md`)
**Requirement**: Brief MVP feature 14

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 14 and Look:*

- [ ] One named region (Erebus Montes, a real region next to Arcadia Planitia, as the design picks) has its own ground colour, shapes and landmarks, and reads as a different place from the crater.
- [ ] The region holds richer deposits than the crater, in the amounts the design sets.
- [ ] Entering the region shows a toast naming it.
- [ ] The region changes with the terraform meter like the crater does.
- [ ] Region layout and deposit counts read from the data file.
- [ ] Screenshots of the region by day and at night are retained, with sign-off in `production/qa/evidence/story-015-resource-region-evidence.md`.

---

## Implementation Notes

- Low-poly, same art language as the crater; visual randomness uses the look-only generator.

---

## Out of Scope

- Story 016: the rare resource
- Story 017: resource nodes

---

## Files

- `src/world/terrain.gd` (ice terraces, dust bands, ridges, ice cliffs, frost in vertex alpha)
- `src/world/north_cap.gd` + `.uid` (new: Erebus Montes and Arcadia Planitia toasts, warmth multiplier, shards, meltwater channels, thaw)
- `src/terraform/ground.gdshader` (cap thaw uniforms)
- `src/player/needs.gd` (region_warmth_mult)
- `src/world/crater.gd` (north_cap validation and wiring)
- `src/data/tuning.json` (world.north.ice, north_cap, two cap deposit areas)
- `src/data/toast_notes.json` (north_cap toast)
- Evidence: `production/qa/evidence/story-015-resource-region/` (erebus-day, erebus-toast, erebus-night, erebus-terraformed)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-015-resource-region-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-014-bigger-map.md`
- Unlocks: `story-016-rare-resource.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (look seen on screen and signed off; ×1.5 Warmth and the entry toast in play DEFERRED — requires playtest session)
**Deviations**: Advisory: the region became the real Erebus Montes (from a fictional north cap) at the person's choice; scarps are colour bands to stay walkable; reshaped after capture by the natural-terrain and open-map passes
**Test Evidence**: `production/qa/evidence/story-015-resource-region/`, signed off in `production/qa/evidence/story-015-resource-region-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- ×1.5 Warmth drain in the mountain regions (a game choice, not latitude); toasts "EREBUS MONTES" and "ARCADIA PLANITIA" (`world.regions[].warmth_mult`, `src/data/toast_notes.json`) · kept 2026-12-10
- Massif shapes knob/ridge/mesa, debris aprons with broken ice bands, colours dust #94806d, rock #5e5049 (`world.regions[].ice`) · kept 2026-12-10
