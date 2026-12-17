<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: can a 5 km spherical Mars built from the real MOLA map be walked all the way round at 60 fps? -->
<!-- Date: 2026-12-16 -->

# Spike note: walkable planet

## Question tested

Can we walk all the way round a 5 km-radius Mars built from the real MOLA map (heights × 5), with one site's ground
wrapped onto the curve and the whole planet visible from height, at 60 fps (16.7 ms), using a cube-sphere quadtree of
ground tiles and a player whose up is away from the centre?

## Result: YES, with four changes for production

Measured on the dev machine (AMD Radeon Pro 555, Vulkan, Forward+, 1280 × 720, vsync off), `shots/results.txt`:

| What | Result |
|---|---|
| Frame time on the ground, any station | 6.3–8.0 ms average, p99 12–17 ms |
| Frame time from 150 m, 1.5 km and 9 km up | 5.1–7.5 ms average |
| Fast hop, home → Olympus (4.4 km in 12 s, 300 m up) | 15.4 ms average, p99 22 ms, max 29 ms |
| Walking: home over the crater rim, far side of the planet, across both poles, Olympus | full speed every time (8 m/s sprint), no falls through the ground (0 rescues) |
| 2-minute walk out of home onto the real Mars ground | 964 m in 120 s, 0 rescues |
| Start-up | 61 ms to read the map, 363 ms for the 30 coarsest tiles |
| Tile build (GDScript, worker thread) | 24 ms each, 4,495 built in the tour |
| Too steep to walk (over 42.5°) at 22 m sampling | 0.22% of the planet at relief 5, 0.02% at relief 3 (Olympus Mons's base scarp, Valles walls, polar scarps) |

Seen in the shots (`shots/tour-sheet.png`): the planet is round from every height, Tharsis and Olympus Mons stand where
they are on Mars, the home crater sits in the plains with the horizon curving away from 1.5 km up, the sun lights one
side of the globe, and the sky turns black above about 6 km.

### What production must do differently

1. **Player ground handling.** Godot's `CharacterBody3D` in `MOTION_MODE_GROUNDED` with `up_direction` pointing away
   from the centre stopped dead on a plain 16° slope (zero travel on every slide, Jolt). Floating mode with the
   game's own ray-cast ground check, keeping the capsule 6 cm clear of the ground, walks everywhere. The production
   player controller has to be rewritten this way, not just given a new up.
2. **Site cores must sit on the real shape, not flatten it.** Replacing a 768 m square with a site's own ground shows
   from orbit as a square cut into Mars (Valles, `shots/11_whole_planet.png`). Each site's detail should be added to
   the real ground's broad shape, with a round blend.
3. **Main-thread work in fast flight.** The quadtree bookkeeping in GDScript took up to 24–28 ms in a frame while
   flying the hop, and turning tiles into meshes and collision shapes happens on the main thread. Spread tile uploads
   over frames (3 per frame here), skip collision while flying, and write the bookkeeping more efficiently (or as a
   native extension).
4. **The sun needs Mars's 25° axial tilt and seasons.** Without them the poles sit in permanent twilight (stations 05
   and 06).

Also learned:
- Godot's fog paints the whole sky in the fog colour by default (`fog_sky_affect` 1.0) however low the density is;
  set it to 0 and let the sky shader do the haze.
- A sky shader that takes the local up as a uniform gives a correct horizon anywhere on the sphere; making the sky
  redraw every frame (`PROCESS_MODE_REALTIME`) cost about 3 ms a frame and was not needed.
- Standing on flat ground the horizon is about 130 m away. Tall landforms and the beacons show past it, low ground does
  not. Whether that feels cramped is a playtest question; `planet.radius` is the lever.

## Not tested

- The game's real site terrains (`src/travel/site_terrain.gd`, `src/world/terrain.gd`) wrapped onto the curve: the
  spike used a stand-in crater, because prototype code may not import production code.
- Base building, machines, deposits, the map screen, storms, saving: none exist in the spike.
- Memory over a long session, and any machine other than the dev one.

## What to do next

Investigate further, then add it to production: write ADR-0002 (spherical world) from these findings, propose its
stories, and decide on the four changes above. The user decides; this note informs, it does not decide.
