#!/usr/bin/env python3
# SPDX-License-Identifier: LGPL-2.1-or-later
"""Run fdroidserver's source scanner over unpacked sources.

Usage: fdroid_scan.py DIR OUT

Each directory in DIR is one component. Writes OUT/findings.tsv (component,
level, message, path, bytes) and OUT/summary.md.
"""

import argparse
import collections
import logging
import os
import re
from pathlib import Path

from fdroidserver import common, metadata, scanner

FOUND = re.compile(r"^Found (.+?) at .+$")
TEST = re.compile(r"(^|/)([^/]*tests?|testdata|testing|test-?suites?|fuzz(ing|ers?)?|examples?|samples?|demos?|docs?"
                  r"|PerformanceTests|LayoutTests|JSTests|Websites|corpora)(/|$)", re.IGNORECASE)


def scan(path):
    os.chdir(path)
    store = scanner.MessageStore()
    scanner.scan_source(str(path), build=metadata.Build(), json_per_build=store)
    for level in ("errors", "warnings"):
        for message, found in getattr(store, level):
            match = FOUND.match(message)
            found = os.path.normpath(found)
            size = os.lstat(found).st_size if os.path.lexists(found) else 0
            yield level, match[1] if match else message, found, size


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    logging.getLogger().setLevel(logging.ERROR)
    common.options = argparse.Namespace(json=True, verbose=False)

    rows = []
    components = sorted(p for p in args.sources.resolve().iterdir() if p.is_dir())
    for component in components:
        rows += [(component.name, *row) for row in scan(component)]

    with open(out / "findings.tsv", "w", encoding="utf-8") as f:
        f.write("component\tlevel\tkind\tpath\tbytes\n")
        for row in rows:
            f.write("\t".join(map(str, row)) + "\n")

    def table(selected):
        kinds = collections.defaultdict(collections.Counter)
        for component, level, kind, path, size in selected:
            kinds[component][kind] += 1
        yield "| Component | Findings | Kinds |\n|---|---:|---|"
        for component, counter in sorted(kinds.items(), key=lambda item: -item[1].total()):
            detail = ", ".join(f"{kind} {n}" for kind, n in counter.most_common(5)).replace("|", "\\|")
            yield f"| {component} | {counter.total()} | {detail} |"

    tests = [row for row in rows if TEST.search(row[3])]
    others = [row for row in rows if not TEST.search(row[3])]
    summary = [f"## F-Droid scanner: {len(rows)} findings in {len(components)} components", "",
               f"### Not in tests, examples or documentation: {len(others)}", "", *table(others), "",
               f"### In tests, examples or documentation: {len(tests)}", "", *table(tests), ""]
    (out / "summary.md").write_text("\n".join(summary), encoding="utf-8")
    print("\n".join(summary))


if __name__ == "__main__":
    main()
