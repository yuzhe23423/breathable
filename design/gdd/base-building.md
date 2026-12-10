# Base Building, Stations, Food and Tiers

> **Status**: Draft for review
> **Author**: user + Claude
> **Last Updated**: 2026-12-10
> **Creative Director Review (CD-GDD-ALIGN)**: NOT ASSESSED 2026-12-10 — skipped in Solo mode
> **From the user's choices** (power added 2026-12-10: pod cell, solar with night and storm drop, batteries, a Kilopower-style reactor, 15 m grid range with poles, life support first; polymer from biomass + CO₂): snap-grid floor/wall/roof with an airlock; robot clues in the pod only; the terminal is craftable; the full tier list; stations crafted and indoor-only; hunger machine crafted; a small drop pod with starter items

## Overview

The prefab habitat is removed. Each unit lands in a small drop pod with a starter kit and builds its own base from floors, walls, roofs and an airlock. Every working station (fabricator, locker, terminal, nutrient printer, smelter, assembler, bioreactor) is crafted and only works inside a sealed room. Food becomes a chain: CO₂ and ice grow algae into biomass, which a printer turns into nutrient paste. Materials gain tiers, from raw (T0) through refined (T1) and components (T2) to advanced (T3), using resources Mars really has.

## Player Fantasy

You arrive with a crate of parts and a pod barely big enough to lie down in. The first hour is turning that into a home: a floor on the regolith, walls of sulfur concrete, a glass window toward the mesa, an airlock that hisses. Each new room makes the next machine possible.

## Detailed Design

### Core Rules

**Drop pod (story 038)**

1. The unit wakes in a drop pod at the crater floor where the habitat stood: a 2.5 m capsule with a cradle, a hatch and an 8-slot supply locker. Inside, O₂ refills at 30/s and Warmth at 15/s (the habitat's old rates). It never needs power.
2. Starter kit, in the pod's locker on the first unit only: fabricator kit ×1, iron plate ×6, glass panel ×4, nutrient pack ×4, O₂ canister ×1.
3. Robot clues move into the pod: the unit number stencilled on the cradle (it goes up at the hatch on each new unit), a fuel port labelled REFUEL where a food tray would be, and a manifest plate listing "UNITS 01–12". Empty bunks and name tags are removed.
4. The next unit wakes at the nearest of: the pod, a sealed room with a cradle, or an outpost shelter.

**Base pieces and sealed rooms (story 035)**

5. Base pieces snap to a 3 m grid in a new **Base** tab of the build menu, on fairly flat ground inside or outside the crater, and R rotates walls:

   | Piece | Cost | Notes |
   |---|---|---|
   | Foundation | 2 regolith brick | one grid cell; everything else stands on foundations |
   | Wall | 2 sulfur concrete | on a cell edge |
   | Window wall | 1 glass panel + 1 aluminium sheet | on a cell edge; counts as wall |
   | Roof | 1 aluminium sheet + 1 regolith brick | one cell |
   | Airlock door | 3 iron plate + 1 glass panel | on a cell edge; the way in and out |
   | Cradle | 2 iron plate + 1 polymer | indoor; makes the room a wake-up point |

6. A **room** is a connected set of foundation cells. It is **sealed** when every outer edge has a wall, window wall or airlock door, every cell has a roof, and at least one edge is an airlock door. The check runs when a piece is placed or removed.
7. Inside a sealed room O₂ refills at 20/s and Warmth at 10/s (a little slower than the pod), and the HUD shows SEALED. An unsealed room shows which edge or roof is missing.
8. Pieces deconstruct with a full refund like machines. Removing a piece unseals the room at once.

**Crafted stations (stories 034, 036, 037)**

9. Stations are placed only on a sealed room's floor (the pod counts for the fabricator kit only). They are listed in a **Stations** tab:

   | Station | Cost | Does |
   |---|---|---|
   | Fabricator | the kit, or 4 iron plate + 2 glass panel | T1 parts (as now) |
   | Storage locker | 2 iron plate + 2 regolith brick | 24 slots, stacks to 50 |
   | Terminal | 2 iron plate + 1 circuit board + 1 glass panel | terraform notes and logs |
   | Nutrient printer | 3 iron plate + 1 glass panel | 1 biomass → 1 nutrient paste, 5 s |
   | Smelter | 4 regolith brick + 2 iron plate | T1 metals and bricks |
   | Assembler | 4 iron plate + 4 wire + 2 glass panel | T2 and T3 items |
   | Algae bioreactor | 2 glass panel + 2 iron plate + 1 seal | 1 ice + 1 CO₂ → 2 biomass every 30 s, holds 10 |

10. **Equipment** (changed 2026-12-10): boots, O₂ tank, jetpack and cargo rack are fabricator recipes at their equipment costs. A finished piece is a backpack item that takes one slot until it is equipped; equipping happens anywhere from the inventory (with the install time) and frees the slot; unequipping puts it back in the backpack if a slot is free. The cargo rack cannot be unequipped while its extra slots hold items. Equipped pieces survive death; unequipped ones drop with the backpack.
11. The smelter's first brick needs no brick: 2 rock → 1 regolith brick works at the fabricator too (slower, 6 s), so the first foundation is possible.

**Food (story 037)**

11. A nutrient pack or nutrient paste restores 40 Hunger when eaten (E with one in the backpack, or automatically below 20 Hunger). Hunger drains at 0.17/s as now, so the starter's 4 packs last about 16 minutes.
12. The **CO₂ extractor** is an outdoor machine (Industry tab, 10%): 3 iron plate + 1 glass panel; it makes 1 CO₂ every 15 s and holds 10, collected with E.
13. A greenhouse also yields 1 biomass every 60 s, held up to 5.

**Materials and tiers (story 034)**

14. New raw materials as deposits:
    - **Silica sand**: pale dune fields in Amazonis Planitia.
    - **Aluminium ore**: pale anorthosite boulders in the Phlegra Montes highlands.
    - **Perchlorate salts**: white-pink crusts at the edges of the crater ice basin.
    - **CO₂**: not mined; made by the CO₂ extractor.
15. Tiers, shown as a T0–T3 badge on every tile:

    | Tier | Item | Made from | Where |
    |---|---|---|---|
    | T0 | ice, iron, rock, sulfur, glacier ice, silica sand, aluminium ore, perchlorate, CO₂ | — | mined or extracted |
    | T1 | iron plate | 2 iron | fabricator, 3 s |
    | T1 | glass panel | 2 rock + 1 ice (or 1 silica sand, 3 s) | fabricator, 4 s |
    | T1 | sulfur concrete | 1 sulfur + 2 rock | fabricator, 4 s |
    | T1 | regolith brick | 2 rock | smelter 3 s, or fabricator 6 s |
    | T1 | aluminium sheet | 2 aluminium ore | smelter, 5 s |
    | T1 | wire | 1 aluminium sheet → 2 wire | fabricator, 3 s |
    | T1 | polymer | 1 biomass + 1 CO₂ | assembler, 6 s |
    | T1 | biomass | — | bioreactor, greenhouse |
    | T1 | nutrient paste | 1 biomass | nutrient printer, 5 s |
    | T2 | circuit board | 1 silica sand + 2 wire | assembler, 6 s |
    | T2 | seal | 2 polymer | assembler, 4 s |
    | T2 | motor | 1 iron plate + 2 wire | assembler, 6 s |
    | T2 | solar cell | 1 silica sand + 1 glass panel | assembler, 5 s |
    | T2 | pressure tank | 2 iron plate + 1 seal | assembler, 6 s |
    | T3 | reactor core | 2 circuit board + 1 pressure tank + 4 glacier ice + 2 perchlorate | assembler, 12 s |
    | T3 | rocket nozzle | 2 aluminium sheet + 1 pressure tank + 2 perchlorate | assembler, 10 s |

16. Machines re-costed (raw totals may rise; the climb is retuned in play):
    - Solar mirror: + 1 solar cell. Atmosphere processor: + 1 motor. Microbe seeder: + 1 circuit board.
    - The power unit is replaced by the fission reactor (rule 22). Sabatier plant: 2 pressure tank + 1 motor + 2 glacier ice; it runs on grid power instead of needing a power unit within 25 m.
    - Jetpack: 1 rocket nozzle + 2 iron plate + 3 methalox. Bigger O₂ tank: 1 pressure tank + 2 iron plate.
    - Polymer needs biomass, so seals, pressure tanks and the bioreactor come after the first greenhouse (20%). Until then, food is the starter packs plus greenhouses. Methalox is fuel only.

**Power (story 039)**

17. Power is measured in kW. Sources:

    | Source | Output | Cost | Notes |
    |---|---|---|---|
    | Pod power cell | 5 kW steady | part of the pod | the starting supply |
    | Solar panel | 4 kW in full sun | 2 solar cell + 1 aluminium sheet | outdoor, 10%; follows the day curve, 0 at night; ×0.5 in a light storm, ×0.25 in a heavy one |
    | Battery bank | stores 40 kWh, charges and discharges at up to 10 kW | 1 pressure tank + 2 wire + 1 sulfur | outdoor or indoor |
    | Fission reactor | 30 kW steady | 1 reactor core + 4 iron plate + 2 sulfur concrete | outdoor, 55%; ignores night and storms |

18. Loads (kW, while working): fabricator, nutrient printer and terminal 1; assembler and bioreactor 2; smelter 4; each sealed room's life support 1; O₂ generator and CO₂ extractor 2; atmosphere processor and Sabatier plant 5. Heater, mirror, greenhouse, seeder, nursery, crate and base pieces need none.
19. **Grid**: every source, battery and power pole links everything within 15 m of it; linked parts form one grid. A power pole costs 1 iron plate + 1 wire (Industry tab, 0%).
20. **Shortage**: when demand exceeds supply plus battery output, life support is served first; every other load runs at the share left (supply ÷ demand), so stations and machines slow in proportion. Batteries charge from any surplus.
21. **HUD**: near a grid the visor shows supply / demand in kW and the battery charge; it shows POWER LOW when life support itself is short.
22. The old power unit becomes the fission reactor; existing saves are not a concern.

23. Every number above lives in the data file.

### Interactions with Other Systems

| System | What flows |
|---|---|
| Inventory and storage (029–030) | New items stack like others; stations draw from backpack, then storage in range |
| Fabricator (031) | Becomes a placed station; gains brick, wire and silica glass recipes |
| Construction menu (032) | New Base and Stations tabs; rotate and deconstruct apply to pieces |
| Picture grids (033) | Every new item and piece gets a render and a tier badge |
| Respawn and death (009, 023) | Wake at the nearest pod, cradle room or shelter |
| Needs (002) | Refill in sealed rooms; Hunger from packs and paste instead of the dispenser |
| Robot clues (010) and ending (011) | Clues move to the pod; the ending starts from the pod's hatch |

## Edge Cases

- **Building a wall that would trap the player outside a sealed room's only airlock**: allowed; the airlock still opens from outside.
- **Deconstructing a foundation under a station**: refused, with "remove the station first".
- **Two rooms sharing a wall**: they are one room if any edge between them is open; one sealed room if all outer edges are closed.
- **Starving with paste in storage but none in the backpack**: nothing happens automatically; only the backpack is checked.
- **The pod's locker after the first unit**: it keeps whatever the player left there; the starter kit is not refilled.
- **A bioreactor with no ice or CO₂ nearby**: it waits; it draws from storage in range like other stations.
- **Night with no battery**: solar gives 0; the pod cell or a reactor carries life support; other loads slow or stop.
- **Two grids**: a pole placed within 15 m of both joins them into one.
- **Grid supply below life support alone**: every sealed room on it refills at the share available and POWER LOW shows; the pod's own refill never needs power.

## Dependencies

Stories 002, 009, 010, 011, 023, 029–033; `design/gdd/inventory-crafting.md`.

## Tuning Knobs

| Knob | Value | Safe range | Affects |
|---|---|---|---|
| Grid cell | 3 m | 2.5–4 | room size, piece count |
| Sealed refill O₂ / Warmth | 20 / 10 per s | 10–30 | how safe a base feels |
| Pack / paste Hunger | 40 | 25–60 | food pressure |
| Starter packs | 4 | 2–6 | time before the food chain is needed |
| Bioreactor rate | 2 biomass / 30 s | 1–4 | food abundance |
| CO₂ extractor rate | 1 / 15 s | 1 / 8–30 s | bioreactor and polymer pace |
| Solar panel output | 4 kW | 2–8 | how many panels a base needs |
| Storm solar factor | ×0.5 / ×0.25 | 0–1 | how much storms hurt |
| Battery capacity | 40 kWh | 10–100 | night coverage |
| Fission reactor | 30 kW | 15–60 | late-game freedom |
| Grid link range | 15 m | 8–25 | pole spacing |

## Acceptance Criteria

1. GIVEN a new game, THEN the unit wakes in the drop pod with the starter kit in its locker, and no habitat stands in the crater.
2. GIVEN 4 foundations in a 2×2, walls on all 8 outer edges with one airlock door, and 4 roofs, THEN the HUD shows SEALED and O₂ refills inside.
3. GIVEN a sealed room, WHEN one wall is deconstructed, THEN the room is unsealed at once and refills stop.
4. GIVEN a fabricator in the backpack as a kit, WHEN the player tries to place it outdoors, THEN it is refused with "only inside a sealed room".
5. GIVEN a bioreactor with ice and CO₂ in reach, WHEN 30 s pass, THEN it holds 2 biomass; the printer turns 1 biomass into 1 paste in 5 s; eating it restores 40 Hunger.
6. GIVEN the assembler with 2 circuit boards, 1 pressure tank, 4 glacier ice and 2 perchlorate, WHEN a reactor core is queued, THEN after 12 s one reactor core is delivered.
7. Every item tile shows its tier badge (T0–T3).
8. GIVEN a smelter (4 kW) and an assembler (2 kW) on a grid with one solar panel at noon (4 kW) and no battery, WHEN both work, THEN each runs at 4/6 speed and the HUD shows 4 / 6 kW.
9. GIVEN a sealed room and a smelter on a grid with 2 kW supply, THEN the room's life support (1 kW) is fully served and the smelter runs at 1/4 speed.
