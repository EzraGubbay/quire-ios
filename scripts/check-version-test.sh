#!/usr/bin/env bash
# Offline self-test for scripts/check-version.sh. Run by CI (release workflow) and locally.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
printf '// comment\nMARKETING_VERSION = 1.2.3\nCURRENT_PROJECT_VERSION = 7\n' > "$tmp/Version.xcconfig"
run() { CHECK_VERSION_XCCONFIG="$tmp/Version.xcconfig" CHECK_VERSION_SKIP_ANCESTRY=1 bash "$HERE/check-version.sh" "$1"; }
run v1.2.3 >/dev/null || fail "v1.2.3 rejected"
run v1.2.3-rc2 >/dev/null || fail "v1.2.3-rc2 rejected"
for bad in v1.2.4 1.2.3 v1.2 v1.2.3-beta v1.2.3rc1; do
  if run "$bad" >/dev/null 2>&1; then fail "$bad accepted"; fi
done
echo "check-version self-test: OK"
