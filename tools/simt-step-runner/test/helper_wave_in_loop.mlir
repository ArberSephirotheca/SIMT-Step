// Lane t calls a helper with a wave op in 4 - t loop iterations, then all lanes
// meet at a wave op after the loop. A lane that leaves the loop must stop
// being expected in helper instances that faster lanes opened, or the
// helper's wave op waits for the lane that left, while that lane waits at the
// wave op after the loop. The helper's last count per lane is the number of
// lanes still in that iteration; only lane 0 runs the last iteration, so it
// writes buf[0] last.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 0
// MEMORY: buf0[10] = 4
// MEMORY: buf0[11] = 4
// MEMORY: buf0[12] = 4
// MEMORY: buf0[13] = 4
// MEMORY: buf0[20] = 1
// MEMORY: buf0[21] = 2
// MEMORY: buf0[22] = 3
// MEMORY: buf0[23] = 4
module {
  func.func @helper(%buf: !simt_step.resource<Global, i32>, %tid: i32) {
    %true = arith.constant true
    %c0 = arith.constant 0 : i32
    %c20 = arith.constant 20 : i32
    %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %s = arith.addi %tid, %c20 : i32
    "simt_step.buffer.store"(%buf, %s, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    "simt_step.buffer.store"(%buf, %c0, %tid) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %true = arith.constant true
    %cm1 = arith.constant -1 : i32
    %ntid = arith.muli %tid, %cm1 : i32
    %n = arith.addi %c4, %ntid : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %n : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      func.call @helper(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
