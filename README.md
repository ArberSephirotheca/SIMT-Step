# SIMT-Step

SIMT-Step is a semantics framework + MLIR dialect for exploring SIMT control-flow and subgroup semantics.

## Build

See `docs/BUILD.md` for the full instructions.

## Design Notes

- `docs/LEAN_DRF_FORMALIZATION.md` describes the planned DRF-style formalization
  for subgroup control-flow semantics.
- `docs/MMA_IMPLEMENTATION_CHECKLIST.md` is the ordered handoff checklist for
  adding subgroup MMA support to the SIMT-Step dialect and interpreter.

## Fuzzing + CUDA regression workflow

See `docs/fuzzing.md` for the full option guide. Typical loop:

```sh
# 1) Generate deterministic MLIR (+ optional YAML init buffers).
#    See docs/fuzzing.md for a full option guide (e.g. complex helpers, nested non-uniform helper calls, post-switch helper-call switches).
python3 tools/simt-step-fuzz/generate_tests.py \
  --out-dir fuzz-tests \
  --count 100 \
  --lanes 64 \
  --subgroup-width 32 \
  --trials 3 \
  --schedule-seed 1 \
  --predicate-buffer \
  --collective-cf

# 2) Turn the MLIR corpus into CUDA test scripts.
python3 tools/simt-cuda-test/generate_cuda_tests.py \
  --mlir-dir fuzz-tests \
  --out-dir cuda-tests

# 3) Run the CUDA scripts on GPU and emit a CSV report (needs the CUDA toolkit).
cmake -S . -B build -DSIMT_STEP_BUILD_CUDA_TEST=ON
cmake --build build -j --target simt-cuda-test
build/tools/simt-cuda-test/simt-cuda-test \
  --batch cuda-tests \
  --arch sm_80 \
  --report cuda-report.csv
```
