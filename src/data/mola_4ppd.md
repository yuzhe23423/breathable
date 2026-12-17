# mola_4ppd.i16

Mars surface elevation for the walkable planet (`design/gdd/walkable-planet.md` rule 2, ADR-0002 decision 3).

- **Format**: 1440 × 720 signed 16-bit little-endian integers, metres relative to the Mars areoid, 4 samples per
  degree. Row 0 is the band from 90°N to 89.75°N; column 0 the band from 0°E to 0.25°E, eastward.
- **Source**: NASA / USGS Astrogeology, *Mars MGS MOLA DEM 463m*
  (https://planetarymaps.usgs.gov/mosaic/Mars_MGS_MOLA_DEM_mosaic_global_463m.tif). Public domain (U.S. Government
  work, NASA Mars Global Surveyor MOLA team).
- **Made by**: one full-resolution row (128 px/°) per quarter-degree band, read by HTTP byte range at the row nearest
  the band's centre, each run of 32 columns averaged (no-data skipped), columns reordered from the source's 180°W start
  to 0°E (2026-12-16).
- **Checks**: Olympus Mons summit 20,013 m (grid max 21,134 m), Hellas −6,155 m (grid min −8,129 m), Arsia Mons
  16,294 m; `tests/unit/planet/planet_ground_test.gd` asserts the first two.
