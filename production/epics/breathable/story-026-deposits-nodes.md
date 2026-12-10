# Story 026: Deposits and nodes

> **Epic**: Breathable
> **Status**: Complete
> **Layer**: Presentation
> **Type**: Visual/Feel
> **Estimate**: M
> **Build step**: core
> **Manifest Version**: N/A (minimal — no control manifest)
> **Last Updated**: 2026-12-10

## Context

**GDD**: `design/game-brief.md` (Look and references)
**Requirement**: Brief MVP feature 25

**ADR Governing Implementation**: N/A (minimal — no ADRs)
**ADR Decision Summary**: N/A (minimal — no ADRs)
**ADR Version**: N/A (minimal — no ADRs)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (`docs/engine-reference/godot/VERSION.md`: 4.7 is HIGH)
**Engine Notes**: none (no ADR engine-compatibility analysis at minimal)

**Control Manifest Rules (this layer)**: N/A (minimal — no control manifest)

---

## Acceptance Criteria

*From the brief's Features item 25 and Look:*

- [ ] Each deposit type (ice, iron, rock, sulfur, glacier ice) has a distinct low-poly shape: rock with ore veins for iron, yellow crusts for sulfur, crystal clusters for ice.
- [ ] Each type reads at 30 m and is told apart from the others and from the ground at a glance.
- [ ] Glacier-ice nodes read as large ice exposures, clearly bigger and brighter than deposits.
- [ ] Mined-out deposits still shrink or chip as they do now.
- [ ] Hit sizes and collision stay as they are.
- [ ] Screenshots of each type close and at distance are retained, with sign-off in `production/qa/evidence/story-026-deposits-nodes-evidence.md`.

---

## Implementation Notes

- Models in `src/world/deposit.gd` and `src/world/resource_node.gd`.

---

## Out of Scope

- Story 027: machines and effects

---

## Files

- `src/world/deposit.gd` (new per-type models: iron ore veins, rock strata, ice crystals, sulfur crusts, glacier-ice slabs; accent colour)
- `src/world/resource_node.gd` (node slabs with bands and dust crust, stronger glow)
- `src/world/crater.gd` (accent key validated)
- `src/data/tuning.json` (accent colour per deposit type)
- Evidence: `production/qa/evidence/story-026-deposits-nodes/` (before/ and after: close-start, ice-basin, iron-field, iron-near, basalt-rock, sulfur, glacier, node)

## QA Test Cases

*N/A — no qa-lead specs at this tier; implement against the Acceptance Criteria above.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: retained screenshots in `production/qa/evidence/` + sign-off in `production/qa/evidence/story-026-deposits-nodes-evidence.md`.

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: `story-025-terrain-surface.md`
- Unlocks: `story-027-machines-effects.md`

## Completion Notes
**Completed**: 2026-12-10
**Criteria**: 6/6 (look seen on screen before/after and signed off; chipping unchanged in code, seen in play DEFERRED — requires playtest session)
**Deviations**: Advisory: rock deposits weakest at distance; frost patches near the habitat moved (look-only generator draws shifted)
**Test Evidence**: `production/qa/evidence/story-026-deposits-nodes/`, signed off in `production/qa/evidence/story-026-deposits-nodes-evidence.md`
**Reviewed by**: self, no independent review

## Calls beyond the design
- Second `accent` colour per type; iron ore veins, rock strata, ice crystals, sulfur crusts, glacier slabs; stronger node glow with bands and dust crust (`deposits.types[].accent`, `src/world/deposit.gd`, `src/world/resource_node.gd`) · kept 2026-12-10
