class_name AwaySim
extends RefCounted
## The away simulation's maths with no scene access, so it can be tested on plain data: what a producer makes at a
## site the player is not at, what the machines there add to the planet's terraform %, and the % a site's look
## follows once its temperature is taken into account. Every number is passed in by the caller (tuning.json).
##
## Implements: design/gdd/mars-travel.md (rules 14-16, Formulas "Away production"), story 046.


## Stock of a producer after `elapsed` seconds away: `store` plus one whole unit per `seconds_per_unit` at power
## `share` (the share it had when the player left), never above `store_max`. A store already at or above
## `store_max`, no time, no power or a non-positive `seconds_per_unit` leaves `store` as it is.
static func production(store: int, store_max: int, elapsed: float, seconds_per_unit: float, share: float) -> int:
	if store >= store_max or elapsed <= 0.0 or share <= 0.0 or seconds_per_unit <= 0.0:
		return store
	return mini(store_max, store + floori(elapsed / seconds_per_unit * share))


## The per-second terraform rate of each running machine in `list` (machine entries): its `rates` value × its power
## `share` (1 when it draws none). Entries with no rate in `rates` add nothing.
static func machine_rates(list: Array, rates: Dictionary) -> Array[float]:
	var out: Array[float] = []
	for entry: Dictionary in list:
		if entry.get("running", true) and rates.has(entry["id"]):
			out.append(float(rates[entry["id"]]) * float(entry.get("share", 1.0)) * Boosts.mult_of(entry))
	return out


## Terraform % that per-second `rates` add over `seconds`, before the meter's resistance.
static func terraform_gain(rates: Array, seconds: float) -> float:
	var total := 0.0
	for rate: float in rates:
		total += rate
	return total * seconds


## The % a site's look follows: the planet % moved by the site's `temperature_offset` (negative for a cold site, so
## the pole thaws last), kept within 0..`Terraform.MAX`.
static func effective_percent(planet_percent: float, temperature_offset: float) -> float:
	return clampf(planet_percent + temperature_offset, 0.0, Terraform.MAX)
