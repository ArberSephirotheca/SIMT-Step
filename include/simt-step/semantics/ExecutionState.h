#pragma once

#include "simt-step/semantics/Effects.h"
#include "simt-step/semantics/SemValue.h"

#include <cstdint>
#include <limits>
#include <optional>
#include <deque>
#include <string>
#include <utility>

#include <mlir/IR/Block.h>
#include <mlir/IR/Value.h>

#include <llvm/ADT/DenseMap.h>
#include <llvm/ADT/DenseMapInfo.h>
#include <llvm/ADT/DenseSet.h>
#include <llvm/ADT/SmallVector.h>

namespace mlir {
class Operation;
} // namespace mlir

namespace simt::semantics {

struct ExecutionPolicy;

using LaneId = std::uint32_t;
using WaveId = std::uint32_t;
using CollectiveKey = std::uint64_t;
using LoopFrameId = std::uint64_t;

template <typename ValueT>
class Step;

struct DynamicBlockKey {
    const mlir::Block *block = nullptr;
    std::uint32_t sequenceId = 0;

    friend bool operator==(const DynamicBlockKey &lhs, const DynamicBlockKey &rhs) {
        return lhs.block == rhs.block && lhs.sequenceId == rhs.sequenceId;
    }
};

enum class DynamicBlockKind {
    Plain,
    IfThen,
    IfElse,
    SwitchCase,
    SwitchDefault,
    LoopPrepare,
    LoopBody,
};

template <typename ValueT, typename StepT>
struct DynamicBlock {
    const mlir::Block *block = nullptr;
    std::uint32_t sequenceId = 0;

    std::uint64_t expectedMask = 0;
    std::uint64_t activeMask = 0;
    std::uint64_t completedMask = 0;

    std::optional<DynamicBlockKey> parentKey;
    // For a callee's root block: the caller block of its call site. A call is
    // not a nested region, so this is not a parentKey; only the pruning walks
    // follow it, so lanes that leave the caller's region also leave the callee.
    std::optional<DynamicBlockKey> callerKey;
    const mlir::Operation *loopOp = nullptr;
    std::optional<LoopFrameId> ownerLoopFrameId;
    const mlir::Operation *switchOp = nullptr;
    const mlir::Operation *ifOp = nullptr;
    std::optional<std::uint32_t> loopIteration;

    DynamicBlockKind kind = DynamicBlockKind::Plain;

    llvm::DenseMap<LaneId, StepT> continuations;
    llvm::DenseMap<LaneId, StepT> pendingOps;
    llvm::DenseMap<LaneId, llvm::DenseMap<mlir::Value, ValueT>> valueEnvs;
    llvm::DenseMap<const mlir::Operation *, DynamicBlockKey> callChildren;
    // Lanes that have returned from each call op in this block. A callee root
    // opened after an earlier one drained must not expect them again.
    llvm::DenseMap<const mlir::Operation *, std::uint64_t> callReturned;
    // Active loop frame per loop op for this parent dynamic block.
    llvm::DenseMap<const mlir::Operation *, LoopFrameId> activeLoopFrames;
    // Lanes that have left each loop op in this block.
    llvm::DenseMap<const mlir::Operation *, std::uint64_t> loopExitedMask;
    llvm::DenseMap<const mlir::Operation *, std::uint32_t> controlTokens;
    // Active control-flow epoch participant mask for each control op in this
    // dynamic block instance.
    llvm::DenseMap<const mlir::Operation *, std::uint64_t> controlEpochExpectedMask;
    // Monotonic epoch counter per control op for debug/tracing.
    llvm::DenseMap<const mlir::Operation *, std::uint32_t> controlEpochVersion;
    llvm::DenseMap<const mlir::Operation *, std::uint64_t> controlReadyMask;
    // Lanes that have already executed a specific control op in this dynamic block.
    llvm::DenseMap<const mlir::Operation *, std::uint64_t> controlExecutedMask;
    // Lanes that have already completed a specific collective op in this block.
    llvm::DenseMap<const mlir::Operation *, std::uint64_t> collectiveExecutedMask;
    // Lanes that have already passed a synchronous op other than a control op
    // (a --sync-mem load or store) in this block, by the op's sync token.
    llvm::DenseMap<std::uint32_t, std::uint64_t> syncExecutedMask;
};

template <typename ValueT, typename StepT>
struct LoopFrameState {
    LoopFrameId frameId = 0;
    const mlir::Operation *loopOp = nullptr;
    DynamicBlockKey prepareKey;
    DynamicBlockKey bodyKey;
    // Per-lane next sequence id for the next iteration prep/body.
    llvm::DenseMap<LaneId, std::uint32_t> laneNextSeq;
    llvm::DenseMap<LaneId, llvm::SmallVector<ValueT, 4>> carried;
    // Continuation to execute after the loop exits for each lane.
    llvm::DenseMap<LaneId, StepT> exitContinuations;
};

template <typename ValueT>
struct SwitchFrameState {
    const mlir::Operation *switchOp = nullptr;
    std::uint32_t baseSeq = 0;
    llvm::SmallVector<const mlir::Block *, 4> caseBlocks;
    llvm::DenseMap<LaneId, llvm::SmallVector<ValueT, 8>> carried;
    llvm::DenseMap<LaneId, DynamicBlockKey> pendingCases;
};

template <typename ValueT, typename StepT>
struct CollectiveSyncPoint {
    CollectiveEffect effect;
    DynamicBlockKey block;
    std::uint64_t expectedMask = 0;
    llvm::DenseSet<LaneId> arrivals;
    llvm::DenseMap<LaneId, llvm::SmallVector<ValueT, 4>> operandPacks;
    llvm::DenseMap<LaneId, ValueT> results;
    // The buffer each lane accesses, evaluated in the lane's frame: inside a
    // callee the op's resource operand is the callee's own parameter.
    llvm::DenseMap<LaneId, ValueT> memoryResources;
    llvm::DenseMap<LaneId, ValueT> memoryIndices;
    llvm::DenseMap<LaneId, ValueT> memoryValues;
    llvm::DenseMap<LaneId, StepT> continuations;
};

template <typename ValueT, typename StepT>
struct SynchronizationSyncPoint {
    SynchronizationEffect effect;
    DynamicBlockKey block;
    std::uint64_t expectedMask = 0;
    llvm::DenseSet<LaneId> arrivals;
    llvm::DenseMap<LaneId, StepT> continuations;
};

template <typename ValueT>
struct CallFrame {
    DynamicBlockKey callerKey;
    mlir::Block *callerBlock = nullptr;
    mlir::Block::iterator resumeIt;
    const mlir::Operation *callOp = nullptr;
    llvm::SmallVector<mlir::Value, 4> results;
    std::string calleeName;
};

template <typename ValueT, typename StepT>
struct LaneContext {
    llvm::DenseMap<mlir::Value, ValueT> values;
    bool hasReturned = false;
    std::optional<ValueT> returnValue;
    std::optional<DynamicBlockKey> currentBlock;
    std::uint64_t readyEpoch = 0;
    enum class Phase { Running, Waiting, Completed } phase = Phase::Running;
    llvm::SmallVector<CallFrame<ValueT>, 4> callStack;
};

template <typename ValueT, typename StepT>
struct MergeStackEntry {
    DynamicBlockKey parent;
    llvm::SmallVector<DynamicBlockKey, 4> pendingChildren;
    std::uint64_t expectedMask = 0;
    std::uint64_t completedMask = 0;
    std::optional<LoopFrameState<ValueT, StepT>> loopFrame;
    std::optional<SwitchFrameState<ValueT>> switchFrame;
    const mlir::Operation *ifOp = nullptr;
};

template <typename ValueT, typename StepT>
struct WaveContext {
    std::uint32_t waveId = 0;
    std::uint32_t subgroupWidth = 0;
    llvm::DenseMap<DynamicBlockKey, DynamicBlock<ValueT, StepT>> blocks;
    llvm::SmallVector<MergeStackEntry<ValueT, StepT>, 8> mergeStack;
    llvm::DenseMap<CollectiveKey, CollectiveSyncPoint<ValueT, StepT>> collectives;
    // Keyed by sync token and dynamic block, like collectives.
    llvm::DenseMap<CollectiveKey, SynchronizationSyncPoint<ValueT, StepT>> syncPoints;
    llvm::DenseMap<LaneId, LaneContext<ValueT, StepT>> lanes;
    std::uint32_t nextCallSeq = 1;
    std::uint32_t nextDynamicSeq = 1;
    LoopFrameId nextLoopFrameId = 1;
    std::uint32_t nextControlToken = 1;
    llvm::DenseMap<CollectiveKey, const mlir::Operation *> controlTokenToOp;
    llvm::DenseMap<CollectiveKey, const mlir::Operation *> syncTokenToOp;
    llvm::DenseMap<CollectiveKey, const mlir::Operation *> collectiveTokenToOp;
    // For each op in each dynamic block (keyed by its first instance), the
    // token of its newest instance; late lanes join that one.
    llvm::DenseMap<CollectiveKey, std::uint32_t> collectiveEpochToken;
    const ExecutionPolicy *policy = nullptr;
};

template <typename ValueT, typename StepT>
struct ReadyContinuation {
    WaveId wave = 0;
    DynamicBlockKey block;
    LaneId lane = 0;
    std::uint64_t epoch = 0;
    StepT resume;
};

template <typename ValueT, typename StepT>
struct InterpreterState {
    llvm::DenseMap<WaveId, WaveContext<ValueT, StepT>> waves;
    std::deque<ReadyContinuation<ValueT, StepT>> readyQueue;
};

using DefaultValue = SemValue;
using DefaultStep = Step<SemValue>;
using DefaultInterpreterState = InterpreterState<DefaultValue, DefaultStep>;

} // namespace simt::semantics

namespace llvm {

template <>
struct DenseMapInfo<simt::semantics::DynamicBlockKey> {
    using Key = simt::semantics::DynamicBlockKey;

    static Key getEmptyKey() {
        static auto *empty = reinterpret_cast<const mlir::Block *>(-1);
        return {empty, std::numeric_limits<std::uint32_t>::max()};
    }

    static Key getTombstoneKey() {
        static auto *tombstone = reinterpret_cast<const mlir::Block *>(-2);
        return {tombstone, std::numeric_limits<std::uint32_t>::max()};
    }

    static unsigned getHashValue(const Key &key) {
        return static_cast<unsigned>(reinterpret_cast<std::uintptr_t>(key.block)) ^
               (key.sequenceId * 37u + 0x9e3779b9u);
    }

    static bool isEqual(const Key &lhs, const Key &rhs) {
        return lhs == rhs;
    }
};

} // namespace llvm
