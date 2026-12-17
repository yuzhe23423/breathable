# Story 055: Building on the curve

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rule 4; Interactions: placement and base building)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decision 5 — the placement ghost ray-casts the ground along the local up, stands
upright and snaps to the grid of the structure it joins; every piece of one connected structure shares the frame of its
first piece (rigid), so rooms seal exactly as today; rules and costs unchanged.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none new beyond story 053

**Control Manifest Rules (this layer)**: N/A (no control manifest)

Placing, joining and sealing base pieces, pads and the hopper on a round planet.

---

## Acceptance Criteria

- [ ] The ghost stands upright on the ground under the aim, snaps to the grid of the structure it would join (or starts
  a new one), and is refused with the same reasons as today.
- [ ] Pieces of one connected structure share its first piece's frame; a room built 350 m from home's centre seals and
  its pieces meet with no gap.
- [ ] The launch pad's flatness check and the hopper's "on a pad" check work on the curve; deconstruction and refunds
  are unchanged.
- [ ] Every existing placement, room and seal test passes (moved to local coordinates where needed).

## Implementation Notes

- A structure's frame is fixed when its first piece is placed; later pieces snap in that frame even if they reach
  past it.

## Out of Scope

- Machines, storage, power, growables and effects (056).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/planet/building_on_curve_test.gd` (room at a core edge seals, no gaps, ghost
upright), and screenshots of a room at a core edge and the pad and hopper in
`production/qa/evidence/story-055-building-on-curve/`.

## Dependencies
- `production/epics/breathable/story-054-home-on-sphere.md`

## Files

- `src/building/placement.gd` (aim turned into the local map, ghost and machines through the frame, `build_radius`)
- `src/building/base_pieces.gd` (`frame`, each structure rigid in its first piece's frame: `anchor_for`,
  `local_transform`, `replace_models`; door watch in local)
- `src/planet/site_frame.gd` (`rigid_transform_of`, `place_rigid`)
- `src/world/crater.gd` (frames handed to placement and base; `placement.outside_site_reason` required),
  `src/data/tuning.json` (`placement.outside_site_reason`, `planet.site_margin`)
- `tests/integration/planet/building_on_curve_test.gd` + `.uid` (new)
- Not changed: `machine_models.gd`, `hopper.gd`, `rooms.gd` (their checks already work in the local map)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/building_on_curve_test.gd`
  (4), passing; the existing placement, room and seal tests pass in the full suite.
- Run result: OBSERVED — `production/qa/evidence/story-055-building-on-curve/01-room-pad-hopper-near-core-edge.png`: a
  sealed 3 × 3 room 350 m from home's centre and a launch pad with the hopper on it, upright on the curve, from 25 m
  up. The first capture of this shot showed no pad: start-up `--place` machines were wrapped twice (fixed; see story
  054's record).
- Own calls:
  - Nothing can be built past home's own ground (its play radius plus `planet.site_margin`, 25 m) or, at a far site,
    past that site's; the refusal reads "too far from the landing site — build closer" (`placement.outside_site_reason`).
  - The dev argument `--view=<x>,<z>,<metres up>,<heading>,<pitch>` starts in free flight over home's local point.
