# Dust storms

> **Status**: Designed (pending review)
> **Creative Director Review (CD-GDD-ALIGN)**: NOT ASSESSED 2026-12-08 — skipped in Solo mode
> **Author**: user + Claude
> **Last Updated**: 2026-12-08
> **Last Verified**: 2026-12-08
> **Implements Pillar**: none on file (brief hook: the world changes around you)

## Summary

Dust storms are periodic, seeded weather fronts on the crater. A 45 s forecast comes first; then a light, normal or heavy storm hides the far crater in dust, drains Warmth faster and halves machines' terraform rate until it clears. They put pressure on the survival clock and make the habitat and heaters worth building around. This builds out story 012's simple storm; story 013 implements it.

> **Quick reference** — Layer: `Feature` (inferred from the brief — no systems index at this tier) · Priority: `Post-MVP` (inferred from the brief) · Key deps: `Needs (Warmth), Terraform meter, World look, HUD and toasts, Pause and title, Ending`; soft: `Day/night, Machines`

## Overview

Dust storms are periodic weather on the crater. A front builds on the horizon and a forecast warns the player; then the storm arrives, thickens the air until far objects vanish, drains Warmth faster and dusts over placed machines so they work at a reduced rate. After a while it clears and everything returns to normal. Storms come in three sizes (light, normal, heavy) with different length and strength. When they come and how big they are is decided by seeded random numbers and a data block, so the same seed always gives the same weather. The player doesn't control storms; they respond to them by planning trips around the forecast and sheltering in the habitat or beside a heater. Without them, the climb to 100% is a calm chore; storms add pressure on the cold-and-oxygen clock and make heaters and the habitat worth building around.

## Detailed Design

### Core Rules

1. **Schedule.** The first storm arrives 240–360 s after play starts. Each later storm arrives 240–420 s after the previous storm's Clearing ends. Arrival times and sizes come from the storm's own random source, seeded once from the gameplay seed, so the same seed gives the same weather.
2. **Size.** Picked when a storm is scheduled. Durations include the 4 s ramps in and out:

   | Size | Odds | Length | Warmth drain | Fog thickness |
   |---|---|---|---|---|
   | Light | 30% | 20 s | ×1.5 | ×8 |
   | Normal | 50% | 30 s | ×2.5 | ×14 |
   | Heavy | 20% | 45 s | ×3.5 | ×20 |

   Fog thickness for light and heavy is provisional, to be tuned by eye.
3. **Forecast.** It starts 45 s before arrival:
   - A "STORM FRONT" toast names the size, for example "Heavy storm coming".
   - A HUD line reads "STORM IN 0:45" and counts down.
   - A dust wall rises on the horizon in the wind's direction.
   - Fog creeps up to 25% of the storm's strength.
   - Warmth and machines are not affected yet.
4. **Active.** Strength ramps 0→1 over 4 s, holds, then ramps back to 0 over the last 4 s. The Warmth drain multiplier, fog and blowing dust all scale with strength.
5. **Machines.** From the first moment of the storm until 15 s after it ends, every placed machine adds only half its terraform rate. A dusty tint follows the storm's strength, then fades over those 15 s. The +0.5% boost for placing a machine is not affected. The oxygen generator and heater fields keep working at full strength.
6. **Shelter.** No new rule. The habitat and heater fields refill Warmth at 15/s, which beats even a heavy storm at night (1.5 × 3.5 = 5.25/s before the stage cut). Being sheltered stops the storm from hurting you.
7. **What the player can't do:** stop, delay or skip a storm, or see one before its forecast starts. Storms have no actions of their own.

### States and Transitions

| State | Enters when | Leaves when | → Next |
|---|---|---|---|
| Calm | game start, or Clearing ends | 45 s before the next arrival | Forecast |
| Forecast | arrival − 45 s | arrival time reached | Active |
| Active | arrival | length elapsed (ramps included) | Clearing |
| Clearing | Active ends | 15 s elapsed (machines back to full) | Calm (next storm scheduled) |
| Halted | pause, title screen | resume, play starts | the state it left, with time frozen |
| Over | the ending starts | never | — (any storm clears at once) |

### Interactions with Other Systems

| System | Direction | What flows | Owner |
|---|---|---|---|
| Needs (Warmth) | storm → needs | Warmth drain multiplier (1 when calm, up to the size's value), applied after the day/night and stage cut | needs reads, storm writes |
| Terraform | storm → terraform | Machine rate multiplier: 0.5 while Active and Clearing, else 1 | terraform reads |
| World look (fog/sky) | storm → look | Storm strength, size fog factor, forecast build-up; blended on top of terraform and daylight; the night fog colour stays night | look owns the blend |
| Day/night | none | The storm doesn't change time; its Warmth multiplier scales whatever the day/night drain is | — |
| HUD and toasts | storm → HUD | Forecast toast, "STORM IN m:ss" line | HUD draws |
| Machines | storm → machines | Dust tint amount | machines draw |
| Ending | ending → storm | Stop for good; clear at once | storm |
| Respawn | none | Storms keep running while the unit is dead | — |

## Edge Cases

- **If the unit dies during a forecast or storm**: the storm keeps going on its own clock. The new unit wakes in the habitat, where the 15/s refill protects it. The dropped cache's HUD marker still shows through the fog: HUD markers aren't hidden by weather.
- **If the storm and night overlap**: the multipliers stack. Warmth drain = night drain × storm multiplier × (1 − 0.15 × stage). Heavy storm at night at stage 0: 1.5 × 3.5 = 5.25/s, so a full 100 lasts about 19 s outside shelter; at stage 3 that becomes about 2.9/s, roughly 35 s.
- **If a machine is placed during a storm or Clearing**: it starts at half rate with the current dust tint, the same as machines already there. The +0.5% placing boost still applies in full.
- **If the meter reaches 100% during a storm**: the ending starts as usual about 2 s later and clears the storm at once. Machine rates no longer matter.
- **If the meter is already at 100% when a forecast is due**: no forecast starts. The storm enters Over when the ending begins, and storms can't start after that.
- **If the game is paused, or the title is showing**: storm time freezes, including the forecast countdown and the Clearing timer. They resume from the same point.
- **If the player presses R to restart, or returns to the title from the results screen**: the weather schedule starts again from the seed, the same as a fresh game.
- **If the forecast would be due before 45 s of play have passed**: impossible, because the earliest arrival is 240 s.
- **If the next storm would come before Clearing ends**: impossible, because the next one is scheduled only when Clearing ends and arrives 240 s or more later.
- **If the terraform meter rises**: storms keep the same odds and strength all game. Late storms are gentler only through the 15%-per-stage Warmth cut.
- **If the player stays inside for every storm**: allowed. Waiting out a heavy storm costs up to 45 s plus the forecast, and machines still run at half rate meanwhile, so sheltering costs time but never fails the run.
- **If a size's odds in the data file don't add up to 100%**: they are used as relative weights (light 3, normal 5, heavy 2 means 30/50/20). All zero is a data error the game reports at load.

## Dependencies

**Upstream** (dust storms rely on these):

| System | Built in | Interface | Hard / soft |
|---|---|---|---|
| Needs (Warmth) | story 002, 008 | Takes a Warmth drain multiplier from the storm | Hard: rule 4 |
| Terraform meter | story 005 | Takes a machine rate multiplier (0.5 / 1) | Hard: rule 5 |
| World look (fog, sky) | story 005, 008, 012 | Takes storm strength, size fog factor and forecast build-up | Hard: the storm is seen through it |
| HUD and toasts | story 002, 005 | Shows the forecast toast and the "STORM IN" line | Hard: rule 3 |
| Gameplay seed | story 006 | One draw seeds the storm's random source | Hard: rule 1 |
| Pause and title | story 011 | Freeze storm time | Hard: Halted state |
| Ending | story 011 | Stops storms for good | Hard: Over state |
| Day/night | story 008 | Provides the base Warmth drain the storm multiplies | Soft: storms work by day or night |
| Machines | story 004 | Draw the dust tint | Soft: the visual only |
| Heaters and habitat | story 004, 002 | Refill Warmth at 15/s, which is the shelter | Soft: no new rule, existing refill |

**Downstream** (rely on dust storms): none.

**Back-links:** those systems are recorded in `design/game-brief.md` and their stories, not GDDs (workflow `minimal`). If the project moves to `standard`, each system's GDD should list "depended on by: Dust storms".

## Visual/Audio Requirements

- **Forecast:** a dust wall on the horizon in the wind's direction. It's a few strips of boiling ochre dust, one behind the other and torn along the top, that rise over the 45 s, not a plain gradient. The rest of the sky stays as it is.
- **Active:** fog goes ochre (`b07a48`) and blowing dust streaks across the view.
  - Density follows size: a light storm still shows the crater rim faintly; a heavy one hides anything beyond about 15 m.
  - At night the fog keeps the night colour, and the headlamp cone lights up the dust streaks.
- **Machines:** an ochre dust layer over their colours, up to about 40% at full strength, fading over the 15 s Clearing.
- **Visor:** faint grit specks gather on the visor's inner edge during a storm and wipe away when it clears.
- **Audio:** a wind loop whose loudness and pitch follow storm strength, with a low rumble plus hiss and occasional gusts. A faint distant wind plays during the forecast. Sounds are generated in code, as the machine hiss and mining crunch already are.

## Game Feel

- **Pressure, not punishment:** no storm without the full 45 s warning, and the countdown is always readable.
- **Onset:** the 4 s ramp makes the drop in visibility obvious but not instant.
- **Relief:** when it clears, the sky and rim come back within 4 s, and a short "STORM PASSED" toast marks the end.
- **Sheltering:** standing in a heater field during a heavy night storm should feel safe, because Warmth visibly holds.

## UI Requirements

- **Forecast toast:** "STORM FRONT", with a body naming the size, for example "Heavy storm coming. Get to shelter."
- **HUD line under the SOL clock** (right side, same panel style):
  - "STORM IN 0:45 · HEAVY" counting down during the forecast;
  - "STORM · HEAVY" while it's active;
  - hidden when calm.
- **End toast:** "STORM PASSED" when Active ends.
- All storm texts live in a data file, not code.

## Cross-References

None. This system references no other GDD. Its dependencies are recorded in `design/game-brief.md` and stories 002, 004, 005, 006, 008, 011 and 012.

## Acceptance Criteria

No Formulas section at this tier (workflow `minimal`); the numbers verified here are the ones stated in Core Rules.

1. **GIVEN** a new game with seed 1, **WHEN** it is played twice without dying, **THEN** the first forecast starts at the same moment both times, the size is the same, and the first storm arrives 240–360 s after play starts.
2. **GIVEN** a storm is scheduled, **WHEN** it arrives, **THEN** it lasts 20 s (light), 30 s (normal) or 45 s (heavy), ramps included. Across 20 storms from different seeds, all three sizes appear.
3. **GIVEN** the next storm is 45 s away, **WHEN** the forecast starts, **THEN** a toast names the size; the HUD shows "STORM IN 0:45" and counts down to 0:00 at arrival; a dust wall shows on the horizon; fog thickens slightly; Warmth drain and machine rates are unchanged.
4. **GIVEN** the player stands outside at noon with no heater nearby, **WHEN** a normal storm reaches full strength, **THEN** far objects (the crater rim, the basin) are hidden by dust; Warmth drains about 2.5× faster than just before the forecast; the drain returns to normal within 4 s of the storm ending.
5. **GIVEN** machines are placed and the meter is rising, **WHEN** a storm is active and for 15 s after it ends, **THEN** the meter climbs at about half its calm rate; the machines look dusty; the oxygen generator still refills O₂; a heater still warms within 8 m; 15 s after the storm, the rate and the look are back to normal.
6. **GIVEN** a heavy storm at night, **WHEN** the player stands inside the habitat or in a heater field, **THEN** Warmth does not fall. **WHEN** the player steps outside shelter, **THEN** Warmth falls, from 100 to 0 in roughly 19–35 s depending on the terraform stage.
7. **GIVEN** a forecast or storm is underway, **WHEN** the player presses P, **THEN** the countdown and the storm hold still until play resumes.
8. **GIVEN** a storm is active, **WHEN** the terraform meter reaches 100%, **THEN** the ending clears the dust at once, and no forecast or storm appears during the ending or results.
9. **GIVEN** a storm is active, **WHEN** the unit dies and wakes in the habitat, **THEN** the storm continues on its schedule and the cache marker still shows on the HUD.
10. **GIVEN** a heavy storm at full strength, **WHEN** it is observed on the target PC, **THEN** the frame rate stays at or above 60 fps (the project's default budget of 16.6 ms).

## Open Questions

| Question | Owner | Resolve by |
|---|---|---|
| Add a "soak" (wetness) effect from the brief's "soaks, chills and spoils gear"? Left out for now. | user | 2026-12-15, after playing story 013 |
| ~~Fog thickness for light (×8) and heavy (×20) storms, tuned by eye~~ Settled at story 013's close: light ×3.5, normal ×14, heavy ×70 (`src/data/tuning.json`) | user | done 2026-12-09 |
| Storm odds and lengths after real play (30/50/20; 20/30/45 s) | user | first playtest after story 013 |
| Wind audio generated in code, or a recorded sound later | user | 2026-12-15 |
