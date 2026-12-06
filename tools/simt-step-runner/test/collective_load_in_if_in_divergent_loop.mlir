// The same shape under --collective-mem, with a load inside the if: a
// completed load holds its results until each lane takes its own, so late
// lanes must join one next instance of it.
//
// ARGS: --lanes=4 --subgroup-width=4 --collective-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 0
// MEMORY: buf0[1] = 1
// MEMORY: buf0[2] = 2
// MEMORY: buf0[3] = 3
// MEMORY: buf0[10] = 0
// MEMORY: buf0[11] = 1
// MEMORY: buf0[12] = 2
// MEMORY: buf0[13] = 3
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %cm1 = arith.constant -1 : i32
    %true = arith.constant true
    "simt_step.buffer.store"(%buf, %tid, %tid) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    %ntid = arith.muli %tid, %cm1 : i32
    %n = arith.addi %c4, %ntid : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %n : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      "simt_step.if"(%true) ({
        %v = "simt_step.buffer.load"(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> i32
        "simt_step.yield"() : () -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    %w = "simt_step.buffer.load"(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
