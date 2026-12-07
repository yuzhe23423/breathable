# Story 001: Walk and mine on the crater

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-08

## Context

**GDD**: `design/game-brief.md`
**Requirement**: Brief MVP feature 1

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal); check `docs/engine-reference/godot/` before any engine API.

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 1 and First minute:*

- [ ] The player spawns in the habitat airlock cradle facing the door; WASD walks, mouse looks (pointer captured, Esc releases it), Shift sprints, Space jumps under Mars gravity (3.71 m/s²).
- [ ] A hand-made crater about 300 m across holds a habitat dome, an ice basin, and a mesa with a ramp; a step taller than about 0.55 m cannot be climbed.
- [ ] Four deposit types (ice, iron, rock, sulfur) sit in their own areas, with ice and iron near the habitat first.
- [ ] Holding left click (or F) on a deposit within 4.5 m chips it every 0.42 s with a crunch and a spray; pieces fly to the player and the carried counts rise.
- [ ] A mined-out deposit is removed (its return is story 006).
- [ ] A marker points to the first ice outcrop.
- [ ] Every tuning value (speeds, gravity, mining interval and range, units per deposit) is read from a data file, not hardcoded; start from `prototypes/breathable/config.js`.
- [ ] Runs at 60 fps on desktop; a first-person screenshot is retained.

---

## Implementation Notes

- Start values: walk 5 m/s, sprint x1.6, jump 3.4 m/s, mine interval 0.42 s, range 4.5 m, units ice 4 / iron 3 / rock 4 / sulfur 3.
- Gameplay randomness uses one seeded source; visual-only randomness never touches it.

---

## Out of Scope

- Story 002: needs and the HUD
- Story 004: placing machines
- Story 006: deposits coming back

---

## Files

- `project.godot` (run/main_scene, [input] actions)
- `src/data/tuning.json`
- `src/world/crater.tscn`, `src/world/crater.gd`
- `src/world/terrain.gd`
- `src/world/habitat.gd`
- `src/world/deposit.gd`
- `src/world/flat_mesh.gd`
- `src/player/player.tscn`, `src/player/player.gd`
- `src/player/player_hud.gd`
- `.gd.uid` files beside each script (Godot-generated)
- Tests: none (waived at `qa.level: minimal`)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: playtest note or test; at `qa.level: minimal` tests are waived (advisory).

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: `production/epics/breathable/story-002-needs-hud.md`, `story-003-recipe-list.md`, `story-004-machine-placement.md`

---

## Completion Notes
**Completed**: 2026-12-08
**Criteria**: 8/8 passing (controls, step limit, mining and 60 fps confirmed in play by the person; spawn, terrain, deposits and marker seen in retained shots)
**Deviations**: ADVISORY — `PLACE_TRIES` (deposit placement retry cap, 400) is a literal in `src/world/crater.gd`, not in `tuning.json`
**Test Evidence**: waived at qa.level minimal; screenshots in `production/qa/evidence/story-001-walk-and-mine/`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Custom kinematic movement, slopes over about 42° block, no jumping onto deposits (`src/player/player.gd`) · kept 2026-12-08
- Mesa ramp 34 m long (`src/data/tuning.json`) · kept 2026-12-08
- Deposit layout and seeds: fixed ice (2, 17), iron (-6.5, 22) and (9, 25); basin ice x7, east iron x6, north-west rock x10, mesa sulfur x5 (`src/data/tuning.json`) · kept 2026-12-08
- Aim at the deposit, range measured to a pick sphere, first chip on press (`src/player/player.gd`, `src/world/deposit.gd`) · kept 2026-12-08
- Crunch sound generated in code with random pitch per chip (`src/player/player.gd`) · kept 2026-12-08
- Mouse movement ignored for 10 frames after capture (`src/player/player.gd`) · kept 2026-12-08
- HUD wording and panel; marker hides once the first ice is mined (`src/player/player_hud.gd`, `src/world/crater.gd`) · kept 2026-12-08
- Look and mood: ground palette, blue-grey ambient, sun 1.3, light fog (`src/world/terrain.gd`, `src/data/tuning.json`) · kept 2026-12-08
- Habitat radius 7 m, door 3 m wide, cradle without collision (`src/data/tuning.json`, `src/world/habitat.gd`) · kept 2026-12-08
- `--start=x,z,yaw` debug launch option (`src/world/crater.gd`) · kept 2026-12-08
