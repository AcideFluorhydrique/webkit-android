#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
#
# Downloads the source of everything build_webkit.sh builds, without building,
# to scan it: Cerbero in $WORK/cerbero, the rest in $WORK/sources.
set -euo pipefail

# shellcheck source=versions.env
. "$(dirname "$0")/versions.env"
: "${WORK:?set WORK to the directory to download to}"

mkdir -p "$WORK"
git init -q "$WORK/cerbero"
git -C "$WORK/cerbero" fetch -q --depth 1 https://github.com/Igalia/wpe-android-cerbero.git "$CERBERO_COMMIT"
git -C "$WORK/cerbero" checkout -q FETCH_HEAD
cat > "$WORK/local.cbc" <<CBC
home_dir = "$WORK/cerbero-home"
local_sources = "$WORK/sources"
CBC

cd "$WORK/cerbero"
cerbero() { ./cerbero-uninstalled -t -c "$WORK/local.cbc" -c config/cross-android-arm64.cbc "$@"; }
cerbero fetch-bootstrap --system no --toolchains no --build-tools yes
# --deps: also the recipes that only other recipes need.
cerbero fetch-package --deps wpewebkit
