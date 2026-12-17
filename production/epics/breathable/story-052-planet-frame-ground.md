# Story 052: Planet frame and ground data

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rules 1–4, 13; Formulas; acceptance criterion 2)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 — Mars is a 5,000 m sphere from the MOLA map; each site is wrapped onto the curve by
distance and bearing from its centre (`site_to_world` / `world_to_site`) and keeps its local (x, z) bookkeeping; up is
away from the centre everywhere. This story builds decisions 1–3 and 9 as pure functions behind `planet.enabled`.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: LOW (pure math and file reads; `FileAccess`, `PackedByteArray` core API)
**Engine Notes**: none beyond the parse check; no scene-tree work

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The math every later planet story stands on: where things are on the sphere, how high the ground is, and which biome
a place belongs to. Nothing in the game changes yet.

---

## Acceptance Criteria

- [ ] `PlanetFrame.dir(lat, lon)` and `lat_lon(dir)` round-trip within 5e-5° (about 4 mm; `Vector3` is single precision) over a 5° grid including both poles;
  0°N 0°E is +x, the north pole +y, 0°N 90°E is −z.
- [ ] `ground_distance` on a 5,000 m planet: home → polar cap 4,101 m, → Olympus 4,382 m, → Jezero 7,176 m,
  → Valles 9,719 m (each within 1 m), the same both ways.
- [ ] `site_to_world` / `world_to_site` round-trip within 1 mm for points up to 800 m from every site centre, the polar
  site included; a site's (0, 0) is its centre; (100, 0) lies 100 m along the ground due east of it, (0, −100) due
  north.
- [ ] `PlanetGround.height` reads `src/data/mola_4ppd.i16` (source and licence noted beside it) and gives MOLA ×
  radius / 3,389.5 km × `planet.relief`: Olympus Mons summit (18.65°N 226.2°E) 20,013 m → 147.6 m at relief 5, Hellas
  (42.4°S 70.5°E) −6,155 m → −45.4 m (within 0.5 m, detail noise off).
- [ ] `biome_at` from `src/data/biomes.json`: Olympus Mons volcanic highlands, Candor Chasma canyon systems, 86°N polar
  ice, Hellas impact crater fields, Arcadia dust plains.
- [ ] Every number is in a new `planet` block of `src/data/tuning.json`, with `planet.enabled` false: the game runs
  exactly as before and every existing test passes.

## Implementation Notes

- Copy nothing from `prototypes/walkable-planet-spike-2026-12-16/`; rewrite to production standards (doc comments,
  typed GDScript, injected config).
- The polar site (86°N) must use its own east and south vectors, never longitude arithmetic near the pole.
- `site_to_world` is an azimuthal equidistant map; `world_to_site` its inverse, returning (x, z, h).

## Out of Scope

- Tiles, the player, placing anything (stories 053–056).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Unit tests at `tests/unit/planet/planet_frame_test.gd` and `tests/unit/planet/planet_ground_test.gd`, passing
(BLOCKING at `qa.level: standard`). Run result: N/A — nothing on screen changes while `planet.enabled` is false.

## Dependencies
- `docs/architecture/adr-0002-spherical-world.md` (Accepted)

## Files

- `src/planet/planet_frame.gd`, `src/planet/planet_ground.gd` + `.uid` (new)
- `src/data/mola_4ppd.i16`, `src/data/mola_4ppd.md`, `src/data/biomes.json` (new)
- `src/data/tuning.json` (`planet` block)
- `tests/unit/planet/planet_frame_test.gd`, `tests/unit/planet/planet_ground_test.gd` + `.uid` (new)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/unit/planet/planet_frame_test.gd` (13),
  `tests/unit/planet/planet_ground_test.gd` (6), all passing; full suite 184 passing; parse check clean. Each new test
  was seen failing first (classes missing; then the 1e-6° tolerance, which single-precision `Vector3` cannot meet).
- Run result: N/A — nothing on screen changes while `planet.enabled` is false.
- Own calls:
  - Biomes are latitude/longitude boxes, not free polygons (`src/data/biomes.json`); the southern highlands and
    Isidis/Jezero count as impact crater fields.
  - Detail noise 1.6 m + 0.5 m at 0.02 per metre, seed 11, taken from the spike (`planet.detail_*`).
  - The elevation file is raw `.i16` read with `FileAccess`; an exported build will need `*.i16` in the export
    filter (not set yet).
  - The round-trip tolerance became 5e-5° (about 4 mm); the story text was corrected to match.
