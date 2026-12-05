#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

FUZZER_BIN="${FUZZER_BIN:-$ROOT_DIR/build/tools/simt-step-fuzz/simt-step-fuzz}"
DIGESTS="$ROOT_DIR/tools/simt-step-fuzz/suites.sha256"
COUNT=50

usage() {
  cat <<'EOF'
Usage:
  check_suites.sh [--update]

Regenerates the first 50 tests of each standard suite and compares their
digests with tools/simt-step-fuzz/suites.sha256. A mismatch means the
generator or the oracle changed what generate_suites.sh produces.

  --update    Rewrite suites.sha256 from the current generator.

Environment:
  FUZZER_BIN  Path to simt-step-fuzz (default: <repo>/build/tools/simt-step-fuzz/simt-step-fuzz)
EOF
}

update=0
case "${1:-}" in
  "") ;;
  --update) update=1 ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 1 ;;
esac

# The generator draws through std::uniform_*_distribution, whose output
# differs between standard libraries. The digests are for libc++ (macOS).
if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "error: suites.sha256 holds libc++ (macOS) digests; this platform generates different suites" >&2
  exit 1
fi

digest() {
  python3 - "$1" <<'EOF'
import hashlib
import pathlib
import sys

h = hashlib.sha256()
for path in sorted(pathlib.Path(sys.argv[1]).iterdir()):
    h.update(path.name.encode() + b"\0" + path.read_bytes())
print(h.hexdigest())
EOF
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

OUT_ROOT="$tmp" FUZZER_BIN="$FUZZER_BIN" COUNT="$COUNT" \
  "$ROOT_DIR/tools/simt-step-fuzz/generate_suites.sh" > /dev/null

suites=(fuzz-tests_uniform fuzz-tests-switch-subgroup fuzz-tests-switch-no-subgroup)

if [[ "$update" -eq 1 ]]; then
  {
    echo "# SHA-256 of the first $COUNT tests of each standard suite."
    echo "# Regenerate with tools/simt-step-fuzz/check_suites.sh --update."
    for suite in "${suites[@]}"; do
      echo "$(digest "$tmp/$suite")  $suite"
    done
  } > "$DIGESTS"
  echo "updated $DIGESTS"
  exit 0
fi

status=0
while read -r expected suite; do
  [[ "$expected" == \#* ]] && continue
  actual="$(digest "$tmp/$suite")"
  if [[ "$actual" == "$expected" ]]; then
    echo "unchanged: $suite"
  else
    echo "changed: $suite (expected $expected, got $actual)"
    status=1
  fi
done < "$DIGESTS"
exit "$status"
