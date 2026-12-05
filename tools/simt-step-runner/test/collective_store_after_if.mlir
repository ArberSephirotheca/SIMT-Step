// Under --collective-mem, the lanes reconverge after an if and all store their
// id to buf0[0]; collective stores apply in ascending lane order, so lane 3
// wins, and every lane then loads 3. The store must wait for every lane that
// can still reach it. When it waited only for the lanes already back from the
// if, the result depended on the schedule (0, 1, 2, or 3), so this test also
// runs under random schedules.
//
// ARGS: --lanes=4 --subgroup-width=4 --collective-mem
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 3
// MEMORY: buf0[10] = 3
// MEMORY: buf0[11] = 3
// MEMORY: buf0[12] = 3
// MEMORY: buf0[13] = 3
module {
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c0 = arith.constant 0 : i32
    %c2 = arith.constant 2 : i32
    %c10 = arith.constant 10 : i32
    %p = arith.cmpi slt, %tid, %c2 : i32
    "simt_step.if"(%p) ({
      "simt_step.yield"() : () -> ()
    }, {
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    "simt_step.buffer.store"(%buf, %c0, %tid) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    %v = "simt_step.buffer.load"(%buf, %c0) : (!simt_step.resource<Global, i32>, i32) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
