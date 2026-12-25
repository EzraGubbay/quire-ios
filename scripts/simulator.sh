#!/usr/bin/env bash
# Create (or reuse) the pinned test simulator and print its UDID on stdout. Used by CI and `make`.
#   scripts/simulator.sh            → create/reuse "Quire Test iPhone", print UDID
#   scripts/simulator.sh --delete   → delete that device
# Pins (override with env): SIM_DEVICE_TYPE (default "iPhone 16"), SIM_RUNTIME (default: newest installed iOS
# runtime, e.g. com.apple.CoreSimulator.SimRuntime.iOS-18-3). Snapshot tests (iE2-S4) will pin SIM_RUNTIME.
set -euo pipefail

NAME="${SIM_NAME:-Quire Test iPhone}"
DEVICE_TYPE="${SIM_DEVICE_TYPE:-iPhone 16}"

existing() {
  xcrun simctl list devices -j | /usr/bin/python3 -c '
import json, sys
name = sys.argv[1]
for runtime, devices in json.load(sys.stdin)["devices"].items():
    for d in devices:
        if d["name"] == name and d.get("isAvailable", True):
            print(d["udid"])
' "$NAME"
}

if [ "${1:-}" = "--delete" ]; then
  for udid in $(existing); do xcrun simctl delete "$udid"; echo "deleted $udid" >&2; done
  exit 0
fi

udid="$(existing | head -1)"
if [ -z "$udid" ]; then
  runtime="${SIM_RUNTIME:-}"
  if [ -z "$runtime" ]; then
    runtime="$(xcrun simctl list runtimes -j | /usr/bin/python3 -c '
import json, sys
rs = [r for r in json.load(sys.stdin)["runtimes"] if r.get("platform") == "iOS" and r.get("isAvailable")]
rs.sort(key=lambda r: [int(p) for p in r["version"].split(".")])
print(rs[-1]["identifier"] if rs else "")
')"
  fi
  [ -n "$runtime" ] || { echo "no available iOS simulator runtime" >&2; exit 1; }
  udid="$(xcrun simctl create "$NAME" "$DEVICE_TYPE" "$runtime")"
  echo "created $NAME ($DEVICE_TYPE, $runtime): $udid" >&2
fi
echo "$udid"
