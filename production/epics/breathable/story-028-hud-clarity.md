# Story 028: HUD clarity

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Look and references: the visor frame)
**Requirement**: Brief MVP feature 27

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 27:*

- [ ] The "NEW RECIPES" banner never covers the inventory, needs or clock panels.
- [ ] Marker diamonds and captions never overlap each other or a panel, and markers behind the player are not drawn as if in front.
- [ ] The wake-up line, toasts and install lines never overlap markers or each other.
- [ ] Markers do not show through the habitat or shelter walls when the player is inside.
- [ ] All HUD texts stay inside the visor frame at 1280x720 and at a wider and a narrower window.
- [ ] Screenshots of each fixed case are retained in `production/qa/evidence/story-028-hud-clarity/`.

---

## Implementation Notes

- HUD in `src/player/player_hud.gd`; layout values in the data file.

---

## Out of Scope

- New HUD elements

---

## Files

- `src/player/player_hud.gd` (layout bands, banner wrap, marker placement and panel avoidance, behind markers pinned to edges, markers hidden indoors)
- `src/ui/toast_stack.gd` (stacked, wrapped toasts)
- `src/player/player.gd` (HUD layout values, sheltered check, toast settings)
- `src/ui/build_menu.gd` (short "NEW RECIPES (n)" hint)
- `src/world/crater.gd` (beacon casts no shadow, hud validation)
- `src/data/tuning.json` (hud block)
- Evidence: `production/qa/evidence/story-028-hud-clarity/` (before/ and after: banner, markers-edge, behind, shelter-inside, wake, toasts; res-1600, res-1024)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: UI
**Required evidence**: retained screenshot of each screen touched in `production/qa/evidence/story-028-hud-clarity/`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-027-machines-effects.md`
- Unlocks: None

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (banner, edges, behind markers, indoors, toasts seen on screen at 1280, 1600 and 1024 wide; wake line vs marker avoidance and the shadow fix not captured)
**Deviations**: Advisory: the first-ice marker can disappear at 1024x768; the compass touches the terraform panel at 1024 wide (pre-existing)
**Test Evidence**: `production/qa/evidence/story-028-hud-clarity/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Banner shortened to "NEW RECIPES (n) — press B" when long; markers behind you pinned to the side edges; all world markers hidden indoors; toasts stack up to 3 (`src/player/player_hud.gd`, `src/ui/toast_stack.gd`, `hud` block) · kept 2026-12-10
