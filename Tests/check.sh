#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
godot --headless --editor --import
for suite in game touch pose classes; do
    output=$(godot --headless --script "Tests/$suite.gd" --quit-after 5 2>&1)
    printf '%s\n' "$output"
    echo "$output" | grep -q '^PASS:'
    if echo "$output" | grep -q 'ERROR:'; then exit 1; fi
done
python3 Tests/art.py
