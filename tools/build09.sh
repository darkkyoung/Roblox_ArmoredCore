#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist build
export PATH="$PWD/bin:$PATH"
export OPENBLAS_NUM_THREADS=1
python3 tools/surface09.py
blender -b -t 6 --python-exit-code 1 -P tools/arenas09.py -- "$@"
python3 tools/package09.py
python3 tests/release09.py
python3 tests/global07.py
if command -v luau-compile >/dev/null 2>&1; then
    for f in src/*.luau build/Arena*.luau build/Field_*.luau build/PBR*.luau; do
        luau-compile "$f" >/dev/null
    done
fi
if command -v luau >/dev/null 2>&1; then
    for f in tests/{duel,arsenal,balance,aim081,duel06,throw088,chapter,arena09}.luau build/{global07,Field09,Screen09}.luau; do
        luau "$f"
    done
else
    echo 'Luau CLI not installed. Only Python checks have run.'
fi
