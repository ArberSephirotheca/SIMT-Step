#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

OUT_ROOT="${OUT_ROOT:-$ROOT_DIR}"
FUZZER_BIN="${FUZZER_BIN:-$ROOT_DIR/build/tools/simt-step-fuzz/simt-step-fuzz}"
COUNT="${COUNT:-10000}"
SUBGROUP_WIDTH="${SUBGROUP_WIDTH:-32}"

usage() {
  cat <<'EOF'
Usage:
  generate_suites.sh [suite ...]

Generates the standard fuzz suites for one subgroup width W:
  fuzz-tests_uniform
  fuzz-tests-switch-subgroup
  fuzz-tests-switch-no-subgroup

Each test launches one complete warp of W threads, so use the W of the device
under test. The suite directories get the suffix -w<W>. With no arguments,
generates all three suites. A suite directory must not exist yet, because
generate_tests.py appends to manifest.jsonl.

Environment:
  SUBGROUP_WIDTH  Subgroup width W, 1 to 64 (default: 32)
  OUT_ROOT        Directory that receives the suite directories (default: <repo>)
  FUZZER_BIN      Path to simt-step-fuzz (default: <repo>/build/tools/simt-step-fuzz/simt-step-fuzz)
  COUNT           Tests per suite (default: 10000)
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

SUITES=()
if [[ "$#" -gt 0 ]]; then
  SUITES=("$@")
else
  SUITES=(
    fuzz-tests_uniform
    fuzz-tests-switch-subgroup
    fuzz-tests-switch-no-subgroup
  )
fi

suite_args() {
  case "$1" in
    fuzz-tests_uniform) echo "--profile=aggressive --uniform-subgroup-only" ;;
    fuzz-tests-switch-subgroup) echo "--profile=aggressive-switch" ;;
    fuzz-tests-switch-no-subgroup) echo "--profile=aggressive" ;;
    *) return 1 ;;
  esac
}

for suite in "${SUITES[@]}"; do
  if ! suite_args "$suite" > /dev/null; then
    echo "error: unknown suite: $suite" >&2
    exit 1
  fi
  out_dir="$OUT_ROOT/$suite-w$SUBGROUP_WIDTH"
  if [[ -e "$out_dir" ]]; then
    echo "error: $out_dir already exists; remove it first" >&2
    exit 1
  fi
done

for suite in "${SUITES[@]}"; do
  read -r -a profile_args <<< "$(suite_args "$suite")"
  echo "generating $suite-w$SUBGROUP_WIDTH ($COUNT tests)"
  # The recorded suites accepted every seed in [0, COUNT). Capping attempts at
  # COUNT makes a rejected seed an error: the generator or the oracle changed.
  python3 "$ROOT_DIR/tools/simt-step-fuzz/generate_tests.py" \
    --fuzzer "$FUZZER_BIN" \
    --out-dir "$OUT_ROOT/$suite-w$SUBGROUP_WIDTH" \
    --count "$COUNT" \
    --max-attempts "$COUNT" \
    --lanes "$SUBGROUP_WIDTH" \
    --subgroup-width "$SUBGROUP_WIDTH" \
    --trials 3 \
    --schedule-seed 1 \
    "${profile_args[@]}"
done
