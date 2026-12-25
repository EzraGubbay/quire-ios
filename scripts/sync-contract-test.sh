#!/usr/bin/env bash
# Offline self-test for scripts/sync-contract.sh (uses file:// as the source). Run by CI (contract-drift).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
COMMIT=0123456789abcdef0123456789abcdef01234567

src="$tmp/src"; dest="$tmp/dest"; spec="$tmp/spec.yaml"
mkdir -p "$src" "$dest/mobile-v1"
printf 'openapi: 3.1.0\n' > "$spec"
printf '{"a":1}\n' > "$src/a.json"
printf '{"t":"x"}\n{"t":"y"}\n' > "$src/b.ndjson"
write_index() {
  jq -n --arg a "$(sha "$src/a.json")" --arg b "$(sha "$src/b.ndjson")" --arg s "$(sha "$spec")" \
    '{contractVersion:"1.0.0",files:{"a.json":$a,"b.ndjson":$b},generatedFrom:$s}' > "$src/INDEX.json"
}
write_index
echo stale > "$dest/mobile-v1/old.json"
echo different > "$dest/mobile-v1/a.json"

run() {
  SYNC_CONTRACT_BASE_URL="file://$src" SYNC_CONTRACT_SPEC_URL="file://$spec" SYNC_CONTRACT_DEST="$dest" \
    bash "$HERE/sync-contract.sh" "$COMMIT"
}

# Happy path.
run > "$tmp/run.log" || fail "happy path exited non-zero"
[ "$(ls -A "$dest/mobile-v1" | sort | tr '\n' ' ')" = "INDEX.json a.json b.ndjson " ] || fail "file set is wrong"
for f in INDEX.json a.json b.ndjson; do cmp "$src/$f" "$dest/mobile-v1/$f" || fail "$f is not byte-equal"; done
cmp "$spec" "$dest/mobile-v1.openapi.yaml" || fail "OpenAPI spec is not byte-equal"
[ "$(cat "$dest/CONTRACT_SHA")" = "$(sha "$src/INDEX.json")" ] || fail "CONTRACT_SHA is wrong"
[ "$(cat "$dest/CONTRACT_SOURCE")" = "EzraGubbay/quire@$COMMIT" ] || fail "CONTRACT_SOURCE is wrong"

# Tamper: a changed byte must fail and leave the destination untouched.
cp -R "$dest" "$tmp/snapshot"
printf 'x' >> "$src/a.json"
if run > /dev/null 2> "$tmp/err.log"; then fail "tampered file was accepted"; fi
grep -q "hash mismatch" "$tmp/err.log" || fail "tamper was not rejected by the hash check"
diff -r "$tmp/snapshot" "$dest" > /dev/null || fail "destination changed after a failed sync"
printf '{"a":1}\n' > "$src/a.json"

# OpenAPI spec that does not hash to generatedFrom must fail and leave the destination untouched.
printf 'openapi: 3.1.1\n' > "$spec"
if run > /dev/null 2> "$tmp/err.log"; then fail "mismatched OpenAPI spec was accepted"; fi
grep -q "OpenAPI hash mismatch" "$tmp/err.log" || fail "spec mismatch was not rejected by the generatedFrom check"
diff -r "$tmp/snapshot" "$dest" > /dev/null || fail "destination changed after a spec-mismatch failure"
printf 'openapi: 3.1.0\n' > "$spec"

# Unsafe name: path traversal in INDEX must fail.
# The traversal target exists and has a valid hash, so only the name guard can reject it.
printf '{"x":1}\n' > "$tmp/x.json"
jq -n --arg h "$(sha "$tmp/x.json")" --arg s "$(sha "$spec")" \
  '{contractVersion:"1.0.0",files:{"../x.json":$h},generatedFrom:$s}' > "$src/INDEX.json"
if run > /dev/null 2> "$tmp/err.log"; then fail "unsafe file name was accepted"; fi
grep -q "unsafe file name" "$tmp/err.log" || fail "unsafe name was not rejected by the name guard"
diff -r "$tmp/snapshot" "$dest" > /dev/null || fail "destination changed after an unsafe-name failure"

# Empty DEST: every file is reported as added.
write_index
dest="$tmp/dest2"
run > "$tmp/run2.log" || fail "empty-dest sync exited non-zero"
grep -q "^added:   a.json" "$tmp/run2.log" || fail "a.json not reported as added from an empty dest"
grep -q "^added:   b.ndjson" "$tmp/run2.log" || fail "b.ndjson not reported as added from an empty dest"

echo "sync-contract self-test: OK"
