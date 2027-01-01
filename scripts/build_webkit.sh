#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
#
# Builds WPE WebKit and its dependencies from source with Cerbero, for $ARCH:
# arm64, which is the default, or x86_64, for the emulator.
#
# Usage: build_webkit.sh deps|webkit|package
#   deps      the NDK, the build tools and everything WebKit links with
#   webkit    WebKit itself
#   package   what is left, and the two archives bootstrap.py --packages takes
#
# Run them in this order, as a normal user on Debian trixie with the packages
# in debian-packages.txt. Everything goes under $WORK; keep its path the same
# between the steps, as Cerbero's prefix has it built in.
#
# DEADLINE (seconds since the epoch) stops a step in time: it then exits with
# 75, and running it again continues from what ccache has.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=versions.env
. "$here/versions.env"

: "${WORK:?set WORK to the directory to build in}"
export CCACHE_DIR=${CCACHE_DIR:-$WORK/ccache}
export CCACHE_MAXSIZE=${CCACHE_MAXSIZE:-6G}
# The compiler is unpacked again in a new workspace, so its time means nothing.
export CCACHE_COMPILERCHECK=content

cerbero_dir=$WORK/cerbero
case "${ARCH:=arm64}" in
    arm64 | x86_64) config=config/cross-android-${ARCH/_/-}.cbc ;;
    *) echo "unknown ARCH $ARCH" >&2; exit 2 ;;
esac

cerbero() {
    local rc=0 limit=0
    if [ -n "${DEADLINE:-}" ]; then
        limit=$((DEADLINE - $(date +%s)))
        [ "$limit" -gt 0 ] || exit 75
    fi
    (cd "$cerbero_dir" && timeout --signal=INT --kill-after=60 "$limit" \
        ./cerbero-uninstalled -t -c "$WORK/local.cbc" -c "$config" "$@") || rc=$?
    # 124: timeout stopped it, 137: it had to be killed.
    if [ "$rc" = 124 ] || { [ "$rc" = 137 ] && [ -n "${DEADLINE:-}" ] && [ "$(date +%s)" -ge "$DEADLINE" ]; }; then
        echo "stopped at the deadline"
        exit 75
    fi
    return "$rc"
}

setup() {
    mkdir -p "$WORK" "$CCACHE_DIR"
    if [ ! -d "$cerbero_dir/.git" ]; then
        git init -q "$cerbero_dir"
        git -C "$cerbero_dir" fetch -q --depth 1 https://github.com/Igalia/wpe-android-cerbero.git "$CERBERO_COMMIT"
        git -C "$cerbero_dir" checkout -q FETCH_HEAD
        for patch in "$here"/../cerbero-patches/*.patch; do
            [ -e "$patch" ] || continue
            echo "Applying ${patch##*/}"
            git -C "$cerbero_dir" apply "$patch"
        done
    fi
    cat > "$WORK/local.cbc" <<CBC
home_dir = "$WORK/cerbero-home"
local_sources = "$WORK/sources"
use_ccache = True
num_of_cpus = $(nproc)
CBC
}

setup
case "${1:-}" in
    deps)
        cerbero bootstrap -y --system no --toolchains yes --build-tools yes
        cerbero build-deps wpewebkit
        ;;
    webkit)
        cerbero build wpewebkit
        ;;
    package)
        mkdir -p "$WORK/packages"
        cerbero package -f -o "$WORK/packages" wpewebkit
        ls -l "$WORK/packages"
        ;;
    *)
        echo "usage: $0 deps|webkit|package" >&2
        exit 2
        ;;
esac
ccache --show-stats || true
