#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
data=$(mktemp -d)
trap 'rm -r -- "$data"' EXIT
export XDG_DATA_HOME="$data"
for test in tests/*_test.gd tests/generation_simulation.gd tests/stream.gd; do
    echo "$test"
    timeout 90 "${GODOT:-godot}" --headless --fixed-fps 60 -s "$test" 2>&1 | tee "$data/result"
    if grep -Eq '(SCRIPT )?ERROR:' "$data/result"; then exit 1; fi
done
