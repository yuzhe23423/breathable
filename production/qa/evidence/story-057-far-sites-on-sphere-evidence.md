# Evidence: Story 057 — Far sites on the sphere

**Story**: `production/epics/breathable/story-057-far-sites-on-sphere.md` · **Type**: Visual/Feel
**Captured**: 2026-12-16, Godot 4.7.2 Forward+, windowed 1280x720 (`--write-movie`, last frame), `--evidence`
**Stamp**: `production/qa/evidence/story-057-far-sites-on-sphere/stamp.txt` (hashes of the snapshot the captures ran from;
the tile shader and tile bookkeeping changed afterwards in story 061, which a home re-capture showed does not change the look)

Each site is shot at its landing zone looking north. Flat = today's game (`--travel=<site>`), planet = `--planet
--travel=<site>`. Flat shots use the flat game's clock (`--time=0.45` day, `--time=0.05` night); planet shots set home's
clock so the site's own local time is near noon or near 02:30, since the planet sun gives each site its own time
(story 058). Above = planet day, lifted 700 m (`--hover=700`).

| Site | Planet `--time` (day / night) | What is on screen |
|---|---|---|
| Polar (`01-*`) | 0.939 / 0.539 | Same layered ice dome to the north, dry-ice blocks and boulders in the same places. Flat sky is white haze; on the planet the sky is the planet's orange haze and the ice reads blue-grey, because the planet sun stands low at 86°N (story 058). Above: the site's ice disc inside the rust ground past the cap. Night: the dome lit faintly, headlamp pool. |
| Olympus (`02-*`) | 0.309 / 0.909 | Same basalt plain and lava-tube blocks. The flat site's scarp backdrop is not built on the planet (ADR-0002), so the planet view has open horizon. Above: the dark basalt disc stands out against the orange plains round it. |
| Valles (`03-*`) | 0.133 / 0.733 | Same banded canyon walls north and the slope east; hematite and boulders in place. The planet view is hazier. Above: the banded walls to the north, a dark round hollow and a pale round patch on the floor. |
| Jezero (`04-*`) | 0.724 / 0.324 | Same delta cliff to the north-west, clay and boulders in place. The planet sky is yellower. Above: the delta's edge, with the bright orange real ground past the site's blend. |

What the look sign-off has to decide:
- On the planet every site shares the planet's sky, and its light comes from the planet sun at its latitude and local
  time. The polar site is darker and bluer than the flat one.
- The far backdrops are gone; the real ground round each site takes their place.
- From the air, each site's ground reads as a disc against the planet palette (most at Olympus: dark basalt against
  Mars orange).

Not shown in a still: walking into a site through its blend ring (covered by `tests/integration/planet/far_sites_on_sphere_test.gd`).

## Sign-off

- [ ] Approved — Art/look (each site on the planet reads as the same place as its flat site)
- [ ] Approved — Lead (landforms, objects and lighting match the story)
