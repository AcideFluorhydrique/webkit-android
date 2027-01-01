#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
#
# Builds the browser for F-Droid: what the recipe in fdroid/metadata calls.
#
# Usage: fdroid/build.sh prebuild|build arm64|x86_64
#   prebuild   wpe-android and Cerbero at the commits in scripts/versions.env,
#              with our patches. fdroidserver scans the tree after it.
#   build      WebKit and its dependencies from source, then the APK, unsigned:
#              fdroid-out/webkit-<arch>-unsigned.apk
#
# ANDROID_NDK is the NDK (fdroidserver's $$NDK$$). JOBS is how many compilers
# run at once: one per CPU, but at most one per 2 GB of RAM, unless set.
set -euo pipefail

usage() { echo "usage: $0 prebuild|build arm64|x86_64" >&2; exit 2; }
[ $# = 2 ] || usage
case "$2" in
    arm64) abi=arm64-v8a ;;
    x86_64) abi=x86_64 ;;
    *) usage ;;
esac

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
# shellcheck source=../scripts/versions.env
. scripts/versions.env
# shellcheck source=release.txt
. fdroid/release.txt
: "${ANDROID_NDK:?set ANDROID_NDK to the NDK}"

if [ -z "${JOBS:-}" ]; then
    JOBS=$(nproc)
    by_memory=$(awk '/^MemTotal:/ { print int($2 / 2000000) }' /proc/meminfo)
    [ "$by_memory" -ge 1 ] || by_memory=1
    [ "$JOBS" -le "$by_memory" ] || JOBS=$by_memory
fi
export WORK=$root/work ARCH=$2 ANDROID_NDK JOBS USE_CCACHE=False

prebuild() {
    rm -rf wpe-android work
    git init -q wpe-android
    git -C wpe-android fetch -q --depth 1 https://github.com/Igalia/wpe-android.git "$WPE_ANDROID_COMMIT"
    git -C wpe-android checkout -q FETCH_HEAD
    python3 scripts/prepare.py wpe-android --fdroid --abi "$abi" \
        --version-name "$versionName" --version-code "$versionCode"
    # As the top of a checkout, its Gradle build installs a pre-commit hook
    # and the formatters for it, with pip.
    rm -rf wpe-android/.git

    scripts/build_webkit.sh source
    # sed.exe and its DLLs, for building on Windows.
    rm -r work/cerbero/data/ndk-build/tools/windows
}

build() {
    echo "== $JOBS jobs"
    grep '^Pkg.Revision = 29\.' "$ANDROID_NDK/source.properties"
    for step in fetch deps webkit package; do
        echo "== WebKit: $step, $(date -u +%T)"
        scripts/build_webkit.sh "$step"
    done

    echo "== APK, $(date -u +%T)"
    cd wpe-android
    python3 tools/scripts/bootstrap.py -a "$ARCH" --packages "$WORK/packages"
    gradle --no-daemon :tools:minibrowser:assembleRelease
    cd ..
    mkdir -p fdroid-out
    cp "wpe-android/tools/minibrowser/build/outputs/apk/release/minibrowser-$abi-release-unsigned.apk" \
        "fdroid-out/webkit-$ARCH-unsigned.apk"
    python3 wpe-android/tools/scripts/check-16kb-alignment.py "fdroid-out/webkit-$ARCH-unsigned.apk"
}

case "$1" in
    prebuild) prebuild ;;
    build) build ;;
    *) usage ;;
esac
