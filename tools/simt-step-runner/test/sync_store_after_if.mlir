// Under --sync-mem, the lanes reconverge after an if, store tid + 1 to their
// own slot, and then load the next lane's slot. The store must wait for every
// lane that can still reach it, and must release only when those lanes have
// all arrived; it waited for the lanes running at the first arrival and
// released on the arrival count, so most schedules deadlocked.
//
// ARGS: --lanes=4 --subgroup-width=4 --sync-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 2
// MEMORY: buf0[2] = 3
// MEMORY: buf0[3] = 4
// MEMORY: buf0[10] = 2
// MEMORY: buf0[11] = 3
// MEMORY: buf0[12] = 4
// MEMORY: buf0[13] = 1
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c1 = arith.constant 1 : i32
    %c2 = arith.constant 2 : i32
    %c4 = arith.constant 4 : i32
    %c10 = arith.constant 10 : i32
    %p = arith.cmpi slt, %tid, %c2 : i32
    "simt_step.if"(%p) ({
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    %v = arith.addi %tid, %c1 : i32
    "simt_step.buffer.store"(%buf, %tid, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    %n = arith.remsi %v, %c4 : i32
    %w = "simt_step.buffer.load"(%buf, %n) : (!simt_step.resource<Global, i32>, i32) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %w) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
