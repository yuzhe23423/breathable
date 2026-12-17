# Epic: Breathable

> **Source**: `design/game-brief.md` (minimal: the brief is the design record, no ADRs)
> **Engine**: Godot 4.7.2 · GDScript · Forward+ · Jolt
> **Reference**: `prototypes/breathable/` (the browser game: how it plays and looks; `config.js` is the starting tuning data)

## Goal

Alone on Mars in a battered suit, you mine, build and terraform until the sky turns blue, then take off your helmet to breathe and learn you never needed to.

## Scope

The brief's Features list (all 11 reset to unbuilt for the Godot build), in Build order, then dust storms as a thin and then a deepened system.

The Godot version is written fresh from the brief; nothing is ported from `prototypes/`.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Walk and mine on the crater | Integration | Complete | N/A |
| 002 | Needs HUD on the visor | UI | Complete | N/A |
| 003 | Recipe list with missing-item hints | UI | Complete | N/A |
| 004 | Machine placement with ghost preview | Integration | Complete | N/A |
| 005 | Terraform meter and 4 stages | Visual/Feel | Complete | N/A |
| 006 | Slow climb and respawning deposits | Logic | Complete | N/A |
| 007 | Mars changes bit by bit | Visual/Feel | Complete | N/A |
| 008 | Day/night cycle and cold nights | Logic | Complete | N/A |
| 009 | Death drops load, unit count | Logic | Complete | N/A |
| 010 | Hidden-robot clues | Integration | Complete | N/A |
| 011 | Ending: helmet off, decommission | Visual/Feel | Complete | N/A |
| 012 | Dust storms, thin version | Visual/Feel | Complete | N/A |
| 013 | Dust storms, built out | Visual/Feel | Complete | N/A |
| 014 | Bigger map | Integration | Complete | N/A |
| 015 | Resource region | Visual/Feel | Complete | N/A |
| 016 | Rare resource | Integration | Complete | N/A |
| 017 | Resource nodes | Logic | Complete | N/A |
| 018 | Advanced extractor | Integration | Complete | N/A |
| 019 | Suit equipment | Integration | Complete | N/A |
| 020 | Phlegra Montes | Visual/Feel | Complete | N/A |
| 021 | Amazonis Planitia | Visual/Feel | Complete | N/A |
| 022 | Open map | Integration | Complete | N/A |
| 023 | Outpost shelter | Integration | Complete | N/A |
| 024 | Light and atmosphere | Visual/Feel | Complete | N/A |
| 025 | Terrain surface | Visual/Feel | Complete | N/A |
| 026 | Deposits and nodes | Visual/Feel | Complete | N/A |
| 027 | Machines, buildings and effects | Visual/Feel | Complete | N/A |
| 028 | HUD clarity | UI | Complete | N/A |
| 029 | Backpack | Integration | Complete | N/A |
| 030 | Storage | UI | Complete | N/A |
| 031 | Fabricator | Integration | Complete | N/A |
| 032 | Construction menu | UI | Complete | N/A |
| 033 | Picture grids | UI | Complete | N/A |
| 034 | Materials and tiers | Integration | Complete | N/A |
| 035 | Base building | Integration | Complete | N/A |
| 036 | Crafted stations | Integration | Complete | N/A |
| 037 | Food chain | Integration | Complete | N/A |
| 038 | Drop pod start | Integration | Complete | N/A |
| 039 | Power grid | Integration | Complete | N/A |
| 040 | Map | UI | Complete | N/A |
| 041 | Launch pad and hopper | Integration | In Progress | N/A |
| 042 | Hopper tank and cargo hold | UI | In Progress | N/A |
| 043 | Site catalogue and hop fuel | Logic | In Progress | N/A |
| 044 | Site switching | Integration | In Progress | ADR-0001 |
| 045 | Globe screen and flight | UI | In Progress | N/A |
| 046 | Planet-wide terraform and sites while away | Logic | In Progress | ADR-0001 |
| 047 | Polar cap and Olympus sites | Visual/Feel | In Progress | ADR-0001 |
| 048 | Valles and Jezero sites | Visual/Feel | In Progress | ADR-0001 |
| 049 | Earlier units' wrecks | Integration | In Progress | N/A |
| 050 | Cross-site materials | Logic | In Progress | N/A |
| 051 | Heavy tank and atmosphere factory | Integration | In Progress | N/A |
| 052 | Planet frame and ground data | Logic | Ready | ADR-0002 |
| 053 | Planet tiles and the player on the sphere | Integration | Ready | ADR-0002 |
| 054 | Home on the sphere | Integration | Ready | ADR-0002 |
| 055 | Building on the curve | Integration | Ready | ADR-0002 |
| 056 | Machines, storage, power and effects on the curve | Integration | Ready | ADR-0002 |
| 057 | The four far sites on the sphere | Visual/Feel | Ready | ADR-0002 |
| 058 | One sun, axial tilt and local time | Integration | Ready | ADR-0002 |
| 059 | Sites run by distance | Integration | Ready | ADR-0002 |
| 060 | Planet map, biome readout and the hopper in one world | UI | Ready | ADR-0002 |
| 061 | Planet performance pass | Integration | Ready | ADR-0002 |
