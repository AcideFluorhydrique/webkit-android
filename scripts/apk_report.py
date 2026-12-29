#!/usr/bin/env python3
# SPDX-License-Identifier: LGPL-2.1-or-later
"""List the native libraries in APKs as Markdown, for size and license review."""

import sys
import zipfile
from pathlib import Path

MIB = 1024 * 1024


def main():
    if len(sys.argv) < 2:
        raise SystemExit("usage: apk_report.py APK...")
    for apk in map(Path, sys.argv[1:]):
        with zipfile.ZipFile(apk) as archive:
            libs = [i for i in archive.infolist() if i.filename.endswith(".so")]
        if not any("WPEWebKit" in i.filename for i in libs):
            raise SystemExit(f"{apk}: libWPEWebKit is missing")
        libs.sort(key=lambda i: i.file_size, reverse=True)
        print(f"### {apk.name}: {apk.stat().st_size / MIB:.1f} MiB\n")
        print(f"{len(libs)} native libraries\n")
        print("| Library | Unpacked MiB |\n|---|---:|")
        for lib in libs:
            print(f"| `{lib.filename}` | {lib.file_size / MIB:.2f} |")
        print()


if __name__ == "__main__":
    main()
