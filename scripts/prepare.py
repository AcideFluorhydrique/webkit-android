#!/usr/bin/env python3
# SPDX-License-Identifier: LGPL-2.1-or-later
"""Apply this repository's changes to a wpe-android checkout.

Applies patches/, gives MiniBrowser its own application ID and name, and builds
one architecture, arm64 unless told otherwise. Every patch must apply and every replacement must match exactly once,
so an upstream change that breaks one stops the build instead of being skipped
silently.
"""

import argparse
import subprocess
from pathlib import Path

APP_ID = "io.github.acidefluorhydrique.webkit.test"
APP_NAME = "WebKit Test"
PATCHES = Path(__file__).resolve().parent.parent / "patches"


def replace_once(path, old, new):
    text = path.read_text(encoding="utf-8")
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"{path}: expected 1 match for {old!r}, found {count}")
    path.write_text(text.replace(old, new), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="wpe-android checkout")
    parser.add_argument("--version-code", type=int, default=1)
    parser.add_argument("--version-name", help="upstream's unless given")
    parser.add_argument("--fdroid", action="store_true",
                        help="leave the APK unsigned, and build with JDK 21, as Debian trixie has no 17")
    parser.add_argument("--abi", choices=["arm64-v8a", "x86_64"], default="arm64-v8a")
    args = parser.parse_args()

    for patch in sorted(PATCHES.glob("*.patch")):
        print(f"Applying {patch.name}")
        subprocess.run(["git", "apply", "--verbose", str(patch)], cwd=args.source, check=True)

    app = args.source / "tools" / "minibrowser"
    gradle = app / "build.gradle"

    # Only the application ID changes. The namespace stays, as the code uses it.
    replace_once(gradle, "    defaultConfig {\n",
                 f'    defaultConfig {{\n        applicationId = "{APP_ID}"\n')
    replace_once(gradle, "versionCode = libs.versions.app.version.code.get().toInteger()",
                 f"versionCode = {args.version_code}")
    if args.version_name:
        replace_once(gradle, "versionName = libs.versions.app.version.name.get()",
                     f'versionName = "{args.version_name}"')
    if args.fdroid:
        replace_once(gradle, "            signingConfig signingConfigs.debug\n", "")
        for name in ("wpeview", "tools/minibrowser", "tools/mediaplayer", "tools/webdriver"):
            replace_once(args.source / name / "build.gradle", "JavaLanguageVersion.of(17)", "JavaLanguageVersion.of(21)")
    replace_once(gradle, 'include "arm64-v8a", "x86_64"', f'include "{args.abi}"')
    replace_once(app / "src/main/res/values/strings.xml",
                 '<string name="app_name">MiniBrowser</string>',
                 f'<string name="app_name">{APP_NAME}</string>')


if __name__ == "__main__":
    main()
