# Story 060: Planet map, biome readout and the hopper in one world

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rules 10–11); `design/gdd/mars-travel.md` (rules 9–13, acceptance criterion 2)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decisions 9 and 10 — the map reads `PlanetGround` and `biome_at` for its globe and
flat views; the hopper keeps its fuel and globe and lands at the target's landing zone in the same world.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none new beyond story 053

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The screens catch up with the round planet.

---

## Acceptance Criteria

- [ ] The map screen shows the whole planet (a turning globe and a flat projection) from the real ground, with each
  site, the player, paths walked and fog where the player has not been.
- [ ] The HUD shows the current biome and the local time.
- [ ] A hop costs the same fuel as today and lands the player at the target's landing zone on the planet; the hopper
  stays at its pad.

## Out of Scope

- The flight across the planet in view (a later story).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Screenshots of the globe map, the flat map, the HUD readout and an arrival in
`production/qa/evidence/story-060-planet-map-hopper/`.

## Dependencies
- `production/epics/breathable/story-059-sites-run-by-distance.md`

## Files

- `src/planet/planet_map.gd` + `.uid` (new: ground image, fog, path), `src/ui/planet_map_view.gd` + `.uid` (new:
  globe and flat views), `src/ui/canvas_ui_globe_map.gdshader` + `.uid` (new)
- `src/ui/map_screen.gd` (`use_planet`, `show_planet_view`, the view key), `src/world/crater.gd` (`_add_planet_map`,
  the bake waited for on exit)
- `src/player/player_hud.gd` (`biome_line` panel under the clock; the local time is story 058's),
  `src/planet/planet_view.gd` (writes the biome underfoot)
- `src/data/tuning.json` (`map.planet`, `planet.biome_labels`)
- `src/travel/site_manager.gd` (travel in one world: story 059's change)
- `tests/integration/planet/planet_map_hopper_test.gd` + `.uid` (new)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/planet_map_hopper_test.gd`
  (5), passing. Seen failing first: walking into another site froze the game 2–15 s while its map relief was baked
  again (now baked once per site on worker threads when the planet starts; the new test was watched failing against
  a re-baking `set_site`).
- Run result: OBSERVED — `production/qa/evidence/story-060-planet-map-hopper/`: the globe and the flat map with the fog
  cleared, the flat map after two walks (path and cleared strips), the HUD's biome line and local clock at the polar
  site, and a hop landed at Olympus. Arguments in `captures.txt`.
- Own calls:
  - The view key is V (`map.planet.view_key`); it cycles site map → globe → flat map while the map is open.
  - The planet map is a 256 × 128 image; walking clears 150 m round the player and adds a path point every 20 m.
  - The globe faces the player when opened, turns 4° a second, is tilted 20°, and darkens its night side to 25%.
  - Titles "PLANET — GLOBE" / "PLANET — FLAT MAP" and the legend "V  site / globe / flat".
  - The HUD's biome line is upper case ("DUST PLAINS", "POLAR ICE", "VOLCANIC HIGHLANDS", "CANYON SYSTEMS",
    "IMPACT CRATER FIELDS"), in a panel under the clock.
  - Unexplored ground on the planet map is hidden like the site map's fog, so the globe starts nearly dark.
  - A player moved without walking (a new unit waking at another site) gets a straight path line on the map from where
    they were.
  - Dev arguments `--map_walk=<lat>,<lon>`, `--map_reveal_all` and `--map_view=globe|flat`.
