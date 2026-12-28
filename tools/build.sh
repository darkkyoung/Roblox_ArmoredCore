#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist build
blender -b -t 7 --python-exit-code 1 -P tools/brawler.py -- --no-render
python3 tools/foundry.py
python3 tools/studio_model.py
for f in src/*.luau tests/*.luau build/Enamel.luau build/Strip*.luau; do luau-compile "$f" >/dev/null; done
luau tests/duel.luau
luau tests/routes.luau
rojo build -o dist/Mechfight-v0.3.3.rbxl
rojo build -o build/inspect.rbxlx
python3 tests/check_place.py
python3 tests/asset.py
python3 tests/smoke.py
luau build/mock.luau
luau build/budget.luau
luau build/low.luau
luau build/color.luau
luau build/normal.luau
luau build/fixed.luau
luau build/import.luau
luau build/invalid.luau
luau build/legacy.luau
luau build/basic.luau
luau build/paint.luau
python3 tests/finish.py
luau build/finish_test.luau
