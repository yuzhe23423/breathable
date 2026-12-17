# Story 047: Polar cap and Olympus sites

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rule 1 rows "North polar cap" and "Olympus caldera", rule 3; acceptance criterion 7)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0001-site-architecture.md` (Accepted)
**ADR Decision Summary**: ADR-0001 — Site architecture. Each site's world lives under one `SiteWorld` node; only the current one is in the tree, others are detached with `remove_child` and kept in memory. Game-wide systems (player, HUD, screens, clock, planet terraform, clues) stay on the crater root and re-point on `SiteManager.site_changed`. Home is built first in today's order (seed 7 unchanged); other sites use their own `RandomNumberGenerator`. No serialisation.
**ADR Version**: 2026-12-14

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The first two real destinations, the cold and the high: each must look and play unlike home from the first second.

---

## Acceptance Criteria

- [ ] North polar cap: the wind-streaked upper ice plain at the lip of one spiral trough whose equator-facing wall is steep and layered and whose pole-facing wall is gentle, Warmth drain ×2.5, solar ×0.5, storms rare, and dry ice deposits (3 CO₂ per hit) that exist nowhere else.
- [ ] Olympus caldera: the dark floor of one collapse pit beside its scalloped, stepped wall, with wrinkle ridges and a graben on the floor and an older pit on the horizon, solar ×1.6, no storms, Warmth drain ×1.5, and basalt deposits that exist nowhere else.
- [ ] Each has a flat landing zone near its centre and enough ice and rock in reach to build a Sabatier plant.
- [ ] Nothing rings the landing zone: each landform lies to one side, the part too big to walk stands as a far backdrop, and the play edge is not a circle (modelled on the real place; sources in the GDD's Site looks rule).
- [ ] Seen from above, nothing is drawn with a ruler: long walls and fronts bend and bulge in lobes, layers vary in thickness and pinch out, repeated features differ in size and spacing, and the Olympus, Valles and Jezero floors carry small craters (top-down maps in the evidence folder, beside the orbital images).
- [ ] Each site's look is signed off from screenshots by day and night.

## Implementation Notes

- Each site has its own seed and random generator; nothing at home moves.

## Out of Scope

- Valles and Jezero (story 048); the wrecks (story 049); what basalt and dry ice make (stories 050–051).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Screenshots of each site by day and night in `production/qa/evidence/story-047-polar-olympus-sites/`, and sign-off in `production/qa/evidence/story-047-polar-olympus-sites-evidence.md`.

## Dependencies
- `production/epics/breathable/story-044-site-switching.md`

## Files

- `src/travel/site_presets.gd`, `src/travel/site_terrain.gd` + `.uid` (new: preset rules, climate lookup, deposit scatter; terrain kinds rebuilt from orbital imagery: polar trough floor under its winding, steep layered wall with slumped blocks, Olympus pit floor beside its scalloped wall, one sharp scarp cut by gullies with troughs on the plateau above, with small craters; layers that vary and pinch out; play edge that wavers; far backdrop arrays)
- `src/travel/site_backdrop.gd` + `.uid`, `src/travel/site_backdrop.gdshader` (new: far ground out to `backdrop_reach`, hazed by its own fog)
- `src/travel/site_world.gd`, `src/travel/site_manager.gd` (build real sites from presets with their own generator; builder hook; backdrop)
- `src/world/crater.gd` (preset registration and validation, per-site build systems, Warmth factor on arrival, storm line, camera reach for the backdrop)
- `src/world/deposit.gd`, `src/player/player.gd` (dry ice 3 CO₂ per hit, basalt columns)
- `src/player/needs.gd`, `src/building/power_grid.gd`, `src/building/placement.gd` (site Warmth and solar factors; work without a pod)
- `src/data/tuning.json` (presets polar and olympus with their real-place terrain, new deposits, storm modes, minimum deposit counts)
- `src/world/day_night.gd` (fix: a new site gets the current daylight on arrival, so the polar night sky goes dark)
- `tests/unit/travel/site_presets_test.gd` + `.uid` (17 tests); `tests/integration/travel/site_terrain_test.gd` + `.uid` (23 tests, all four sites)
- `design/gdd/mars-travel.md` (rule 1 site rows, rule 3 Site looks with sources)
- Evidence: `production/qa/evidence/story-047-polar-olympus-sites/` (sign-off file still to be written by you at close)
