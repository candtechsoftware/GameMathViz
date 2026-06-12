#!/bin/bash

set -e

OUT_DIR="docs"
ODIN_PATH="$(dirname "$(which odin)")"

mkdir -p "$OUT_DIR"

odin build src -target:js_wasm32 -build-mode:obj \
    -define:RAYLIB_WASM_LIB=env.o \
    -out:"$OUT_DIR/game.wasm.o"

cp "$ODIN_PATH/core/sys/wasm/js/odin.js" "$OUT_DIR/odin.js"

emcc -o "$OUT_DIR/index.html" \
    "$OUT_DIR/game.wasm.o" \
    clay-odin/wasm/clay.o \
    "$ODIN_PATH/vendor/raylib/wasm/libraylib.a" \
    -sUSE_GLFW=3 \
    -sWASM_BIGINT \
    -sALLOW_MEMORY_GROWTH=1 \
    -sWARN_ON_UNDEFINED_SYMBOLS=0 \
    -sEXPORTED_RUNTIME_METHODS=HEAPF32 \
    --preload-file assets/JetBrainsMono-Regular.ttf \
    --shell-file web/index_template.html

rm -f "$OUT_DIR/game.wasm.o"
touch "$OUT_DIR/.nojekyll"

echo "built $OUT_DIR/index.html"
