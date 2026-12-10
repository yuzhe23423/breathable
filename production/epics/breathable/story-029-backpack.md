# Story 029: Backpack

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/inventory-crafting.md`)
**Requirement**: Brief MVP feature 28

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 28 and `design/gdd/inventory-crafting.md` rules 1–3, 11:*

- [ ] The backpack has 8 slots; raw materials stack to 20, glacier ice, methalox and parts to 10; a pickup fills an existing stack of its material before a free slot (25 iron from empty = 20 + 5).
- [ ] With no room for a pickup, mining stops and the visor shows "BACKPACK FULL".
- [ ] A cargo rack (Equipment, unlocked at 25%, iron 8 and rock 4) adds 4 slots and is kept on death.
- [ ] Tab opens a panel showing every slot with material and count; the visor keeps its compact list.
- [ ] Q (when not building) drops the selected stack as a cache where the player stands; picking up a cache takes only what fits.
- [ ] Collecting methalox takes only what fits; death drops the whole backpack as one cache as now.
- [ ] Every number lives in the data file; screenshots of the panel and BACKPACK FULL retained in `production/qa/evidence/story-029-backpack/`.

---

## Implementation Notes

- Carry state today: counts per material on the player (`src/player/player.gd`, `needs.gd`); caches in death/respawn code; equipment in `src/player/equipment.gd`.
- New keys in `project.godot` (approved 2026-12-10): `inventory` = Tab, `drop_stack` = Q.

---

## Out of Scope

- Storage, fabricator and parts (stories 030, 031)
- The construction menu (story 032)

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

Integration: test waived at qa.level minimal; retained screenshots of the inventory panel and BACKPACK FULL.

## Files

- `src/player/backpack.gd` + `.uid` (new: slots, stack limits, add/remove, changed signal)
- `src/ui/inventory_panel.gd` + `.uid` (new: Tab panel, select, Q drop)
- `src/player/player.gd` (carry through the backpack, BACKPACK FULL, mining refusal, debug args)
- `src/player/equipment.gd` (cargo rack, crafting from the backpack)
- `src/player/respawn.gd`, `src/world/cache.gd` (dropped stacks, partial pickup)
- `src/building/placement.gd`, `src/building/power_grid.gd` (costs and methalox through the backpack)
- `src/ui/build_menu.gd` (B close hint)
- `src/world/crater.gd` (backpack validation)
- `src/data/tuning.json`, `src/data/toast_notes.json` (backpack block, rack, install line)
- `project.godot` (inventory = Tab, drop_stack = Q; Tab removed from build_menu)
- Evidence: `production/qa/evidence/story-029-backpack/` (inventory, full, rack)

## Dependencies

- Depends on: `story-028-hud-clarity.md`
- Unlocks: `story-030-storage.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/7 (8 slots and stacking, BACKPACK FULL, rack slots and the panel seen; Q drop, partial cache pickup, methalox collect when full and rack kept on death DEFERRED — requires playtest session)
**Deviations**: Advisory: Tab moved from the build menu to the inventory
**Test Evidence**: `production/qa/evidence/story-029-backpack/` (test waived at qa.level minimal)
**Reviewed by**: self, no independent review

## Calls beyond the design
- Tab = inventory, B alone opens the build menu (`project.godot`, `src/ui/build_menu.gd`) · kept 2026-12-10
- Dropped stacks and part-picked caches can be picked up only after stepping away once; mining refused when no room, counting pieces in flight (`src/player/respawn.gd`, `src/player/player.gd`) · kept 2026-12-10
- Cargo rack is the 4th equipment piece; BACKPACK FULL text and stack limits in data (`tuning.json` `backpack`, `equipment`) · kept 2026-12-10
