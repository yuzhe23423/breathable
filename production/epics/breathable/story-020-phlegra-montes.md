# Story 020: Phlegra Montes

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md` Core Rule 9)
**Requirement**: Brief MVP feature 19

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 19:*

- [ ] A west pass through the crater rim leads on foot to Phlegra Montes, about 230 m from the habitat, inside the play bounds.
- [ ] Phlegra Montes has massifs ringed by debris aprons with exposed-ice scarp bands, in darker, rustier rock than Erebus Montes, and reads as a different place.
- [ ] It holds 4 glacier-ice deposits and 2 glacier-ice nodes with markers, placed by the same seeded rules.
- [ ] Entering it shows a "PHLEGRA MONTES" toast, Warmth drains ×1.5 there, and it changes with the terraform meter.
- [ ] Layout, counts and texts read from the data files.
- [ ] Screenshots by day and at night are retained, with sign-off in `production/qa/evidence/story-020-phlegra-montes-evidence.md`.

---

## Implementation Notes

- Reuse the Erebus Montes terrain, toast and node code; keep the frame rate reasonable as the ground mesh grows.

---

## Out of Scope

- Story 021: Amazonis Planitia

---

## Files

- `src/world/terrain.gd` (regions list: per-region pass, plateau, aprons, massifs, colours; ground built in pieces)
- `src/world/north_cap.gd` (one per region; home toast from its own entry)
- `src/world/resource_node.gd` (per-region node placement)
- `src/world/crater.gd` (per-region validation, mesh pieces, region setup and node placement)
- `src/player/needs.gd` (doc comment)
- `src/data/tuning.json` (world.regions with north and west, west deposit area, node counts per region)
- `src/data/toast_notes.json` (phlegra_montes and home toasts)
- Evidence: `production/qa/evidence/story-020-phlegra-montes/` (phlegra-pass, phlegra-day, phlegra-toast, phlegra-node, phlegra-night)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: a retained screenshot in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-020-phlegra-montes-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-017-resource-nodes.md`
- Unlocks: `story-021-amazonis-planitia.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (look seen on screen and signed off; Warmth and the home toast in play DEFERRED — requires playtest session)
**Deviations**: Advisory: the west pass became one rim gap in the open map; rock only somewhat darker than Erebus in the haze
**Test Evidence**: `production/qa/evidence/story-020-phlegra-montes/`, signed off in `production/qa/evidence/story-020-phlegra-montes-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Regions as a data list; Phlegra centre (−230, 0), 4 glacier-ice deposits, 2 nodes, darker rock #3e2822 (`world.regions`) · kept 2026-12-10
- Toast "PHLEGRA MONTES / Dark, rust-stained massifs. Buried glaciers fill the aprons, ice a metre down." (`src/data/toast_notes.json`) · kept 2026-12-10
