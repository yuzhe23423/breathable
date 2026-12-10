# Inventory, Storage and Crafting

> **Status**: Designed (pending review)
> **Author**: user + Claude
> **Last Updated**: 2026-12-10
> **Creative Director Review (CD-GDD-ALIGN)**: NOT ASSESSED 2026-12-10 — skipped in Solo mode
> **Written**: in one pass from the person's choices (slots with stack limits, pull from nearby storage, category tabs, a few refined parts)

## Summary

The player carries materials in a backpack of slots, keeps surplus in storage crates and a habitat locker, turns raw materials into three refined parts at a fabricator in the habitat, and builds from a construction menu of category tabs. Near storage, building and crafting draw from backpack and storage together, so the work stays in the field, not in hauling.

## Overview

Until now the player carried unlimited counts of each material and picked machines with number keys. With a larger map, outposts and late machines, that has run out of room: the build menu is full, and nothing limits a single trip. A slot backpack makes each trip a choice of what to bring back; storage lets the player stock a base; refined parts give the late machines a crafting step drawn from real Mars construction ideas (regolith glass, sulfur concrete, iron plate). The brief's Out of scope rules out a grid puzzle, so slots hold one material each and never need arranging.

## Detailed Design

### Core Rules

1. **Backpack.** 8 slots. A slot holds one material up to its stack limit: 20 for raw materials (ice, iron, rock, sulfur), 10 for glacier ice, methalox and parts. New pickups stack onto an existing slot of that material before taking a free slot. When nothing fits, mining stops and the visor shows "BACKPACK FULL".
2. **Cargo rack.** A new Equipment piece, unlocked at 25%: iron 8, rock 4. +4 backpack slots. Kept on death like other equipment.
3. **Inventory panel.** Tab opens a full panel showing every slot with its material and count; the visor keeps its compact list. Q drops one stack where the player stands as a small cache.
4. **Storage crate.** A new buildable, unlocked at 5%: iron 4, rock 4. 16 slots, stack limit 50. Placed anywhere, inside or outside the crater.
5. **Habitat locker.** Built into the habitat: 24 slots, stack limit 50.
6. **Transfer.** Pressing E at a crate or the locker opens a two-column screen (backpack | storage). Clicking a slot moves that whole stack; Shift-click moves every stack of that material; one key moves everything that fits.
7. **Nearby pull.** When the player is within 20 m of any storage (crate or habitat locker), building and crafting take from the backpack first, then from that storage, nearest first. The recipe list counts both and says where each missing material is found, as now.
8. **Fabricator.** Built into the habitat (no placement). It turns raw materials into parts, one at a time from a small queue (up to 5):
   - Iron plate: 2 iron, 3 s.
   - Glass panel (regolith glass): 2 rock + 1 ice, 4 s.
   - Sulfur concrete: 1 sulfur + 2 rock, 4 s.
   Finished parts go to the backpack, or the locker when the backpack is full.
9. **Parts in recipes.** The later machines take parts in place of some raw costs, at about the same total raw material, so the 20–30 minute climb is unchanged:
   - Greenhouse: glass panels.
   - Atmosphere processor, power unit, Sabatier plant: iron plates.
   - Outpost shelter: sulfur concrete.
   Exact costs live in the data file.
10. **Construction menu.** Opened with the build key outside the habitat. Tabs: Life support (O₂ generator, heater, outpost shelter), Terraform (ice melter, solar mirror, greenhouse, atmosphere processor, microbe seeder, tree nursery), Industry (power unit, Sabatier plant), Storage (storage crate). Mouse or arrow keys pick a tab and a row; Enter or click selects. R rotates the ghost in 90° steps. Holding X on a built machine for 1 s deconstructs it with a full refund (to the backpack, then nearby storage, then a cache on the ground). Locked rows stay greyed with their unlock percent. The 1–0 and − recipe keys are retired.
11. **Death.** The backpack drops as one cache as now; storage is untouched.
12. **Data.** Every number above lives in the data file.

### Interactions with Other Systems

| System | What flows |
|---|---|
| Mining | Pickups go through the backpack's stacking rule; full backpack stops mining |
| Equipment | Cargo rack adds slots; equipment list stays habitat-only |
| Placement | Rotation, deconstruct, refund; nearby pull for costs |
| Death and caches | Backpack drops as one cache; Q drops a stack as a cache |
| Sabatier plant | Collected methalox goes through the backpack's stacking rule |
| HUD | Compact visor list; BACKPACK FULL; transfer and inventory panels |

## Edge Cases

- **Collecting methalox with a full backpack**: only what fits is taken; the rest stays in the plant.
- **Deconstructing with nowhere to put the refund**: the refund drops as a cache at the machine.
- **Two crates in range**: the nearest is drawn from first.
- **A fabricator job finishes while the backpack and locker are full**: the job waits until space opens.
- **Dying with an open transfer screen**: the screen closes; the backpack drops as usual.
- **Picking up a cache bigger than the free space**: only what fits is taken; the rest stays in the cache.

## Dependencies

Mining and deposits (stories 001, 006), recipes and placement (003, 004, 018), death and caches (009), equipment (019), shelter (023), HUD (028).

## Acceptance Criteria

1. GIVEN an empty 8-slot backpack, WHEN the player mines 25 iron, THEN two slots hold 20 and 5.
2. GIVEN a full backpack, WHEN the player mines, THEN mining stops and "BACKPACK FULL" shows.
3. GIVEN a crate within 20 m holding the missing iron, WHEN the player places a machine, THEN the cost is taken from backpack then crate.
4. GIVEN 4 iron, WHEN the player queues two iron plates at the fabricator, THEN after 6 s the backpack holds 2 iron plates.
5. GIVEN a built machine, WHEN the player holds X on it for 1 s, THEN it is removed and its full cost returns.
6. GIVEN the construction menu, THEN every recipe is reachable by tab and row without number keys.
