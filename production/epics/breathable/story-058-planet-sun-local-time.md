# Story 058: One sun, axial tilt and local time

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rules 6, 8; Formulas: local time; acceptance criterion 4)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decision 7 — one light; the sub-solar point turns once per `planet.sol_seconds` and
follows the 25.19° tilt through the Martian year; `DayNight` gains `sun_dir()` and `local_hour(p)`; cold nights, solar
output, sky and storms read the local sun elevation.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none new beyond story 053

**Control Manifest Rules (this layer)**: N/A (no control manifest)

Each place gets its own time of day and seasons, from one sun.

---

## Acceptance Criteria

- [ ] `local_hour` at noon at home: Olympus 3.4 h later, Jezero 6.6 h earlier (within 0.05 h).
- [ ] With the 25.19° tilt and `planet.year_sols` (668.6), the polar site has sun all sol at northern midsummer and none
  at midwinter; the spike's permanent polar twilight is gone.
- [ ] Night cold, solar output and the sky follow the local sun elevation where the player and each machine stand.
- [ ] Unit tests cover `sun_dir`, `local_hour` and the polar day and night.

## Out of Scope

- Weather per site beyond reading the sun (storm settings blend stays as in the GDD).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Unit test at `tests/unit/planet/planet_sun_test.gd`, and screenshots of home at noon with Olympus in afternoon light and
the pole in summer and winter in `production/qa/evidence/story-058-planet-sun-local-time/`.

## Dependencies
- `production/epics/breathable/story-053-planet-tiles-player.md`

## Files

- `src/planet/planet_sun.gd` + `.uid` (new: `declination_deg`, `sun_dir`, `local_time`, `local_hour`, `elevation_deg`)
- `src/world/day_night.gd` (`planet_sun`, `signal_at`: light, daylight, night cold and HUD clock from the real sun
  over the camera; moons turned to the local sky), `src/building/power_grid.gd` (solar from the sun over the grid's
  site; `frame`), `src/world/crater.gd` (hands home's `PlanetSun` to the clock; the fixed `SunFrame` removed)
- `src/data/tuning.json` (`planet.axial_tilt_deg`, `year_sols`, `season_start`), `src/planet/planet_view.gd` (keys)
- Not changed: `src/player/needs.gd` (reads the clock's night blend), `src/planet/sky_env_planet.gdshader` (lit by the
  light it is given); the sol stays `day.day_seconds` (no `planet.sol_seconds`)
- `tests/unit/planet/planet_sun_test.gd` + `.uid` (new), `tests/integration/planet/planet_sun_home_test.gd` + `.uid`
  (new)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/unit/planet/planet_sun_test.gd` (7) and
  `tests/integration/planet/planet_sun_home_test.gd` (5), passing. Seen failing first: two unit expectations left out
  the half-sol of declination drift (0.118°); the light-direction test had the wrong sign (a directional light shines
  along its −Z); from orbit the evening side was all black (the light faded with the camera's own sun height).
- Run result: OBSERVED — `production/qa/evidence/story-058-planet-sun-local-time/`: home at noon, Olympus 3 h 24 min
  later at the same moment, the polar site lit at midsummer noon and midnight and dark at midwinter noon, and the
  planet from 9 km with a terminator morning and evening. Arguments in `captures.txt`.
- Own calls:
  - `planet.season_start` is 0: sol 1 is the northern spring equinox.
  - The stars stay fixed in the world; only the sun and moons move.
  - On the planet the sun light is always on (it lights the far side); night is where the ground faces away from it.
  - Ambient light fades toward `planet.space_ambient` (0.1) with height, so the terminator shows from orbit.
  - Solar output uses the sun over the centre of the grid's site, not each panel's own spot (panels are within a few
    hundred metres of it).
  - Dev arguments `--sol=<n>` (start sol) and `--hover=<m>[,pitch]` (lift the player after arriving at a site).
