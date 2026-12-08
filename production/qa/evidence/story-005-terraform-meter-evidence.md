# Evidence: Story 005 — Terraform meter and 4 stages

**Story**: `production/epics/breathable/story-005-terraform-meter.md` · **Type**: Visual/Feel
**Captured**: 2026-12-08, Godot 4.7.2 Forward+, 1280x720, frame 90 of each run (toast: frame 160)
**Stamp**: `production/qa/evidence/story-005-terraform-meter/stamp.txt`

All stage shots are from one viewpoint (`--start=-8,10,128,-4`), looking across the ice basin to the north-west rim.

| Shot | Args | What is on screen |
|---|---|---|
| `story-005-terraform-meter/stage0-at-0pct.png` | `--terraform=0` | Ochre ground, butterscotch sky, dusty fog; same look as story 001; panel reads TERRAFORM 0% BARREN |
| `story-005-terraform-meter/stage0-barren-10pct.png` | `--terraform=10` | Same as 0%; BARREN |
| `story-005-terraform-meter/stage1-thaw-30pct.png` | `--terraform=30` | Sky slightly paler; a thin line of water at the bottom of the basin; THAW |
| `story-005-terraform-meter/stage2-green-55pct.png` | `--terraform=55` | Pale grey-blue sky, clearer air, teal pool in the basin, first green faces on the right; GREEN |
| `story-005-terraform-meter/stage3-bluesky-90pct.png` | `--terraform=90` | Blue sky, wide teal pool, ground mostly moss green, rim stays bare red; BLUE SKY |
| `story-005-terraform-meter/stage3-complete-100pct.png` | `--terraform=100` | Fullest look: blue sky, pool at its highest, green floor; TERRAFORM 100% |
| `story-005-terraform-meter/toast-stage.png` | `--terraform=24.6` + 6 processors | Meter crossed 25%: toast "STAGE 1 OF 3 - THAW / THAW: the ice is starting to let go." under the compass |
| `story-005-terraform-meter/terminal-55pct.png` | `--terraform=55 --terminal` | HABITAT TERMINAL - LOG: logs 001, 014, 031 open; the 75% entry reads "[LOCKED - requires 75% terraform]" |

Not shown in a still: the meter climbing from machine rates, the 5% milestone toasts in sequence, the drain relief, and `completed()` firing once at 100%. These need play.

## Sign-off

- [x] Approved — Art/look (stage blend reads as Mars turning liveable)
- [x] Approved — Lead (the four stages, toasts and terminal match the story)
