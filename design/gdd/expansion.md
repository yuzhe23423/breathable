# Expansion: Erebus Montes

> **Status**: Designed (pending review)
> **Author**: user + Claude
> **Last Updated**: 2026-12-09
> **Implements Pillar**: none on file (brief hook: head out farther for rarer materials)
> **Creative Director Review (CD-GDD-ALIGN)**: NOT ASSESSED 2026-12-09 — skipped in Solo mode
> **Revised**: 2026-12-09, open map and outpost shelter added; Phlegra Montes and Amazonis Planitia added; the region made real (Arcadia Planitia home, Erebus Montes north) at the person's choice
> **Written**: in one pass from the person's picks ("you run all for me"), not section by section

## Summary

The map grows past the crater rim to a mountain region in the north, Erebus Montes, whose debris aprons hide glacier ice. The region holds glacier ice, a rare material found nowhere else, in small deposits and in large nodes that never run out. Late in the climb the player builds a power unit and a Sabatier plant on a node, which turns glacier ice and the air's CO₂ into methalox fuel, the same propellant the SpaceX Mars plan would make. Fuel and glacier ice pay for the late recipes and for suit equipment: servo boots, a bigger O₂ tank and a jetpack.

> **Quick reference** — Layer: `Core` (inferred from the brief; no systems index at this tier) · Priority: `Post-MVP` (expansion) · Key deps: `Terrain and map, Deposits and respawn, Needs, Recipes and placement, Terraform meter, Dust storms, Death and respawn`

## Overview

The current SpaceX plan for Mars rests on three things: mining water ice, pulling CO₂ from the thin air, and running a Sabatier reactor to make methane and oxygen for the return trip. That needs a lot of surface power, likely a small fission reactor, which nobody is building yet (Nature, 2024). By 2026 SpaceX has also put Mars behind a Moon base. The expansion borrows that chain as gameplay: the aprons are where the ice is, the Sabatier plant is the late machine, and the power unit is its cost. The player, alone and secretly a robot, is the one quietly doing the work the plan left unbuilt.

## Detailed Design

### Core Rules

1. **Map.** The world extends north past the crater rim through one pass (a gap in the rim). The region's centre is about 230 m from the habitat. Walking there takes about 46 s and costs about 83 O₂ from a 100 tank, so a round trip on one starting tank is not possible: the player must place an O₂ generator near the pass, use the bigger tank, or both. Everything else (day/night, fog, storms, terraform look, compass and markers) covers the whole map. The player stays inside the new play bounds.
2. **Erebus Montes.** The home crater sits in Arcadia Planitia, at one of SpaceX's candidate Starship landing sites, where shallow ice lies under the ground. North of it is a real neighbouring region, "Erebus Montes" (distance compressed for play): knobbly grey-brown massifs ringed by lobate debris aprons, the flow-lined, dust-covered aprons that hide glacier ice. Where an apron's edge breaks into a scarp, the ice shows as a clean white-blue band. A few tall massifs are the landmarks. Warmth drains ×1.5 there (high, wind-swept ground: a game choice, not a latitude fact), stacking with night and storms. Entering it shows a toast with its name. It changes with the terraform meter: the exposed ice thins and meltwater channels appear at higher stages.
3. **Glacier ice.** A new material, "Glacier ice" (internal id `deep_ice`), dug from the apron scarps and found only in Erebus Montes. Normal deposits: 6 in Erebus Montes, 3 units each, mined by hand like ice, respawning in the region after 120 s with the seeded placement rule. It shows in the inventory with its own icon and drops into a death cache like any load.
4. **Nodes.** 3 large glacier-ice nodes in Erebus Montes, never running out. Hand mining a node gives 1 unit every 6 s of holding the mine button (far slower than a normal deposit). Node positions come from the seeded gameplay generator. Nodes look like large glowing blue ice exposures breaking out of an apron and show a HUD marker.
5. **Power unit.** A new machine (a small fission reactor), unlocked at 55%: iron 10, glacier ice 4, sulfur 3. It powers machines within 25 m, up to 2 Sabatier plants. It adds no terraform rate.
6. **Sabatier plant.** A new machine, unlocked at 60%: iron 8, glacier ice 6, sulfur 2. It can only be placed on a node (ghost red elsewhere). With power it makes 1 Methalox every 20 s into its own store of up to 10; walking up and pressing E collects the store. Without power it stops and its label reads "NO POWER". It also adds 0.03%/s to the terraform meter (methane warms the planet). Dust storms halve both its fuel rate and its terraform rate, like other machines.
7. **Methalox.** A new item made only by the Sabatier plant. It is the jetpack's fuel and a cost in the jetpack recipe.
8. **Equipment.** Crafted at the habitat from an "Equipment" list (open with the build key while inside the dome), each piece once:
   - Servo boots, unlocked at 15%: iron 6, rock 4. Walk speed 5 → 6.5 m/s (sprint scales with it).
   - Bigger O₂ tank, unlocked at 30%: ice 4, iron 6, sulfur 2. O₂ capacity 100 → 175; the HUD bar shows the larger tank.
   - Jetpack, unlocked at 65%: iron 8, glacier ice 4, methalox 3. Hold jump in the air to thrust up at 9 m/s² for up to 2.5 s before landing again; burns 1 methalox per 2 s of thrust and cannot fire with none.
   Equipment survives death: a new unit wakes with it. Crafting shows a short line in the HUD's code style, for example "ACTUATOR PACKAGE INSTALLED", a hint that this is a body, not a suit.
9. **Phlegra Montes (west).** A second real neighbouring region, west of the crater through a west pass, about 230 m out (distance compressed). Like Erebus Montes it is knobbly massifs ringed by debris aprons hiding glacier ice, with exposed-ice scarp bands, but its rock is darker and rustier so it reads as a different place. It holds 4 glacier-ice deposits and 2 more glacier-ice nodes (same rules as Rules 3 and 4). Warmth drains ×1.5 there. Entering it shows a toast with its name. It changes with the terraform meter like Erebus Montes.
10. **Amazonis Planitia (south).** A real neighbouring plain, south of the crater through a south pass, about 230 m out (distance compressed). Among the smoothest ground on Mars: flat dark basalt lava sheets with low flow-front edges and a thin dust cover. Olympus Mons stands on the far horizon as a huge, low, broad silhouette (scenery only, never reachable). It holds a rich iron field: 10 iron deposits (iron-rich basalt). No extra cold. Entering it shows a toast with its name. It changes with the terraform meter: moss and puddles in the flow hollows.
11. **Open map.** One connected landscape with no hidden walls. The crater rim is low and broken into gentle slopes with several gaps, so the player leaves the crater in most directions. Erebus Montes, Phlegra Montes and Amazonis Planitia connect to each other directly across rolling highlands, and the east is plain highlands. The only limit is one soft boundary around the whole map (rising ground, with the dust wall beyond). Rule 1's passes become the easiest routes, not the only ones.
12. **Outpost shelter.** A new buildable, unlocked at 30%: iron 12, rock 8, sulfur 2. A small pressurised dome placed anywhere outside the crater rim. Standing inside refills O₂ and Warmth like the habitat. When a unit dies, the next one wakes at the nearest built shelter to where it died (the habitat counts as a shelter); the death cache stays where the unit fell. Equipment is still crafted only at the main habitat.
13. **Data.** Every number above lives in the data file.

### States and Transitions

| Thing | States |
|---|---|
| Sabatier plant | Unpowered → Running (power in range) → Full (store at 10) → Running (collected) |
| Equipment piece | Locked (below unlock %) → Available (affordable or not) → Owned |
| Jetpack | Idle (grounded) → Thrusting (jump held in air, fuel left, under 2.5 s) → Spent (time or fuel out, until landing) |

### Interactions with Other Systems

| System | What flows |
|---|---|
| Needs | O₂ capacity from the tank; Warmth ×1.5 in Erebus Montes |
| Movement | Walk speed from the boots; vertical thrust from the jetpack |
| Deposits and respawn | Glacier-ice deposits and their area in Erebus Montes |
| Recipes and placement | Power unit and Sabatier plant recipes; node-only placement |
| Terraform | Sabatier plant rate |
| Dust storms | Halve the plant like other machines |
| Death | Glacier ice and methalox drop in the cache; equipment stays |

## Edge Cases

- **If the player dies in Erebus Montes**: the load drops there; the new unit wakes at the nearest shelter (the habitat if none is built) with its equipment.
- **If a power unit is removed or a plant is out of range**: the plant stops at its current store and resumes when powered.
- **If two power units cover one plant**: it runs once, no faster.
- **If a third plant is in range of one power unit**: only the first two placed run; the third reads "NO POWER".
- **If the jetpack runs out of fuel mid-thrust**: thrust stops and the player falls under normal gravity (falls never hurt; the fall clue still counts).
- **If the player reaches 100% while in Erebus Montes**: the ending plays as usual, from the habitat.
- **If the player never goes north**: the climb to 100% stays 20–30 minutes from crater machines alone; the expansion speeds the late game, it never gates the ending.
- **If the tank upgrade is bought while O₂ is low**: capacity rises, the current amount stays.

## Dependencies

| System | Built in | Interface |
|---|---|---|
| Terrain and map | story 001 | Bigger extent, a rim pass, the Erebus Montes terrain |
| Deposits and respawn | stories 001, 006 | New area and material |
| Needs | stories 002, 008 | Tank capacity, mountain cold |
| Recipes and placement | stories 003, 004 | New recipes, node-only placement, equipment list |
| Terraform meter | story 005 | Sabatier plant rate |
| Death and respawn | story 009 | Equipment kept |
| Dust storms | stories 012, 013 | Machine rate multiplier |

## Acceptance Criteria

1. **GIVEN** a new game, **WHEN** the player walks from the habitat to Erebus Montes with no machines and no upgrades, **THEN** O₂ falls below half before arriving, and a return without a refill runs out.
2. **GIVEN** the player is in Erebus Montes, **THEN** the Erebus Montes toast has shown, the ground reads as dusty debris aprons with exposed ice scarps, and Warmth drains faster than in the crater at the same time of day.
3. **GIVEN** a node, **WHEN** mined by hand for 30 s, **THEN** about 5 glacier ice are gained and the node remains.
4. **GIVEN** a Sabatier plant on a node within 25 m of a power unit, **WHEN** 200 s pass in calm weather, **THEN** its store holds 10 methalox and the meter has risen by its rate.
5. **GIVEN** the jetpack and 3 methalox, **WHEN** the player holds jump in the air, **THEN** they rise for up to 2.5 s and spend fuel; with 0 methalox nothing happens.
6. **GIVEN** owned equipment, **WHEN** the unit dies, **THEN** the next unit still has it.
7. **GIVEN** the same seed, **THEN** node positions and the region deposits are the same.

## Open Questions

| Question | Owner | Resolve by |
|---|---|---|
| Is 230 m the right distance once the boots and tank exist? | user | first playtest after story 019 |
| Should methalox also refill O₂ (Sabatier makes oxygen too)? | user | first playtest after story 018 |

## Sources

- [HiRISE: Candidate Landing Site for SpaceX Starship Near Arcadia Planitia](https://hirise.lpl.arizona.edu/ESP_060706_2195)
- [ADS: SpaceX Starship Landing Sites on Mars (2021)](https://ui.adsabs.harvard.edu/abs/2021LPI....52.2420G/abstract)

- [SpaceX Mars colonization program](https://en.wikipedia.org/wiki/SpaceX_Mars_colonization_program)
- [Nature: feasibility of SpaceX's Mars mission scenario](https://www.nature.com/articles/s41598-024-54012-0)
