<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: can a 5 km spherical Mars built from the real MOLA map be walked all the way round at 60 fps? -->
<!-- Date: 2026-12-16 -->

# Walkable planet spike

**Hypothesis**: Godot 4.7.2 can draw a 5 km-radius Mars shaped by NASA's MOLA elevation map (heights × 5), let a
player walk anywhere on it (gravity to the centre, over the poles and onto the far side), wrap one site's ground onto
the curve, light it with one real sun, and show the whole planet from height, at 60 fps on the dev machine.

**Status**: concluded (2026-12-16). Answer: **yes, with four things production must do differently**; see
`SPIKE-NOTE.md`.

## How to run

From the repo root:

```sh
godot --path . res://prototypes/walkable-planet-spike-2026-12-16/main.tscn
```

WASD to move, Shift to sprint, Space to jump (or rise when flying), C to sink, F to toggle flying, T to speed the sun,
click to look, Esc to release the mouse.

The scripted tour (13 stations, frame timings and a screenshot each, then quits):

```sh
godot --path . --windowed --resolution 1280x720 res://prototypes/walkable-planet-spike-2026-12-16/main.tscn -- --tour --out=<dir> [--only=<station prefix>]
```

## What is in it

- `planet.gd`: cube-sphere quadtree of 33 × 33-vertex ground tiles (7 levels, about 1.9 m cells at the finest), built
  on worker threads; collision on the finest tiles; heights from `data/mola_4ppd_le.i16` (see `data/SOURCE.md`) plus a
  little noise; five sites at their real latitude and longitude, each blended into the real ground over 400 m (home a
  stand-in crater, the others flat).
- `player.gd`: a capsule whose up is away from the centre, with its own ground check (see the findings).
- `main.gd`: one sun that goes round the planet, a sky shader that uses the local up, the HUD and the tour.

Nothing here imports from `src/`; nothing in `src/` may import from here.

## Findings

See `SPIKE-NOTE.md`, the tour table in `shots/results.txt` and the screenshots in `shots/`.
