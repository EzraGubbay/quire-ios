#!/usr/bin/env python3
"""Fail unless the package versions Xcode resolved equal the committed pins.

Usage: scripts/ci/check-pins.py <xcodebuild -resolvePackageDependencies output> <committed Package.resolved>
The pins are the workspace file Quire.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved, written
by the CI Xcode (.xcode-version): different Xcode versions resolve the same manifests differently and disagree on
the file's originHash, so CI checks xcodebuild's "Resolved source packages" output against the pins instead of
relying on -onlyUsePackageVersionsFromResolvedFile.
"""
import json
import pathlib
import re
import sys


def norm(url: str) -> str:
    url = url.strip().lower().rstrip("/")
    return url[:-4] if url.endswith(".git") else url


pins = json.loads(pathlib.Path(sys.argv[2]).read_text())["pins"]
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
    print("Re-pin: commit the 'package-resolved' artifact of this run as the workspace Package.resolved.")
    sys.exit(1)
print(f"Xcode resolved exactly the {len(want)} pinned packages.")
