#!/usr/bin/env python3
"""Fail unless the package versions Xcode resolved equal the pins in Packages/QuireKit/Package.resolved.

Usage: xcodebuild -resolvePackageDependencies ... | tee resolve.log; scripts/ci/check-pins.py resolve.log
Xcode versions disagree on the resolved file's originHash, so CI cannot use -onlyUsePackageVersionsFromResolvedFile
across Xcode versions; this check enforces the same guarantee from xcodebuild's "Resolved source packages" output.
"""
import json
import pathlib
import re
import sys


def norm(url: str) -> str:
    url = url.strip().lower().rstrip("/")
    return url[:-4] if url.endswith(".git") else url


root = pathlib.Path(__file__).resolve().parents[2]
pins = json.loads((root / "Packages/QuireKit/Package.resolved").read_text())["pins"]
want = {norm(p["location"]): p["state"].get("version") or p["state"]["revision"] for p in pins}

got = {}
for line in pathlib.Path(sys.argv[1]).read_text().splitlines():
    m = re.match(r"^\s+[^:]+: (https?://\S+) @ (\S+)\s*$", line)
    if m:
        got[norm(m.group(1))] = m.group(2)

problems = [f"{url}: pinned {v}, Xcode resolved {got.get(url, 'nothing')}" for url, v in want.items() if got.get(url) != v]
problems += [f"{url}: resolved {v} but not pinned" for url, v in got.items() if url not in want]
if not got:
    problems.append("no resolved packages found in the xcodebuild output")
for p in problems:
    print(f"::error::{p}")
if problems:
    print("Re-resolve (swift package resolve in Packages/QuireKit), run 'make project' and commit.")
    sys.exit(1)
print(f"Xcode resolved exactly the {len(want)} pinned packages.")
