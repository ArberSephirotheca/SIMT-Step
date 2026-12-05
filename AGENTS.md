# AGENTS.md

Guidance for AI coding agents and contributors working in this repository.
`CLAUDE.md` imports this file. Keep project rules here; keep personal
preferences in a local, untracked file.

## Project

SIMT-Step is a C++20 + MLIR framework for SIMT control-flow and subgroup
semantics. It has the `simt_step` dialect, a CPS interpreter, source importers,
and raisers that turn `simt_step` modules back into GPU source.

- `include/simt-step/`, `lib/`: the dialect (`Dialect/SimtStep`), the
  interpreter and runtime (`semantics/`), and shared frontend code
  (`frontends/`).
- `tools/`: importers (`simt-hlsl-import`, `simt-cuda-import`), the interpreter
  driver (`simt-step-runner`), the program generator (`simt-step-fuzz`), the
  raisers (`simt-step-raise`, `simt-step-test-raiser`), the CUDA harness
  (`simt-cuda-test`), and the trace viewer (`simt-step-viz`).
- `docs/`: `BUILD.md` and `fuzzing.md` are the entry points.
- `llvm-project/`: LLVM submodule. CMake uses `llvm-project/build` when it
  exists.

## Build and test

```sh
cmake -G Ninja -S . -B build
cmake --build build
ctest --test-dir build --output-on-failure
cmake --build build --target check-simt-hlsl-import
bash tools/simt-cuda-import/test/check_fixtures.sh build/tools/simt-cuda-import/simt-cuda-import
tools/simt-step-fuzz/check_suites.sh   # macOS only; see docs/fuzzing.md
```

Match the indentation of the file you edit: `lib/semantics/` uses 4 spaces,
`tools/simt-hlsl-import/` uses 2. The repo has no `.clang-format`, so
clang-format tools apply LLVM style, and `cmake --build build --target format`
rewrites most files. Do not run them on code you did not change.

These checks run on the CPU. They validate the interpreter, the oracle, and
source emission; they do not establish hardware behavior. GPU harnesses:
`simt-cuda-test` (NVIDIA), `tools/simt-step-test-raiser/run_msl_multi_suite.sh`
(Metal), and `run_glsl_amber_multi_suite.sh` (Amber). See `docs/fuzzing.md`.

## Rules

### Changes

- Keep each change to one topic. Do not bundle unrelated refactors.
- No backward compatibility. Change formats and interfaces freely and delete
  the old path; do not add legacy fallbacks. When an input is wrong, fail with
  an error instead of guessing.
- Correctness comes first, then readability and maintainability, then
  performance.
- Add or update tests for non-trivial logic: control flow, masks, schedulers,
  and interpreter state.

### Evidence

- The interpreter is a model of GPU behavior, not the behavior itself. A claim
  about a vendor or a device needs a run on that device. Record the device,
  driver, and command.
- A disagreement between the interpreter and a GPU is a finding. Report it. Do
  not delete, skip, or weaken a test, an oracle check, or an assertion to make
  the two agree.
- State only results you produced in this change. Name the checks you did not
  run.

### Generated data

- Do not commit generated corpora, build outputs, logs, or binaries.
- Regenerate the standard fuzz suites with
  `tools/simt-step-fuzz/generate_suites.sh`. If a change to the generator or
  the oracle changes those suites (`check_suites.sh` reports it), say so in the
  change description and update `suites.sha256` with `check_suites.sh --update`.

### Commits and pull requests

- Write commit messages in the GCC style: a one-line summary, a blank line, and
  one present-tense entry per changed file:
  `* path/to/file (FunctionOrArea): Change description.`
- Open one pull request per topic. Before a large semantic change (new op
  semantics, reconvergence rules, scheduler policy), write a short design note
  in `docs/` and agree on it first.
- Review each pull request before merging it, including your own. Merge only
  when the checks above pass on the head commit.
- Do not rewrite published history (`git rebase`, `git reset --hard`,
  `git push --force`) unless a maintainer asks for it.
