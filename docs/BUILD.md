# Building SIMT-Step (C++)

## Clone

The history holds about 900 MiB of generated files, such as old test binaries
and fuzz corpora, that the current tree no longer tracks. A partial clone skips
them and fetches an old file only when a command needs it, for example
`git archive` of an old commit:

```bash
git clone --filter=blob:none https://github.com/ArberSephirotheca/SIMT-Step.git
```

This downloads about 7 MiB instead of 917 MiB. The `llvm-project` submodule is
needed only to build LLVM from source; CMake can use any LLVM 21 install
instead (see Configure).

## LLVM

The C++ tree assumes you have a recent out-of-tree LLVM/MLIR build (21.x or newer). Point CMake at the install prefix you produced when building LLVM. Throughout this guide the prefix is referenced via the shell variable `LLVM_PREFIX`; set it once to avoid hard-coded `/opt/llvm` paths:

```bash
export LLVM_PREFIX=/path/to/your/llvm-install   # e.g. $(pwd)/llvm-install or /opt/llvm
```

If you followed the quick-start scripts that install into `/opt/llvm`, setting `LLVM_PREFIX=/opt/llvm-hlsl` keeps the old behaviour.

## Configure

```bash
cmake -S . -B build \
  -DLLVM_DIR=$LLVM_PREFIX/lib/cmake/llvm \
  -DMLIR_DIR=$LLVM_PREFIX/lib/cmake/mlir \
  -DCMAKE_BUILD_TYPE=Release
```

The root `CMakeLists.txt` still auto-detects `/opt/llvm`; if you export `LLVM_PREFIX` to another location the commands above keep everything in sync.

## Build

```bash
cmake --build build
```

This produces the shared library `libsimt-step` and several command-line tools under `build/tools/`. `simt-hlsl-import` remains the broad reference driver for source translation to `simt_step` MLIR. `simt-cuda-import` now supports one intentionally narrow Phase 6 CUDA slice: a parameterless `__global__` kernel with a single top-level full-mask `__any_sync`. Treat that supported CUDA subset as a contract boundary, not a claim of broad CUDA frontend coverage. The other tools are `simt-step-runner` (runs a module on the CPS interpreter), `simt-step-fuzz`, `simt-step-raise`, and `simt-step-test-raiser`. The CUDA harness `simt-cuda-test` needs the CUDA toolkit, so it is built only when you configure with `-DSIMT_STEP_BUILD_CUDA_TEST=ON`.

Validate the CUDA slice with the checked fixtures under `tools/simt-cuda-import/test/`:

```bash
cmake --build build --target simt-cuda-import -j4
bash tools/simt-cuda-import/test/check_fixtures.sh build/tools/simt-cuda-import/simt-cuda-import
# In a faial-rs checkout:
cargo test -p faial_frontend_simt --test export_mlir
```

If your configure step uses `-DMLIR_FILE_CHECK=/usr/bin/true`, treat that as build sanity only. It does not provide meaningful lit/FileCheck coverage for the CUDA importer.

For Phase 6 CUDA-boundary work, the C++ fixture check and the Rust exporter test
form one honest validation chain: `SIMT-Step` owns raw normalization of the
supported CUDA subset, while `faial_frontend_simt` owns the checked import
contract that reaches `faial_drf`. Final DRF verdict authority still lives in
Rust.

## Test

```bash
ctest --test-dir build --output-on-failure
cmake --build build --target check-simt-hlsl-import
```

CTest runs `fuzz_exit_patterns` and `portable_random`. `check-simt-hlsl-import` runs the lit tests under `tools/simt-hlsl-import/test/`. To run one module on the interpreter, see `tools/simt-step-runner/README.md`.

## Environment

Before configuring, ensure your shell uses the Clang toolchain that ships with the same LLVM install:

```bash
export PATH=$LLVM_PREFIX/bin:$PATH
export CC=$LLVM_PREFIX/bin/clang
export CXX=$LLVM_PREFIX/bin/clang++
export LD_LIBRARY_PATH=$LLVM_PREFIX/lib:$LD_LIBRARY_PATH
```


### HLSL builtin headers

`simt-hlsl-import` relies on Clang’s bundled HLSL headers (`hlsl.h`, `hlsl_intrinsics.h`, …). When the tool cannot find an installed resource directory (for example on minimal developer machines), it automatically falls back to the checked-in headers under `llvm-project/clang/lib/Headers`. No manual configuration is required unless you want to override the search path—set `SIMT_CLANG_HEADERS_DIR` at build time or export `SIMT_IMPORT_DEBUG_RESOURCE=1` to print the resolved directory.
