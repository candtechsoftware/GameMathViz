#!/bin/bash

set -e

RUN_AFTER_BUILD=false
BUILD_FLAGS=""

for arg in "$@"; do
    case "$arg" in
        -release)
            BUILD_FLAGS="-o:speed"
            ;;
        -run)
            RUN_AFTER_BUILD=true
            ;;
        *)
            echo "Usage: ./build.sh [-release] [-run]"
            exit 1
            ;;
    esac
done

mkdir -p build

odin build src $BUILD_FLAGS -out:build/app

if [ "$RUN_AFTER_BUILD" = true ]; then
    ./build/app
fi
