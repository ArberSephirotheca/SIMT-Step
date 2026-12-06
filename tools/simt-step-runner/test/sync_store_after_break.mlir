// Under --sync-mem, lane t runs t % 3 + 1 iterations; lanes with t % 3 == 0
// break at the start of the first one, and the others store tid + i to slot
// 8 * i + tid. A lane that broke out stays in the body block's active mask, so
// a store that waited for all running lanes waited for it forever.
//
// ARGS: --lanes=8 --subgroup-width=8 --sync-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[1] = 1
// MEMORY: buf0[2] = 2
// MEMORY: buf0[4] = 4
// MEMORY: buf0[5] = 5
// MEMORY: buf0[7] = 7
// MEMORY: buf0[9] = 2
// MEMORY: buf0[10] = 3
// MEMORY: buf0[12] = 5
// MEMORY: buf0[13] = 6
// MEMORY: buf0[15] = 8
// MEMORY: buf0[18] = 4
// MEMORY: buf0[21] = 7
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c3 = arith.constant 3 : i32
    %c8 = arith.constant 8 : i32
    %m = arith.remsi %tid, %c3 : i32
    %n = arith.addi %m, %c1 : i32
    %brk = arith.cmpi eq, %m, %c0 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %n : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %nx = arith.addi %i, %c1 : i32
      "simt_step.if"(%brk) ({
        "simt_step.break"(%nx) : (i32) -> ()
      }, {
        "simt_step.yield"() : () -> ()
      }) : (i1) -> ()
      %row = arith.muli %i, %c8 : i32
      %slot = arith.addi %row, %tid : i32
      %v = arith.addi %tid, %i : i32
      "simt_step.buffer.store"(%buf, %slot, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    return
  }
}
