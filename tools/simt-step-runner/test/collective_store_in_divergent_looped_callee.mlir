// Under --collective-mem, lane t calls a helper that stores tid to slot 0 in
// 4 - t loop iterations, then all lanes load slot 0 after the loop. A lane that
// leaves the loop must stop being expected by later helper stores, or a
// helper store waits for the lane that left, while that lane waits at the load
// after the loop. Only lane 0 runs the last iteration, so slot 0 ends as 0.
//
// ARGS: --lanes=4 --subgroup-width=4 --collective-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 0
// MEMORY: buf0[10] = 0
// MEMORY: buf0[11] = 0
// MEMORY: buf0[12] = 0
// MEMORY: buf0[13] = 0
module {
  func.func @helper(%buf: !simt_step.resource<Global, i32>, %tid: i32) {
    %c0 = arith.constant 0 : i32
    "simt_step.buffer.store"(%buf, %c0, %tid) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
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
    %v = "simt_step.buffer.load"(%buf, %c0) : (!simt_step.resource<Global, i32>, i32) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
