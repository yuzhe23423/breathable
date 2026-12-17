# Story 059: Sites run by distance

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rules 7, 12; acceptance criterion 5)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decision 8 — all five `SiteWorld`s in the tree; a site within `planet.active_radius`
along the ground runs, others are `PROCESS_MODE_DISABLED` and settle their away time when they start again; the current
site is the nearest centre with `planet.switch_margin` hysteresis; the seven scene-wide group queries become per-site.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: confirm a disabled `SiteWorld` runs no `_process`, `_physics_process` or timers (NOT SOURCEABLE in
`docs/engine-reference/godot/`; check by a headless run)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

Walking between sites replaces detaching them: near sites live, far ones wait.

---

## Acceptance Criteria

- [ ] All five sites are in the tree; those beyond `planet.active_radius` do not process, and start again (settling
  their away time) when the player comes near.
- [ ] With an O₂ generator at Olympus and the player at Jezero, Olympus processes no frames and the planet terraform %
  still rises by its rate.
- [ ] The current site is the nearest centre, changing only past `planet.switch_margin`; the HUD, clues, unique
  materials and `site_changed` follow it.
- [ ] Every `deposits` and `resource_nodes` group query asks a site instead of the scene; at home, nothing from another
  site is counted.
- [ ] A new unit wakes at the nearest pod, cradle room or outpost to where the last unit died, at any site.

## Out of Scope

- The hopper and map (060).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Integration test at `tests/integration/planet/sites_by_distance_test.gd` (paused sites, away credit, current site,
scoped queries, respawn). Run result: a headless run log showing far sites idle, in
`production/qa/evidence/story-059-sites-run-by-distance/`.

## Dependencies
- `production/epics/breathable/story-057-far-sites-on-sphere.md`

## Files

- `src/travel/site_manager.gd` (`spread_on_planet`, `follow`, `along`, `all`; travel in one world; detached sites
  freed on exit only), `src/travel/site_world.gd` (`world_env`, `show_as_current`, `in_group`, `of`, `group_in`)
- `src/player/respawn.gd` (`wake_on_planet`), `src/world/crater.gd` (`_wake_on_planet`; sites spread at planet
  entry; game-wide systems pointed at home once the map exists)
- The seven group-query callers: `src/building/placement.gd` (2 deposits, 2 nodes), `src/player/player.gd`
  (2, `current_site`), `src/world/deposit_respawn.gd`, `src/ui/map_screen.gd` (`site`), `src/world/resource_node.gd`
  (`all_in`, `nearest` take a scope)
- `src/data/tuning.json` (`planet.active_radius`, `planet.switch_margin`), `src/planet/planet_view.gd` (keys)
- `src/travel/away_sim.gd` not changed (away sites already count by their rates)
- `tests/integration/planet/sites_by_distance_test.gd` + `.uid` (new)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/sites_by_distance_test.gd`
  (6), passing with no orphans. Seen failing first: the crater's site-change handler ran before the map existed; the
  site manager freed sites still in the tree on exit (engine crash); far sites' detached sky nodes were left as
  orphans.
- Run result: OBSERVED — `production/qa/evidence/story-059-sites-run-by-distance/run-log.txt`: a headless run on the
  planet with the player moved home → polar → Jezero; at each stop only the site under the player runs and it is the
  current site, the other four are idle.
- Own calls:
  - `planet.switch_margin` is 100 m (the GDD's tuning table has `active_radius` but no switch margin value).
  - All four far sites are built when the planet starts (adds to load time) rather than on first approach.
  - Only the current site keeps its sky and sun in the tree (`SiteWorld.show_as_current`); the others' sky nodes
    wait outside it.
  - A new unit wakes at the pod, outpost shelter or sealed-room cradle nearest in a straight line (3D) to where the
    last unit fell, at any site.
  - A site's storm, if it runs while the player is near but another site is current, still reaches the player's
    needs; the sites are ≥ 4 km apart and `active_radius` is 1.5 km, so today only the current site ever runs.
