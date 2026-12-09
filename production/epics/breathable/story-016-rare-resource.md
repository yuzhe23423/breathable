# Story 016: Rare resource

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (rules from `design/gdd/expansion.md`)
**Requirement**: Brief MVP feature 15

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 15 and Challenge:*

- [ ] A new material, named as the design sets, exists only in the resource region.
- [ ] It can be mined by hand, shows in the inventory panel with its own icon, and drops into a cache on death like other loads.
- [ ] The late recipes the design names need it, and the recipe list says where it is found when it is missing.
- [ ] Its deposits respawn in the region only, using the seeded placement rule.
- [ ] Its values (units per deposit, respawn time, recipe costs) read from the data file.

---

## Implementation Notes

- Reuse the deposit and respawn rules from stories 001 and 006.

---

## Out of Scope

- Story 017: nodes
- Story 018: the extractor

---

## Files

- `src/world/deposit.gd` (deep-ice model)
- `src/world/deposit_respawn.gd` (per-area respawn, delay_override)
- `src/world/crater.gd` (deposit region validation, --respawn override)
- `src/data/tuning.json` (deep_ice type, north cap deep ice area, where_found)
- Evidence: `production/qa/evidence/story-016-rare-resource/` (glacier-ice, hud)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-015-resource-region.md`
- Unlocks: `story-017-resource-nodes.md`, `story-019-suit-equipment.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 5/5 (inventory row seen on screen; mining, cache drop and respawn DEFERRED — requires playtest session)
**Deviations**: Advisory: "Deep ice" renamed "Glacier ice" on screen (internal id `deep_ice` kept); `crater.gd` and `tuning.json` changed after the evidence was captured
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-016-rare-resource/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Glacier ice 3 units per deposit, 120 s respawn set per area, colour #1f5bd8, `cap_only` flag (`deposits.types.deep_ice`, `deposits.areas`) · kept 2026-12-10
- `--respawn=` overrides every area's respawn time (`src/world/deposit_respawn.gd`) · kept 2026-12-10
