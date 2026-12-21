# mars_color_4ppd.rgb

Mars surface colour for the walkable planet's ground and map (ADR-0002 decision 4).

- **Format**: 1440 × 720 pixels, 8-bit sRGB triples (R, G, B), 4 samples per degree, laid out like
  `mola_4ppd.i16`: row 0 is the band from 90°N to 89.75°N; column 0 the band from 0°E to 0.25°E, eastward.
- **Source**: NASA / USGS Astrogeology, *Mars Viking Colorized Global Mosaic 925m*
  (https://planetarymaps.usgs.gov/mosaic/Mars_Viking_ClrMosaic_global_925m.tif: 23059 × 11530, simple cylindrical,
  uncompressed, one row per strip, R, G and B stored as separate planes). Public domain (U.S. Government work, NASA
  Viking Orbiter imagery, USGS mosaic).
- **Made by**: for each quarter-degree band, the source row nearest the band's centre in each colour plane, read by
  HTTP byte range; each run of about 16 columns averaged (all-zero pixels skipped, none found); columns reordered from
  the source's 180°W start to 0°E (2026-12-17).
- **Look**: the Viking colours show the dark regions (Syrtis Major, Acidalia) blue-grey and the north polar cap
  white; the mosaic's own shading from the orbiter images is kept. The game scales the channels by `planet.color_tint`
  (`src/data/tuning.json`) on load, which turns the blue-grey toward the brown-grey of true-colour photos.
- **Checks**: Syrtis Major (8.4°N, 69.4°E) is darker than Arabia Terra (20.1°N, 10.1°E);
  `tests/unit/planet/planet_ground_test.gd` asserts it and that a cell centre reads back the stored value.
