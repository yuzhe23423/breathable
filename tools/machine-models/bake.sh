#!/bin/bash
# Builds machine models from their scripts in `machines/` and saves what the game loads in `assets/models/machines`.
# Run from the project root:
#   bash tools/machine-models/bake.sh [id]...      (all of them when none is named)
# Needs clang with zlib, and godot on the PATH. Afterwards run `godot --headless --path . --import`.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
work=$(mktemp -d)
clang -O2 -o "$work/mask" "$here/mask.c" -lz -lm
if [ $# -eq 0 ]; then
	for script in "$here"/machines/*.gd; do set -- "$@" "$(basename "$script" .gd)"; done
fi
godot --headless --path "$root" --script "$here/bake.gd" -- "$work/mask" "$work" "$@"
