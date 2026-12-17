# ADR-0001: Site architecture: one world subtree per landing site, detached while away

## Status

Accepted (2026-12-14, by the user). Superseded in part by ADR-0002 (2026-12-16): sites are no longer detached while
away but all stay in the tree on a spherical Mars, far ones paused; `SiteWorld`, `SiteManager`, game-wide systems on the
root, `site_changed` and the away simulation stand.

## Date

2026-12-14

## Last Verified

2026-12-14

## Decision Makers

User (approves), Claude (drafted)

## Summary

Each landing site's world (terrain, deposits, the pod or wrecks, base pieces, machines, storage and the per-site systems that run them) lives under one `SiteWorld` node. Only the current site's `SiteWorld` is in the scene tree. Travelling detaches it with `remove_child` and keeps the node in memory, then attaches the target's (building it from its preset on the first visit). Game-wide systems (player, HUD, screens, clock, planet terraform %, clues) stay on the crater root and are told about the switch by a `site_changed` signal. Nothing is serialised; the away simulation reads the detached nodes directly.

## Engine Compatibility

| Field | Value |
|---|---|
| Engine | Godot 4.7.2 |
| Domain | Scene tree, node lifetime |
| Knowledge risk | LOW for the APIs used: `Node.add_child`, `Node.remove_child`, `Node.queue_free`, `Node.free` and `RandomNumberGenerator` are core 4.x API. NOT SOURCEABLE — `docs/engine-reference/godot/` has no entry for them, so this rests on model knowledge and must be confirmed by the parse check and a headless run in story 044 |
| References consulted | `docs/engine-reference/godot/VERSION.md` (no breaking change listed for these APIs) |
| Post-cutoff APIs used | none |
| Verification required | a detached site does not process (`_process`, `_physics_process`, timers) and is freed at quit without "leaked instance" warnings |

## ADR Dependencies

None. First ADR in the project.

## Context

### Problem Statement

Travel (design `design/gdd/mars-travel.md`) needs five play areas of the home crater's size. The player must find every site exactly as left, the home crater must keep its seed-7 layout, and sites the player is not at must keep adding to the planet terraform % and filling producer stores (rules 14–15).

### Current State

`src/world/crater.gd` (about 2200 lines) builds everything as direct children of the crater root in `_ready`: terrain, rocks, water, deposits and their respawners, the drop pod, sky and sun, player, day/night, dust storm, placement, base pieces, power grid, producers, bioreactors, terraform, growables, screens, map. Systems hold references to each other and to the world content. There is no save system.

### Constraints

- Home's deposits and nodes come from seed 7 in a fixed call order; nothing may shift that order (story 044 criterion, seed-7 node positions).
- No save system yet: state only needs to live for the session.
- One developer, `standard` rigor: the smallest change that works is preferred over a general framework.

### Requirements

- Return to a site with every placed piece, machine, store and deposit as left.
- Sites away from the player keep counting for terraform and production, cheaply.
- Each site has its own sky, light, storm settings, Warmth and solar factors.

## Decision

Split the crater root's children into two kinds:

- **Per site, under `SiteWorld`** (one per site): terrain, rocks, water, deposits and their respawners, mountains, the pod (home) or wreck (other sites), the sky environment and sun, dust storm, base pieces, placement-owned machines, storage units, power grid, producers, bioreactors, growables and ground paint, the hopper and pad when present.
- **Game-wide, on the crater root**: player, HUD, screens, map screen, day/night clock, terraform (the planet %), clues, ending, unit respawn, `SiteManager`.

`SiteManager` (new, `src/travel/site_manager.gd`) owns a dictionary `site_id → SiteWorld`. To travel it: (1) detaches the current `SiteWorld` with `remove_child`, (2) gets or builds the target's, (3) attaches it, (4) emits `site_changed(site_world)`, and every game-wide system re-points its references (player's base and power grid, map, HUD markers) in that handler.

Each `SiteWorld` builds from a site preset and owns a `RandomNumberGenerator` seeded from the preset. Home's preset reproduces today's generation exactly, in today's order, as the first thing built. Other sites are built lazily on the first visit and never use the global random functions.

### Architecture Diagram

```
Crater (root)
├── Player, HUD, Screens, Map            game-wide
├── DayNight, Terraform (planet %), Clues, Ending, UnitRespawn
├── SiteManager ── {home: SiteWorld, olympus: SiteWorld (detached), ...}
└── SiteWorld [current only]
    ├── Terrain, Rocks, Water, Deposits, Mountains, Sky + Sun, DustStorm
    ├── Pod or Wreck, Hopper + Pad
    └── Placement machines, BasePieces, Storage, PowerGrid, Producers, Bioreactors, Growables
```

### Key Interfaces

- `SiteManager.travel(site_id: String) -> void` and `signal site_changed(site: SiteWorld)`.
- `SiteManager.current() -> SiteWorld`, `SiteManager.away() -> Array[SiteWorld]` (for the away simulation).
- `SiteWorld.build(preset: Dictionary) -> void`; `SiteWorld.site_id`; per-site systems as typed properties.

### Implementation Guidelines

1. Story 044 first moves home's content under a `SiteWorld` with no behaviour change, and proves it: seed-7 node positions printed and unchanged, headless run clean, all tests pass. Only then add a second site.
2. A system that is per site never holds a reference to another site's nodes; a game-wide system holds only references it re-points on `site_changed`.
3. Free every detached `SiteWorld` in `SiteManager._exit_tree` so quitting leaks nothing.
4. Tuning stays in `src/data/tuning.json`; site presets add a `sites` block there.

## Alternatives Considered

### Alternative 1: Serialise each site and rebuild it (`change_scene_to_file` or rebuild in place)

- **Description**: save each site's state to dictionaries on leaving and rebuild from them on arrival.
- **Pros**: low memory; the same code later becomes a save system.
- **Cons**: every system (machines, pieces, stores, producers, deposits, growables, paint) needs a serialiser before travel works; any field missed is a bug where something resets; the away simulation needs a data model of every producer.
- **Rejection reason**: far more code and risk now, for a save system nobody has asked for yet.

### Alternative 2: All sites in the tree at once, placed far apart

- **Description**: build every site at a large offset (e.g. 20 km apart) and teleport the player.
- **Pros**: no attach or detach; everything simulates for real.
- **Cons**: five sites process every frame (physics, particles, producers); one sky and sun would have to change per site anyway; float precision drops at large offsets; storms and lights from other sites leak.
- **Rejection reason**: frame-time cost and precision problems for no gameplay gain.

## Consequences

### Positive

- Sites return exactly as left with no serialisation code.
- Detached sites cost memory but no frame time.
- Home's generation is untouched.

### Negative

- A large one-time refactor of `crater.gd` (moving children under `SiteWorld`, re-pointing references).
- Memory grows with each visited site (roughly one terrain and its props each).
- A future save system still has to serialise; this ADR does not help it.

### Neutral

- One clock for the whole planet: sites do not have their own local time.

## Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| A system keeps a stale reference to a detached site | Medium | Medium | `site_changed` handler in every game-wide system; integration test round-trips home and checks state |
| The refactor shifts home's random call order | Medium | High | step 1 of the guidelines: refactor with no behaviour change, compare seed-7 positions before adding sites |
| Detached nodes leak at quit | Low | Low | free them in `_exit_tree`; check the quit log |

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| mars-travel.md | Rule 2: home unchanged, each site its own seed and generator | home built first from today's code; per-site `RandomNumberGenerator` |
| mars-travel.md | Rules 12–13: only player, backpack, hold and fuel travel | the player and HUD are game-wide; everything else stays in its `SiteWorld` |
| mars-travel.md | Rules 14–15: sites keep counting while away | `SiteManager.away()` exposes detached sites to the away simulation |
| mars-travel.md | Rule 17: respawn at the site of death | unit respawn asks `SiteManager` for the site and its shelters |

## Performance Implications

- **CPU**: none while away (detached nodes do not process); a first visit builds one site (one terrain bake, deposits), about the cost of today's start-up.
- **Memory**: one site's terrain mesh, props and machines per visited site, kept for the session.
- **Load time**: first arrival at a site pays its build; later arrivals only attach.

## Migration Plan

1. Story 044: move home's content under `SiteWorld` with no behaviour change; verify.
2. Story 044: `SiteManager` with a flat test site; round-trip test.
3. Stories 045–048 build on it.

**Rollback plan**: the step-1 refactor is a single commit; revert it and travel falls back to a design with no other sites.

## Validation Criteria

- Seed-7 node positions identical before and after the refactor.
- Integration test: travel home → test site → home leaves home's pieces, machines and stores unchanged.
- A detached site's producers do not advance by frames (only by the away simulation).
- Quitting after visiting two sites prints no leaked-instance warnings.

## Related

- `design/gdd/mars-travel.md`
- Stories 044, 046, 047, 048
