#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist build
export PATH="$PWD/bin:$PATH"
export OPENBLAS_NUM_THREADS=1
blender -b -t 7 --python-exit-code 1 -P tools/brawler.py -- --no-render
blender -b build/Mechfight-v0.8.5.blend --python-exit-code 1 -P tests/blend04.py
python3 tools/foundry.py
blender -b -t 7 --python-exit-code 1 -P tools/brawler.py -- --dock
blender -b build/FoundryDock.blend --python-exit-code 1 -P tests/dock05.py
python3 tools/dock.py
python3 tools/studio_model.py
blender -b -t 6 --python-exit-code 1 -P tools/brawler.py -- --ship
blender -b build/Varken083.blend --python-exit-code 1 -P tests/blend04.py
blender -b build/Chapter00.blend --python-exit-code 1 -P tests/blend04.py
blender -b -t 7 --python-exit-code 1 -P tools/brawler.py -- --damage
blender -b build/Damage086.blend --python-exit-code 1 -P tests/blend04.py
blender -b models/Direction082.blend --python-exit-code 1 -P tools/direct.py -- --export
python3 tools/chapter.py
luau tests/chapter.luau
luau tests/throw088.luau
for f in src/*.luau tests/*.luau build/Enamel.luau build/Strip*.luau; do luau-compile "$f" >/dev/null; done
luau tests/duel.luau
luau tests/routes.luau
luau tests/balance.luau
luau tests/duel06.luau
python3 tests/global07.py
luau build/global07.luau
python3 tools/package088.py
rojo build -o build/inspect.rbxlx
python3 tests/check_place.py
python3 tests/release088.py
luau tests/aim081.luau
python3 tests/asset.py
python3 tests/visual083.py
python3 tests/forge084.py
python3 tests/armory085.py
python3 tests/deck086.py
python3 tests/support087.py
luau tests/arsenal.luau
python3 tests/smoke.py
luau build/show.luau
luau build/skin083.luau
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
