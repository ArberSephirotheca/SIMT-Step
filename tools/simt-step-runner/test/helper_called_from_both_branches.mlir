// Lanes 0-1 call a helper from the then branch and lanes 2-3 from the else
// branch; the helper runs a wave op (its count depends on the schedule under
// the independent and sync-cf policies, so it is not stored) and writes 1.
// All lanes then meet at a wave op after the if. A helper root opened after
// an earlier one drained must not expect lanes that already returned, or the
// run deadlocks.
//
// ARGS: --lanes=4 --subgroup-width=4
// POLICIES: independent collective-cf sync-cf
// SEEDS: 20
// MEMORY: buf0[0] = 1
// MEMORY: buf0[1] = 1
// MEMORY: buf0[2] = 1
// MEMORY: buf0[3] = 1
// MEMORY: buf0[10] = 4
// MEMORY: buf0[11] = 4
// MEMORY: buf0[12] = 4
// MEMORY: buf0[13] = 4
module {
  func.func @helper(%buf: !simt_step.resource<Global, i32>, %tid: i32) {
    %true = arith.constant true
    %c1 = arith.constant 1 : i32
    %w = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    "simt_step.buffer.store"(%buf, %tid, %c1) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
  func.func @main(%buf: !simt_step.resource<Global, i32>) {
    %tid = "simt_step.dispatch_thread_id"() : () -> i32
    %c2 = arith.constant 2 : i32
    %c10 = arith.constant 10 : i32
    %true = arith.constant true
    %lt2 = arith.cmpi slt, %tid, %c2 : i32
    "simt_step.if"(%lt2) ({
      func.call @helper(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> ()
      "simt_step.yield"() : () -> ()
    }, {
      func.call @helper(%buf, %tid) : (!simt_step.resource<Global, i32>, i32) -> ()
      "simt_step.yield"() : () -> ()
    }) : (i1) -> ()
    %v = "simt_step.wave_count_bits"(%true) : (i1) -> i32
    %idx = arith.addi %tid, %c10 : i32
    "simt_step.buffer.store"(%buf, %idx, %v) : (!simt_step.resource<Global, i32>, i32, i32) -> ()
    return
  }
}
