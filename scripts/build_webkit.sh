#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
#
# Builds WPE WebKit and its dependencies from source with Cerbero, for $ARCH:
# arm64, which is the default, or x86_64, for the emulator.
#
# Usage: build_webkit.sh source|fetch|deps|webkit|package
#   source    only Cerbero itself, with our patches; the others do this too
#   fetch     optional: every source the next steps need, trying again when a
#             download fails
#   deps      the NDK, the build tools and everything WebKit links with
#   webkit    WebKit itself
#   package   what is left, and the two archives bootstrap.py --packages takes
#
# Run them in this order, as a normal user on Debian trixie with the packages
# in debian-packages.txt. Everything goes under $WORK; keep its path the same
# between the steps, as Cerbero's prefix has it built in.
#
# ANDROID_NDK, if set, is an NDK r29 to use instead of letting Cerbero download it.
# USE_CCACHE=False builds without ccache.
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
use_ccache = ${USE_CCACHE:-True}
num_of_cpus = ${JOBS:-$(nproc)}
# ftpmirror.gnu.org can send us to a mirror that is down, and GStreamer's mirror
# does not have everything. Cerbero checks the sha256 wherever a file is from.
extra_mirrors = ["https://ftp.gnu.org/gnu", "https://ftp.gnu.org/gnu/gettext"]
CBC
    if [ -n "${ANDROID_NDK:-}" ]; then
        echo "toolchain_prefix = \"$ANDROID_NDK\"" >> "$WORK/local.cbc"
    fi
}

setup
case "${1:-}" in
    source)
        exit
        ;;
    fetch)
        for attempt in 1 2 3 4; do
            if cerbero fetch-bootstrap --system no --toolchains no --build-tools yes &&
                cerbero fetch-package --deps wpewebkit; then
                break
            fi
            [ "$attempt" -lt 4 ] || exit 1
            echo "A download failed; trying again"
            sleep $((attempt * 30))
        done
        ;;
    deps)
        toolchains=yes
        [ -z "${ANDROID_NDK:-}" ] || toolchains=no
        cerbero bootstrap -y --system no --toolchains "$toolchains" --build-tools yes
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
        echo "usage: $0 source|fetch|deps|webkit|package" >&2
        exit 2
        ;;
esac
[ "${USE_CCACHE:-True}" != True ] || ccache --show-stats || true
