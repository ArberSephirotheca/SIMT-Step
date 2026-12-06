# SIMT-Step Design

This file states the execution model that the code implements today. The code
is the authority: when this file and the code disagree, fix this file in the
same change. Line references are to commit `e3a0aafff`.

## Components

- **Dialect** (`include/simt-step/Dialect/SimtStep/SimtStep.td`): structured
  control flow (`if`, `loop`, `switch` with `yield`, `condition`, `break`,
  `continue`, `return`), thread ids, wave operations, and buffers.
  `docs/SimtStepDialect.md` is the op reference.
- **Importers** produce `simt_step` MLIR: `simt-hlsl-import`, and
  `simt-cuda-import` for one narrow CUDA slice (see `docs/BUILD.md`).
- **CPS interpreter** (`include/simt-step/semantics/CPSInterpreter.h`,
  `lib/semantics/`) runs a module. `simt-step-runner` runs it once;
  `simt-step-fuzz` generates programs and runs the determinism oracle.
- **Raisers** (`simt-step-raise`, `simt-step-test-raiser`) emit CUDA/HIP, HLSL,
  GLSL, and MSL, so a GPU run can be compared with the interpreter.

## Threads and waves

- A launch has N threads, split into waves (subgroups) of width W:
  wave = t / W, lane = t mod W (`SimpleProgram.cpp:75-91`). Both N (in
  `simt-step-runner`) and W are capped at 64. Masks are 64-bit lane sets.
- There are no workgroups. `subgroup_id` is the wave index, `lane_id` is the
  lane, and `dispatch_thread_id` is `wave * W + lane`.
- Each wave has its own dynamic blocks, merge stack, and collective and sync
  points (`ExecutionState.h:169-186`). Waves interact only through memory.

## Dynamic blocks

A dynamic block is one dynamic instance of a region: an MLIR block plus a
sequence id (`ExecutionState.h:37-44`). It carries three lane masks:

- `activeMask`: lanes running in the block now.
- `expectedMask`: lanes that can still reach the block. This is the participant
  set of every collective in the block.
- `completedMask`: lanes that finished the block.

Sequence ids: an `if` gives then = parent + 1 and else = parent + 2; switch
case i is parent + 1 + i; each dynamic loop instance gets a 2^20 slab with base
b, where iteration 0 uses prepare = b and body = b + 1, and iteration i >= 1
uses prepare = b + 2i + 1 and body = b + 2i + 2; a callee body gets one root
per (caller block, call op). Sequence ids are unique only together with the
block, so `if` and switch blocks inside a body can share a number with a later
iteration's prepare or body block.

**Invariant:** a lane stays in a block's `expectedMask` until it can no longer
reach the block, because it took another branch, left the loop or switch,
returned, or completed.

## Scheduling

- One step runs one lane until it suspends on an effect (a collective or a
  sync point), splits at a control op, or halts
  (`CPSInterpreter.h:301-321`, `4364-4480`).
- **Invariant:** each lane has at most one live continuation. `pushReady` bumps
  the lane's epoch, and the queue drops older entries for that lane
  (`CPSInterpreter.h:4320`, `4735`).
- The ready queue is FIFO by default, seeded by wave then lane. Random mode
  picks a uniformly random entry with a seeded `std::mt19937_64`.
  `simt-step-runner` uses random mode with `--random-schedule` and maps
  `--schedule-seed` 0 to 1. `simt-step-fuzz` uses random mode with
  `--random-schedule` or `--trials` > 1, maps schedule seed 0 to 1, and runs
  trial i with seed + i.
- Random choices go through `simt::core::uniformIndex`
  (`include/simt-step/core/PortableRandom.h`), not a standard distribution,
  whose output the C++ standard leaves to the library. It reproduces libc++'s
  `uniform_int_distribution`, so a seed gives the same random choices on every
  platform. The program generator in `simt-step-fuzz` draws the same way.
  One ordering is not fixed: when several collectives release in one sweep,
  their continuations enter the queue in the order of a map keyed by hashes
  that include block addresses, so the schedule can still differ between runs
  in that case.

## Control flow and reconvergence

- A lane never waits at a merge point. When it finishes a region, it resumes
  the parent continuation at once (`handleReconvergence`,
  `CPSInterpreter.h:5551-5559`). Reconvergence shows only through collectives:
  an op after an `if`, `loop`, or `switch` runs in the parent block, whose
  `expectedMask` still holds every lane that can reach it.
- `if`: each lane evaluates the condition alone and enters then or else. With
  no else, a lane with a false condition resumes the parent.
- `loop`: `condition` true enters the body; false exits, and the lane resumes
  after the loop at once. `yield` and `continue` go to the next iteration's
  prepare block. Lanes in the same iteration share one dynamic block, so a
  collective in a loop body counts only the lanes in that iteration.
- `switch`: the first matching `case_values` entry picks the case; otherwise
  `default_index`. `yield {fallthrough = true}` continues into the next case.
- `break` targets the nearest enclosing loop or switch, skipping `if`;
  `continue` targets the nearest loop. A case block must end with
  `simt_step.yield`, so a switch break sits in an `if` inside the case. It takes
  the lane out of the rest of its case and every later case, and resumes it
  after the switch, as the end of a case does. A `continue` takes the lane out
  of every nested `if` and switch block of the iteration, including the later
  cases it could fall into.
- `func.return` and `simt_step.return`: in a callee, the lane resumes the
  caller after the call; in the kernel, the lane completes and leaves every
  `expectedMask`.
- Calls: recursion, external callees, and calls with more than one result are
  fatal errors.

The control-flow policy sets what happens before an `if`, `loop`, or `switch`:

| Policy | Before the op |
| --- | --- |
| independent (default) | Nothing. Each lane splits when it reaches the op. |
| `--collective-cf` | The lanes in the block's `expectedMask` meet, then all are evaluated and sent to the children together. Per-iteration loop conditions are not gated. |
| `--sync-cf` | A barrier. After it, lanes split one at a time in scheduler order. |

Under the independent and `--sync-cf` policies, a collective inside a branch
sees only the lanes that entered the branch before it completed, so its result
depends on the schedule. Use `--collective-cf` for warp-style (CUDA)
semantics.

## Subgroup operations

- A wave op suspends the lane. Its participants are the block's
  `expectedMask` at the first arrival. It completes when that many lanes have
  arrived, or when the missing lanes leave the block. The result covers the
  lanes that arrived. A lane that already ran the op in this block does not
  join a later instance of it.
- Interpreted: `wave_count_bits`, `wave_mma` (exactly 4 lanes), and the
  `wmma_*` ops (width 32 and exactly 32 participants).
- Declared but not interpreted: `wave_all`, `wave_any`, `wave_ballot`.

## Memory

- Buffers are one global map from resource to (index, value). Loading an
  index that was never written is a fatal error.

| Policy | Buffer loads and stores |
| --- | --- |
| independent (default) | Each access happens in the lane's own step. Racing results depend on the schedule. |
| `--collective-mem` | The lanes that can still reach the op meet; loads read together, and stores apply in ascending lane order (the highest lane wins). |
| `--sync-mem` | A barrier, then each lane accesses memory in scheduler order. A store's value is captured before the barrier. |

## Not implemented

- Besides the structured control-flow ops, the interpreter runs only the ops
  that `SimpleSemantics::evalOperation` dispatches
  (`SimpleSemantics.cpp:64-151`): `dispatch_thread_id`, `lane_id`,
  `subgroup_id`, `buffer.load`, `buffer.store`, the wave ops listed above,
  `func.call`, `func.return`, `simt_step.return`, and the arith ops
  `constant`, `addi`, `muli`, `remsi`, `andi`, `ori`, `cmpi`, `select`, and
  `index_cast`.
- Every other op prints "unsupported op" and produces no value. Examples are
  `buffer.atomic_*`, `group_thread_id`, `group_id`, `group_index`, `mask_*`,
  `mem_load`, `mem_store`, `barrier`, `fence`, `custom`, and arith ops such as
  `subi`, `divsi`, and `xori`. An op that uses a missing value is skipped
  with "unsupported SSA value", so a store may not happen.
- None of this fails the run. `remsi` by zero also produces no value, without
  a message. A condition that fails to evaluate counts as false, and a switch
  selector that fails counts as 0.
- There is no step limit. Deadlock is found only when the ready queue is
  empty: pending collectives or sync points, or lanes that did not return,
  fail the run (`SimpleProgram.cpp:138-236`).

## Determinism oracle

`simt-step-fuzz --run --trials K` runs trial 0 with the base schedule seed and
compares trials 1 to K-1 with it (`tools/simt-step-fuzz/main.cpp:549-572`).

- By default it compares per-lane completion only. Kernels are void and
  `func.return` records no value, so this checks that every trial finishes
  without an error.
- With `--oracle-check-buffers`, or a memory policy other than independent,
  it also compares every written buffer entry, cast to int64.

## Known defects

Found on 2026-12-04 unless noted; each was reproduced. Remove an entry when its fix lands.
Under `--collective-mem`, buffer loads and stores are collectives too, so
defects 3 and 4 apply to them as they do to wave ops.

1. A late arrival at a collective opens a new instance while the old one
   still holds results (`ensureCollectiveEpochForLane`,
   `CPSInterpreter.h:900-902`). Two late lanes can then wait for each other.
   Reproduce: `simt-step-fuzz --seed=4 --run --trials=4 --lanes=8 --subgroup-width=4`.
2. A `--sync-mem` sync point releases when the number of arrivals equals the
   size of its expected mask, without checking which lanes arrived, and it is
   keyed by op only (`CPSInterpreter.h:4647`). A `--sync-mem` store also takes
   its expected mask from the lanes running at the first arrival, which can
   include lanes that already passed it. Together these deadlock even a single
   store after an `if` on most random schedules (24 to 26 of 41 for
   `tools/simt-step-runner/test/collective_store_after_if.mlir` under
   `--sync-mem`). Taking the lanes that can still reach the store, as a
   `--collective-mem` store does, avoids most of these deadlocks, but two
   instances of the op (for example a helper's store called from both branches
   of an `if`) then share one sync point more often and deadlock more. So the
   running-lane set stays until sync points are keyed per dynamic block.
3. Under `--sync-cf`, a lane that reaches an `if` or `switch` after its control
   epoch opened skips the whole op (`gateSynchronousOp`). The values the op
   would define are missing, so later ops that use them are skipped with
   "unsupported SSA value", and the result depends on the schedule. Found on
   2026-12-05.
4. Under the independent policy, a loop inside an `if` or a switch case can
   deadlock on some schedules, with no `continue` or `break`. Example:
   `if (tid != 0) { loop { wave_count_bits } }` followed by a collective
   deadlocks on 1 of 40 random schedules. A collective in a new instance of
   the loop expects a lane that has already left it, while that lane waits at
   the later collective. Suspected cause: a loop frame that was already popped
   is created again for a late lane. Reproduce it with
   `simt-step-runner --random-schedule`. Found on 2026-12-05.
5. A collective in a helper (a wave op, or under `--collective-mem` a load or
   store) can wait for a lane that will never reach that helper instance.
   `handleCallOp` gives the helper's root block a copy of the caller block's
   expected mask and clears its parent link. A loop exit shrinks only the
   blocks under the loop frame (`isUnderLoopFrame` walks the parent links), so
   a lane that leaves the loop stays expected in the helper. And when a
   helper root drains, the next lane that calls opens a new root with a copy
   that still holds lanes that already returned. The deadlock needs a lane
   that leaves early and then waits at a later collective. A helper with a
   wave op, called from a loop whose lanes run 4, 3, 2, and 1 iterations and
   followed by a wave op after the loop, deadlocks on 29 of 41 random
   schedules, also under `--collective-cf`. The same helper called from both
   branches of an `if` deadlocks on 21 of 41 under the independent policy.
   Found on 2026-12-05.
