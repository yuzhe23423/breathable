# Story 057: The four far sites on the sphere

> **Epic**: Breathable
> **Status**: Ready
> **Layer**: Feature
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-16

## Context

**GDD**: `design/gdd/walkable-planet.md` (rules 3–5; acceptance criteria 1–2)
**Requirement**: `TR-walkable-planet-???` (the TR registry has no walkable-planet entries yet)

**ADR Governing Implementation**: `docs/architecture/adr-0002-spherical-world.md` (Accepted)
**ADR Decision Summary**: ADR-0002 decisions 2, 3 and 5 applied to the polar cap, Olympus, Valles and Jezero: their
`SiteTerrain` height and colour at wrapped points, drawn by tiles; edge rise, play clamp and far backdrop not built;
wrecks, deposits, boulders and landing zones placed through `site_to_world`.
**ADR Version**: 2026-12-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none new beyond story 053

**Control Manifest Rules (this layer)**: N/A (no control manifest)

The four sites from stories 047–048, at their real places on the planet, walkable to and from home.

---

## Acceptance Criteria

- [ ] Each site's landing zone is at its latitude and longitude within 1 m along the ground.
- [ ] Each site's ground is drawn by planet tiles from `SiteTerrain` at wrapped points; no site mesh, edge rise, play
  clamp or backdrop is built.
- [ ] Wrecks, deposits, boulders and the unique materials are placed upright through `site_to_world`, within 5 cm of
  the ground.
- [ ] A scripted walk from home to the polar cap (about 4.1 km) and from Olympus to Valles reaches each landing zone with
  no step steeper than 0.917.
- [ ] Before/after screenshots of each site by day and night, and from above, show the same landforms; every
  `site_terrain_test` and preset test passes in local coordinates.
- [ ] Each site's look on the sphere is signed off.

## Out of Scope

- The sun's tilt (058), pausing far sites (059).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Screenshots in `production/qa/evidence/story-057-far-sites-on-sphere/` and sign-off in
`production/qa/evidence/story-057-far-sites-on-sphere-evidence.md`; integration test at
`tests/integration/planet/far_sites_on_sphere_test.gd` (landing zones, objects on the ground, the two walks).

## Dependencies
- `production/epics/breathable/story-056-machines-effects-on-curve.md`
- `production/epics/breathable/story-047-polar-olympus-sites.md`, `story-048-valles-jezero-sites.md`

## Files

- `src/travel/site_terrain.gd` (`play_radius`), `src/travel/site_world.gd` (`build` from a preset's `planet` entry:
  no ground mesh or backdrop, deposits, boulders, water and machines placed through the frame; the planet sky kept),
  `src/travel/site_rocks.gd` (`local_transforms`, placed through a frame), `src/world/wreck.gd` (`ground_point` local)
- `src/planet/site_frame.gd` (`place_multimesh`; `local_position` out of the tree), `src/planet/planet_view.gd`
  (`use_env`: the current site's sky and fog)
- `src/world/crater.gd` (`_prepare_far_sites`: each far site's ground on the planet; frames handed to a far site's
  systems; the wreck wrapped)
- `src/travel/site_backdrop.gd` not changed (not built when the planet is on)
- `tests/integration/planet/far_sites_on_sphere_test.gd` + `.uid` (new)

## Dev Record

- Built 2026-12-16 (not closed; `/story-done` is the user's). Tests: `tests/integration/planet/far_sites_on_sphere_test.gd`
  (4) and `tests/unit/planet/site_frame_test.gd` (2), passing. Seen failing first: a far site's copied sky was the
  planet's sky shader (typed as procedural); Jezero's boulders read zero transforms headless (now kept as local
  transforms); the straight walks met site walls (polar 0.973, Valles 3.12); every far-site deposit stood at its landing
  zone, because nodes placed before the site entered the tree read a zero world transform. The spread check and the
  unit test were watched failing against the old placement.
- Run result: OBSERVED — `production/qa/evidence/story-057-far-sites-on-sphere/` with
  `story-057-far-sites-on-sphere-evidence.md`: each site flat and on the planet by day and night, and from 700 m. The
  look sign-off rows are left for you.
- Own calls:
  - The scripted walks go round the site walls: into the polar site from the east-south-east, into Valles from the
    south, and from home to Olympus by way of 15°S 250°E (the real ground next to Tharsis is steeper than 0.917).
  - On the planet every site uses the planet's sky and sun; each site keeps its own fog and ambient light
    (`PlanetView.use_env`).
  - The far backdrops are not built on the planet; the real ground round each site replaces them.
  - Each far site's ground reaches its play radius plus `planet.site_margin` (25 m) and blends over `planet.blend`
    (400 m), as at home.
  - A far site makes the same random draw it made for its flat ground mesh, so its deposits scatter as on the flat site.
