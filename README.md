# SIMT-Step

SIMT-Step is a semantics framework + MLIR dialect for exploring SIMT control-flow and subgroup semantics.

## Build

Clone with `git clone --filter=blob:none` to skip about 900 MiB of old
generated files in the history. See `docs/BUILD.md` for the full instructions.

## Design Notes

- `Design.md` states the execution model and the interpreter's semantic rules.
- `docs/README.md` lists each document and whether it is a reference, a guide,
  a plan, or a historical note.
- `AGENTS.md` holds the rules for contributors and coding agents.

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
