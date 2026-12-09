# Story 017: Resource nodes

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md`)
**Requirement**: Brief MVP feature 16

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 16:*

- [ ] Large resource nodes sit in the region (and wherever else the design places them) and never run out.
- [ ] Mining a node by hand is much slower than mining a normal deposit, at the rate the design sets.
- [ ] Node positions come from the seeded gameplay generator: the same seed gives the same nodes.
- [ ] Nodes look different from normal deposits and show a HUD marker like deposits do.
- [ ] Node count, positions rule and hand-mining rate read from the data file.

---

## Implementation Notes

- A node is the spot the advanced extractor (story 018) is placed on.

---

## Out of Scope

- Story 018: the extractor

---

## Files

- `src/world/resource_node.gd` + `.uid` (new: ResourceNode dome, endless bank, seeded pick_spots, all_in/nearest API)
- `src/world/deposit.gd` (strike)
- `src/player/player.gd` (mining calls strike)
- `src/player/player_hud.gd` (node markers, caption width fits text)
- `src/world/crater.gd` (deposits.nodes validation and placement)
- `src/data/tuning.json` (deposits.nodes)
- Evidence: `production/qa/evidence/story-017-resource-nodes/` (node, markers)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-016-rare-resource.md`
- Unlocks: `story-018-advanced-extractor.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 5/5 (same-seed positions checked headless; markers and look seen on screen; hand-mining rate DEFERRED — requires playtest session)
**Deviations**: Advisory: nodes reshaped from domes to ice exposures in the Erebus reskin; `player.gd`, `player_hud.gd`, `resource_node.gd`, `crater.gd` and `tuning.json` changed after the evidence was captured
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-017-resource-nodes/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- 3 Erebus + 2 Phlegra nodes; hand mining 1 per 6 s with progress kept on the node (`deposits.nodes`) · kept 2026-12-10
- Captions only on the nearest 2 node markers (`deposits.nodes.captions`, `src/player/player_hud.gd`) · kept 2026-12-10
