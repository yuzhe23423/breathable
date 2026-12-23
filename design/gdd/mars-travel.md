# Landing Sites and Rocket Travel

> **Status**: Draft for review (2026-12-10)
> **Brief item**: Features 40, "Landing sites and rocket travel"
> **From the user's choices** (2026-12-10): sites at today's scale, not a 1:1 walkable Mars; a methalox hopper from a launch pad, picked on a Mars globe; each site has its own resources and a robot clue; fuel per hop grows with distance and is refuelled at a pad; one planet-wide terraform % that every site adds to; the hopper carries the backpack plus a cargo hold

## Overview

Home is the Arcadia crater the game starts in. Four more real places can be reached by rocket: the Olympus Mons caldera, Valles Marineris, the north polar cap and Jezero crater. Each is a play area the size of home (about 700 m across) with its own ground, weather and materials. The player builds a launch pad and a methalox hopper, fills its tanks from Sabatier plants, picks a site on a turning Mars globe and flies there. Fuel grows with distance, so a far hop needs a second fuel chain at the far end before the hopper can come home. Every site's machines add to one planet-wide terraform %, and the last tier of machines needs materials from several sites.

## Player Fantasy

The crater was the whole world; now it is one dot on a planet. Choosing a site on the globe and watching the fuel number say "you can get there but not back" is a real decision. Arriving somewhere new should feel like the first sol again: different light, different ground, a wreck of an earlier unit that knew something you don't.

## Detailed Design

### Core Rules

**Sites (story 042 builds the framework and home; 043 the polar cap and Olympus; 044 Valles and Jezero)**

1. Five sites, each a play area with the home crater's size (`world.boundary.radius` 345 m) and its own terrain preset, sky, temperature and deposit table. Once `design/gdd/walkable-planet.md` is built they are no longer separate: they sit at their true places on a small walkable spherical Mars (about 5 km in radius, 4–10 km apart along the ground), and the hopper becomes fast travel between them:

   | Site | Real place | Ground | Air and light | Unique material |
   |---|---|---|---|---|
   | Arcadia (home) | Erebus and Phlegra Montes, 47°N 176°E | an old degraded crater whose low, broken rim is an oval, its plains crowded with rounded scalloped pits (close to half the ground, merging where they touch, their floors shaded and knobbly with hummocks), each with one steeper, layered, pole-facing scarp and a gentle far side, none too steep to walk out of, across large raised polygon cells (about 55 m) parted by shallow dark troughs, with faint smaller polygon cracks from ground ice; the pod's building ground (40 m round it) carries none of these marks (HiRISE PSP_004097_2185, PSP_005719_2260; PIA13485); Erebus and Phlegra massifs and Amazonis lava plains beyond | today's values | none |
   | Olympus caldera | 18.4°N 226.8°E, 21 km up | the dark floor of one collapse pit near its scalloped wall of thin lava flows, one sharp scarp curving smoothly round the pit (its scallops long and shallow, its promontories rounded), cut by shallow gullies with pale debris chutes (a talus apron at its foot, a dyke cutting it), long troughs (graben) cut into the plateau above it; small craters, wrinkle ridges and a graben on the floor; an older, higher pit overlapping on the horizon | above the dust: solar ×1.6, storms never reach it, Warmth drain ×1.5 | **basalt** (dark columns) |
   | Valles Marineris | Candor Chasma, 7°S 290°E | the cratered chasma floor under one winding spur-and-gully wall of banded layers with debris cones at its gullies, its spurs leaning their own ways and branching upward, its benches wandering, a landslide fanning out from an alcove in it, hummocky at its head, patchily grooved down to a lobed toe, a light-toned layered mound weathered into uneven, broken steps; the far wall on the horizon | sheltered: Warmth drain ×0.8, solar ×0.7 (the walls shade it) | **hematite** (rich iron: 2 iron per hit) and **sulfate** (pale layered seams) |
   | North polar cap | 86°N | the upper ice plain, wind-streaked, at the lip of one spiral trough: its equator-facing wall winding, 220 m high and finely layered (dozens of thin layers over a dark basal unit) yet walkable, its pole-facing wall frosted, its foot bending and slumped blocks at its foot, its pole-facing wall gentle and bright; a buried crater's ragged mound on the trough floor | long cold: Warmth drain ×2.5, solar ×0.5, ice everywhere | **dry ice** (CO₂ ice: 3 CO₂ per hit) |
   | Jezero | 18.4°N 77.5°E | the crater floor, cracked into polygons and dotted with small craters, before the western delta's winding, lobed front (inclined beds under flat ones, a walkable ravine up it, a rough, eroded top carved by the wind into long ridges (yardangs) across its flat-lying beds, with inverted channels radiating from the fan's apex and branching; the delta a fan whose front bulges toward the landing and curves back west to north and south, its benches wandering), the flat-topped Kodiak butte to the south with a bare layered cliff toward the landing and a debris apron behind (the front's bends keep at least `front_min` m west of the landing within `front_min_span` m of it, so they never bury it), pale flat rock and dark boulders strewn on the floor; the rim and the Neretva Vallis gap on the horizon | mild: today's values | **clay** (the delta's smectite) |

2. The home crater stays exactly as it is: same seed, same node positions. Each other site has its own seed and its own random generator, so adding sites never moves anything at home.
3. Each site has a **landing zone**: a marked flat circle near its centre where a hopper lands on a first visit.
   **Site looks.** Every landform is far bigger than a play area, so the landing zone sits at one real spot inside it and the walkable ground is modelled on orbital imagery and maps of that spot (HiRISE, CTX, USGS). Features cross the ground and lie to one side; nothing rings the landing zone. The part too big to walk continues as a far backdrop out to about 1.8 km: scenery only, hazed by its own fog so it reads at distance and still fades in a storm. The play edge wavers with direction rather than being a circle. Seen from above, nothing is drawn with a ruler: long walls and fronts bend slowly and bulge in lobes, layers vary in thickness and pinch out, repeated features (spurs, gullies, channels) differ in size and spacing, and the floors of the cratered sites carry small impact craters. Sources: USGS SIM 3470 (Olympus caldera); HiRISE PSP_007959_1980 (caldera wall flows); THEMIS PIA04786 and PIA25230 (caldera scarp and rim graben); NASA PIA24814, HiRISE ESP_084883_1985, Perseverance PIA24485 and Mangold et al. 2024 (Jezero delta front, Kodiak, floor); HiRISE PSP_008244_2645, ESP_027503_2660, PIA09539, PIA13163 and Smith et al. 2013 (north polar troughs and layers); HiRISE PSP_001390_1735, ESP_074867_1730 and PIA13725 (Candor walls, landslide, layered deposits); HiRISE ESP_026444_1720 and PIA17724 (Ius Chasma landslide).
4. Each site holds one **robot clue**: the wreck of an earlier unit's pod (UNIT 03 at the pole, UNIT 05 in Valles, UNIT 09 at Jezero, UNIT 11 on Olympus) with a readable log plate and one salvage item. The four log lines are written with the narrative later; this design only places them.

**Launch pad and hopper (story 041)**

5. **Launch pad**: an outdoor base piece in the Industry tab, a 6 × 6 m flat slab (4 sulfur concrete + 4 iron plate), unlocked at 70%. It must sit on fairly flat ground.
6. **Methalox hopper**: built on a pad from the build menu (2 rocket nozzle + 4 pressure tank + 6 aluminium sheet + 2 circuit board + 1 seal), unlocked at 70%. One hopper per player. It is a small white-and-orange lander on four legs with a ladder and a cabin.
7. **Fuel tank**: holds `travel.tank` 40 methalox. E at the hopper opens its screen: the backpack, the fuel tank (methalox only, 40) and the **cargo hold** (`travel.hold_slots` 12 slots, stack limit 50, like a crate). Methalox moves into the tank like any transfer. A Sabatier plant within 15 m of the pad also fills the tank directly from its store.
8. The cabin is a shelter: O₂ and Warmth refill inside at the pod's rates, and it needs no power.

**Travel (story 042)**

9. **Globe screen**: from the hopper's screen, "FLY" opens a Mars globe that turns slowly and can be dragged. Each site is a marker; hovering shows its name, distance from here and the fuel for the hop. A site the tank can't reach shows its fuel cost in red.
10. Fuel for a hop: `fuel = travel.base_fuel + distance_km / travel.km_per_fuel` (rounded up). From home: Olympus 16, polar cap 16, Jezero 24, Valles 31.
11. **Flight**: confirming spends the fuel, then a short sequence (launch burn, a look at the globe from orbit-like height with the arc drawn, landing burn), about `travel.flight_seconds` 12 s; the first hop to a site coasts on until that site's ground is ready. On the walkable planet (ADR-0002) the look at the globe is the real planet in 3D (amended 2026-12-17 at the user's request): a camera rides above and behind a copy of the hopper flying the great circle, `travel.hop_view_low_m` 150 m over the ground at each end and `travel.hop_view_peak_m` 9 km at mid-flight, where the planet shows as a whole globe below it. In-game time advances by `travel.hours_per_1000_km` 1 game hour per 1000 km. The player arrives in the cabin at the far site's landing zone, or on the pad there if they built one.
12. What flies: the player with backpack and equipment, the cargo hold and the fuel left in the tank. Nothing else.
13. **Coming back** needs fuel at the far end. Round trips to Olympus (32) and the pole (32) fit in one tank; Jezero (48) and Valles (62) don't, so the player either carries methalox in the hold or builds a Sabatier plant at the far site (deep ice or ice nodes exist at every site; the pole has the most).

**Planet-wide terraform and sites while away (story 042)**

14. One terraform % for the planet. Every machine at every site adds its rate to it, whether or not the player is there.
15. A site the player isn't at is not simulated in detail. Its machines' terraform rates keep counting, and its producers (Sabatier, CO₂ extractor, greenhouse, bioreactor) gain stock by elapsed time up to their store limit. Power is assumed to be what it was when the player left.
16. Each site's look follows the planet %: ice melts, ponds and green appear using the same thresholds as home, adjusted by the site's temperature (the pole thaws last and only at the edges).
17. Respawn: a new unit wakes at the nearest pod, cradle room or outpost **at the site where the last unit died**; if that site has none, at the home pod. The hopper stays wherever it was.
18. No save exists yet, so sites and their bases last for the session, like everything else.

**Cross-site tier (story 045)**

19. New items made from the unique materials:

    | Tier | Item | Recipe | Made at |
    |---|---|---|---|
    | T1 | basalt fibre | 2 basalt | smelter, 8 s |
    | T1 | clay soil | 2 clay + 1 biomass | fabricator, 6 s |
    | T2 | sulfate fertiliser | 2 sulfate + 1 perchlorate | assembler, 8 s |
    | T3 | heavy tank | 4 basalt fibre + 2 pressure tank + 1 seal | assembler, 15 s |
    | T4 | atmosphere factory core | 2 reactor core + 4 heavy tank + 4 sulfate fertiliser + 4 clay soil + 6 dry ice | assembler, 30 s |

20. Uses:
    - **Heavy tank**: upgrades the hopper's tank to `travel.tank_heavy` 70 (built at the pad).
    - **Clay soil**: a greenhouse given clay soil grows ×2 (a one-time upgrade per greenhouse).
    - **Sulfate fertiliser**: a seeder or nursery given fertiliser spreads ×2.
    - **Atmosphere factory**: the last machine (T4, unlocked at 80%), a large outdoor plant with 4× the atmosphere processor's rate, 20 kW. Its core needs materials from all four other sites, so the last stretch to breathable air goes through travel.

### Interactions with Other Systems

- **Base building and power**: every base piece, station and machine works the same at every site; a site's sky changes solar output by its factor.
- **Dust storms**: run per site from the site's own storm settings; Olympus never gets them, the pole gets them least.
- **Needs**: each site scales Warmth drain by its factor, on top of day and night.
- **Map**: shows the current site, with its own reveal. The globe screen is the map of the planet.
- **Clues and ending**: the four wrecks are new clues; the ending still plays at home or wherever the player stands when the planet reaches the goal.

## Formulas

- **Hop fuel** = `base_fuel` + ceil(`distance_km` / `km_per_fuel`), with `base_fuel` 4 and `km_per_fuel` 250. `distance_km` is the great-circle distance on a 3389.5 km Mars: home→Olympus 2971 km (16), →pole 2780 km (16), →Jezero 4865 km (24), →Valles 6589 km (31). *(The table in rule 10 uses these.)*
- **Flight time in game hours** = `distance_km` / 1000 × `hours_per_1000_km`.
- **Away production** = min(`store_max`, stock + elapsed seconds / `seconds_per_unit` × power share at departure).
- **Methalox build-up**: one Sabatier plant makes 1 methalox per 20 s, so a full 40 tank takes about 13 minutes of one plant, or 4 minutes with three.

## Edge Cases

- **Not enough fuel**: the site shows red and FLY is disabled; the screen says how much more is needed.
- **Stranded** (at a far site with too little fuel and no way to make more yet): every site has ice and rock, and the starter route to a Sabatier plant works anywhere, so it is slow but never a dead end. The cabin keeps the player alive meanwhile.
- **Dying away from home with no shelter there**: the new unit wakes at the home pod; the hopper is stuck at the far site until another is built (a second hopper is allowed only while the first is at another site).
- **Hopper pad deconstructed**: refused while the hopper stands on it.
- **Cargo hold full on arrival**: nothing is lost; the hold stays as it was.
- **Landing zone blocked by the player's own building**: the hopper lands on the nearest clear flat spot within 40 m.
- **Planet % changes while away**: the site updates its look when the player arrives, not while away.

## Dependencies

- `design/gdd/walkable-planet.md` (the sites as places on one small spherical Mars; replaces rule 1's separate play areas, keeps the hopper as fast travel)
- Story 039 (power) and story 034 (Sabatier, nozzles, pressure tanks, circuits): the hopper's parts and fuel.
- Story 035 (base pieces): the launch pad is a base piece.
- Story 040 (map): one map per site.
- The terrain generator, deposits, dust storms and clues gain per-site settings.

## Tuning Knobs

| Knob | Value | Safe range | Affects |
|---|---|---|---|
| Tank size | 40 | 30–60 | which round trips fit in one tank |
| Heavy tank | 70 | 50–100 | late-game freedom |
| Base fuel per hop | 4 | 2–8 | cost of short hops |
| km per fuel | 250 | 150–400 | cost of long hops |
| Cargo hold | 12 slots | 8–24 | hauling between sites |
| Flight sequence | 12 s | 6–20 | pacing |
| Game hours per 1000 km | 1 | 0–3 | night arrivals |
| Site Warmth and solar factors | see rule 1 | ×0.5–×3 | how hard each site is |
| Pad and hopper unlock | 70% | 60–80 | when travel opens |
| Atmosphere factory rate | ×4 processor | ×2–×6 | how much travel speeds the goal |
| Site shape (`travel.presets.<id>.terrain`): `bend`, `lobe_depth`, `front_min`, `layer_vary`, `layer_break`, `crater_density` | per site, e.g. Jezero bend 220 m, front_min 150 m, craters 0.4 | bend up to the feature's distance from the landing minus 40 m; front_min at least the butte's west edge plus 20 m; layer_vary 0–1.5; layer_break 0–0.6; crater_density 0–0.5 (0 at the pole) | how natural each site looks from above; a bend too big pulls a wall into the landing zone |
| Loose boulders (`travel.presets.<id>.terrain.boulders`): `count`, `min_size`, `max_size`, `max_slope`, `clear` | Jezero 2000, 0.4–2.2 m, slope 0.35, kept 6 m past the landing flat | count 0–3000 (one MultiMesh, scenery only, no collision) | how strewn the floor looks; too many crowd building space visually (they never block placement) |
| Home ground-ice marks (`world.scallops`, `world.polygons`): scallop `spacing`, `density`, `radius_min`, `radius_max`, `stretch`, `depth`, `steep`, `gentle`, `floor_shade`, `floor_hummocks`, `clear_radius`; polygon `cell_frequency`, `cell_height`, `trough_width` | pits on a 48 m grid in 0.6 of its cells, 18–30 m (1.5× east-west), 3 m deep, steep edge the outer 0.3 of the radius, gentle 0.9, hummocks 0.8 m, clear 40 m; cells 0.018 (about 55 m), 0.8 m high, troughs 4 m each side | depth ÷ (steep × radius_min) × 1.5 must stay under the player's climb (0.92; a test walks out of every pit); radius_max × stretch ≤ spacing | how crowded and icy the home plains look; the clear radius keeps the base site buildable |

## Acceptance Criteria

1. GIVEN 70% terraform, THEN the launch pad and hopper appear in the Industry tab, and the hopper can only be built on a pad.
2. GIVEN a hopper with 16 methalox, WHEN Olympus is picked on the globe, THEN the hop is allowed, 16 fuel is spent, the flight plays and the player wakes in the cabin at the Olympus landing zone.
3. GIVEN a hopper with 20 methalox at home, THEN Valles shows 31 fuel in red and FLY is disabled for it.
4. GIVEN a run with seed 7, THEN the home crater's node positions are unchanged after sites are added.
5. GIVEN an O₂ generator at the polar site and the player at home, WHEN 60 s pass, THEN the planet terraform % rises by that machine's rate for 60 s.
6. GIVEN a Sabatier plant at Jezero with 0 stored, WHEN the player is away for 200 s, THEN on return it holds 10 (its store limit).
7. GIVEN each site, THEN its unique material is mineable there and nowhere else, and its earlier unit's wreck and log plate can be found.
8. GIVEN 4 basalt fibre, 2 pressure tanks and 1 seal, WHEN a heavy tank is fitted at the pad, THEN the hopper's tank holds 70.
9. Every number above is in the data file, and screenshots of each site, the globe, the hopper screen and a flight are retained.
