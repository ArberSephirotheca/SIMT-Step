// Simple driver that generates a SIMT-Step kernel and optionally raises it to
// HLSL/CUDA or runs it through the CPS interpreter.

#include "SimtProgramGenerator.h"

#include "CudaEmitter.h"
#include "HlslEmitter.h"
#include "MslEmitter.h"
#include "simt-step/Dialect/SimtStep/SimtStepDialect.h"
#include "simt-step/semantics/SimpleProgram.h"
#include "simt-step/semantics/SimpleSemantics.h"
#include "simt-step/semantics/TraceJsonWriter.h"

#include <mlir/Dialect/Arith/IR/Arith.h>
#include <mlir/Dialect/Func/IR/FuncOps.h>
#include <mlir/IR/BuiltinOps.h>
#include <mlir/IR/DialectRegistry.h>
#include <mlir/IR/Verifier.h>
#include <mlir/Support/LogicalResult.h>

#include <algorithm>
#include <cstdlib>
#include <limits>
#include <optional>
#include <string>
#include <vector>
#include <llvm/Support/CommandLine.h>
#include <llvm/Support/FileSystem.h>
#include <llvm/Support/InitLLVM.h>
#include <llvm/Support/raw_ostream.h>

using namespace mlir;

namespace {
struct LaneSnapshot {
    simt::semantics::WaveId wave = 0;
    simt::semantics::LaneId lane = 0;
    bool hasReturned = false;
    std::optional<int64_t> returnValue;
    const mlir::Block *block = nullptr;
    std::uint32_t sequenceId = 0;
};

struct BufferSnapshot {
    unsigned argIndex = 0;
    std::vector<std::pair<int64_t, int64_t>> entries;
};

struct RunSnapshot {
    std::vector<LaneSnapshot> lanes;
    std::vector<BufferSnapshot> buffers;
};

RunSnapshot captureSnapshot(const simt::semantics::SimpleProgramRunner &runner) {
    RunSnapshot snapshot;
    const auto &state = runner.state();
    snapshot.lanes.reserve(state.waves.size() * 8);
    for (const auto &waveIt : state.waves) {
        simt::semantics::WaveId waveId = waveIt.first;
        const auto &waveCtx = waveIt.second;
        for (const auto &laneIt : waveCtx.lanes) {
            LaneSnapshot laneSnap;
            laneSnap.wave = waveId;
            laneSnap.lane = laneIt.first;
            laneSnap.hasReturned = laneIt.second.hasReturned;
            if (laneIt.second.returnValue)
                laneSnap.returnValue = laneIt.second.returnValue->asInt64();
            if (laneIt.second.currentBlock) {
                laneSnap.block = laneIt.second.currentBlock->block;
                laneSnap.sequenceId = laneIt.second.currentBlock->sequenceId;
            }
            snapshot.lanes.push_back(laneSnap);
        }
    }
    std::sort(snapshot.lanes.begin(), snapshot.lanes.end(),
              [](const LaneSnapshot &a, const LaneSnapshot &b) {
                  if (a.wave != b.wave)
                      return a.wave < b.wave;
                  return a.lane < b.lane;
              });

    const auto &mem = simt::semantics::SimpleSemantics::memory();
    for (const auto &resIt : mem) {
        auto barg = mlir::dyn_cast<BlockArgument>(resIt.first);
        if (!barg)
            continue;
        BufferSnapshot buf;
        buf.argIndex = barg.getArgNumber();
        buf.entries.reserve(resIt.second.size());
        for (const auto &kv : resIt.second)
            buf.entries.emplace_back(kv.first, kv.second.asInt64());
        std::sort(buf.entries.begin(), buf.entries.end(),
                  [](const auto &a, const auto &b) { return a.first < b.first; });
        snapshot.buffers.push_back(std::move(buf));
    }
    std::sort(snapshot.buffers.begin(), snapshot.buffers.end(),
              [](const BufferSnapshot &a, const BufferSnapshot &b) {
                  return a.argIndex < b.argIndex;
              });

    return snapshot;
}

bool compareSnapshots(const RunSnapshot &a,
                      const RunSnapshot &b,
                      std::string &reason) {
    auto compareLanes = [&](const RunSnapshot &lhs, const RunSnapshot &rhs) {
        if (lhs.lanes.size() != rhs.lanes.size()) {
            reason = "lane snapshot size mismatch";
            return false;
        }
        for (std::size_t i = 0; i < lhs.lanes.size(); ++i) {
            const auto &l = lhs.lanes[i];
            const auto &r = rhs.lanes[i];
            if (l.wave != r.wave || l.lane != r.lane) {
                reason = "lane order mismatch";
                return false;
            }
            if (l.hasReturned != r.hasReturned ||
                l.returnValue != r.returnValue) {
                reason = "lane return mismatch";
                return false;
            }
        }
        return true;
    };
    auto compareBuffers = [&](const RunSnapshot &lhs, const RunSnapshot &rhs) {
        if (lhs.buffers.size() != rhs.buffers.size()) {
            reason = "buffer count mismatch";
            return false;
        }
        for (std::size_t i = 0; i < lhs.buffers.size(); ++i) {
            const auto &l = lhs.buffers[i];
            const auto &r = rhs.buffers[i];
            if (l.argIndex != r.argIndex) {
                reason = "buffer arg mismatch";
                return false;
            }
            if (l.entries != r.entries) {
                reason = "buffer contents mismatch";
                return false;
            }
        }
        return true;
    };

    return compareLanes(a, b) && compareBuffers(a, b);
}

bool compareLaneSnapshots(const RunSnapshot &a,
                          const RunSnapshot &b,
                          std::string &reason) {
    if (a.lanes.size() != b.lanes.size()) {
        reason = "lane snapshot size mismatch";
        return false;
    }
    for (std::size_t i = 0; i < a.lanes.size(); ++i) {
        const auto &lhs = a.lanes[i];
        const auto &rhs = b.lanes[i];
        if (lhs.wave != rhs.wave || lhs.lane != rhs.lane) {
            reason = "lane order mismatch";
            return false;
        }
        if (lhs.hasReturned != rhs.hasReturned ||
            lhs.returnValue != rhs.returnValue) {
            reason = "lane return mismatch";
            return false;
        }
    }
    return true;
}

static void initPredicateBuffer(mlir::Value predArg,
                                llvm::ArrayRef<int64_t> values) {
    auto &mem = simt::semantics::SimpleSemantics::memoryMutable();
    auto &buffer = mem[predArg];
    buffer.clear();
    for (size_t i = 0; i < values.size(); ++i) {
        buffer[static_cast<int64_t>(i)] =
            simt::semantics::SemValue::fromInt32(static_cast<int32_t>(values[i]));
    }
}

static bool writePredicateYaml(llvm::StringRef path,
                               unsigned argIndex,
                               llvm::ArrayRef<int64_t> values,
                               int64_t outputSize = 0) {
    std::error_code ec;
    llvm::raw_fd_ostream os(path, ec, llvm::sys::fs::OF_Text);
    if (ec) {
        llvm::errs() << "failed to write predicate YAML: " << ec.message() << "\n";
        return false;
    }

    os << "buffers:\n";
    if (outputSize > 0)
        os << "  - buffer: arg0\n    size: " << outputSize << "\n    fill: 0\n";
    os << "  - buffer: arg" << argIndex << "\n";
    os << "    size: " << values.size() << "\n";
    os << "    fill: 0\n";
    bool hasEntries = false;
    for (auto value : values) {
        if (value != 0) {
            hasEntries = true;
            break;
        }
    }
    if (!hasEntries) {
        os << "    entries: []\n";
        return true;
    }
    os << "    entries:\n";
    for (size_t i = 0; i < values.size(); ++i) {
        if (values[i] == 0)
            continue;
        os << "      - { index: " << i << ", value: " << values[i] << " }\n";
    }
    return true;
}
} // namespace

int main(int argc, char **argv) {

    llvm::cl::opt<unsigned> numLanes(
        "lanes", llvm::cl::desc("Number of lanes (mask bits)"),
        llvm::cl::init(4));
    llvm::cl::opt<unsigned> subgroupWidth(
        "subgroup-width", llvm::cl::desc("Subgroup width"),
        llvm::cl::init(8));
    llvm::cl::opt<bool> dumpIR("print-ir", llvm::cl::desc("Print generated MLIR"),
                               llvm::cl::init(false));
    llvm::cl::opt<bool> dumpHlsl("raise-hlsl",
                                 llvm::cl::desc("Print raised HLSL for generated module"),
                                 llvm::cl::init(false));
    llvm::cl::opt<bool> dumpCuda("raise-cuda",
                                 llvm::cl::desc("Print raised CUDA for generated module"),
                                 llvm::cl::init(false));
    llvm::cl::opt<bool> dumpMsl("raise-msl",
                                llvm::cl::desc("Print raised MSL for generated module"),
                                llvm::cl::init(false));
    llvm::cl::opt<bool> runInterp("run", llvm::cl::desc("Run generated module in interpreter"),
                                  llvm::cl::init(false));
    llvm::cl::opt<bool> oracleCheckBuffers(
        "oracle-check-buffers",
        llvm::cl::desc("Force determinism oracle to compare memory buffers even with independent memory mode"),
        llvm::cl::init(false));
    llvm::cl::opt<std::uint64_t> seedOpt("seed", llvm::cl::desc("Seed for RNG (0=deterministic)"),
                                         llvm::cl::init(0));
    using simt::fuzz::ExitPattern;
    llvm::cl::opt<ExitPattern> exitPattern(
        "exit-pattern", llvm::cl::desc("Generate a seeded divergent-exit probe"),
        llvm::cl::init(ExitPattern::None), llvm::cl::values(
            clEnumValN(ExitPattern::None, "none", "Use the existing random generator"),
            clEnumValN(ExitPattern::Random, "random", "Cycle all exit patterns by seed"),
            clEnumValN(ExitPattern::Break, "break", "Collective before conditional break"),
            clEnumValN(ExitPattern::Continue, "continue", "Conditional continue before collective"),
            clEnumValN(ExitPattern::Return, "return", "Collective before conditional kernel return"),
            clEnumValN(ExitPattern::HelperReturn, "helper-return", "Conditional helper return and caller collective"),
            clEnumValN(ExitPattern::LoopHeader, "loop-header", "Collective before thread-dependent loop condition")));
    llvm::cl::opt<unsigned> trials(
        "trials",
        llvm::cl::desc("Number of randomized scheduling trials"),
        llvm::cl::init(1));
    llvm::cl::opt<std::uint64_t> scheduleSeed(
        "schedule-seed",
        llvm::cl::desc("Seed for randomized scheduler (0 = deterministic order)"),
        llvm::cl::init(0));
    llvm::cl::opt<bool> complexHelper(
        "complex-helper",
        llvm::cl::desc("Generate a complex helper function with control flow and wave ops"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> helperSubgroupIds(
        "helper-subgroup-ids",
        llvm::cl::desc("Allow lane_id/subgroup_id in helper function (requires raiser support)"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> noSubgroupOpsInSwitch(
        "no-subgroup-in-switch",
        llvm::cl::desc("Do not emit subgroup ops (wave/lane_id/subgroup_id) inside switch cases"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> uniformSubgroupOnly(
        "uniform-subgroup-only",
        llvm::cl::desc("Emit subgroup collectives only at uniform merge points (post-if/post-loop/post-switch)"),
        llvm::cl::init(false));
    llvm::cl::opt<double> postSwitchWaveOpRate(
        "post-switch-wave-op-rate",
        llvm::cl::desc("Probability in [0,1] to emit a wave op immediately after a switch"),
        llvm::cl::init(0.0));
    llvm::cl::opt<double> nonUniformHelperCallRate(
        "non-uniform-helper-call-rate",
        llvm::cl::desc("Probability in [0,1] to call helper under non-uniform control flow"),
        llvm::cl::init(0.0));
    llvm::cl::opt<double> helperCallPostSwitchRate(
        "helper-call-post-switch-rate",
        llvm::cl::desc("Probability in [0,1] to emit a switch immediately before the helper call site"),
        llvm::cl::init(0.0));
    llvm::cl::opt<unsigned> helperCallMaxDepth(
        "helper-call-max-depth",
        llvm::cl::desc("Max nesting depth for the non-uniform helper call site (>=1)"),
        llvm::cl::init(1));
    llvm::cl::opt<double> helperCallNestLoopRate(
        "helper-call-nest-loop-rate",
        llvm::cl::desc("Probability in [0,1] to nest helper call in a loop (vs if) when depth > 1"),
        llvm::cl::init(0.0));
    llvm::cl::opt<unsigned> helperMaxDepth(
        "helper-max-depth",
        llvm::cl::desc("Max recursion depth for helper pattern generation"),
        llvm::cl::init(3));
    llvm::cl::opt<unsigned> helperMinControlOps(
        "helper-min-control-ops",
        llvm::cl::desc("Minimum number of control-flow ops in helper function"),
        llvm::cl::init(3));
    llvm::cl::opt<double> breakContinueRate(
        "break-continue-rate",
        llvm::cl::desc("Probability in [0,1] to emit break/continue in loops; "
                       "negative uses default RNG coin"),
        llvm::cl::init(-1.0));
    llvm::cl::opt<double> divergentExitRate(
        "divergent-exit-rate",
        llvm::cl::desc("Probability in [0,1] that a loop gets a break, continue, or "
                       "return that only some threads take in an iteration"),
        llvm::cl::init(0.0));
    llvm::cl::opt<bool> randomSchedule(
        "random-schedule",
        llvm::cl::desc("Randomize scheduler order"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> collectiveControlFlow(
        "collective-cf",
        llvm::cl::desc("Make control-flow ops collective before split"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> syncControlFlow(
        "sync-cf",
        llvm::cl::desc("Make control-flow ops synchronous (barriered)"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> syncMemory(
        "sync-mem",
        llvm::cl::desc("Make buffer load/store synchronous (barriered)"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> collectiveMemory(
        "collective-mem",
        llvm::cl::desc("Make buffer load/store collective"),
        llvm::cl::init(false));
    llvm::cl::opt<bool> predicateBuffer(
        "predicate-buffer",
        llvm::cl::desc("Use a read-only predicate buffer for control flow"),
        llvm::cl::init(false));
    llvm::cl::opt<std::string> predicateYaml(
        "predicate-yaml",
        llvm::cl::desc("Write predicate buffer values to YAML"),
        llvm::cl::init(""));
    llvm::cl::opt<std::string> traceFile(
        "trace-file", llvm::cl::desc("Write interpreter trace to JSONL file"),
        llvm::cl::init(""));
    llvm::cl::ParseCommandLineOptions(argc, argv, "simt-step fuzz driver\n");

    simt::semantics::SemanticsContext semaCtx;
    if (llvm::Error err = simt::semantics::setLaunchShape(semaCtx, numLanes,
                                                          subgroupWidth)) {
        llvm::errs() << "error: " << llvm::toString(std::move(err)) << "\n";
        return 1;
    }
    if (exitPattern != ExitPattern::None) {
        if (uniformSubgroupOnly) {
            llvm::errs() << "error: --exit-pattern conflicts with --uniform-subgroup-only\n";
            return 1;
        }
        if (numLanes < 2 || subgroupWidth < 2) {
            llvm::errs() << "error: exit patterns require 2..64 threads and subgroup width 2..64\n";
            return 1;
        }
    }

    if (breakContinueRate > 1.0) {
        llvm::errs() << "error: --break-continue-rate must be <= 1.0\n";
        return 1;
    }
    if (divergentExitRate < 0.0 || divergentExitRate > 1.0) {
        llvm::errs() << "error: --divergent-exit-rate must be in [0,1]\n";
        return 1;
    }
    if (postSwitchWaveOpRate > 1.0) {
        llvm::errs() << "error: --post-switch-wave-op-rate must be <= 1.0\n";
        return 1;
    }
    if (nonUniformHelperCallRate > 1.0) {
        llvm::errs() << "error: --non-uniform-helper-call-rate must be <= 1.0\n";
        return 1;
    }
    if (helperCallPostSwitchRate > 1.0) {
        llvm::errs() << "error: --helper-call-post-switch-rate must be <= 1.0\n";
        return 1;
    }
    if (helperCallNestLoopRate > 1.0) {
        llvm::errs() << "error: --helper-call-nest-loop-rate must be <= 1.0\n";
        return 1;
    }
    if (helperMaxDepth < 1) {
        llvm::errs() << "error: --helper-max-depth must be >= 1\n";
        return 1;
    }
    if (helperCallMaxDepth < 1) {
        llvm::errs() << "error: --helper-call-max-depth must be >= 1\n";
        return 1;
    }

    mlir::DialectRegistry registry;
    simt::dialect::registerSimtStepDialect(registry);
    registry.insert<arith::ArithDialect, func::FuncDialect>();
    mlir::MLIRContext context(registry);
    context.loadAllAvailableDialects();
    (void)context.getOrLoadDialect<simt::dialect::SimtStepDialect>();
    (void)context.getOrLoadDialect<arith::ArithDialect>();
    (void)context.getOrLoadDialect<func::FuncDialect>();

    simt::fuzz::GeneratorConfig cfg;
    cfg.numThreads = {static_cast<std::int64_t>(numLanes), 1, 1};
    cfg.subgroupWidth = subgroupWidth;
    cfg.seed = seedOpt;
    cfg.exitPattern = exitPattern;
    cfg.complexHelper = complexHelper || helperSubgroupIds;
    cfg.helperUsesSubgroupIds = helperSubgroupIds;
    cfg.noSubgroupOpsInSwitch = noSubgroupOpsInSwitch;
    cfg.uniformSubgroupOnly = uniformSubgroupOnly;
    cfg.postSwitchWaveOpRate = postSwitchWaveOpRate;
    cfg.nonUniformHelperCallRate = nonUniformHelperCallRate;
    cfg.helperCallPostSwitchRate = helperCallPostSwitchRate;
    cfg.helperCallMaxDepth = helperCallMaxDepth;
    cfg.helperCallNestLoopRate = helperCallNestLoopRate;
    cfg.helperMaxDepth = helperMaxDepth;
    cfg.helperMinControlOps = helperMinControlOps;
    cfg.breakContinueRate = breakContinueRate;
    cfg.divergentExitRate = divergentExitRate;
    bool usePredicateBuffer = predicateBuffer || !predicateYaml.empty();
    cfg.predicateBuffer = usePredicateBuffer;
    cfg.predicateBufferArgIndex = 1;
    std::vector<int64_t> predicateValues;
    if (usePredicateBuffer)
        cfg.predicateValues = &predicateValues;
    llvm::errs() << "[fuzz] generating module...\n";
    llvm::errs().flush();
    mlir::OwningOpRef<mlir::ModuleOp> module =
        simt::fuzz::createRicherRandomModule(context, cfg);
    if (!module) {
        llvm::errs() << "failed to build module\n";
        return 1;
    }
    if (exitPattern != ExitPattern::None && failed(mlir::verify(*module)))
        return 1;

    llvm::errs() << "[fuzz] module built.\n";
    llvm::errs().flush();
    auto func = module->lookupSymbol<func::FuncOp>("main");
    if (!func) {
        llvm::errs() << "generated module missing @main\n";
        return 1;
    }
    mlir::Value predicateArg;
    if (usePredicateBuffer) {
        if (func.getNumArguments() <= cfg.predicateBufferArgIndex) {
            llvm::errs() << "predicate buffer arg index out of range\n";
            return 1;
        }
        predicateArg = func.getArgument(cfg.predicateBufferArgIndex);
        if (!mlir::isa<simt::dialect::ResourceType>(predicateArg.getType())) {
            llvm::errs() << "predicate buffer arg is not a resource\n";
            return 1;
        }
        int64_t outputSize = 0;
        if (auto size = (*module)->getAttrOfType<IntegerAttr>("fuzz.output_size"))
            outputSize = size.getInt();
        if (!predicateYaml.empty() &&
            !writePredicateYaml(predicateYaml, cfg.predicateBufferArgIndex,
                                predicateValues, outputSize))
            return 1;
    }
    if (dumpIR) {
        module->print(llvm::outs());
        llvm::outs() << "\n";
    }

    if (dumpHlsl) {
        if (failed(simt::raise::emitModuleAsHlsl(*module, llvm::outs())))
            return 1;
    }
    if (dumpCuda) {
        if (failed(simt::raise::emitModuleAsCuda(*module, llvm::outs())))
            return 1;
    }
    if (dumpMsl) {
        if (failed(simt::raise::emitModuleAsMsl(*module, llvm::outs())))
            return 1;
    }

    if (!runInterp)
        return 0;

    if (std::getenv("SIMT_CPS_DEBUG"))
        simt::semantics::EnableCPSDebugLogs = true;

    auto &entry = func.getBody().front();
    bool useRandomSchedule = randomSchedule || trials > 1;
    if (trials < 1) {
        llvm::errs() << "error: --trials must be >= 1\n";
        return 1;
    }
    if (trials > 1 && traceFile.empty() == false) {
        llvm::errs() << "error: --trace-file is only supported with --trials=1\n";
        return 1;
    }
    if (collectiveControlFlow && syncControlFlow) {
        llvm::errs() << "error: --collective-cf conflicts with --sync-cf\n";
        return 1;
    }
    if (collectiveMemory && syncMemory) {
        llvm::errs() << "error: --collective-mem conflicts with --sync-mem\n";
        return 1;
    }

    simt::semantics::ExecutionPolicy execPolicy;
    if (collectiveControlFlow)
        execPolicy.controlFlow = simt::semantics::ExecutionMode::Collective;
    else if (syncControlFlow)
        execPolicy.controlFlow = simt::semantics::ExecutionMode::Synchronous;
    if (collectiveMemory)
        execPolicy.memoryOps = simt::semantics::ExecutionMode::Collective;
    else if (syncMemory)
        execPolicy.memoryOps = simt::semantics::ExecutionMode::Synchronous;
    semaCtx.policy = &execPolicy;
    auto runTrial = [&](std::uint64_t seed,
                        simt::semantics::TraceJsonWriter *traceWriter)
        -> std::optional<RunSnapshot> {
        simt::semantics::SimpleProgramRunner runner;
        if (traceWriter)
            runner.setTraceSink(traceWriter);
        if (useRandomSchedule) {
            runner.setScheduleMode(
                simt::semantics::SimpleProgramRunner::ScheduleMode::Randomized);
            runner.setScheduleSeed(seed);
        }
        simt::semantics::SimpleSemantics::clearMemory();
        if (usePredicateBuffer)
            initPredicateBuffer(predicateArg, predicateValues);
        if (llvm::Error err = runner.runBlock(&entry, semaCtx)) {
            llvm::errs() << "run failed: " << llvm::toString(std::move(err)) << "\n";
            return std::nullopt;
        }
        return captureSnapshot(runner);
    };

    std::unique_ptr<simt::semantics::TraceJsonWriter> traceWriter;
    if (!traceFile.empty()) {
        traceWriter = std::make_unique<simt::semantics::TraceJsonWriter>(traceFile);
    }

    std::uint64_t baseSeed = scheduleSeed;
    if (useRandomSchedule && baseSeed == 0) {
        llvm::errs() << "note: randomized scheduling enabled; using "
                        "--schedule-seed=1\n";
        baseSeed = 1;
    }
    auto baseline = runTrial(baseSeed, traceWriter.get());
    if (!baseline)
        return 1;
    bool compareBuffersInOracle =
        oracleCheckBuffers ||
        execPolicy.memoryOps != simt::semantics::ExecutionMode::Independent;
    if (trials > 1 && !compareBuffersInOracle) {
        llvm::errs()
            << "[oracle] skipping buffer determinism check (independent memory mode)\n";
    }
    for (unsigned trial = 1; trial < trials; ++trial) {
        auto snap = runTrial(baseSeed + trial, nullptr);
        if (!snap)
            return 1;
        std::string reason;
        bool same = compareBuffersInOracle
                        ? compareSnapshots(*baseline, *snap, reason)
                        : compareLaneSnapshots(*baseline, *snap, reason);
        if (!same) {
            llvm::errs() << "determinism oracle failed: " << reason
                         << " (trial " << trial << ")\n";
            return 2;
        }
    }
    if (trials > 1)
        llvm::errs() << "[oracle] " << trials
                     << " trials consistent\n";

    simt::semantics::WaveId currentWave = std::numeric_limits<std::uint32_t>::max();
    for (const auto &lane : baseline->lanes) {
        if (lane.wave != currentWave) {
            currentWave = lane.wave;
            llvm::outs() << "Wave " << lane.wave << "\n";
        }
        llvm::outs() << "  Lane " << lane.lane
                     << " returned=" << lane.hasReturned;
        if (lane.returnValue)
            llvm::outs() << " value=" << *lane.returnValue;
        if (lane.block)
            llvm::outs() << " block=" << lane.block
                         << " seq=" << lane.sequenceId;
        llvm::outs() << "\n";
    }

    if (!baseline->buffers.empty()) {
        llvm::outs() << "Memory:\n";
        for (const auto &buf : baseline->buffers) {
            std::string bufName = "buf" + std::to_string(buf.argIndex);
            for (const auto &kv : buf.entries)
                llvm::outs() << "  " << bufName << "[" << kv.first << "] = "
                             << kv.second << "\n";
        }
    }

    return 0;
}
