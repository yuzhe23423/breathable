# Story 048: Valles and Jezero sites

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rule 1 rows "Valles Marineris" and "Jezero", rule 3; acceptance criterion 7)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0001-site-architecture.md` (Accepted)
**ADR Decision Summary**: ADR-0001 — Site architecture. Each site's world lives under one `SiteWorld` node; only the current one is in the tree, others are detached with `remove_child` and kept in memory. Game-wide systems (player, HUD, screens, clock, planet terraform, clues) stay on the crater root and re-point on `SiteManager.site_changed`. Home is built first in today's order (seed 7 unchanged); other sites use their own `RandomNumberGenerator`. No serialisation.
**ADR Version**: 2026-12-14

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The two far destinations, a canyon and a river delta, built on story 047's site presets.

---

## Acceptance Criteria

- [ ] Valles Marineris (Candor Chasma): the chasma floor under one spur-and-gully layered wall with debris fans, a landslide and a light-toned layered mound, the far wall on the horizon, Warmth drain ×0.8, solar ×0.7, with hematite (2 iron per hit) and sulfate seams that exist nowhere else.
- [ ] Jezero: the polygon-cracked crater floor before the western delta's lobed, layered front (a walkable ravine up it, inverted channels on top), the flat-topped Kodiak butte (bare cliff toward the landing, debris apron behind), pale flat rock and dark boulders on the floor, and the rim with the Neretva gap on the horizon, home's climate, and clay deposits that exist nowhere else.
- [ ] Each has a flat landing zone near its centre and enough ice and rock in reach to build a Sabatier plant.
- [ ] Nothing rings the landing zone: each landform lies to one side, the part too big to walk stands as a far backdrop, and the play edge is not a circle (modelled on the real place; sources in the GDD's Site looks rule).
- [ ] Seen from above, nothing is drawn with a ruler: long walls and fronts bend and bulge in lobes, layers vary in thickness and pinch out, repeated features differ in size and spacing, and the Olympus, Valles and Jezero floors carry small craters (top-down maps in the evidence folder, beside the orbital images).
- [ ] Each site's look is signed off from screenshots by day and night.

## Out of Scope

- The wrecks (story 049); what hematite, sulfate and clay make (story 050).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Screenshots of each site by day and night in `production/qa/evidence/story-048-valles-jezero-sites/`, and sign-off in `production/qa/evidence/story-048-valles-jezero-sites-evidence.md`.

## Dependencies
- `production/epics/breathable/story-047-polar-olympus-sites.md`

## Files

- `src/travel/site_terrain.gd` (canyon and delta kinds rebuilt from orbital imagery: cratered Candor floor under a winding spur-and-gully wall with debris cones, a landslide fanning out to a lobed toe and a light-toned layered mound in broken steps, far wall as backdrop; cratered Jezero floor before the winding, lobed layered delta front with a ravine, wandering and branching inverted channels, the Kodiak butte and the rim with the Neretva gap as backdrop)
- `src/travel/site_presets.gd`, `src/travel/site_world.gd` (a site may own several unique materials; loose boulders strewn after the deposits, kept off them)
- `src/travel/site_rocks.gd` + `.uid` (new: loose boulders as one low-poly rock in a MultiMesh, scenery only)
- `src/world/deposit.gd`, `src/world/crater.gd` (hematite 2 iron per hit, sulfate seams, clay mounds; yield may name a deposit type)
- `src/data/tuning.json` (presets valles and jezero with their real-place terrain, three new deposit types; sulfate moved to the layered mound's foot, Jezero clay to the delta front's foot)
- `tests/unit/travel/valles_jezero_presets_test.gd` + `.uid` (13 tests); terrain shape tests shared with 047 in `tests/integration/travel/site_terrain_test.gd`
- Evidence: `production/qa/evidence/story-048-valles-jezero-sites/` (sign-off file still to be written by you at close)
