#!/bin/sh

set -e

NDKPKG="$HOME/github.com/ndk-pkg/ndk-pkg"

cd formula

for f in *.yml
do
    [ -L "$f" ] && continue

    BSYSTEM="$("$NDKPKG" info "${f%.yml}" bsystem)"
    BINBSTD="$(sed -n '/^binbstd: /p' "$f" | cut -c10-)"

    if [ -z "$BSYSTEM" ] && [ "$BINBSTD" = 1 ] ; then
        printf '%s\n' "$f"
    fi
done
