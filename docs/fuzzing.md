# SIMT-Step fuzzing (how to use the generators)

This repo has two layers of fuzz tooling:

1) `build/tools/simt-step-fuzz/simt-step-fuzz`: generates **one** MLIR module (seeded) and can run the CPS interpreter determinism oracle.
2) `tools/simt-step-fuzz/generate_tests.py`: searches seeds and writes a **corpus** of deterministic tests (`.mlir`), optionally with predicate-buffer initializers (`.yaml`).

## Quickstart

Build the tools:

```sh
cmake --build build -j --target simt-step-fuzz simt-step-runner
```

Generate a corpus (MLIR + YAML):

```sh
python3 tools/simt-step-fuzz/generate_tests.py \
  --out-dir fuzz-tests \
  --count 100 \
  --lanes 64 \
  --subgroup-width 32 \
  --trials 3 \
  --schedule-seed 1 \
  --predicate-buffer
```

Outputs:
- `fuzz-tests/test_XXX_seed_YYY.mlir`
- `fuzz-tests/test_XXX_seed_YYY.yaml` (only with `--predicate-buffer`)
- `fuzz-tests/manifest.jsonl` (append-only log of what was generated)

## Standard suites

Each test of the standard suites launches one complete warp: W threads for
subgroup width W. Generate the three suites for the width of each device that
you test. The suites are not tracked in git.

```sh
cmake --build build -j --target simt-step-fuzz
SUBGROUP_WIDTH=32 tools/simt-step-fuzz/generate_suites.sh
```

| Suite | Options |
| --- | --- |
| `fuzz-tests_uniform-w<W>` | `--profile=aggressive --uniform-subgroup-only` |
| `fuzz-tests-switch-subgroup-w<W>` | `--profile=aggressive-switch` |
| `fuzz-tests-switch-no-subgroup-w<W>` | `--profile=aggressive` |

`SUBGROUP_WIDTH` is 32 by default. The limit is 64, because the interpreter
that computes the expected values keeps the lanes of a warp in a 64-bit mask.
To find the width of a device, read `minSubgroupSize` and `maxSubgroupSize`
(Vulkan), `WaveLaneCountMin` and `WaveLaneCountMax` (DirectX),
`threadExecutionWidth` (Metal), or `warpSize` (CUDA and HIP). A Vulkan or
DirectX device can support more than one width: each power of two in its range.

All suites use 3 trials, schedule seed 1, and seeds 0-9999. For the widths 16,
32, and 64, every seed in that range passes the oracle, so the script caps
`--max-attempts` at the test count: a rejected seed means the generator or the
oracle changed. On an Apple M1 with a Release build, a uniform suite takes 15 to
25 minutes and each other suite 6 to 9 minutes. Seed 0 maps to seed 1 in the
pattern generator, so `test_000` and `test_001` are the same program.

The generator and the interpreter's random scheduler draw through
`include/simt-step/core/PortableRandom.h` instead of a standard distribution,
whose output the C++ standard leaves to the library. The header reproduces
libc++'s algorithms, which the suites were first generated with, so every
platform generates the same suites. The `portable_random` CTest compares the
draws with values from libc++, and `tools/simt-step-fuzz/check_suites.sh`
regenerates the first 50 tests of each suite for the widths 16, 32, and 64 and
compares them with `suites.sha256`; CI runs both on Linux.

### Loops that threads leave in different iterations

Both `aggressive` profiles set `--divergent-exit-rate=0.5`: half of the loops
get an exit that a thread takes only in its own iteration.

```c
for (int i = 0; i < 4; ++i) {
    if (i == tid % 3) {
        out[tid] = count(true);
        break;                      // or continue, or return
    }
    ...
}
```

The exit iteration is `tid % k` or comes from the predicate buffer, and half of
these loops have a constant bound. Without such an exit, threads leave a loop
only at its condition, or all together at an unconditional `break` or
`continue`.

- The two switch suites count the participants in the exit path, in the rest of
  the iteration, and after the loop.
- The uniform suite counts only at places that the complete warp reaches: after
  the loop, and after the call of a helper from which threads return early. It
  has no early return from the kernel, because the returned threads would be
  missing from every later count.

`generate_tests.py` also compares the output buffer between the schedules for
these suites (`--oracle-check-buffers`). The `divergent_exits` CTest compares the
oracle with `lockstep_reference.py`, a second implementation of the reconvergence
rule that shares no code with the interpreter.

In a loop inside another loop, the output slot of a count depends only on the
inner iteration, so a test checks the count of the last outer iteration.

The suites before these exits come from commit `0cc2cb847`: run
`generate_suites.sh` of that commit.

The suites that were tracked up to commit `e3a0aafff` have no width in their
names. Their tests launch 4 threads with subgroup width 8, which is not a
complete warp. To repeat a run that used them, extract the files from history
and use the raiser of the same commit:

```sh
git archive e3a0aafff fuzz-tests_uniform fuzz-tests-switch-subgroup fuzz-tests-switch-no-subgroup | tar -x
```

### Subgroup width on the device

`simt-step-test-raiser` reads the width W from the `simt.subgroup_width`
attribute of `@main`. A module without the attribute is an error. Each harness
makes sure that the device uses W, so a device with another width reports an
error instead of a wrong result:

| Target | Method |
| --- | --- |
| `glsl-amber`, `hlsl-amber` | `REQUIRED_SIZE W`; also `FULLY_POPULATED on` if the thread count in x is a multiple of W |
| `hlsl-directx` | `[WaveSize(W)]` on the shader |
| `msl` | compares `threadExecutionWidth` with W before the launch |
| `cuda`, `hip` | compares the warp size of device 0 with W before the launch |

`--no-sizecontrol` removes the Vulkan and DirectX requests, for a device that
does not support them. Then nothing checks the width.

### SPIR-V reconvergence mode

SPIR-V promises full maximal reconvergence only to a shader that declares the
execution mode `MaximallyReconvergesKHR`. Many shaders do not declare it, so
measure both:

- `--maximal-reconvergence` writes `[[maximally_reconverges]]` into the GLSL
  shader. The device needs `VK_KHR_shader_maximal_reconvergence`. A mismatch is
  an error of the device or its compiler.
- Without the option, the shader declares no mode. A mismatch shows only that
  the device does not give the guarantee without the mode.

Only the GLSL raiser writes the mode; the other targets reject the option.

Amber does not know the device feature yet. Apply the patch and build Amber with
its own Vulkan headers; the headers of the system can be too old:

```sh
git -C amber apply "$PWD/tools/simt-step-test-raiser/amber-maximal-reconvergence.patch"
cmake -S amber -B amber/build -DCMAKE_BUILD_TYPE=Release \
  -DVulkan_INCLUDE_DIR="$PWD/amber/third_party/vulkan-headers/include"
```

### Variables in the raised tests

`simt-step-test-raiser` declares all variables at the start of a function. On an
Apple M1 with macOS 26.5.2, the place of a declaration changes the result of a
Metal test. If the loop body declares a variable before the exit, the count in the
exit path has the correct value. If the variable is declared outside the loop,
threads that leave in different iterations are counted together: 32 instead of 8.
Earlier versions of the raiser declared each variable at its first use, which hid
these results.

## Conditional exits and loop-header collectives

The original `--break-continue-rate` chooses an unconditional loop-body
terminator at generation time. It does not generate a conditional exit where
some threads leave an iteration while other threads continue.
`--divergent-exit-rate` adds such exits to random programs, as in the
[standard suites](#loops-that-threads-leave-in-different-iterations). The opt-in
`--exit-pattern` mode generates small programs with one exit each:

| Pattern | Generated behavior |
| --- | --- |
| `break` | Count participants inside `if (iteration == target)`, then break. |
| `continue` | Continue when `iteration != target`; count the threads remaining in that iteration. |
| `return` | Count participants inside the conditional, then return from the kernel. |
| `helper-return` | Return conditionally from a helper, then count participants back in the caller. |
| `loop-header` | Count participants in the loop prepare region before testing a thread-dependent bound. |

Generate a separate corpus alongside the existing three suites:

```sh
python3 tools/simt-step-fuzz/generate_tests.py \
  --exit-pattern=random --count=100 --max-attempts=100 \
  --lanes=32 --subgroup-width=32 --out-dir=fuzz-tests-exits
```

`random` cycles through the five shapes using `seed % 5`, and randomizes the
number of exit groups and their offset. Use consecutive seeds to cover every
shape. Explicit patterns with seed zero give one thread per exit iteration:

```sh
build/tools/simt-step-fuzz/simt-step-fuzz \
  --exit-pattern=break --seed=0 --lanes=32 --subgroup-width=32 \
  --print-ir --predicate-yaml=build/exit-break.yaml
```

Each test is bounded and writes only thread-owned output slots. For `N` threads,
`arg0[0..N-1]` records the count in the exit path (or the last loop-header count),
and `arg0[N..2N-1]` records the count after the loop or helper call. The latter
must remain `-1` for the kernel-return pattern. The predicate buffer stores the
loop bound followed by one target iteration per thread; the YAML also sizes
the output buffer. For seed zero, exit counts are one, header counts decrease
as threads leave, and the post-loop/call counts include every thread in the
subgroup.

The corpus builder enables `--collective-cf`, predicate buffers, and buffer
comparison across interpreter schedules for this mode. For a direct interpreter
run, pass `--run --collective-cf --oracle-check-buffers`. The check is supplemented
by regression tests against independently calculated counts, not just agreement
between schedules. Nested void returns use `simt_step.return`, since MLIR's
`func.return` cannot appear directly inside a structured branch.

These probes intentionally contain partial-participation operations, so
`--uniform-subgroup-only` is rejected. They contain no switches and can be used
to supplement both unrestricted and switch-restricted suites, but not the
full-warp-only suite. They are seeded templates, not arbitrary combinations of
all control-flow constructs; the original generation options do not customize
their structure. The original generation logic and archived corpora are
unchanged; the corpus script now defaults to one 32-thread subgroup.
Source shape still matters: a backend may lower these templates differently
from a hand-written minimal reproducer, so retain the latter as well.

CUDA, HIP, Metal, HLSL, and GLSL test raisers accept the new patterns. Build and
run the CPU-side regression checks with:

```sh
cmake --build build --target simt-step-fuzz simt-step-runner simt-step-test-raiser
ctest --test-dir build -R fuzz_exit_patterns --output-on-failure
```

These checks validate the oracle and source emission; they do not run GPU
compilers or establish hardware conformance. Run the generated corpus through
the existing backend harnesses to measure that separately.

## Reproducing a single test

With YAML (predicate buffer / prefill buffers):

```sh
build/tools/simt-step-runner/simt-step-runner \
  --lanes=64 --subgroup-width=32 \
  --init-file=fuzz-tests/test_000_seed_0.yaml \
  fuzz-tests/test_000_seed_0.mlir
```

Without YAML:

```sh
build/tools/simt-step-runner/simt-step-runner \
  --lanes=64 --subgroup-width=32 \
  fuzz-tests/test_000_seed_0.mlir
```

## What `--predicate-buffer` means

When enabled:
- The generated `@main` takes an extra resource argument (default `arg1`) used as a read-only “predicate buffer”.
- Control-flow decisions may load per-lane (and for loops: per-iteration) predicate values from this buffer.
- `generate_tests.py --predicate-buffer` emits a YAML file describing how to pre-fill that buffer.

This is useful for:
- deterministic *non-uniform* control flow without hardcoding everything as `tid % k`,
- stressing loop/switch reconvergence where some lanes exit earlier than others.

## `generate_tests.py` option guide

This script is a “corpus builder”: it keeps trying seeds until it finds programs that pass the determinism oracle.

### Core
- `--out-dir`: where `.mlir/.yaml/manifest.jsonl` are written.
- `--count`: number of programs to accept.
- `--lanes`, `--subgroup-width`: execution shape for generation + oracle, 1 to 64 each.

### Determinism filtering (oracle)
- `--trials K`: run the interpreter `K` times with different schedule seeds and require identical final state.
- `--schedule-seed S`: base seed for the randomized scheduler (trial `i` uses `S + i`).

### Execution policy (oracle only)
These options are passed to `simt-step-fuzz --run` during seed filtering. They do not change the emitted `.mlir`, but they *do* change which programs are considered “deterministic”.

- `--collective-cf` / `--sync-cf`: treat `if/loop/switch` as collective/synchronous before split (helps model warp-style control flow).
- `--collective-mem` / `--sync-mem`: treat `buffer.load/store` as collective/synchronous (helps avoid schedule-dependent write conflicts).

If you are enabling subgroup collectives (e.g. `wave_count_bits`) under non-uniform control flow
(e.g. via `--post-switch-wave-op-rate` or `--non-uniform-helper-call-rate`), you almost certainly
want `--collective-cf` for the determinism oracle. Under the default independent control-flow
policy, the active-lane set at a wave op is schedule-dependent by construction, so most seeds will
be rejected.

### Seed search
- `--seed-start`, `--seed-step`: how to enumerate seeds.
- `--max-attempts`: how many candidate seeds to try before failing the run.

### Control-flow features
- `--break-continue-rate p`: probability in `[0,1]` to emit `break`/`continue` in loops.
- `--divergent-exit-rate p`: probability in `[0,1]` that a loop gets a `break`, `continue`, or `return` that only some threads take in an iteration.
- `--no-subgroup-in-switch`: do not emit subgroup ops inside switch cases (useful to isolate “switch reconvergence” from subgroup semantics).
- `--post-switch-wave-op-rate p`: probability in `[0,1]` to emit a `wave_count_bits(true)` *immediately after* a `switch` (stresses reconvergence-after-switch).
- `--non-uniform-helper-call-rate p`: probability in `[0,1]` to call `helper0` under a non-uniform `if` so wave ops inside the helper see the branch active mask.
- `--helper-call-max-depth N`: max nesting depth for the helper call site (>=1). `1` means “just the outer conditional call”; larger values wrap the call in nested `if`/`loop`.
- `--helper-call-nest-loop-rate p`: probability in `[0,1]` to use a `loop` wrapper (vs an `if`) when nesting the helper call (only relevant when `--helper-call-max-depth > 1`).
- `--helper-call-post-switch-rate p`: probability in `[0,1]` to emit a `switch` *immediately before* the helper call site (the call happens after the switch, never inside cases). This stresses reconvergence-after-switch in the presence of non-uniform helper calls.

### Predicate buffer / YAML
- `--predicate-buffer`: make `@main` take a predicate buffer and write `test_*.yaml`.

### Complex helper function (optional)
- `--complex-helper`: generate a helper function with nested control-flow and wave ops.
- `--helper-max-depth N`: recursion depth for helper pattern generation.
- `--helper-min-control-ops N`: minimum `if/loop/switch` ops in helper.
- `--helper-subgroup-ids`: allow `lane_id/subgroup_id` in helper (raiser support required).

## Recommended “recipes”

Switch reconvergence stress (without subgroup ops inside cases):

```sh
python3 tools/simt-step-fuzz/generate_tests.py \
  --count 200 --lanes 64 --subgroup-width 32 --trials 3 --schedule-seed 1 \
  --no-subgroup-in-switch \
  --post-switch-wave-op-rate 1.0 \
  --collective-cf
```

Loop break/continue stress:

```sh
python3 tools/simt-step-fuzz/generate_tests.py \
  --count 200 --lanes 64 --subgroup-width 32 --trials 3 --schedule-seed 1 \
  --break-continue-rate 0.2
```

Predicate-buffer + complex helper (max coverage, slower to find deterministic programs):

```sh
python3 tools/simt-step-fuzz/generate_tests.py \
  --count 100 --lanes 64 --subgroup-width 32 --trials 3 --schedule-seed 1 \
  --predicate-buffer \
  --complex-helper --helper-max-depth 3 --helper-min-control-ops 3 \
  --collective-cf
```

Non-uniform helper call nested under deeper control flow:

```sh
python3 tools/simt-step-fuzz/generate_tests.py \
  --count 100 --lanes 64 --subgroup-width 32 --trials 3 --schedule-seed 1 \
  --predicate-buffer \
  --non-uniform-helper-call-rate 1.0 \
  --helper-call-max-depth 3 \
  --helper-call-nest-loop-rate 0.5 \
  --collective-cf
```

Non-uniform helper call with a switch immediately before the call site (tests reconvergence-after-switch before entering helper):

```sh
python3 tools/simt-step-fuzz/generate_tests.py \
  --count 100 --lanes 64 --subgroup-width 32 --trials 3 --schedule-seed 1 \
  --predicate-buffer \
  --non-uniform-helper-call-rate 1.0 \
  --helper-call-post-switch-rate 1.0 \
  --helper-call-max-depth 3 \
  --helper-call-nest-loop-rate 0.5 \
  --collective-cf
```

## `simt-step-fuzz` (single-module) useful commands

Print a single generated module:

```sh
build/tools/simt-step-fuzz/simt-step-fuzz \
  --seed=123 --lanes=64 --subgroup-width=32 --print-ir
```

Run determinism oracle on a single module (same seed controls program generation; scheduling is controlled by `--schedule-seed`):

```sh
build/tools/simt-step-fuzz/simt-step-fuzz \
  --seed=123 --lanes=64 --subgroup-width=32 \
  --run --trials=3 --schedule-seed=1 --random-schedule
```

## CUDA backend check (raise + run on GPU)

To compare the CPS interpreter result against CUDA execution, use the CUDA test scripts.

Generate `.cuda` scripts from an MLIR corpus:

```sh
python3 tools/simt-cuda-test/generate_cuda_tests.py \
  --mlir-dir fuzz-tests \
  --out-dir cuda-tests
```

This will:
- call `simt-step-raise --target=cuda` to get CUDA device code,
- call `simt-step-runner --collective-cf` to compute expected output buffers (CUDA warp semantics),
- write `cuda-tests/test_*.cuda`,
- copy `test_*.yaml` next to each script when present (predicate-buffer / prefill buffers).

Run the scripts on GPU (the harness needs the CUDA toolkit):

```sh
cmake -S . -B build -DSIMT_STEP_BUILD_CUDA_TEST=ON
cmake --build build -j --target simt-cuda-test
build/tools/simt-cuda-test/simt-cuda-test \
  --batch cuda-tests \
  --arch sm_80 \
  --report cuda-report.csv
```

Notes:
- In `--batch` mode, YAML init files are loaded automatically when a matching `test_*.yaml`
  exists next to `test_*.cuda`.
- If NVRTC cannot find `cuda_runtime.h`, pass `--cuda-include /path/to/cuda/include`
  (the tool tries to auto-detect common install paths).

## Metal raiser (MSL)

To emit Metal Shading Language for a module:

```sh
build/tools/simt-step-raise/simt-step-raise --target=msl input.mlir > out.metal
```

To run MSL raise/compile/run across multiple fuzz suites and get combined pass/fail reports:

```sh
tools/simt-step-test-raiser/run_msl_multi_suite.sh
```

With no arguments, the script reads the [standard suites](#standard-suites) for
the width in `SUBGROUP_WIDTH` (default 32); pass suite directories to override
them.

Outputs:
- `msl-suite-runs/report.csv` with one row per test (`suite,test,status,stage,...`).
- `msl-suite-runs/summary.csv` with per-suite totals and an `ALL` row.
- Exit code is non-zero if any test fails.

## GLSL Amber Generation

To batch-generate `.amber` files (and pass/fail reports) across multiple suites:

```sh
tools/simt-step-test-raiser/run_glsl_amber_multi_suite.sh
```

As with the MSL script, no arguments means the standard suites. The files declare
the [SPIR-V reconvergence mode](#spir-v-reconvergence-mode); set
`RECONVERGENCE=none` for files without it.

Outputs, in `amber-suite-runs-maximal` or `amber-suite-runs-none`:
- `report.csv` with one row per test (`suite,test,status,stage,...`).
- `summary.csv` with per-suite totals and an `ALL` row.
- Generated Amber files under `<suite>/amber/*.amber`.
- Exit code is non-zero if any generation fails.

## Fuzz generator presets

`generate_tests.py` supports preset profiles:

```sh
python3 tools/simt-step-fuzz/generate_tests.py --profile=safe
python3 tools/simt-step-fuzz/generate_tests.py --profile=aggressive
python3 tools/simt-step-fuzz/generate_tests.py --profile=aggressive-switch
```

`aggressive-switch` keeps aggressive control-flow pressure but allows subgroup ops
inside switch cases (it does not auto-enable `--no-subgroup-in-switch`).
