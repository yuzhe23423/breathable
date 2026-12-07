// PROTOTYPE - NOT FOR PRODUCTION
// Question: Does a short terraforming climb keep you hooked, and does the robot reveal hit hard at the end?
// Date: 2026-12-07
// Every tuning value lives here, each with value, min, max and step. The game reads them live
// through tune.<name> (index.html); the tweak panel, an add-on, writes them back here.
window.CONFIG = {
  seed: 1, // every gameplay random call reads rng(), seeded from this (or ?seed= in the address)
  volume: { value: 0.5, min: 0, max: 1, step: 0.05 },

  // Movement (Mars gravity is 3.71 m/s²)
  walkSpeed: { value: 5, min: 2, max: 12, step: 0.5 },          // m/s
  sprintMult: { value: 1.6, min: 1, max: 3, step: 0.1 },        // x walk speed
  jumpSpeed: { value: 3.4, min: 0, max: 10, step: 0.1 },        // m/s upward
  gravity: { value: 3.71, min: 1, max: 9.81, step: 0.01 },      // m/s²
  mouseSens: { value: 0.0022, min: 0.0005, max: 0.008, step: 0.0001 }, // rad per pixel
  turnSpeed: { value: 2.2, min: 0.5, max: 5, step: 0.1 },       // rad/s with arrow keys
  fallClueSpeed: { value: 9, min: 4, max: 20, step: 0.5 },      // m/s impact that "should" hurt a human

  // Mining
  mineInterval: { value: 0.42, min: 0.1, max: 1.5, step: 0.02 }, // s between bites while held
  mineRange: { value: 4.5, min: 2, max: 8, step: 0.5 },          // m
  iceUnits: { value: 4, min: 1, max: 10, step: 1 },              // units per ice outcrop
  ironUnits: { value: 3, min: 1, max: 10, step: 1 },             // units per iron boulder (near ones have 2)
  rockUnits: { value: 4, min: 1, max: 10, step: 1 },             // units per basalt rock
  sulfurUnits: { value: 3, min: 1, max: 10, step: 1 },           // units per sulfur vent

  // Needs (all /s; 100 is full)
  o2Drain: { value: 1.8, min: 0.2, max: 5, step: 0.05 },         // outside, walking: ~55 s tank
  o2SprintMult: { value: 1.5, min: 1, max: 3, step: 0.1 },
  o2NightMult: { value: 1.3, min: 1, max: 3, step: 0.1 },
  o2HungryMult: { value: 1.6, min: 1, max: 3, step: 0.1 },       // when hunger is empty
  o2RefillHab: { value: 30, min: 5, max: 100, step: 1 },
  o2GenRefill: { value: 9, min: 0, max: 50, step: 1 },           // inside an O2 generator's field
  o2GenRadius: { value: 7, min: 2, max: 20, step: 0.5 },         // m
  warmDayDrain: { value: 0.25, min: 0, max: 3, step: 0.05 },
  warmNightDrain: { value: 1.5, min: 0, max: 5, step: 0.05 },    // ~67 s from full at night
  warmRefill: { value: 15, min: 1, max: 60, step: 1 },           // habitat or heater field
  heaterRadius: { value: 8, min: 2, max: 20, step: 0.5 },        // m
  hungerDrain: { value: 0.17, min: 0, max: 2, step: 0.01 },      // ~10 min from full
  stageRelief: { value: 0.15, min: 0, max: 0.3, step: 0.01 },    // drains shrink by this per terraform stage
  respawnDelay: { value: 2.8, min: 0.5, max: 8, step: 0.1 },     // s of "signal lost"

  // Day and night
  dayLength: { value: 180, min: 40, max: 900, step: 10 },        // s for a full sol
  nightFraction: { value: 0.33, min: 0.1, max: 0.6, step: 0.01 },
  startTimeOfDay: { value: 0.2, min: 0, max: 1, step: 0.01 },    // 0 = midnight; sunrise ~0.17 at 0.33 night

  // Terraforming (% per second per machine; placing one adds placeBoost at once)
  placeBoost: { value: 0.5, min: 0, max: 10, step: 0.5 },
  rateO2Gen: { value: 0.008, min: 0, max: 1, step: 0.005 },
  rateHeater: { value: 0.005, min: 0, max: 1, step: 0.005 },
  rateMelter: { value: 0.012, min: 0, max: 1, step: 0.005 },
  rateGreenhouse: { value: 0.016, min: 0, max: 1, step: 0.005 },
  rateProcessor: { value: 0.035, min: 0, max: 2, step: 0.01 },
  terraformResistance: { value: 0.6, min: 0, max: 0.9, step: 0.05 }, // rates shrink by this much as the meter nears 100
  costGrowth: { value: 1.25, min: 1, max: 3, step: 0.1 },         // each extra copy of a machine costs this much more
  unlockMelter: { value: 5, min: 0, max: 100, step: 1 },        // terraform % that unlocks it
  unlockGreenhouse: { value: 20, min: 0, max: 100, step: 1 },
  unlockProcessor: { value: 40, min: 0, max: 100, step: 1 },
  rateMirror: { value: 0.01, min: 0, max: 1, step: 0.002 },
  rateSeeder: { value: 0.02, min: 0, max: 1, step: 0.002 },
  rateNursery: { value: 0.025, min: 0, max: 1, step: 0.002 },
  unlockMirror: { value: 12, min: 0, max: 100, step: 1 },
  unlockSeeder: { value: 55, min: 0, max: 100, step: 1 },
  unlockNursery: { value: 70, min: 0, max: 100, step: 1 },
  depositRespawn: { value: 75, min: 10, max: 600, step: 5 },   // s until a mined-out deposit reappears elsewhere in its area
  greenRadius: { value: 14, min: 0, max: 40, step: 1 },        // m of ground a greenhouse, seeder or nursery greens around itself
  greenTime: { value: 150, min: 10, max: 600, step: 10 },      // s for that patch to reach full size

  // Recipe costs (first copy)
  o2gen_ice: { value: 3, min: 0, max: 20, step: 1 },
  o2gen_iron: { value: 2, min: 0, max: 20, step: 1 },
  heater_iron: { value: 4, min: 0, max: 20, step: 1 },
  heater_rock: { value: 3, min: 0, max: 20, step: 1 },
  melter_ice: { value: 4, min: 0, max: 20, step: 1 },
  melter_iron: { value: 3, min: 0, max: 20, step: 1 },
  melter_rock: { value: 3, min: 0, max: 20, step: 1 },
  greenhouse_rock: { value: 6, min: 0, max: 20, step: 1 },
  greenhouse_ice: { value: 4, min: 0, max: 20, step: 1 },
  greenhouse_iron: { value: 3, min: 0, max: 20, step: 1 },
  processor_sulfur: { value: 4, min: 0, max: 20, step: 1 },
  processor_iron: { value: 6, min: 0, max: 20, step: 1 },
  processor_ice: { value: 4, min: 0, max: 20, step: 1 },
  processor_rock: { value: 3, min: 0, max: 20, step: 1 },
  mirror_iron: { value: 3, min: 0, max: 20, step: 1 },
  mirror_rock: { value: 4, min: 0, max: 20, step: 1 },
  seeder_ice: { value: 4, min: 0, max: 20, step: 1 },
  seeder_rock: { value: 3, min: 0, max: 20, step: 1 },
  seeder_sulfur: { value: 1, min: 0, max: 20, step: 1 },
  nursery_ice: { value: 5, min: 0, max: 20, step: 1 },
  nursery_rock: { value: 5, min: 0, max: 20, step: 1 },
  nursery_iron: { value: 2, min: 0, max: 20, step: 1 },
};
