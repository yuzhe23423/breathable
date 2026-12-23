# Game Brief: Breathable

## In your words
a first person, survival, making mars liveable progression game

the idea is the player is ai robot in a spacesuit, but the player does not know, and it will only show player is ai robot which will get destroy after complete terraform the mars

Answers: you pick

After play: looks good, but progress feels too fast, need slower more machines, when terraform need show environment changes little bit by bit, proceed with godot/rust ?

**Pitch:** Alone on Mars in a battered suit, you mine, build and terraform until the sky turns blue — then take off your helmet to breathe, and learn you never needed to.

**Genre:** first-person survival-crafting with terraforming progression

**Controls:** WASD move · mouse look · hold left click mine · E interact/pick up · Tab build menu · left click place · Shift sprint *(guessed)*

**Question:** Does a short terraforming climb keep you hooked, and does the robot reveal hit hard at the end?

**Hooks:** The terraform meter visibly transforms Mars around you; the HUD says "oxygen" and "hunger" while small clues hint it's really battery and coolant; the ending reveals you're a robot and decommissions you.

**Intent:** payoff builds *(you said: reveal only at full terraform)* · staged failure *(provisional)*

## Look and references
- Look: photorealistic Mars, as a rover's own photographs show it *(you said 2026-12-22: "increase overall game quality, photorealistic", direction A)* — rust and ochre soil with real stones, frost and sand ripples, layered cliffs, grey rocks under dust, a pale dusty sky with a small sun and soft haze; a white drop pod and base modules with orange trim, their paint scuffed, dusty and stained, their rooms lit by the ceiling lamps. As terraform rises the sky shifts toward blue, frost melts into clear water, lichen, moss, grass and shrubs spread. Signature detail: the helmet visor's inner edge framing the screen — scuffed glass, faint reflection, which glitches into green code when "oxygen" is low. Every figure drawn, no emoji, no plain circles. *(provisional)*
- References: Perseverance and Curiosity rover photographs (ground, rock, light and sky), Subnautica (first-person gathering under a need clock), The Martian (lonely Mars survival) *(guessed)*
- View: 3D · Camera: first person, inside the helmet *(you said)*

## First minute
You wake in the cradle of a small drop pod; the visor boots: SUIT ONLINE · O₂ 100%. You step out onto red rock under a dusty sky; the terraform meter in the corner reads 0%. A marker points to a nearby ice outcrop — hold click, chunks chip off with a crunch and spray, pieces fly to you. A rust-iron rock nearby gives metal. Back at the pod the build menu lights up "Oxygen Generator — 3 ice, 2 iron". You place it with a ghost preview, it starts hissing, and the meter ticks to 3% — a faint wisp of vapour rises: the first visible change to Mars.

## Challenge
Around minute 2–3 the iron you need is farther than one tank lasts, so you plan the round trip. Nights come every ~3 minutes, drop the temperature and drain O₂ faster; the pod, a sealed room or a heater refills both. Running out of O₂ drops what you carried where you fell and a new unit wakes in the pod cradle: "SUIT UNIT 2 ONLINE" — walk back for the load. Later tiers need rarer materials (sulfur vents, deep ice) and nights grow colder until heaters are up. *(provisional)*

## Core loop
- Walk out on a limited O₂ tank and mine ice, iron, rock and sulfur
- Return before you run out; craft and place terraforming machines
- The terraform meter climbs, Mars visibly changes, new recipes unlock
- Head out farther for rarer materials; repeat until 100% triggers the reveal

## Goal & fail state
- Goal: reach 100% terraform, remove the helmet, see the reveal and decommission ending.
- Fail: run out of O₂ or freeze at night — drop your load, a new unit wakes in the pod or a cradle room; never a run-ender. *(provisional)*

## Features
- [x] First-person movement and mining on a small hand-made Mars crater with a few deposit types
- [x] HUD needs on the visor: O₂, Warmth, Hunger ("Nutrient paste" refills it)
- [x] Recipe list: what can be built now; greyed recipes name what's missing and where it's found
- [x] Snap-to-grid machine placement with ghost preview: O₂ generator, heater, ice melter, solar mirror, greenhouse, atmosphere processor, microbe seeder, tree nursery
- [x] Terraform meter with 4 stages changing sky colour, water, ground moss and fog
- [x] Slow climb that needs many machines (about 20–30 minutes to 100%); mined-out deposits come back elsewhere so building more is always possible
- [x] Mars changes bit by bit: a note every 5%, frost melting, mist, puddles, lichen, moss, grass, shrubs, and green ground spreading around greenhouses, seeders and nurseries
- [x] Day/night cycle with cold nights that drain you
- [x] Death drops carried load; unit number goes up on the pod cradle stencil
- [x] 5+ small clues: unit numbers, a "UNITS 01–12" pod manifest, "refuel" not eat, visor code glitches, surviving a fall that should kill
- [x] Ending at 100%: remove helmet, camera pulls back to show the robot, decommission message, landers arrive, fade out
- [x] Design from the current SpaceX Mars plan: water-ice mining, CO₂ and the surface power problem shape the rules for the items below (`/design-system expansion`)
- [x] Bigger map: the crater stays home, with a far region reachable on foot; O₂ and Warmth limit how far you get
- [x] Resource region: one specific region (polar ice cap or canyon) with its own look and richer deposits
- [x] Rare resource found only in the new region, gating the late recipes
- [x] Resource nodes: large nodes that never run out and are too slow to mine by hand
- [x] Advanced extractor: a late machine placed on a node that produces the rare resource over time, at a power cost
- [x] Suit equipment crafted at the fabricator: faster walk, bigger O₂ tank, and a late-game jetpack unlocked by the rare resource
- [x] Phlegra Montes to the west: a second real mountain region with buried glacier ice and two more nodes, reached on foot through a west pass
- [x] Amazonis Planitia to the south: real smooth lava plains with iron-rich basalt and Olympus Mons on the horizon, reached on foot through a south pass
- [x] Open map: one connected landscape with no hidden walls; the crater rim is low and broken so you leave it in most directions, and every region connects to its neighbours across the highlands
- [x] Outpost shelter: a small pressurised dome built anywhere outside the crater that refills O₂ and Warmth, and where the next unit wakes if it is the nearest
- [x] Light and atmosphere: sky gradient, sun, shadows and fog that keep depth and distance readable instead of washing the view flat
- [x] Terrain surface: finer cells in the regions, colour and detail variation, softer shading and scattered rocks, so the ground stops reading as big flat facets
- [x] Deposits and nodes: rock and ice shapes with ore veins and crystals that read at a distance
- [x] Machines, buildings and effects: more detailed models, lights and small animations, plus foot dust, mining spray and a jetpack flame
- [x] HUD clarity: banners, markers and wake-up text never overlap each other or the panels
- [x] Backpack: 8 slots with stack limits, a cargo rack that adds slots, a Tab inventory panel and dropping a stack (`design/gdd/inventory-crafting.md`)
- [x] Storage: a buildable storage crate and the pod supply locker with a transfer screen; building near storage draws from it too
- [x] Fabricator: a station (first from the pod kit) turning raw materials into iron plates, glass panels and sulfur concrete that the later machines need
- [x] Construction menu: category tabs instead of number keys, rotate with R, and deconstruct with a full refund
- [x] Picture grids: construction menu, inventory, transfer screen and fabricator as grids of tiles showing renders of the real machine and material models
- [x] Materials and tiers: silica sand, aluminium ore and perchlorate; a smelter and an assembler; T0–T3 items from bricks and wire to reactor cores and rocket nozzles (`design/gdd/base-building.md`)
- [x] Base building: snap-grid foundations, walls, windows, roofs and an airlock; a closed room is sealed and refills O₂ and Warmth
- [x] Crafted stations: fabricator, locker, terminal, smelter and assembler are built and work only inside a sealed room; suit equipment is crafted at the fabricator and carried in the backpack until equipped
- [x] Food chain: CO₂ extractor, algae bioreactor and greenhouses make biomass; a nutrient printer turns it into paste that refills Hunger
- [x] Drop pod start: a small pod with a starter kit replaces the habitat, and the robot clues move into it
- [x] Power grid: pod power cell, solar panels that fade at night and in storms, battery banks and a Kilopower-style fission reactor, linked by 15 m power poles; life support is powered first
- [x] Map: M opens a top-down map of the crater and around it that is revealed as you explore, showing the pod, your base, machines, seen deposits, outposts and you, with pins you drop that show in the world
- [ ] Landing sites and rocket travel: several real Mars sites at today's scale (Arcadia home, Olympus Mons caldera, Valles Marineris, the north polar cap, Jezero), reached by a methalox hopper rocket from a launch pad, chosen on a Mars globe; fuel grows with distance (design after stories 034–039; a 1:1 walkable Mars was ruled out as too heavy)

## Your systems
- terraforming progression · in the slice
- survival needs (oxygen, cold) · in the slice
- hidden-robot clues and reveal ending · in the slice
- crafting and building machines · in the slice
- gradual environment changes · in the slice
- dust storms · later *(guessed)*

## Keep
-

## Avoid
-

## Out of scope
- Weather that soaks, chills and spoils gear (dust storms): add it as a feature
- An inventory that is a grid puzzle: change it after play
- Surviving together with friends: needs a server: not built yet

## Build order
1. The slice: a 20–30 minute session on one crater, from waking through 4 terraform stages to the reveal and decommission, with the O₂ clock and cold nights as the way to lose.
2. The expansion: design from the SpaceX Mars plan, then the bigger map, the resource region, the rare resource, nodes, the advanced extractor and suit equipment; then the neighbouring real regions, Phlegra Montes and Amazonis Planitia; then the open map and outpost shelters.
3. The graphics pass: light and atmosphere, terrain surface, deposits and nodes, machines and effects, then HUD clarity.
4. Inventory and crafting: backpack, storage, fabricator, the construction menu, then picture grids.
5. Base and production: materials and tiers, base building, the power grid, crafted stations, the food chain, then the drop pod start.
6. The map, before travel.
7. Mars travel: landing sites and rocket hops, after the base and production work.

---
**Kill condition:** if trips outside feel like busywork before the meter's second stage, or the reveal lands flat after two tuning rounds *(guessed)*

**Who it's for / what they feel:** solo players who like quiet survival and a story twist; lonely, determined, then gut-punched *(guessed)*

**Games you love / don't:**
