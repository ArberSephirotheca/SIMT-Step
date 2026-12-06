// Under --sync-mem, each branch of an if stores to the lane's slot, loads it
// back, and stores the value 10 slots higher. Under the independent policy a
// lane can enter a branch after another lane passed the store there but before
// that lane reached the load. The late lane's store must not wait for the lane
// that passed it, which then waits for the late lane at the load.
//
// ARGS: --lanes=4 --subgroup-width=4 --sync-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 1
// MEMORY: buf0[2] = 2
// MEMORY: buf0[3] = 2
// MEMORY: buf0[10] = 1
// MEMORY: buf0[11] = 1
// MEMORY: buf0[12] = 2
// MEMORY: buf0[13] = 2
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c10 = arith.constant 10 : i32
    %p = arith.cmpi slt, %tid, %c2 : i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.if"(%p) ({
      "simt_step.buffer.store"(%buf, %tid, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %v = "simt_step.buffer.load"(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> i32
      "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.buffer.store"(%buf, %tid, %c2) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      %w = "simt_step.buffer.load"(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> i32
      "simt_step.buffer.store"(%buf, %idx, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    return
  }
}
