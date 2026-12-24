// Copyright (c) 2024.
// SPDX-License-Identifier: Apache-2.0

#pragma once

#include <cstdint>
#include <array>
#include <vector>
#include <mlir/IR/BuiltinOps.h>

namespace simt::fuzz {

enum class ExitPattern { None, Random, Break, Continue, Return, HelperReturn, LoopHeader };

struct GeneratorConfig {
    std::array<std::int64_t, 3> numThreads{1, 1, 1};
    std::uint32_t subgroupWidth = 8;
    std::uint64_t seed = 0; // 0 = deterministic default
    ExitPattern exitPattern = ExitPattern::None;
    std::uint32_t maxTripCount = 4;
    std::uint32_t minControlOps = 4;
    bool complexHelper = false;
    bool helperUsesSubgroupIds = false;
    bool noSubgroupOpsInSwitch = false;
    bool uniformSubgroupOnly = false; // emit subgroup collectives only at uniform merge points
    double postSwitchWaveOpRate = 0.0; // probability in [0,1] to emit wave op after switch
    double nonUniformHelperCallRate = 0.0; // probability in [0,1] to call helper under non-uniform control flow
    double helperCallPostSwitchRate = 0.0; // probability in [0,1] to emit a switch before helper call (call happens after switch)
    std::uint32_t helperCallMaxDepth = 1;
    double helperCallNestLoopRate = 0.0; // probability in [0,1] to wrap helper call in a loop (vs if) when nesting
    std::uint32_t helperMaxDepth = 3;
    std::uint32_t helperMinControlOps = 3;
    double breakContinueRate = -1.0; // < 0 => default RNG coin, [0,1] => rate
    double divergentExitRate = 0.0; // probability in [0,1] that only some threads leave a loop iteration
    bool predicateBuffer = false;
    unsigned predicateBufferArgIndex = 1;
    std::vector<int64_t> *predicateValues = nullptr;
};

/// Build a simple, deterministic SIMT-Step module:
/// - func @main(%out_wave: !simt_step.resource<Global, i32>)
/// - if (tid == 0) run a small counted loop, else use tid
/// - in a branch, emit wave_count_bits with a deterministic predicate and
///   store its result to %out_wave at an index derived from waveId/iter/tid
mlir::OwningOpRef<mlir::ModuleOp>
createDeterministicIfLoopModule(mlir::MLIRContext &context,
                                const GeneratorConfig &cfg = {});

/// Generate a small, deterministic-but-seeded SIMT-Step module with simple
/// structured control and wave ops. When seed=0, falls back to the default
/// template. When seed != 0, randomizes predicates/bounds within safe limits.
mlir::OwningOpRef<mlir::ModuleOp>
createRandomizedModule(mlir::MLIRContext &context,
                       const GeneratorConfig &cfg = {});

/// Generate a composite program with nested control and multiple wave ops,
/// using a seeded RNG for variability.
mlir::OwningOpRef<mlir::ModuleOp>
createRicherRandomModule(mlir::MLIRContext &context,
                         const GeneratorConfig &cfg = {});

} // namespace simt::fuzz
