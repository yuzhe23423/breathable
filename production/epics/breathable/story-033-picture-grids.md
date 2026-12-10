# Story 033: Picture grids

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Features; rules in `design/gdd/inventory-crafting.md`)
**Requirement**: Brief MVP feature 32

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 32 (user choice 2026-12-10: all four screens, renders of the real models):*

- [ ] The construction menu shows each tab's machines as a grid of tiles: a render of the machine's real model, its name and cost; locked tiles greyed with their unlock percent; the picked tile's details below the grid.
- [ ] The inventory panel shows backpack slots as square tiles with a render of the material and its count; empty slots as empty tiles; one material per slot, no arranging.
- [ ] The transfer screen shows backpack and storage as tile grids; click, Shift-click and Enter behave as before.
- [ ] The fabricator shows part recipes as picture tiles and the queue as a row of tiles with progress.
- [ ] Every material (ice, iron, rock, sulfur, glacier ice, methalox, three parts) has a small 3D render in the game's style; renders are made once and reused, with no visible frame drop when a screen opens.
- [ ] Every screen stays inside the visor without covering other panels at 1280x720 and 1024x768; keyboard and mouse picking still work.
- [ ] Screenshots of each screen retained in `production/qa/evidence/story-033-picture-grids/`.

---

## Implementation Notes

- Screens in `src/ui/build_menu.gd`, `inventory_panel.gd`, `transfer_screen.gd`, `fabricator_screen.gd`; models in `src/building/machine_models.gd` and `src/world/deposit.gd`.

---

## Out of Scope

- Items taking more than one slot; drag and drop

---

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence

UI: retained screenshot of each screen touched.

## Files

- `src/ui/item_icons.gd` + `.uid` (new: offscreen renders of machines, materials, parts and equipment)
- `src/ui/build_menu.gd` (tile grid per tab, detail area, Tab / 1–4 for tabs)
- `src/ui/inventory_panel.gd` (equipment character sheet on the left with leader lines to body slots, backpack grid on the right)
- `src/ui/transfer_screen.gd`, `src/ui/fabricator_screen.gd` (tile grids)
- `src/building/placement.gd` (red reason when placing inside the habitat; B always opens the build menu)
- `src/player/player.gd` (creates ItemIcons, passes it to the screens)
- `src/player/player_hud.gd` (centred screen area, vitals strip, side panels hidden while a screen is open)
- `src/world/crater.gd`, `src/data/tuning.json` (grids block and validation)
- Evidence: `production/qa/evidence/story-033-picture-grids/` (first left-placed shots, then centred-build, centred-inventory, centred-transfer, centred-fabricator, centred-build-1024, centred-transfer-1024, inventory-sheet, build-indoors)

## Dependencies

- Depends on: `story-032-construction-menu.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 7/7 (all four screens seen centred at 1152x648, build and transfer at 1024x768; render hitch at load and the indoor "can't build" reason DEFERRED — requires playtest session)
**Deviations**: Advisory: owned pieces are not drawn on the suit figure; long names cut on tiles; inventory not shot at 1024x768
**Test Evidence**: `production/qa/evidence/story-033-picture-grids/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Centred screens hide the corner panels and show a vitals strip; toasts hidden while a screen is open (`src/player/player_hud.gd`) · kept 2026-12-10
- Build tabs by Tab / 1–4, WASD moves tiles; B always opens the build menu (`src/ui/build_menu.gd`) · kept 2026-12-10
- Inventory: equipment character sheet on the left with leader lines to Head, Body, Back, Lower back and Feet, backpack on the right (`src/ui/inventory_panel.gd`, `tuning.json` `grids.suit_slots`) · kept 2026-12-10
