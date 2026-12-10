# Story 040: Map

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features)
**Requirement**: Brief MVP feature 39

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 39 and the user's choices (2026-12-10: full map on M, reveal as you explore, simple pins):*

- [ ] M opens a full-screen top-down map of the playable area (Esc or M closes it), in the same panel style as the other screens; the game keeps running as it does under the other screens.
- [ ] The map shows the terrain shaded by height, with the crater rim readable, and the player as an arrow pointing the way they face.
- [ ] Only explored ground is shown: the map starts revealed in a circle around the pod and clears in a circle around the player as they walk; the rest is dark.
- [ ] Icons show the pod, base pieces (as a floor outline), placed machines and stations, outpost shelters and power poles; deposits and nodes show once they have been seen (within marker range), with their resource colour.
- [ ] The mouse wheel zooms and dragging pans; a key recentres on the player.
- [ ] Clicking empty ground drops a pin (up to a tuned limit) and clicking a pin removes it; each pin shows as a marker in the world with its distance, like the deposit markers.
- [ ] Every number (reveal radius, zoom limits, pin limit, colours) is in the data file.
- [ ] Screenshots of the map at the start, after exploring, zoomed in on a base, and a pin in the world retained in `production/qa/evidence/story-040-map/`.

## Out of Scope

- A corner minimap, other landing sites and the Mars globe (rocket travel, later).
- Saving the explored area between sessions (the game has no save yet).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Retained screenshots in `production/qa/evidence/story-040-map/` (UI: not waived at `qa.level: minimal`).

## Dependencies
- `production/epics/breathable/story-038-drop-pod.md` (the pod is the start point)

## Files

- `src/ui/map_screen.gd` + `.uid` (new: baked height-shaded terrain, fog reveal, icons, zoom/pan, pins)
- `src/world/crater.gd` (map setup, validation, --open=map, --reveal, --pins, --map_zoom, --map_centre)
- `src/player/player.gd` (map screen, input lock), `src/player/player_hud.gd` (pin markers in the world)
- `src/data/tuning.json` (map block)
- Evidence: `production/qa/evidence/story-040-map/`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: closed on the user's play and "close all" (DEFERRED to play: reveal while walking, M/Esc close, wheel zoom, drag, C recentre, click pins)
**Deviations**: None
**Test Evidence**: `production/qa/evidence/story-040-map/` (screenshots retained)
**Reviewed by**: self, no independent review

## Calls beyond the design
- North up; opens at zoom 2.5 on the player; up to 5 pins, renumbered on removal; a deposit counts as seen when its ground is revealed; only floor outlines drawn for the base; machines in their build-tab colour; terrain baked at 256² (≈2.7 m per pixel) · kept 2026-12-10
