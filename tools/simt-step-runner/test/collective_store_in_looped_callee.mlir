// Under --collective-mem, a helper called from a loop body stores i + 1 to
// slot 4 * i + tid; after two iterations main loads slot 4 + tid. Each store
// must reach main's buffer from inside the helper.
//
// ARGS: --lanes=4 --subgroup-width=4 --collective-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 1
// MEMORY: buf0[2] = 1
// MEMORY: buf0[3] = 1
// MEMORY: buf0[4] = 2
// MEMORY: buf0[5] = 2
// MEMORY: buf0[6] = 2
// MEMORY: buf0[7] = 2
// MEMORY: buf0[10] = 2
// MEMORY: buf0[11] = 2
// MEMORY: buf0[12] = 2
// MEMORY: buf0[13] = 2
module {
  func.func @helper(%buf: !simt_step.resource<Global, i32>, %slot: i32, %v: i32) {
    "simt_step.buffer.store"(%buf, %slot, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %c2 : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %row = arith.muli %i, %c4 : i32
      %slot = arith.addi %row, %tid : i32
      %v = arith.addi %i, %c1 : i32
      func.call @helper(%buf, %slot, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    %last = arith.addi %c4, %tid : i32
    %w = "simt_step.buffer.load"(%buf, %last) : (!simt_step.resource<Global, i32>, i32) -> i32
    %out = arith.addi %c10, %tid : i32
    "simt_step.buffer.store"(%buf, %out, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
