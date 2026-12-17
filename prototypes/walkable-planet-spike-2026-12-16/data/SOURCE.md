<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: can a 5 km spherical Mars built from the real MOLA map be walked all the way round at 60 fps? -->
<!-- Date: 2026-12-16 -->

# mola_4ppd_le.i16

Mars surface elevation, 1440 × 720 signed 16-bit little-endian metres (relative to the Mars areoid), 4 samples per
degree. Row 0 is the band from 90°N to 89.75°N; column 0 is the band from 0°E to 0.25°E, eastward.

**Source**: NASA / USGS Astrogeology, *Mars MGS MOLA DEM 463m* (`Mars_MGS_MOLA_DEM_mosaic_global_463m.tif`,
https://planetarymaps.usgs.gov/mosaic/Mars_MGS_MOLA_DEM_mosaic_global_463m.tif). Public domain (U.S. Government work,
NASA Mars Global Surveyor MOLA team).

**Made by**: reading one full-resolution row (128 px/°) per quarter-degree by HTTP byte range, at the row nearest the
band's centre, and averaging each run of 32 columns (no-data skipped); columns reordered from the source's 180°W start
to 0°E. Checked against known heights: Olympus Mons 20,013 m (max 21,134 m), Hellas −6,155 m (min −8,129 m), Arsia
Mons 16,294 m.
