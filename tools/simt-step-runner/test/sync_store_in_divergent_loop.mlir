// Under --sync-mem, odd lanes run 4 iterations and even lanes 2; each stores
// i to slot 4 * i + tid. A later iteration's store must not wait for lanes
// that left the loop, and each iteration's store is its own sync point.
//
// ARGS: --lanes=4 --subgroup-width=4 --sync-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 0
// MEMORY: buf0[1] = 0
// MEMORY: buf0[2] = 0
// MEMORY: buf0[3] = 0
// MEMORY: buf0[4] = 1
// MEMORY: buf0[5] = 1
// MEMORY: buf0[6] = 1
// MEMORY: buf0[7] = 1
// MEMORY: buf0[9] = 2
// MEMORY: buf0[11] = 2
// MEMORY: buf0[13] = 3
// MEMORY: buf0[15] = 3
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c4 = arith.constant 4 : i32
    %isOdd = arith.remsi %tid, %c2 : i32
    %odd = arith.cmpi eq, %isOdd, %c1 : i32
    %n = arith.select %odd, %c4, %c2 : i32
    %r = "simt_step.loop"(%c0) ({
    ^bb0(%i: i32):
      %cond = arith.cmpi slt, %i, %n : i32
      "simt_step.condition"(%cond, %i) : (i1, i32) -> ()
    }, {
    ^bb0(%i: i32):
      %row = arith.muli %i, %c4 : i32
      %slot = arith.addi %row, %tid : i32
      "simt_step.buffer.store"(%buf, %slot, %i) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %nx = arith.addi %i, %c1 : i32
      "simt_step.yield"(%nx) : (i32) -> ()
    }) : (i32) -> i32
    return
  }
}
