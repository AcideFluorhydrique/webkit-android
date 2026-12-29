#!/usr/bin/env python3
# SPDX-License-Identifier: LGPL-2.1-or-later
"""Unpack what Cerbero fetched, one directory per recipe, to scan it.

Usage: unpack_sources.py SOURCES OUT
"""

import subprocess
import sys
from pathlib import Path

ARCHIVES = (".tar.gz", ".tgz", ".tar.xz", ".tar.bz2", ".tar.zst", ".tar.lz")


def main():
    sources, out = map(Path, sys.argv[1:])
    for recipe in sorted(p for p in sources.iterdir() if p.is_dir()):
        target = out / recipe.name
        if (recipe / ".git").exists():
            # Moved, not copied: WebKit has half a million files.
            recipe.rename(target)
            subprocess.run(["rm", "-rf", str(target / ".git")], check=True)
            continue
        for archive in sorted(recipe.iterdir()):
            if archive.name.endswith(ARCHIVES):
                command = ["tar", "-xf", str(archive), "-C"]
            elif archive.suffix == ".zip":
                command = ["unzip", "-q", "-o", str(archive), "-d"]
            else:
                print(f"left alone: {archive}")
                continue
            target.mkdir(parents=True, exist_ok=True)
            subprocess.run([*command, str(target)], check=True)


if __name__ == "__main__":
    main()
