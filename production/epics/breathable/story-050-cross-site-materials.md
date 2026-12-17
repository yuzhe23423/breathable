# Story 050: Cross-site materials

> **Epic**: Breathable
> **Status**: In Progress
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: N/A (no control manifest)
> **Last Updated**: 2026-12-14

## Context

**GDD**: `design/gdd/mars-travel.md` (rules 19–20: basalt fibre, clay soil, sulfate fertiliser and their uses)
**Requirement**: `TR-travel-???` (the TR registry has no travel entries yet)

**ADR Governing Implementation**: N/A — recipes and upgrades on the existing station and producer systems
**ADR Decision Summary**: N/A
**ADR Version**: N/A

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis)

**Control Manifest Rules (this layer)**: N/A (no control manifest)

What the far sites' materials are for: three refined items and the two upgrades they unlock.

---

## Acceptance Criteria

- [ ] Recipes: basalt fibre (2 basalt, smelter, 8 s), clay soil (2 clay + 1 biomass, fabricator, 6 s) and sulfate fertiliser (2 sulfate + 1 perchlorate, assembler, 8 s), each with its tier badge and render.
- [ ] A greenhouse given clay soil grows ×2, applied once per greenhouse.
- [ ] A seeder or nursery given fertiliser spreads ×2, applied once per machine.
- [ ] Unit tests cover the recipe data and that each ×2 upgrade applies only once.

## Out of Scope

- The heavy tank and the atmosphere factory (story 051).

## QA Test Cases
*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above*

## Test Evidence
Unit test at `tests/unit/travel/cross_site_recipes_test.gd`, passing (BLOCKING at `qa.level: standard`).

## Dependencies
- `production/epics/breathable/story-047-polar-olympus-sites.md`
- `production/epics/breathable/story-048-valles-jezero-sites.md`

## Files

- `src/building/boosts.gd` + `.uid` (new `Boosts`: stand by a greenhouse with clay soil, or a seeder or nursery with sulfate fertiliser, press E: one item spent, the machine's `boost` set to ×2, once per machine; a "×2" label over it; the producers' collect prompt keeps E while it is up)
- `src/building/producers.gd` (`has_target`; a boosted greenhouse grows biomass ×2, live and away), `src/terraform/terraform.gd`, `src/travel/away_sim.gd` (a boosted machine's terraform rate ×2, live and away)
- `src/ui/item_icons.gd` (renders: basalt fibre spool, clay soil tray, fertiliser sack)
- `src/world/crater.gd` (`boosts` validation; a Boosts node at home and at each preset site; debug `--boost_all`)
- `src/data/tuning.json` (items basalt_fibre T1, clay_soil T1, fertiliser T2 with stack limits and where-found lines; recipes at the smelter, fabricator and assembler; `boosts` block)
- `tests/unit/travel/cross_site_recipes_test.gd` + `.uid` (11 tests; 115 in the suite, exit 0; with the once-only check removed from `Boosts.can_take` the suite gave exit 100)
- Evidence: `production/qa/evidence/story-050-cross-site-materials/` (smelter-basalt-fibre, fabricator-clay-soil, assembler-fertiliser, boost-prompt, boosted-x2; stamp.txt)
- Reading of the rules: "grows ×2" doubles the greenhouse's biomass and its terraform rate; "spreads ×2" doubles the seeder's and nursery's terraform rate (their green-patch radius is unchanged). The recipe tile cuts "Sulfate fertilis…" like "Aluminium sh…"
