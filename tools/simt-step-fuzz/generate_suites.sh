#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

OUT_ROOT="${OUT_ROOT:-$ROOT_DIR}"
FUZZER_BIN="${FUZZER_BIN:-$ROOT_DIR/build/tools/simt-step-fuzz/simt-step-fuzz}"
COUNT="${COUNT:-10000}"

usage() {
  cat <<'EOF'
Usage:
  generate_suites.sh [suite ...]

Regenerates the standard fuzz suites that run_msl_multi_suite.sh and
run_glsl_amber_multi_suite.sh read by default:
  fuzz-tests_uniform
  fuzz-tests-switch-subgroup
  fuzz-tests-switch-no-subgroup

With no arguments, generates all three. A suite directory must not exist yet,
because generate_tests.py appends to manifest.jsonl.

Environment:
  OUT_ROOT    Directory that receives the suite directories (default: <repo>)
  FUZZER_BIN  Path to simt-step-fuzz (default: <repo>/build/tools/simt-step-fuzz/simt-step-fuzz)
  COUNT       Tests per suite (default: 10000)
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
  if [[ -e "$OUT_ROOT/$suite" ]]; then
    echo "error: $OUT_ROOT/$suite already exists; remove it first" >&2
    exit 1
  fi
done

for suite in "${SUITES[@]}"; do
  read -r -a profile_args <<< "$(suite_args "$suite")"
  echo "generating $suite ($COUNT tests)"
  # The recorded suites accepted every seed in [0, COUNT). Capping attempts at
  # COUNT makes a rejected seed an error: the generator or the oracle changed.
  python3 "$ROOT_DIR/tools/simt-step-fuzz/generate_tests.py" \
    --fuzzer "$FUZZER_BIN" \
    --out-dir "$OUT_ROOT/$suite" \
    --count "$COUNT" \
    --max-attempts "$COUNT" \
    --lanes 4 \
    --subgroup-width 8 \
    --trials 3 \
    --schedule-seed 1 \
    "${profile_args[@]}"
done
