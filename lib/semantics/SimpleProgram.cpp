#include "simt-step/semantics/SimpleProgram.h"

#include <mlir/Dialect/Arith/IR/Arith.h>
#include <bit>
#include <iterator>
#include <utility>

#include <mlir/IR/Block.h>
#include <mlir/IR/BuiltinOps.h>
#include <mlir/IR/Operation.h>
#include <mlir/IR/OpDefinition.h>
#include <mlir/Dialect/Func/IR/FuncOps.h>

#include <llvm/ADT/DenseMap.h>
#include <llvm/ADT/STLExtras.h>
#include <llvm/ADT/SmallVector.h>

#include <llvm/Support/Error.h>
#include <llvm/Support/raw_ostream.h>

#include <vector>

namespace simt::semantics {

namespace {
using StepType = SimpleProgramRunner::StepType;
using StateType = SimpleProgramRunner::StateType;
using ValueType = SimpleProgramRunner::ValueType;

static SemValue castInitValue(mlir::Type elementType, int64_t value) {
    if (auto intTy = mlir::dyn_cast<mlir::IntegerType>(elementType)) {
        if (intTy.getWidth() <= 32)
            return SemValue::fromInt32(static_cast<int32_t>(value));
        return SemValue::fromInt64(value);
    }
    if (mlir::isa<mlir::IndexType>(elementType))
        return SemValue::fromInt64(value);
    if (mlir::isa<mlir::FloatType>(elementType))
        return SemValue::fromFloat(static_cast<float>(value));
    llvm::report_fatal_error("unsupported buffer element type");
}

static mlir::func::FuncOp resolveEntryFunction(mlir::Operation &op,
                                               llvm::StringRef entryName) {
    if (auto func = mlir::dyn_cast<mlir::func::FuncOp>(op))
        return func;
    if (auto module = mlir::dyn_cast<mlir::ModuleOp>(op))
        return module.lookupSymbol<mlir::func::FuncOp>(entryName);
    if (auto module = op.getParentOfType<mlir::ModuleOp>())
        return module.lookupSymbol<mlir::func::FuncOp>(entryName);
    return {};
}
}

llvm::Error SimpleProgramRunner::runBlock(mlir::Block *block,
                                          SemanticsContext context) {
    auto &state = interpreter_.state();
    StateType newState;
    state = std::move(newState);

    if (block->empty())
        return llvm::Error::success();

    // Default to 32 active lanes if the caller does not supply a mask.
    // Honor requested mask; default to four lanes if unspecified for testing.
    std::uint64_t globalMask =
        context.activeMask ? context.activeMask : ((1ull << 4) - 1ull);
    std::uint32_t subgroupWidth =
        context.subgroupWidth ? context.subgroupWidth : 8;
    if (subgroupWidth > 64)
        return llvm::createStringError("subgroup width must be in 1..64, got %u",
                                       subgroupWidth);

    llvm::DenseMap<WaveId, std::uint64_t> waveMasks;
    llvm::SmallVector<WaveId, 8> waveIds;
    std::uint64_t tmpMask = globalMask;
    while (tmpMask) {
        unsigned globalLane = std::countr_zero(tmpMask);
        tmpMask &= tmpMask - 1;
        WaveId wave = static_cast<WaveId>(globalLane / subgroupWidth);
        unsigned lane = globalLane % subgroupWidth;
        auto it = waveMasks.find(wave);
        if (it == waveMasks.end()) {
            waveMasks[wave] = 0;
            waveIds.push_back(wave);
            it = waveMasks.find(wave);
        }
        it->second |= (1ull << lane);
    }
    llvm::sort(waveIds);

    DynamicBlockKey entryKey{block, 0};
    for (WaveId wave : waveIds) {
        std::uint64_t laneMask = waveMasks[wave];
        auto &waveCtx = state.waves[wave];
        waveCtx.waveId = wave;
        waveCtx.subgroupWidth = subgroupWidth;
        waveCtx.policy = context.policy;

        auto &dynamicBlock = waveCtx.blocks[entryKey];
        dynamicBlock.block = block;
        dynamicBlock.sequenceId = 0;

        dynamicBlock.expectedMask = laneMask;
        dynamicBlock.activeMask = laneMask;
        dynamicBlock.completedMask = 0;

        std::uint64_t localMask = laneMask;
        while (localMask) {
            unsigned lane = std::countr_zero(localMask);
            localMask &= localMask - 1;
            auto &laneCtx = waveCtx.lanes[lane];
            laneCtx.values.clear();
            laneCtx.hasReturned = false;
            laneCtx.returnValue.reset();
            laneCtx.phase = decltype(laneCtx.phase)::Running;
            laneCtx.currentBlock = entryKey;
            laneCtx.callStack.clear();

            SemanticsContext laneContext = context;
            laneContext.activeMask = laneMask;
            laneContext.expectedMask = laneMask;
            laneContext.laneId = lane;
            laneContext.waveId = wave;
            laneContext.subgroupWidth = subgroupWidth;

            StepType initialStep = buildStepForIterator(
                wave, entryKey, block, block->begin(), laneContext, lane);
            interpreter_.enqueue(wave, entryKey, lane, std::move(initialStep));
        }
    }

    if (llvm::Error err = interpreter_.run())
        return err;

    // Guard against unfinished lanes or pending synchronization.
    for (const auto &waveIt : state.waves) {
        const auto &waveCtx = waveIt.second;
        if (!waveCtx.collectives.empty() || !waveCtx.syncPoints.empty()) {
            for (const auto &collectIt : waveCtx.collectives) {
                std::uint64_t arrivedMask = 0;
                for (LaneId lane : collectIt.second.arrivals)
                    arrivedMask |= (1ull << lane);
                llvm::errs() << "pending collective: wave=" << waveIt.first
                             << " key=" << collectIt.first
                             << " blockSeq=" << collectIt.second.block.sequenceId
                             << " block=" << collectIt.second.block.block
                             << " expected=" << collectIt.second.expectedMask
                             << " arrived=" << arrivedMask
                             << " arrivals=" << collectIt.second.arrivals.size();
                auto opIt = waveCtx.collectiveTokenToOp.find(collectIt.first);
                if (opIt != waveCtx.collectiveTokenToOp.end() && opIt->second) {
                    llvm::errs() << " op="
                                 << const_cast<mlir::Operation *>(opIt->second)
                                        ->getName()
                                        .getStringRef();
                } else {
                    auto ctrlIt = waveCtx.controlTokenToOp.find(collectIt.first);
                    if (ctrlIt != waveCtx.controlTokenToOp.end() && ctrlIt->second) {
                        llvm::errs() << " controlOp="
                                     << const_cast<mlir::Operation *>(ctrlIt->second)
                                            ->getName()
                                            .getStringRef();
                    }
                }
                llvm::errs() << "\n";
            }
            for (const auto &syncIt : waveCtx.syncPoints) {
                std::uint64_t arrivedMask = 0;
                for (LaneId lane : syncIt.second.arrivals)
                    arrivedMask |= (1ull << lane);
                llvm::errs() << "pending sync: wave=" << waveIt.first
                             << " key=" << syncIt.first
                             << " blockSeq=" << syncIt.second.block.sequenceId
                             << " block=" << syncIt.second.block.block
                             << " expected=" << syncIt.second.expectedMask
                             << " arrived=" << arrivedMask
                             << " arrivals=" << syncIt.second.arrivals.size()
                             << "\n";
            }
            for (const auto &laneIt : waveCtx.lanes) {
                llvm::errs() << "lane state: wave=" << waveIt.first
                             << " lane=" << laneIt.first
                             << " hasReturned=" << (laneIt.second.hasReturned ? 1 : 0);
                if (laneIt.second.currentBlock) {
                    llvm::errs() << " currentBlockSeq="
                                 << laneIt.second.currentBlock->sequenceId
                                 << " currentBlock="
                                 << laneIt.second.currentBlock->block;
                }
                llvm::errs() << " callDepth="
                             << laneIt.second.callStack.size() << "\n";
            }
            return llvm::make_error<llvm::StringError>(
                "runBlock: wave left pending collectives or sync points",
                llvm::inconvertibleErrorCode());
        }
    }
    for (const auto &waveMaskIt : waveMasks) {
        auto waveIt = state.waves.find(waveMaskIt.first);
        if (waveIt == state.waves.end()) {
            return llvm::make_error<llvm::StringError>(
                "runBlock: missing wave context",
                llvm::inconvertibleErrorCode());
        }
        const auto &waveCtx = waveIt->second;
        std::uint64_t laneMask = waveMaskIt.second;
        while (laneMask) {
            unsigned lane = std::countr_zero(laneMask);
            laneMask &= laneMask - 1;
            auto laneIt = waveCtx.lanes.find(lane);
            if (laneIt == waveCtx.lanes.end()) {
                return llvm::make_error<llvm::StringError>(
                    "runBlock: missing lane context",
                    llvm::inconvertibleErrorCode());
            }
            if (!laneIt->second.hasReturned) {
                llvm::errs() << "non-returned lane: wave=" << waveMaskIt.first
                             << " lane=" << lane << " phase="
                             << static_cast<unsigned>(laneIt->second.phase)
                             << " callDepth="
                             << laneIt->second.callStack.size();
                if (laneIt->second.currentBlock) {
                    llvm::errs() << " currentBlockSeq="
                                 << laneIt->second.currentBlock->sequenceId
                                 << " currentBlock="
                                 << laneIt->second.currentBlock->block;
                }
                llvm::errs() << "\n";
                return llvm::make_error<llvm::StringError>(
                    "runBlock: lane did not return",
                    llvm::inconvertibleErrorCode());
            }
        }
    }

    return llvm::Error::success();
}

SimpleProgramRunner::StepType
SimpleProgramRunner::buildStepForIterator(WaveId wave,
                                          const DynamicBlockKey &key,
                                          mlir::Block *block,
                                          mlir::Block::iterator it,
                                          SemanticsContext context,
                                          LaneId lane) {
    if (it == block->end())
        return StepType::halt();

    context.laneId = lane;
    context.waveId = wave;
    if (auto waveIt = interpreter_.state().waves.find(wave);
        waveIt != interpreter_.state().waves.end()) {
        auto blockIt = waveIt->second.blocks.find(key);
        if (blockIt != waveIt->second.blocks.end()) {
            context.activeMask = blockIt->second.activeMask;
            context.expectedMask = blockIt->second.expectedMask;
            context.valueEnv = &blockIt->second.valueEnvs[lane];
        }
    }

    return interpreter_.makeNextOp(wave, key, block, it, context, lane);
}

llvm::Error setLaunchShape(SemanticsContext &context, unsigned lanes,
                           unsigned subgroupWidth) {
    if (lanes < 1 || lanes > 64 || subgroupWidth < 1 || subgroupWidth > 64)
        return llvm::createStringError(
            "lanes and subgroup width must be in 1..64, got %u and %u", lanes,
            subgroupWidth);
    context.activeMask = lanes == 64 ? ~0ull : (1ull << lanes) - 1ull;
    context.subgroupWidth = subgroupWidth;
    return llvm::Error::success();
}

mlir::LogicalResult runOperationToBuffer(
    mlir::Operation &op,
    unsigned bufferArgIndex,
    std::vector<int64_t> &buffer,
    const RunOperationOptions &options,
    llvm::ArrayRef<BufferInitEntry> initEntries) {
    std::vector<BufferResult> buffers;
    if (mlir::failed(runOperationToBuffers(op, {bufferArgIndex}, buffers,
                                           options, initEntries)))
        return mlir::failure();
    buffer.clear();
    if (!buffers.empty())
        buffer = std::move(buffers.front().values);
    return mlir::success();
}

mlir::LogicalResult runOperationToBuffers(
    mlir::Operation &op,
    llvm::ArrayRef<unsigned> bufferArgIndices,
    std::vector<BufferResult> &buffers,
    const RunOperationOptions &options,
    llvm::ArrayRef<BufferInitEntry> initEntries) {
    mlir::func::FuncOp func = resolveEntryFunction(op, options.entry);
    if (!func) {
        llvm::errs() << "runOperationToBuffers: missing entry @"
                     << options.entry << "\n";
        return mlir::failure();
    }

    llvm::SmallVector<unsigned, 8> selected;
    if (bufferArgIndices.empty()) {
        for (auto arg : func.getArguments()) {
            if (mlir::isa<simt::dialect::ResourceType>(arg.getType()))
                selected.push_back(arg.getArgNumber());
        }
    } else {
        for (unsigned idx : bufferArgIndices)
            selected.push_back(idx);
    }
    std::sort(selected.begin(), selected.end());
    selected.erase(std::unique(selected.begin(), selected.end()), selected.end());

    for (unsigned idx : selected) {
        if (idx >= func.getNumArguments()) {
            llvm::errs() << "runOperationToBuffers: buffer arg out of range\n";
            return mlir::failure();
        }
        mlir::Value arg = func.getArgument(idx);
        if (!mlir::isa<simt::dialect::ResourceType>(arg.getType())) {
            llvm::errs() << "runOperationToBuffers: arg " << idx
                         << " is not a resource\n";
            return mlir::failure();
        }
    }
    for (const auto &entry : options.perBuffer) {
        if (entry.argIndex >= func.getNumArguments()) {
            llvm::errs() << "runOperationToBuffers: perBuffer arg out of range\n";
            return mlir::failure();
        }
        mlir::Value arg = func.getArgument(entry.argIndex);
        if (!mlir::isa<simt::dialect::ResourceType>(arg.getType())) {
            llvm::errs() << "runOperationToBuffers: perBuffer arg "
                         << entry.argIndex << " is not a resource\n";
            return mlir::failure();
        }
    }

    llvm::DenseMap<unsigned, BufferOptions> overrides;
    for (const auto &entry : options.perBuffer)
        overrides[entry.argIndex] = entry;
    auto resolveSizeFill = [&](unsigned argIndex) -> std::pair<int64_t, int64_t> {
        int64_t size = options.bufferSize;
        int64_t fill = options.fillValue;
        auto it = overrides.find(argIndex);
        if (it != overrides.end()) {
            if (it->second.size)
                size = *it->second.size;
            if (it->second.fill)
                fill = *it->second.fill;
        }
        return {size, fill};
    };

    SimpleSemantics::clearMemory();
    auto &memMutable = SimpleSemantics::memoryMutable();
    for (auto arg : func.getArguments()) {
        auto resTy =
            mlir::dyn_cast<simt::dialect::ResourceType>(arg.getType());
        if (!resTy)
            continue;
        auto [size, fill] = resolveSizeFill(arg.getArgNumber());
        if (size <= 0)
            continue;
        auto fillValue = castInitValue(resTy.getElementType(), fill);
        for (int64_t i = 0; i < size; ++i)
            memMutable[arg][i] = fillValue;
    }

    for (const auto &entry : initEntries) {
        if (entry.argIndex >= func.getNumArguments()) {
            llvm::errs() << "runOperationToBuffers: init arg out of range\n";
            return mlir::failure();
        }
        mlir::Value arg = func.getArgument(entry.argIndex);
        auto resTy =
            mlir::dyn_cast<simt::dialect::ResourceType>(arg.getType());
        if (!resTy) {
            llvm::errs() << "runOperationToBuffers: init arg is not a resource\n";
            return mlir::failure();
        }
        memMutable[arg][entry.index] =
            castInitValue(resTy.getElementType(), entry.value);
    }

    ExecutionPolicy defaultPolicy;
    SemanticsContext semaCtx;
    if (llvm::Error err =
            setLaunchShape(semaCtx, options.lanes, options.subgroupWidth)) {
        llvm::errs() << "runOperationToBuffers: "
                     << llvm::toString(std::move(err)) << "\n";
        return mlir::failure();
    }
    semaCtx.policy = options.policy ? options.policy : &defaultPolicy;

    SimpleProgramRunner runner;
    if (options.trace)
        runner.setTraceSink(options.trace);

    auto &entry = func.getBody().front();
    if (llvm::Error err = runner.runBlock(&entry, semaCtx)) {
        llvm::errs() << "runOperationToBuffers: run failed: "
                     << llvm::toString(std::move(err)) << "\n";
        return mlir::failure();
    }

    buffers.clear();
    buffers.reserve(selected.size());
    const auto &mem = SimpleSemantics::memory();
    for (unsigned idx : selected) {
        mlir::Value arg = func.getArgument(idx);
        auto memIt = mem.find(arg);
        auto [outSize, fill] = resolveSizeFill(idx);
        if (outSize <= 0) {
            int64_t maxIndex = -1;
            if (memIt != mem.end()) {
                for (const auto &kv : memIt->second) {
                    if (kv.first > maxIndex)
                        maxIndex = kv.first;
                }
            }
            outSize = maxIndex + 1;
        }
        BufferResult result;
        result.argIndex = idx;
        if (outSize > 0) {
            result.values.assign(static_cast<size_t>(outSize), fill);
            if (memIt != mem.end()) {
                for (const auto &kv : memIt->second) {
                    if (kv.first < 0 || kv.first >= outSize)
                        continue;
                    result.values[static_cast<size_t>(kv.first)] =
                        kv.second.asInt64();
                }
            }
        }
        buffers.push_back(std::move(result));
    }

    return mlir::success();
}

} // namespace simt::semantics
