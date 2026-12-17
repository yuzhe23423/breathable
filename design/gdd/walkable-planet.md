# Walkable Planet: a Small Spherical Mars

> **Status**: Draft (2026-12-16); spike concluded (`prototypes/walkable-planet-spike-2026-12-16/`) · **ADR**:
> `docs/architecture/adr-0002-spherical-world.md` (Accepted 2026-12-16) · **Stories**: 052–061
> **From the user's choices** (2026-12-16): the five sites are places on one walkable world; Mars is a sphere you can
> walk all the way round, about 5 km in radius; its ground is NASA's real Mars elevation map; one real sun gives each
> place its own local time; the hopper stays as fast travel and will later fly the player across the planet in view
> of it whole; a throwaway prototype proves the sphere before the game changes.

## Overview

Mars becomes a small sphere, about 5 km in radius, that the player can walk all the way round in under two hours.
Home and the four far sites sit at their true latitude and longitude, so the polar cap is a 14-minute walk north,
Olympus 15 minutes east and Valles half an hour beyond it. The ground between them is real Mars, shaped from NASA's
global elevation map with its heights exaggerated so the Tharsis volcanoes, Valles Marineris, Hellas and the polar
caps read at this size. Gravity pulls toward the centre, so walking far enough brings the player back to where they
started. One sun lights the turning planet: each place has its own time of day. Each site keeps the ground, deposits,
wreck and clue it has now, wrapped onto the curve. The hopper (`design/gdd/mars-travel.md`) stays as fast travel.

## Detailed Design

### Core Rules

1. **The planet.** A sphere of `planet.radius` (5000 m) round the world origin. "Up" everywhere is away from the centre;
   gravity pulls toward it at the game's present strength. Latitude and longitude follow Mars: the north pole is +y,
   0°N 0°E is +x, and east longitude turns counter-clockwise seen from above the north pole.
2. **Real ground.** The planet's height at any point is the MOLA elevation there (NASA Mars Global Surveyor, public
   domain) scaled to the planet (`elevation × planet.radius / 3389.5 km`) and multiplied by `planet.relief` (5): Olympus
   Mons stands about 160 m, Hellas sinks about 50 m, Valles Marineris cuts about 50 m deep. Polar caps are white.
3. **Sites at their true places.** Each site's centre is at its latitude and longitude (`travel.sites`):

   | Site | Lat, lon | From home (along the ground) | Walk |
   |---|---|---|---|
   | Polar cap | 86°N, 0° | 4.1 km | 14 min |
   | Olympus | 18.4°N, 226.8°E | 4.4 km | 15 min |
   | Jezero | 18.4°N, 77.5°E | 7.2 km | 24 min |
   | Valles | 7°S, 290°E | 9.7 km (5.9 km from Olympus) | 32 min |

4. **Sites wrapped on the curve.** A site's ground stays the height function it is today in its own local map (metres
   east and south of its landing zone). On the planet, a local point (x, z) maps to the point at that distance and
   bearing along the ground from the site's centre, and its height is added along "up" there. Over a site's core (its
   `half`, 384 m; home 396 m) the curve drops about 15 m at the edge, and lengths stretch under 1%. Past the core the
   site fades into the real ground over `planet.blend` m.
5. **No edges.** The sites lose their play-area edges, edge rises, play clamps and far backdrops; the planet itself is
   the only limit.
6. **Real sun.** One sun lights the planet, which turns once per game sol. A place's local time is the planet time plus
   its longitude ÷ 15° hours, so Olympus (51° east of home) is 3.4 h ahead of home and the polar cap has a low sun. Night
   cold, solar output and the sky follow the local sun, not one shared clock.
7. **Current site and which sites run.** The current site is the one whose centre is nearest along the ground. A site
   within `planet.active_radius` m runs every frame; farther sites stay visible where in view but stop processing, and
   count through the away simulation (`mars-travel.md` rules 14–15).
8. **Sky and climate.** One sky and one storm system; temperature offset, Warmth drain, solar factor and storm settings
   blend between sites by distance and follow the local sun.
9. **Seeing the planet.** The ground near the player is built finely and coarser with distance, so the whole planet can
   be drawn: close to the ground the horizon is near, from a height (the hopper, a mesa top, Olympus) the curve and the
   far side of the world show.
10. **Hopper.** Unchanged in fuel and choice (`mars-travel.md` rules 9–13). A later story replaces the flight sequence
    with a real flight: the hopper climbs, the whole planet comes into view, it flies the arc across and lands at the
    target.
11. **Map.** The map screen shows the whole planet (globe and flat projection), each site, paths walked and fog.
12. **Respawn.** A new unit wakes at the nearest pod, cradle room or outpost to where the last unit died, at any site.
13. **Home stays home.** Home's seed-7 generation, node positions (in its local map) and look are unchanged.

### Interactions with Other Systems

- `mars-travel.md`: rule 1 (separate play areas) is replaced; the hopper's fuel and globe stay; the flight is
  upgraded later.
- Player movement: walking, jumping and the jetpack align to the local up.
- Terrain, placement, machines, deposits, base pieces, map, day/night, storms and `WorldLook` move from a flat x/z
  world with a height to positions on the sphere: each site keeps its local (x, z) bookkeeping and every object is
  placed on the curve through the site's wrapping (ADR-0002 decision 5).

## Formulas

- **Ground distance**: `d = planet.radius × central_angle(a, b)`, central angle by the haversine formula. Home → polar
  cap: 0.820 rad × 5000 m = 4,101 m.
- **Height**: `h = mola(lat, lon) × planet.radius / 3,389,500 × planet.relief`. Olympus Mons 21,900 m → 32 m true
  scale → 160 m at relief 5.
- **Curvature drop** at ground distance s: `s² / (2 × planet.radius)`: 15 m at a site core's edge (384 m).
- **Horizon** from eye height e: `sqrt(2 × planet.radius × e)`: 130 m standing (1.7 m), 1 km from 100 m up, the whole
  hemisphere from about 5 km up.
- **Local time**: `planet_time + longitude / 15°` hours (east positive).
- **Walk time**: `d / walk_speed` (5 m/s): a lap of 31.4 km takes 1 h 45 min.

## Edge Cases

- **Short horizon**: standing on flat ground the horizon is 130 m off; low landforms past it are hidden. Tall ones
  (site walls, Olympus) still show. If the prototype finds this cramped, `planet.radius` is the lever (10 km doubles
  every walk and makes it 180 m).
- **Sites' own big landforms** (polar trough wall, Olympus pit arc, Valles far wall, Jezero fan) fade into the real
  ground past each core; the real map supplies the large shapes around them.
- **A site's local ground against the real map**: each site sits at the real height there and its own heights are
  added on top, faded at the core edge.
- **Poles**: latitude and longitude break down at the poles; the polar site (86°N) is placed and wrapped by its own
  local frame, never by longitude arithmetic.
- **Walking upside down**: on the far side of the planet the player is upside down relative to home; the camera and
  controls always use the local up, so it never feels so.
- **Precision**: everything stays within 5.2 km of the origin, well inside single-precision accuracy.
- **Seed 7**: home's generation runs first and unchanged, in its local map.

## Dependencies

- `design/gdd/mars-travel.md` (sites, hopper, away simulation); this doc replaces its rule 1.
- MOLA global elevation data (NASA, public domain), downsampled into the project with its source and licence noted.
- Player controller, terrain (`Terrain`, `SiteTerrain`), `SiteWorld`, `SiteManager`, placement, base pieces,
  machines, deposits, map, day/night, storms, needs, `WorldLook`.
- The prototype `prototypes/walkable-planet-spike-2026-12-16/` and the ADR written from it.

## Tuning Knobs

| Knob | Value | Range | Affects |
|---|---|---|---|
| `planet.radius` | 5000 m | 2400–10000 | walk times, curvature, horizon |
| `planet.relief` | 5 | 1–10 | how tall the real Mars features stand |
| `planet.blend` | 400 m | 200–600 | how gently a site fades into the real ground |
| `planet.active_radius` | 1500 m | 800–3000 | how many sites run at once |
| `planet.sol_seconds` | the present day length | — | how fast the sun goes round |

## Acceptance Criteria

1. GIVEN a new game, WHEN the player walks north from the home pod, THEN after about 4.1 km they reach the polar cap's
   landing zone over climbable ground, and walking on round the planet brings them back to home.
2. GIVEN each site, THEN its landing zone is at its latitude and longitude within 1 m along the ground, and a seed-7
   run's home node positions (in home's local map) are unchanged.
3. GIVEN the hopper at 100 m up over Tharsis, THEN Olympus Mons and the Tharsis volcanoes stand where they are on Mars.
4. GIVEN noon at home, THEN Olympus's local time is 3.4 h later and Jezero's 6.6 h earlier, and night falls on them in
   turn as the planet turns.
5. GIVEN an O₂ generator at Olympus and the player at Jezero, THEN Olympus is not processing frames and the planet
   terraform % still rises by its rate.
6. GIVEN the player walking anywhere on the planet on the dev machine, THEN the average frame time stays at or under
   16.7 ms and no ground pops in nearer than 300 m.
7. Every number above is in `src/data/tuning.json`.
