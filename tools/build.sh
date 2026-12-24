#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist build
python3 tools/foundry.py
for f in src/*.luau tests/*.luau; do luau-compile "$f" >/dev/null; done
luau tests/duel.luau
luau tests/routes.luau
rojo build -o dist/IronPit-v0.2.rbxl
rojo build -o build/inspect.rbxlx
python3 tests/check_place.py
python3 tests/smoke.py
luau build/mock.luau
python3 tests/finish.py
luau build/finish_test.luau
