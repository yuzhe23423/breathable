#!/bin/bash
# Bakes the pictures the game's surfaces are drawn with, all of them made by code: ground, rock, moss, worn paint, noise.
# Run from the project root:
#   bash tools/look-textures/bake.sh [folder]      (the results replace the project's own files; or go to `folder`)
# Needs clang with zlib, and godot on the PATH. Afterwards run `godot --headless --path . --import`.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
to=${1:-$root}
work=$(mktemp -d)
mkdir -p "$work/out" "$to/assets/textures/ground" "$to/assets/textures/surface" "$to/src/data"
for part in ground field misc; do
	clang -O2 -o "$work/$part" "$here/$part.c" -lz -lm
	(cd "$work" && "./$part" > /dev/null)
done
# The slices of the two ground sheets, in the order of `LookTextures.Ground`.
slices="regolith gravel sand strata stone field moss"
pack() {
	local pictures=()
	for slice in $slices; do pictures+=("$work/out/${slice}_$1.png"); done
	godot --headless --path "$root" --script "$here/pack_sheet.gd" -- "$to/assets/textures/ground/$2.png" "${pictures[@]}"
}
pack a env_ground_albedo_height
pack n env_ground_normal_occlusion
cp "$work/out/zones.png" "$to/assets/textures/ground/env_ground_zones.png"
cp "$work/out/noise.png" "$to/assets/textures/ground/env_noise.png"
cp "$work/out/wear.png" "$to/assets/textures/surface/hull_wear.png"
cp "$work/out/panel.png" "$to/assets/textures/surface/hull_panels.png"
cp "$work/out/field_stones.json" "$to/src/data/ground_stones.json"
echo "baked into $to (parts left in $work)"
